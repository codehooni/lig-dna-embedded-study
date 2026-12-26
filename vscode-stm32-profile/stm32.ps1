# STM32 VS Code 프로필 버튼이 호출하는 스크립트.
# 사용: stm32.ps1 -Action build|flash|clean|select -Workspace <폴더>
param(
    [Parameter(Mandatory)][ValidateSet('build', 'flash', 'clean', 'select')][string]$Action,
    [Parameter(Mandatory)][string]$Workspace,
    [string]$Preset = 'Debug'
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$stateFile = Join-Path $PSScriptRoot 'projects.json'
# 디버거가 읽는 고정 위치. launch 설정이 항상 이 폴더를 가리킨다.
$debugDir = Join-Path $PSScriptRoot 'current'
$utf8 = New-Object Text.UTF8Encoding($false)

function Stop-WithMessage([string]$text) {
    Write-Host "[STM32] $text" -ForegroundColor Red
    exit 1
}

function Invoke-Tool([string]$exe, [string[]]$arguments) {
    Write-Host "> $(Split-Path $exe -Leaf) $($arguments -join ' ')" -ForegroundColor DarkGray
    & $exe @arguments
    if ($LASTEXITCODE -ne 0) { Stop-WithMessage "실패했습니다 (exit $LASTEXITCODE)." }
}

# ---- 화면 표시 ----
$esc = [string][char]27
$reset = "$esc[0m"
$barWidth = 30
function Color([int]$red, [int]$green, [int]$blue) { "$esc[38;2;$red;$green;${blue}m" }
$cyan = Color 86 182 255; $green = Color 80 220 130; $yellow = Color 255 200 80
$red = Color 255 95 95; $gray = Color 125 130 145; $white = "$esc[1;97m"

# 게이지. 칸마다 색을 조금씩 바꿔 그라데이션을 만든다.
function Get-Bar([double]$ratio, [int[]]$from, [int[]]$to) {
    $ratio = [Math]::Max(0.0, [Math]::Min(1.0, $ratio))
    $filled = [int][Math]::Round($ratio * $barWidth)
    if ($ratio -gt 0 -and $filled -eq 0) { $filled = 1 }
    $text = New-Object Text.StringBuilder
    for ($i = 0; $i -lt $filled; $i++) {
        $k = $i / ($barWidth - 1)
        [void]$text.Append((Color ($from[0] + ($to[0] - $from[0]) * $k) ($from[1] + ($to[1] - $from[1]) * $k) ($from[2] + ($to[2] - $from[2]) * $k)))
        [void]$text.Append([char]0x2588)
    }
    return "$text$(Color 60 64 75)$([string][char]0x2591 * ($barWidth - $filled))$reset"
}

function Show-Progress([double]$ratio, [string]$label) {
    if ($label.Length -gt 28) { $label = $label.Substring(0, 27) + [char]0x2026 }
    $bar = Get-Bar $ratio @(70, 130, 255) @(80, 230, 140)
    [Console]::Write("`r$esc[2K  $bar $white$(('{0,3}' -f [int]($ratio * 100)))%$reset $gray$label$reset")
}

function Show-Diagnostics([string[]]$lines) {
    foreach ($line in $lines) {
        $c = if ($line -match '\b(error|FAILED)\b') { $red } elseif ($line -match '\bwarning\b') { $yellow } else { $gray }
        [Console]::WriteLine("$c$line$reset")
    }
}

function Show-Memory([string[]]$lines) {
    if (-not $lines) { return }
    [Console]::WriteLine("`n  ${white}메모리 사용량$reset")
    foreach ($line in $lines) {
        if ($line -notmatch '^\s*(\S+):\s+(\d+ \w+)\s+(\d+ \w+)\s+([\d.]+)%') { continue }
        $name, $used, $size = $Matches[1], $Matches[2], $Matches[3]
        $percent = [double]::Parse($Matches[4], [Globalization.CultureInfo]::InvariantCulture)
        if ($percent -ge 90) { $c = $red; $a = @(255, 140, 80); $b = @(255, 60, 60) }
        elseif ($percent -ge 70) { $c = $yellow; $a = @(255, 225, 110); $b = @(255, 160, 50) }
        else { $c = $green; $a = @(60, 200, 160); $b = @(130, 240, 110) }
        [Console]::WriteLine(("  $cyan{0,-8}$reset {1} $c{2,6:0.00}%$reset  $gray{3} / {4}$reset" -f $name, (Get-Bar ($percent / 100) $a $b), $percent, $used, $size))
    }
    [Console]::WriteLine()
}

# 외부 도구의 출력을 한 줄씩 $onLine 에 넘기고 종료 코드를 돌려준다.
function Read-Tool([string]$exe, [string[]]$arguments, [scriptblock]$onLine) {
    $ErrorActionPreference = 'Continue'  # stderr 출력만으로 멈추지 않도록
    & $exe @arguments 2>&1 | ForEach-Object { & $onLine ("$_" -replace "$esc\[[\d;]*[A-Za-z]", '').TrimEnd() } | Out-Null
    return $LASTEXITCODE
}

function Invoke-Configure([string]$cmake) {
    $log = New-Object Collections.Generic.List[string]
    Show-Progress 0 'CMake 준비 중'
    $code = Read-Tool $cmake @('--preset', $Preset, "-DCMAKE_COMMAND=$($cmake -replace '\\', '/')") { param($l) $log.Add($l) }
    if ($code -ne 0) {
        [Console]::WriteLine()
        Show-Diagnostics $log
        Stop-WithMessage "CMake 준비에 실패했습니다 (exit $code)."
    }
}

function Invoke-Build([string]$cmake) {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $memoryFile = "build\$Preset\.stm32-memory.txt"  # 다시 링크하지 않은 빌드에서도 보여주기 위해 저장
    $diagnostics = New-Object Collections.Generic.List[string]
    $memory = New-Object Collections.Generic.List[string]
    Show-Progress 0 '빌드 시작'
    # 컴파일러 메시지는 게이지와 섞이지 않게 모아 두었다가 끝나고 출력한다.
    $code = Read-Tool $cmake @('--build', '--preset', $Preset) {
        param($line)
        if ($line -match '^\[(\d+)/(\d+)\]\s+(.*)$') {
            $label = ($Matches[3] -split '[\\/]')[-1] -replace '\.obj$', ''
            Show-Progress ([int]$Matches[1] / [int]$Matches[2]) $label
        }
        elseif ($line -match '^\s*\S+:\s+\d+ \w+\s+\d+ \w+\s+[\d.]+%') { $memory.Add($line) }
        elseif ($line -and $line -notmatch '^Memory region|^ninja: (no work|Entering)|arm-none-eabi-g(cc|\+\+)(\.exe)?"? .* -o ') { $diagnostics.Add($line) }
    }
    if ($code -eq 0) { Show-Progress 1 '완료' }
    [Console]::WriteLine()
    Show-Diagnostics $diagnostics

    $warnings = @($diagnostics | Where-Object { $_ -match ':\d+: warning:' }).Count
    $errors = @($diagnostics | Where-Object { $_ -match '\berror:' }).Count
    $seconds = '{0:0.0}초' -f $timer.Elapsed.TotalSeconds
    if ($code -ne 0) {
        [Console]::WriteLine("`n  $red$([char]0x2718) 빌드 실패$reset  ${red}오류 $errors$reset  ${yellow}경고 $warnings$reset  $gray$seconds$reset")
        exit 1
    }
    if ($memory.Count) { [IO.File]::WriteAllLines((Join-Path $PWD.ProviderPath $memoryFile), $memory) }
    elseif (Test-Path -LiteralPath $memoryFile) { $memory.AddRange([IO.File]::ReadAllLines((Join-Path $PWD.ProviderPath $memoryFile))) }
    Show-Memory $memory
    $w = if ($warnings) { $yellow } else { $gray }
    [Console]::WriteLine("  $green$([char]0x2714) 빌드 완료$reset  ${w}경고 $warnings$reset  $gray$seconds$reset")
}

function Invoke-Flash([string]$elf) {
    $log = New-Object Collections.Generic.List[string]
    [Console]::WriteLine("`n  ${white}보드에 굽기$reset  $gray$(Split-Path $elf -Leaf)$reset")
    Show-Progress 0 'ST-LINK 연결 중'
    $code = Read-Tool (Get-CubeTool 'cube') @('programmer', '-c', 'port=SWD', 'mode=UR', '-w', $elf, '-v', '-rst') {
        param($line)
        $log.Add($line)
        if ($line -match '^Device name') { Show-Progress 0.25 '지우는 중' }
        elseif ($line -match '^Download in Progress') { Show-Progress 0.5 '쓰는 중' }
        elseif ($line -match '^Verifying') { Show-Progress 0.75 '검증 중' }
    }
    if ($code -ne 0) {
        [Console]::WriteLine()
        Show-Diagnostics @($log | Where-Object { $_ -match '\S' })
        Stop-WithMessage "굽기에 실패했습니다 (exit $code). 보드 연결을 확인하세요."
    }
    Show-Progress 1 '완료'
    [Console]::WriteLine("`n  $green$([char]0x2714) 굽기, 검증, 리셋 완료$reset")
}

function Get-CubeTool([string]$name) {
    $cmd = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    $found = Get-ChildItem "$HOME\.vscode\extensions\stmicroelectronics.stm32cube-ide-*\resources" -Recurse -Filter "$name.exe" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime | Select-Object -Last 1
    if (-not $found) { Stop-WithMessage "$name 을(를) 찾지 못했습니다. ST 확장이 설치돼 있는지 확인하세요." }
    $env:PATH = "$($found.DirectoryName);$env:PATH"
    return $found.FullName
}

# CubeMX 프로젝트에는 툴체인 버전 정보(.settings)가 없으므로 설치된 GCC 번들을 PATH 에 넣는다.
function Add-DefaultCompiler([string]$project) {
    # New 로 막 만든 프로젝트는 이 파일이 {} 로 비어 있으므로 내용까지 확인한다.
    $store = Join-Path $project '.settings\bundles.store.json'
    if ((Test-Path -LiteralPath $store) -and [IO.File]::ReadAllText($store).Contains('gnu-tools-for-stm32')) { return }
    $gcc = Get-ChildItem "$env:LOCALAPPDATA\stm32cube\bundles\gnu-tools-for-stm32\*\bin\arm-none-eabi-gcc.exe" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime | Select-Object -Last 1
    if (-not $gcc) { Stop-WithMessage 'gnu-tools-for-stm32 번들이 없습니다. STM32Cube Bundles Manager 에서 설치하세요.' }
    $env:PATH = "$($gcc.DirectoryName);$env:PATH"
}

function Find-Projects([string]$dir, [int]$depth) {
    if (Test-Path -LiteralPath (Join-Path $dir 'CMakePresets.json')) { return $dir }
    if ($depth -le 0) { return }
    Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notmatch '^(\.|build$|node_modules$|Drivers$|Middlewares$)' } |
        ForEach-Object { Find-Projects $_.FullName ($depth - 1) }
}

function Get-SavedProjects {
    $map = @{}
    if (Test-Path -LiteralPath $stateFile) {
        $json = [IO.File]::ReadAllText($stateFile) | ConvertFrom-Json
        foreach ($p in $json.PSObject.Properties) { $map[$p.Name] = $p.Value }
    }
    return $map
}

function Select-Project([bool]$ask) {
    $projects = @(Find-Projects $Workspace 3)
    if ($projects.Count -eq 0) {
        Stop-WithMessage "이 폴더에서 CMakePresets.json 이 있는 프로젝트를 찾지 못했습니다: $Workspace"
    }
    if ($projects.Count -eq 1) { return $projects[0] }

    $saved = Get-SavedProjects
    $key = $Workspace.ToLowerInvariant()
    if (-not $ask -and $projects -contains $saved[$key]) { return $saved[$key] }

    Write-Host '[STM32] 사용할 프로젝트를 고르세요.' -ForegroundColor Cyan
    for ($i = 0; $i -lt $projects.Count; $i++) {
        Write-Host ("  {0}. {1}" -f ($i + 1), $projects[$i].Substring($Workspace.Length).TrimStart('\'))
    }
    $n = 0
    $answer = Read-Host '번호'
    if (-not [int]::TryParse($answer, [ref]$n) -or $n -lt 1 -or $n -gt $projects.Count) {
        Stop-WithMessage '선택이 취소됐습니다.'
    }
    $saved[$key] = $projects[$n - 1]
    [IO.File]::WriteAllText($stateFile, ($saved | ConvertTo-Json), $utf8)
    return $projects[$n - 1]
}

function Get-Elf([string]$project) {
    $elf = Get-ChildItem -LiteralPath (Join-Path $project "build\$Preset") -Filter '*.elf' -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime | Select-Object -Last 1
    if (-not $elf) { Stop-WithMessage "build\$Preset 에 .elf 파일이 없습니다." }
    return $elf.FullName
}

# 칩 정보: ST 프로젝트는 .settings, CubeMX 프로젝트는 .ioc 에서 읽는다.
function Get-DeviceJson([string]$project) {
    $store = Join-Path $project '.settings\ide.store.json'
    if (Test-Path -LiteralPath $store) { return [IO.File]::ReadAllText($store) }

    $ioc = Get-ChildItem -LiteralPath $project -Filter '*.ioc' -File | Select-Object -First 1
    if ($ioc) {
        $m = Select-String -LiteralPath $ioc.FullName -Pattern '^Mcu\.CPN=(STM32\w+)' | Select-Object -First 1
        if ($m) {
            $device = $m.Matches[0].Groups[1].Value
            $core = switch -Regex ($device) {
                '^STM32F0'               { 'Cortex-M0'; break }
                '^STM32(C0|G0|L0|U0)'    { 'Cortex-M0+'; break }
                '^STM32(F1|F2|L1)'       { 'Cortex-M3'; break }
                '^STM32(F3|F4|G4|L4)'    { 'Cortex-M4'; break }
                '^STM32F7'               { 'Cortex-M7'; break }
                '^STM32(C5|H5|L5|U3|U5)' { 'Cortex-M33'; break }
            }
            if ($core) { return (@{ device = $device; core = $core; order = 0; toolchain = 'GCC' } | ConvertTo-Json) }
        }
    }
    return $null
}

function Update-DebugTarget([string]$project) {
    $settings = Join-Path $debugDir '.settings'
    New-Item -ItemType Directory -Force $settings | Out-Null
    Copy-Item -LiteralPath (Get-Elf $project) -Destination (Join-Path $debugDir 'app.elf') -Force
    $target = Join-Path $settings 'ide.store.json'
    $json = Get-DeviceJson $project
    if ($json) {
        [IO.File]::WriteAllText($target, $json, $utf8)
    } else {
        Remove-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
        Write-Host '[STM32] 칩 정보를 찾지 못해 디버깅은 시작되지 않습니다. "Set up STM32Cube projects" 명령으로 설정하세요.' -ForegroundColor Yellow
    }
}

$Workspace = (Resolve-Path -LiteralPath $Workspace).Path.TrimEnd('\')
$project = Select-Project ($Action -eq 'select')
Write-Host "[STM32] 프로젝트: $(Split-Path $project -Leaf) ($Preset)" -ForegroundColor Cyan
if ($Action -eq 'select') { exit 0 }

Set-Location -LiteralPath $project
$configured = Test-Path -LiteralPath "build\$Preset\build.ninja"
[void](Get-CubeTool 'cube')  # cube-cmake 가 내부에서 cube 를 호출하므로 PATH 에 있어야 한다
$cmake = Get-CubeTool 'cube-cmake'
Add-DefaultCompiler $project

if ($Action -eq 'clean') {
    if ($configured) { Invoke-Tool $cmake @('--build', '--preset', $Preset, '--target', 'clean') }
    Write-Host '[STM32] 정리 완료' -ForegroundColor Green
    exit 0
}

# 빌드가 실패하면 이전 프로젝트의 파일로 디버깅하지 않도록 먼저 지운다.
Remove-Item -LiteralPath (Join-Path $debugDir 'app.elf') -Force -ErrorAction SilentlyContinue
if (-not $configured) { Invoke-Configure $cmake }
Invoke-Build $cmake
Update-DebugTarget $project
if ($Action -eq 'flash') { Invoke-Flash (Get-Elf $project) }

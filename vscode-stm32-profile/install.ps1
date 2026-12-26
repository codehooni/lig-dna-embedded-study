# STM32 프로필에 필요한 스크립트와 ST 도구(컴파일러, CMake, 굽기·디버그 도구)를 설치한다.
# STM32.code-profile 을 VS Code 로 먼저 가져온 뒤 실행한다.
param([switch]$AcceptLicense)  # ST 라이선스 확인 질문에 자동으로 yes

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

function Write-Step([string]$text) { Write-Host "`n== $text" -ForegroundColor Cyan }

Write-Step '1/3 ST 확장 확인'
$cube = Get-ChildItem "$HOME\.vscode\extensions\stmicroelectronics.stm32cube-ide-core-*\resources\binaries\win32\x86_64\cube.exe" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $cube) {
    Write-Host 'ST 확장을 찾지 못했습니다. VS Code 에서 STM32.code-profile 을 먼저 가져오고, 확장 설치가 끝난 뒤 다시 실행하세요.' -ForegroundColor Red
    exit 1
}
Write-Host $cube.FullName

Write-Step '2/3 버튼 스크립트 복사'
$target = Join-Path $HOME '.stm32-vscode'
New-Item -ItemType Directory -Force $target | Out-Null
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'stm32.ps1') -Destination $target -Force
Write-Host "$target\stm32.ps1"

Write-Step '3/3 ST 도구 설치 (약 0.7GB 다운로드)'
$bundles = @(
    # 저장소의 프로젝트가 지정한 버전
    'gnu-tools-for-stm32@14.3.1+st.2', 'cmake@4.4.0+st.1', 'ninja@1.13.2+st.1', 'st-arm-clangd@21.1.0+st.2'
    # 굽기, 디버깅, 레지스터(SFR), RTOS, 새 프로젝트
    'programmer', 'stlink-gdbserver', 'gnu-gdb-for-stm32', 'cortex-svd', 'pack-manager', 'rtos-proxy', 'st-arm-readobj', 'ide-project-creator'
    # ST 확장이 시작할 때 요구하는 필수 번들
    'cube-code-manifest'
)
[string[]]$options = @()
if ($AcceptLicense) { $options += '--yes' }
& $cube.FullName bundle install @options @bundles
if ($LASTEXITCODE -ne 0) {
    Write-Host "`n설치에 실패했습니다. 인터넷 연결을 확인하고 다시 실행하세요. 이미 받은 도구는 다시 받지 않습니다." -ForegroundColor Red
    exit 1
}

$installed = (& $cube.FullName bundle list) -join "`n"
$missing = @($bundles | Where-Object { $installed -notmatch ('(?m)^' + [regex]::Escape(($_ -split '@')[0]) + '@') })
if ($missing.Count) {
    Write-Host "`n설치되지 않은 도구가 있습니다: $($missing -join ', ')" -ForegroundColor Red
    exit 1
}
Write-Host "`n설치 완료. VS Code 에서 Ctrl+Shift+P -> Developer: Reload Window 를 실행하세요." -ForegroundColor Green

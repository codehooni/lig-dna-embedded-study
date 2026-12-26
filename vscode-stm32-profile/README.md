# STM32 VS Code 환경 설치 안내

VS Code 하단 버튼으로 STM32 프로젝트를 만들고, 빌드하고, 굽고, 디버깅하는 환경입니다. 아래 순서대로 하면 같은 환경이 만들어집니다.

![하단 버튼: New, Project, Build, Flash, Debug, Serial, Clean](images/buttons.png)

버튼과 설정은 VS Code의 **STM32 프로필**에만 들어갑니다. 원래 쓰던 프로필은 바뀌지 않습니다.

## 준비물

| 항목 | 설명 |
|---|---|
| Windows 10/11 (64비트) | 스크립트가 PowerShell용이라 macOS와 Linux에서는 동작하지 않습니다 |
| [VS Code](https://code.visualstudio.com/) | 최신 버전 권장 |
| 디스크 여유 공간 약 3GB | 컴파일러와 디버그 도구 (다운로드 약 0.7GB) |
| ST-LINK가 있는 STM32 보드 | STM32F429I-DISC1에서 확인했습니다 |

STM32CubeIDE나 ARM 컴파일러를 따로 설치할 필요는 없습니다.

---

## 1. 저장소 받기

```powershell
git clone https://github.com/codehooni/lig-dna-embedded-study.git
cd lig-dna-embedded-study
```

Git이 없으면 GitHub 페이지의 **Code → Download ZIP**으로 받아 압축을 풉니다.

## 2. STM32 프로필 가져오기

1. VS Code 왼쪽 아래 **톱니바퀴 → Profiles**(프로필)를 엽니다.
2. **New Profile** 버튼 옆의 **∨**를 누르고 **Import Profile...**(프로필 가져오기)을 고릅니다.

   ![New Profile 옆의 화살표를 누르면 나오는 Import Profile 메뉴](images/import-menu.png)
3. **Select File...**을 눌러 이 폴더의 [`STM32.code-profile`](STM32.code-profile)을 선택합니다. 입력칸에 파일 경로를 직접 붙여 넣으면 `Failed to fetch` 오류가 납니다.
4. 이름이 `STM32`인지 확인하고 **Create**(만들기)를 누릅니다.
5. 확장 게시자를 신뢰하는지 묻는 창이 나오면 목록을 확인하고 **Trust Publishers & Install**을 누릅니다. 취소하면 확장이 설치되지 않습니다.
6. 확장 21개의 설치가 끝날 때까지 기다립니다. 보통 1~2분 걸립니다.

이미 `STM32`라는 프로필이 있으면 4번에서 다른 이름을 쓰면 됩니다.

> 이때 **STM32Cube Bundle을 설치하겠냐는 창**이 뜰 수 있습니다. 다음 단계에서 한꺼번에 설치하므로 그대로 두어도 됩니다.

## 3. 컴파일러와 굽기·디버그 도구 설치

PowerShell을 열고 저장소 폴더에서 실행합니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\vscode-stm32-profile\install.ps1
```

ST 도구의 라이선스에 동의하는지 물으면 `show`로 내용을 볼 수 있고, `yes`를 입력하면 설치가 시작됩니다. `설치 완료`가 나오면 끝입니다.

이 스크립트가 하는 일은 두 가지입니다.
- 버튼이 사용하는 [`stm32.ps1`](stm32.ps1)을 `내 사용자 폴더\.stm32-vscode`에 복사합니다. **이 폴더를 지우면 버튼이 동작하지 않습니다.**
- ST 도구를 `%LOCALAPPDATA%\stm32cube\bundles`에 설치합니다.

## 4. 프로젝트 열기

1. **File → Open Folder**로 저장소 폴더나 프로젝트 폴더(예: `TIMER_PWM`)를 엽니다.
2. 왼쪽 아래 **톱니바퀴 → Profiles**에서 `STM32`로 바꿉니다. 바뀌면 톱니바퀴가 칩 모양이 됩니다. VS Code가 이 폴더의 프로필을 기억하므로 다음부터는 자동으로 바뀝니다.
3. `Ctrl+Shift+P` → **Developer: Reload Window**를 실행합니다.

하단 상태 표시줄에 버튼이 보이면 설치가 끝난 것입니다. `Select a configure preset` 목록이 나오면 **Debug**를 고르세요.

> 톱니바퀴 모양의 **Build**와 **▷** 버튼은 CMake 확장이 따로 만드는 것입니다. 이 안내서의 버튼은 공구 모양 **Build**입니다.

---

## 설치 확인하기

1. 보드의 **ST-LINK USB 포트**를 PC에 연결합니다. STM32F429I-DISC1은 **CN1**입니다.
2. **Build**를 누릅니다. 저장소 폴더를 열었다면 프로젝트 번호를 묻습니다. 보드에 맞는 프로젝트를 고르세요.

   ```
     ██████████████████████████████ 100% 완료

     메모리 사용량
     RAM      █░░░░░░░░░░░░░░░░░░░░░░░░░░░░░   1.01%  1976 B / 192 KB
     FLASH    █░░░░░░░░░░░░░░░░░░░░░░░░░░░░░   0.06%  1188 B / 2 MB

     ✔ 빌드 완료  경고 0  0.4초
   ```
3. **Flash**를 누릅니다. `✔ 굽기, 검증, 리셋 완료`가 나오면 성공입니다.
4. **Debug**를 누릅니다. `main` 함수에서 멈추면 성공입니다.

> **Flash와 Debug는 보드에 들어 있던 프로그램을 덮어씁니다.** 새 보드라면 공장 데모 프로그램이 지워집니다.

---

## 버튼 사용법

| 버튼 | 하는 일 |
|---|---|
| **New** | 새 Empty 프로젝트 만들기 |
| **Project** | 폴더에 프로젝트가 여러 개일 때 빌드할 프로젝트 바꾸기. 한 번 고르면 기억합니다 |
| **Build** | 빌드하고 메모리 사용량 표시. 경고와 오류는 Problems 탭에도 나옵니다 |
| **Flash** | 빌드 → 굽기 → 검증 → 리셋 |
| **Debug** | 빌드 → 굽기 → `main`에서 정지 (`F5`도 같음) |
| **Serial** | 시리얼 모니터 열기 |
| **Clean** | 빌드 결과 정리 |

메모리 사용량은 70% 미만이면 초록, 70%부터 노랑, 90%부터 빨강입니다.

`CMakePresets.json`이 있는 CMake 프로젝트에서 동작합니다. New로 만든 프로젝트와 STM32CubeMX에서 CMake로 생성한 프로젝트가 해당합니다. STM32CubeIDE의 Make 프로젝트는 지원하지 않습니다.

### 디버깅 중에 볼 수 있는 것

프로그램이 멈춘 상태에서 왼쪽 **Run and Debug** 화면(`Ctrl+Shift+D`)을 봅니다.

| 보고 싶은 것 | 여는 곳 |
|---|---|
| CPU 레지스터 | Variables 아래의 Registers |
| 주변장치 레지스터 (SFRs) | STM32Cube Registers Tree |
| 실행 중에도 값이 바뀌는 변수 | STM32Cube Live Watch |
| 메모리 | `Ctrl+Shift+P` → Show Memory Inspector |
| RTOS 태스크 | STM32Cube RTOS (FreeRTOS, ThreadX 프로젝트에서만 내용이 나옴) |

새로운 칩 시리즈를 처음 디버깅할 때는 레지스터 정보를 내려받느라 시작이 느리고 SFRs가 비어 있을 수 있습니다. 디버깅을 끝냈다가 다시 시작하면 나옵니다.

---

## 안 될 때

| 증상 | 해결 방법 |
|---|---|
| `Failed to fetch` | 경로를 입력하지 말고 **Select File...**로 파일을 고릅니다 |
| `ST 확장을 찾지 못했습니다` | 2단계의 확장 설치가 끝났는지 확인하고 3단계를 다시 실행합니다 |
| 버튼이 안 보임 | 현재 프로필이 `STM32`인지 확인하고 **Developer: Reload Window**를 실행합니다 |
| New나 Debug를 눌러도 반응이 없음 | ST 확장이 필수 도구를 기다리는 상태입니다. 3단계를 마친 뒤 창을 다시 로드합니다 |
| `stm32.ps1`을 찾을 수 없음 | 3단계를 다시 실행합니다 |
| `CMakePresets.json이 있는 프로젝트를 찾지 못했습니다` | 프로젝트 폴더나 그 상위 폴더를 열었는지 확인합니다 |
| 보드를 찾지 못함 | ST-LINK 포트에 꽂았는지, 데이터 전송이 되는 케이블인지 확인합니다. 장치 관리자에 경고 표시가 있으면 [ST-LINK 드라이버(STSW-LINK009)](https://www.st.com/en/development-tools/stsw-link009.html)를 설치합니다 |
| `DEV_USB_COMM_ERR` | 보드 USB를 뽑았다가 다시 꽂습니다 |
| 버튼이 두 벌로 보임 | 예전 확장인 [vscode-stm32-buttons](../vscode-stm32-buttons/)도 설치된 상태입니다. Extensions에서 `STM32 Build & Flash Buttons`를 제거합니다 |

## 제거하기

1. **톱니바퀴 → Profiles**에서 `STM32` 프로필을 삭제합니다.
2. `내 사용자 폴더\.stm32-vscode`를 삭제합니다.
3. ST 도구까지 지우려면 `%LOCALAPPDATA%\stm32cube`를 삭제합니다. 다른 ST 프로그램에서 함께 쓰고 있다면 남겨 두세요.

## 이 폴더의 파일

| 파일 | 내용 |
|---|---|
| [`STM32.code-profile`](STM32.code-profile) | VS Code 설정, 버튼, 작업, 디버그 구성, 확장 목록 |
| [`install.ps1`](install.ps1) | 버튼 스크립트 복사와 ST 도구 설치 |
| [`stm32.ps1`](stm32.ps1) | 버튼이 실행하는 빌드·굽기 스크립트 |
| `images/` | 이 안내서의 그림 |

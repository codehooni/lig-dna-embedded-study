# LIG D&A 부트캠프 · Embedded Study

LIG D&A 부트캠프 임베디드 스터디에서 진행한 STM32 실습 모음입니다.

## 실습 보드

| 보드 | MCU | 비고 |
|---|---|---|
| **STM32F429I-DISC1** | STM32F429ZIT6 (Cortex-M4, 180MHz, Flash 2MB) | **우리 부트캠프에서 사용하는 보드** |

> 초기 실습([pull-up-pull-down](pull-up-pull-down/), [UART](UART/))은 NUCLEO-F446ZE로 진행했습니다. 해당 문서는 아래 [이전 실습 보드 문서](#이전-실습-보드-문서-nucleo-f446ze)에 남겨 두었습니다.

## 참고 문서 (STM32F429I-DISC1)

| 찾는 정보 | 기준 문서 |
|---|---|
| 핀 배치, 핀별 AF 번호, 전기적 특성(전압, 최대 클럭) | 데이터시트 (DS9405) |
| 레지스터 주소, 비트, 장치 동작 방식 | Reference Manual (RM0090) |
| Cortex-M4 코어 (NVIC, SysTick) | Programming Manual (PM0214) |
| 칩 자체의 알려진 버그 | Errata sheet (ES0206) |
| 보드 회로 (어느 핀이 어디에 연결됐나), LED·버튼 핀, 확장 헤더(P1/P2), 점퍼 설정 | 보드 User Manual (UM1670) |

[![DS9405](https://img.shields.io/badge/PDF-DS9405%20STM32F429xx%20Datasheet-red?style=for-the-badge&logo=adobeacrobatreader)](https://www.st.com/resource/en/datasheet/stm32f429zi.pdf)
[![RM0090](https://img.shields.io/badge/PDF-RM0090%20STM32F4xx%20Reference%20Manual-red?style=for-the-badge&logo=adobeacrobatreader)](https://www.st.com/resource/en/reference_manual/rm0090-stm32f405415-stm32f407417-stm32f427437-and-stm32f429439-advanced-armbased-32bit-mcus-stmicroelectronics.pdf)
[![PM0214 다운로드](https://img.shields.io/badge/PDF-PM0214%20Cortex--M4%20Programming%20Manual-red?style=for-the-badge&logo=adobeacrobatreader)](https://github.com/codehooni/lig-dna-embedded-study/raw/main/docs/pm0214-stm32-cortexm4-mcus-and-mpus-programming-manual-stmicroelectronics.pdf)
[![ES0206](https://img.shields.io/badge/PDF-ES0206%20STM32F42x%2F43x%20Errata-red?style=for-the-badge&logo=adobeacrobatreader)](https://www.st.com/resource/en/errata_sheet/es0206-stm32f427437-and-stm32f429439-device-errata-stmicroelectronics.pdf)
[![UM1670](https://img.shields.io/badge/PDF-UM1670%20STM32F429I--DISC1%20User%20Manual-red?style=for-the-badge&logo=adobeacrobatreader)](https://www.st.com/resource/en/user_manual/um1670-discovery-kit-with-stm32f429zi-mcu-stmicroelectronics.pdf)

### 보드 기본 정보 (UM1670)

| 항목 | 핀 / 포트 |
|---|---|
| ST-LINK/V2-B (굽기·디버그) | CN1, USB Mini-B |
| USER 버튼 (B1, 파란색) | PA0 |
| LED LD3 (초록) / LD4 (빨강) | PG13 / PG14 |
| 확장 헤더 | P1, P2 (보드 양옆, 핀 이름 실크 인쇄) |

## 개발 환경 설치

VS Code에서 버튼으로 새 프로젝트 생성, 빌드, 굽기, 디버깅, 시리얼 모니터를 쓰는 환경입니다. **[STM32 VS Code 환경 설치 안내](vscode-stm32-profile/README.md)**를 따라 하면 똑같이 설치할 수 있습니다.

## 프로젝트

| 폴더 | 내용 | 핵심 |
|---|---|---|
| [pull-up-pull-down](pull-up-pull-down/) | 버튼 입력(PF13)을 읽어 LED(PF12) 제어, 입력값을 시리얼로 출력 | GPIO 입력 / 풀업·풀다운 저항, `printf` → USART3 |
| [UART](UART/) | USART6(PG14, 9600bps)으로 `'A'` 송신. HAL 코드를 레지스터까지 따라가 RM0390 기준으로 정리하고, HAL 없이 레지스터 주소에 직접 써서 동작하도록 옮김 | RCC / GPIO AF / USART BRR·CR1·SR 레지스터 |
| [GPIOandInterrupt](GPIOandInterrupt/) | 버튼(PF13) 인터럽트로 LED(PF12) 토글, SysTick 1ms 타이머로 디바운스. **STM32F429I-DISC1** | GPIO / EXTI / SYSCFG / NVIC / SysTick 레지스터 직접 제어 |
| [TIMER_PWM](TIMER_PWM/) | TIM2 1kHz PWM으로 LED(PA5) 밝기를 서서히 어둡게·밝게 반복. **STM32F429I-DISC1** | GPIO AF / TIM2 PSC·ARR·CCR1·CCMR1·SR 레지스터 직접 제어 |
| [DMA](DMA/) | DMA2로 배열 4개를 메모리 → 메모리 복사하고 전송 완료 인터럽트로 확인. **STM32F429I-DISC1** | DMA2 스트림 CR·NDTR·PAR·M0AR·FCR / LIFCR / NVIC 레지스터 직접 제어 |
| [ADC](ADC/) | 가변저항(PC3) 전압을 12비트 ADC로 읽어 `printf`로 시리얼 출력 (USART1, 115200bps). **STM32F429I-DISC1** | ADC1 SMPR·SQR·CR2·SR·DR / USART1 BRR·CR1 레지스터 직접 제어, FPU 켜기 |

## 이전 실습 보드 문서 (NUCLEO-F446ZE)

| 찾는 정보 | 기준 문서 |
|---|---|
| 핀 배치, 핀별 AF 번호, 전기적 특성(전압, 최대 클럭) | 데이터시트 (DS10693) |
| 레지스터 주소, 비트, 장치 동작 방식 | Reference Manual (RM0390) |
| Cortex-M4 코어 (NVIC, SysTick) | Programming Manual (PM0214) |
| 칩 자체의 알려진 버그 | Errata sheet (ES0298) |
| 보드 회로 (어느 핀이 어디에 연결됐나), 보드 핀맵, 커넥터(CN7–CN12), 점퍼 설정 | 보드 User Manual (UM1974) |

[![DS10693 다운로드](https://img.shields.io/badge/PDF-DS10693%20STM32F446xx%20Datasheet-red?style=for-the-badge&logo=adobeacrobatreader)](https://github.com/codehooni/lig-dna-embedded-study/raw/main/docs/ds10693-stm32f446xx-datasheet.pdf)
[![RM0390 다운로드](https://img.shields.io/badge/PDF-RM0390%20STM32F446xx%20Reference%20Manual-red?style=for-the-badge&logo=adobeacrobatreader)](https://github.com/codehooni/lig-dna-embedded-study/raw/main/docs/rm0390-stm32f446xx-advanced-armbased-32bit-mcus-stmicroelectronics.pdf)
[![PM0214 다운로드](https://img.shields.io/badge/PDF-PM0214%20Cortex--M4%20Programming%20Manual-red?style=for-the-badge&logo=adobeacrobatreader)](https://github.com/codehooni/lig-dna-embedded-study/raw/main/docs/pm0214-stm32-cortexm4-mcus-and-mpus-programming-manual-stmicroelectronics.pdf)
[![ES0298 다운로드](https://img.shields.io/badge/PDF-ES0298%20STM32F446xC%2FE%20Errata-red?style=for-the-badge&logo=adobeacrobatreader)](https://github.com/codehooni/lig-dna-embedded-study/raw/main/docs/es0298-stm32f446xcxe-device-errata-stmicroelectronics.pdf)
[![UM1974 다운로드](https://img.shields.io/badge/PDF-UM1974%20NUCLEO--144%20User%20Manual-red?style=for-the-badge&logo=adobeacrobatreader)](https://github.com/codehooni/lig-dna-embedded-study/raw/main/docs/um1974-stm32-nucleo144-boards-mb1137-stmicroelectronics.pdf)

#### 핀맵 (UM1974 발췌)

| NUCLEO-F446ZE / F722ZE (이전 실습 보드) | NUCLEO-F207ZG / F429ZI / F746ZG 등 |
|:---:|:---:|
| <img src="docs/nucleo-f446ze-pinout.png" width="420"> | <img src="docs/nucleo-f429zi-pinout.png" width="420"> |


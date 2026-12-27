# ADC · 가변저항 값을 읽어 시리얼로 출력하기 (레지스터 직접 제어)

가변저항을 돌리면 바뀌는 전압을 **ADC1**로 읽어 **0~4095** 사이의 숫자로 바꾸고, USB로 연결된 PC의 시리얼 모니터에 계속 출력합니다.

HAL도 CMSIS 헤더도 쓰지 않습니다. 필요한 레지스터를 [main.h](Src/main.h)에 **구조체 + 주소**로 직접 정의해서 씁니다.

| 항목 | 설정 |
|---|---|
| 보드 | **STM32F429I-DISC1** (STM32F429ZIT6) |
| 가변저항 | **PC3**, 아날로그 모드 = `ADC1` 채널 13 |
| ADC | 12비트 (0~4095), 한 번씩 변환, 샘플링 84 사이클 |
| UART | **USART1, TX = PA9** (AF7), 115200bps → ST-LINK 가상 COM 포트 (배선 불필요) |
| 클럭 | 리셋 기본값 **HSI 16MHz** (클럭 설정 코드 없음) |

참고 문서: RM0090 (Reference Manual), DS9405 (Datasheet), PM0214 (Cortex-M4 Programming Manual), UM1670 (STM32F429I-DISC1 User Manual)

---

## 0. ADC란?

GPIO 입력은 전압이 높은지 낮은지, 즉 0과 1만 구분합니다. ADC(Analog-to-Digital Converter)는 **전압의 크기를 숫자로** 바꿉니다.

12비트 ADC는 0V부터 기준 전압(이 보드는 약 3V)까지를 4096단계로 나눕니다.

| PC3 전압 | ADC 값 |
|---|---|
| 0V | 0 |
| 1.5V | 약 2048 |
| 3V | 4095 |

```
전압 ≈ ADC 값 × 3V / 4095
```

전체 흐름은 다음과 같습니다.

```
가변저항 ──전압──> PC3 ──> ADC1 ──숫자──> printf ──> USART1(PA9) ──> ST-LINK ──USB──> PC
```

---

## 1. 회로 연결

가변저항 1개(10kΩ 정도)가 필요합니다.

| 가변저항 핀 | 연결 |
|---|---|
| 한쪽 끝 | 3V |
| **가운데** | **PC3** |
| 반대쪽 끝 | GND |

가변저항을 돌리면 가운데 핀의 전압이 0V와 3V 사이에서 바뀝니다. 양 끝을 서로 바꿔 꽂으면 돌리는 방향만 반대가 됩니다.

> **5V에 연결하면 안 됩니다.** 아날로그 모드의 핀은 5V를 견디지 못해 손상될 수 있습니다.

---

## 2. 빌드하고 보드에 굽기

VS Code에서 **`ADC` 폴더를 열고** 빌드한 뒤 굽습니다. 버튼 설치는 [STM32 VS Code 환경 설치 안내](../vscode-stm32-profile/README.md)를 참고합니다.

터미널에서 직접 할 때:

```powershell
cmake --preset Debug
cmake --build --preset Debug
STM32_Programmer_CLI -c port=SWD -w build/Debug/ADC.elf -v -rst
```

### 값 확인

VS Code의 시리얼 모니터에서 다음과 같이 설정하고 시작합니다.

| 항목 | 값 |
|---|---|
| Port | **STMicroelectronics STLink Virtual COM Port (COMx)** |
| Baud rate | **115200** |

가변저항을 끝에서 끝까지 돌리면 0 근처에서 4095 근처까지 바뀝니다. 가만히 둬도 값이 조금씩 흔들리는 것은 정상입니다.

---

## 3. 코드 따라가기 ([main.c](Src/main.c))

### 3-1. FPU 켜기

```c
*(volatile uint32_t *)0xE000ED88 |= (0xFU << 20); // CPACR : CP10, CP11 접근 허용
__asm volatile("dsb\n isb");                      // 바로 다음 명령부터 적용
```

실수를 쓰지 않는데도 필요합니다. 이 프로젝트는 FPU를 쓰도록 컴파일되고, `printf` 내부에는 정수만 출력할 때도 실행되는 FPU 명령이 있습니다. 그런데 Cortex-M4의 FPU는 **리셋 직후 꺼져 있어서**, 켜지 않고 `printf`를 부르면 HardFault가 나고 `Default_Handler`의 무한 루프에 갇힙니다.

보통은 `SystemInit()`이 켜 주지만 이 프로젝트에는 그 함수가 없어 직접 켭니다.

### 3-2. 클럭 켜기

```c
RCC->AHB1ENR |= (GPIOAEN | GPIOCEN);   // bit 0, bit 2
RCC->APB2ENR |= (ADC1EN  | USART1EN);  // bit 8, bit 4
```

### 3-3. 핀 설정

```c
GPIOA->MODER  &= ~(0x3U << 18);
GPIOA->AFR[1] &= ~(0xFU << 4);
GPIOA->AFR[1] |=  (0x7U << 4);  // AF7 = USART1_TX
GPIOA->MODER  |=  (0x2U << 18);
GPIOC->MODER  |=  (0x3U << 6);
```

| 핀 | MODER | 의미 |
|---|---|---|
| PA9 | [19:18] = `10` | AF 모드. AF7을 골라 USART1_TX로 사용 |
| PC3 | [7:6] = `11` | 아날로그 모드 |

PC3이 `ADC1` 채널 13이라는 것은 DS9405의 핀 표에서 `ADC123_IN13`으로 확인할 수 있습니다.

### 3-4. USART1 설정

```c
USART1->BRR  = 139;                      // 16MHz / 115200
USART1->CR1 |= (0x1U << 13 | 0x1U << 3); // UE, TE
```

16,000,000 / 115,200 ≈ 138.9이므로 139를 넣습니다. 실제 속도는 약 115,108bps로 오차가 0.1% 정도라 문제없습니다. 보내기만 하므로 송신(`TE`)만 켭니다.

### 3-5. ADC1 설정

```c
ADC1->SMPR1  &= ~(0x07U << 9);
ADC1->SMPR1  |=  (0x04U << 9);
ADC1->SQR1   &= ~(0x0FU << 20);
ADC1->SQR3   &= ~(0x1FU << 0);
ADC1->SQR3   |=  (0x0DU << 0);
ADC1->CR2    |=  (0x01U << 0);
```

| 레지스터 | 비트 | 값 | 의미 |
|---|---|---|---|
| SMPR1 | [11:9] `SMP13` | `100` | 채널 13의 샘플링 시간 84 사이클 |
| SQR1 | [23:20] `L` | `0000` | 변환할 채널 수 1개 (개수 - 1) |
| SQR3 | [4:0] `SQ1` | `13` | 첫 번째로 변환할 채널 = 13 |
| CR2 | [0] `ADON` | `1` | ADC 켜기 |

샘플링 시간은 핀의 전압을 ADC 안쪽에 담아 두는 시간입니다. 가변저항처럼 저항이 큰 신호는 전압이 천천히 채워지므로 시간을 넉넉하게 줍니다.

ADC 클럭은 기본값이 16MHz / 2 = 8MHz입니다. 한 번 변환에 샘플링 84 + 변환 12 = 96 사이클, 즉 **12µs**가 걸립니다.

### 3-6. 변환하고 출력하기

```c
for(;;) {
    ADC1->CR2 |= (0x1U << 30);         // SWSTART : 변환 시작
    while(!(ADC1->SR & (0x1U << 1)));  // EOC : 변환 완료 대기
    uint32_t value = ADC1->DR;         // 읽으면 EOC 지워짐
    printf("%lu\r\n", (unsigned long)value);

    for(volatile int i = 0; i < 200000; i++);
}
```

`ADON`은 ADC를 켜기만 합니다. 실제 변환은 `SWSTART`를 켤 때마다 **한 번씩** 일어납니다. 변환이 끝나면 `EOC`가 1이 되고, `DR`을 읽으면 하드웨어가 `EOC`를 다시 0으로 만듭니다.

마지막 `for`문은 값이 너무 빨리 지나가지 않게 하는 간단한 지연입니다.

### 3-7. printf를 USART1로 보내기

```c
int __io_putchar(int ch) {
    while(!(USART1->SR & (0x1U << 7)));   // TXE : 보낼 자리가 빌 때까지 대기
    USART1->DR = (uint8_t)ch;
    return ch;
}
```

`printf`는 [syscall.c](Src/syscall.c)의 `_write`를 부르고, `_write`는 글자마다 `__io_putchar`를 부릅니다. 이 함수만 만들어 주면 `printf` 출력이 USART1로 나갑니다.

---

## 4. 레지스터 정리 ([main.h](Src/main.h))

| 주변장치 | 버스 | Base 주소 |
|---|---|---|
| RCC | AHB1 | `0x4002 3800` |
| GPIOA | AHB1 | `0x4002 0000` |
| GPIOC | AHB1 | `0x4002 0800` |
| USART1 | APB2 | `0x4001 1000` |
| ADC1 | APB2 | `0x4001 2000` |

디버거로 멈춘 뒤 Debug Console에서 설정값을 확인할 수 있습니다. ST-LINK 디버거에서는 명령 앞에 **`>`**를 붙여야 합니다.

```
>x/1wx 0xE000ED88    # CPACR       → [23:20] = 1111 (FPU 켜짐)
>x/1wx 0x40023830    # RCC_AHB1ENR → bit 0, 2 = 1
>x/1wx 0x40023844    # RCC_APB2ENR → bit 4, 8 = 1
>x/1wx 0x40020800    # GPIOC_MODER → [7:6] = 11
>x/1wx 0x40011008    # USART1_BRR  → 0x0000 008B (139)
>x/1wx 0x4001200C    # ADC1_SMPR1  → 0x0000 0800
>x/1wx 0x40012034    # ADC1_SQR3   → 0x0000 000D (13)
```

`#` 뒤는 설명이므로 입력하지 않습니다.

---

## 5. 안 될 때 체크리스트

| 증상 | 확인할 것 |
|---|---|
| 값은 나오는데 돌려도 거의 안 변함 | 선이 정말 **PC3**에 꽂혔는지(옆의 PC2와 헷갈리기 쉬움), 가변저항의 **가운데** 핀인지. 연결되지 않은 핀도 0이 아닌 값이 나올 수 있음 |
| 배선이 맞는지 모르겠음 | PC3 선을 가변저항에서 빼서 GND에 대면 0 근처, 3V에 대면 4095 근처가 나와야 함 |
| 항상 0 또는 4095 | 가변저항 양 끝의 3V, GND 연결 |
| `Default_Handler`의 `Infinite_Loop`에 갇힘 | FPU를 켰는지. `>x/1wx 0xE000ED28`(CFSR)이 `0x00080000`이면 꺼진 FPU를 사용한 것 |
| 아무것도 출력되지 않음 | COM 포트 선택, USART1 클럭, PA9의 AF7 설정, `UE`·`TE` |
| 글자가 깨짐 | 시리얼 모니터 속도가 115200인지 |
| 디버그 콘솔에 `could not evaluate expression` | 명령 앞에 `>`를 붙였는지, 프로그램이 멈춰 있는지 |

---

## 6. 더 해 보기

- **전압으로 출력하기**: `value * 3000 / 4095`로 계산하면 mV 단위가 됩니다.
- **흔들림 줄이기**: 여러 번 읽어 평균을 내고 원래 값과 비교해 보기
- **LED 밝기 조절**: [TIMER_PWM](../TIMER_PWM/)의 듀티(`CCR1`)에 ADC 값을 넣어 가변저항으로 밝기 바꾸기
- **DMA로 받기**: 연속 변환(`CONT`)과 [DMA](../DMA/)를 함께 써서 CPU가 기다리지 않고 값을 받게 하기

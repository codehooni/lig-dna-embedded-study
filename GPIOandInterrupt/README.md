# GPIO & Interrupt · 버튼 인터럽트로 LED 토글 (레지스터 직접 제어)

버튼(PF13)을 누를 때마다 LED(PF12)가 **켜짐 ↔ 꺼짐**으로 바뀝니다. 버튼은 계속 확인하지 않고(폴링 X) **EXTI 인터럽트**로 알아채고, 버튼의 떨림(채터링)은 **SysTick 1ms 타이머**로 20ms 동안 기다린 뒤 다시 읽어서 걸러냅니다.

HAL도 CMSIS 헤더도 쓰지 않습니다. 필요한 레지스터를 [main.h](Src/main.h)에 **구조체 + 주소**로 직접 정의해서 씁니다.

| 항목 | 설정 |
|---|---|
| 보드 | **STM32F429I-DISC1** (STM32F429ZIT6) — 부트캠프 실습 보드 |
| LED | **PF12** 출력 (외부 LED) |
| 버튼 | **PF13** 입력, 내부 **Pull-Down**, 상승 에지(Rising) 인터럽트 (외부 버튼) |
| 인터럽트 | EXTI13 → `EXTI15_10_IRQHandler` (IRQ 40) |
| 타이머 | SysTick, HSI 16MHz 기준 **1ms** 주기 인터럽트 |
| 디바운스 | 마지막 에지 후 **20ms** 지나면 핀을 다시 읽어 판단 |
| 클럭 | 리셋 기본값 **HSI 16MHz** (클럭 설정 코드 없음) |

참고 문서: RM0090 (Reference Manual), DS9405 (Datasheet), UM1670 (STM32F429I-DISC1 User Manual), PM0214 (Cortex-M4 Programming Manual)

---

## 0. 전체 흐름 한눈에 보기

```
 버튼 누름 ─▶ PF13 0→1 (상승 에지)
               │
               ▼
        EXTI13 인터럽트 발생 ─▶ EXTI15_10_IRQHandler()
                                  · 펜딩 비트 지우기
                                  · isWaiting = 1, lastTime = 지금 시각
               │
               ▼  (채터링으로 에지가 여러 번 와도 lastTime만 계속 갱신됨)
        SysTick 1ms마다 ─▶ SysTick_Handler()
                              · ms_ticks++
                              · Button_Process()
                                  └ 마지막 에지 후 20ms 지났고
                                    PF13이 여전히 1이면 → LED 토글
```

`main()`은 설정만 하고 `for(;;);`에서 아무것도 안 합니다. **모든 동작은 인터럽트 안에서** 일어납니다.

---

## 1. 준비물과 회로 연결

### 1-1. 준비물

| 준비물 | 설명 |
|---|---|
| STM32F429I-DISC1 보드 | 부트캠프 지급 보드 |
| USB 케이블 (Mini-B) | 보드 위쪽 **CN1 (ST-LINK)** 포트에 연결. 충전 전용 케이블은 안 됨 |
| LED 1개 + 저항 220~330Ω | PF12에 연결 |
| 택트 스위치(버튼) 1개 | PF13에 연결 |
| 브레드보드, 점퍼선 | 암-수(F-M) 점퍼선이 편함 |
| VS Code + STM32Cube for VS Code | CMake/Ninja 툴체인과 `STM32_Programmer_CLI`를 설치해 줌 |
| STM32 Build & Flash 확장 | 이 저장소의 [vscode-stm32-buttons](../vscode-stm32-buttons/) (빌드·굽기 버튼) |

> STM32F429I-DISC1에는 USB 포트가 두 개 있습니다. **CN1(Mini-B, ST-LINK)**은 굽기·디버그용이고, 반대쪽 CN6(Micro-B, USB OTG)은 STM32 자체 USB 기능용입니다. 이 실습은 **CN1 하나만** 씁니다.

### 1-2. 회로

보드 양옆의 확장 헤더(**P1, P2**)에 핀 이름이 실크로 인쇄되어 있습니다. `PF12`, `PF13`, `3V`, `GND`를 찾아서 연결합니다.

```
  [LED]                                   [버튼]

  PF12 ──[ 330Ω ]──▶|── GND               3V ──[ 버튼 ]── PF13
               (긴 다리 +)  (짧은 다리 −)                  (내부 Pull-Down 사용)
```

| 연결 | 설명 |
|---|---|
| PF12 → 저항 → LED 긴 다리(+), LED 짧은 다리(−) → GND | PF12가 1이면 LED 켜짐 |
| 3V → 버튼 한쪽, 버튼 다른 쪽 → PF13 | 누르면 PF13 = 1, 떼면 내부 Pull-Down 때문에 0 |

- 버튼은 **반드시 3V**에 연결하세요. 5V에 연결하면 안 됩니다.
- 버튼 쪽에는 외부 저항이 필요 없습니다. 코드에서 PF13의 **내부 Pull-Down**을 켜 두었기 때문에, 버튼을 떼면 핀이 0으로 안정됩니다.
- 4핀 택트 스위치는 **대각선 방향의 두 다리**를 쓰면 확실합니다 (같은 쪽 두 다리는 내부에서 이미 붙어 있는 경우가 많음).

> **참고**: DISC1 보드에서 PF12·PF13은 보드의 SDRAM 주소선(FMC_A6·A7)과도 연결되어 있습니다. 이 예제는 SDRAM을 초기화하지 않으므로 일반 GPIO로 써도 문제없습니다. 나중에 SDRAM을 쓰는 예제와 합칠 때는 다른 핀으로 옮겨야 합니다.

---

## 2. 빌드하고 보드에 굽기

### 2-1. 프로젝트 열기

VS Code에서 **`GPIOandInterrupt` 폴더 자체를 워크스페이스로 엽니다** (`파일` → `폴더 열기`). 저장소 최상위 폴더를 열면 빌드 버튼이 프로젝트를 못 찾습니다. 확장은 `CMakePresets.json`이 있는 폴더를 프로젝트로 인식합니다.

### 2-2. STM32 Build & Flash 확장 설치 (처음 한 번)

```powershell
cd vscode-stm32-buttons
.\install.ps1
```
설치 후 VS Code를 다시 로드(`Ctrl+Shift+P` → `Developer: Reload Window`)하면 상태바 왼쪽에 버튼이 생깁니다.

### 2-3. 빌드 · 굽기

| 버튼 (상태바 왼쪽) | 단축키 | 하는 일 |
|---|---|---|
| 🔧 **STM32 Build** | `Ctrl+Alt+B` | `cmake --preset Debug`(처음 한 번) → `cmake --build --preset Debug` |
| ⚡ **STM32 Flash** | `Ctrl+Alt+F` | 빌드 → `STM32_Programmer_CLI -c port=SWD -w GPIOandInterrupt.elf -v -rst` |

1. CN1에 USB를 연결합니다. 보드의 LCD와 전원 LED가 켜지면 정상입니다.
2. **⚡ STM32 Flash**를 누릅니다. 빌드 → 굽기 → 검증 → 리셋까지 한 번에 진행됩니다.
3. 터미널에 `File download complete`, `Download verified successfully`가 나오면 성공입니다.

확장을 쓰지 않고 터미널에서 직접 해도 됩니다.
```powershell
cmake --preset Debug
cmake --build --preset Debug
STM32_Programmer_CLI -c port=SWD -w build/Debug/GPIOandInterrupt.elf -v -rst
```

### 2-4. 동작 확인

| 동작 | 결과 |
|---|---|
| 처음 전원 켬 | LED 꺼짐 |
| 버튼 한 번 누름 | LED 켜짐 |
| 다시 한 번 누름 | LED 꺼짐 |
| 버튼을 꾹 누르고 있음 | 누른 순간 한 번만 바뀜 (떼거나 계속 눌러도 그대로) |

> 굽고 나면 원래 들어 있던 LCD 데모 프로그램은 지워지고 화면이 하얗거나 꺼진 상태가 됩니다. 정상입니다.

---

## 3. 코드 따라가기 ([main.c](Src/main.c))

### 3-1. 클럭 켜기

```c
RCC->AHB1ENR |= GPIOFEN;    // bit 5  : GPIOF 클럭
RCC->APB2ENR |= SYSCFGEN;   // bit 14 : SYSCFG 클럭
```
STM32는 전력을 아끼려고 리셋 직후 주변장치 클럭이 **모두 꺼져** 있습니다. 클럭을 켜지 않으면 레지스터에 써도 반영되지 않습니다. EXTI 핀 선택을 SYSCFG가 담당하기 때문에 SYSCFG 클럭도 켭니다.

### 3-2. GPIO 설정: PF12 출력, PF13 입력 + Pull-Down

핀 n은 MODER·PUPDR에서 2비트 `[2n+1:2n]`을 씁니다. 그래서 코드에 `(pin * 2)`가 나옵니다.

```c
GPIOF->MODER &= ~(0b11U << (LED_PIN * 2));   // PF12 [25:24] 지우기
GPIOF->MODER |=  (0b01U << (LED_PIN * 2));   // 01 = 출력

GPIOF->MODER &= ~(0b11U << (BTN_PIN * 2));   // PF13 [27:26] = 00 = 입력
GPIOF->PUPDR &= ~(0b11U << (BTN_PIN * 2));
GPIOF->PUPDR |=  (0b10U << (BTN_PIN * 2));   // 10 = Pull-Down
```

| 레지스터 | 값 | 의미 |
|---|---|---|
| MODER | `00` 입력 / `01` 출력 / `10` AF / `11` 아날로그 | |
| PUPDR | `00` 없음 / `01` Pull-Up / `10` Pull-Down | |

비트 필드는 항상 **먼저 지우고(`&= ~mask`) 그다음 쓰기(`|=`)** 순서입니다. 그래야 같은 레지스터의 다른 핀 설정이 유지됩니다.

### 3-3. EXTI 설정: PF13 → EXTI13

EXTI 라인 13번은 PA13, PB13, …, PF13 중 **하나만** 연결할 수 있고, 어느 포트를 쓸지는 SYSCFG가 정합니다.

```c
SYSCFG->EXTICR[3] &= ~(0b1111U << ((BTN_PIN % 4) * 4));
SYSCFG->EXTICR[3] |=  (0b0101U << ((BTN_PIN % 4) * 4));  // 0101 = 포트 F

EXTI->IMR  |= PIN(BTN_PIN);   // 라인 13 인터럽트 허용 (mask 해제)
EXTI->RTSR |= PIN(BTN_PIN);   // 상승 에지(0→1)에서 발생
```

| 계산 | 값 |
|---|---|
| 어느 EXTICR? | 한 레지스터에 4개 라인씩 → `13 / 4 = 3` → **EXTICR[3]** (= RM0090의 SYSCFG_EXTICR4) |
| 몇 번째 비트? | `(13 % 4) × 4 = 4` → **[7:4]** |
| 포트 F 코드 | A=0000, B=0001, … **F=0101** |

버튼이 3V 쪽에 연결되어 있어서 **누르는 순간 0→1**이 됩니다. 그래서 상승 에지(RTSR)를 씁니다.

### 3-4. SysTick: 1ms 타이머

```c
SYSTICK->LOAD = 16000 - 1;               // 16MHz / 16000 = 1kHz → 1ms
SYSTICK->VAL  = 0;                       // 현재 카운트 초기화
SYSTICK->CTRL = PIN(0) | PIN(1) | PIN(2);
```

| CTRL 비트 | 이름 | 의미 |
|---|---|---|
| 0 | ENABLE | 카운터 시작 |
| 1 | TICKINT | 0이 될 때마다 `SysTick_Handler` 호출 |
| 2 | CLKSOURCE | CPU 클럭(16MHz) 사용 |

SysTick은 STM32 주변장치가 아니라 **Cortex-M4 코어 타이머**라서 RM0090이 아니라 **PM0214 4.5절**에 나옵니다. 카운터가 `LOAD → 0`까지 내려가므로 `16000 - 1`을 넣어야 정확히 16000클럭입니다.

### 3-5. NVIC: 인터럽트 컨트롤러에서 허용

```c
NVIC->ISER[1] = PIN(EXTI15_10_POS - 32);   // IRQ 40 → ISER[1] bit 8
```
EXTI에서 허용해도 **NVIC에서 한 번 더 허용**해야 CPU까지 인터럽트가 전달됩니다. EXTI10~15는 하나의 IRQ(40번, `EXTI15_10_IRQn`)를 공유합니다. ISER 레지스터 하나가 32개씩 담당하므로 `40 / 32 = 1` → ISER[1], `40 % 32 = 8` → bit 8입니다. IRQ 번호는 RM0090의 벡터 테이블(10장 Interrupts and events)에서 확인합니다.

### 3-6. 인터럽트 핸들러

```c
void EXTI15_10_IRQHandler(void) {
    EXTI->PR = PIN(BTN_PIN);   // 펜딩 비트 지우기 (1을 써야 지워짐)
    isWaiting = 1;
    lastTime  = ms_ticks;
}
```
- 함수 이름은 [startup_stm32f429xx.S](Src/startup_stm32f429xx.S)의 벡터 테이블 이름과 **글자 하나까지 같아야** 합니다. 다르면 기본 핸들러(무한 루프)로 빠집니다.
- **PR을 지우지 않으면** 핸들러가 끝나자마자 다시 호출되어 프로그램이 핸들러에서 빠져나오지 못합니다. PR은 `1`을 써야 지워지는(rc_w1) 레지스터라 `|=`가 아니라 `=`로 씁니다.
- 핸들러에서 LED를 바로 바꾸지 않고 "버튼이 눌린 것 같다"는 표시만 남깁니다.

### 3-7. 디바운스 (채터링 제거)

```c
void Button_Process(void) {          // SysTick_Handler에서 1ms마다 호출
    if (isWaiting && ms_ticks - lastTime >= 20) {
        isWaiting = 0;
        if (GPIOF->IDR & PIN(BTN_PIN)) {                      // 20ms 뒤에도 눌려 있으면
            if (GPIOF->ODR & PIN(LED_PIN)) GPIOF->BSRR = BR(LED_PIN); // OFF
            else                           GPIOF->BSRR = BS(LED_PIN); // ON
        }
    }
}
```

기계식 버튼은 누르는 순간 접점이 수 ms 동안 붙었다 떨어졌다 하면서 **에지가 여러 번** 생깁니다. 이걸 그대로 쓰면 한 번 눌렀는데 LED가 여러 번 토글됩니다.

```
PF13  ___|‾|_|‾‾|_|‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾
         ↑  ↑   ↑                 ↑
       에지마다 lastTime 갱신    마지막 에지 + 20ms → IDR 읽기 = 1 → 토글 1번
```

- 에지가 올 때마다 `lastTime`이 갱신되므로, **떨림이 완전히 멈추고 20ms가 지나야** 판단합니다.
- 그때 핀이 1이면 진짜로 누른 것, 0이면 잡음으로 보고 무시합니다.
- **BSRR**은 하위 16비트에 1을 쓰면 Set, 상위 16비트에 1을 쓰면 Reset입니다 (`BS(n)` = `1 << n`, `BR(n)` = `1 << (n+16)`). ODR을 읽고-수정하고-쓰는 대신 한 번에 쓰므로 인터럽트 중간에 끼어들어도 안전합니다.
- `ms_ticks`, `isWaiting`, `lastTime`은 인터럽트에서 바뀌는 변수라 **`volatile`**로 선언했습니다.

---

## 4. 레지스터 정리 ([main.h](Src/main.h))

### 4-1. 주소

| 주변장치 | 버스 | Base 주소 | 확인 문서 |
|---|---|---|---|
| RCC | AHB1 | `0x4002 3800` | RM0090 2.3 Memory map |
| GPIOF | AHB1 | `0x4002 1400` | RM0090 2.3 |
| SYSCFG | APB2 | `0x4001 3800` | RM0090 2.3 |
| EXTI | APB2 | `0x4001 3C00` | RM0090 2.3 |
| SysTick | Cortex-M4 | `0xE000 E010` | PM0214 4.5 |
| NVIC | Cortex-M4 | `0xE000 E100` | PM0214 4.3 |

### 4-2. 구조체로 레지스터 묶기

```c
typedef struct {
    volatile uint32_t MODER;    // 0x00
    volatile uint32_t OTYPER;   // 0x04
    volatile uint32_t OSPEEDER; // 0x08
    volatile uint32_t PUPDR;    // 0x0C
    volatile uint32_t IDR;      // 0x10
    volatile uint32_t ODR;      // 0x14
    volatile uint32_t BSRR;     // 0x18
    ...
} GPIOx_t;

#define GPIOF ((GPIOx_t *) 0x40021400)
```
멤버 하나가 4바이트이므로 **선언 순서가 곧 오프셋**입니다. 그래서 `GPIOF->PUPDR`은 `0x4002 1400 + 0x0C` 주소를 가리킵니다. 중간에 비어 있는(reserved) 주소는 `RES0`, `RES1[2]` 같은 더미 멤버로 자리를 채웁니다. 이걸 빠뜨리면 뒤쪽 레지스터 주소가 전부 밀립니다. RCC의 `AHB1ENR`(0x30), `APB2ENR`(0x44)가 대표적입니다.

### 4-3. 사용하는 비트 요약

| 레지스터 | 비트 | 값 | 의미 |
|---|---|---|---|
| RCC_AHB1ENR | 5 `GPIOFEN` | 1 | GPIOF 클럭 |
| RCC_APB2ENR | 14 `SYSCFGEN` | 1 | SYSCFG 클럭 |
| GPIOF_MODER | [25:24] / [27:26] | `01` / `00` | PF12 출력 / PF13 입력 |
| GPIOF_PUPDR | [27:26] | `10` | PF13 Pull-Down |
| SYSCFG_EXTICR4 | [7:4] | `0101` | EXTI13 ← 포트 F |
| EXTI_IMR / RTSR | 13 | 1 | 라인 13 허용 / 상승 에지 |
| EXTI_PR | 13 | 1 쓰기 | 펜딩 지우기 |
| NVIC_ISER1 | 8 | 1 | IRQ 40 (EXTI15_10) 허용 |
| SysTick LOAD / CTRL | – | `15999` / `0x7` | 1ms, 인터럽트, CPU 클럭 |

---

## 5. 디버거로 레지스터 확인하기

`for(;;);` 줄에 브레이크포인트를 걸고 Debug Console에서 확인합니다.

```
x/1wx 0x40023830    # RCC_AHB1ENR   → bit 5 = 1
x/1wx 0x40023844    # RCC_APB2ENR   → bit 14 = 1
x/1wx 0x40021400    # GPIOF_MODER   → 0x0100 0000 (PF12만 출력)
x/1wx 0x4002140C    # GPIOF_PUPDR   → 0x0800 0000 (PF13 Pull-Down)
x/1wx 0x40013814    # SYSCFG_EXTICR4 → 0x0000 0050
x/2wx 0x40013C00    # EXTI_IMR, EXTI_EMR → IMR = 0x0000 2000
```

`EXTI15_10_IRQHandler`에 브레이크포인트를 걸고 버튼을 누르면 멈추는지 보는 것도 좋은 확인 방법입니다.

---

## 6. 안 될 때 체크리스트

| 증상 | 확인할 것 |
|---|---|
| 굽기가 안 됨 (`No STM32 target found`) | CN1에 꽂았는지, 데이터 케이블인지, ST-LINK 드라이버(STSW-LINK009) 설치 여부 |
| 빌드 버튼이 안 보임 | `GPIOandInterrupt` 폴더를 워크스페이스로 열었는지, 확장 설치 후 Reload 했는지 |
| LED가 아예 안 켜짐 | LED 방향(긴 다리가 PF12 쪽), 저항 연결, GND 연결 |
| 버튼을 눌러도 반응 없음 | 버튼이 **3V**와 PF13 사이에 있는지, 대각선 다리를 썼는지 |
| 한 번 눌렀는데 여러 번 깜빡임 | 디바운스 시간(20)을 30~50으로 늘려 보기 |
| 버튼을 안 눌러도 혼자 바뀜 | PUPDR Pull-Down 설정 확인, 점퍼선 접촉 확인 |
| 프로그램이 멈춘 것 같음 | 핸들러 이름 오타, `EXTI->PR` 지우기 누락 |

---

## 7. 더 해 보기

- **보드 내장 LED로 바꾸기**: DISC1에는 **LD3(PG13, 초록)**, **LD4(PG14, 빨강)**가 있습니다. `GPIOG_BASE`(`AHB1_BASE + 0x1800`)와 `GPIOGEN`(AHB1ENR bit 6)을 추가하면 외부 LED 없이도 해 볼 수 있습니다.
- **보드 내장 버튼으로 바꾸기**: 파란 USER 버튼 **B1은 PA0**에 연결되어 있습니다. EXTI0 → `EXTI0_IRQHandler`(IRQ 6), EXTICR[0] [3:0] = `0000`(포트 A)으로 바꿔야 합니다.
- **하강 에지 추가**: `EXTI->FTSR`도 켜서 버튼을 뗄 때도 동작하게 만들어 보기
- **`My_Delay()` 써 보기**: `main()`의 `for(;;)` 안에서 `My_Delay(500)`으로 다른 LED를 깜빡이면서, 버튼 인터럽트가 동시에 동작하는지 확인

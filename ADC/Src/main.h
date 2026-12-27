#pragma once

// Include
#include <stdint.h>

// Structures
typedef struct {
    volatile uint32_t CR;
    volatile uint32_t PLLCFGR;
    volatile uint32_t CFGR;
    volatile uint32_t CIR;
    volatile uint32_t AHB1RSTR;
    volatile uint32_t AHB2RSTR;
    volatile uint32_t AHB3RSTR;
    uint32_t RES0;
    volatile uint32_t APB1RSTR;
    volatile uint32_t APB2RSTR;
    uint32_t RES1[2];
    volatile uint32_t AHB1ENR;   // 0: GPIOA, 2: GPIOC, 22: DMA2
    volatile uint32_t AHB2ENR;
    volatile uint32_t AHB3ENR;
    uint32_t RES2;
    volatile uint32_t APB1ENR;   // 0: TIM2
    volatile uint32_t APB2ENR;   // 8: ADC1
    uint32_t RES3[2];
}RCC_t;

typedef struct {
    volatile uint32_t MODER;     // 00: 입력, 01: 출력, 10: AF, 11: Analog
    volatile uint32_t OTYPER;
    volatile uint32_t OSPEEDR;
    volatile uint32_t PUPDR;
    volatile uint32_t IDR;
    volatile uint32_t ODR;
    volatile uint32_t BSRR;
    volatile uint32_t LCKR;
    volatile uint32_t AFR[2];    // AFR[0]: 핀 0~7, AFR[1]: 핀 8~15
}GPIOx_t;

typedef struct {
    volatile uint32_t SR;        // 1: EOC
    volatile uint32_t CR1;       // 8: SCAN, [25:24]: 해상도
    volatile uint32_t CR2;       // 0: ADON, 1: CONT, 8: DMA, 9: DDS, 30: SWSTART
    volatile uint32_t SMPR1;     // 채널 10~18, 채널 13: [11:9]
    volatile uint32_t SMPR2;     // 채널 0~9, 채널 0: [2:0]
    volatile uint32_t JOFR[4];
    volatile uint32_t HTR;
    volatile uint32_t LTR;
    volatile uint32_t SQR1;      // [23:20]: L (변환 개수 - 1)
    volatile uint32_t SQR2;
    volatile uint32_t SQR3;      // [4:0]: 첫 번째 채널
    volatile uint32_t JSQR;
    volatile uint32_t JDR[4];
    volatile uint32_t DR;        // 변환 결과
}ADCx_t;

typedef struct {
    volatile uint32_t SR;        // 7: TXE
    volatile uint32_t DR;
    volatile uint32_t BRR;
    volatile uint32_t CR1;       // 3: TE, 13: UE
    volatile uint32_t CR2;
    volatile uint32_t CR3;
    volatile uint32_t GTPR;
}USART_t;

// Base address
#define APB1_BASE        0x40000000
#define APB2_BASE        0x40010000
#define AHB1_BASE        0x40020000

#define ADC1_BASE        (APB2_BASE   + 0x2000)
#define GPIOA_BASE       (AHB1_BASE   + 0x0000)
#define GPIOC_BASE       (AHB1_BASE   + 0x0800)
#define USART1_BASE      (APB2_BASE   + 0x1000)
#define RCC_BASE         (AHB1_BASE   + 0x3800)

// Peripheral
#define ADC1             ((ADCx_t *)  ADC1_BASE)
#define GPIOA            ((GPIOx_t *) GPIOA_BASE)
#define GPIOC            ((GPIOx_t *) GPIOC_BASE)
#define USART1           ((USART_t *) USART1_BASE)
#define RCC              ((RCC_t *)   RCC_BASE)

// Bit
#define PIN(n)           (1U << (n))
#define BS(n)            (1U << (n))
#define BR(n)            (1U << ((n) + 16))

// Clock enable
#define GPIOAEN          PIN(0)      // AHB1ENR
#define GPIOCEN          PIN(2)      // AHB1ENR
#define ADC1EN           PIN(8)      // APB2ENR
#define USART1EN         PIN(4)      // APB2ENR

// IRQ number
#define DMA2S0_POS       56

// Pin
#define VR_PIN           3           // PC3, ADC1 채널 13
#define VR_CH            13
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
    volatile uint32_t AHB1ENR; // 5:  GPIOF 
    volatile uint32_t AHB2ENR;
    volatile uint32_t AHB3ENR;        
    uint32_t RES2;    
    volatile uint32_t APB1ENR;
    volatile uint32_t APB2ENR; // 14: SYSCFG
    uint32_t RES3[2];
}RCC_t;

typedef struct {
    volatile uint32_t MODER;     // 12: 01(output), 13: 00(input)
    volatile uint32_t OTYPER;
    volatile uint32_t OSPEEDER;
    volatile uint32_t PUPDR;     // 13: 10(pull-down)
    volatile uint32_t IDR;       // 13
    volatile uint32_t ODR;       // 12
    volatile uint32_t BSRR;      // 12
    volatile uint32_t LCKR;
    volatile uint32_t AFR[2];
}GPIOx_t;

typedef struct {
    volatile uint32_t MEMRMP;
    volatile uint32_t PMC;
    volatile uint32_t EXTICR[4]; // EXTICR[3] => [7:4] : 0101 (PF[13])
    uint32_t RES0[2];
    volatile uint32_t CMPCR;
    uint32_t RES1[2];         
    volatile uint32_t CFGR;
}SYSCFG_t;

typedef struct {
    volatile uint32_t IMR;    // 13?
    volatile uint32_t EMR;
    volatile uint32_t RTSR;   // 13?
    volatile uint32_t FTSR;
    volatile uint32_t SWIER;
    volatile uint32_t PR;     // 13
}EXTI_t;

typedef struct {
    volatile uint32_t CTRL; 
    volatile uint32_t LOAD; 
    volatile uint32_t VAL; 
    volatile uint32_t CALIB;
}SYSTICK_t;

typedef struct {
    volatile uint32_t ISER[8]; uint32_t RES0[24]; // ISER[1] = (1 << 8); 40
    volatile uint32_t ICER[8]; uint32_t RES1[24]; 
    volatile uint32_t ISPR[8]; uint32_t RES2[24]; 
    volatile uint32_t ICPR[8]; uint32_t RES3[24]; 
    volatile uint32_t IABR[8]; uint32_t RES4[56]; 
    volatile uint8_t IPR[240];
}NVIC_t;

// Define
#define AHB1_BASE        0x40020000
#define APB2_BASE        0x40010000
#define SYSCRS_BASE      0xE000E000

#define RCC_BASE         (AHB1_BASE + 0x3800)
#define GPIOF_BASE       (AHB1_BASE + 0x1400)
#define SYSCFG_BASE      (APB2_BASE + 0x3800)
#define EXTI_BASE        (APB2_BASE + 0x3C00)
#define SYSTICK_BASE     (SYSCRS_BASE + 0x0010)
#define NVIC_BASE        (SYSCRS_BASE + 0x0100)

#define RCC              ((RCC_t *)     RCC_BASE)
#define GPIOF            ((GPIOx_t *)   GPIOF_BASE)
#define SYSCFG           ((SYSCFG_t *)  SYSCFG_BASE)
#define EXTI             ((EXTI_t *)    EXTI_BASE)
#define SYSTICK          ((SYSTICK_t *) SYSTICK_BASE)
#define NVIC             ((NVIC_t *)    NVIC_BASE)

#define PIN(n)           (1U << (n))
#define BS(n)            (1U << (n))
#define BR(n)            (1U << ((n) + 16))

#define GPIOFEN          PIN(5)
#define SYSCFGEN         PIN(14)
#define LED_PIN          12
#define BTN_PIN          13
#define EXTI15_10_POS    40

extern volatile uint32_t ms_ticks;

// Functions
void EXTI15_10_IRQHandler(void);
void Button_Process(void);
void SysTick_Handler(void);
void My_Delay(uint32_t ms);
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
    volatile uint32_t AHB1ENR;   // 0:  GPIOA
    volatile uint32_t AHB2ENR;
    volatile uint32_t AHB3ENR;        
    uint32_t RES2;    
    volatile uint32_t APB1ENR;
    volatile uint32_t APB2ENR;
    uint32_t RES3[2];
}RCC_t;

typedef struct {
    volatile uint32_t MODER;     // 5: 10(AF)
    volatile uint32_t OTYPER;
    volatile uint32_t OSPEEDER;
    volatile uint32_t PUPDR;     
    volatile uint32_t IDR;       
    volatile uint32_t ODR;       
    volatile uint32_t BSRR;      
    volatile uint32_t LCKR;
    volatile uint32_t AFR[2];    // 0x1: AFR[0][23:20]
}GPIOx_t;

typedef struct {
    volatile uint32_t CR1;       // 0: CEN, 7: ARPE
    volatile uint32_t CR2;  
    volatile uint32_t SMCR;  
    volatile uint32_t DIER;      // 0: UIE
    volatile uint32_t SR;        // 0: UIF
    volatile uint32_t EGR;       // 0: UG
    volatile uint32_t CCMR1;     // 00: CC1S[1:0], 1: OC1PE[3], 110: OC1M[6:4]
    volatile uint32_t CCMR2;  
    volatile uint32_t CCER;      // 0: CC1E
    volatile uint32_t CNT;  
    volatile uint32_t PSC;       // 16 - 1  => 15
    volatile uint32_t ARR;       // 1,000 - 1 => 999
    volatile uint32_t RCR;       
    volatile uint32_t CCR[4];    // CCR[0] = CCR1
    volatile uint32_t BDTR;      
    volatile uint32_t DCR;  
    volatile uint32_t DMAR;  
    volatile uint32_t OR;        // TIM2, 5, 11 전용
}TIMx_t;

// Define
#define AHB1_BASE        0x40020000
#define APB1_BASE        0x40000000

#define RCC_BASE         (AHB1_BASE + 0x3800)
#define GPIOA_BASE       (AHB1_BASE + 0x0000)
#define TIM2_BASE        (APB1_BASE + 0x0000)

#define RCC              ((RCC_t *)   RCC_BASE)
#define GPIOA            ((GPIOx_t *) GPIOA_BASE)
#define TIM2             ((TIMx_t *)  TIM2_BASE)

#define PIN(n)           (1U << (n))
#define BS(n)            (1U << (n))
#define BR(n)            (1U << ((n) + 16))

#define GPIOAEN          PIN(0)
#define TIM2EN           PIN(0)
#define LED_PIN          5

// Functions
static void Wait_Period(void);
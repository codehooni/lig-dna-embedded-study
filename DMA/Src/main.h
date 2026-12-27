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
    volatile uint32_t AHB1ENR;
    volatile uint32_t AHB2ENR;
    volatile uint32_t AHB3ENR;        
    uint32_t RES2;    
    volatile uint32_t APB1ENR;
    volatile uint32_t APB2ENR;
    uint32_t RES3[2];
}RCC_t;

typedef struct {
    volatile uint32_t CR;    // 0: EN, [7:6]: DIR, 9: PINC, 10: MINC [12:11]: PSIZE, [14:13]: MSIZE
    volatile uint32_t NDTR;  // 옮길 개수
    volatile uint32_t PAR;   // 여기서는 원본 주소
    volatile uint32_t M0AR;  // 여기서는 목적지 주소
    volatile uint32_t M1AR;
    volatile uint32_t FCR;   // 2: DMDIS
}DMA_Stream_t;

typedef struct {
    volatile uint32_t LISR;  // 5: 스트림 0 전송 완료(TCIF0)
    volatile uint32_t HISR;
    volatile uint32_t LIFCR; // 1을 써서 플래그 지우기
    volatile uint32_t HIFCR;
    DMA_Stream_t      S[8];
}DMA_t;

typedef struct {
    volatile uint32_t ISER[8]; uint32_t RES0[24];
    volatile uint32_t ICER[8]; uint32_t RES1[24]; 
    volatile uint32_t ISPR[8]; uint32_t RES2[24]; 
    volatile uint32_t ICPR[8]; uint32_t RES3[24]; 
    volatile uint32_t IABR[8]; uint32_t RES4[56]; 
    volatile uint8_t IPR[240];
}NVIC_t;

#define AHB1_BASE        0x40020000
#define SYSCRS_BASE      0xE000E000

#define RCC_BASE         (AHB1_BASE   + 0x3800)
#define DMA2_BASE        (AHB1_BASE   + 0x6400)
#define NVIC_BASE        (SYSCRS_BASE + 0x0100)

#define RCC              ((RCC_t *)   RCC_BASE)
#define DMA2             ((DMA_t *)   DMA2_BASE)
#define NVIC             ((NVIC_t *)  NVIC_BASE)

#define PIN(n)           (1U << (n))

#define DMA2EN           PIN(22)
#define DMA2S0_POS       56
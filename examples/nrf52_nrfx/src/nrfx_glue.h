// The application's nrfx glue. nrfx 4 ships only templates/nrfx_glue.h, which the
// integrator copies into the application and fills in; this is that file for the
// bare-metal nRF52840: every macro the template declares is defined against the
// Cortex-M4 intrinsics CMSIS exposes (core_cm4.h, via the MDK's nrf.h).
#ifndef NRFX_GLUE_H__
#define NRFX_GLUE_H__

#include <stdint.h>

#include "nrf.h"

#ifdef __cplusplus
extern "C" {
#endif

/** @brief Atomic 32-bit unsigned type. GCC lowers the __atomic builtins below to the
 * Cortex-M4 LDREX/STREX instructions for aligned 32-bit accesses, so no spinlock
 * library is needed. */
typedef uint32_t nrfx_atomic_t;

/** @brief Macro for placing a runtime assertion. Assertions are compiled out: the
 * firmware runs in Renode with no console to report a failed assert on. */
#define NRFX_ASSERT(expression) ((void)0)

/** @brief Macro for placing a compile time assertion. */
#define NRFX_STATIC_ASSERT(expression) _Static_assert((expression), "nrfx static assert")

/** @brief Macro for setting the priority of a specific IRQ. */
#define NRFX_IRQ_PRIORITY_SET(irq_number, priority) NVIC_SetPriority((irq_number), (priority))

/** @brief Macro for enabling a specific IRQ. */
#define NRFX_IRQ_ENABLE(irq_number) NVIC_EnableIRQ((irq_number))

/** @brief Macro for checking if a specific IRQ is enabled. */
#define NRFX_IRQ_IS_ENABLED(irq_number) NVIC_GetEnableIRQ((irq_number))

/** @brief Macro for disabling a specific IRQ. */
#define NRFX_IRQ_DISABLE(irq_number) NVIC_DisableIRQ((irq_number))

/** @brief Macro for setting a specific IRQ as pending. */
#define NRFX_IRQ_PENDING_SET(irq_number) NVIC_SetPendingIRQ((irq_number))

/** @brief Macro for clearing the pending status of a specific IRQ. */
#define NRFX_IRQ_PENDING_CLEAR(irq_number) NVIC_ClearPendingIRQ((irq_number))

/** @brief Macro for checking the pending status of a specific IRQ. */
#define NRFX_IRQ_IS_PENDING(irq_number) NVIC_GetPendingIRQ((irq_number))

/** @brief Macro for entering into a critical section: opens a block, saves PRIMASK
 * and masks interrupts. Every ENTER is paired with a closing NRFX_CRITICAL_SECTION_EXIT(),
 * so the saved state lives in that block's scope and pairs cannot collide. */
#define NRFX_CRITICAL_SECTION_ENTER() \
  {                                   \
    uint32_t nrfx_glue_primask = __get_PRIMASK(); \
    __disable_irq();

/** @brief Macro for exiting from a critical section: restores PRIMASK and closes the
 * block opened by NRFX_CRITICAL_SECTION_ENTER(). */
#define NRFX_CRITICAL_SECTION_EXIT() \
    __set_PRIMASK(nrfx_glue_primask); \
  }

/** @brief The DWT cycle counter is not programmed by this firmware, so the delay
 * falls back to nrfx_coredep's loop-based timing. */
#define NRFX_COREDEP_DELAY_DWT_BASED 0

/** @brief Macro for delaying the code execution for at least the specified time.
 * A calibrated instruction loop: good enough for the driver's short busy waits
 * (each iteration is a few cycles at -O2, hence the conservative divisor). */
#define NRFX_DELAY_US(us_time)                     \
  do {                                             \
    uint32_t nrfx_glue_iterations =                \
        ((uint64_t)SystemCoreClock / 1000000UL) *  \
        (uint32_t)(us_time) / 6UL;                 \
    while (nrfx_glue_iterations-- != 0U) {         \
      __NOP();                                     \
    }                                              \
  } while (0)

/** @brief Atomic store-and-return-previous. */
#define NRFX_ATOMIC_FETCH_STORE(p_data, value) \
  __atomic_exchange_n((p_data), (value), __ATOMIC_SEQ_CST)

/** @brief Atomic bitwise OR-and-return-previous. */
#define NRFX_ATOMIC_FETCH_OR(p_data, value) \
  __atomic_fetch_or((p_data), (value), __ATOMIC_SEQ_CST)

/** @brief Atomic bitwise AND-and-return-previous. */
#define NRFX_ATOMIC_FETCH_AND(p_data, value) \
  __atomic_fetch_and((p_data), (value), __ATOMIC_SEQ_CST)

/** @brief Atomic bitwise XOR-and-return-previous. */
#define NRFX_ATOMIC_FETCH_XOR(p_data, value) \
  __atomic_fetch_xor((p_data), (value), __ATOMIC_SEQ_CST)

/** @brief Atomic add-and-return-previous. */
#define NRFX_ATOMIC_FETCH_ADD(p_data, value) \
  __atomic_fetch_add((p_data), (value), __ATOMIC_SEQ_CST)

/** @brief Atomic subtract-and-return-previous. */
#define NRFX_ATOMIC_FETCH_SUB(p_data, value) \
  __atomic_fetch_sub((p_data), (value), __ATOMIC_SEQ_CST)

/** @brief Atomic compare-and-swap: stores @p new_value at @p p_data only if the
 * location still holds @p old_value, and returns whether it did. */
#define NRFX_ATOMIC_CAS(p_data, old_value, new_value)     \
  __extension__({                                         \
    nrfx_atomic_t nrfx_glue_expected = (old_value);       \
    __atomic_compare_exchange_n((p_data),                 \
                                &nrfx_glue_expected,      \
                                (new_value),              \
                                false,                    \
                                __ATOMIC_SEQ_CST,         \
                                __ATOMIC_SEQ_CST);        \
  })

/** @brief Macro for counting leading zeros. */
#define NRFX_CLZ(value) ((uint32_t)__builtin_clz((uint32_t)(value)))

/** @brief Macro for counting trailing zeros. */
#define NRFX_CTZ(value) ((uint32_t)__builtin_ctz((uint32_t)(value)))

/** @brief The Cortex-M4 always completes its event-register writes, but the readback
 * costs nothing on an emulator run and matches the template's default. */
#define NRFX_EVENT_READBACK_ENABLED 1

#ifdef __cplusplus
}
#endif

#endif // NRFX_GLUE_H__

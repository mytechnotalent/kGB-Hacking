;
; FILE: oam_dma.asm
;
; DESCRIPTION:
; OAM DMA support. The DMA routine must run from high RAM because the bus is
; busy during the transfer. A template is copied into HRAM at boot and called
; once per frame to copy the shadow OAM into real OAM.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "hardware.inc"
INCLUDE "constants.inc"

SECTION "OAM DMA", ROM0                                ; code section

;
; @brief   Copies the OAM DMA routine into high RAM.
;
; @details Copies OAMDMA_LEN bytes of the DMA template into HRAM at hOAMDMA
;          so it can be called each frame while the DMA bus is busy.
;
; @param   None
; @retval  None
;
Install_OAMDMA::
.Install_OAMDMA_Init:
  ld   hl, OAMDMA_Template                            ; load the template source address
  ld   c, LOW(hOAMDMA)                                ; load the HRAM destination low byte
  ld   b, OAMDMA_LEN                                  ; load the number of bytes to copy
.Install_OAMDMA_Loop:
  ld   a, [hl+]                                       ; load a template byte, advance source
  ldh  [c], a                                         ; store the byte into HRAM
  inc  c                                              ; advance the HRAM destination
  dec  b                                              ; decrement the byte counter
  jr   nz, .Install_OAMDMA_Loop                       ; loop until the routine is copied
.Install_OAMDMA_Return:
  ret                                                 ; return to caller

;
; The DMA template. Starts the transfer from the shadow OAM page, then waits
; for it to finish. Copied verbatim into HRAM by Install_OAMDMA.
;
OAMDMA_Template:
  ld   a, HIGH(wShadowOAM)                            ; load the shadow OAM page number
  ldh  [rDMA], a                                      ; start the OAM DMA transfer
  ld   a, 40                                          ; load the wait counter
.OAMDMA_Template_Wait:
  dec  a                                              ; decrement the wait counter
  jr   nz, .OAMDMA_Template_Wait                      ; loop until the transfer completes
  ret                                                 ; return to caller
OAMDMA_Template_End:
DEF OAMDMA_LEN EQU OAMDMA_Template_End - OAMDMA_Template

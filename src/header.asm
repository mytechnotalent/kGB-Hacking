;
; FILE: header.asm
;
; DESCRIPTION:
; kGB cartridge header. The CPU begins at $0100; execution jumps to the
; program start. rgbfix fills in the Nintendo logo and the header checksums.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

SECTION "Header", ROM0[$0100]
  nop                                                 ; required no-op before the jump
  jp   Start                                          ; jump to the program start
  ds   $0150 - @, $00                                 ; reserve the rest of the header

SECTION "VBlank Interrupt", ROM0[$0040]
  jp   VBlank_Handler                                 ; jump to the VBlank handler

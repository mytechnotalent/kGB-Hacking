;
; FILE: input.asm
;
; DESCRIPTION:
; kGB joypad reader. Reads the d-pad and the buttons and combines them into a
; single active-high bitmask stored in work RAM.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "hardware.inc"
INCLUDE "constants.inc"

SECTION "Input", ROM0                                 ; code section

;
; @brief   Reads the joypad into wInput.
;
; @details Selects the d-pad, reads and inverts it into the high nibble, then
;          selects the buttons and reads them into the low nibble. The result
;          is active-high (1 = pressed) and is stored in wInput.
;
; @param   None
; @retval  None
;
Read_Input::
.Read_Input_Select_Dpad:
  ld   a, P1F_DPAD                                    ; select the d-pad group
  ldh  [rP1], a                                       ; write the selection to the joypad register
.Read_Input_Read_Dpad:
  ldh  a, [rP1]                                       ; dummy read to let the lines settle
  ldh  a, [rP1]                                       ; read the d-pad lines
  cpl                                                 ; invert so a pressed key reads as 1
  and  $0F                                            ; keep the four d-pad bits
  swap a                                              ; move the d-pad bits to the high nibble
  ld   b, a                                           ; save the d-pad bits
.Read_Input_Select_Buttons:
  ld   a, P1F_BUTTONS                                 ; select the button group
  ldh  [rP1], a                                       ; write the selection to the joypad register
.Read_Input_Read_Buttons:
  ldh  a, [rP1]                                       ; dummy read to let the lines settle
  ldh  a, [rP1]                                       ; dummy read to let the lines settle
  ldh  a, [rP1]                                       ; dummy read to let the lines settle
  ldh  a, [rP1]                                       ; read the button lines
  cpl                                                 ; invert so a pressed key reads as 1
  and  $0F                                            ; keep the four button bits
  or   b                                              ; combine with the d-pad bits
  ld   [wInput], a                                    ; store the combined bitmask
.Read_Input_Deselect:
  ld   a, P1F_NONE                                    ; deselect both groups
  ldh  [rP1], a                                       ; write the deselection to the joypad register
.Read_Input_Return:
  ret                                                 ; return to caller

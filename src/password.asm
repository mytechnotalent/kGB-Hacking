;
; FILE: password.asm
;
; DESCRIPTION:
; kGB level password. A password is four bytes: the level, score and health
; each exclusive-ored with a key, followed by a checksum byte. Make_Password
; builds one from the current progress; Check_Password validates one and, when
; valid, restores the progress it encodes.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "Password", ROM0                              ; code section

;
; @brief   Builds the password for the current progress.
;
; @details Exclusive-ors the level, score and health with their keys into the
;          first three password bytes, then stores a checksum of those three
;          bytes plus the checksum key in the fourth byte.
;
; @param   None
; @retval  None
;
Make_Password::
.Make_Password_Level:
  ld   a, [wLevel]                                    ; load the level
  xor  a, PW_KEY0                                     ; obfuscate with the level key
  ld   [wPassword + 0], a                             ; store password byte 0
  ld   c, a                                           ; start the running sum
.Make_Password_Score:
  ld   a, [wScore]                                    ; load the score
  xor  a, PW_KEY1                                     ; obfuscate with the score key
  ld   [wPassword + 1], a                             ; store password byte 1
  add  a, c                                           ; add to the running sum
  ld   c, a                                           ; keep the running sum
.Make_Password_Health:
  ld   a, [wHealth]                                   ; load the health
  xor  a, PW_KEY2                                     ; obfuscate with the health key
  ld   [wPassword + 2], a                             ; store password byte 2
  add  a, c                                           ; add to the running sum
.Make_Password_Checksum:
  add  a, PW_KEY3                                     ; add the checksum key
  ld   [wPassword + 3], a                             ; store the checksum byte
  ret                                                 ; return to caller

;
; @brief   Validates a password and restores its progress.
;
; @details Recomputes the checksum over the first three password bytes plus the
;          checksum key and compares it with the fourth byte. On a match it
;          decodes the level, score and health and reports success with carry
;          set; otherwise it reports failure with carry clear.
;
; @param   None
; @retval  cf  set when the password is valid
;
Check_Password::
.Check_Password_Sum:
  ld   a, [wPassword + 0]                             ; load password byte 0
  ld   c, a                                           ; start the running sum
  ld   a, [wPassword + 1]                             ; load password byte 1
  add  a, c                                           ; add to the running sum
  ld   c, a                                           ; keep the running sum
  ld   a, [wPassword + 2]                             ; load password byte 2
  add  a, c                                           ; add to the running sum
  add  a, PW_KEY3                                     ; add the checksum key
  ld   b, a                                           ; keep the expected checksum
.Check_Password_Compare:
  ld   a, [wPassword + 3]                             ; load the stored checksum
  cp   a, b                                           ; compare with the expected checksum
  jr   nz, .Check_Password_Fail                       ; reject on mismatch
.Check_Password_Decode:
  ld   a, [wPassword + 0]                             ; load password byte 0
  xor  a, PW_KEY0                                     ; recover the level
  ld   [wLevel], a                                    ; store the level
  ld   a, [wPassword + 1]                             ; load password byte 1
  xor  a, PW_KEY1                                     ; recover the score
  ld   [wScore], a                                    ; store the score
  ld   a, [wPassword + 2]                             ; load password byte 2
  xor  a, PW_KEY2                                     ; recover the health
  ld   [wHealth], a                                   ; store the health
  scf                                                 ; set carry to report success
  ret                                                 ; return to caller
.Check_Password_Fail:
  or   a, a                                           ; clear carry to report failure
  ret                                                 ; return to caller

;
; @brief   Round-trip self-test of the password routines.
;
; @details Builds a password from a known progress, clears the progress, then
;          validates and decodes the password and confirms the progress came
;          back unchanged. Stores 1 in wSelfTest on success and 0 on failure.
;
; @param   None
; @retval  None
;
Verify_Password::
.Verify_Password_Known_State:
  ld   a, 2                                           ; load a known level
  ld   [wLevel], a                                    ; set the level
  ld   a, 5                                           ; load a known score
  ld   [wScore], a                                    ; set the score
  ld   a, 77                                          ; load a known health
  ld   [wHealth], a                                   ; set the health
.Verify_Password_Build:
  call Make_Password                                  ; build the password
.Verify_Password_Clobber:
  xor  a, a                                           ; load zero
  ld   [wLevel], a                                    ; clear the level
  ld   [wScore], a                                    ; clear the score
  ld   [wHealth], a                                   ; clear the health
.Verify_Password_Check:
  call Check_Password                                 ; validate and decode the password
  jr   nc, .Verify_Password_Fail                      ; fail if rejected
  ld   a, [wLevel]                                    ; load the decoded level
  cp   a, 2                                           ; compare with the known level
  jr   nz, .Verify_Password_Fail                      ; fail on mismatch
  ld   a, [wScore]                                    ; load the decoded score
  cp   a, 5                                           ; compare with the known score
  jr   nz, .Verify_Password_Fail                      ; fail on mismatch
  ld   a, [wHealth]                                   ; load the decoded health
  cp   a, 77                                          ; compare with the known health
  jr   nz, .Verify_Password_Fail                      ; fail on mismatch
.Verify_Password_Pass:
  ld   a, 1                                           ; load the success value
  ld   [wSelfTest], a                                 ; record success
  ret                                                 ; return to caller
.Verify_Password_Fail:
  xor  a, a                                           ; load zero
  ld   [wSelfTest], a                                 ; record failure
  ret                                                 ; return to caller

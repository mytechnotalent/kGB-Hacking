;
; FILE: demo.asm
;
; DESCRIPTION:
; kGB built-in demo and self-check. On boot the game replays a fixed input
; script against the full game logic and stores a checksum of the final state
; in wResult. The script is deterministic, so the same build always produces
; the same result, which is how the course measures the effect of a change.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "Demo", ROM0                                  ; code section

;
; @brief   Replays the demo script and stores the result.
;
; @details Walks the DEMO table of (input, frame-count) pairs, feeding each
;          input into the game logic for the given number of frames, then
;          computes the state checksum. A pair with a zero count ends the demo.
;
; @param   None
; @retval  None
;
Run_Demo::
.Run_Demo_Init:
  ld   hl, DEMO                                       ; point at the demo script
.Run_Demo_Next_Pair:
  ld   a, [hl+]                                       ; load the input byte, advance
  ld   d, a                                           ; keep the input in d
  ld   a, [hl+]                                       ; load the frame count, advance
  and  a, a                                           ; test for the end sentinel
  jr   z, .Run_Demo_Finish                            ; finish when the count is zero
  ld   e, a                                           ; keep the frame count in e
.Run_Demo_Frame:
  ld   a, d                                           ; load the scripted input
  ld   [wInput], a                                    ; publish it as this frame's input
  push de                                             ; save the input and frame count
  push hl                                             ; save the demo script pointer
  call Update_Player                                  ; move the player
  call Fire_Bullet                                    ; fire on a fresh A press
  call Update_Bullet                                  ; advance the bullet and resolve hits
  call Update_Enemies                                 ; move the enemies and apply contact
  call Update_Game                                    ; handle level progress and win or lose
  pop  hl                                             ; restore the demo script pointer
  pop  de                                             ; restore the input and frame count
  ld   a, d                                           ; load the scripted input again
  ld   [wPrevInput], a                                ; record it so A fires once per segment
  dec  e                                              ; decrement the frame count
  jr   nz, .Run_Demo_Frame                            ; loop over the segment's frames
  jr   .Run_Demo_Next_Pair                            ; advance to the next pair
.Run_Demo_Finish:
  call Compute_Result                                 ; checksum the final state
  ret                                                 ; return to caller

;
; @brief   Checksums the final game state into wResult.
;
; @details Sums the level, score, health, player position, first enemy
;          position and RNG state into one byte so a change anywhere in the run
;          changes the result.
;
; @param   None
; @retval  None
;
Compute_Result::
.Compute_Result_Sum:
  ld   a, [wLevel]                                    ; load the level
  ld   c, a                                           ; start the running sum
  ld   a, [wScore]                                    ; load the score
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wHealth]                                   ; load the health
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wPlayerX]                                  ; load the player X
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wPlayerY]                                  ; load the player Y
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wEnemyX + 0]                               ; load enemy 0 X
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wEnemyY + 0]                               ; load enemy 0 Y
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wRNG + 0]                                  ; load the RNG low byte
  add  a, c                                           ; add to the sum
  ld   c, a                                           ; keep the sum
  ld   a, [wRNG + 1]                                  ; load the RNG high byte
  add  a, c                                           ; add to the sum
  ld   [wResult], a                                   ; store the state checksum
  ret                                                 ; return to caller

;
; The demo script. Each row is an input bitmask then a frame count; a zero
; count ends the script. A segment that includes A fires one bullet.
;
DEMO:
  db   PADF_DOWN,             30                      ; move down
  db   PADF_DOWN | PADF_A,    2                       ; fire downward
  db   PADF_DOWN,             18                      ; keep moving down
  db   PADF_RIGHT,            34                      ; move right
  db   PADF_RIGHT | PADF_A,   2                       ; fire to the right
  db   PADF_RIGHT,            18                      ; keep moving right
  db   PADF_UP,               40                      ; move up
  db   PADF_UP | PADF_A,      2                       ; fire upward
  db   PADF_UP,               18                      ; keep moving up
  db   PADF_LEFT,             40                      ; move left
  db   PADF_LEFT | PADF_A,    2                       ; fire to the left
  db   PADF_LEFT,             30                      ; keep moving left
  db   0,                     0                       ; end of the demo

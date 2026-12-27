;
; FILE: player.asm
;
; DESCRIPTION:
; kGB player logic. Places the player at its start position and moves it one
; pixel per frame in response to the d-pad, clamped to the playfield.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "Player", ROM0                                ; code section

;
; @brief   Places the player at its start position.
;
; @details Stores the start coordinates and a default downward facing into the
;          player state in work RAM.
;
; @param   None
; @retval  None
;
Init_Player::
.Init_Player_Set_Position:
  ld   a, PLAYER_X0                                   ; load the player start X
  ld   [wPlayerX], a                                  ; store the player X
  ld   a, PLAYER_Y0                                   ; load the player start Y
  ld   [wPlayerY], a                                  ; store the player Y
.Init_Player_Set_Facing:
  xor  a, a                                           ; load the downward facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Init_Player_Return:
  ret                                                 ; return to caller

;
; @brief   Moves the player from the current input.
;
; @details Reads wInput and adjusts the player position one pixel per pressed
;          direction, clamping each axis to the playfield bounds and recording
;          the facing on each movement.
;
; @param   None
; @retval  None
;
Update_Player::
.Update_Player_Right:
  ld   a, [wInput]                                    ; load the input bitmask
  ld   b, a                                           ; keep the input in b
  bit  4, b                                           ; test the right bit (PADF_RIGHT)
  jr   z, .Update_Player_Left                         ; skip if right is not pressed
  ld   a, [wPlayerX]                                  ; load the player X
  cp   a, PLAYER_XMAX                                 ; compare with the right bound
  jr   nc, .Update_Player_Face_Right                  ; do not move past the bound
  inc  a                                              ; move one pixel right
  ld   [wPlayerX], a                                  ; store the player X
.Update_Player_Face_Right:
  ld   a, 3                                           ; load the right facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Update_Player_Left:
  bit  5, b                                           ; test the left bit (PADF_LEFT)
  jr   z, .Update_Player_Up                           ; skip if left is not pressed
  ld   a, [wPlayerX]                                  ; load the player X
  cp   a, PLAYER_XMIN                                 ; compare with the left bound
  jr   c, .Update_Player_Face_Left                    ; do not move past the bound
  jr   z, .Update_Player_Face_Left                    ; do not move past the bound
  dec  a                                              ; move one pixel left
  ld   [wPlayerX], a                                  ; store the player X
.Update_Player_Face_Left:
  ld   a, 2                                           ; load the left facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Update_Player_Up:
  bit  6, b                                           ; test the up bit (PADF_UP)
  jr   z, .Update_Player_Down                         ; skip if up is not pressed
  ld   a, [wPlayerY]                                  ; load the player Y
  cp   a, PLAYER_YMIN                                 ; compare with the top bound
  jr   c, .Update_Player_Face_Up                      ; do not move past the bound
  jr   z, .Update_Player_Face_Up                      ; do not move past the bound
  dec  a                                              ; move one pixel up
  ld   [wPlayerY], a                                  ; store the player Y
.Update_Player_Face_Up:
  ld   a, 1                                           ; load the up facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Update_Player_Down:
  bit  7, b                                           ; test the down bit (PADF_DOWN)
  jr   z, .Update_Player_Return                       ; skip if down is not pressed
  ld   a, [wPlayerY]                                  ; load the player Y
  cp   a, PLAYER_YMAX                                 ; compare with the bottom bound
  jr   nc, .Update_Player_Face_Down                   ; do not move past the bound
  inc  a                                              ; move one pixel down
  ld   [wPlayerY], a                                  ; store the player Y
.Update_Player_Face_Down:
  ld   a, 0                                           ; load the down facing value
  ld   [wPlayerDir], a                                ; store the player facing
.Update_Player_Return:
  ret                                                 ; return to caller

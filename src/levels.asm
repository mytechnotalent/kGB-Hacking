;
; FILE: levels.asm
;
; DESCRIPTION:
; kGB level data. Each level is a fixed table of enemy start positions in ROM.
; Load_Level copies the current level's row into the enemy state.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

INCLUDE "constants.inc"

SECTION "Levels", ROM0                                ; code section

;
; @brief   Loads the current level's enemies into work RAM.
;
; @details Reads wLevel (1-based), indexes the LEVELS table by four bytes per
;          level, copies the two enemy start positions into the enemy state
;          and marks both enemies alive.
;
; @param   None
; @retval  None
;
Load_Level::
.Load_Level_Index:
  ld   a, [wLevel]                                    ; load the current level number
  dec  a                                              ; convert to a zero-based index
  add  a, a                                           ; multiply the index by two
  add  a, a                                           ; multiply again for four bytes per level
  ld   e, a                                           ; place the offset low byte
  ld   d, 0                                           ; clear the offset high byte
  ld   hl, LEVELS                                     ; load the level table base
  add  hl, de                                         ; point at the current level row
.Load_Level_Enemy0:
  ld   a, [hl+]                                       ; load enemy 0 X, advance
  ld   [wEnemyX + 0], a                               ; store enemy 0 X
  ld   a, [hl+]                                       ; load enemy 0 Y, advance
  ld   [wEnemyY + 0], a                               ; store enemy 0 Y
.Load_Level_Enemy1:
  ld   a, [hl+]                                       ; load enemy 1 X, advance
  ld   [wEnemyX + 1], a                               ; store enemy 1 X
  ld   a, [hl+]                                       ; load enemy 1 Y, advance
  ld   [wEnemyY + 1], a                               ; store enemy 1 Y
.Load_Level_Alive:
  ld   a, 1                                           ; load the alive flag
  ld   [wEnemyAlive + 0], a                           ; mark enemy 0 alive
  ld   [wEnemyAlive + 1], a                           ; mark enemy 1 alive
.Load_Level_Return:
  ret                                                 ; return to caller

;
; The level table. Four bytes per level: enemy 0 X, Y then enemy 1 X, Y.
;
LEVELS::
  db   40, 40, 120, 100                               ; level 1 enemy positions
  db   30, 110, 136, 24                               ; level 2 enemy positions
  db   80, 24, 80, 120                                ; level 3 enemy positions

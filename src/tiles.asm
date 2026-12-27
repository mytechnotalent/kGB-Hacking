;
; FILE: tiles.asm
;
; DESCRIPTION:
; kGB tile graphics. Four 8x8 tiles: blank, the player blob, the enemy ring
; and the bullet dot. Each tile is 16 bytes of 2bpp pixel data, loaded to
; VRAM at $8000.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 27, 2026
; UPDATE DATE: December 27, 2026
;

SECTION "Tiles", ROM0                                 ; code section

;
; @brief   Loads the tile graphics into VRAM.
;
; @details Copies every byte from TileData to TileData_End into VRAM starting
;          at $8000, where both the background and the objects read tiles.
;
; @param   None
; @retval  None
;
Load_Tiles::
.Load_Tiles_Init:
  ld   hl, TileData                                   ; load the tile source address
  ld   de, $8000                                      ; load the VRAM destination address
  ld   bc, TileData_End - TileData                    ; load the number of bytes to copy
.Load_Tiles_Loop:
  ld   a, [hl+]                                       ; load a tile byte, advance source
  ld   [de], a                                        ; store the byte into VRAM
  inc  de                                             ; advance the VRAM destination
  dec  bc                                             ; decrement the byte counter
  ld   a, b                                           ; load the counter high byte
  or   a, c                                           ; test whether the counter reached zero
  jr   nz, .Load_Tiles_Loop                           ; loop until every byte is copied
.Load_Tiles_Return:
  ret                                                 ; return to caller

;
; Tile 0 blank, tile 1 player blob, tile 2 enemy ring, tile 3 bullet dot.
;
TileData:
  db   $00,$00,$00,$00,$00,$00,$00,$00                ; tile 0 rows 0-3 (blank)
  db   $00,$00,$00,$00,$00,$00,$00,$00                ; tile 0 rows 4-7 (blank)
  db   $00,$00,$3C,$3C,$7E,$7E,$7E,$7E                ; tile 1 rows 0-3 (player)
  db   $7E,$7E,$7E,$7E,$3C,$3C,$00,$00                ; tile 1 rows 4-7 (player)
  db   $00,$00,$7E,$7E,$42,$42,$42,$42                ; tile 2 rows 0-3 (enemy)
  db   $42,$42,$42,$42,$7E,$7E,$00,$00                ; tile 2 rows 4-7 (enemy)
  db   $00,$00,$00,$00,$18,$18,$18,$18                ; tile 3 rows 0-3 (bullet)
  db   $18,$18,$18,$18,$00,$00,$00,$00                ; tile 3 rows 4-7 (bullet)
TileData_End:

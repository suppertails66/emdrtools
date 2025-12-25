.if 0
  .include "disasm/game_82_common.inc"
.endif

;========================
; block: 12x16
;========================

.define bank6C_print12x16Char $6000
.define bank6C_print12x16Char_noWindow $6014

.define bank6C_write12x16CharToScreen $601E
.define bank6C_get12x16FontCharData $60D2
.define bank6C_get12x16FontDataIfSpecialChar $60EA

;========================
; block: common
;========================

.define bank6C_setFontTileCompositeLineRange_04_10 $611F
.define bank6C_setFontTileCompositeLineRange_00_0C $6125
.define bank6C_setFontTileCompositeLineRange_0C_10 $612A
.define bank6C_setFontTileCompositeLineRange_00_04 $6130
.define bank6C_setFontTileCompositeLineRange_00_10 $6135
.define bank6C_setFontTileCompositeLineRange_08_10 $613A
.define bank6C_setFontTileCompositeLineRange_00_08 $6140
.define bank6C_setFontTileCompositeLineRange $6145

.define bank6C_getTilemapPos_withYOffset2 $614C
.define bank6C_getTilemapPos_withYOffset1 $6150
.define bank6C_getTilemapPos $6153
.define bank6C_getTilemapPos_withYOffset $6154
.define bank6C_readBackAndAllocTileAtRwBufPlus2 $6175
.define bank6C_readBackAndAllocTileAtRwBufPlus0 $6178
.define bank6C_writeCurrentVramTileAndPrepTilemapNum $61BA
.define bank6C_convertCurrentVramAddrToTileNum $61CD
.define bank6C_compositeFontCharWithTile_withOppositeMaskAndSrcOffset $61DC
.define bank6C_compositeFontCharWithTile_withMaskAndSrcOffset $61E1
.define bank6C_compositeFontCharWithTile_mask0F $61E4
.define bank6C_compositeFontCharWithTile $61E8
.define bank6C_compositeFontCharWithTile_maskF0 $61EB
.define bank6C_compositeFontCharWithTile_mask00 $61EE
.define bank6C_setPrintingTextColorTo1 $623A
.define bank6C_setPrintingTextColorTo0 $623E
.define bank6C_setPrintingTextColor $6240

;========================
; block: 8x8
;========================

.define bank6C_print8x8Char $62E5
.define bank6C_print8x8Char_noWindow $62F5

.define bank6C_write8x8CharToScreen $62FF

.define bank6C_rightShiftCharBufBy4_12Lines $625F
.define bank6C_rightShiftCharBufBy4_ADivTwoLines $6261
.define bank6C_tilemapSpecifierToVramAddr $6282
.define bank6C_readBackVramTile $6293
.define bank6C_writeVramTile $62BD

.define bank6C_get8x8FontCharData $63C2

;========================
; block: 8x16
;========================

.define bank6C_print8x16Char $6432
.define bank6C_print8x16Char_noWindow $6446

.define bank6C_write8x16CharToScreen $6450

.define bank6C_get8x16FontCharData $6513

;========================
; block: unknown1
;========================

;========================
; block: window
;========================

.define bank6C_pushPrintPosThenResetPosAndBaseToDefault $6606
.define bank6C_resetWindowToBaseXAndY $6623
.define bank6C_resetWindowToBaseX $6628
.define bank6C_popCurrentWindow $662E
.define bank6C_windowXyToVramAddr_withYOffset $6642
.define bank6C_deallocNthWindowRow $664B
.define bank6C_deallocWindow $666A
.define bank6C_clearWindow $6677
.define bank6C_checkIfCharOfSizeWillFit $668A
.define bank6C_advanceWindowRelXWithAutoLinebreak $66B5
.define bank6C_doNewlineIfLineNotEmpty $66C4
.define bank6C_doNewline $66CB
.define bank6C_setCurrentTargetScreenXyFromWindowPos $66EF

;========================
; block: font
;========================

;========================
; block: unknown2
;========================

.define bank6C_shiftWindowTextUp2Tiles $6FA4
.define bank6C_drawBox $782B
.define bank6C_saveAreaBehindWindowTilemap $789A
.define bank6C_restoreAreaBehindWindowTilemap $78E9
.define bank6C_roundWindowSizeUpToMinimum $792A
.define bank6C_drawWindow $7939
.define bank6C_closeTopWindowWithNoBgRestore $7960
.define bank6C_closeTopWindow $7967
.define bank6C_setUpMapBlock6Read $79CA
.define bank6C_playWindowOpenSound $7A61


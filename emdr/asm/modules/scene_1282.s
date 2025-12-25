;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1282"

;==============================================================================
; top-level includes
;==============================================================================

; .include "gen/game/printing.inc" NAMESPACE currentNamespace ISOLATED
; .include "gen/game/rawstring.inc" NAMESPACE currentNamespace ISOLATED
; .include "gen/game/rawstring_main.inc" NAMESPACE currentNamespace ISOLATED
; 
; .include "modules/game/memory.inc" NAMESPACE currentNamespace ISOLATED

; .include "gen/scene_1282/scene_main.inc" NAMESPACE currentNamespace ISOLATED
; .include "gen/scene_1282/scene_init.inc" NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_main.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_init.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_extra.inc"} NAMESPACE currentNamespace ISOLATED

.include {"gen/{currentModuleName}/patch1_pal.inc"} NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; ; unused space at end of bank
; unbackgroundMetabank "game_main", $5E40, $5FFF

; unbackgroundMetabank "scene_1282_rsrc1c", $C000, $FFFF
; unbackgroundMetabank "scene_1282_rsrc1d", $0000, $FFFF

unbackgroundMetabank "scene_1282_rsrc1c", $C000, $FFFF
unbackgroundMetabank "scene_1282_rsrc1d", $0000, $8000
fillWithFF metabank_scene_1282_rsrc1d,$8000,$FFFF

; makeFreeSection "scene_1282_rsrc1c test",metabank_scene_1282_rsrc1c
;   .asc "test data"
; .ends

;==============================================================================
; top-level defines
;==============================================================================

;==============================================================================
; memory
;==============================================================================

;==============================================================================
; routines
;==============================================================================

;==============================================================================
; resources
;==============================================================================

;============================
; 
;============================

; product of these two numbers must be greater than size of any file to be loaded
; .define numPreSubLoadSegs 8
; .define bytesPerPreSubLoadSeg $180
.define numPreSubLoadSegs 9
.define bytesPerPreSubLoadSeg $100

makeSemiSuperfreeSection "scene_1282 grp patch 1",metabank_scene_1282_rsrc1a,metabank_scene_1282_rsrc1d
  importData_split "out/grp/scene1282_patch1.bin","grpPatch1_tiles",numPreSubLoadSegs,bytesPerPreSubLoadSeg
  
;   importData_split "out/maps/scene1282_patch1.bin","grpPatch1_map",numPreSubLoadSegs,bytesPerPreSubLoadSeg
  .rept 5 INDEX count
    grpPatch1_map_line{count}_0:
      .incbin {"out/maps/scene1282_patch1.bin"} SKIP ($20*count) READ $20
  .endr
  
  grpPatch1_palette:
    .incbin "out/rsrc_raw/pal/scene1282_patch1_generated.pal" SKIP $80 READ $20
  grpPatch1_palette_end:
.ends

;==============================================================================
; sub-includes
;==============================================================================

; .include "generic/gamelike.inc" NAMESPACE currentNamespace ISOLATED

.include "generic/scene.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; generic modifications
;==============================================================================

; .include "generic/gamelike/rawstring.s" NAMESPACE currentNamespace ISOLATED
; .include "generic/gamelike/printing.s" NAMESPACE currentNamespace ISOLATED

.include "generic/scene/scene_std.s" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
;   SCENE_makeSpriteAllocArray $00,$02,$04,$06,$08,$0A,$0C,$0E,\
;     $10,$12,$14,$16,$18,\
;     $42,$44,$46,$48,$4A,$4C,$4E,$50,$52,$54,$56
  
;   SCENE_makeSpriteAllocArray_byRun $000,$1A,\
;     $42,$44,$46,$48,$4A,$4C,$4E,$50,$52,$54,$56
  
  spriteAllocArray_dragonDeath:
    SCENE_makeSpriteAllocArray_byRange \
      $000,$01A,\
      $038,$040,\
      $0F2,$0F8,\
      $1F8,$1FC
;       $044,$056,\
;       $05B,$05B,\
;       $0F2,$100

  doScriptReload:
    cut_loadNewScriptSegment 0,0,0
  defaultSubtitleScriptPtr:
    ;=====
    ; init
    ;=====
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
    
    SCENE_installCustomLineInterrupt
    
    ; wait for cd audio to start
;     SYNC_varTime 1 $FF
    SYNC_varTime 1 $00
    
    ; cropping on
;     cut_setCropOn $01
  
    ;=====
    ; wait until safe start point
    ;=====
    
    cut_waitForFrameMinSec 0 2.000
  
    ;=====
    ; data
    ;=====
    
    ; "ishbern"
    SCENE_startNewStringAuto
;     .incbin "out/script/strings/visual-0x4B4E-0.bin"
    ; adds terminator automatically
;     SCENE_addString "out/script/strings/visual-0x4B4E-0.bin"
;     .db $30,$31,$32,$33,$34,$35,$36,$37,$38,$39
;     ; terminator
;     .db $07
    SCENE_addString "out/script/scene/scene_1282_0.bin"
    cut_waitForFrameMinSec 0 4.462
    cut_swapAndShowBuf
    
    .rept 16 INDEX count
      .redefine temp $80+(count*2)
      ; master palette is at $E263
      cut_writeMemWord $87,$0263+(4*$20)+(count*2),patch1_pal_{%.2X{temp}}
    .endr
    
    ; "a land in the far western"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_1.bin"
    cut_waitForFrameMinSec 0 6.640
    cut_swapAndShowBuf
    
    ; "a mild climate"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_2.bin"
    cut_waitForFrameMinSec 0 12.515
    cut_swapAndShowBuf
    
    ; "all these things"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_4.bin"
    cut_waitForFrameMinSec 0 19.004
    cut_swapAndShowBuf
    
    ; "one worthy of the name"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_5.bin"
    cut_waitForFrameMinSec 0 22.708
    cut_swapAndShowBuf
    
      ; "the history of"
      SCENE_startNewStringAuto
      SCENE_addString "out/script/scene/scene_1282_6.bin"
    cut_waitForFrameMinSec 0 25.306+0.100
    cut_subsOff
    
    cut_waitForFrameMinSec 0 26.540
;     cut_waitForFrameMinSec 0 29.787
    cut_swapAndShowBuf
    
    ; "began with coexistence"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_7.bin"
    cut_waitForFrameMinSec 0 29.787
    cut_swapAndShowBuf
    
      ; "we look millennia"
      SCENE_startNewStringAuto
      SCENE_addString "out/script/scene/scene_1282_8.bin"
    cut_waitForFrameMinSec 0 32.815
    cut_subsOff
    
    cut_waitForFrameMinSec 0 36.122
    cut_swapAndShowBuf
    
    ; "at some point in the past"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_9.bin"
    cut_waitForFrameMinSec 0 39.418
    cut_swapAndShowBuf
    
    ; "fierce in nature"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_11.bin"
    cut_waitForFrameMinSec 0 45.336
    cut_swapAndShowBuf
    
    ; "but perhaps due to"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_12.bin"
    cut_waitForFrameMinSec 0 50.682
    cut_swapAndShowBuf
    
    ; "they understood the language"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_13.bin"
    cut_waitForFrameMinSec 0 56.967
    cut_swapAndShowBuf
    
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1282_rsrc1a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_1282_rsrc1a,metabank_scene_1282_rsrc1d
  subtitleScript_part2_start:
    cut_waitForFrameMinSec 1 2.081
    cut_subsOff
    
    cut_waitForFrameMinSec 1 7.587-0.800
    SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_1282_rsrc1a,"grpPatch1_tiles",numPreSubLoadSegs,bytesPerPreSubLoadSeg,$4000
    
    .rept 5 INDEX count
      SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_1282_rsrc1a,{"grpPatch1_map_line{count}"},1,$20,$0000+((23+count)*$40)+(32+15)
    .endr
    
    SCENE_spriteFloodOn
    
    cut_startNewString $1DC
    ; wait for dragon swoop animation to end
    cut_waitForFrameMinSec 1 7.587
    ; "but these happy and peaceful"
    SCENE_addString "out/script/scene/scene_1282_14.bin"
    
    cut_waitForFrameMinSec 1 9.587
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOn
    
;     cut_waitForFrameMinSec 1 12.587
    SCENE_waitForDspOnOffCounter $2
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 1 15.428
    cut_subsOff
    
    ; "someone placed a"
    cut_startNewString $1D4
    SCENE_addString "out/script/scene/scene_1282_15.bin"
    cut_waitForFrameMinSec 1 17.381
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOff
    
    cut_waitForFrameMinSec 1 21.338
    cut_subsOff
    
    SCENE_doSubWindowCloseAni
    
    ;=====
    ; dragon death
    ;=====
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_waitForFrameMinSec 1 34.936
    ; "in a heartbeat"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_16.bin"
    SCENE_doSubWindowOpenAni
    cut_waitForFrameMinSec 1 36.936
    cut_swapAndShowBuf
    
    ; "the vile curse"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_17.bin"
    cut_waitForFrameMinSec 1 40.997
    cut_swapAndShowBuf
    
    ; "devoured their very"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_18.bin"
    cut_waitForFrameMinSec 1 44.314
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 46.498
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_dragonDeath
    
    ; "the dragons, who"
    cut_startNewString $00
    SCENE_addString "out/script/scene/scene_1282_19.bin"
    cut_waitForFrameMinSec 1 51.676
    cut_swapAndShowBuf
    
    ; "could but watch"
    cut_startNewString $00
    SCENE_addString "out/script/scene/scene_1282_20.bin"
    cut_waitForFrameMinSec 1 56.134
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 0.041
    cut_subsOff
    
    ; animation is done, we can use whatever we want from here on
    SCENE_disableCustomSpriteAlloc
    
    ; "the dragons left"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1282_21.bin"
    cut_waitForFrameMinSec 2 4.685
    cut_swapAndShowBuf
    
      ; "two thousand years"
      SCENE_startNewStringAuto
      SCENE_addString "out/script/scene/scene_1282_22.bin"
    
    cut_waitForFrameMinSec 2 9.967
    cut_subsOff
    
    cut_waitForFrameMinSec 2 14.793
    cut_swapAndShowBuf
    cut_waitForFrameMinSec 2 18.635
    cut_subsOff
    
    cut_terminator
  subtitleScript_part2_end:
.ends

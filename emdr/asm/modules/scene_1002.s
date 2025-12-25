;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1002"

;==============================================================================
; top-level includes
;==============================================================================

.include {"gen/{currentModuleName}/scene_main.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_init.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_extra.inc"} NAMESPACE currentNamespace ISOLATED

.include {"gen/{currentModuleName}/patch1_pal.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/patch3_pal.inc"} NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; ; unused space at end of bank
; unbackgroundMetabank "game_main", $5E40, $5FFF

; TEST
; unbackgroundMetabank "scene_1002_rsrc1d", $5000, $9FFF
; ; have to do this so emdr_patch can compute the correct updated size for the
; ; block. we don't want to unbackground this range because we can't actually use
; ; it (only banks 6A-86 are available).
; fillWithFF metabank_scene_1002_rsrc1d,$A000,$FFFF

unbackgroundMetabank "scene_1002_rsrc1d", $7000, $9FFF
fillWithFF metabank_scene_1002_rsrc1d,$A000,$FFFF

; unbackgroundMetabank "scene_1002_rsrc2d", $1800, $9FFF
unbackgroundMetabank "scene_1002_rsrc2c", $5800, $FFFF
unbackgroundMetabank "scene_1002_rsrc2d", $0000, $9FFF
fillWithFF metabank_scene_1002_rsrc2d,$A000,$FFFF

; makeFreeSection "scene_1002_rsrc1c test",metabank_scene_1002_rsrc1c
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

makeSemiSuperfreeSection "scene_1002 grp patch 1",metabank_scene_1002_rsrc1a,metabank_scene_1002_rsrc1d
;  importData_split "rsrc_raw/grp/scene_1002_final_patch.bin","finalGrpPatch",16,$200
  grpPatch1Data:
    .incbin "out/grp/scene1002_patch1_cmp.bin"
  grpPatch1MapData:
    .incbin "out/maps/scene1002_patch1_cmp.bin"
.ends

makeSemiSuperfreeSection "scene_1002 grp patch 3",metabank_scene_1002_rsrc2a,metabank_scene_1002_rsrc2d
;  importData_split "rsrc_raw/grp/scene_1002_final_patch.bin","finalGrpPatch",16,$200
  grpPatch3Data:
    .incbin "out/grp/scene1002_patch3_cmp.bin"
  grpPatch3MapData:
    .incbin "out/maps/scene1002_patch3_cmp.bin"
.ends

makeSemiSuperfreeSection "scene_1002 grp patch final",metabank_scene_1002_rsrc2a,metabank_scene_1002_rsrc2d
;   finalGrpPatch:
;     .incbin "
  importData_split "rsrc_raw/grp/scene_1002_final_patch.bin","finalGrpPatch",16,$200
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
; scene-specific modifications
;==============================================================================

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
.block "scene 1002 subtitle data"
;   spriteAllocArray_scene3:
;     SCENE_makeSpriteAllocArray_byRange \
;       $1E0,$1FC
  spriteAllocArray_1CC_1FC:
    .db $1CC / 2
    .db $1CE / 2
    .db $1D0 / 2
    .db $1D2 / 2
    .db $1D4 / 2
    .db $1D6 / 2
    .db $1D8 / 2
    .db $1DA / 2
    .db $1DC / 2
    .db $1DE / 2
  spriteAllocArray_1E0_1FC:
    .db $1E0 / 2
    .db $1E2 / 2
    .db $1E4 / 2
    .db $1E6 / 2
    .db $1E8 / 2
    .db $1EA / 2
    .db $1EC / 2
    .db $1EE / 2
  spriteAllocArray_1F0_1FC:
    .db $1F0 / 2
    .db $1F2 / 2
    .db $1F4 / 2
    .db $1F6 / 2
    .db $1F8 / 2
    .db $1FA / 2
    ; array terminator
    .dw $FFFF
  
  spriteAllocArray_sunset1:
    ; parts of sunset sprite bg that are now covered up by sub window
    .db $88 / 2
    .db $8A / 2
    .db $8C / 2
    .db $8E / 2
    .db $96 / 2
    .db $98 / 2
    .db $9A / 2
    .db $9C / 2
    .db $9E / 2
    
    ; unused area
    .db $138 / 2
    .db $13A / 2
    .db $13C / 2
    .db $13E / 2
    .db $140 / 2
    .db $142 / 2
    .db $144 / 2
    .db $146 / 2
    .db $148 / 2
    .db $14A / 2
    .db $14C / 2
    .db $14E / 2
    .db $150 / 2
    .db $152 / 2
    .db $154 / 2
    .db $156 / 2
    .db $158 / 2
    .db $15A / 2
    .db $15C / 2
    .db $15E / 2
    
    ; more unused area
    .db $1F0 / 2
    .db $1F2 / 2
    .db $1F4 / 2
    .db $1F6 / 2
    .db $1F8 / 2
    .db $1FA / 2
    
    ; array terminator
    .dw $FFFF
  
  spriteAllocArray_semifinal:
;     SCENE_makeSpriteAllocArray_byRange \
;       $038,$040,\
;       $1F8,$1FC
    SCENE_makeSpriteAllocArray_byRange \
      $038,$040,\
      $1F8,$1FC
  
  spriteAllocArray_final:
    SCENE_makeSpriteAllocArray_byRange \
      $178,$1B8
  
  doScriptReload:
    cut_loadNewScriptSegment 0,0,0
  defaultSubtitleScriptPtr:
    ;==========================
    ; init
    ;==========================
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
    SCENE_spriteFloodOn
    
    ; TEST
;     SCENE_showSubWindow
    SCENE_installCustomLineInterrupt
    
    ; wait for cd audio to start
    SYNC_varTime 2 $00
  
    ; TEST
;     SCENE_waitForDspOnOffCounter 1
;     SCENE_fakeBlackoutsOn
    
    ;==========================
    ; wait until safe start point
    ;==========================
    
;     cut_waitForFrameMinSec 0 2.000
  
    ;==========================
    ; part 1: talk
    ;==========================
    
    ; wait for blackout after initial scene
    SCENE_waitForDspOnOffCounter 2
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    
    ; "what's wrong"
;     SCENE_startNewStringAuto
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_0.bin"
    cut_waitForFrameMinSec 0 12.292
;     SCENE_waitForDspOnOffCounter 3
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 14.003
    cut_subsOff
    
    ; "i heard that"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_1.bin"
    cut_waitForFrameMinSec 0 16.440
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 19.678
    cut_subsOff
    
    ; "atolshan..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_2.bin"
    cut_waitForFrameMinSec 0 21.682
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 23.033
    cut_subsOff
    
    ; "i've decided to"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_3.bin"
    cut_waitForFrameMinSec 0 25.157
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOn
    
    cut_waitForFrameMinSec 0 28.888
    cut_subsOff
    
    ; "what!?"
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1F0_1FC
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_4.bin"
    
    cut_waitForFrameMinSec 0 29.746
    cut_swapAndShowBuf
    
    SCENE_waitForDspOnOffCounter 8
    ; hide glitches in sunset sprite bg
    SCENE_showSubWindow
    ; screen on after switching scenes
;     SCENE_waitForDspOnOffCounter 9
    
    cut_waitForFrameMinSec 0 33.265
    cut_subsOff
    
    SCENE_fakeBlackoutsOff
    
    ; "oh, i get it..."
    SCENE_setSpriteAllocArrayBase spriteAllocArray_sunset1
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_5.bin"
    cut_waitForFrameMinSec 0 34.812
    cut_swapAndShowBuf
    
    ; "that old man"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_6.bin"
    cut_waitForFrameMinSec 0 36.399
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 38.908
    cut_subsOff
    
    ; "no, atolshan!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_7.bin"
    cut_waitForFrameMinSec 0 40.054
    cut_swapAndShowBuf
    
    ; TODO: probably need new sprite alloc here, if not earlier
    
    ; "it's actually something"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_8.bin"
    cut_waitForFrameMinSec 0 42.274
    cut_swapAndShowBuf
    
    ; "he says for people"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_9.bin"
    cut_waitForFrameMinSec 0 46.703
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 49.869
    cut_subsOff
    
    ; dsp off
    SCENE_waitForDspOnOffCounter $A
    SCENE_hideSubWindow
    
    ; "tamrin..."
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1CC_1FC
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_10.bin"
    cut_waitForFrameMinSec 0 51.593
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 52.715
    cut_subsOff
    
    ; "if i could, i'd"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_11.bin"
    cut_waitForFrameMinSec 0 56.214
    cut_swapAndShowBuf
    
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1002_rsrc1a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.endb    
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_1002_rsrc1a,metabank_scene_1002_rsrc1d
  subtitleScript_part2_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1002_rsrc2a,subtitleScript_part3_start,subtitleScript_part3_end
    
    .rept 16 INDEX count
      .redefine temp $100+(count*2)
      ; master palette is at $E263
      cut_writeMemWord $87,$0263+(8*$20)+(count*2),patch1_pal_{%.2X{temp}}
    .endr
    
    ; "but i'm"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_12.bin"
    
    cut_waitForFrameMinSec 1 2.081
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOn
    SCENE_waitForDspOnOffCounter $E
;     SCENE_showSubWindow
    SCENE_waitForDspOnOffCounter $F
    SCENE_fakeBlackoutsOff
    
    cut_waitForFrameMinSec 1 4.544
    cut_subsOff
    
    ; "if i go on"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_13.bin"
    cut_waitForFrameMinSec 1 5.999
    cut_swapAndShowBuf
    
    ; "then one day"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_14.bin"
    cut_waitForFrameMinSec 1 7.999
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 11.626-0.100
    cut_subsOff
    
;     SCENE_waitForDspOnOffCounter $10
;     SCENE_hideSubWindow
    
    ; "so, i'm going to"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_15.bin"
    
    cut_waitForFrameMinSec 1 13.990
    cut_swapAndShowBuf
    
    ; "and find out what"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_16.bin"
    cut_waitForFrameMinSec 1 17.511
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 20.220
    cut_subsOff
  
    ;==========================
    ; part 2: atolshan horn
    ;==========================
    
    ; wait for blackout between scenes
    SCENE_waitForDspOnOffCounter $14
;     SCENE_showSubWindow
    
    .rept 16 INDEX count
      .redefine temp $100+(count*2)
      ; master palette is at $E263
      cut_writeMemWord $87,$0263+(8*$20)+(count*2),patch3_pal_{%.2X{temp}}
    .endr
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1CC_1FC
    
    ; wait for block load to finish
;     SYNC_varTime 3 $00
    ; wait for cd audio to start
    SYNC_varTime 4 $00
    
    ; load new script data
    cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_1002_rsrc2a,metabank_scene_1002_rsrc2d
  subtitleScript_part3_start:
;     ; set up script reload
;     SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1002_rsrc2a,subtitleScript_part3_start,subtitleScript_part3_end
    
    ; "all right..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_17.bin"
    cut_waitForFrameMinSec 0 3.958
    cut_swapAndShowBuf
    
      ; "if you've thought so hard"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1002_18.bin"
    cut_waitForFrameMinSec 0 5.096
    cut_subsOff
    
    cut_waitForFrameMinSec 0 6.494
    cut_swapAndShowBuf
    
      ; "atolshan..."
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1002_19.bin"
    cut_waitForFrameMinSec 0 11.211
    cut_subsOff
    
    cut_waitForFrameMinSec 0 13.510
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 14.510
    cut_subsOff
    
    ; blackout after sunset scene
    SCENE_waitForDspOnOffCounter $16
;     SCENE_hideSubWindow
    
    ; "make this into a warhorn"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_20.bin"
    cut_waitForFrameMinSec 0 27.766
    cut_swapAndShowBuf
    
    ; before blackout
    SCENE_waitForDspOnOffCounter $1B
    SCENE_fakeBlackoutsOn
    
      ; "huh"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_1002_21.bin"
    cut_waitForFrameMinSec 0 29.970
    cut_subsOff
    
    SCENE_waitForDspOnOffCounter $1C
    SCENE_fakeBlackoutsOff
    
    ; "when you need my help"
    SCENE_setSpriteAllocArrayBase spriteAllocArray_semifinal
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_22.bin"
    
    ; start of semifinal scene
    SCENE_waitForDspOnOffCounter $1D
    SCENE_fakeBlackoutsOn
    
    ; wait for blinking animation to finish so sprite table is no longer
    ; in use
    cut_waitForFrameMinSec 0 31.671
    ; inhibit sprite refresh (our dspoff handler for fake blackouts will
    ; automatically clear this value at the end of the subsequent blackout)
    cut_writeMem $68,(auto_sceneMainLoop+($406F-$4061))&$1FFF,$FF
    ; disable sat clear so that game will not destroy contents of sat
    ; before we show it
    cut_writeMem $87,doNewSatReset@skipSatReset&$1FFF,$01
    ; write our new sat
    cut_writeBackQueueToAltSat $7F00
    
    ; blackout before final scene
    SCENE_waitForDspOnOffCounter $1E
    ; enable sat clear
    cut_writeMem $87,doNewSatReset@skipSatReset&$1FFF,$00
    ; will show nothing because sprite refresh is inhibited, but ensures
    ; subtitles will continue once blackout ends
    cut_swapAndShowBuf
    ; enable sprite refresh
;     cut_writeMem $68,(auto_sceneMainLoop+($406F-$4061))&$1FFF,$00
    ; line interrupt handler now believes that subtitles are being shown,
    ; and will enable sprites for the appropriate region of the screen,
    ; so turn it on
    SCENE_showSubWindow
    
    ; wait until real target point, then display using sat we set up
    cut_waitForFrameMinSec 0 32.447
;     cut_swapAndShowBuf
    cut_showWithAltSat $7F00
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_final
    SCENE_waitForDspOnOffCounter $1F
    SCENE_fakeBlackoutsOff
    
      ; "the sound of the horn"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1002_23.bin"
    cut_waitForFrameMinSec 0 36.100
    cut_subsOff
    
    cut_waitForFrameMinSec 0 37.869
    cut_swapAndShowBuf
    
    ; "no matter where"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1002_24.bin"
    cut_waitForFrameMinSec 0 41.332
    cut_swapAndShowBuf
    
      ; "i swear it"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1002_25.bin"
    cut_waitForFrameMinSec 0 45.113
    cut_subsOff
    
    cut_waitForFrameMinSec 0 47.462
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 49.785
    cut_subsOff
    
    SCENE_doSubWindowCloseAni
    
    ; replace tamrin graphics that we overwrote
    SCENE_writeVramFromRsrcBlock $6A,metabank_scene_1002_rsrc2a,"finalGrpPatch",16,$200,$5E00
    
;     .rept 16 INDEX count
;       cut_writeVram $6A+(((:finalGrpPatch_{count})-metabank_scene_1002_rsrc2a)*8)+
;     .endr
    
    cut_waitForFrameMinSec 0 52.000
    
    cut_terminator
    
;     ; load new script data
;     cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part3_end:
.ends

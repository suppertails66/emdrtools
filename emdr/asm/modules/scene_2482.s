;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_2482"

;==============================================================================
; top-level includes
;==============================================================================

.include {"gen/{currentModuleName}/scene_main.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_init.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_extra.inc"} NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; ; unused space at end of bank
; unbackgroundMetabank "game_main", $5E40, $5FFF

; unbackgroundMetabank "scene_2482_rsrc1d", $0000, $7FFF
; fillWithFF metabank_scene_2482_rsrc1d,$8000,$FFFF
; 
; unbackgroundMetabank "scene_2482_rsrc2c", $3000, $FFFF
; unbackgroundMetabank "scene_2482_rsrc2d", $0000, $7FFF
; fillWithFF metabank_scene_2482_rsrc2d,$8000,$FFFF
; 
; unbackgroundMetabank "scene_2482_rsrc3c", $6000, $FFFF
; unbackgroundMetabank "scene_2482_rsrc3d", $0000, $7FFF
; fillWithFF metabank_scene_2482_rsrc3d,$8000,$FFFF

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

; makeSemiSuperfreeSection "scene_1002 grp patch",metabank_scene_1002_rsrc2a,metabank_scene_1002_rsrc2d
; ;   finalGrpPatch:
; ;     .incbin "
;   importData_split "rsrc_raw/grp/scene_1002_final_patch.bin","finalGrpPatch",16,$200
; .ends

;==============================================================================
; sub-includes
;==============================================================================

.include "generic/scene.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; generic modifications
;==============================================================================

.include "generic/scene/scene_std.s" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; scene-specific modifications
;==============================================================================

;============================
; increment sync counter on adpcm playback
;============================

;=====
; AD_PLAY
;=====

makeOverwriteSection "ad_play sync 1",auto_sceneMainBank,$5C50
  jmp doAdPlaySync
.ends

makeFreeSection "ad_play sync 2",auto_sceneMainBank
  doAdPlaySync:
    ; make up work
    jsr boot.jmp_callBios
    bit AD_PLAY.w
    
    @done:
;     ; sync
;     pha
;       jsr incrementSyncVarCounterExt
;     pla
;     rts
    jmp incrementSyncVarCounterExt
  
  doAdCplaySync:
    ; make up work
    jsr boot.jmp_adpcmCplay
    bra doAdPlaySync@done
.ends

;=====
; AD_CPLAY
;=====

makeOverwriteSection "ad_cplay sync 1",auto_sceneMainBank,$5C58
  jmp doAdCplaySync
.ends

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
  spriteAllocArray_1B8_1FC:
    .db $1B8 / 2
    .db $1BA / 2
    .db $1BC / 2
    .db $1BE / 2
  spriteAllocArray_1C0_1FC:
    .db $1C0 / 2
    .db $1C2 / 2
  spriteAllocArray_1C4_1FC:
    .db $1C4 / 2
    .db $1C6 / 2
    .db $1C8 / 2
    .db $1CA / 2
    .db $1CC / 2
    .db $1CE / 2
  spriteAllocArray_1D0_1FC:
    .db $1D0 / 2
    .db $1D2 / 2
  spriteAllocArray_1D4_1FC:
    .db $1D4 / 2
  spriteAllocArray_1D6_1FC:
    .db $1D6 / 2
  spriteAllocArray_1D8_1FC:
    .db $1D8 / 2
    .db $1DA / 2
  spriteAllocArray_1DC_1FC:
    .db $1DC / 2
    .db $1DE / 2
  spriteAllocArray_1E0_1FC:
    .db $1E0 / 2
    .db $1E2 / 2
  spriteAllocArray_1E4_1FC:
    .db $1E4 / 2
    .db $1E6 / 2
    .db $1E8 / 2
    .db $1EA / 2
    .db $1EC / 2
    .db $1EE / 2
;   spriteAllocArray_1F0_1FC:
    .db $1F0 / 2
    .db $1F2 / 2
  spriteAllocArray_1F4_1FC:
    .db $1F4 / 2
    .db $1F6 / 2
    .db $1F8 / 2
    ; the game sometimes uses bg tile 7FE as filler in backgrounds.
    ; i'm not sure this was really intended (i'm guessing "unused" areas
    ; were filled with FFFF, and in some cases these inadvertantly ended
    ; up on screen), but we should avoid using sprite 1FA unless needed
    ; in order to prevent this empty tile from getting corrupted.
;     .db $1FA / 2
    ; array terminator
    .dw $FFFF
  
;   spriteAllocArray_elumn:
;     SCENE_makeSpriteAllocArray_byRange \
;       $020,$040,\
;       $1E0,$1FA
  
  doScriptReload:
    cut_loadNewScriptSegment 0,0,0
  defaultSubtitleScriptPtr:
    ;==========================
    ; init
    ;==========================
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
    
;     SCENE_showSubWindow
    SCENE_installCustomLineInterrupt
;     SCENE_spriteInhibitDuringFakeBlackoutOff
    
    ; wait for cd audio to start
;     SYNC_varTime 2 $00
  
;     SCENE_waitForDspOnOffCounter 1
    SCENE_fakeBlackoutsOn
    
    ;==========================
    ; wait until safe start point
    ;==========================
    
;     cut_waitForFrameMinSec 0 2.000
  
    ;==========================
    ; part 1
    ;==========================
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    SYNC_varTime 1 $56
    ; "who the hell are--!?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2482_2.bin"
    
    SYNC_varTime 3 $177
;     cut_waitForFrameMinSec 0 6.953
    cut_waitForFrameMinSec 0 6.240
    cut_swapAndShowBuf
    
      ; "ostracon! prepare to die!"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2482_3.bin"
    cut_waitForFrameMinSec 0 8.836
    cut_subsOff
    
    SYNC_varTime 4 $24C
    cut_waitForFrameMinSec 0 9.830
    cut_swapAndShowBuf
    
      ; "damn you!"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2482_4.bin"
    cut_waitForFrameMinSec 0 12.103-0.350
    cut_subsOff
    
    ; blackout before ostracon/elumn scene
    SCENE_waitForDspOnOffCounter $9
    SCENE_showSubWindow
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    SCENE_spriteFloodOn
    
    SCENE_disableCustomSpriteAlloc
;     cut_startNewString -1
    
    SYNC_varTime 5 $2F1
    ; "damn you!"
    cut_startNewString $20
    SCENE_addString "out/script/scene/scene_2482_4.bin"
    cut_waitForFrameMinSec 0 13.562
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
      ; "lord ostracon"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2482_5.bin"
    cut_waitForFrameMinSec 0 14.695-0.200
    cut_subsOff
    
    SYNC_varTime 6 $3B8
    cut_waitForFrameMinSec 0 15.903
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 20.818-1.000
    cut_subsOff
    
    ; blackout after ostracon/elumn scene
    SCENE_waitForDspOnOffCounter $B
    SCENE_hideSubWindow
    
    ; "elumn..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2482_6.bin"
    SYNC_varTime 7 $4DF
    cut_waitForFrameMinSec 0 20.818
    cut_swapAndShowBuf
    
    ; "please, hurry"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2482_7.bin"
    SYNC_varTime 8 $542
    cut_waitForFrameMinSec 0 22.491
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 24.060
    cut_subsOff
    
;     SYNC_varTime 1 $B0
;     
;     ; "father!"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2482_0.bin"
;     
;     SYNC_varTime 2 $E6
;     cut_waitForFrameMinSec 0 3.833
;     cut_swapAndShowBuf
;     
;       ; "'father'!?"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_1882_1.bin"
;     cut_waitForFrameMinSec 0 5.068
;     cut_subsOff
;     
;     SYNC_varTime 3 $14D
;     cut_waitForFrameMinSec 0 6.391
;     cut_swapAndShowBuf
;     
;     ; "no way"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1882_2.bin"
;     
;     SYNC_varTime 4 $1EE
;     cut_waitForFrameMinSec 0 8.403
;     cut_swapAndShowBuf
;     
;     ; "father, hang on"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1882_3.bin"
;     
;     ; blackout after atolshan/tamrin shot
; ;     SCENE_waitForDspOnOffCounter 2
;     cut_waitForFrameMinSec 0 10.538-0.600
;     cut_subsOff
;     
;     SYNC_varTime 5 $2BC
;     cut_waitForFrameMinSec 0 11.673
;     cut_swapAndShowBuf
;     
; ;     SCENE_fakeBlackoutsOff
    
    cut_terminator
.ends

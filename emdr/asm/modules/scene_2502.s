;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_2502"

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

makeOverwriteSection "ad_play sync 1",auto_sceneMainBank,$5CCE
  jmp doAdPlaySync
.ends

makeFreeSection "ad_play sync 2",auto_sceneMainBank
  doAdPlaySync:
    ; make up work
    jsr boot.jmp_callBios
    bit AD_PLAY.w
    
    @done:
    jmp incrementSyncVarCounterExt
  
  doAdCplaySync:
    ; make up work
    jsr boot.jmp_adpcmCplay
    bra doAdPlaySync@done
.ends

;=====
; AD_CPLAY
;=====

makeOverwriteSection "ad_cplay sync 1",auto_sceneMainBank,$5CD6
  jmp doAdCplaySync
.ends

;============================
; remove unneeded sprites from ostracon orb
;============================

makeOverwriteSection "orb sprites 1",auto_sceneMainBank,$5F47
  ; 2b pattern offset (pre-offset to the left by 1 bit)
  ; 1b y (signed)
  ; 1b x (signed)
  ; 2b attributes
  .db $08,$00,$A0,$80,$00,$00
  .db $06,$00,$90,$90,$00,$00
  .db $20,$00,$80,$A0,$10,$00
  .db $22,$00,$80,$B0,$00,$00
  .db $40,$00,$80,$C0,$01,$00
  .db $60,$00,$80,$E0,$11,$00
  .db $46,$00,$90,$D0,$00,$00
  .db $6A,$00,$A0,$F0,$10,$00
  .db $10,$00,$C0,$80,$10,$06
  .db $18,$00,$E0,$80,$10,$00
  .db $12,$00,$C0,$90,$30,$02
  .db $30,$00,$C0,$A0,$31,$02
  .db $50,$00,$C0,$C0,$31,$00
  .db $48,$00,$A0,$C0,$11,$00
  .db $26,$00,$90,$B0,$00,$02
  .db $44,$00,$90,$C0,$00,$02
  .db $2A,$00,$A0,$B0,$10,$02
  .db $2C,$00,$B0,$A0,$00,$02
  .db $0C,$00,$B0,$80,$01,$06
  .db $0A,$00,$A0,$90,$00,$06
  .db $28,$00,$A0,$A0,$00,$06
  .db $68,$00,$A0,$E0,$00,$00
  .db $6C,$00,$B0,$E0,$00,$04
  .db $70,$00,$C0,$E0,$10,$05
  .db $78,$00,$E0,$E0,$10,$04
  .db $00,$01,$80,$00,$11,$00
  .db $08,$01,$A0,$00,$01,$00
  .db $0C,$01,$B0,$00,$00,$07
  .db $0E,$01,$B0,$10,$00,$00
  .db $0E,$01,$B0,$10,$00,$00
  .db $0E,$01,$B0,$10,$00,$00
  .db $0E,$01,$B0,$10,$00,$00
  .db $FF,$FF
.ends

; makeOverwriteSection "orb sprites 2",auto_sceneMainBank,$6009
;   ; 2b pattern offset (pre-offset to the left by 1 bit)
;   ; 1b y (signed)
;   ; 1b x (signed)
;   ; 2b attributes
;   .db $10,$01,$C0,$00,$00,$03
;   .db $12,$01,$C0,$10,$00,$07
;   .db $1A,$01,$E0,$10,$10,$03
;   .db $18,$01,$E0,$00,$10,$00
;   .db $DA,$00,$90,$20,$00,$00
;   .db $F8,$00,$A0,$20,$11,$00
;   .db $20,$01,$C0,$20,$11,$00
;   .db $28,$01,$E0,$20,$11,$03
;   .db $40,$01,$C0,$40,$30,$00
;   .db $D8,$00,$00,$40,$10,$00
;   .db $98,$00,$00,$00,$11,$03
;   .db $B8,$00,$00,$20,$11,$03
;   .db $3C,$01,$20,$10,$01,$03
;   .db $5C,$01,$20,$30,$00,$03
;   .db $5E,$01,$20,$40,$00,$07
;   .db $80,$00,$00,$80,$31,$01
;   .db $A0,$00,$00,$A0,$31,$01
; ;   .db $90,$00,$40,$80,$11,$01
; ;   .db $B0,$00,$40,$A0,$11,$01
;   .db $E0,$00,$00,$E0,$11,$04
;   .db $C0,$00,$00,$C0,$31,$01
; ;   .db $D0,$00,$40,$C0,$11,$01
;   .db $E8,$00,$20,$E0,$11,$01
; ;   .db $F0,$00,$40,$E0,$11,$01
;   .db $42,$01,$20,$00,$30,$01
;   .db $30,$01,$30,$10,$11,$01
;   .db $50,$01,$30,$30,$11,$01
; ;   .db $38,$01,$50,$10,$01,$01
; ;   .db $58,$01,$50,$30,$01,$01
;   .db $16,$01,$D0,$10,$00,$03
;   .db $14,$01,$D0,$00,$00,$03
;   .db $72,$00,$C0,$F0,$30,$04
;   .db $FF,$FF
; .ends

makeOverwriteSection "orb sprites 2",auto_sceneMainBank,$6009
  ; 2b pattern offset (pre-offset to the left by 1 bit)
  ; 1b y (signed)
  ; 1b x (signed)
  ; 2b attributes
  .db $10,$01,$C0,$00,$00,$03
  .db $12,$01,$C0,$10,$00,$07
  .db $1A,$01,$E0,$10,$10,$03
  .db $18,$01,$E0,$00,$10,$00
  .db $DA,$00,$90,$20,$00,$00
  .db $F8,$00,$A0,$20,$11,$00
  .db $20,$01,$C0,$20,$11,$00
  .db $28,$01,$E0,$20,$11,$03
  .db $40,$01,$C0,$40,$30,$00
  .db $D8,$00,$00,$40,$10,$00
  .db $98,$00,$00,$00,$11,$03
  .db $B8,$00,$00,$20,$11,$03
  .db $3C,$01,$20,$10,$01,$03
  .db $5C,$01,$20,$30,$00,$03
  .db $5E,$01,$20,$40,$00,$07
  .db $80,$00,$00,$80,$31,$01
  .db $A0,$00,$00,$A0,$31,$01
  .db $E0,$00,$00,$E0,$11,$04
  .db $C0,$00,$00,$C0,$31,$01
  .db $E8,$00,$20,$E0,$11,$01
  .db $42,$01,$20,$00,$30,$01
  .db $30,$01,$30,$10,$11,$01
  .db $50,$01,$30,$30,$11,$01
  .db $16,$01,$D0,$10,$00,$03
  .db $14,$01,$D0,$00,$00,$03
  .db $72,$00,$C0,$F0,$30,$04
  ; put these sprites last so they'll be the ones to get dropped
  .db $90,$00,$40,$80,$11,$01
  .db $B0,$00,$40,$A0,$11,$01
  .db $D0,$00,$40,$C0,$11,$01
  .db $F0,$00,$40,$E0,$11,$01
  .db $38,$01,$50,$10,$01,$01
  .db $58,$01,$50,$30,$01,$01
  .db $FF,$FF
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
;     .db $1FA / 2
    ; array terminator
    .dw $FFFF
  
  doScriptReload:
    cut_loadNewScriptSegment 0,0,0
  defaultSubtitleScriptPtr:
    ;==========================
    ; init
    ;==========================
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
    
    SCENE_installCustomLineInterrupt
;     SCENE_spriteInhibitDuringFakeBlackoutOff
    SCENE_showSubWindow
    
    ; wait for cd audio to start
;     SYNC_varTime 2 $00
  
    ; TEST
;     SCENE_waitForDspOnOffCounter 1
    SCENE_fakeBlackoutsOn
    
    ;==========================
    ; wait until safe start point
    ;==========================
    
;     cut_waitForFrameMinSec 0 2.000
  
    ;==========================
    ; part 1
    ;==========================
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1B8_1FC
    
;     SCENE_spriteFloodOn
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2502-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2502&$1FFF,$FF
    
    ; "well then..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2502_0.bin"
    
    SYNC_varTime 1 $70
    cut_waitForFrameMinSec 0 1.781
    cut_swapAndShowBuf
    
    ; "here you go!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2502_1.bin"
    cut_waitForFrameMinSec 0 3.687
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 5.794
    cut_subsOff
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2502-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2502&$1FFF,$00
    
    SCENE_setSubWindowSpeed 2
    SCENE_doSubWindowCloseAni
    
    ; blackout after orb scene
    SCENE_waitForDspOnOffCounter $3
;     SCENE_hideSubWindow
;     cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2502-$4000)/$2000)),\
;       rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2502&$1FFF,$00
    
    cut_waitForFrameMinSec 0 22.842-1.000
    
    ; "ostracon..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2502_4.bin"
    SYNC_varTime 5 $556
    cut_waitForFrameMinSec 0 22.842
    cut_swapAndShowBuf
    
      ; "bring it on"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2502_6.bin"
    cut_waitForFrameMinSec 0 26.177
    cut_subsOff
    
    SYNC_varTime 6 $67A
    cut_waitForFrameMinSec 0 27.736
    cut_swapAndShowBuf
    
    ; "i can spare you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2502_7.bin"
    cut_waitForFrameMinSec 0 30.617
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 32.224
    cut_subsOff
    
    cut_terminator
.ends

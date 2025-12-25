;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_2202"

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

; preloaded data block
unbackgroundMetabank "scene_2202_rsrc0a", $0B00, $1FFF
; TEST: did fixing this break anything?
; unbackgroundMetabank "scene_2202_rsrc0a", $7200, $7FFF
; unbackgroundMetabank "scene_2202_rsrc0b", $7200, $7FFF
unbackgroundMetabank "scene_2202_rsrc0c", $5100, $7FFF

unbackgroundMetabank "scene_2202_rsrc1d", $6800, $7FFF
fillWithFF metabank_scene_2202_rsrc1d,$8000,$FFFF

unbackgroundMetabank "scene_2202_rsrc2d", $6000, $7FFF
fillWithFF metabank_scene_2202_rsrc2d,$8000,$FFFF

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

; ; product of these two numbers must be greater than size of any file to be loaded
; .define numPreSubLoadSegs 8
; .define bytesPerPreSubLoadSeg $180
; 
; makeSemiSuperfreeSection "scene_2202 prerendered subs 1",metabank_scene_2202_rsrc0a,metabank_scene_2202_rsrc0b
;   importData_split "out/grp/scene2202_subs_0.bin","preSub_0_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg
;   importData_split "out/grp/scene2202_subs_1.bin","preSub_1_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg
;   importData_split "out/grp/scene2202_subs_7.bin","preSub_7_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg
; ;   preSub_99_grp_0:
; ;   .incbin "out/grp/scene2202_subs_99.bin"
; .ends
; 
; makeSemiSuperfreeSection "scene_2202 prerendered subs 2",metabank_scene_2202_rsrc0a,metabank_scene_2202_rsrc0b
;   preSub_0_map_0:
;   .incbin "out/maps/scene2202_subs_0.bin"
;   preSub_1_map_0:
;   .incbin "out/maps/scene2202_subs_1.bin"
;   preSub_7_map_0:
;   .incbin "out/maps/scene2202_subs_7.bin"
; ;   preSub_99_map_0:
; ;   .incbin "out/maps/scene2202_subs_99.bin"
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

makeOverwriteSection "ad_play sync 1",auto_sceneMainBank,$6E93
  jsr doAdPlaySync
.ends

; makeFreeSection "ad_play sync 2",auto_sceneMainBank
makeAppendSection "ad_play sync 2","scene extra code"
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

makeOverwriteSection "ad_cplay sync 1",auto_sceneMainBank,$6E9D
  jsr doAdCplaySync
.ends

;============================
; don't clear all of vram when this would overwrite subtitle graphics
;============================

; makeOverwriteSection "doFullVramClear hack 1",\
;     auto_sceneMainBank,(auto_doFullVramClear+($47C2-$47BE))
;   jmp doScene2202FullVramClear
; .ends
; 
; makeAppendSection "doFullVramClear hack 2","scene extra code"
;   doScene2202FullVramClear:
;     ; make up work (set high byte of clear size)
;     lda #$80
;     sta $11.b
;     
;     lda dspOnOffCounter.w
; ;     cmp #$33
; ;     beq @doSmallClear
; ;     cmp #$2D
; ;     beq @doSmallClear
; ;     cmp #$1B
; ;     beq @doSmallClear
;     ; final scene
;     cmp #$2E
;     bne @done
;     @doSmallClear:
;       ; only clear first 0x7000 words of vram
;       lda #$70
;       sta $11.b
; ;       bra @done
;     +:
;     
;     @done:
;     jmp auto_doFullVramClear+($47C6-$47BE)
; .ends

;============================
; don't overwrite tiles where this would interfere with subtitles
;============================

; makeOverwriteSection "special scene pattern load 1",auto_sceneMainBank,(auto_writeVramPatternsStd+($464B-$4641))
;   jmp doSpecialScenePatternLoadCheck
; .ends
; 
; ; makeFreeSection "special scene pattern load 2",auto_sceneMainBank
; makeAppendSection "special scene pattern load 2","scene extra code"
;   doSpecialScenePatternLoadCheck:
;     lda dspOnOffCounter.w
;     
;     ; atolshan+tamrin sprite patch
;     ; (used in two different scenes)
;     cmp #$26
;     beq @doAtolTamSpriteCheck
;     cmp #$20
;     beq @doAtolTamSpriteCheck
;     cmp #$1C
;     bne +
;     @doAtolTamSpriteCheck:
;     lda $11.b
;     bne +
;     lda $10.b
;     cmp #$20
;     bne +
;       lda #<($0020-$04)
;       sta $10.b
;       lda #>($0020-$04)
;       sta $11.b
;       bra @done
;     +:
;     
;     ; emerald dragon turning to mountain
;     cmp #$2C
;     bne +
;     lda $11.b
;     cmp #$01
;     bne +
;     lda $10.b
;     cmp #$68
;     bne +
;       lda #<($0168-$60)
;       sta $10.b
;       lda #>($0168-$60)
;       sta $11.b
;       bra @done
;     +:
;     
;     @done:
;     jmp auto_writeVramPatternData+($4771-$4771)
; .ends

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
  spriteAllocArray_1B0_1FC:
    .db $1B0 / 2
    .db $1B2 / 2
    .db $1B4 / 2
    .db $1B6 / 2
  spriteAllocArray_1B8_1FC:
    .db $1B8 / 2
    .db $1BA / 2
  spriteAllocArray_1BC_1FC:
    .db $1BC / 2
    .db $1BE / 2
  spriteAllocArray_1C0_1FC:
    .db $1C0 / 2
    .db $1C2 / 2
  spriteAllocArray_1C4_1FC:
    .db $1C4 / 2
    .db $1C6 / 2
  spriteAllocArray_1C8_1FC:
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
  spriteAllocArray_1DA_1FC:
    .db $1DA / 2
  spriteAllocArray_1DC_1FC:
    .db $1DC / 2
    .db $1DE / 2
  spriteAllocArray_1E0_1FC:
    .db $1E0 / 2
  spriteAllocArray_1E2_1FC:
    .db $1E2 / 2
  spriteAllocArray_1E4_1FC:
    .db $1E4 / 2
    .db $1E6 / 2
  spriteAllocArray_1E8_1FC:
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
  
;   spriteAllocArray_atolTam:
;     SCENE_makeSpriteAllocArray_byRange \
;       $020,$040,\
;       $1E0,$1FC
  spriteAllocArray_atolTam:
    SCENE_makeSpriteAllocArray_byRange \
      $020,$040
  
  spriteAllocArray_load1:
    SCENE_makeSpriteAllocArray_byRange \
      $1C8,$1F8
    
  nullTile:
    .rept $20
      .db $00
    .endr
  
;   turnSpritesOff:
;     rmb6 CRL_M.b
;     rts
;   
;   turnSpritesOn:
;     smb6 CRL_M.b
;     rts
  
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
;     SCENE_spriteFloodOn
    
;     cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doScene2202PrerenderedSubHack-$4000)/$2000)),\
;       rcrStateHandler_waitingForPicEnd@doScene2202PrerenderedSubHack&$1FFF,$FF
  
    ; TEST
;     SCENE_waitForDspOnOffCounter 1
    SCENE_fakeBlackoutsOn
  
    ;==========================
    ; part 1
    ;==========================
    
;     SCENE_showSubWindow
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    SCENE_setSpriteAllocArrayBase spriteAllocArray_atolTam
    
    ; blackout before atolshan -> falna+haslam pan
;     SCENE_waitForDspOnOffCounter $8
;     SCENE_showSubWindow
    
    ; blackout after atolshan -> falna+haslam pan
;     SCENE_waitForDspOnOffCounter $A
;     SCENE_hideSubWindow

    SYNC_varTime $01 $67

    cut_waitForFrameMinSec 0 9.247-1.000
    
    ; "did we do it"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_0.bin"
    
    SYNC_varTime $02 $229
    cut_waitForFrameMinSec 0 9.247
    cut_swapAndShowBuf
    
      ; "i can't sense"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_1.bin"
    cut_waitForFrameMinSec 0 10.642
    cut_subsOff
    
    SYNC_varTime $03 $2C2
    cut_waitForFrameMinSec 0 11.804
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 15.125
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1B8_1FC
    
    SYNC_varTime $04 $4B6
    
    cut_waitForFrameMinSec 0 31.395-3.000
    
    ; "i suppose this"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_3.bin"
    
    SYNC_varTime $05 $758
    cut_waitForFrameMinSec 0 31.395
    cut_swapAndShowBuf
    
    ; "their work left"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_4.bin"
    cut_waitForFrameMinSec 0 35.512
    cut_swapAndShowBuf
    
      ; "and our own"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_5.bin"
    cut_waitForFrameMinSec 0 36.923
    cut_subsOff
    
    SYNC_varTime $06 $8E3
    cut_waitForFrameMinSec 0 38.036
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 40.393
    cut_subsOff
    
    ; "is it really"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_7.bin"
    
    SYNC_varTime $07 $B0C
    cut_waitForFrameMinSec 0 47.266
    cut_swapAndShowBuf
    
    ; "huh?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_8.bin"
    
    SYNC_varTime $08 $B6B
    cut_waitForFrameMinSec 0 48.856
    cut_swapAndShowBuf
    
      ; "for us, perhaps"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_9.bin"
    cut_waitForFrameMinSec 0 48.856+1.500
    cut_subsOff
    
    SYNC_varTime $09 $BF5
    cut_waitForFrameMinSec 0 51.172
    cut_swapAndShowBuf
    
      ; "that's right"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_10.bin"
    cut_waitForFrameMinSec 0 55.509
    cut_subsOff
    
    SYNC_varTime $0A $D95
    cut_waitForFrameMinSec 0 58.112
    cut_swapAndShowBuf
    
    ; "first, we"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_11.bin"
    cut_waitForFrameMinSec 1 0.137
    cut_swapAndShowBuf
    
    ; "then, with our"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_12.bin"
    
    SYNC_varTime $0B $EA1
    cut_waitForFrameMinSec 1 2.582
    cut_swapAndShowBuf
    
    ; "we need to"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_13.bin"
    cut_waitForFrameMinSec 1 4.865
    cut_swapAndShowBuf
    
      ; "depending on"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_14.bin"
    cut_waitForFrameMinSec 1 9.355
    cut_subsOff
    
    SYNC_varTime $0C $109C
    cut_waitForFrameMinSec 1 11.065
    cut_swapAndShowBuf
    
      ; "th-that's right"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_15.bin"
    cut_waitForFrameMinSec 1 16.694
    cut_subsOff
    
    SYNC_varTime $0D $123C
    cut_waitForFrameMinSec 1 18.009
    cut_swapAndShowBuf
    
      ; "yes, you're exactly"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_16.bin"
    cut_waitForFrameMinSec 1 19.935
    cut_subsOff
    
    cut_waitForFrameMinSec 1 22.309
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 23.621+0.500
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_atolTam
    
    cut_waitForFrameMinSec 1 31.092-2.000
    
    ; "wait! something's"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_17.bin"
    
    SYNC_varTime $0E $154C
    cut_waitForFrameMinSec 1 31.092
    cut_swapAndShowBuf
    
      ; "what's wrong"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_19.bin"
    cut_waitForFrameMinSec 1 33.740
    cut_subsOff
    
    SYNC_varTime $0F $15FC
    cut_waitForFrameMinSec 1 34.055
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 35.508
    cut_subsOff
    
    ; "zandig should be"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_21.bin"
    
    SYNC_varTime $10 $16A6
    cut_waitForFrameMinSec 1 37.002
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    ; "but there's tremendous"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_22.bin"
    cut_waitForFrameMinSec 1 39.337
    cut_swapAndShowBuf
    
      ; "what is this"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_23.bin"
    cut_waitForFrameMinSec 1 41.489
    cut_subsOff
    
    cut_waitForFrameMinSec 1 42.867
    cut_swapAndShowBuf
    
    ; "it's swelling up"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_24.bin"
    cut_waitForFrameMinSec 1 44.710
    cut_swapAndShowBuf
    
      SCENE_setSpriteAllocArrayBase spriteAllocArray_atolTam
      
      ; "what!?"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_25.bin"
    cut_waitForFrameMinSec 1 46.606
    cut_subsOff
    
    SYNC_varTime $11 $1943
    cut_waitForFrameMinSec 1 48.088
    cut_swapAndShowBuf
    
    ; "then he's still"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_26.bin"
    cut_waitForFrameMinSec 1 49.528
    cut_swapAndShowBuf
    
      ; "the time has come"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_27.bin"
    cut_waitForFrameMinSec 1 52.118
    cut_subsOff
    
    SYNC_varTime $12 $1A9A
    cut_waitForFrameMinSec 1 53.795
    cut_swapAndShowBuf
  
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    SCENE_setSpriteAllocArrayBase spriteAllocArray_load1
    
    ; "atolshan"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_28.bin"
    cut_waitForFrameMinSec 1 56.103
    cut_swapAndShowBuf
    
    ; "align the emerald"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_29.bin"
    cut_waitForFrameMinSec 1 57.622
    cut_swapAndShowBuf
    
    ; "then stab"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_30.bin"
    cut_writeBackQueueToAltSat $7E00
    cut_waitForFrameMinSec 1 59.992
;     cut_waitForFrameMinSec 2 0.006
    cut_swapAndShowBuf
    ; game actually does a pretty good job of covering for the load
    ; transition here: the above line plays while the next block is being
    ; loaded from the disc.
    ; this means the game isn't doing sprite updates, so have to force it.
    cut_showWithAltSat $7E00
    
    cut_waitForFrameMinSec 2 3.130
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    ; wait for block 1 to finish loading
    SYNC_varTime $13 $1C7E
;     SYNC_varTime $17 $2555
    
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_2202_rsrc1a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_2202_rsrc1a,metabank_scene_2202_rsrc1d
  subtitleScript_part2_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_2202_rsrc1a,subtitleScript_part3_start,subtitleScript_part3_end
    
    cut_waitForFrameMinSec 2 51.749-2.000
    
    ; "is this..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_32.bin"
    
    SYNC_varTime $18 $2828
    cut_waitForFrameMinSec 2 51.749
    cut_swapAndShowBuf
      
      SCENE_spriteFloodOn
      
      ; "with zandig's death"
      cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2202_34.bin"
      .incbin "out/script/scene/scene_2202_34.bin" READ 32
    cut_waitForFrameMinSec 2 55.153
    cut_subsOff
    
    ; blackout before emerald dragon scene 1
    ; (NOTE: the game appears to be doing something dumb here that continually
    ; increases the counter throughout this scene; i assume it's hiding sprites
    ; in order to show certain frames of the talking animation or something?
    ; very weird.)
    SCENE_waitForDspOnOffCounter $35
    SCENE_showSubWindow
    
    .incbin "out/script/scene/scene_2202_34.bin" SKIP 32
    .db sceneOp_finishCurrentLine
    
    SYNC_varTime $19 $2956
    cut_waitForFrameMinSec 2 56.796
    cut_swapAndShowBuf
    
      ; "in but moments"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_36.bin"
    cut_waitForFrameMinSec 3 3.192
    cut_subsOff
    
    SYNC_varTime $1A $2B17
    cut_waitForFrameMinSec 3 4.304
    cut_swapAndShowBuf
    
    ; "now hurry"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_37.bin"
    cut_waitForFrameMinSec 3 8.567
    cut_swapAndShowBuf
    
    ; "ride upon"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_38.bin"
;     cut_waitForFrameMinSec 3 9.679
;     cut_swapAndShowBuf
    
    ; "oh no"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_39.bin"
    
    ; blackout after emerald dragon scene 1
    SCENE_waitForDspOnOffCounter $44
    SCENE_hideSubWindow
    
    SYNC_varTime $1B $2CDC
    cut_waitForFrameMinSec 3 11.883
    cut_swapAndShowBuf
    
    ; "then the town"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_40.bin"
    cut_waitForFrameMinSec 3 13.469
    cut_swapAndShowBuf
    
    ; "no man"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_41.bin"
    
    ; blackout before emerald dragon scene 2
    SCENE_waitForDspOnOffCounter $46
    SCENE_showSubWindow
    
    SYNC_varTime $1C $2DD3
    cut_waitForFrameMinSec 3 15.988
    cut_swapAndShowBuf
    
    ; "none can quell"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_43.bin"
    cut_waitForFrameMinSec 3 22.231
    cut_swapAndShowBuf
    
    ; "what am i supposed"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_45.bin"
    
    ; blackout after emerald dragon scene 2
    SCENE_waitForDspOnOffCounter $52
    SCENE_hideSubWindow
    
    SYNC_varTime $1D $3086
    cut_waitForFrameMinSec 3 27.518
    cut_swapAndShowBuf
    
      ; "atolshan"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_46.bin"
    cut_waitForFrameMinSec 3 30.424
    cut_subsOff
    
    SYNC_varTime $1E $31CE
    cut_waitForFrameMinSec 3 32.997
    cut_swapAndShowBuf
    
      ; "tamrin"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_47.bin"
    cut_waitForFrameMinSec 3 34.168
    cut_subsOff
    
    SYNC_varTime $1F $3268
    cut_waitForFrameMinSec 3 35.579
    cut_swapAndShowBuf
    
    ; "i don't believe"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_48.bin"
    cut_waitForFrameMinSec 3 36.973
    cut_swapAndShowBuf
    
    ; "but i think that"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_49.bin"
    cut_waitForFrameMinSec 3 40.012
    cut_swapAndShowBuf
    
      ; "for the sake of"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_50.bin"
    cut_waitForFrameMinSec 3 44.361
    cut_subsOff
    
    SYNC_varTime $20 $34D6
    cut_waitForFrameMinSec 3 45.972
    cut_swapAndShowBuf
    
    ; "and for"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_51.bin"
    cut_waitForFrameMinSec 3 49.757
    cut_swapAndShowBuf
    
    ; "we must live"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_52.bin"
    cut_waitForFrameMinSec 3 53.492
    cut_swapAndShowBuf
      
      ; create empty sprite buf at $0F00
      .rept 16 INDEX count
        cut_writeVram $87,nullTile&$1FFF,$0F00+(count*$10),$20
      .endr
      
      ; "that's right"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2202_53.bin"
    cut_waitForFrameMinSec 3 55.559
    cut_subsOff
    cut_showWithAltSat $0F00
    
    SYNC_varTime $22 $37F3
    cut_waitForFrameMinSec 3 59.278
    cut_swapAndShowBuf
    
    ; "it's not just"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_54.bin"
    cut_waitForFrameMinSec 4 1.312
    cut_swapAndShowBuf
    
    ; "there must be"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_55.bin"
    cut_waitForFrameMinSec 4 3.147
    cut_swapAndShowBuf
    
    ; "right, tamrin"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_56.bin"
    
    SYNC_varTime $23 $39FE
;     cut_waitForFrameMinSec 4 9.873
    cut_waitForFrameMinSec 4 8.053
    cut_swapAndShowBuf
    
    ; "fly away"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_58.bin"
    
    SYNC_varTime $24 $3A86
    cut_waitForFrameMinSec 4 10.304
    cut_swapAndShowBuf
    
    ; "go with the"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2202_59.bin"
    cut_waitForFrameMinSec 4 11.761
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 4 13.679
    cut_subsOff
    
    SCENE_fakeBlackoutsOff
    
;     cut_waitForFrameMinSec 5 18.016
    
    cut_terminator
    
;     cut_waitForFrameMinSec 0 26.532
;     cut_swapAndShowBuf
;     
;     ; "but with my power"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_6.bin"
;     cut_waitForFrameMinSec 0 31.721
;     cut_swapAndShowBuf
;     
; ;       ; "return with me"
; ;       cut_startNewString -1
; ;       SCENE_addString "out/script/scene/scene_2202_7.bin"
;       SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_2202_rsrc0a,"preSub_7_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg,$0800
;     cut_waitForFrameMinSec 0 37.561-0.100
;     cut_subsOff
;     
;     ; blackout before dragon horiz 2
;     SCENE_waitForDspOnOffCounter $6
;     SCENE_showSubWindow
;     cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doScene2202PrerenderedSubHack-$4000)/$2000)),\
;       rcrStateHandler_waitingForPicEnd@doScene2202PrerenderedSubHack&$1FFF,$FF
;     
;     SYNC_varTime $04 $90A
;     cut_waitForFrameMinSec 0 38.641
;     SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_2202_rsrc0a,"preSub_7_map",1,$200,$0700
; ;     cut_swapAndShowBuf
;     
;     ; "we shall build"
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_std_revOrder
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_8.bin"
;     
;     cut_waitForFrameMinSec 0 43.503-0.200
; ;     cut_subsOff
;     cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doScene2202PrerenderedSubHack-$4000)/$2000)),\
;       rcrStateHandler_waitingForPicEnd@doScene2202PrerenderedSubHack&$1FFF,$00
;     
;     ; blackout after dragon horiz 2
;     SCENE_waitForDspOnOffCounter $8
;     SCENE_hideSubWindow
;     
;     SYNC_varTime $05 $A50
;     cut_waitForFrameMinSec 0 44.098
;     cut_swapAndShowBuf
;     
;       ; "emerald dragon"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2202_9.bin"
;     cut_waitForFrameMinSec 0 49.238
;     cut_subsOff
;     
;     SYNC_varTime $06 $BD2
;     cut_waitForFrameMinSec 0 50.544
;     cut_swapAndShowBuf
;     
;     ; "i will..."
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_10.bin"
;     cut_writeBackQueueToAltSat $0700
;     
;     ; blackout before dragon horiz 3
;     SCENE_waitForDspOnOffCounter $A
;     
;     ; this is in the middle of a blackout; we have to use an alt sat to switch
;     ; immediately
;     cut_waitForFrameMinSec 0 52.808
;     cut_swapAndShowBuf
;     ; HACK: temporarily switch main sat location to $0700
;     ; immediately overwrite SAT_ADR to avoid 1-frame glitch
;     cut_writeMem $F8,$2215&$1FFF,$07
;     ; modify code that sets SAT_ADR on each redraw
;     cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$07
;     ; uninhibit sprite clear and refresh
;     cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
;     cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$00
;     cut_showWithAltSat $0700
; ;     cut_writeBackQueueToAltSat $7F00
;     
;     cut_waitForFrameMinSec 0 53.754
;     cut_subsOff
;     
;     ; HACK: restore original sat location
;     ; immediately overwrite SAT_ADR to avoid 1-frame glitch
;     cut_writeMem $F8,$2215&$1FFF,$7F
;     cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7F
; ;     cut_showWithAltSat $7F00
;     
;     ; "i will remain"
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_std_revOrder
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_11.bin"
;     
;     SYNC_varTime $07 $D7B
;     cut_waitForFrameMinSec 0 57.609
;     cut_swapAndShowBuf
;     
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2202_13.bin"
; ;     cut_waitForFrameMinSec 1 1.196
;     cut_waitForFrameMinSec 1 1.359
;     cut_subsOff
;     
;     SYNC_varTime $09 $F72
;     cut_waitForFrameMinSec 1 6.026
;     cut_swapAndShowBuf
;     
;       SCENE_spriteFloodOn
;       ; "after all"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2202_14.bin"
; ;     cut_waitForFrameMinSec 1 6.026+1.500
;     cut_waitForFrameMinSec 1 7.303
;     cut_subsOff
;     
;     ; blackout before atolshan turn
;     ; TODO: can probably patch over static sprite overlay with tiles and get
;     ; rid of sub window
;     SCENE_waitForDspOnOffCounter $14
;     SCENE_showSubWindow
;     
;     SYNC_varTime $0A $104B
;     cut_waitForFrameMinSec 1 9.660
;     cut_swapAndShowBuf
;     
;       SCENE_spriteFloodOff
;       ; "i'll never leave"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2202_15.bin"
;     cut_waitForFrameMinSec 1 12.586
;     cut_subsOff
;     
;     ; blackout after atolshan turn
;     SCENE_waitForDspOnOffCounter $16
;     SCENE_hideSubWindow
;     
;     SYNC_varTime $0B $113D
;     cut_waitForFrameMinSec 1 13.723
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 1 16.846
;     cut_subsOff
;     
; ;     SYNC_varTime $0C $12DF
; ;     cut_waitForFrameMinSec 1 13.723
; ;     cut_swapAndShowBuf
;     
;     ; wait for block load
;     SYNC_varTime $0D $13EB
    
    ; load new script data
    cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_2202_rsrc1a,metabank_scene_2202_rsrc1d
  subtitleScript_part3_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_2202_rsrc1a,subtitleScript_part4_start,subtitleScript_part4_end
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
;     
;     SYNC_varTime $0E $14D2
; ;     cut_waitForFrameMinSec 1 29.002
;     
;     ; "anyway"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_16.bin"
;     
;     cut_waitForFrameMinSec 1 30.871
;     cut_swapAndShowBuf
;     
;     ; "guess maybe"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_17.bin"
;     cut_waitForFrameMinSec 1 32.343
;     cut_swapAndShowBuf
;     
;       ; "well then, i'll"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2202_19.bin"
;     cut_waitForFrameMinSec 1 35.437
;     cut_subsOff
;     
;     SYNC_varTime $0F $1657
;     cut_waitForFrameMinSec 1 37.776
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 1 39.756
;     cut_subsOff
;     
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_atolTam2
;     
;     cut_waitForFrameMinSec 1 41.010-0.800
;     
;     ; "chaperoning"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_20.bin"
;     
;     SYNC_varTime $10 $17A0
;     cut_waitForFrameMinSec 1 41.010
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 1 42.850
;     cut_subsOff
;     
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
;     
;     SYNC_varTime $11 $1891
; ;     cut_waitForFrameMinSec 1 45.044
;     
;     ; "excuse me"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_21.bin"
;     
;     cut_waitForFrameMinSec 1 45.799
;     cut_swapAndShowBuf
;     
;     ; "what's that"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_22.bin"
;     cut_waitForFrameMinSec 1 47.154
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 1 49.357-0.500
;     cut_subsOff
;     
;     cut_waitForFrameMinSec 1 58.953-2.000
;     
;     ; "atolshan, tamrin"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_24.bin"
;     
;     SYNC_varTime $13 $1BD2
;     cut_waitForFrameMinSec 1 58.953
;     cut_swapAndShowBuf
;     
;     ; "you've no plans"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_25.bin"
;     cut_waitForFrameMinSec 2 1.153
;     cut_swapAndShowBuf
;     
;     ; "then why don't you"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_26.bin"
;     cut_waitForFrameMinSec 2 3.951
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 2 7.486
;     cut_subsOff
;     
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_atolTam2
;     
;     ; "i like the sound"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_27.bin"
;     
;     SYNC_varTime $14 $1E31
;     cut_waitForFrameMinSec 2 9.100
;     cut_swapAndShowBuf
;     
;     ; "what do you say"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_28.bin"
;     cut_waitForFrameMinSec 2 11.068
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 2 12.063+0.500
;     cut_subsOff
;     
;     ; "even if i say"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_29.bin"
;     
;     SYNC_varTime $15 $1F3F
;     cut_waitForFrameMinSec 2 14.850
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 2 17.912
;     cut_subsOff
;     
;     ; "hmm, well..."
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_30.bin"
;     
;     SYNC_varTime $16 $2072
;     cut_waitForFrameMinSec 2 18.742
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 2 18.742+1.500
;     cut_subsOff
;     
;     ; tile 7EF must be clear for ending
;     cut_writeVram $87,nullTile&$1FFF,$7EF0,$20
;     
; ;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
; ;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D0_1FC
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_dragonEnd1
;     
;     ; "young people"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_31.bin"
;     
;     ; enable special sprite hiding for final scene
;     cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2202-$4000)/$2000)),\
;       rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2202&$1FFF,$FF
    
    ; load new script data
    cut_jump subtitleScript_part3_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part3_end:
.ends

makeSemiSuperfreeSection "subtitle section 4",metabank_scene_2202_rsrc1a,metabank_scene_2202_rsrc1d
  subtitleScript_part4_start:
;     ;==========================
;     ; final segment
;     ;==========================
;     
;     ; wait for load + cd audio
;     SYNC_varTime $17 $00
;     
;     ; blackout before final dragon scene 1 (pan)
;     SCENE_waitForDspOnOffCounter $28
;     SCENE_showSubWindow
;     
;     cut_waitForFrameMinSec 0 0.086
;     cut_swapAndShowBuf
;     
;     ; "perhaps you have not"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_32.bin"
;     cut_waitForFrameMinSec 0 2.182
;     cut_swapAndShowBuf
;     
;       ; "being young"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2202_33.bin"
; ;     cut_waitForFrameMinSec 0 5.310
; ;     cut_subsOff
;     
;     cut_waitForFrameMinSec 0 6.001
;     cut_swapAndShowBuf
;     
;     ; blackout before final dragon scene 2 (group shot)
; ;     SCENE_waitForDspOnOffCounter $2A
; ;     SCENE_hideSubWindow
;     
;     cut_waitForFrameMinSec 0 10.920
;     cut_subsOff
;     
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_dragonMountain
;     
;     ; "tread the path"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_34.bin"
;     cut_waitForFrameMinSec 0 12.656
;     cut_swapAndShowBuf
;     
;     ; "even should it be"
;     cut_startNewString -1
;     .incbin "out/script/scene/scene_2202_35.bin" READ 24
; ;     SCENE_addString "out/script/scene/scene_2202_35.bin"
;     
;     ; blackout before final dragon scene 3 (turn to mountain)
;     SCENE_waitForDspOnOffCounter $2C
;     SCENE_showSubWindow
;     
;     .incbin "out/script/scene/scene_2202_35.bin" SKIP 24
;     .db sceneOp_finishCurrentLine
;     
;     cut_waitForFrameMinSec 0 15.848
;     cut_swapAndShowBuf
;     
;     ; "that is the proof"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_36.bin"
;     cut_waitForFrameMinSec 0 21.612
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 0 24.777
;     cut_subsOff
;     
;     ; blackout before final dragon scene 4 (credits)
; ;     SCENE_waitForDspOnOffCounter $2E
;     
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_final
;     
;     ; needs a delay to avoid overwriting content before fade completes
; ;     cut_waitForFrameMinSec 0 26.095-1.500
;     
;     ; "yes"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_37.bin"
;     cut_waitForFrameMinSec 0 26.095
; ;     cut_waitForFrameMinSec 0 27.359
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 0 30.677+0.600
;     cut_subsOff
;     
;     ; "take upon yourselves"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_39.bin"
;     cut_waitForFrameMinSec 0 33.132
;     cut_swapAndShowBuf
;     
;     ; "fleeting and beautiful"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2202_40.bin"
;     cut_waitForFrameMinSec 0 35.446
;     cut_swapAndShowBuf
;     
;     ; close window after last line ends
; ;     SCENE_setSubWindowSpeed 1
;     cut_waitForFrameMinSec 0 40.406
;     cut_subsOff
;     SCENE_doSubWindowCloseAni
;     
;     ; have to do this or the final image won't show!
;     ; boy, i'm glad i sat through the whole credits sequence just in case!!
;     SCENE_fakeBlackoutsOff
    
    cut_terminator
  subtitleScript_part4_end:
.ends

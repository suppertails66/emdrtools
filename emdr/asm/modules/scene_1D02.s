;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1D02"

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

unbackgroundMetabank "scene_1D02_rsrc1c", $E800, $FFFF
unbackgroundMetabank "scene_1D02_rsrc1d", $0000, $9FFF
fillWithFF metabank_scene_1D02_rsrc1d,$A000,$FFFF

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
; don't clear all of vram when this would overwrite subtitle graphics
;============================

makeOverwriteSection "doFullVramClear hack 1",\
    auto_sceneMainBank,(auto_doFullVramClear+($47C2-$47BE))
  jmp doScene1D02FullVramClear
.ends

makeAppendSection "doFullVramClear hack  2","scene extra code"
  doScene1D02FullVramClear:
    ; make up work (set high byte of clear size)
    lda #$80
    sta $11.b
    
    lda dspOnOffCounter.w
    cmp #$33
    beq @doSmallClear
    cmp #$2D
    beq @doSmallClear
    cmp #$1B
    beq @doSmallClear
    cmp #$15
    bne @done
    @doSmallClear:
      ; only clear first 0x7000 words of vram
      lda #$70
      sta $11.b
;       bra @done
    +:
    
    @done:
    jmp auto_doFullVramClear+($47C6-$47BE)
.ends

;============================
; don't overwrite tiles where this would interfere with subtitles
;============================

makeOverwriteSection "special scene pattern load 1",auto_sceneMainBank,(auto_writeVramPatternsStd+($464B-$4641))
  jmp doSpecialScenePatternLoadCheck
.ends

makeFreeSection "special scene pattern load 2",auto_sceneMainBank
  doSpecialScenePatternLoadCheck:
    ; check for tamrin pans where space is needed
    lda dspOnOffCounter.w
    
    ; pan 2/3: tiles past $7800 are not displayed, so don't overwrite them
    cmp #$2B
    beq @isPan23
    cmp #$19
    bne +
    @isPan23:
      lda #<$0680
      sta $10.b
      lda #>$0680
      sta $11.b
      bra @done
    +:
    
    ; pan 4: tiles past $7800 are not displayed, so don't overwrite them
    cmp #$31
    bne +
      lda #<$0680
      sta $10.b
      lda #>$0680
      sta $11.b
      bra @done
    +:
    
    @done:
    jmp auto_writeVramPatternData+($4771-$4771)
.ends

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
  
;   spriteAllocArray_groupPan:
;     SCENE_makeSpriteAllocArray_byRange \
;       $018,$020,\
;       $038,$040,\
;       $0D0,$0E0,\
;       $12E,$13E
  
  nullTile:
    .rept $20
      .db $00
    .endr
  
  doTamrinScene:
    ; sprites off
    rmb6 CRL_M.b
;     lda #(doCallBiosNoParams@scene1D02DspOnSpriteOnSkip_endPos-(doCallBiosNoParams@scene1D02DspOnSpriteOnSkip+1))
;     sta doCallBiosNoParams@scene1D02DspOnSpriteOnSkip.w
    rts
  
.block "scene 1D02 subtitle data"
  doScriptReload:
    cut_loadNewScriptSegment 0,0,0
  defaultSubtitleScriptPtr:
    ;==========================
    ; init
    ;==========================
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
    
    SCENE_installCustomLineInterrupt
    SCENE_showSubWindow
;     SCENE_spriteInhibitDuringFakeBlackoutOff
    SCENE_spriteFloodOn
    
    ; wait for cd audio to start
    ; (note: no block load at start, so this occurs at 1 instead of 2)
    SYNC_varTime 1 $00
  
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
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    ; "no! there's nowhere"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_1.bin"
    
    SCENE_setSubWindowSpeed 2
;     cut_waitForFrameMinSec 0 6.875-0.500
;     SCENE_doSubWindowOpenAni
    
    cut_waitForFrameMinSec 0 6.875
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 9.634
    cut_subsOff
    
    SCENE_doSubWindowCloseAni
    
    ; blackout before group scene
;     SCENE_waitForDspOnOffCounter $1
;     SCENE_showSubWindow
    
    ; "watch out!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_2.bin"
    
    ; blackout after group scene
;     SCENE_waitForDspOnOffCounter $2
;     SCENE_hideSubWindow
    
    ; blackout before saoshuyant scene
    SCENE_waitForDspOnOffCounter $3
    ; HACK: temporarily switch main sat location to $0D00
    ; immediately overwrite SAT_ADR to avoid 1-frame glitch
;     cut_writeMem $F8,$2215&$1FFF,$0D
    ; modify code that sets SAT_ADR on each redraw
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$0D
    
    cut_waitForFrameMinSec 0 12.845
    cut_swapAndShowBuf
    
    ; set up blank sat for hiding subtitles during blackout
    .rept $10 INDEX count
      cut_writeVram $87,nullTile&$1FFF,$0C00+(count*$10),$20
    .endr
    
    ; blackout before tamrin scene
    SCENE_waitForDspOnOffCounter $5
    ; HACK: restore original sat location
    cut_writeMem $F8,$2215&$1FFF,$7F
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7F
    
;     cut_waitForFrameMinSec 0 15.554
    cut_waitForFrameMinSec 0 15.554-0.500
    cut_showWithAltSat $0C00
    cut_subsOff
    cut_callRoutine doTamrinScene
    cut_writeMem $87,doCallBiosNoParams@scene1D02DspOnSpriteOnSkip&$1FFF,(doCallBiosNoParams@scene1D02DspOnSpriteOnSkip_endPos-(doCallBiosNoParams@scene1D02DspOnSpriteOnSkip+1))
    
    ; blackout after tamrin scene
    SCENE_waitForDspOnOffCounter $7
    ; sprites will now be re-enabled when DSPON is used
    cut_writeMem $87,doCallBiosNoParams@scene1D02DspOnSpriteOnSkip&$1FFF,$00
    
    ; group scene 2
;     SCENE_waitForDspOnOffCounter $8
    
    ; blackout before tamrin scene 2
    SCENE_waitForDspOnOffCounter $9
    cut_callRoutine doTamrinScene
    cut_writeMem $87,doCallBiosNoParams@scene1D02DspOnSpriteOnSkip&$1FFF,(doCallBiosNoParams@scene1D02DspOnSpriteOnSkip_endPos-(doCallBiosNoParams@scene1D02DspOnSpriteOnSkip+1))
    
    ; end of blackout after tamrin scene 2
    SCENE_waitForDspOnOffCounter $A
    ; sprites will now be re-enabled when DSPON is used
;     cut_waitForFrameMinSec 0 16.554
    cut_writeMem $87,doCallBiosNoParams@scene1D02DspOnSpriteOnSkip&$1FFF,$00
  
    ;==========================
    ; part 2
    ;==========================
    
    ; wait for cd audio to start
    SYNC_varTime 3 $00
    
    ; "tamrin..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_4.bin"
    cut_waitForFrameMinSec 0 14.821
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 14.821+1.500
    cut_subsOff
    
    ; scene before tamrin pan
    SCENE_waitForDspOnOffCounter $11
;     SCENE_fakeBlackoutsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E4_1FC
    
    ; blackout before tamrin pan
    SCENE_waitForDspOnOffCounter $13
;     cut_showWithAltSat $0F00
    ; HACK: temporarily switch main sat location to $0F00
    ; immediately overwrite SAT_ADR to avoid 1-frame glitch
;     cut_writeMem $F8,$2215&$1FFF,$0F
    ; modify code that sets SAT_ADR on each redraw
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$0F
    ; uninhibit sprite clear and refresh, since game turns those off here
    ; ...oh wait, actually i think WE may have been the ones who inhibited them.
    ; well, this works, so whatever.
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$00
;     SCENE_showSubWindow
    ; end of blackout before tamrin pan
    SCENE_waitForDspOnOffCounter $14
    
    ; wait for the bottom part of the screen to scroll up so we can put content
    ; in the tiles used for it
    cut_waitForFrameMinSec 0 23.878-0.600
    
    ; "what in the world"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_5.bin"
    cut_writeBackQueueToAltSat $7E00
    cut_waitForFrameMinSec 0 23.878
    cut_swapAndShowBuf
    
    ; HACK: restore original sat location
;     cut_writeMem $F8,$2215&$1FFF,$7F
;     cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7F

;     SCENE_spriteInhibitDuringFakeBlackoutOff
    
    ; "are you hurt"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_6.bin"
    cut_writeBackQueueToAltSat $7F00
    
    ; blackout after tamrin pan
    ; (also when game overwrites 7000+)
    SCENE_waitForDspOnOffCounter $15
    ; SAT to 7E00
    cut_writeMem $F8,$2215&$1FFF,$7E
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7E
    cut_showWithAltSat $7E00
;     SCENE_hideSubWindow
    cut_waitForFrameMinSec 0 26.256
    cut_swapAndShowBuf
    ; HACK: restore original sat location
    ; immediately overwrite SAT_ADR to avoid 1-frame glitch
    cut_writeMem $F8,$2215&$1FFF,$7F
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7F
    cut_showWithAltSat $7F00
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 0 28.067
    cut_subsOff
    
;     SCENE_spriteInhibitDuringFakeBlackoutOn
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    ; "atolshan"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_7.bin"
    cut_waitForFrameMinSec 0 30.846
    cut_swapAndShowBuf
    
    ; blackout after tamrin atolshan look 1
    SCENE_waitForDspOnOffCounter $17
    SCENE_hideSubWindow
    
    cut_waitForFrameMinSec 0 30.846+1.500
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    cut_waitForFrameMinSec 0 35.874-0.800
    
    ; "the hellions were"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_9.bin"
    cut_waitForFrameMinSec 0 35.874
    cut_swapAndShowBuf
    
      ; "i wanted to do"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1D02_10.bin"
    cut_waitForFrameMinSec 0 38.889
    cut_subsOff
    
    cut_waitForFrameMinSec 0 40.171
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 45.471
    cut_subsOff
    
    ; "but that wasn't"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_12.bin"
    cut_waitForFrameMinSec 0 46.825
    cut_swapAndShowBuf
    
    ; "ever since i"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_13.bin"
    cut_waitForFrameMinSec 0 51.611
    cut_swapAndShowBuf
    
    ; "there's been something"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_14.bin"
    cut_waitForFrameMinSec 0 53.826
    cut_swapAndShowBuf
    
    ; blackout before tamrin atolshan look 2
    SCENE_waitForDspOnOffCounter $1D
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 0 55.820
    cut_subsOff
    
    ; "who am i"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_15.bin"
    cut_waitForFrameMinSec 0 58.548
    cut_swapAndShowBuf
    
    ; "where was i"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_16.bin"
    cut_waitForFrameMinSec 1 1.684
    cut_swapAndShowBuf
    
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1D02_rsrc1a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.endb
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_1D02_rsrc1a,metabank_scene_1D02_rsrc1d
  subtitleScript_part2_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1D02_rsrc1a,subtitleScript_part3_start,subtitleScript_part3_end
    
    cut_waitForFrameMinSec 1 5.132
    cut_subsOff
    
    ; "surely you don't"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_17.bin"
    cut_waitForFrameMinSec 1 7.438
    cut_swapAndShowBuf
    
    ; "i mean"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_18.bin"
    cut_waitForFrameMinSec 1 10.628
    cut_swapAndShowBuf
    
    ; blackout after tamrin atolshan look 2
    SCENE_waitForDspOnOffCounter $1F
    SCENE_hideSubWindow
    
    cut_waitForFrameMinSec 1 12.460
    cut_subsOff
    
    cut_waitForFrameMinSec 1 19.932-2.000
    
    ; "if i'd known"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_20.bin"
    cut_waitForFrameMinSec 1 19.932
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 22.938-0.400
    cut_subsOff
    
    ; blackout before tamrin close-up 1 (1DA+)
    SCENE_waitForDspOnOffCounter $23
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1DA_1FC
    
    ; "if i'd known...it would be"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_21.bin"
    cut_waitForFrameMinSec 1 24.152
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 27.078
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    ; "tamrin..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_22.bin"
    cut_waitForFrameMinSec 1 28.035
    cut_swapAndShowBuf
    
      ; "what the shamaness"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1D02_23.bin"
    cut_waitForFrameMinSec 1 28.035+1.500
    cut_subsOff
    
    cut_waitForFrameMinSec 1 30.330
    cut_swapAndShowBuf
    
      ; "only the horus"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1D02_24.bin"
    cut_waitForFrameMinSec 1 33.922+0.400
    cut_subsOff
    
    cut_waitForFrameMinSec 1 35.909
    cut_swapAndShowBuf
    
      ; "and that"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1D02_25.bin"
    cut_waitForFrameMinSec 1 39.079-0.200
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    cut_waitForFrameMinSec 1 40.622
    cut_swapAndShowBuf
    
    ; "i could use"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_26.bin"
    cut_waitForFrameMinSec 1 42.506
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 44.930
    cut_subsOff
    
    ; blackout before tamrin pan 3 (1E0+, and tilemap 0-400?)
    SCENE_waitForDspOnOffCounter $2B
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    cut_waitForFrameMinSec 1 47.765-1.000
    
    ; "you get it now"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_27.bin"
    cut_waitForFrameMinSec 1 47.765
    cut_swapAndShowBuf
    
    ; "i'm..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_28.bin"
    cut_waitForFrameMinSec 1 49.816
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 49.816+1.500
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1DA_1FC
    
    ; "i'm a horus"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_29.bin"
    cut_waitForFrameMinSec 1 52.291
    cut_swapAndShowBuf
    
    ; blackout after tamrin close-up 2
    SCENE_waitForDspOnOffCounter $2F
    
    cut_waitForFrameMinSec 1 54.265
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    ; "as a descendant"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_31.bin"
    cut_waitForFrameMinSec 1 58.657
    cut_swapAndShowBuf
    
    ; "she knew who"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_32.bin"
    cut_waitForFrameMinSec 2 1.405
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 4.524
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    ; "that's...impossible"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_33.bin"
    cut_waitForFrameMinSec 2 6.562
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 10.668
    cut_subsOff
    
    ; "the infernal one"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_34.bin"
    cut_waitForFrameMinSec 2 14.106
    cut_swapAndShowBuf
    
    ; "yet that was"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_35.bin"
    cut_waitForFrameMinSec 2 16.988
    cut_swapAndShowBuf
    
    ; "what are the"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_37.bin"
    cut_waitForFrameMinSec 2 23.636
    cut_swapAndShowBuf
    
    ; "what power lies hidden"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_38.bin"
    cut_waitForFrameMinSec 2 26.312
    cut_swapAndShowBuf
    
    ; "the hour of the"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1D02_39.bin"
    cut_waitForFrameMinSec 2 29.740
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 34.906
    cut_subsOff
    
    cut_terminator
    
    ; load new script data
    cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_1D02_rsrc1a,metabank_scene_1D02_rsrc1d
  subtitleScript_part3_start:
    
    cut_terminator
  subtitleScript_part3_end:
.ends

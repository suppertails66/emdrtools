;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1B82"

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

unbackgroundMetabank "scene_1B82_rsrc1d", $7C10, $7FFF
fillWithFF metabank_scene_1B82_rsrc1d,$8000,$FFFF

unbackgroundMetabank "scene_1B82_rsrc2c", $9800, $FFFF
unbackgroundMetabank "scene_1B82_rsrc2d", $0000, $7FFF
fillWithFF metabank_scene_1B82_rsrc2d,$8000,$FFFF

unbackgroundMetabank "scene_1B82_rsrc3d", $1000, $7FFF
fillWithFF metabank_scene_1B82_rsrc3d,$8000,$FFFF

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

makeOverwriteSection "ad_play sync 1",auto_sceneMainBank,$6ABD
  jsr doAdPlaySync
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

makeOverwriteSection "ad_cplay sync 1",auto_sceneMainBank,$6AC7
  jsr doAdCplaySync
.ends

;============================
; 
;============================

makeAppendSection "setUpSpecialTransferScene 1","scene extra code"
  setUpSpecialTransferScene:
    ; block until mawr available
    lda blockVramWrites.w
    beq +
      ; break call
      pla
      pla
      rts
    +:
    
    ; set dma src
    st0 #$10
    st1 #<$0000
    st2 #>$0000
    ; set dma dst
    st0 #$11
    st1 #<$0800
    st2 #>$0800
    ; set dma length
    st0 #$12
    st1 #<$07FF
    st2 #>$07FF
    
    ; modify the active queue to reflect this new layout
    lda #$20
    jsr offsetActiveSubtitleQueuePatternNum
    
    ; immediately write that to SAT
    st0 #0
    st1 #<$7F00
    st2 #>$7F00
    st0 #2
;     cly
    lda currentSubtitleSpriteAttributeQueueSize.w
    lsr
    lsr
    lsr
    tay
    lda currentSubtitleSpriteAttributeQueuePtr+0.w
    sta @blockInstr_op+1.w
    lda currentSubtitleSpriteAttributeQueuePtr+1.w
    sta @blockInstr_op+2.w
    -:
      ; newZpFreeReg was set to current queue in
      ; offsetActiveSubtitleQueuePatternNum
;       lda (newZpFreeReg),Y
;       sta $0002.w
;       iny
;       lda (newZpFreeReg),Y
;       sta $0003.w
;       iny
      @blockInstr_op:
      tia $0000,$0002,$0008
      
      lda #8
      clc
      adc @blockInstr_op+1.w
      sta @blockInstr_op+1.w
      cla
      adc @blockInstr_op+2.w
      sta @blockInstr_op+2.w
      
;       cpy currentSubtitleSpriteAttributeQueueSize.w
;       bne -
      dey
      bne -
    
    ; force SAT->SATB transfer
;     jsr boot.jmp_callBios
;     bit EX_SPRDMA.w
    st0 #$13
    st1 #<$7F00
    st2 #>$7F00
    
    ; move to equivalent position in sprite alloc array
    ; (currentSpriteAllocArrayOffset is deliberately left at its original
    ; value to avoid overwriting the data we just copied)
;     lda #<spriteAllocArray_afterSpecialSceneTransition
;     sta spriteAllocArrayBase+0.w
;     lda #>spriteAllocArray_afterSpecialSceneTransition
;     sta spriteAllocArrayBase+1.w
    
    rts
  
  ; A = amount
  offsetActiveSubtitleQueuePatternNum:
    asl
    sta @op+1.w
    stz @op2+1.w
    bcc +
      inc @op2+1.w
    +:
    
    lda currentSubtitleSpriteAttributeQueueSize.w
    beq @done
    
    lda currentSubtitleSpriteAttributeQueuePtr+0.w
    sta newZpFreeReg+0.b
    lda currentSubtitleSpriteAttributeQueuePtr+1.w
    sta newZpFreeReg+1.b
    ldy #4
    -:
      lda (newZpFreeReg),Y
      clc
      @op:
      adc #0
      sta (newZpFreeReg),Y
      iny
      lda (newZpFreeReg),Y
      @op2:
      adc #0
      sta (newZpFreeReg),Y
      
      tya
      clc
      adc #7
      bcs @done
      tay
      
      cmp currentSubtitleSpriteAttributeQueueSize.w
      bcc -
    @done:
    rts
.ends

;============================
; stop the game from screwing with unused tilemap area for no reason
; when we're using it for graphics data
;============================

makeOverwriteSection "readback update check 1",auto_sceneMainBank,$6D7B
  jmp doReadbackUpdateCheck1
.ends

makeAppendSection "readback update check 2","scene extra code"
  doReadbackUpdateCheck1:
    ; make up work
    sta $6DC9.w
    stz $00.b
    
    ; if we're about to screw with vram pointlessly in the atolshan+karschwal
    ; scene, don't do it!
    lda dspOnOffCounter.w
    cmp #$3F
    bne +
;       lda $10.b
;       cmp #<$0B85
;       bne +
;       lda $11.b
;       cmp #>$0B85
;       bne +

;       lda $10.b
;       sec
;       sbc #<$0800
;       lda $11.b
;       sbc #>$0800
;       bcs +
      lda $11.b
      cmp #$08
      bcc +
        rts
    +:
    
    ; make up work
    jmp $6D80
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
    ; the game sometimes uses bg tile 7FE as filler in backgrounds.
    ; i'm not sure this was really intended (i'm guessing "unused" areas
    ; were filled with FFFF, and in some cases these inadvertantly ended
    ; up on screen), but we should avoid using sprite 1FA unless needed
    ; in order to prevent this empty tile from getting corrupted.
;     .db $1FA / 2
    ; array terminator
    .dw $FFFF
  
  spriteAllocArray_specialSceneTransition:
    SCENE_makeSpriteAllocArray_byRange \
      $000,$020
  
  spriteAllocArray_afterSpecialSceneTransition:
    SCENE_makeSpriteAllocArray_byRange \
      $020,$040
   
;    spriteAllocArray_saoWontShutUp:
;     SCENE_makeSpriteAllocArray_byRange \
;       $020,$040,\
;       $1DC,$1FA
  
;   spriteAllocArray_tamrin:
;     SCENE_makeSpriteAllocArray_byRange \
;       $01C,$020,\
;       $1C4,$1C8,\
;       $1D4,$1D8,\
;       $1F8,$1FC
;   
;   spriteAllocArray_haslam:
;     SCENE_makeSpriteAllocArray_byRange \
;       $1DC,$1DE,\
;       $1E2,$1E4,\
;       $1F4,$1FC
  
  ; A = amount
;   offsetActiveSubtitleQueue:
;     sta @op+1.w
;     ; sign-extend
;     stz @op2+1.w
;     asl
;     bcc +
;       dec @op2+1.w
;     +:
;     
;     lda currentSubtitleSpriteAttributeQueueSize.w
;     beq @done
;     
;     lda currentSubtitleSpriteAttributeQueuePtr+0.w
;     sta newZpFreeReg+0.b
;     lda currentSubtitleSpriteAttributeQueuePtr+1.w
;     sta newZpFreeReg+1.b
;     cly
;     -:
;       lda (newZpFreeReg),Y
;       clc
;       @op:
;       adc #0
;       sta (newZpFreeReg),Y
;       iny
;       lda (newZpFreeReg),Y
;       @op2:
;       adc #0
;       sta (newZpFreeReg),Y
;       
;       tya
;       clc
;       adc #7
;       tay
;       
;       cmp currentSubtitleSpriteAttributeQueueSize.w
;       bne -
;     @done:
;     rts
; 
;   forceRefreshSubSprites:
;     lda blockVramWrites.w
;     bne @noSceneSprites
;     
;     ; note that we have our own logic here rather than calling the relevant
;     ; section of doNewSatReset because we don't want to use SPRPUT --
;     ; this interrupt may have triggered in the middle of the game setting up
;     ; its own sprite table
;     lda currentSubtitleSpriteAttributeQueueSize.w
;     beq @noSceneSprites
;       phx
;         lsr
;         lsr
;         lsr
;         tax
;         
;         lda currentSubtitleSpriteAttributeQueuePtr+0.w
;         sta @copyCmd+1.w
;         lda currentSubtitleSpriteAttributeQueuePtr+1.w
;         sta @copyCmd+2.w
;     
;         st0 #0
;         ; sprite table at $7F00
;         st1 #$00
;         st2 #$7F
;         st0 #2
;         -:
;           @copyCmd:
; ;           tii $0000,SPRYL,$0008
;           tia $0000,$0002,$0008
;           
;           ; increment src
;           lda @copyCmd+1.w
;           clc
;           adc #8
;           sta @copyCmd+1.w
;           cla
;           adc @copyCmd+2.w
;           sta @copyCmd+2.w
;           
;           dex
;           bne -
;       
;       plx
;       
;       ; trigger dma for end of frame
;       jsr boot.jmp_callBios
;       bit EX_SPRDMA.w
;     @noSceneSprites:
;     rts
;   
;   ; 
;   startSpecialScreen1_pre:
;     ; move subtitles up so they are at the same absolute screen position as
;     ; for the normal screen size
;     lda #defaultSubtitleBaseY-specialScene1SubOffset
;     sta subtitleBaseY.w
;     
;     ; apply this offset to the active subtitle queue
;     lda #-specialScene1SubOffset
;     jsr offsetActiveSubtitleQueue
;     
;     ; immediately force a refresh of subtitle sprites.
;     ; otherwise, satb will retain "stale" data until the game makes it through
;     ; the main loop to run EX_SPRDMA again, which could be a substantial
;     ; amount of time if e.g. it stops to load graphics.
;     jsr forceRefreshSubSprites
;     
;     addToOpTargetWord setUpNextFrameLineInt@normalTargetLo_op,\
;       setUpNextFrameLineInt@normalTargetHi_op,\
;       -specialScene1SubOffset
;     addToOpTargetWord rcrStateHandler_waitingForNewEnd@targetLo_op,\
;       rcrStateHandler_waitingForNewEnd@targetHi_op,\
;       -specialScene1SubOffset
;     addToOpTargetWord setUpWaitingForNewStart@targetLo1_op,\
;       setUpWaitingForNewStart@targetHi1_op,\
;       -specialScene1SubOffset
;     addToOpTargetWord setUpWaitingForNewStart@targetLo2_op,\
;       setUpWaitingForNewStart@targetHi2_op,\
;       -specialScene1SubOffset
;     addToOpTargetWord setUpWaitingForNewEnd@targetLo1_op,\
;       setUpWaitingForNewEnd@targetHi1_op,\
;       -specialScene1SubOffset
;     addToOpTargetWord setUpWaitingForNewEnd@targetLo2_op,\
;       setUpWaitingForNewEnd@targetHi2_op,\
;       -specialScene1SubOffset
;     addToOpTargetWord setUpMinimalLineCrop@targetLo_op,\
;       setUpMinimalLineCrop@targetHi_op,\
;       -specialScene1SubOffset
;     
;     ; enable alt line interrupt handler
;     lda #$FF
; ;     sta setUpNextFrameLineInt@doScene1702SpecialCrop1.w
;     sta newRcrOn.w
;       
;     ; set bg+sprites on, as the value saved during our line interrupt sequence
;     ; apparently ends up overriding the game's own attempt to activate them
;     ; and it won't happen otherwise
;     ; FIXME?
; ;     lda CRL_M.b
; ;     ora #$C0
; ;     st0 #vdp_reg_cr
; ;     sta vdp_dataLo.w
; ;     sta CRL_M.b
;     
;     rts
;     
;   startSpecialScreen1:
;     
;     rts
; 
;   endSpecialScreen1_pre:
;     ; FIXME?
; ;     lda CRL_M.b
; ;     ora #$C0
; ;     st0 #vdp_reg_cr
; ;     sta vdp_dataLo.w
; ;     sta CRL_M.b
;     ; restore subtitle pos
;     lda #defaultSubtitleBaseY
;     sta subtitleBaseY.w
;     
;     ; apply this offset to the active subtitle queue
;     lda #specialScene1SubOffset
;     jsr offsetActiveSubtitleQueue
;     
;     jsr forceRefreshSubSprites
;     
;     rts
; 
;   endSpecialScreen1:
;     
;     addToOpTargetWord setUpNextFrameLineInt@normalTargetLo_op,\
;       setUpNextFrameLineInt@normalTargetHi_op,\
;       specialScene1SubOffset
;     addToOpTargetWord rcrStateHandler_waitingForNewEnd@targetLo_op,\
;       rcrStateHandler_waitingForNewEnd@targetHi_op,\
;       specialScene1SubOffset
;     addToOpTargetWord setUpWaitingForNewStart@targetLo1_op,\
;       setUpWaitingForNewStart@targetHi1_op,\
;       specialScene1SubOffset
;     addToOpTargetWord setUpWaitingForNewStart@targetLo2_op,\
;       setUpWaitingForNewStart@targetHi2_op,\
;       specialScene1SubOffset
;     addToOpTargetWord setUpWaitingForNewEnd@targetLo1_op,\
;       setUpWaitingForNewEnd@targetHi1_op,\
;       specialScene1SubOffset
;     addToOpTargetWord setUpWaitingForNewEnd@targetLo2_op,\
;       setUpWaitingForNewEnd@targetHi2_op,\
;       specialScene1SubOffset
;     addToOpTargetWord setUpMinimalLineCrop@targetLo_op,\
;       setUpMinimalLineCrop@targetHi_op,\
;       specialScene1SubOffset
;     
;     ; disable alt line interrupt handler
; ;     stz setUpNextFrameLineInt@doScene1702SpecialCrop1.w
; ; ;     stz newRcrOn.w
; 
; ;     lda #<doNewRcrHandler
; ;     sta auto_lineInterruptHandlerPtr+0.w
; ;     lda #>doNewRcrHandler
; ;     sta auto_lineInterruptHandlerPtr+1.w
;     
;     rts
;   
;   nullTile:
;     .rept $20
;       .db $00
;     .endr
  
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
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    
    SYNC_varTime $1 $A9
    
    ; "atolshan!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_2.bin"
    
    SYNC_varTime $6 $534
    cut_waitForFrameMinSec 0 20.102+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 21.102+2.149
    cut_subsOff
    
    SCENE_fakeBlackoutsOff
    
    ; end of blackout after foot scene
    SCENE_waitForDspOnOffCounter $18
    SCENE_fakeBlackoutsOn
    
    cut_waitForFrameMinSec 0 53.007+2.149-1.000
    ; "yaman!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_6.bin"
    
    SYNC_varTime $11 $CE9
    cut_waitForFrameMinSec 0 53.007+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 54.007+2.149
    cut_subsOff
    
    ; "dammit!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_7.bin"
    
    SYNC_varTime $12 $DB6
    cut_waitForFrameMinSec 0 56.430+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 58.518+2.149-0.300
    cut_subsOff
    
    ; blackout before foot scene.
    ; game fills sprite table area with graphics data here.
    ; we don't need to show any subs, so we just switch to regular blackout mode
    ; and don't worry about it.
;     SCENE_waitForDspOnOffCounter $16

;     SCENE_spriteInhibitDuringFakeBlackoutOff

    ; blackout before foot scene 2
    SCENE_waitForDspOnOffCounter $26
    SCENE_spriteUninhibitAfterFakeBlackoutOff
;     ; inhibit sprite clear
;     cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$01
    ; inhibit sprite refresh
    cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$01
    
    ; end of blackout before foot scene 2
    SCENE_waitForDspOnOffCounter $27
    
    cut_waitForFrameMinSec 1 1.187+2.149-1.000
    ; HACK: temporarily switch main sat location to $0F00
    ; uninhibit sprite clear
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    ; modify code that sets SAT_ADR on each redraw
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$0F
    ; set SAT_ADR
    cut_writeMem $F8,$2215&$1FFF,$0F
    ; uninhibit sprite refresh
    cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$00
    
    ; "yaman! hang in there!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_8.bin"
    SYNC_varTime $14 $ED3
    cut_waitForFrameMinSec 1 1.187+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 3.082+2.149
    cut_subsOff
    
    ; blackout after foot scene
    SCENE_waitForDspOnOffCounter $28
    SCENE_spriteUninhibitAfterFakeBlackoutOn
;     SCENE_spriteInhibitDuringFakeBlackoutOn
    ; HACK: restore original sat location
    cut_writeMem $F8,$2215&$1FFF,$7F
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7F
    
    ; "a-atolshan..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_10.bin"
    SYNC_varTime $15 $FD2
    cut_waitForFrameMinSec 1 8.018+2.149
    cut_swapAndShowBuf
    
      ; "how could this"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1B82_11.bin"
    cut_waitForFrameMinSec 1 11.058+2.149
    cut_subsOff
    
    SYNC_varTime $16 $1184
    cut_waitForFrameMinSec 1 13.813+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 15.083+2.149
    cut_subsOff
    
    ; "this, too..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_12.bin"
    SYNC_varTime $17 $1296
    cut_waitForFrameMinSec 1 17.447+2.149
    cut_swapAndShowBuf
    
    ; "punishment..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_13.bin"
    cut_waitForFrameMinSec 1 21.488+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 26.560+2.149+0.500
    cut_subsOff
    
    ; "d-don't be ridiculous"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_16.bin"
    SYNC_varTime $18 $157F
    cut_waitForFrameMinSec 1 29.754+2.149
    cut_swapAndShowBuf
    
    ; "as if..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_17.bin"
    cut_waitForFrameMinSec 1 31.751+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 34.891+2.149
    cut_subsOff
    
    ; "but i"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_18.bin"
    SYNC_varTime $19 $1746
    cut_waitForFrameMinSec 1 37.353+2.149
    cut_swapAndShowBuf
    
    ; "for ishbern"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_20.bin"
    cut_waitForFrameMinSec 1 42.587+2.149
    cut_swapAndShowBuf
    
    ; "for friends"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_21.bin"
    cut_waitForFrameMinSec 1 45.270+2.149
    cut_swapAndShowBuf
    
    ; "i was able"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_22.bin"
    cut_waitForFrameMinSec 1 48.150+2.149
    cut_swapAndShowBuf
    
      ; "yaman..."
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1B82_24.bin"
    cut_waitForFrameMinSec 1 52.846+2.149
    cut_subsOff
    
    SYNC_varTime $1A $1B89
    cut_waitForFrameMinSec 1 55.586+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 56.721+2.149
    cut_subsOff
    
    ; blackout before hand scene
;     SCENE_waitForDspOnOffCounter $28
    
    ; "atolshan..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_25.bin"
    SYNC_varTime $1B $1C47
    cut_waitForFrameMinSec 1 58.769+2.149
    cut_swapAndShowBuf
    
    ; "you must"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_26.bin"
    cut_waitForFrameMinSec 2 1.050+2.149
    cut_swapAndShowBuf
    
      ; "promise"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1B82_28.bin"
    cut_waitForFrameMinSec 2 6.745+2.149
    cut_subsOff
    
    cut_waitForFrameMinSec 2 8.958+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 10.336+2.149
    cut_subsOff
    
    ; "yaman..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_29.bin"
    SYNC_varTime $1C $1FD8
    cut_waitForFrameMinSec 2 14.013+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 15.079+2.149
    cut_subsOff
    
    ; "yaman!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_30.bin"
    SYNC_varTime $1D $211E
    cut_waitForFrameMinSec 2 19.436+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 20.436+2.149
    cut_subsOff
    
    ; blackout before group scene
    SCENE_waitForDspOnOffCounter $30
    SCENE_spriteUninhibitAfterFakeBlackoutOff
;     ; inhibit sprite clear
;     cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$01
    ; inhibit sprite refresh
    cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$01
    ; end of blackout before group scene
    SCENE_waitForDspOnOffCounter $31
    
;     cut_waitForFrameMinSec 2 27.656+2.149-1.000
    ; HACK: temporarily switch main sat location to $0F00
    ; uninhibit sprite clear
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    ; modify code that sets SAT_ADR on each redraw
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$0F
    ; set SAT_ADR
    cut_writeMem $F8,$2215&$1FFF,$0F
    ; uninhibit sprite refresh
    cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$00
    
    ; "yaman!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_32.bin"
    SYNC_varTime $1F $2309
    cut_waitForFrameMinSec 2 27.656+2.149
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 30.405+2.149
    cut_subsOff
    
    ; blackout after group scene
    SCENE_waitForDspOnOffCounter $32
    SCENE_spriteUninhibitAfterFakeBlackoutOn
    ; HACK: restore original sat location
    cut_writeMem $F8,$2215&$1FFF,$7F
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7F
    
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1B82_rsrc2a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_1B82_rsrc2a,metabank_scene_1B82_rsrc2d
  subtitleScript_part2_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1B82_rsrc3a,subtitleScript_part3_start,subtitleScript_part3_end
    
    ; "in defiance of"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_33.bin"
    SYNC_varTime $21 $2621
    cut_waitForFrameMinSec 2 43.055
    cut_swapAndShowBuf
    
    ; "in accordance with"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_34.bin"
    cut_waitForFrameMinSec 2 45.412
    cut_swapAndShowBuf
    
    ; "i envy"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_35.bin"
    cut_waitForFrameMinSec 2 47.886
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 49.379
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D4_1FC
    
    ; end of blackout before atolshan scene
    SCENE_waitForDspOnOffCounter $37
    ; uninhibit sprite refresh
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00

    ; "who are you?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_36.bin"
    SYNC_varTime $22 $2849
    cut_waitForFrameMinSec 2 52.277
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 52.277+1.500
    cut_subsOff
    
    ; blackout after atolshan scene
    SCENE_waitForDspOnOffCounter $38
    
    ; "my name is"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_37.bin"
    SYNC_varTime $23 $2949
    cut_waitForFrameMinSec 2 56.512
    cut_swapAndShowBuf
    
    ; "i journey"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_38.bin"
    cut_waitForFrameMinSec 2 58.986
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 2.831
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1DC_1FC
    
    ; end of blackout before atolshan scene
    SCENE_waitForDspOnOffCounter $3B
    ; why the hell is sprite refresh inhibited here??
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    
    ; "you're...!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_39.bin"
    SYNC_varTime $24 $2B0E
    cut_waitForFrameMinSec 3 4.124
    cut_swapAndShowBuf
    
    ; "the man famed"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_40.bin"
    cut_waitForFrameMinSec 3 5.807
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 7.679
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D4_1FC
    
    ; blackout before "i am no hero"
    SCENE_waitForDspOnOffCounter $3C
    
    ; "i am no hero"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_41.bin"
    SYNC_varTime $25 $2C44
    cut_waitForFrameMinSec 3 9.290
    cut_swapAndShowBuf
    
    ; "i have no interest"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_42.bin"
    cut_waitForFrameMinSec 3 11.474
    cut_swapAndShowBuf
    
    ; "i had abandoned ishbern"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_43.bin"
    cut_waitForFrameMinSec 3 14.583
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 16.222+0.300
    cut_subsOff
    
    ; "but i can avoid"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_44.bin"
    SYNC_varTime $26 $2E47
    cut_waitForFrameMinSec 3 17.905
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_specialSceneTransition
    
    ; "that bow was a precious"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_45.bin"
    cut_waitForFrameMinSec 3 21.621
    cut_swapAndShowBuf
    
    ; blackout before atolshan/karschwal scene
    SCENE_waitForDspOnOffCounter $3E
    ; HACK
    cut_callRoutine setUpSpecialTransferScene
    SCENE_setSpriteAllocArrayBase spriteAllocArray_afterSpecialSceneTransition
    ; end of blackout before atolshan/karschwal scene
    SCENE_waitForDspOnOffCounter $3F
    ; uninhibit sprite refresh
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    
    cut_waitForFrameMinSec 3 26.247
    cut_subsOff
    
    ; "even should it"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_46.bin"
    cut_waitForFrameMinSec 3 27.172
    cut_swapAndShowBuf
    
    ; "i must recover"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_47.bin"
    cut_waitForFrameMinSec 3 29.813
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 31.117+0.300
    cut_subsOff
    
    ; "a deadbeat hero"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_48.bin"
    SYNC_varTime $27 $31CC
    cut_waitForFrameMinSec 3 32.945
    cut_swapAndShowBuf
    
    ; load new script data
    cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_1B82_rsrc3a,metabank_scene_1B82_rsrc3d
  subtitleScript_part3_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1B82_rsrc3a,subtitleScript_part4_start,subtitleScript_part4_end
    
    cut_waitForFrameMinSec 3 35.296
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D4_1FC
    
    ; "saoshuyant"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_49.bin"
    SYNC_varTime $28 $32E9
    cut_waitForFrameMinSec 3 37.726
    cut_swapAndShowBuf
    
    ; "are you saying"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_50.bin"
    cut_waitForFrameMinSec 3 39.631
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 44.842
    cut_subsOff
    
    ; "so far as"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_51.bin"
    SYNC_varTime $29 $3508
    cut_waitForFrameMinSec 3 46.792
    cut_swapAndShowBuf
    
    ; "it seems prudent"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_52.bin"
    cut_waitForFrameMinSec 3 49.199
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 51.417-0.200
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_afterSpecialSceneTransition
    
    ; blackout
;     SCENE_waitForDspOnOffCounter $44
    ; end of blackout
    SCENE_waitForDspOnOffCounter $45
    ; uninhibit sprite refresh
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    
    ; "i see"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_53.bin"
    SYNC_varTime $2A $3655
    cut_waitForFrameMinSec 3 52.364
    cut_swapAndShowBuf
    
    ; "all right then"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_54.bin"
    cut_waitForFrameMinSec 3 54.181
    cut_swapAndShowBuf
    
    ; "we'd appreciate"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_55.bin"
    cut_waitForFrameMinSec 3 55.697
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 57.079
    cut_subsOff
    
    ; "if you must"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_57.bin"
    SYNC_varTime $2B $37CA
    cut_waitForFrameMinSec 3 59.798
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 4 0.868+0.300
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D0_1FC
    ; about 8 sprite patterns are available here. start sending data now
    ; so we can have the line ready in time.
    cut_startNewString -1
    .incbin "out/script/scene/scene_1B82_58.bin" READ 12
    
    ; blackout
    SCENE_waitForDspOnOffCounter $46
    
    ; "in turn"
;     SCENE_addString "out/script/scene/scene_1B82_58.bin"
    .incbin "out/script/scene/scene_1B82_58.bin" SKIP 12
    .db sceneOp_finishCurrentLine
    SYNC_varTime $2C $38F3
    cut_waitForFrameMinSec 4 3.688
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_afterSpecialSceneTransition
    ; "what's that?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_59.bin"
    
    cut_waitForFrameMinSec 4 7.204
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_afterSpecialSceneTransition
    
    ; end of blackout
    SCENE_waitForDspOnOffCounter $49
    ; uninhibit sprite refresh
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    
    ; "what's that?"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1B82_59.bin"
    SYNC_varTime $2D $3A14
    cut_waitForFrameMinSec 4 8.352
    cut_swapAndShowBuf
    
      SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
      ; "there is something"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1B82_60.bin"
    cut_waitForFrameMinSec 4 8.352+1.500
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_saoWontShutUp
    
    ; blackout
    SCENE_waitForDspOnOffCounter $4A
    
    ; "there is something"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1B82_60.bin"
    SYNC_varTime $2E $3AB9
    cut_waitForFrameMinSec 4 11.093
    cut_swapAndShowBuf
    
    ; "something that brought"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_61.bin"
    cut_waitForFrameMinSec 4 14.192
    cut_swapAndShowBuf
    
    ; "something which is"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_62.bin"
    cut_waitForFrameMinSec 4 16.120
    cut_swapAndShowBuf
    
    ; "what is ishbern's"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_63.bin"
    cut_waitForFrameMinSec 4 19.909
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 4 22.015+0.500
    cut_subsOff
    
    ; "surely you wish"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_64.bin"
    SYNC_varTime $2F $3D99
    cut_waitForFrameMinSec 4 23.403
    cut_swapAndShowBuf
    
      SCENE_setSpriteAllocArrayBase spriteAllocArray_afterSpecialSceneTransition
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1B82_65.bin"
    cut_waitForFrameMinSec 4 25.353+0.100
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D4_1FC
    
    ; "well, of course"
;     cut_startNewString -1
;     .incbin "out/script/scene/scene_1B82_65.bin" READ 4
    
    ; end of blackout
    SCENE_waitForDspOnOffCounter $4D
    ; uninhibit sprite refresh
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    
    ; "well, of course"
;     .incbin "out/script/scene/scene_1B82_65.bin" SKIP 4
;     .db sceneOp_finishCurrentLine
    SYNC_varTime $30 $3E49
    cut_waitForFrameMinSec 4 26.345
    cut_swapAndShowBuf
    
    ; load new script data
    cut_jump subtitleScript_part3_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part3_end:
.ends

makeSemiSuperfreeSection "subtitle section 4",metabank_scene_1B82_rsrc3a,metabank_scene_1B82_rsrc3d
  subtitleScript_part4_start:
    cut_waitForFrameMinSec 4 28.385+0.300
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_saoWontShutUp
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    
    ; "my master"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_66.bin"
    
    ; blackout
    SCENE_waitForDspOnOffCounter $4E
    
    ; "my master"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1B82_66.bin"
    SYNC_varTime $31 $3F42
    cut_waitForFrameMinSec 4 30.508
    cut_swapAndShowBuf
    
    ; "has lived alongside"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_67.bin"
    cut_waitForFrameMinSec 4 33.539
    cut_swapAndShowBuf
    
    ; "should you so wish"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_68.bin"
    SYNC_varTime $32 $40FB
    cut_waitForFrameMinSec 4 37.880
    cut_swapAndShowBuf
    
    ; "i would urge"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_69.bin"
    cut_waitForFrameMinSec 4 40.087
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 4 42.764+0.100
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D4_1FC
    
    ; end of blackout
;     SCENE_waitForDspOnOffCounter $51
;     ; uninhibit sprite refresh
;     cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    
    ; "but how can"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_70.bin"
    SYNC_varTime $33 $4243
;     cut_waitForFrameMinSec 4 43.324
    cut_waitForFrameMinSec 4 43.681
    cut_swapAndShowBuf
    
      ; "cross the cave"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1B82_71.bin"
    cut_waitForFrameMinSec 4 45.520+0.200
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D4_1FC
    
    ; blackout
;     SCENE_waitForDspOnOffCounter $52
    
    SYNC_varTime $34 $4339
    cut_waitForFrameMinSec 4 47.459
    cut_swapAndShowBuf
    
    ; "my master lives"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_73.bin"
    cut_waitForFrameMinSec 4 52.619
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 4 54.581
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    SCENE_spriteFloodOn
    
    ; "thus did"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_74.bin"
    
    ; before "in turn"
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC

    ; blackout after last atolshan/karschwal scene
;     SCENE_waitForDspOnOffCounter $4F

    ; blackout before final narration
    SCENE_waitForDspOnOffCounter $54
    SCENE_showSubWindow
    
    SYNC_varTime $35 $464D
    cut_waitForFrameMinSec 5 0.632
    cut_swapAndShowBuf
    
    ; "seeking to visit"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_75.bin"
    cut_waitForFrameMinSec 5 5.937
;     cut_waitForFrameMinSec 5 8.311
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 5 10.395+0.300
    cut_subsOff
    
    ; "but there was much"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_77.bin"
    cut_waitForFrameMinSec 5 11.677
    cut_swapAndShowBuf
    
    ; "he did not know"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_78.bin"
    cut_waitForFrameMinSec 5 15.522
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 5 19.762
    cut_subsOff
    
    SCENE_setSubWindowSpeed 4
    
    ; "nor knew he"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1B82_79.bin"
    cut_waitForFrameMinSec 5 21.858
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 5 27.018
    cut_subsOff
    
    SCENE_doSubWindowCloseAni
    
    cut_terminator
  subtitleScript_part4_end:
.ends

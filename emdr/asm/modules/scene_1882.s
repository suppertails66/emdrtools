;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1882"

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

unbackgroundMetabank "scene_1882_rsrc1d", $0000, $7FFF
fillWithFF metabank_scene_1882_rsrc1d,$8000,$FFFF

unbackgroundMetabank "scene_1882_rsrc2c", $3000, $FFFF
unbackgroundMetabank "scene_1882_rsrc2d", $0000, $7FFF
fillWithFF metabank_scene_1882_rsrc2d,$8000,$FFFF

unbackgroundMetabank "scene_1882_rsrc3c", $6000, $FFFF
unbackgroundMetabank "scene_1882_rsrc3d", $0000, $7FFF
fillWithFF metabank_scene_1882_rsrc3d,$8000,$FFFF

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

makeOverwriteSection "ad_play sync 1",auto_sceneMainBank,$63FE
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

makeOverwriteSection "ad_cplay sync 1",auto_sceneMainBank,$6406
  jmp doAdCplaySync
.ends

; ;============================
; ; custom line interrupt for atolshan scale scene
; ;============================
; 
; .define specialScene1SubOffset $20
; 
; .macro addToOpTargetWord ARGS nameLo,nameHi,value
;   lda nameLo+1.w
;   clc
;   adc #<value
;   sta nameLo+1.w
;   lda nameHi+1.w
;   adc #>value
;   sta nameHi+1.w
; .endm
; 
; .macro subFromOpTargetWord ARGS nameLo,nameHi,value
;   lda nameLo+1.w
;   sec
;   sbc #<value
;   sta nameLo+1.w
;   lda nameHi+1.w
;   sbc #>value
;   sta nameHi+1.w
; .endm
; 
; .macro SCENE_setUpVerticalResIntercept_withOverride ARGS newVdr,newVcr,func,funcPre
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@newVdr_op+1-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@newVdr_op+1&$1FFF,newVdr
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@newVcr_op+1-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@newVcr_op+1&$1FFF,newVcr
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@override-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@override&$1FFF,$FF
;   cut_writeMemWord $87,\
;     doSubtitleScriptUpdate_sub@vres_func_op+1&$1FFF,func
;   cut_writeMemWord $87,\
;     doSubtitleScriptUpdate_sub@vres_funcPre_op+1&$1FFF,funcPre
;   
;   cut_writeMem $87,\
;     doSubtitleScriptUpdate_sub@verticalResChangeInterceptScheduled&$1FFF,$FF
; .endm
; 
; .macro SCENE_setUpVerticalResIntercept ARGS func,funcPre
;   cut_writeMemWord $87,\
;     doSubtitleScriptUpdate_sub@vres_func_op+1&$1FFF,func
;   cut_writeMemWord $87,\
;     doSubtitleScriptUpdate_sub@vres_funcPre_op+1&$1FFF,funcPre
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@override-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@override&$1FFF,$00
;   
;   cut_writeMem $87,\
;     doSubtitleScriptUpdate_sub@verticalResChangeInterceptScheduled&$1FFF,$FF
; .endm
; 
; makeOverwriteSection "vsync wait flagging 1",auto_sceneMainBank,$407B
;   jsr doMainLoopEndFlagging
; .ends
; 
; makeFreeSection "vsync wait flagging 2",auto_sceneMainBank
;   doMainLoopEndFlagging:
;     inc mainLoopEndFlagCounter.w
;     ; make up work (wait for end of frame)
;     jsr $4155
;     dec mainLoopEndFlagCounter.w
;     rts
;   
;   mainLoopEndFlagCounter:
;     .db $00
; .ends
; 
; makeOverwriteSection "vertical res change intercept 1",auto_sceneMainBank,$4EDB
;   jmp doVerticalResChangeInterceptCheck
; .ends
; 
; makeFreeSection "vertical res change intercept 2",auto_sceneMainBank
;   doVerticalResChangeInterceptCheck:
;     ; make up work
;     sty $0002.w
;     st2 #$00
;     
;     makeSelfModifyingLda "@override",$00
;     beq +
;       stz @override.w
;       
;       lda #$0D
;       sta REG_BOX.b
;       st0 #$0D
;       @newVdr_op:
;       st1 #$00
;       st2 #$00
;       
;       lda #$0E
;       sta REG_BOX.b
;       st0 #$0E
;       @newVcr_op:
;       st1 #$00
;       st2 #$00
;     +:
;     
;     @done:
;     jmp $4EE0
; .ends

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
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1B8_1FC
    
    SYNC_varTime 1 $B0
    
    ; "father!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_0.bin"
    
    SYNC_varTime 2 $E6
    cut_waitForFrameMinSec 0 3.833
    cut_swapAndShowBuf
    
      ; "'father'!?"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_1.bin"
    cut_waitForFrameMinSec 0 5.068
    cut_subsOff
    
    SYNC_varTime 3 $14D
    cut_waitForFrameMinSec 0 6.391
    cut_swapAndShowBuf
    
    ; "no way"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_2.bin"
    
    SYNC_varTime 4 $1EE
    cut_waitForFrameMinSec 0 8.403
    cut_swapAndShowBuf
    
    ; "father, hang on"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_3.bin"
    
    ; blackout after atolshan/tamrin shot
;     SCENE_waitForDspOnOffCounter 2
    cut_waitForFrameMinSec 0 10.538-0.600
    cut_subsOff
    
    SYNC_varTime 5 $2BC
    cut_waitForFrameMinSec 0 11.673
    cut_swapAndShowBuf
    
;     SCENE_fakeBlackoutsOff
    
    ; "falna"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_4.bin"
    
    SYNC_varTime 6 $364
    cut_subsOff
    cut_waitForFrameMinSec 0 16.126
    cut_swapAndShowBuf
    
      ; "father"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_5.bin"
    cut_waitForFrameMinSec 0 17.550
    cut_subsOff
    
    SYNC_varTime 7 $47B
    cut_waitForFrameMinSec 0 19.140
    cut_swapAndShowBuf
    
      ; "tamrin"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_6.bin"
    cut_waitForFrameMinSec 0 20.646
    cut_subsOff
    
    SYNC_varTime 8 $567
    cut_waitForFrameMinSec 0 23.097
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 24.239
    cut_subsOff
    
    ; "gomez..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_8.bin"
    
    SYNC_varTime $0A $743
    cut_waitForFrameMinSec 0 31.044
    cut_swapAndShowBuf
    
      ; "atolshan..."
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_10.bin"
    cut_waitForFrameMinSec 0 34.902
    cut_subsOff
    
    SYNC_varTime $0B $86C
    cut_waitForFrameMinSec 0 36.011
    cut_swapAndShowBuf
    
    ; "what i did to you was"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_11.bin"
    cut_waitForFrameMinSec 0 38.462
    cut_swapAndShowBuf
    
      ; "it doesn't matter"
      SCENE_spriteFloodOn
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_12.bin"
    cut_waitForFrameMinSec 0 42.218
    cut_subsOff
    
    ; blackout before atolshan on cave background (uses sprites)
    SCENE_waitForDspOnOffCounter $14
    SCENE_showSubWindow
    
    SYNC_varTime $0C $9FD
    cut_waitForFrameMinSec 0 42.723
    cut_swapAndShowBuf
    
      ; "please, don't talk"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_14.bin"
    cut_waitForFrameMinSec 0 45.595
    cut_subsOff
    
    SYNC_varTime $0E $B24
    cut_waitForFrameMinSec 0 47.642
    cut_swapAndShowBuf
    
      ; "my wounds are"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_15.bin"
    cut_waitForFrameMinSec 0 50.374
    cut_subsOff
    
    SYNC_varTime $0F $BF3
    cut_waitForFrameMinSec 0 51.111
    cut_swapAndShowBuf
    
    ; "my body is"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_16.bin"
    cut_waitForFrameMinSec 0 53.917
    cut_swapAndShowBuf
    
      ; "but before i die"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_17.bin"
    cut_waitForFrameMinSec 0 57.295-0.200
    cut_subsOff
    
    ; blackout after atolshan cave background
    SCENE_waitForDspOnOffCounter $16
    SCENE_hideSubWindow
    SCENE_spriteFloodOff
    
    SYNC_varTime $10 $D9D
    cut_waitForFrameMinSec 0 58.230
    cut_swapAndShowBuf
    
      ; "no, father"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_19.bin"
    cut_waitForFrameMinSec 1 5.449
    cut_subsOff
    
    SYNC_varTime $11 $FE7
    cut_waitForFrameMinSec 1 7.999
    cut_swapAndShowBuf
    
      ; "falna"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_21.bin"
    cut_waitForFrameMinSec 1 10.946
    cut_subsOff
    
    SYNC_varTime $12 $10F9
    cut_waitForFrameMinSec 1 12.610
    cut_swapAndShowBuf
    
    ; "yes, it's been"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_22.bin"
    cut_waitForFrameMinSec 1 14.646
;     cut_waitForFrameMinSec 1 16.683
    cut_swapAndShowBuf
    
      ; "back then, i"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_23.bin"
    cut_waitForFrameMinSec 1 20.359
    cut_subsOff
    
    cut_waitForFrameMinSec 1 21.675
    cut_swapAndShowBuf
    
;     SYNC_varTime $13 $147E
    cut_waitForFrameMinSec 1 27.652-0.500
    cut_subsOff
    
    ; == RSRC BLOCK 2 IS LOADED HERE ==
    
    ; "the elbird army's"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_25.bin"
    SYNC_varTime $15 $15AB
    cut_waitForFrameMinSec 1 32.669
    cut_swapAndShowBuf
    
    ; "i was wounded"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_26.bin"
    cut_waitForFrameMinSec 1 40.020
    cut_swapAndShowBuf
    
      ; "it was fitma"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_27.bin"
    cut_waitForFrameMinSec 1 47.007-0.200
    cut_subsOff
    
    SYNC_varTime $16 $19A2
    cut_waitForFrameMinSec 1 49.672
    cut_swapAndShowBuf
    
      ; "fitma had a baby with him"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_28.bin"
    cut_waitForFrameMinSec 1 56.908
    cut_subsOff
    
    SYNC_varTime $17 $1C30
    cut_waitForFrameMinSec 2 0.782
    cut_swapAndShowBuf
    
    ; "who was supposed"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1882_29.bin"
;     cut_waitForFrameMinSec 2 5.559
;     cut_swapAndShowBuf
    
    ; "that baby was"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_30.bin"
    cut_waitForFrameMinSec 2 7.868
    cut_swapAndShowBuf
    
    ; "it was you"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1882_31.bin"
;     cut_waitForFrameMinSec 2 12.306
;     cut_swapAndShowBuf
    
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1882_rsrc2a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_1882_rsrc2a,metabank_scene_1882_rsrc2d
  subtitleScript_part2_start:
    ; set up script reload
;     SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1882_rsrc2a,subtitleScript_part3_start,subtitleScript_part3_end
    
    ; "fitma is your"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_32.bin"
    cut_waitForFrameMinSec 2 14.309
    cut_swapAndShowBuf
    
      ; "for the sake of"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_33.bin"
    cut_waitForFrameMinSec 2 19.144
    cut_subsOff
    
    SYNC_varTime $18 $2126
    cut_waitForFrameMinSec 2 21.826
    cut_swapAndShowBuf
    
    ; "i resolved to"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_34.bin"
    cut_waitForFrameMinSec 2 26.859
    cut_swapAndShowBuf
    
    ; "and so i gathered power"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_35.bin"
    cut_waitForFrameMinSec 2 30.518
    cut_swapAndShowBuf
    
      ; "the rest is"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_36.bin"
    cut_waitForFrameMinSec 2 36.950
    cut_subsOff
    
    cut_waitForFrameMinSec 2 40.552
    cut_swapAndShowBuf
    
      ; "so this ring is..."
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_37.bin"
    cut_waitForFrameMinSec 2 44.360
    cut_subsOff
    
    SYNC_varTime $19 $26F5
    cut_waitForFrameMinSec 2 46.678
    cut_swapAndShowBuf
    
      ; "yes"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_38.bin"
    cut_waitForFrameMinSec 2 49.467
    cut_subsOff
    
    SYNC_varTime $1A $27DD
    cut_waitForFrameMinSec 2 50.568
    cut_swapAndShowBuf
    
    ; "it belonged to"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_39.bin"
    cut_waitForFrameMinSec 2 52.191
    cut_swapAndShowBuf
    
      ; "sit me up"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1882_40.bin"
    cut_waitForFrameMinSec 2 55.535
    cut_subsOff
    
    SYNC_varTime $1B $2976
    cut_waitForFrameMinSec 2 58.324
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 0.938
    cut_subsOff
    
    ; blackout after "okoshite kure" (next scene uses sprites up to 1D4)
;     SCENE_waitForDspOnOffCounter $2A
;     cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D4_1FC
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D8_1FC
    ; "fitma..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_41.bin"
    
    SYNC_varTime $1C $2C4C
    cut_waitForFrameMinSec 3 9.734
    cut_swapAndShowBuf
    
    ; == RSRC BLOCK 3 IS LOADED HERE ==
    ; (NOTE: while the clip above is playing!)
    
    ; "lend me strength"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_42.bin"
    cut_waitForFrameMinSec 3 11.786
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 3 14.427
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1B8_1FC
    
    ; "my magic dwells"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_44.bin"
    SYNC_varTime $1F $31B6
    cut_waitForFrameMinSec 3 32.656
    cut_swapAndShowBuf
    
    ; "orb of the violet"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_45.bin"
    cut_waitForFrameMinSec 3 36.141
    cut_swapAndShowBuf
    
    ; "to these young people"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_46.bin"
    cut_waitForFrameMinSec 3 39.411
    cut_swapAndShowBuf
    
    ; "reveal the path"
    SCENE_spriteFloodOn
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_47.bin"
    cut_waitForFrameMinSec 3 43.037
    cut_swapAndShowBuf
    
    ; leave sprites off
    cut_writeMem $87,doCallBiosNoParams@scene1882DspOnSpriteOnSkip&$1FFF,(doCallBiosNoParams@scene1882DspOnSpriteOnSkip_endPos-(doCallBiosNoParams@scene1882DspOnSpriteOnSkip+1))
    
    ; screen off for hand with orb scene
    SCENE_waitForDspOnOffCounter $32
    ; in the original game, this scene initially has sprites off and bg on.
    ; this is used to hide a large sprite (the hand with the orb), with sprites
    ; switched on later in the scene in order to show it when it's needed.
    ; however, we need the subtitles to continue into this scene, so sprites
    ; have to stay on.
    ; to make this work, we activate the sub window, which ensures that
    ; sprites are turned on at the bottom of the screen.
    ; due to the scene composition, we could theoretically write a separate
    ; handler that activates sprites partway down the screen in order to
    ; get the subtitles without having the black box, but i don't feel it's
    ; really worth the hassle.
    SCENE_showSubWindow

    ; screen on for hand with orb scene
    SCENE_waitForDspOnOffCounter $33
    cut_writeMem $87,doCallBiosNoParams@scene1882DspOnSpriteOnSkip&$1FFF,$00
    
    cut_waitForFrameMinSec 3 47.168
    cut_subsOff
    
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1DC_1FC
    
    ; blackout before falna "iya" (uses sprites up to 1D6, or maybe 1D8)
    ; (actually 1DC somehow)
    SCENE_waitForDspOnOffCounter $34
    SCENE_hideSubWindow
    SCENE_spriteFloodOff

    ; "no!"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1882_49.bin"
    SYNC_varTime $20 $35EE
;     cut_waitForFrameMinSec 3 52.305
;     cut_swapAndShowBuf

    ; "don't die, father"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_50.bin"
    cut_waitForFrameMinSec 3 54.825
    cut_swapAndShowBuf

    ; "father!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1882_51.bin"
    cut_waitForFrameMinSec 3 58.377
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 4 2.235
    cut_subsOff
    
    cut_terminator
    
;     ; load new script data
;     cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_1882_rsrc2a,metabank_scene_1882_rsrc2d
  subtitleScript_part3_start:
    
    cut_terminator
  subtitleScript_part3_end:
.ends

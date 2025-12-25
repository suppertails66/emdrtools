;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1702"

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

unbackgroundMetabank "scene_1702_rsrc1d", $3800, $9FFF
fillWithFF metabank_scene_1702_rsrc1d,$A000,$FFFF

; unbackgroundMetabank "scene_1702_rsrc2c", $7800, $FFFF
unbackgroundMetabank "scene_1702_rsrc2d", $7800, $9FFF
fillWithFF metabank_scene_1702_rsrc2d,$A000,$FFFF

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
; custom line interrupt for atolshan scale scene
;============================

.define specialScene1SubOffset $20

; .define verticalResCropDiff $24
.define verticalResCropDiff $20

.macro addToOpTargetWord ARGS nameLo,nameHi,value
  lda nameLo+1.w
  clc
  adc #<value
  sta nameLo+1.w
  lda nameHi+1.w
  adc #>value
  sta nameHi+1.w
.endm

.macro subFromOpTargetWord ARGS nameLo,nameHi,value
  lda nameLo+1.w
  sec
  sbc #<value
  sta nameLo+1.w
  lda nameHi+1.w
  sbc #>value
  sta nameHi+1.w
.endm

.macro SCENE_setUpVerticalResIntercept_withOverride ARGS newVdr,newVcr,func,funcPre
  cut_writeMem ($68+((doVerticalResChangeInterceptCheck@newVdr_op+1-$4000)/$2000)),\
    doVerticalResChangeInterceptCheck@newVdr_op+1&$1FFF,newVdr
  cut_writeMem ($68+((doVerticalResChangeInterceptCheck@newVcr_op+1-$4000)/$2000)),\
    doVerticalResChangeInterceptCheck@newVcr_op+1&$1FFF,newVcr
  cut_writeMem ($68+((doVerticalResChangeInterceptCheck@override-$4000)/$2000)),\
    doVerticalResChangeInterceptCheck@override&$1FFF,$FF
  cut_writeMemWord $87,\
    doSubtitleScriptUpdate_sub@vres_func_op+1&$1FFF,func
  cut_writeMemWord $87,\
    doSubtitleScriptUpdate_sub@vres_funcPre_op+1&$1FFF,funcPre
  
  cut_writeMem $87,\
    doSubtitleScriptUpdate_sub@verticalResChangeInterceptScheduled&$1FFF,$FF
.endm

.macro SCENE_setUpVerticalResIntercept ARGS func,funcPre
  cut_writeMemWord $87,\
    doSubtitleScriptUpdate_sub@vres_func_op+1&$1FFF,func
  cut_writeMemWord $87,\
    doSubtitleScriptUpdate_sub@vres_funcPre_op+1&$1FFF,funcPre
  cut_writeMem ($68+((doVerticalResChangeInterceptCheck@override-$4000)/$2000)),\
    doVerticalResChangeInterceptCheck@override&$1FFF,$00
  
  cut_writeMem $87,\
    doSubtitleScriptUpdate_sub@verticalResChangeInterceptScheduled&$1FFF,$FF
.endm

; .macro SCENE_setUpVerticalResIntercept_withOverride ARGS newVdr,newVcr,func
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@newVdr_op+1-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@newVdr_op+1&$1FFF,newVdr
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@newVcr_op+1-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@newVcr_op+1&$1FFF,newVcr
;   cut_writeMemWord ($68+((doVerticalResChangeInterceptCheck@func_op+1-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@func_op+1&$1FFF,func
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@override-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@override&$1FFF,$FF
;   
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@interceptNext-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@interceptNext&$1FFF,$FF
; .endm
; 
; .macro SCENE_setUpVerticalResIntercept ARGS func
;   cut_writeMemWord ($68+((doVerticalResChangeInterceptCheck@func_op+1-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@func_op+1&$1FFF,func
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@override-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@override&$1FFF,$00
;   
;   cut_writeMem ($68+((doVerticalResChangeInterceptCheck@interceptNext-$4000)/$2000)),\
;     doVerticalResChangeInterceptCheck@interceptNext&$1FFF,$FF
; .endm

makeOverwriteSection "vsync wait flagging 1",auto_sceneMainBank,$407B
  jsr doMainLoopEndFlagging
.ends

makeFreeSection "vsync wait flagging 2",auto_sceneMainBank
  doMainLoopEndFlagging:
    inc mainLoopEndFlagCounter.w
    ; make up work (wait for end of frame)
    jsr $4155
    dec mainLoopEndFlagCounter.w
    rts
  
  mainLoopEndFlagCounter:
    .db $00
.ends

makeOverwriteSection "vertical res change intercept 1",auto_sceneMainBank,$4EDB
  jmp doVerticalResChangeInterceptCheck
.ends

makeFreeSection "vertical res change intercept 2",auto_sceneMainBank
  doVerticalResChangeInterceptCheck:
    ; make up work
    sty $0002.w
    st2 #$00
    
    makeSelfModifyingLda "@override",$00
    beq +
      stz @override.w
      
      lda #$0D
      sta REG_BOX.b
      st0 #$0D
      @newVdr_op:
      st1 #$00
      st2 #$00
      
      lda #$0E
      sta REG_BOX.b
      st0 #$0E
      @newVcr_op:
      st1 #$00
      st2 #$00
    +:
    
    @done:
    jmp $4EE0
.ends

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
;     ; check if intercept on
;     makeSelfModifyingLda "@interceptNext",$00
;     beq @done
;       stz @interceptNext
;       
;       makeSelfModifyingLda "@override",$00
;       beq +
;         lda #$0D
;         sta REG_BOX.b
;         st0 #$0D
;         @newVdr_op:
;         st1 #$00
;         st2 #$00
;         
;         lda #$0E
;         sta REG_BOX.b
;         st0 #$0E
;         @newVcr_op:
;         st1 #$00
;         st2 #$00
;       +:
;       
;       @func_op:
;       jsr $0000
;     @done:
;     jmp $4EE0
; .ends

; makeFreeSection "special scene 1 line interrupt 1",auto_sceneMainBank
;   specialScene1LineInterrupt1:
;     ; 344 cycles
;     ldx #43
;     -:
;       ; 2 cycles
;       nop
;       ; 2 cycles
;       dex
;       ; 4 cycles
;       bne -
;     
;     ; bg off, sprites on
; ;     jsr turnOffBgAndTurnOnSprites
;     lda CRL_M.b
;     and #$7F
;     st0 #vdp_reg_cr
;     sta vdp_dataLo.w
;     
;     ; bg color = black
;     stz $0402.w
;     stz $0403.w
;     stz $0404.w
;     stz $0405.w
;     
;     ; schedule next interrupt
;     st0 #$06
;     st1 #<(144+$24+rcr_base_line-1)
;     st2 #>(144+$24+rcr_base_line-1)
;     
;     ; new interrupt handler
;     lda #<specialScene1LineInterrupt2
;     sta auto_lineInterruptHandlerPtr+0.w
;     lda #>specialScene1LineInterrupt2
;     sta auto_lineInterruptHandlerPtr+1.w
;     
;     ; return from interrupt
;     @done:
;     lda REG_BOX.b
;     sta vdp_select.w
;     ply
;     plx
;     pla
;     rti
;     
;   specialScene1LineInterrupt2:
;     ; 344 cycles
;     ldx #43
;     -:
;       ; 2 cycles
;       nop
;       ; 2 cycles
;       dex
;       ; 4 cycles
;       bne -
;     
;     ; bg color = actual background color, unless blackout on
;     lda paletteBlackoutFlags.w
;     bmi +
;     bne +
;       lda BGC_PTR+0.w
;       sta getBgcPtr@fetchOp+1.w
;       lda BGC_PTR+1.w
;       sta getBgcPtr@fetchOp+2.w
;     
;       stz $0402.w
;       stz $0403.w
;       clx
;       jsr getBgcPtr
;       sta $0404.w
;       inx
;       jsr getBgcPtr
;       sta $0405.w
;     +:
;     
;     ; restore whatever state we were initially in
;     lda CRL_M.b
;     st0 #vdp_reg_cr
;     sta vdp_dataLo.w
;     
;     ; disable line interrupt
;     st0 #$06
;     st1 #$00
;     st2 #$00
;     
;     ; new interrupt handler
;     ; (should get overwritten in vsync interrupt, but just in case)
;     lda #<specialScene1LineInterrupt1
;     sta auto_lineInterruptHandlerPtr+0.w
;     lda #>specialScene1LineInterrupt1
;     sta auto_lineInterruptHandlerPtr+1.w
;     
;     bra specialScene1LineInterrupt1@done
; .ends

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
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
    .db $1D6 / 2
    .db $1D8 / 2
    .db $1DA / 2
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
  
;   spriteAllocArray_1C0_1F8:
;     SCENE_makeSpriteAllocArray_byRange \
;       $1C0,$1F8
  
;       $1B0,$1B8,\
  spriteAllocArray_tamrin:
    SCENE_makeSpriteAllocArray_byRange \
      $01C,$020,\
      $1C4,$1C8,\
      $1D4,$1D8,\
      $1F8,$1FC
  
  spriteAllocArray_haslam:
    SCENE_makeSpriteAllocArray_byRange \
      $1DC,$1DE,\
      $1E2,$1E4,\
      $1F4,$1FC
  
  ; A = amount
  offsetActiveSubtitleQueue:
    sta @op+1.w
    ; sign-extend
    stz @op2+1.w
    asl
    bcc +
      dec @op2+1.w
    +:
    
    lda currentSubtitleSpriteAttributeQueueSize.w
    beq @done
    
    lda currentSubtitleSpriteAttributeQueuePtr+0.w
    sta newZpFreeReg+0.b
    lda currentSubtitleSpriteAttributeQueuePtr+1.w
    sta newZpFreeReg+1.b
    cly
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
      tay
      
      cmp currentSubtitleSpriteAttributeQueueSize.w
      bne -
    @done:
    rts

;   setUpSpecialScreen1:
;     
;     rts
  
;   resizeSpecialScreen1:
;     ; VDR +=
;     st0 #$0D
; ;     st1 #$8F+$24
;     st1 #$9F+$24
;     st2 #$00
;     
;     ; VCR -=
;     st0 #$0E
; ;     st1 #$34-$24
;     st1 #$2C-$24
;     st2 #$00
;     
;     ; set bg+sprites on, as the value saved during our line interrupt sequence
;     ; apparently ends up overriding the game's own attempt to activate them
;     ; and it won't happen otherwise
;     lda CRL_M.b
;     ora #$C0
;     st0 #vdp_reg_cr
;     sta CRL_M.b
;     sta vdp_dataLo.w
;     
;     rts

  forceRefreshSubSprites:
    lda blockVramWrites.w
    bne @noSceneSprites
    
    ; note that we have our own logic here rather than calling the relevant
    ; section of doNewSatReset because we don't want to use SPRPUT --
    ; this interrupt may have triggered in the middle of the game setting up
    ; its own sprite table
    lda currentSubtitleSpriteAttributeQueueSize.w
    beq @noSceneSprites
      phx
        lsr
        lsr
        lsr
        tax
        
        lda currentSubtitleSpriteAttributeQueuePtr+0.w
        sta @copyCmd+1.w
        lda currentSubtitleSpriteAttributeQueuePtr+1.w
        sta @copyCmd+2.w
    
        st0 #0
        ; sprite table at $7F00
        st1 #$00
        st2 #$7F
        st0 #2
        -:
          @copyCmd:
;           tii $0000,SPRYL,$0008
          tia $0000,$0002,$0008
          
          ; increment src
          lda @copyCmd+1.w
          clc
          adc #8
          sta @copyCmd+1.w
          cla
          adc @copyCmd+2.w
          sta @copyCmd+2.w
          
          dex
          bne -
      
      plx
      
      ; trigger dma for end of frame
      jsr boot.jmp_callBios
      bit EX_SPRDMA.w
    @noSceneSprites:
    rts
  
  ; 
  startSpecialScreen1_pre:
    ; move subtitles up so they are at the same absolute screen position as
    ; for the normal screen size
    lda #defaultSubtitleBaseY-specialScene1SubOffset
    sta subtitleBaseY.w
    
    ; apply this offset to the active subtitle queue
    lda #-specialScene1SubOffset
    jsr offsetActiveSubtitleQueue
    
    ; immediately force a refresh of subtitle sprites.
    ; otherwise, satb will retain "stale" data until the game makes it through
    ; the main loop to run EX_SPRDMA again, which could be a substantial
    ; amount of time if e.g. it stops to load graphics.
    jsr forceRefreshSubSprites
    
    addToOpTargetWord setUpNextFrameLineInt@normalTargetLo_op,\
      setUpNextFrameLineInt@normalTargetHi_op,\
      -specialScene1SubOffset
    addToOpTargetWord rcrStateHandler_waitingForNewEnd@targetLo_op,\
      rcrStateHandler_waitingForNewEnd@targetHi_op,\
      -specialScene1SubOffset
    addToOpTargetWord setUpWaitingForNewStart@targetLo1_op,\
      setUpWaitingForNewStart@targetHi1_op,\
      -specialScene1SubOffset
    addToOpTargetWord setUpWaitingForNewStart@targetLo2_op,\
      setUpWaitingForNewStart@targetHi2_op,\
      -specialScene1SubOffset
    addToOpTargetWord setUpWaitingForNewEnd@targetLo1_op,\
      setUpWaitingForNewEnd@targetHi1_op,\
      -specialScene1SubOffset
    addToOpTargetWord setUpWaitingForNewEnd@targetLo2_op,\
      setUpWaitingForNewEnd@targetHi2_op,\
      -specialScene1SubOffset
    addToOpTargetWord setUpMinimalLineCrop@targetLo_op,\
      setUpMinimalLineCrop@targetHi_op,\
      -specialScene1SubOffset
    
    ; enable alt line interrupt handler
    lda #$FF
;     sta setUpNextFrameLineInt@doScene1702SpecialCrop1.w
    sta newRcrOn.w
      
    ; set bg+sprites on, as the value saved during our line interrupt sequence
    ; apparently ends up overriding the game's own attempt to activate them
    ; and it won't happen otherwise
    ; FIXME?
;     lda CRL_M.b
;     ora #$C0
;     st0 #vdp_reg_cr
;     sta vdp_dataLo.w
;     sta CRL_M.b
    
    rts
    
  startSpecialScreen1:
    
    rts

  endSpecialScreen1_pre:
    ; FIXME?
;     lda CRL_M.b
;     ora #$C0
;     st0 #vdp_reg_cr
;     sta vdp_dataLo.w
;     sta CRL_M.b
    ; restore subtitle pos
    lda #defaultSubtitleBaseY
    sta subtitleBaseY.w
    
    ; apply this offset to the active subtitle queue
    lda #specialScene1SubOffset
    jsr offsetActiveSubtitleQueue
    
    jsr forceRefreshSubSprites
    
    rts

  endSpecialScreen1:
    
    addToOpTargetWord setUpNextFrameLineInt@normalTargetLo_op,\
      setUpNextFrameLineInt@normalTargetHi_op,\
      specialScene1SubOffset
    addToOpTargetWord rcrStateHandler_waitingForNewEnd@targetLo_op,\
      rcrStateHandler_waitingForNewEnd@targetHi_op,\
      specialScene1SubOffset
    addToOpTargetWord setUpWaitingForNewStart@targetLo1_op,\
      setUpWaitingForNewStart@targetHi1_op,\
      specialScene1SubOffset
    addToOpTargetWord setUpWaitingForNewStart@targetLo2_op,\
      setUpWaitingForNewStart@targetHi2_op,\
      specialScene1SubOffset
    addToOpTargetWord setUpWaitingForNewEnd@targetLo1_op,\
      setUpWaitingForNewEnd@targetHi1_op,\
      specialScene1SubOffset
    addToOpTargetWord setUpWaitingForNewEnd@targetLo2_op,\
      setUpWaitingForNewEnd@targetHi2_op,\
      specialScene1SubOffset
    addToOpTargetWord setUpMinimalLineCrop@targetLo_op,\
      setUpMinimalLineCrop@targetHi_op,\
      specialScene1SubOffset
    
    ; disable alt line interrupt handler
;     stz setUpNextFrameLineInt@doScene1702SpecialCrop1.w
; ;     stz newRcrOn.w

;     lda #<doNewRcrHandler
;     sta auto_lineInterruptHandlerPtr+0.w
;     lda #>doNewRcrHandler
;     sta auto_lineInterruptHandlerPtr+1.w
    
    rts
  
  nullTile:
    .rept $20
      .db $00
    .endr
  
;   spriteAllocArray_semifinal:
; ;     SCENE_makeSpriteAllocArray_byRange \
; ;       $038,$040,\
; ;       $1F8,$1FC
;     SCENE_makeSpriteAllocArray_byRange \
;       $038,$040,\
;       $1F8,$1FC
;   
;   spriteAllocArray_final:
;     SCENE_makeSpriteAllocArray_byRange \
;       $178,$1B8
  
.block "scene 1702 subtitle data"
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
    SYNC_varTime 2 $00
  
    ; TEST
;     SCENE_waitForDspOnOffCounter 1
;     SCENE_fakeBlackoutsOn
    
    ;==========================
    ; wait until safe start point
    ;==========================
    
;     cut_waitForFrameMinSec 0 2.000
  
    ;==========================
    ; part 1
    ;==========================
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    cut_waitForFrameMinSec 0 12.053
    ; "what's this place"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_0.bin"
    cut_waitForFrameMinSec 0 14.053
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 15.553
    cut_subsOff
    
    ; blackout after group pan
    SCENE_waitForDspOnOffCounter 4
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C4_1FC
    
    ; "hmm"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_1.bin"
    cut_waitForFrameMinSec 0 19.299
    cut_swapAndShowBuf
    
    ; "i can't see a thing"
    SCENE_spriteFloodOn
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_2.bin"
    cut_waitForFrameMinSec 0 20.598
    cut_swapAndShowBuf
    
    ; "it's so big"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_3.bin"
    
    SCENE_fakeBlackoutsOn
    
    ; blackout before haslam/falna scene
    SCENE_waitForDspOnOffCounter 6
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 0 23.582
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 27.529-0.400
    cut_subsOff
    
    ; TEST: leave fake blackouts on
;     SCENE_fakeBlackoutsOff
    
    ; "i can't believe"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_4.bin"
    
    ; blackout before silver dragon head animation
;     SCENE_waitForDspOnOffCounter 8
;     SCENE_showSubWindow
;     SCENE_spriteFloodOn
    
    cut_waitForFrameMinSec 0 29.598
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 34.651
    cut_subsOff
    
    ; blackout before tamrin scene
    SCENE_waitForDspOnOffCounter $A
    SCENE_hideSubWindow
    SCENE_spriteFloodOff
    
    cut_waitForFrameMinSec 0 43.844-1.500
    SCENE_setSpriteAllocArrayBase spriteAllocArray_tamrin
    
    ; "be careful!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_5.bin"
    cut_waitForFrameMinSec 0 43.844
;     cut_waitForFrameMinSec 0 44.951
    cut_swapAndShowBuf
    
;     cut_waitForFrameMinSec 0 46.900
;     cut_subsOff
    
;     SCENE_fakeBlackoutsOn
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    ; blackout after tamrin scene
    SCENE_waitForDspOnOffCounter $C
    cut_subsOff
    
    ; "that's dangerous"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_8.bin"
    
    cut_waitForFrameMinSec 0 51.736
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 54.155
    cut_subsOff
    
    ; "i can't see a thing"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_9.bin"
    cut_waitForFrameMinSec 0 57.160
    cut_swapAndShowBuf
    
      ; "you must be imagining"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_10.bin"
    cut_waitForFrameMinSec 0 59.347
    cut_subsOff
    
    cut_waitForFrameMinSec 1 1.103
    cut_swapAndShowBuf
    
    ; load new script data
;     SCENE_setScriptReloadTarget $6A,metabank_scene_1702_rsrc2a,subtitleScript_part2_start,subtitleScript_part2_end
;     cut_jump doScriptReload
    SCENE_setScriptReloadTarget $6A,metabank_scene_1702_rsrc1a,subtitleScript_part2_start,subtitleScript_part2_end
    cut_jump doScriptReload
.endb
.ends

; makeSemiSuperfreeSection "subtitle section 2",metabank_scene_1702_rsrc2a,metabank_scene_1702_rsrc2d
makeSemiSuperfreeSection "subtitle section 2",metabank_scene_1702_rsrc1a,metabank_scene_1702_rsrc1d
  subtitleScript_part2_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $6A,metabank_scene_1702_rsrc2a,subtitleScript_part3_start,subtitleScript_part3_end
    
    ; end of blackout after tamrin scene
;     SCENE_waitForDspOnOffCounter $D
;     SCENE_fakeBlackoutsOff
    
    cut_waitForFrameMinSec 1 3.143-0.200
    cut_subsOff
    ; blackout before group pan
;     cut_subsOff
    SCENE_waitForDspOnOffCounter $12
    SCENE_showSubWindow
    SCENE_spriteFloodOn
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_haslam
    
    ; "h...haslam..."
    cut_waitForFrameMinSec 1 7.703-1.500
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_11.bin"
    cut_waitForFrameMinSec 1 7.703
    cut_swapAndShowBuf
    
    ; "behind you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_12.bin"
    cut_waitForFrameMinSec 1 10.686
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOn
    
;     cut_waitForFrameMinSec 1 12.407
    ; blackout after haslam facing group pan
    SCENE_waitForDspOnOffCounter $14
    SCENE_hideSubWindow
;     SCENE_spriteFloodOff
    
    cut_waitForFrameMinSec 1 12.407-0.400
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    
    ; end of blackout after group pan
    SCENE_waitForDspOnOffCounter $15
    SCENE_fakeBlackoutsOff
    
    ;==========================
    ; part 2
    ;==========================
    
    ; wait for new block to finish loading from cd
;     SYNC_varTime 3 $00
    
    ; wait for cd audio to start
    SYNC_varTime 4 $00
    
    SCENE_fakeBlackoutsOn
    
    ; HACK: the game uses tile 0x7EF to fill parts of the background
    ; in some scenes, so blank it out
    cut_writeVram $87,nullTile&$1FFF,$7EF0,$20
    
    ; blackout before atolshan/haslam shot
    SCENE_waitForDspOnOffCounter $1E
    SCENE_showSubWindow
    SCENE_spriteFloodOn
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1F4_1FC

    ; "wait, haslam!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_15.bin"
    cut_waitForFrameMinSec 0 6.222
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 7.730
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    ; reserve 7E00-7F00 (1F8-1FC) for a blank SAT we can use to clear
    ; subtitles during blackout periods
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1F8
;     .rept 16 INDEX count
;       cut_writeVram $87,nullTile&$1FFF,$7E00+(count*$10),$20
;     .endr
    
    ; blackout after atolshan/haslam shot
    SCENE_waitForDspOnOffCounter $20
    SCENE_hideSubWindow
;     SCENE_spriteFloodOff

    ; "a wise choice"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_16.bin"
    cut_waitForFrameMinSec 0 9.216
    cut_swapAndShowBuf
    
      ; "i-it speaks human language"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_17.bin"
    
    ; blackout before atolshan/haslam vertical pan
    SCENE_waitForDspOnOffCounter $22
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 0 11.238
    cut_subsOff
    
    cut_waitForFrameMinSec 0 13.211
    cut_swapAndShowBuf
    
    ; "had you bared"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_18.bin"
    cut_waitForFrameMinSec 0 15.954
    cut_swapAndShowBuf
    
    ; "every one of you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_19.bin"
    cut_waitForFrameMinSec 0 18.409
    cut_swapAndShowBuf
    
      ; "you who disturb"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_20.bin"
    cut_waitForFrameMinSec 0 23.173
    cut_subsOff
    
    cut_waitForFrameMinSec 0 24.521
    cut_swapAndShowBuf
    
    ; "begone while you yet"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_21.bin"
    cut_waitForFrameMinSec 0 28.515
    cut_swapAndShowBuf
    
      ; "please wait"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_22.bin"
    cut_waitForFrameMinSec 0 32.605-0.150
    cut_subsOff
    
    ; load new script data
;     cut_jump doScriptReload
    ; oh right, i made jumps relative rather than absolute specifically
    ; to try to avoid having to do multiple assembler passes when copying
    ; script data like this
    cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_1702_rsrc2a,metabank_scene_1702_rsrc2d
  subtitleScript_part3_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $6A,metabank_scene_1702_rsrc2a,subtitleScript_part4_start,subtitleScript_part4_end
    
    cut_waitForFrameMinSec 0 33.605
    cut_swapAndShowBuf
    
    ; "could you be"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_23.bin"
    cut_waitForFrameMinSec 0 35.097
    cut_swapAndShowBuf
    
      ; "how does a human"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_24.bin"
    cut_waitForFrameMinSec 0 38.357-0.465
    cut_subsOff
    
    ; blackout before dragon scene
;     SCENE_waitForDspOnOffCounter $24
;     SCENE_showSubWindow
    
    ; blackout before dragon eye closeup
    SCENE_waitForDspOnOffCounter $28
;     cut_subsOff
;     cut_showWithAltSat $7E00
    SCENE_hideSubWindow
    
    ; blackout before dragon scene
    SCENE_waitForDspOnOffCounter $2C
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 0 44.205
    cut_swapAndShowBuf
    
    ; "who are you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_99.bin"
    cut_waitForFrameMinSec 0 49.083
    cut_swapAndShowBuf
    
      ; "i see"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_25.bin"
    cut_waitForFrameMinSec 0 50.816-0.200
    cut_subsOff
    
    ; blackout before dragon eye closeup
    SCENE_waitForDspOnOffCounter $2E
;     cut_subsOff
;     cut_showWithAltSat $7E00
    SCENE_hideSubWindow
    
    cut_waitForFrameMinSec 0 52.452
    cut_swapAndShowBuf
    
      ; "you are no human"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_26.bin"
    cut_waitForFrameMinSec 0 54.341
    cut_subsOff
    
    cut_waitForFrameMinSec 0 55.581
    cut_swapAndShowBuf
    
    ; "a dragon child"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_27.bin"
    cut_waitForFrameMinSec 0 59.792
    cut_swapAndShowBuf
    
      ; "what!?"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_28.bin"
    cut_waitForFrameMinSec 1 1.903
    cut_subsOff
    
    cut_waitForFrameMinSec 1 3.534
    cut_swapAndShowBuf
    
    ; "what do you mean"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_29.bin"
    cut_waitForFrameMinSec 1 5.447
    cut_swapAndShowBuf
    
      ; "atolshan"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_30.bin"
    cut_waitForFrameMinSec 1 8.021
    cut_subsOff
    
    cut_waitForFrameMinSec 1 9.225
    cut_swapAndShowBuf
    
      ; "my name is atolshan"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_31.bin"
    cut_waitForFrameMinSec 1 10.512
    cut_subsOff
    
    ; blackout before atolshan holding scale 1
;     SCENE_waitForDspOnOffCounter $38
; ;     SCENE_hideSubWindow
;     ; once again, developers have decided to screw with the screen size for no
;     ; real reason, so we manually compensate for it
;     cut_callRoutine setUpSpecialScreen1
;     SCENE_waitForDspOnOffCounter $39
;     cut_callRoutine resizeSpecialScreen1
    SCENE_waitForDspOnOffCounter $38
    SCENE_setUpVerticalResIntercept_withOverride $9F+verticalResCropDiff,$2C-verticalResCropDiff,startSpecialScreen1,startSpecialScreen1_pre
    SCENE_waitForDspOnOffCounter $39
    
    cut_waitForFrameMinSec 1 12.990
    cut_swapAndShowBuf
    
    ; can't set up the end intercept immediately or the initial one
    ; won't run correctly
;     SCENE_waitForDspOnOffCounter $39
;     SCENE_waitForDspOnOffCounter $39
    SCENE_setUpVerticalResIntercept endSpecialScreen1,endSpecialScreen1_pre
    
    cut_jump subtitleScript_part3_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part3_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_1702_rsrc2a,metabank_scene_1702_rsrc2d
  subtitleScript_part4_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $6A,metabank_scene_1702_rsrc2a,subtitleScript_part5_start,subtitleScript_part5_end
    
    ; "entrusted this silver"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_32.bin"
    cut_waitForFrameMinSec 1 15.362
    cut_swapAndShowBuf
    
    ; "i have come"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_33.bin"
    cut_waitForFrameMinSec 1 18.495
    cut_swapAndShowBuf
    
    ; "that we might stem"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_34.bin"
    cut_waitForFrameMinSec 1 20.853
    cut_swapAndShowBuf
    
    ; "please, lend us"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_35.bin"
    cut_waitForFrameMinSec 1 24.427
    cut_swapAndShowBuf
    
      ; "i see"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_36.bin"
    cut_waitForFrameMinSec 1 26.568
    cut_subsOff
    
    cut_waitForFrameMinSec 1 27.026
    cut_swapAndShowBuf
    
    ; "you hold the"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_37.bin"
    cut_waitForFrameMinSec 1 28.890
    cut_swapAndShowBuf
    
    ; "but i am not"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_38.bin"
    cut_waitForFrameMinSec 1 32.389
    cut_swapAndShowBuf
    
    ; "i am the silver dragon"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_39.bin"
    cut_waitForFrameMinSec 1 38.805
    cut_swapAndShowBuf
    
    ; "the ancient dragon who"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_40.bin"
    cut_waitForFrameMinSec 1 41.337
    cut_swapAndShowBuf
    
      ; "then...what happened"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_41.bin"
    cut_waitForFrameMinSec 1 46.317+0.400
    cut_subsOff
    
    cut_waitForFrameMinSec 1 47.317
    cut_swapAndShowBuf
    
    ; "the emerald dragon is"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_43.bin"
    
    ; blackout after atolshan holding scale 1
;     SCENE_waitForDspOnOffCounter $3A
;     cut_callRoutine endSpecialScreen1
;     SCENE_showSubWindow
    
    ; blackout before dragon eye closeup ("emerald dragon wa shinda")
    SCENE_waitForDspOnOffCounter $3E
    SCENE_hideSubWindow
    
    cut_waitForFrameMinSec 1 50.421
    cut_swapAndShowBuf
    
      ; "the emerald graces"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_45.bin"
    cut_waitForFrameMinSec 1 54.548
    cut_subsOff
    
;     cut_waitForFrameMinSec 1 55.162
;     cut_swapAndShowBuf
    
    ; blackout before dragon shot ("emerald grace")
    SCENE_waitForDspOnOffCounter $42
    SCENE_showSubWindow
    
    cut_jump subtitleScript_part4_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part4_end:
.ends

makeSemiSuperfreeSection "subtitle section 4",metabank_scene_1702_rsrc2a,metabank_scene_1702_rsrc2d
  subtitleScript_part5_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $6A,metabank_scene_1702_rsrc2a,subtitleScript_part6_start,subtitleScript_part6_end
    
    cut_waitForFrameMinSec 1 55.971
    cut_swapAndShowBuf
    
    ; "that which five"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_46.bin"
    cut_waitForFrameMinSec 1 58.702
    cut_swapAndShowBuf
    
    ; "the last hope"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_47.bin"
    cut_waitForFrameMinSec 2 3.698
    cut_swapAndShowBuf
    
    ; "dragon child"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_48.bin"
    cut_waitForFrameMinSec 2 7.446
    cut_swapAndShowBuf
    
    ; "sear them upon"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_49.bin"
    cut_waitForFrameMinSec 2 9.311
    cut_swapAndShowBuf
    
      ; "the silver scale"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_50.bin"
    cut_waitForFrameMinSec 2 11.332+0.300
    cut_subsOff

    ; blackout before atolshan holding scale 2 ("gin no uroko")
    SCENE_waitForDspOnOffCounter $44
    SCENE_setUpVerticalResIntercept_withOverride $9F+verticalResCropDiff,$2C-verticalResCropDiff,startSpecialScreen1,startSpecialScreen1_pre
    SCENE_waitForDspOnOffCounter $45
    
    cut_waitForFrameMinSec 2 12.584
    cut_swapAndShowBuf
    
    ; blackout after atolshan holding scale 2
    SCENE_setUpVerticalResIntercept endSpecialScreen1,endSpecialScreen1_pre
    
    ; "the crystal"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_51.bin"
    cut_waitForFrameMinSec 2 14.846
    cut_swapAndShowBuf
    
    cut_jump subtitleScript_part5_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part5_end:
.ends

makeSemiSuperfreeSection "subtitle section 5",metabank_scene_1702_rsrc2a,metabank_scene_1702_rsrc2d
  subtitleScript_part6_start:
    ; "the golden fang"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_52.bin"
    cut_waitForFrameMinSec 2 17.463
    cut_swapAndShowBuf
    
    ; "the claw"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_53.bin"
    cut_waitForFrameMinSec 2 19.851
    cut_swapAndShowBuf
    
    ; "the horn"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_54.bin"
    cut_waitForFrameMinSec 2 22.233
    cut_swapAndShowBuf
    
      ; "when you possess"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_55.bin"
    cut_waitForFrameMinSec 2 24.489
    cut_subsOff
    
    cut_waitForFrameMinSec 2 25.945
    cut_swapAndShowBuf
    
    ; "the emerald dragon will be"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_56.bin"
    cut_waitForFrameMinSec 2 30.192
    cut_swapAndShowBuf
    
      ; "w-wait, please"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_57.bin"
    cut_waitForFrameMinSec 2 33.561
    cut_subsOff
    
    cut_waitForFrameMinSec 2 35.534
    cut_swapAndShowBuf
    
    ; "what should we do"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_58.bin"
    cut_waitForFrameMinSec 2 37.411
    cut_swapAndShowBuf
    
      ; "before the emerald graces"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1702_59.bin"
    cut_waitForFrameMinSec 2 40.022
    cut_subsOff

    ; blackout before atolshan holding scale 3 ("emerald grace no mae")
    SCENE_waitForDspOnOffCounter $48
    SCENE_setUpVerticalResIntercept_withOverride $9F+verticalResCropDiff,$2C-verticalResCropDiff,startSpecialScreen1,startSpecialScreen1_pre
    SCENE_waitForDspOnOffCounter $49
    
    cut_waitForFrameMinSec 2 41.165
    cut_swapAndShowBuf
    
    ; FIXME
    ; blackout after atolshan holding scale 3 ("ware wa inoritsuzukeru")
    SCENE_setUpVerticalResIntercept endSpecialScreen1,endSpecialScreen1_pre
    
;     cut_waitForFrameMinSec 2 47.428
;     cut_subsOff
    
    ; "i will continue"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_60.bin"
    cut_waitForFrameMinSec 2 48.703
    cut_swapAndShowBuf
    
    ; "but may the"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1702_61.bin"
    cut_waitForFrameMinSec 2 55.056
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 59.429
    cut_subsOff
    
;     cut_waitForFrameMinSec 5 0.000
    
    cut_terminator
  subtitleScript_part6_end:
.ends

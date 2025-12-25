
; scene player for dedicated cutscenes

;============================
; 
;============================

; makeFreeSection "rawstring globals 1",auto_rawstringMainBank
;   ; indicates whether next dte operation targets first (00) or second (FF)
;   ; of dte pair.
;   ; needs to be global so state can easily be saved and restored during
;   ; word wrap checks.
;   dteFlag:
;     .db $00
; .ends

.macro SCENE_setSpriteAllocArrayBase ARGS target
  ; HACK: not best practice!!
  cut_writeMemWord $87,spriteAllocArrayBase&$1FFF,target
  cut_writeMem $87,currentSpriteAllocArrayOffset&$1FFF,$00
.endm

.macro SCENE_disableCustomSpriteAlloc
  ; HACK: not best practice!!
  cut_writeMemWord $87,spriteAllocArrayBase&$1FFF,$0000
.endm

.macro SCENE_spriteFloodOn
  cut_writeMem $87,lineFloodModeOn&$1FFF,$FF
.endm

.macro SCENE_spriteFloodOff
  cut_writeMem $87,lineFloodModeOn&$1FFF,$00
.endm

.macro SCENE_installCustomLineInterrupt
  cut_writeMemWord ($68+((auto_lineInterruptHandlerPtr-$4000)/$2000)),\
    auto_lineInterruptHandlerPtr&$1FFF,doNewRcrHandler
.endm

; for unusual situations where we don't want our standard crop handler
.macro SCENE_installNonStdCustomLineInterrupt ARGS target
  cut_writeMemWord ($68+((auto_lineInterruptHandlerPtr-$4000)/$2000)),\
    auto_lineInterruptHandlerPtr&$1FFF,target
.endm

.macro SCENE_uninstallCustomLineInterrupt
  cut_writeMemWord ($68+((auto_lineInterruptHandlerPtr-$4000)/$2000)),\
    auto_lineInterruptHandlerPtr&$1FFF,auto_lineInterruptHandler
.endm

.macro SCENE_showSubWindow
  cut_writeMem ($68+((newRcrOn-$4000)/$2000)),\
    newRcrOn&$1FFF,$FF
.endm

.macro SCENE_hideSubWindow
  cut_writeMem ($68+((newRcrOn-$4000)/$2000)),\
    newRcrOn&$1FFF,$00
.endm

.macro SCENE_setSubWindowSpeed ARGS speed
  cut_writeMem ($68+((newRcrOn-$4000)/$2000)),\
    rcrWindowAni_speed&$1FFF,speed
.endm

.macro SCENE_doSubWindowOpenAni
  cut_writeMem ($68+((rcrWindowAniState-$4000)/$2000)),\
    rcrWindowAniState&$1FFF,rcrAniState_open|$80
  cut_writeMem ($68+((newRcrOn-$4000)/$2000)),\
    newRcrOn&$1FFF,$FF
.endm

.macro SCENE_doSubWindowCloseAni
  cut_writeMem ($68+((rcrWindowAniState-$4000)/$2000)),\
    rcrWindowAniState&$1FFF,rcrAniState_close|$80
.endm

.macro SCENE_fakeBlackoutsOn
  cut_writeMem $87,\
    doCallBiosNoParams@doPalBlackoutForDspOff&$1FFF,$01
.endm

.macro SCENE_fakeBlackoutsOff
  cut_writeMem $87,\
    doCallBiosNoParams@doPalBlackoutForDspOff&$1FFF,$00
.endm

.macro SCENE_waitForDspOnOffCounter ISOLATED ARGS value
  -:
;   cut_jumpIfMaskedNe dspOnOffCounter,$FF,value,-
  cut_jumpIfLessThan dspOnOffCounter,value,-
.endm

; NOTE: assumes that doScriptReload has been defined by current script
.macro SCENE_setScriptReloadTarget ARGS baseBlockBank,subBlockBaseNum,start,end
  ; target bank
  cut_writeMem $87,(doScriptReload+1)&$1FFF,\
    baseBlockBank+((((:start)-subBlockBaseNum)*8)+(start/$2000))
  ; start pos
  cut_writeMemWord $87,(doScriptReload+2)&$1FFF,\
    start&$1FFF
  ; size
;   cut_writeMemWord $87,(doScriptReload+4)&$1FFF,\
;     end-start
  cut_writeMem $87,(doScriptReload+4)&$1FFF,\
    (>(end-start))
  cut_writeMem $87,(doScriptReload+5)&$1FFF,\
    (<(end-start))
.endm

.macro SCENE_writeVramFromRsrcBlock ARGS baseBlockBank,subBlockBaseNum,labelBase,segments,segmentSize,dstBase
  .rept segments INDEX writeVramFromRsrcBlock_count
    cut_writeVram baseBlockBank+((((:{labelBase}_{writeVramFromRsrcBlock_count})-subBlockBaseNum)*8)+(({labelBase}_{writeVramFromRsrcBlock_count})/$2000)),\
      {labelBase}_{writeVramFromRsrcBlock_count}&$1FFF,\
      dstBase+((writeVramFromRsrcBlock_count*segmentSize)/2),\
      segmentSize
  .endr
.endm

; .macro SCENE_spriteRefreshOff
;   cut_writeMem ($68+(((auto_sceneMainLoop+($4062-$4061))-$4000)/$2000)),\
;     (auto_sceneMainLoop+($4062-$4061))&$1FFF,$FF
; .endm

.macro SCENE_spriteInhibitDuringFakeBlackoutOff
  cut_writeMem $87,\
    doCallBiosNoParams@inhibitSpriteRefreshDuringBlackout&$1FFF,$00
.endm

.macro SCENE_spriteInhibitDuringFakeBlackoutOn
  cut_writeMem $87,\
    doCallBiosNoParams@inhibitSpriteRefreshDuringBlackout&$1FFF,$FF
.endm

.macro SCENE_spriteUninhibitAfterFakeBlackoutOff
  cut_writeMem $87,\
    doCallBiosNoParams@uninhibitSpriteRefreshAfterBlackout&$1FFF,$00
.endm

.macro SCENE_spriteUninhibitAfterFakeBlackoutOn
  cut_writeMem $87,\
    doCallBiosNoParams@uninhibitSpriteRefreshAfterBlackout&$1FFF,$FF
.endm

;============================
; 
;============================

; FIXME: lazy, but probably fine.
; actual start position varies per file but is less than $8200 in all cases.
unbackgroundMetabank auto_sceneInitBankName, $8200, $9FFF

unbackgroundMetabank auto_sceneExtraBankName, auto_sceneExtraLoadAddr, (auto_sceneExtraLoadAddr+auto_sceneExtraLoadMaxSize-1)

.ifdef auto_main_endAreaStart
  unbackgroundMetabank auto_sceneMainBankName, auto_main_endAreaStart, (auto_main_endAreaStart+auto_main_endAreaSize-1)
.endif

;==============================================================================
; dte handling
;==============================================================================

; TODO: it remains to be seen if cutscenes have enough text to make
; this compression space-efficient. if, as i suspect, we'll have to
; split long sequences into multiple segments and switch them out dynamically
; anyway, this might end up being pointless.

.define dteDecodingOn 1

makeAppendSection "dte dict 1","scene extra code"
  dteDict:
    .incbin "out/script/script_dictionary_2b.bin"
.ends

;==============================================================================
; rcr interrupt processing
;==============================================================================

;===================================
; required defines
;===================================

; .define newRcrPicEndLine $A8
; .define newRcrStartLine $B0
.define newRcrPicEndLine defaultSubtitleBaseY-$12
.define newRcrStartLine defaultSubtitleBaseY-$10
.define newRcrEndLine newRcrStartLine+32
.define newRcrFrameEndLine $E0
; .define defaultSubtitleBaseY $B8

.define newRcr_state_waitingForOrigEnd 0
.define newRcr_state_waitingForPicEnd 1
.define newRcr_state_waitingForNewStart 2
.define newRcr_state_waitingForNewEnd 3
.define newRcr_state_waitingForFrameEnd 4

;===================================
; if original rcr system is on,
; schedule our new interrupts
; if they're applicable
;===================================


; makeFreeSection "rcr orig end check 2",auto_sceneMainBank
makeAppendSection "rcr orig end check 2","scene extra code"
  setUpNextFrameLineInt:
    ; if subtitles aren't on, do nothing
;     lda subtitleDisplayOn.w
;     beq @done

    ; deal with certain alt handlers
    .if (currentModuleName == "scene_1502")
      makeSelfModifyingLda "@doScene1502FinalCrop",$00
      beq +
        lda #<finalSceneLineInterrupt1
        sta auto_lineInterruptHandlerPtr+0.w
        lda #>finalSceneLineInterrupt1
        sta auto_lineInterruptHandlerPtr+1.w
        
        st0 #vdp_reg_rcr
        st1 #<(144+rcr_base_line-1)
        st2 #>(144+rcr_base_line-1)
        bra @done
      +:
    .endif

    ; if this runs at all, we're at the start of the frame and are
    ; about to set RCR to target the initial crop area
    lda #newRcr_state_waitingForPicEnd
    sta newRcrState.w
    
    lda rcrWindowAniState.w
    pha
      asl
    pla
    and #$7F
    sta rcrWindowAniState.w
    beq @normal
    dea
    beq @open
    @close:
      bcc +
        ; initialize
        lda #(newRcrPicEndLine-1)
        sta rcrWindowAni_currentLine.w
        bra @closeFinish
      +:
      
      lda rcrWindowAni_currentLine.w
      clc
      adc rcrWindowAni_speed.w
      sta rcrWindowAni_currentLine.w
      .if (currentModuleName == "scene_2382")
        ; apparently something i changed in this scene causes us to overshoot
        ; if we get too close to the end of the frame with this, so stop
        ; earlier
        cmp #newRcrFrameEndLine-2-1
      .else
        cmp #newRcrFrameEndLine-2
      .endif
      bcc +
        ; fully closed: done
        stz newRcrOn.w
        stz rcrWindowAniState.w
        rts
      +:
      
      @closeFinish:
      st0 #vdp_reg_rcr
      clc
      adc #<rcr_base_line
      sta vdp_dataLo+0.w
      cla
      adc #>rcr_base_line
      sta vdp_dataLo+1.w
      
      bra @done
    @open:
    .if (currentModuleName == "scene_2382")
      ; desperate for space and this feature isn't used in this scene
    .else
      bcc +
        ; initialize
        lda #newRcrFrameEndLine-2
        sta rcrWindowAni_currentLine.w
        bra @closeFinish
      +:
      
      lda rcrWindowAni_currentLine.w
      sec
      sbc rcrWindowAni_speed.w
      sta rcrWindowAni_currentLine.w
      cmp #(newRcrPicEndLine-1)
      beq +
        bcs @closeFinish
      +:
      ; fully open: handle as normal
      stz rcrWindowAniState.w
;      bra @normal
    .endif
    @normal:
      st0 #vdp_reg_rcr
      @normalTargetLo_op:
      st1 #<(newRcrPicEndLine+rcr_base_line-1)
      @normalTargetHi_op:
      st2 #>(newRcrPicEndLine+rcr_base_line-1)
    @done:
    ; enable interrupt in CR
;     lda CRL_M.b
;     ora #$04
;     sta CRL_M.b
    smb2 CRL_M.b
    lda CRL_M.b
    st0 #vdp_reg_cr
    sta vdp_dataLo.w
    
    rts
.ends

;===================================
; new rcr handling logic
;===================================

; .define origRcrEnableFlagB $77
; .define vdpCrMemBackupB $F3

.define rcrAniState_none $00
.define rcrAniState_open $01
.define rcrAniState_close $02

; .bank 0 slot 0
; .orga $42DB
; .section "new rcr handler 1" overwrite
;   jmp startIntCode_doNewRcrHandlerCheck
; .ends

; .bank 0 slot 0
; .section "new rcr handler 2" free
makeFreeSection "new rcr handler 2",auto_sceneMainBank
  ; set bit 7 to trigger state change
  rcrWindowAniState:
    .db rcrAniState_none
  rcrWindowAni_currentLine:
    .db $00
  rcrWindowAni_speed:
    .db $01
  
  doNewRcrHandler:
    ; only use new logic if new rcr is on and state is nonzero
    ; (i.e. not waiting for end of original rcr handlers)
;     lda newRcrOn.w
;     beq @orig
;     lda newRcrState.w
;     bne @new
;     @orig:
;       ; use original logic
;       lda origRcrEnableFlagB.b
;       beq +
;         jmp $42DF
;       +:
;       bra @done
;     @new:
    ; if we get here at all, this should be on
;     lda newRcrOn.w
    lda newRcrState.w
    
    ; jump to state handler
    jsr jumpToNewRcrStateHandler
    
    @done:
    ; return from interrupt
;     jmp $42D2
    lda REG_BOX.b
    sta vdp_select.w
    ply
    plx
    pla
    rti
  
  jumpToNewRcrStateHandler:
;     dea
    asl
    tax
    jmp (newRcrStateHandlerTable-2.w,X)
  
  newRcrStateHandlerTable:
    ; DEBUG: freeze if state 0 executes
;     .dw freeze
    .dw rcrStateHandler_waitingForPicEnd
    .dw rcrStateHandler_waitingForNewStart
    .dw rcrStateHandler_waitingForNewEnd
    .dw rcrStateHandler_waitingForFrameEnd
    ; DEBUG: freeze if we ended up past the last valid handler
;     .dw freeze
  
;   freeze:
;     -:
;     bra -
  
  rcrStateHandler_waitingForPicEnd:
    ; burn cycles to end of current line.
    ; we can't get here fast enough to guarantee the palette change will take
    ; place before drawing begins, and we don't want it to cause visible
    ; artifacts.
    ; this loop should be 352 cycles, plus 23 cycles to reach this point.
    ; original game appears to burn 338+31 cycles for the same purpose.
;     ldx #44
    .if (currentModuleName == "scene_2382")
      ; shorter timing to account for extra time spent checking for
      ; hacks prior to setting video registers
      
      ; 328 cycles
;       ldx #41
      ; 344 cycles
      ldx #43
      -:
        ; 2 cycles
        nop
        ; 2 cycles
        dex
        ; 4 cycles
        bne -
    .else
      ; 344 cycles
      ldx #43
      -:
        ; 2 cycles
        nop
        ; 2 cycles
        dex
        ; 4 cycles
        bne -
    .endif
    
    ; bg and sprites off.
    ; needs to happen before these are latched for the next line.
    jsr turnOffBgAndSprites_withCrlSave
      
    @startingHackChecksDone:
    ; bg color = black
    stz $0402.w
    stz $0403.w
    stz $0404.w
    stz $0405.w
    
    .if (currentModuleName == "scene_1A02")
      makeSelfModifyingLda "@doRcrSpritePalHiding_scene1A02",$00
      beq +
        ; sprite palette 0 = black
        ; (color 0 is skipped)
        lda #$01
        sta $0403.w
        ldx #15
        -:
          stz $0404.w
          stz $0405.w
          dex
          bne -
        ; sprites on for next line
        jsr turnOffBgAndTurnOnSprites
        ; we don't have to do anything else
        bra @stop
      +:
    .elif (currentModuleName == "scene_2382")
      makeSelfModifyingLda "@doScene2382PrerenderedSubHack",$00
      beq +
        ; sprite palettes 0-4 = black
        ; (color 0 of first palette is skipped)
;         lda #$01
;         sta $0403.w
;         ldx #(4*16)-1
;         -:
;           stz $0404.w
;           stz $0405.w
;           dex
;           bne -
        
        ; HACK: force palette for subs (has to override a fade effect used
        ; at the very start of the scene)
        lda #$D1
        sta $0402.w
        stz $0403.w
        
        ; color 1 = black
        stz $0404.w
        stz $0405.w
        ; color 2 = white
        lda #<$01FF
        sta $0404.w
        lda #>$01FF
        sta $0405.w
        
        inc newRcrState.w
        st0 #vdp_reg_rcr
        jmp setUpWaitingForNewStart@multiLine
      +:
      
      makeSelfModifyingLda "@doRcrSpritePalHiding_scene2382",$00
      beq +
        ; sprite palettes 0-4 = black
        ; (color 0 of first palette is skipped)
        lda #$01
        sta $0403.w
        ldx #(4*16)-1
        -:
          stz $0404.w
          stz $0405.w
          dex
          bne -
        ; sprites on for next line
        jsr turnOffBgAndTurnOnSprites
        ; we don't have to do anything else
        bra @stop
      +:
    .elif (currentModuleName == "scene_2502")
      makeSelfModifyingLda "@doRcrSpritePalHiding_scene2502",$00
      beq +
        ; sprite palettes 0-7 = black
        ; (color 0 of first palette is skipped)
        ; it seriously took them EIGHT palettes to color this thing!?
        ; they did it with one in the other scene!
        ; (presumably needed for the cracking "animation")
        lda #$01
        sta $0403.w
        ldx #(8*16)-1
        -:
          stz $0404.w
          stz $0405.w
          dex
          bne -
        ; sprites on for next line
        jsr turnOffBgAndTurnOnSprites
        ; we don't have to do anything else
        bra @stop
      +:
    .endif
    
    ; if open/close animation in progress, stop here
    lda rcrWindowAniState.w
    bne @stop
    ; if subtitles are not currently being displayed, stop here
    lda subtitleDisplayOn.w
    bne @nextState
    @stop:
;       stz newRcrState.w
;       rts

;       bra finishRcrForFrame
      lda #newRcr_state_waitingForFrameEnd
      sta newRcrState.w
      bra rcrStateHandler_waitingForNewEnd@end
    @nextState:
    ; go to next state
    inc newRcrState.w
    ; set up next line target
    jmp setUpWaitingForNewStart
    
  rcrStateHandler_waitingForNewStart:
    ; bg off, sprites on
;    st0 #vdp_reg_cr
;    lda .b
;    and #$7F
;    ora #$40
;    sta .b
;    sta vdp_dataLo.w
    .if (currentModuleName == "scene_2382")
      lda rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack.w
      beq +
        ; HACK: burn time until (we think) we've reached the next line, so that
        ; the split will be stable
        ; FIXME: this is a randomly picked value that appears to work in the
        ; emulator. that ain't a horse i'd want to bet on.
        ldx #21
        -:
          nop
          dex
          bne -
        
        ; set bg x/y to fixed position for our new tilemap data
        ; x = 0
        st0 #$07
        st1 #$00
        st2 #$00
        ; y = 0xE0
        st0 #$08
        st1 #$E0
        st2 #$00
        ; bg on, sprites off
        lda CRL_M.b
        and #$3F
        ora #$80
        jsr turnOffBgAndSprites@finish
        
        ; go to next state
        inc newRcrState.w
        
        st0 #vdp_reg_rcr
        ; oh no no no, of COURSE we have to set this up for a line earlier!
;         jmp setUpWaitingForNewEnd@multiLine
        st1 #<(newRcrEndLine+rcrBaseLine-1-1)
        st2 #>(newRcrEndLine+rcrBaseLine-1-1)
        rts
      +:
    .endif
    
    ; do not open non-cropped area if subtitles were not active on last frame.
    ; this prevents 1-frame glitches when activating subtitles.
    lda prevSubtitleDisplayOn.w
    beq rcrStateHandler_waitingForPicEnd@stop
    ; actually, what we REALLY need is to wait until the frame after the next
    ; sat->satb transfer executes (which is when the updated sprite state
    ; will actually be displayed). through some finagling, this value becomes
    ; 2 when that has happened.
    lda satTransferHasOccurredSinceLastSubtitleStateSwitch.w
    cmp #2
    bne rcrStateHandler_waitingForPicEnd@stop

    bsr turnOffBgAndTurnOnSprites
    
    ; go to next state
    inc newRcrState.w
    
    ; set up next line target
    jmp setUpWaitingForNewEnd
  
  rcrStateHandler_waitingForNewEnd:
    ; bg and sprites off
    bsr turnOffBgAndSprites
    
    ; go to next state
    inc newRcrState.w
    
    @end:
    ; set up final interrupt for end of frame
    st0 #vdp_reg_rcr
    @targetLo_op:
    st1 #<(newRcrFrameEndLine+rcrBaseLine)
    @targetHi_op:
    st2 #>(newRcrFrameEndLine+rcrBaseLine)
    rts
  
  getBgcPtr:
    @fetchOp:
    lda $0000.w,X
    rts
  
  rcrStateHandler_waitingForFrameEnd:
    ; this line shouldn't actually appear on the screen, so there should be
    ; no need to delay to the end of the line like with the initial interrupt
    
;     bsr turnOnBgAndSprites
    bsr restoreOrigBgAndSpriteState
    
    ; bg color = actual background color, unless blackout on
    lda paletteBlackoutFlags.w
    bmi +
    bne +
      lda BGC_PTR+0.w
      sta getBgcPtr@fetchOp+1.w
      lda BGC_PTR+1.w
      sta getBgcPtr@fetchOp+2.w
    
      stz $0402.w
      stz $0403.w
      clx
      bsr getBgcPtr
      sta $0404.w
      inx
      bsr getBgcPtr
      sta $0405.w
    
      .if (currentModuleName == "scene_1A02")
        lda rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02.w
        beq ++
          ; HACK: forcibly restore sprite palette 0
;           stz $0402.w
          lda #$01
          sta $0403.w
          tia $3402+$200,$0404,30
        ++:
      .elif (currentModuleName == "scene_2382")
        lda rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2382.w
        beq ++
          ; HACK: forcibly restore sprite palettes 0-3
;           stz $0402.w
          lda #$01
          sta $0403.w
          tia $3402+$200,$0404,(4*32)-2
        ++:
      .elif (currentModuleName == "scene_2502")
        lda rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2502.w
        beq ++
          ; HACK: forcibly restore sprite palettes 0-7
;           stz $0402.w
          lda #$01
          sta $0403.w
          tia $3402+$200,$0404,(8*32)-2
        ++:
      .endif
    +:
    
    .if (currentModuleName == "scene_1182") || (currentModuleName == "scene_1502")
      makeSelfModifyingLda "@rollingLineHijacked",$00
      beq +
        jsr restoreOriginalRollingLineHandler
        stz @rollingLineHijacked.w
      +:
    .endif
    
    .if (currentModuleName == "scene_1502")
      makeSelfModifyingLda "@wavyLineHijacked",$00
      beq +
        jsr restoreOriginalWavyLineHandler
        stz @wavyLineHijacked.w
      +:
    .endif
    
  finishRcrForFrame:
    ; disable rcr so this interrupt isn't repeated on the next frame if
    ; script system disables line handling
    st0 #vdp_reg_rcr
    st1 #0
    st2 #0
    ; disable interrupt in CR
    ; (this is apparently not what the game expects to happen.
    ; well, zeroing RCR is enough to suppress any activity, so that's fine.)
;     lda CRL_M.b
;     and #$04~$FF
;     sta CRL_M.b
;     st0 #vdp_reg_cr
;     sta vdp_dataLo.w
    
    ; reset state
    stz newRcrState.w
    rts
  
;   turnOnBgAndSprites:
;     lda CRL_M.b
;     ora #$C0
;     bra turnOffBgAndSprites@finish
  restoreOrigBgAndSpriteState:
    ; HACK: this MUST be preceded by a call to turnOffBgAndSprites_withCrlSave
;     makeSelfModifyingLda "@oldState",$00
    lda CRL_M.b
    bra turnOffBgAndSprites@finish
  
  turnOffBgAndTurnOnSprites:
    lda CRL_M.b
    and #$7F
    ora #$40
    bra turnOffBgAndSprites@finish
  
  turnOffBgAndSprites_withCrlSave:
    lda CRL_M.b
    ; HACK: save current state of CR, which we assume to represent the
    ; "original" state for the current frame, and the one to restore
    ; at the end of the frame
    ; TODO: it's entirely possible we can achieve the same effect by simply
    ; never touching CRL_M and reloading CR with its value at the end of
    ; the frame; should check on that
;     sta restoreOrigBgAndSpriteState@oldState.w
    bra turnOffBgAndSprites@finishWithMask
  turnOffBgAndSprites:
;    st0 #vdp_reg_cr
    lda CRL_M.b
    @finishWithMask:
    and #$3F
    @finish:
    st0 #vdp_reg_cr
;     sta CRL_M.b
    sta vdp_dataLo.w
    rts
  
  setUpWaitingForNewStart:
    st0 #vdp_reg_rcr
    lda rcrCropTargetsMultipleLines.w
    bne @multiLine
      @targetLo1_op:
      st1 #<(newRcrStartLine+rcrBaseLine-1+8)
      @targetHi1_op:
      st2 #>(newRcrStartLine+rcrBaseLine-1+8)
      bra @lineSet
    @multiLine:
      @targetLo2_op:
      st1 #<(newRcrStartLine+rcrBaseLine-1)
      @targetHi2_op:
      st2 #>(newRcrStartLine+rcrBaseLine-1)
    @lineSet:
    rts
  
  setUpWaitingForNewEnd:
    st0 #vdp_reg_rcr
    lda rcrCropTargetsMultipleLines.w
    bne @multiLine
      @targetLo1_op:
      st1 #<(newRcrEndLine+rcrBaseLine-1-8)
      @targetHi1_op:
      st2 #>(newRcrEndLine+rcrBaseLine-1-8)
      bra @lineSet
    @multiLine:
      @targetLo2_op:
      st1 #<(newRcrEndLine+rcrBaseLine-1)
      @targetHi2_op:
      st2 #>(newRcrEndLine+rcrBaseLine-1)
    @lineSet:
    rts
  
  ; used in situations where we need to trigger an immediate crop, e.g.
  ; because the game has just switched rendering on, and know we don't need
  ; to worry about open/close animations
  setUpMinimalLineCrop:
    lda #newRcr_state_waitingForPicEnd
    sta newRcrState.w
    st0 #vdp_reg_rcr
    ; HACK: we apparently need -2 here to get the same result as
    ; for normal setup with setUpNextFrameLineInt, which uses -1?
    @targetLo_op:
    st1 #<(newRcrPicEndLine+rcr_base_line-2)
    @targetHi_op:
    st2 #>(newRcrPicEndLine+rcr_base_line-2)
    rts
.ends
  
;==============================================================================
; 
;==============================================================================

;============================
; required defines
;============================

; TODO: make sure these are safe
; .define newZpFreeReg $10
; .define newZpScriptReg $12
.define newZpFreeReg $D8
.define newZpScriptReg $DA

.define defaultSubtitleEngineOn $FF

;============================
; 
;============================

makeFreeSection "scene extra code",auto_sceneExtraBank
  extraCodeSection_start:
.ends

; this gets a priority of -1, so it will come last
makeFinalAppendSection "scene extra code end","scene extra code"
  extraCodeSection_end:
.ends
  
;==============================================================================
; 
;==============================================================================

;============================
; 
;============================

makeOverwriteSection "subtitle update 1",\
    auto_sceneMainBank,(auto_irqHandler+($411F-$40F2))
  jsr doSubtitleScriptUpdate
.ends

makeFreeSection "subtitle update 2",auto_sceneMainBank
  doSubtitleScriptUpdate:
    ; page in extra bank
    tma #$80
    pha
    ; could just use 0x87 directly here, but BEST PRACTICES!!
    lda #$1F
    clc
    adc boot.memBase.b
    tam #$80
      jsr doSubtitleScriptUpdate_sub
    pla
    tam #$80
    rts
.ends

makeAppendSection "subtitle update 3","scene extra code"
  doSubtitleScriptUpdate_sub:
    ; make up work
    ; (i believe this call is reserved for the line interrupt setup routine.
    ; many scenes don't use line interrupts and just have this as a single
    ; RTS.)
    jsr auto_setUpLineInterruptsForFrame
    
    .if (currentModuleName == "scene_1702")
      makeSelfModifyingLda "@verticalResChangePostFuncCallNeeded",$00
      beq +
        stz @verticalResChangePostFuncCallNeeded.w
        @vres_func_op:
        jsr $0000
      +:
      
      makeSelfModifyingLda "@verticalResChangeInterceptScheduled",$00
      beq @verticalResCheckDone
        ; if this interrupt did not happen when the main loop was specifically
        ; waiting for it (due to lag), do not do anything, because the
        ; resolution change won't take effect until the frame after the
        ; main loop's waitForFrame
        lda mainLoopEndFlagCounter.w
        beq @verticalResCheckDone
        
        ; if no vertical change scheduled, do nothing
        bbr1 $44,@verticalResCheckDone
        
        stz @verticalResChangeInterceptScheduled.w
        
        ; vertical change is impending, so:
        ; - immediately call pre function, which handles anything which takes
        ;   effect on the NEXT frame:
        ;   - sprite modifications
        ;   - enabling of line interrupts?
        @vres_funcPre_op:
        jsr $0000
        
        ; - call post function next frame, which handles anything which takes
        ;   effect IMMEDIATELY:
        ;   - line interrupts
        inc @verticalResChangePostFuncCallNeeded.w
      @verticalResCheckDone:
    .endif
    
    ; if our raster interrupt system is enabled, schedule initial line interrupt
    lda newRcrOn.w
    beq +
      ; HACK: in cases where an existing handler has been modified to end up
      ; running our own code, do not set up the initial line interrupt
      .if (currentModuleName == "scene_1182") || (currentModuleName == "scene_1502")
;         lda rcrStateHandler_waitingForFrameEnd@rollingLineHijacked.w
;         bne +
        bbs6 $2E,+
      .endif
      jsr setUpNextFrameLineInt
    +:
    
    .if (currentModuleName == "scene_1182") || (currentModuleName == "scene_1502")
      makeSelfModifyingLda "@lineInterruptUninstallScheduled",$00
      beq +
        lda #<auto_lineInterruptHandler
        sta auto_lineInterruptHandlerPtr+0.w
        lda #>auto_lineInterruptHandler
        sta auto_lineInterruptHandlerPtr+1.w
        stz @lineInterruptUninstallScheduled.w
      +:
    .endif
    
    jsr newSyncLogic
    
    rts
.ends

makeAppendSection "subtitle update 4","scene extra code"
  .include "generic/scene/segments/update.s"
.ends

;============================
; font
;============================

makeAppendSection "font 1","scene extra code"
  ovlScene_font:
;    .incbin "out/font/font.bin"
    .incbin "out/font/bold_raw/font.bin"
  
  ovlScene_fontWidthTable:
;    .incbin "out/font/fontwidth.bin"
    .incbin "out/font/bold_raw/width.bin"
  
  .include "generic/scene/segments/free_mem.s"
.ends

; these variables must go in the fixed area rather than the extra area,
; because they may be accessed from interrupts that don't ensure the
; extra area is paged in
makeFreeSection "fixed mem 1",auto_sceneMainBank
  .include "generic/scene/segments/fixed_mem.s"
  
  newRcrOn:
    .db $00
  newRcrState:
    .db $00
.ends

;==============================================================================
; sprite injection
;==============================================================================

;============================
; 
;============================

makeOverwriteSection "scene sat injection 1",\
    auto_sceneMainBank,(auto_sceneMainLoop+($4065-$4061))
  jsr doNewSatReset
.ends

;makeFreeSection "scene sat injection 2",auto_sceneExtraBank

makeAppendSection "scene sat injection 2","scene extra code"
  doNewSatReset:
    makeSelfModifyingLda "@skipSatReset",$00
    beq +
      rts
    +:
    
    lda #$FF
    sta blockVramWrites.w
    
    ; make up work
    jsr auto_clearSat
    
    ; add subtitle sprites to start of table if on
    lda subtitleDisplayOn.w
    beq @noSceneSprites
;     ; if flicker on, skip sprites on odd-numbered frames
;     lda subSpriteFlickerOn.w
;     beq +
;       lda globalSyncFrameCounter.w
;       lsr
;       bcs @noSceneSprites
;     +:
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
        -:
          @copyCmd:
          tii $0000,SPRYL,$0008
          
          jsr boot.jmp_callBios
          bit EX_SPRPUT.w
          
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
    @noSceneSprites:
    lda satTransferHasOccurredSinceLastSubtitleStateSwitch.w
    bne +
      inc satTransferHasOccurredSinceLastSubtitleStateSwitch.w
    +
    lda satTransferHasOccurredSinceLastRcrStateSwitch.w
    bne +
      inc satTransferHasOccurredSinceLastRcrStateSwitch.w
    +
    
    stz blockVramWrites.w
    
    rts
.ends

;==============================================================================
; flag vram writes to avoid hijacking MAWR while it's in use
;==============================================================================

;============================
; standard sprite (tile?) write?
;============================

;=====
; entry
;=====

makeOverwriteSection "scene vram write protect: std sprite entry 1",\
    auto_sceneMainBank,(auto_writeVramPatternsStd+($4641-$4641))
  jsr startVramWriteWithBlockFlag
.ends

makeAppendSection "scene vram write protect: std sprite entry 2","scene extra code"
  startVramWriteWithBlockFlag:
    ; flag write
    inc blockVramWrites.w
    
    .if (currentModuleName == "scene_1002") || (currentModuleName == "scene_2082")
      sta @loCheck.w
      stx @hiCheck.w
    .endif
    
    ; make up work
    jsr boot.jmp_callBios
    bit EX_SETWRT.w
    .if (currentModuleName == "scene_1002") || (currentModuleName == "scene_2082")
        .if (currentModuleName == "scene_1002")
          lda dspOnOffCounter.w
          cmp #$0E
          beq +
          cmp #$14
          beq +
            jmp @done
          +:
              makeSelfModifyingLda "@loCheck",$00
              cmp #$00
              beq +
                jmp @done
              +:
              makeSelfModifyingLda "@hiCheck",$00
      ;         cmp #$10
              cmp #$30
              beq +
                jmp @done
              +:
        .elif (currentModuleName == "scene_2082")
          lda dspOnOffCounter.w
          cmp #$25
          bne @done
            makeSelfModifyingLda "@loCheck",$00
            cmp #$00
            bne @done
            makeSelfModifyingLda "@hiCheck",$00
    ;         cmp #$10
            cmp #$20
            bne @done
        .endif
          ; destroy call
          pla
          pla
          
          ; do the work that would've been done to write the data
          jsr auto_writeVramPatternsStd+($4644-$4641)
                
          ; flag write
          inc blockVramWrites.w
          
          .if (currentModuleName == "scene_1002")
            getFileSize "out/grp/scene1002_patch1.bin","scene1002_patch1_size"
            getFileSize "out/grp/scene1002_patch3.bin","scene1002_patch3_size"
            
            tma #$20
            pha
            tma #$40
            pha
              lda dspOnOffCounter.w
              cmp #$0E
              bne +
                lda #$68+auto_baseDataBlockOffset+(((:grpPatch1Data)-metabank_scene_1002_rsrc1a)*8)+((grpPatch1Data/$2000)&$FF)
                tam #$20
                ina
                tam #$40
                
  ;               lda #<((grpPatch1Data&$1FFF)+$A000)
  ;               sta $29.b
  ;               lda #>((grpPatch1Data&$1FFF)+$A000)
  ;               sta $2A.b
                ldx #<((grpPatch1Data&$1FFF)+$A000)
                lda #>((grpPatch1Data&$1FFF)+$A000)
;                 jsr $42EF
                jsr $432B
                
                lda #<(scene1002_patch1_size/$20)
                sta $10.b
                lda #>(scene1002_patch1_size/$20)
                sta $11.b
                
                bra @grpSetupDone
              +:
                lda #$68+auto_baseDataBlockOffset+(((:grpPatch3Data)-metabank_scene_1002_rsrc2a)*8)+((grpPatch3Data/$2000)&$FF)
                tam #$20
                ina
                tam #$40
                
                ldx #<((grpPatch3Data&$1FFF)+$A000)
                lda #>((grpPatch3Data&$1FFF)+$A000)
;                 jsr $42EF
                jsr $432B
                
                lda #<(scene1002_patch3_size/$20)
                sta $10.b
                lda #>(scene1002_patch3_size/$20)
                sta $11.b
              @grpSetupDone:
              
;               lda #$01
;               sta $2D.b
              
              @outer:
                ; decompress next pattern
                ldy #16
                -:
                  jsr $4341
                  sta $0002.w
                  jsr $4341
                  sta $0003.w
                  dey
                  bne -
                
                lda $10.b
                bne +
                  dec $11.b
                +:
                dec $10.b
                
                lda $10.b
                ora $11.b
                bne @outer
              
              ; tilemap
              lda #<$5C0
              ldx #>$5C0
              jsr boot.jmp_callBios
              bit EX_SETWRT.w
              
              lda dspOnOffCounter.w
              cmp #$0E
              bne +
              @tilemap1:
                
                ldx #<((grpPatch1MapData&$1FFF)+$A000)
                lda #>((grpPatch1MapData&$1FFF)+$A000)
                
                bra @tilemapDone
              +:
              @tilemap3:
                ; tilemap
;                 lda #<$5C0
;                 ldx #>$5C0
;                 jsr boot.jmp_callBios
;                 bit EX_SETWRT.w
                
                ldx #<((grpPatch3MapData&$1FFF)+$A000)
                lda #>((grpPatch3MapData&$1FFF)+$A000)
              @tilemapDone:
              
;               jsr $42EF
              jsr $432B
              
              ldx #5
              -:
                phx
                  ldy #64
                  --:
                    jsr $4341
                    sta $0002.w
                    jsr $4341
                    sta $0003.w
                    dey
                    bne --
                plx
                dex
                bne -
              
;               jsr $A000+(loadGrpPatch1_tiles&$1FFF)
            pla
            tam #$40
            pla
            tam #$20
          .elif (currentModuleName == "scene_2082")
            tma #$20
            pha
            tma #$40
            pha
              lda #$68+auto_baseDataBlockOffset+(((:loadGrpPatch1_tiles)-metabank_scene_2082_rsrc1a)*8)+((loadGrpPatch1_tiles/$2000)&$FF)
              tam #$20
              ina
              tam #$40
              
              jsr $A000+(loadGrpPatch1_tiles&$1FFF)
            pla
            tam #$40
            pla
            tam #$20
          .endif
          
          stz blockVramWrites.w
          
      @done:
      rts
    .else
      ; resume normal logic
      rts
    .endif
.ends

;=====
; exit 1
;=====

makeOverwriteSection "scene vram write protect: std sprite exit 1 1",\
    auto_sceneMainBank,(auto_writeVramPatternsStd+($46D1-$4641))
  jmp doNewWriteVramPatternsStd_exit1
.ends

makeAppendSection "scene vram write protect: std sprite exit 1 2","scene extra code"
  doNewWriteVramPatternsStd_exit1:
    ; unflag write
    stz blockVramWrites.w
    ; make up work
    jmp auto_unk_vramWriteEnd1
.ends

;=====
; exit 2
;=====

makeOverwriteSection "scene vram write protect: std sprite exit 2 1",\
    auto_sceneMainBank,(auto_writeVramPatternsStd+($46D7-$4641))
  jmp doNewWriteVramPatternsStd_exit2
.ends

makeAppendSection "scene vram write protect: std sprite exit 2 2","scene extra code"
  doNewWriteVramPatternsStd_exit2:
    ; unflag write
    stz blockVramWrites.w
    ; make up work
    jmp auto_unk_vramWriteEnd2
.ends

;=====
; exit 3
;=====

; makeOverwriteSection "scene vram write protect: std sprite exit 3 1",\
;     auto_sceneMainBank,(auto_writeVramPatternsStd+($464B-$4641))
;   jmp doNewWriteVramPatternsStd_exit2
; .ends
; 
; makeAppendSection "scene vram write protect: std sprite exit 3 2","scene extra code"
;   doNewWriteVramPatternsStd_exit2:
;     jsr auto_writeVramPatternData
;     ; unflag write
;     stz blockVramWrites.w
;     rts
; .ends

;============================
; doFullVramClear
;============================

;=====
; entry
;=====

makeOverwriteSection "scene vram write protect: doFullVramClear entry 1",\
    auto_sceneMainBank,(auto_doFullVramClear+($47C8-$47BE))
  jsr startVramWriteWithBlockFlag
.ends

;=====
; exit
;=====

makeOverwriteSection "scene vram write protect: doFullVramClear exit 1",\
    auto_sceneMainBank,(auto_doFullVramClear+($47DC-$47BE))
  jmp doNewDoFullVramClear_exit
.ends

makeAppendSection "scene vram write protect: doFullVramClear exit 2","scene extra code"
  doNewDoFullVramClear_exit:
    ; make up work
;     dec $14.b
    ora $10.b
    beq doNewWriteVramPatternsStd@done
      ; resume normal logic
      jmp auto_doFullVramClear+($47D0-$47BE)
;     +:
;     
;     ; unflag write
;     stz blockVramWrites.w
;     rts
.ends

;============================
; tilemap write 1
;============================

;=====
; entry
;=====

.if (currentModuleName == "scene_1B82")
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite1 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite1+($4828-$47F7))
    jsr doScene1B82TilemapVramWrite1Entry
  .ends

  makeAppendSection "scene vram write protect: tilemap_vramWrite1 entry 2","scene extra code"
    doScene1B82TilemapVramWrite1Entry:
      ; if we are specifically writing the tilemap of the special transition
      ; scene, idle one frame here to allow the hack routine to do its transfer
      ; while vram writes are not blocked.
      ; FIXME: that probably throws off scene timing by a frame?
      ; should fix itself since this scene uses adpcm audio.
      pha
        lda dspOnOffCounter.w
        cmp #$3E
        bne +
          ; waitFrame
          jsr $4155
          jsr $4155
        +:
      pla
      
      ; start write as normal
      jmp startVramWriteWithBlockFlag
  .ends
.elif (currentModuleName == "scene_2202")
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite1 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite1+($4828-$47F7))
    jsr doScene2202TilemapVramWrite1Entry
  .ends

  makeAppendSection "scene vram write protect: tilemap_vramWrite1 entry 2","scene extra code"
    doScene2202TilemapVramWrite1Entry:
      ; start write as normal
      jsr startVramWriteWithBlockFlag
      
      lda dspOnOffCounter.w
      ; all atolshan+tamrin shots except 2, the only one which actually uses the
      ; lower half of the tilemap
      cmp #$1A
      beq @atolTam
      cmp #$16
      beq @atolTam
;       cmp #$06
;       beq @atolTam
      cmp #$02
      bne +
      @atolTam:
        lda #$40-$20
        sta $14.b
      +:
      rts
  .ends
.elif (currentModuleName == "scene_2382")
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite1 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite1+($4828-$47F7))
    jsr doScene2382TilemapVramWrite1Entry
  .ends

  makeAppendSection "scene vram write protect: tilemap_vramWrite1 entry 2","scene extra code"
    doScene2382TilemapVramWrite1Entry:
      ; start write as normal
      jsr startVramWriteWithBlockFlag
      
      lda dspOnOffCounter.w
      ; dragon horiz scene 3
      cmp #$0A
      bne +
        lda #$20-4
        sta $14.b
      +:
      rts
  .ends
.else
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite1 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite1+($4828-$47F7))
    jsr startVramWriteWithBlockFlag
  .ends
.endif

;=====
; exit
;=====

makeOverwriteSection "scene vram write protect: tilemap_vramWrite1 exit 1",\
    auto_sceneMainBank,(auto_tilemap_vramWrite1+($4877-$47F7))
  jmp doNewTilemapVramWrite1_exit
.ends

makeAppendSection "scene vram write protect: tilemap_vramWrite1 exit 2","scene extra code"
  doNewTilemapVramWrite1_exit:
    ; make up work
    dec $14.b
    beq doNewWriteVramPatternsStd@done
      ; resume normal logic
      jmp auto_tilemap_vramWrite1+($483F-$47F7)
;     +:
;     
;     ; unflag write
;     stz blockVramWrites.w
;     rts
.ends

;============================
; tilemap_vramWrite2
;============================

;=====
; entry
;=====

.if (currentModuleName == "scene_1002")
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite2 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite2+($494C-$491D))
    jsr doScene1002TilemapVramWrite2Entry
  .ends

  makeAppendSection "scene vram write protect: tilemap_vramWrite2 entry 2","scene extra code"
    doScene1002TilemapVramWrite2Entry:
      ; start write as normal
      jsr startVramWriteWithBlockFlag
      
      ; if we are specifically writing the tilemap of patch scene 1,
      ; reduce the height of the tilemap by 5 rows
      lda dspOnOffCounter.w
      cmp #$0E
      beq @alter
      ; any tilemap of patch scene 3 gets reduced
      cmp #$14
      beq @alter
      cmp #$15
      bne +
      @alter:
;       lda $14.b
;       cmp #$40
;       bne +
        lda #$1C-5
        sta $14.b
      +:
      ; if we are specifically writing the tilemap of patch scene 3,
      ; reduce the height of the tilemap by 5 rows
;       lda dspOnOffCounter.w
;       cmp #$0E
;       bne +
; ;       lda $14.b
; ;       cmp #$40
; ;       bne +
;         lda #$20-5
;         sta $14.b
;       +:
      rts
  .ends
.elif (currentModuleName == "scene_1382")
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite2 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite2+($48C1-$4892))
    jsr doScene1382TilemapVramWrite2Entry
  .ends

  makeAppendSection "scene vram write protect: tilemap_vramWrite2 entry 2","scene extra code"
    doScene1382TilemapVramWrite2Entry:
      ; start write as normal
      jsr startVramWriteWithBlockFlag
      
      ; if we are specifically writing the tilemap of the title screen,
      ; HACK: rewrite the retrieval routines to our custom ones
      lda $13.b
      cmp #$02
      bne +
        lda #<fetchNextTitleTilemapByte
        sta auto_tilemap_vramWrite2+($48E3-$4892)
        sta auto_tilemap_vramWrite2+($48EF-$4892)
        lda #>fetchNextTitleTilemapByte
        sta auto_tilemap_vramWrite2+($48E4-$4892)
        sta auto_tilemap_vramWrite2+($48F0-$4892)
        
        ; patch out decompression step
        
        ; BIT #$XX
        lda #$89
        sta auto_tilemap_vramWrite2+($48E6-$4892)+0
        sta auto_tilemap_vramWrite2+($48E6-$4892)+2
        sta auto_tilemap_vramWrite2+($48F2-$4892)+0
        sta auto_tilemap_vramWrite2+($48F2-$4892)+2
        ; no palette set
        sta auto_tilemap_vramWrite2+($48F7-$4892).w
        
;         bra @done
;         rts
        pla
        pla
        jmp $48E2
      +:
      
      ; otherwise, use default
      lda #<auto_tilemap_vramWrite2_getNextByteRoutine
;       sta (auto_tilemap_vramWrite2+($48A2-$4892))
;       sta (auto_tilemap_vramWrite2+($48AB-$4892))
      sta auto_tilemap_vramWrite2+($48E3-$4892)
      sta auto_tilemap_vramWrite2+($48EF-$4892)
      lda #>auto_tilemap_vramWrite2_getNextByteRoutine
      sta auto_tilemap_vramWrite2+($48E4-$4892)
      sta auto_tilemap_vramWrite2+($48F0-$4892)
      
      ; restore defaults
      lda #$65
      sta auto_tilemap_vramWrite2+($48E6-$4892)+0
      sta auto_tilemap_vramWrite2+($48F2-$4892)+0
      lda #$85
      sta auto_tilemap_vramWrite2+($48E6-$4892)+2
      sta auto_tilemap_vramWrite2+($48F2-$4892)+2
      lda #$69
      sta auto_tilemap_vramWrite2+($48F7-$4892).w
        
      @done:
      rts
  .ends
.elif (currentModuleName == "scene_1A02")
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite2 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite2+($494C-$491D))
    jsr doScene1A02TilemapVramWrite2Entry
  .ends

  makeAppendSection "scene vram write protect: tilemap_vramWrite2 entry 2","scene extra code"
    doScene1A02TilemapVramWrite2Entry:
      ; start write as normal
      jsr startVramWriteWithBlockFlag
      
      ; if we are specifically writing the tilemap of the tamrin/hothro
      ; scene, reduce the height of the tilemap by 4 rows.
      ; F00-1000, the area where that data would normally go, is
      ; used for an alternate SAT in this one scene, because the
      ; normal location is filled with tile data.
      lda dspOnOffCounter.w
      cmp #$26
      bne +
      lda $14.b
      cmp #$40
      bne +
        lda #$40-4
        sta $14.b
      +:
      rts
  .ends
.elif (currentModuleName == "scene_2082")
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite2 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite2+($48C1-$4892))
    jsr doScene2082TilemapVramWrite2Entry
  .ends

  makeAppendSection "scene vram write protect: tilemap_vramWrite2 entry 2","scene extra code"
    doScene2082TilemapVramWrite2Entry:
      ; start write as normal
      jsr startVramWriteWithBlockFlag
      
      ; if we are specifically writing the tilemap of the haslam turn
      ; scene, reduce the height of the tilemap by $24 rows so part of
      ; the bat area can be reserved for subtitle graphics.
      ; the omitted area is manually transferred in the subtitle script
      ; when it's needed.
      lda dspOnOffCounter.w
      cmp #$30
      bne +
      lda $14.b
      cmp #$40
      bne +
        lda #$40-$24
        sta $14.b
        bra @done
      +:
      
      ; atolshan+vendidad 2
      lda dspOnOffCounter.w
      cmp #$3F
      bne +
      lda $14.b
      cmp #$40
      bne +
        lda #$40-4
        sta $14.b
        bra @done
      +:
        
      @done:
      rts
  .ends
.else
  makeOverwriteSection "scene vram write protect: tilemap_vramWrite2 entry 1",\
      auto_sceneMainBank,(auto_tilemap_vramWrite2+($494C-$491D))
    jsr startVramWriteWithBlockFlag
  .ends
.endif

;=====
; exit
;=====

makeOverwriteSection "scene vram write protect: tilemap_vramWrite2 exit 1",\
    auto_sceneMainBank,(auto_tilemap_vramWrite2+($499B-$491D))
  jmp doNewWriteVramPatternsStd
.ends

makeAppendSection "scene vram write protect: tilemap_vramWrite2 exit 2","scene extra code"
  doNewWriteVramPatternsStd:
    ; make up work
    dec $14.b
    beq +
      ; resume normal logic
      jmp auto_tilemap_vramWrite2+($4963-$491D)
    +:
    
    @done:
    ; unflag write
    stz blockVramWrites.w
    rts
.ends
  
;==============================================================================
; external routine call edits
;==============================================================================

;============================
; sceneOp_callRoutineWithXYA
;============================

.macro cmpForRoutine_callRoutineWithXYA ARGS target,jump
  lda auto_sceneOp_callRoutineWithXYA+($5872-$585D).w
  cmp #<target
  bne jump
  lda auto_sceneOp_callRoutineWithXYA+($5873-$585D).w
  cmp #>target
  bne jump
.endm

makeOverwriteSection "subtitle sceneOp_callRoutineWithXYA extra 1",\
    auto_sceneMainBank,(auto_sceneOp_callRoutineWithXYA+($586E-$585D))
  jmp doCallRoutineWithXYAExtra
.ends

makeAppendSection "subtitle sceneOp_callRoutineWithXYA extra 2","scene extra code"
  doCallRoutineWithXYAExtra:
    ; make up work
    lda (auto_zp_sceneScriptSrc.b),Y
    ply
    ; call the remainder of the original routine, which simply calls whatever
    ; target routine was already set up
    jsr auto_sceneOp_callRoutineWithXYA+($5871-$585D)
    
    ; check for certain routines that we care about
    
    ; $3B18 = CD_PLAY
;     lda auto_sceneOp_callRoutineWithXYA+($5872-$585D).w
;     cmp #$18
;     bne +
;     lda auto_sceneOp_callRoutineWithXYA+($5873-$585D).w
;     cmp #$3B
;     bne +
    cmpForRoutine_callRoutineWithXYA $3B18,@notCdPlay
      ; cd track started, so increment sync counter
;       inc syncVar.w
;       bra @done
      jsr incrementSyncVarCounterExt
      bra @done
    @notCdPlay:
    
    .ifdef auto_sceneHasDataBlockLoading
;       .print "data block scene: ",currentModuleName,"\n"
      cmpForRoutine_callRoutineWithXYA auto_loadDataBlock,@notDataBlockLoad
        jsr incrementSyncVarCounterExt
        bra @done
      @notDataBlockLoad:
    .endif
    
    @done:
    ; make up work (return number of bytes to advance script)
    lda #$05
    rts
  
  incrementSyncVarCounterExt:
    sei
      nop
      inc syncVar.w
      
      lda syncFrameCounter+0.w
      sta syncFrameCounterAtLastVarSync+0.w
      lda syncFrameCounter+1.w
      sta syncFrameCounterAtLastVarSync+1.w
    
      ; we actually want this value plus one, since we know that
      ; syncFrameCounter will be incremented at the next sync period
      ; and that incremented value is what the scripts check against
      inc syncFrameCounterAtLastVarSync+0.w
      bne +
        inc syncFrameCounterAtLastVarSync+1.w
      +:
    cli
    rts
.ends

;============================
; sceneOp_callBiosNoParams
;============================

.macro cmpForRoutine_callBiosNoParams ARGS target,jump
  lda auto_sceneOp_callBiosNoParams+($5883-$5877).w
  cmp #<target
  bne jump
  lda auto_sceneOp_callBiosNoParams+($5884-$5877).w
  cmp #>target
  bne jump
.endm

makeOverwriteSection "subtitle sceneOp_callBiosNoParams extra 1",\
    auto_sceneMainBank,(auto_sceneOp_callBiosNoParams+($587C-$5877))
  jmp doCallBiosNoParams
.ends

makeAppendSection "subtitle sceneOp_callBiosNoParams extra 2","scene extra code"
  doCallBiosNoParams:
    ; make up work
    sta auto_sceneOp_callBiosNoParams+($5884-$5877).w
    
    ; check for certain routines that we care about
    cmpForRoutine_callBiosNoParams EX_DSPOFF,@notDspOff
    @dspOff:
      inc dspOnOffCounter.w
      
      ; if our line interrupts are on, force palette blackout
;       lda newRcrOn.w
;       bne @doPaletteBlackout
      
      makeSelfModifyingLda "@doPalBlackoutForDspOff",$00
      beq @notDspOff
      
      @doPaletteBlackout:
      ; flag palette blackout for next vsync
      lda #$81
      sta paletteBlackoutFlags.w
      
      ; HACK: shut off built-in interrupts (otherwise they'll
      ; keep changing palettes, etc., during the blackout)
      .ifdef auto_sceneHasLineInterrupts
;         rmb6 $2E.b
        ; call the actual routine here so that any hacks we've done
        ; to it (e.g. to ensure continuity of interrupt effects) will be applied
        jsr auto_turnLineInterruptsOff
      .endif
      
      ; inhibit sprite refresh (to allow switching to custom sprite
      ; tables during blackout period, even if graphics are being loaded)
;       lda #$FF
      makeSelfModifyingLda "@inhibitSpriteRefreshDuringBlackout",$FF
;       beq +
        ; no sprite clear (prevents sat pos from being reset)
  ;       sta auto_sceneMainLoop+($4062-$4061).w
        ; no sprite transfer
        sta auto_sceneMainLoop+($406F-$4061).w
;       +:
      
      ; TODO: wait for vsync now?
      ; otherwise game might start loading graphics or something
      ; before the screen has been blanked
      
      ; skip the DSPOFF call
      bra @callDone
    @notDspOff:
    
    ; at least one scene uses EX_BGON to turn on bg while leaving sprites off.
    ; that's not gonna cut it.
    .if (currentModuleName == "scene_1882") || (currentModuleName == "scene_1A02") || (currentModuleName == "scene_2082") || (currentModuleName == "scene_2202")
;       lda auto_sceneOp_callBiosNoParams+($5883-$5877).w
;       cmp #<EX_BGON
;       bne +
;       lda auto_sceneOp_callBiosNoParams+($5884-$5877).w
;       cmp #>EX_BGON
;       beq @dspOn
;       +:
      cmpForRoutine_callBiosNoParams EX_BGON,@notBgOn
        ; do the call, turning on bg
;         jsr auto_sceneOp_callBiosNoParams+($587F-$5877)
        ; put the game in the expected configuration (sprites off,
        ; bg on). line interrupts are used to activate sprites
        ; where the subtitles need to be displayed in the scene
        ; where this occurs.
        smb7 CRL_M.b
        rmb6 CRL_M.b
        ; un-blackout
        bra @dspOn
      @notBgOn:
    .elif (currentModuleName == "scene_1D02")
      cmpForRoutine_callBiosNoParams EX_BGON,@notBgOn
        ; sprites and bg remain on.
        ; we're handling this by other means.
        smb7 CRL_M.b
        smb6 CRL_M.b
        ; un-blackout
        bra @dspOn
      @notBgOn:
    .endif
    
    cmpForRoutine_callBiosNoParams EX_DSPON,@notDspOn
    @dspOn:
      inc dspOnOffCounter.w
      
      ; if new line interrupt effect is on, set up immediate minimal
      ; crop effect
;       lda newRcrOn.w
;       beq +
;         .if currentModuleName == "scene_1182"
;           jsr doInterruptsOffCheck
;         .else
;           jsr setUpMinimalLineCrop
;         .endif
;       +:
      
;       lda newRcrOn.w
;       beq +
;         lda #$01
;         sta newSyncLogic@paletteUnblackoutDelayCounter_op+1.w
;       +:
      
      ; flag palette un-blackout for next vsync
;       lda #$80
;       sta paletteBlackoutFlags.w
;       bra @done
      ; TODO?
      lda paletteBlackoutFlags.w
      lsr
      bcc @notDspOn
        ; end blackout
;         stz paletteBlackoutFlags.w
        ; delay un-blackout for a frame.
        ; this should only be needed in cases where our rcr handler is
        ; active, but this should put the timing closer to what it would be
        ; without the fake blackout (for all the difference one frame makes).
        ; 
        ; the crop effect turns on bg/sprites at the end of the screen,
        ; meaning that burst mode isn't active as it normally would be,
        ; and the DSPON will therefore begin showing the screen immediately
        ; rather than on the subsequent frame.
        ; since SATB is only updated at the end of the frame, this means
        ; sprites won't be shown for the first frame after the blackout ends.
        ; the extra frame of blackout covers for this.
        .if (currentModuleName == "scene_1702")
          ; HACK: ...next two frames...
;           lda #$02
          lda #$01
        .else
          lda #$01
        .endif
        sta newSyncLogic@paletteUnblackoutDelayCounter_op+1.w
        ; enable sprite refresh
        ; TODO: is this good enough? does game ever set this flag across
        ; a screen transition and expect it to retain its value?
        ; if not, we'll need to have a separate flag for scripts to set
        ; manually when they need to use custom sprite tables.
;         stz auto_sceneMainLoop+($4062-$4061).w
;         stz auto_sceneMainLoop+($406F-$4061).w
        ; well, i don't know if the original game does it, but it turns out
        ; WE need to do it
;         lda @inhibitSpriteRefreshDuringBlackout.w
        makeSelfModifyingLda "@uninhibitSpriteRefreshAfterBlackout",$FF
        beq +
          stz auto_sceneMainLoop+($406F-$4061).w
        +:
        
        ; HACK: because of the way we've modified things, the sprite buffer
        ; is dirty when this scene starts, and we can't easily clear it out
        ; or use an alternate location.
        ; just don't turn on sprites in this case (we don't need them
        ; across the transition).
        .if (currentModuleName == "scene_2082")
          lda dspOnOffCounter.w
          cmp #$32
          bne +
            smb7 CRL_M.b
            rmb6 CRL_M.b
            bra @activationDone
          +:
        .endif
        
        ; in scenes which turn off only bg or sprites instead of both, ensure
        ; both are reactivated at this point
        .if (currentModuleName == "scene_1882") || (currentModuleName == "scene_1A02") || (currentModuleName == "scene_1D02") || (currentModuleName == "scene_2082") || (currentModuleName == "scene_2202")
          smb7 CRL_M.b
          
          .if (currentModuleName == "scene_1D02")
          makeSelfModifyingBra "@scene1D02DspOnSpriteOnSkip",$00
          .elif (currentModuleName == "scene_1882")
          makeSelfModifyingBra "@scene1882DspOnSpriteOnSkip",$00
          .endif
          
          smb6 CRL_M.b
          
          .if (currentModuleName == "scene_1D02")
          @scene1D02DspOnSpriteOnSkip_endPos:
          .elif (currentModuleName == "scene_1882")
          @scene1882DspOnSpriteOnSkip_endPos:
          .endif
        .endif
        
        @activationDone:
        
        ; HACK:
        ; this scene at one point turns on the screen with DSPON, then immediately
        ; begins loading a new block from disc, temporarily abandoning the main
        ; loop and therefore never sending the palettes to the screen after
        ; the blackout ends.
        ; force an immediate refresh in this specific instance.
        .if (currentModuleName == "scene_1A02")
          lda dspOnOffCounter.w
          cmp #$15
          bne +
            lda #$02
            sta COLOR_CMD.w
          +:
        .endif
        
        bra @callDone
    @notDspOn:
    
    @doCall:
    ; call the remainder of the original routine, which simply calls whatever
    ; target routine was already set up
    jsr auto_sceneOp_callBiosNoParams+($587F-$5877)
    @callDone:
    
    @done:
    ; make up work (return number of bytes to advance script)
    lda #$02
    rts
  
  dspOnOffCounter:
    .db $00
.ends

;============================
; setUpColorCmdIfPalUpdateNeeded
;============================

makeOverwriteSection "subtitle setUpColorCmdIfPalUpdateNeeded extra 1",\
    auto_sceneMainBank,(auto_setUpColorCmdIfPalUpdateNeeded+($4E5D-$4E5D))
  jmp doExtraColorCmdCheck
.ends

makeAppendSection "subtitle setUpColorCmdIfPalUpdateNeeded extra 2","scene extra code"
  doExtraColorCmdCheck:
    ; if blackout on, do not transfer anything.
    ; work will be delayed until next non-blackout vsync.
    ; (also means screen will take a frame longer to appear)
    lda paletteBlackoutFlags.w
    lsr
    bcc @normal
      rts
    @normal:
    ; make up work
    lda auto_paletteUpdatedFlag.w
    jmp auto_setUpColorCmdIfPalUpdateNeeded+($4E60-$4E5D)
.ends
  
;==============================================================================
; END OF COPY SECTION
;==============================================================================

;============================
; copy extra code section
; to dst at init
;============================

makeOverwriteSection "scene new init code 1",\
    auto_sceneInitBank,(auto_sceneInitRoutine1+($8000-$8000)),5
  jsr setUpExtraCodeSection
  nop
  nop
.ends

makeFreeSection "scene new init code 2",auto_sceneInitBank
; .section "scene new init code 2" BANK auto_sceneInitBank FREE PRIORITY -1
  setUpExtraCodeSection:
    ; interrupts are disabled when this runs, so TII is safe.
    ; size MUST be filled in by external postprocessing code because wla-dx
    ; is pathetic.
;     tii extraCodeSection_copySrc,extraCodeSection_start,extraCodeSection_copySrc_end-extraCodeSection_copySrc
    @tiiOp:
    tii extraCodeSection_copySrc,extraCodeSection_start,$0000
    
    ; make up work
    lda #$00
    sta SAT_ADR.w
    rts
  
  ; contains the data to be copied to the extra area in bank $87.
  ; this is supposed to be the code found between extraCodeSection_start
  ; and extraCodeSection_end; however, due to wla-dx's many limitations, which
  ; have grown more and more frustrating to me over the course of this project,
  ; there is no hope whatsoever of simply assembling the code as though it were
  ; to be run at a different location (a task, i might note, that armips can
  ; handle with no trouble).
  ; running multiple passes of the assembler would work, but that's extremely
  ; slow, clumsy, and error-prone.
  ; so i've opted to take what seems to be the least bad of the available
  ; options and use the symbol file to retrieve the location of the base code
  ; and this segment, manually copying the assembled code here after running
  ; the assembler. thus, this will "magically" become what we need it to be.
  extraCodeSection_copySrc:
    ; doesn't work in wla-dx
;     .rept (extraCodeSection_end-extraCodeSection_start)
    .rept $1800
      .db $00
    .endr
  extraCodeSection_copySrc_end:
.ends

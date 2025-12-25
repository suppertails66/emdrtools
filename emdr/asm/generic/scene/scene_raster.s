;============================
; add new crop effect to rolling line bg effect
;============================

; makeOverwriteSection "rolling line interrupt 1",auto_sceneMainBank,$45D2
makeOverwriteSection "rolling line interrupt 1",auto_sceneMainBank,auto_rollingLineIntHandler+($45D2-$45AD)
  jmp doRollingLineInterruptHijackCheck
.ends

makeFreeSection "rolling line interrupt 2",auto_sceneMainBank
  doRollingLineInterruptHijackCheck:
    ; make up work: check for end of line target array
    cmp #$FF
    bne +
      ; if at end of array and new crop on, activate our effect.
      ; otherwise, we're done here.
      lda newRcrOn.w
      bne @activateNewRcr
;       jmp $45A2
      jmp auto_rollingLineIntHandler_terminatorBranchTarget
    +:
    
    ; check if we're far enough down the screen to safely switch to our own
    ; interrupt handler
    cmp #newRcrPicEndLine-3
    bcc +
    ; check if our line interrupt is enabled
    lda newRcrOn.w
    beq +
    @activateNewRcr:
      ; HACK: for speed and simplicity, instead of calling setUpNextFrameLineInt,
      ; manually set up an interrupt for "normal" mode. we shouldn't need
      ; to use the open/close animations here.
      jsr setUpMinimalLineCrop
      ; flag that we've hijacked the line interrupt so we can un-hijack it
      ; when we're done
      lda #<doNewRcrHandler
;       sta $459E.w
      sta auto_lineInterruptHandler+($459E-$458C).w
      lda #>doNewRcrHandler
;      sta $459F.w
      sta auto_lineInterruptHandler+($459F-$458C).w
      inc rcrStateHandler_waitingForFrameEnd@rollingLineHijacked.w
;      jmp $45A4
      jmp auto_lineInterruptHandler+($45A4-$458C).w
    +:
    
    ; make up work
    lda $2CDF.w,X
;     jmp $45D6
    jmp auto_rollingLineIntHandler+($45D6-$45AD)
.ends

;============================
; if game disables its own line interrupts, immediately transition to
; our new handler to ensure continuous display
;============================

makeOverwriteSection "interrupts off transition 1",auto_sceneMainBank,auto_turnLineInterruptsOff+($4620-$4620)
  jmp doInterruptsOffCheck
.ends

makeFreeSection "interrupts off transition 2",auto_sceneMainBank
  doInterruptsOffCheck:
    ; make up work
    rmb6 $2E.b
    
    ; if our interrupts are on, install custom handler
    ; (script is responsible for turning it off afterward)
    lda newRcrOn.w
    beq +
      ; HACK(?)
      ; ensure that newRcrState is correctly set up for the frame
;      jsr setUpNextFrameLineInt
      ; ...oh wait, that routine isn't in the main bank.
      ; well, HACK: manually do the same bare minimum init as for the rolling line
      ; hijack
      jsr setUpMinimalLineCrop
      
      ; this code should always run immediately after a call to EX_RCROFF,
      ; meaning we don't need to disable interrupts here
;       sei
        lda #<doNewRcrHandler
        sta auto_lineInterruptHandlerPtr+0.w
        lda #>doNewRcrHandler
        sta auto_lineInterruptHandlerPtr+1.w
;       cli
      ; ...but of course, that means we need to turn interrupts on here if we
      ; want them to actually continue to trigger
      ; FIXME: and of course we could hypothetically have missed an interrupt
      ; during the time it took to set this up, so to be safe we'd need to
      ; remove the interrupt disable if our rcr is on.
      ; chances are we can get away with it, though.
      lda CRL_M.b
      ora #$04
      sta CRL_M.b
      st0 #vdp_reg_cr
      sta vdp_dataLo.w
    +:
    
    rts
.ends

;============================
; if game enables its own line interrupts, un-hijack the handler
;============================

makeOverwriteSection "interrupts on transition 1",auto_sceneMainBank,auto_turnLineInterruptsOn+($461D-$461D)
  jmp doInterruptsOnCheck
.ends

makeFreeSection "interrupts on transition 2",auto_sceneMainBank
  doInterruptsOnCheck:
    bbs6 $2E,+
      ; HACK: if transitioning from interrupts off to on, and new effect is
      ; enabled, delay uninstall until next vsync, so that any effects
      ; which we set up for this frame still happen correctly
      lda newRcrOn.w
      beq +
;         jsr setUpMinimalLineCrop
        ; do this at the end of the frame, so that whatever is supposed to
        ; happen on the current frame will finish first
        inc doSubtitleScriptUpdate_sub@lineInterruptUninstallScheduled.w
        smb6 $2E.b
        rts
    +:
    ; make up work
    smb6 $2E.b
    
    ; if our interrupts are on, uninstall custom handler
    ; FIXME: any risk of visual glitches if this executes at a bad time
    ; (e.g. between scheduled line interrupts?)
    lda newRcrOn.w
    beq +
      sei
;         bsr restoreOriginalRollingLineHandler
        lda #<auto_lineInterruptHandler
        sta auto_lineInterruptHandlerPtr+0.w
        lda #>auto_lineInterruptHandler
        sta auto_lineInterruptHandlerPtr+1.w
      cli
    +:
    
    rts
  
  ; called via scene-specific IF in scene_std
  restoreOriginalRollingLineHandler:
    ; restore original handler
;     lda #$AD
    lda #<auto_rollingLineIntHandler
;     sta $459E.w
    sta auto_lineInterruptHandler+($459E-$458C).w
;     lda #$45
    lda #>auto_rollingLineIntHandler
;     sta $459F.w
    sta auto_lineInterruptHandler+($459F-$458C).w
    rts
.ends

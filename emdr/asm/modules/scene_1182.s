;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1182"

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

unbackgroundMetabank "scene_1182_rsrc1d", $5000, $9FFF
; have to do this so emdr_patch can compute the correct updated size for the
; block. we don't want to unbackground this range because we can't actually use
; it (only banks 6A-86 are available).
fillWithFF metabank_scene_1182_rsrc1d,$A000,$FFFF

; makeFreeSection "scene_1182_rsrc1c test",metabank_scene_1182_rsrc1c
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

.include "generic/scene/scene_raster.s" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; scene-specific modifications
;==============================================================================

;============================
; load new graphics where needed
;============================

makeOverwriteSection "big logo load 1",auto_sceneMainBank,auto_writeVramPatternsStd+($4647-$4641)
  jmp doLogoLoadCheck
.ends

makeFreeSection "big logo load 2",auto_sceneMainBank
  doLogoLoadCheck:
    lda dspOnOffCounter.w
    cmp #$0D
    bne @notBigLogo
    lda $29.b
    cmp #$6C
    bne @notBigLogo
    lda $2A.b
    cmp #$98
    bne @notBigLogo
    @bigLogo:
      ; set new data src
      lda #<((bigLogoSprites&$1FFF)+$8000)
      sta $29.b
      lda #>((bigLogoSprites&$1FFF)+$8000)
      sta $2A.b
      ; set src banks
      lda #$68+auto_baseDataBlockOffset+((((((:bigLogoSprites)-metabank_scene_1182_rsrc1a)*$10000)+bigLogoSprites)/$2000)&$FF)
      tam #$10
      ina
      tam #$20
      ina
      tam #$40
      bra @done
    @notBigLogo:
    
;     lda dspOnOffCounter.w
;     cmp #$0D
;     bne @notBigLogo
    tma #$10
    cmp #$84
    bne @notSmallLogo
    lda $29.b
    cmp #$D4
    bne @notSmallLogo
    lda $2A.b
    cmp #$88
    bne @notSmallLogo
    @smallLogo:
      ; set new data src
      lda #<((smallLogoSprites&$1FFF)+$8000)
      sta $29.b
      lda #>((smallLogoSprites&$1FFF)+$8000)
      sta $2A.b
      ; set src banks
      lda #$68+auto_baseDataBlockOffset+((((((:smallLogoSprites)-metabank_scene_1182_rsrc1a)*$10000)+smallLogoSprites)/$2000)&$FF)
      tam #$10
      ina
      tam #$20
      ina
      tam #$40
    @notSmallLogo:
    
    @done:
    ; make up work
    lda $12.b
    bne +
      jmp auto_writeVramPatternsStd+($464B-$4641)
    +:
    jmp auto_writeVramPatternsStd+($464E-$4641)
.ends

makeSemiSuperfreeSection "big logo load 3",metabank_scene_1182_rsrc1a,metabank_scene_1182_rsrc1d
  bigLogoSprites:
    .incbin "out/rsrc/title_intro_cmp.bin"
  smallLogoSprites:
    .incbin "out/rsrc/title_intro_small_cmp.bin"
.ends

; ;============================
; ; add new crop effect to rolling line bg effect
; ;============================
; 
; ; makeOverwriteSection "rolling line interrupt 1",auto_sceneMainBank,$45D2
; makeOverwriteSection "rolling line interrupt 1",auto_sceneMainBank,auto_rollingLineIntHandler+($45D2-$45AD)
;   jmp doRollingLineInterruptHijackCheck
; .ends
; 
; makeFreeSection "rolling line interrupt 2",auto_sceneMainBank
;   doRollingLineInterruptHijackCheck:
;     ; make up work: check for end of line target array
;     cmp #$FF
;     bne +
;       ; if at end of array and new crop on, activate our effect.
;       ; otherwise, we're done here.
;       lda newRcrOn.w
;       bne @activateNewRcr
; ;       jmp $45A2
;       jmp auto_rollingLineIntHandler_terminatorBranchTarget
;     +:
;     
;     ; check if we're far enough down the screen to safely switch to our own
;     ; interrupt handler
;     cmp #newRcrPicEndLine-3
;     bcc +
;     ; check if our line interrupt is enabled
;     lda newRcrOn.w
;     beq +
;     @activateNewRcr:
;       ; HACK: for speed and simplicity, instead of calling setUpNextFrameLineInt,
;       ; manually set up an interrupt for "normal" mode. we shouldn't need
;       ; to use the open/close animations here.
;       jsr setUpMinimalLineCrop
;       ; flag that we've hijacked the line interrupt so we can un-hijack it
;       ; when we're done
;       lda #<doNewRcrHandler
; ;       sta $459E.w
;       sta auto_lineInterruptHandler+($459E-$458C).w
;       lda #>doNewRcrHandler
; ;      sta $459F.w
;       sta auto_lineInterruptHandler+($459F-$458C).w
;       inc rcrStateHandler_waitingForFrameEnd@rollingLineHijacked.w
; ;      jmp $45A4
;       jmp auto_lineInterruptHandler+($45A4-$458C).w
;     +:
;     
;     ; make up work
;     lda $2CDF.w,X
; ;     jmp $45D6
;     jmp auto_rollingLineIntHandler+($45D6-$45AD)
; .ends
; 
; ;============================
; ; if game disables its own line interrupts, immediately transition to
; ; our new handler to ensure continuous display
; ;============================
; 
; makeOverwriteSection "interrupts off transition 1",auto_sceneMainBank,auto_turnLineInterruptsOff+($4620-$4620)
;   jmp doInterruptsOffCheck
; .ends
; 
; makeFreeSection "interrupts off transition 2",auto_sceneMainBank
;   doInterruptsOffCheck:
;     ; make up work
;     rmb6 $2E.b
;     
;     ; if our interrupts are on, install custom handler
;     ; (script is responsible for turning it off afterward)
;     lda newRcrOn.w
;     beq +
;       ; HACK(?)
;       ; ensure that newRcrState is correctly set up for the frame
; ;      jsr setUpNextFrameLineInt
;       ; ...oh wait, that routine isn't in the main bank.
;       ; well, HACK: manually do the same bare minimum init as for the rolling line
;       ; hijack
;       jsr setUpMinimalLineCrop
;       
;       ; this code should always run immediately after a call to EX_RCROFF,
;       ; meaning we don't need to disable interrupts here
; ;       sei
;         lda #<doNewRcrHandler
;         sta auto_lineInterruptHandlerPtr+0.w
;         lda #>doNewRcrHandler
;         sta auto_lineInterruptHandlerPtr+1.w
; ;       cli
;       ; ...but of course, that means we need to turn interrupts on here if we
;       ; want them to actually continue to trigger
;       ; FIXME: and of course we could hypothetically have missed an interrupt
;       ; during the time it took to set this up, so to be safe we'd need to
;       ; remove the interrupt disable if our rcr is on.
;       ; chances are we can get away with it, though.
;       lda CRL_M.b
;       ora #$04
;       sta CRL_M.b
;       st0 #vdp_reg_cr
;       sta vdp_dataLo.w
;     +:
;     
;     rts
; .ends
; 
; ;============================
; ; if game enables its own line interrupts, un-hijack the handler
; ;============================
; 
; makeOverwriteSection "interrupts on transition 1",auto_sceneMainBank,auto_turnLineInterruptsOn+($461D-$461D)
;   jmp doInterruptsOnCheck
; .ends
; 
; makeFreeSection "interrupts on transition 2",auto_sceneMainBank
;   doInterruptsOnCheck:
;     bbs6 $2E,+
;       ; HACK: if transitioning from interrupts off to on, and new effect is
;       ; enabled, delay uninstall until next vsync, so that any effects
;       ; which we set up for this frame still happen correctly
;       lda newRcrOn.w
;       beq +
; ;         jsr setUpMinimalLineCrop
;         ; do this at the end of the frame, so that whatever is supposed to
;         ; happen on the current frame will finish first
;         inc doSubtitleScriptUpdate_sub@lineInterruptUninstallScheduled.w
;         smb6 $2E.b
;         rts
;     +:
;     ; make up work
;     smb6 $2E.b
;     
;     ; if our interrupts are on, uninstall custom handler
;     ; FIXME: any risk of visual glitches if this executes at a bad time
;     ; (e.g. between scheduled line interrupts?)
;     lda newRcrOn.w
;     beq +
;       sei
; ;         bsr restoreOriginalRollingLineHandler
;         lda #<auto_lineInterruptHandler
;         sta auto_lineInterruptHandlerPtr+0.w
;         lda #>auto_lineInterruptHandler
;         sta auto_lineInterruptHandlerPtr+1.w
;       cli
;     +:
;     
;     rts
;   
;   ; called via scene-specific IF in scene_std
;   restoreOriginalRollingLineHandler:
;     ; restore original handler
; ;     lda #$AD
;     lda #<auto_rollingLineIntHandler
; ;     sta $459E.w
;     sta auto_lineInterruptHandler+($459E-$458C).w
; ;     lda #$45
;     lda #>auto_rollingLineIntHandler
; ;     sta $459F.w
;     sta auto_lineInterruptHandler+($459F-$458C).w
;     rts
; .ends

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
  ; TEST
;   doScriptReload:
; ;     cut_loadNewScriptSegment \
; ;       $6A+((((:subtitleScript_part2_start)-metabank_scene_1182_rsrc1a)*8)+(subtitleScript_part2_start/$2000)),\
; ;       subtitleScript_part2_start&$1FFF,\
; ;       subtitleScript_part2_end-subtitleScript_part2_start
;     cut_loadNewScriptSegment 0,0,0
    ; !!! drop through !!!
  defaultSubtitleScriptPtr:
    ; NORMAL BLACKOUT TIMINGS
    ;---------------------------------
    ; start = 82F
    ; orb = ae0,af8              = 18
    ; "hanashite!" = b40,b59     = 19
    ; collapse = c59,c73         = 1A
    ; "ki o tsukero!" = cec,d02  = 16
    ; tamrin light = e4f,e72     = 23
    ; "anata wa...?" = 10bb,10d1 = 16
    
    ; FAKE BLACKOUT TIMINGS
    ;---------------------------------
    ; 1   start = 419
    ; 2,3 orb = 6ca,6e2              = 18
    ; 4,5 "hanashite!" = 72a,743     = 19
    ; 6,7 collapse = 843,85d         = 1A
    ; 8,9 "ki o tsukero!" = 8d6,8eb  = 15
    ; a,b tamrin light = a39,a5c     = 23
    ; c,d "anata wa...?" = ca5,cbb   = 16
    
    ; so uh, what happened to those faster vram accesses in burst mode??
    
    ; TEST
;     SCENE_fakeBlackoutsOn
;     cut_waitForFrameMinSec 5 0.085
;     cut_terminator
    
    ;=====
    ; init
    ;=====
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
    SCENE_spriteFloodOn
    
    ; only need to do this to show subtitle window when game has its own
    ; line interrupts on...
;     SCENE_showSubWindow
    ; ...but also need to do this to prevent flicker on first frame that
    ; display is enabled.
    ; and don't do the install first or our handler will try to run in the
    ; invalid state 0 and freeze.
    ; TODO: probably should just have state 0 get treated as state 1 to avoid
    ; such problems
;     SCENE_installCustomLineInterrupt
    
    ; wait for cd audio to start
    SYNC_varTime 1 $00
  
    ;=====
    ; wait until safe start point
    ;=====
    
;     cut_waitForFrameMinSec 0 2.000
  
    ;=====
    ; atolshan + ostracon
    ;=====
    
    ; "ostracon!"
;     SCENE_startNewStringAuto
    cut_startNewString $1B0
    SCENE_addString "out/script/scene/scene_1182_0.bin"
    cut_waitForFrameMinSec 0 0.085
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 1.783
    cut_subsOff
    
    ; wait until game shuts its own line interrupt off, then quickly slide
    ; the subtitle window on-screen as the game is scrolling over
    SCENE_setSubWindowSpeed 5
    -:
    cut_jumpIfMaskedEq $202E,$40,$40,-
    SCENE_installCustomLineInterrupt
    SCENE_doSubWindowOpenAni
    
    ; "whether i spare him or"
;       SCENE_startNewStringAuto
    cut_waitForFrameMinSec 0 5.849
    cut_startNewString $1E0
    SCENE_addString "out/script/scene/scene_1182_1.bin"
    
    cut_waitForFrameMinSec 0 6.849
    cut_swapAndShowBuf
    
      ; "what are you doing!?"
  ;     SCENE_startNewStringAuto
      cut_startNewString $20
      SCENE_addString "out/script/scene/scene_1182_2.bin"
      cut_writeBackQueueToAltSat $0E00
    cut_waitForFrameMinSec 0 10.945
    cut_subsOff
    
    SCENE_fakeBlackoutsOn
    ; wait for blackout after ostracon orb scene
    SCENE_waitForDspOnOffCounter 2
    SCENE_uninstallCustomLineInterrupt
    SCENE_hideSubWindow
  
    ;=====
    ; tamrin captured
    ;=====
    
    ; dspoff replaced with palette blackout, no timing adjust necessary
;     SYNC_adjustForDelay $18
    
    cut_waitForFrameMinSec 0 11.639
    cut_swapAndShowBuf
    cut_showWithAltSat $0E00
      ; "tamrin!"
      cut_startNewString $1E0
      SCENE_addString "out/script/scene/scene_1182_3.bin"
    cut_waitForFrameMinSec 0 13.496
    cut_subsOff
    
    SCENE_fakeBlackoutsOff
  
    ;=====
    ; TEST: switch to new segment
    ;=====
    
;     SCENE_setScriptReloadTarget $6A,metabank_scene_1182_rsrc1a,subtitleScript_part2_start,subtitleScript_part2_end
;     cut_jump doScriptReload
    
    ;=====
    ; atolshan shout
    ;=====
    
;     SYNC_adjustForDelay $19
    
    cut_waitForFrameMinSec 0 14.255
    cut_swapAndShowBuf
;     cut_waitForFrameMinSec 0 15.143
    cut_waitForFrameMinSec 0 15.255-0.400
    cut_subsOff
  
    ;=====
    ; saoshuyant shout
    ;=====
    
    SCENE_setUpAutoPlace $1B8 $1C
    
    ; some random time in the middle of collapse scene
    cut_waitForFrameMinSec 0 16.504
    
    ; "watch out!"
    SCENE_startNewStringAuto
    SCENE_addString "out/script/scene/scene_1182_4.bin"
    
    SCENE_fakeBlackoutsOn
    ; wait for blackout after collapse scene 1
    SCENE_waitForDspOnOffCounter 6
    SCENE_showSubWindow
    SCENE_installCustomLineInterrupt
    SCENE_waitForDspOnOffCounter 7
    
    cut_waitForFrameMinSec 0 18.443
    cut_swapAndShowBuf
    
      ; "i was worried"
      SCENE_startNewStringAuto
      SCENE_addString "out/script/scene/scene_1182_5.bin"
      ; wait for blackout to hide sub window
      SCENE_waitForDspOnOffCounter 8
      SCENE_hideSubWindow
      SCENE_uninstallCustomLineInterrupt
      SCENE_waitForDspOnOffCounter 9
      SCENE_fakeBlackoutsOff
    cut_waitForFrameMinSec 0 20.663-0.100
    cut_subsOff
  
    ;=====
    ; atolshan/tamrin
    ;=====
    
    cut_waitForFrameMinSec 0 27.407
    cut_swapAndShowBuf
    
      ; "protect me...?"
      SCENE_startNewStringAuto
      SCENE_addString "out/script/scene/scene_1182_6.bin"
    cut_waitForFrameMinSec 0 31.269
    cut_subsOff
    
    cut_waitForFrameMinSec 0 32.427
    cut_swapAndShowBuf
      ; "you must be imagining"
;       SCENE_startNewStringAuto
      cut_startNewString $1D0
      SCENE_addString "out/script/scene/scene_1182_7.bin"
    cut_waitForFrameMinSec 0 35.032
    cut_subsOff
  
    ;=====
    ; haslam
    ;=====
    
    cut_waitForFrameMinSec 0 38.158
    cut_swapAndShowBuf
    
    ; line continues past this point, but the transition that occurs here
    ; is a full-screen sprite overlay. having a border over it would look stupid,
    ; so we'll just take the hit.
    cut_waitForFrameMinSec 0 40.778-0.600
    cut_subsOff
    
    ;=====
    ; falna shout
    ;=====
    
;     SCENE_setUpAutoPlace $20 $10
    
    cut_waitForFrameMinSec 0 42.050-0.500
    ; "father!"
    cut_startNewString $3C
    SCENE_addString "out/script/scene/scene_1182_8.bin"
    
    cut_waitForFrameMinSec 0 42.050
    cut_swapAndShowBuf
    
      ; "could you be..."
      cut_startNewString $20
      SCENE_addString "out/script/scene/scene_1182_9.bin"
    cut_waitForFrameMinSec 0 43.286
    cut_subsOff
    
    cut_waitForFrameMinSec 0 45.180
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 49.087-0.070
    cut_subsOff
    
;     ; "emerald dragon"
;     cut_startNewString $20
;     SCENE_addString "out/script/scene/scene_1182_10.bin"
;     cut_waitForFrameMinSec 0 50.744
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 0 52.313
;     cut_subsOff
    
    cut_terminator
.ends

; TEST
; ;makeFreeSection "subtitle section test",metabank_scene_1182_rsrc1d
; makeSemiSuperfreeSection "subtitle section test",metabank_scene_1182_rsrc1a,metabank_scene_1182_rsrc1d
;   subtitleScript_part2_start:
;     ;=====
;     ; atolshan shout
;     ;=====
;     
; ;     SYNC_adjustForDelay $19
;     
;     cut_waitForFrameMinSec 0 14.255
;     cut_swapAndShowBuf
; ;     cut_waitForFrameMinSec 0 15.143
;     cut_waitForFrameMinSec 0 15.255-0.400
;     cut_subsOff
;   
;     ;=====
;     ; saoshuyant shout
;     ;=====
;     
;     SCENE_setUpAutoPlace $1B8 $1C
;     
;     ; some random time in the middle of collapse scene
;     cut_waitForFrameMinSec 0 16.504
;     
;     ; "watch out!"
;     SCENE_startNewStringAuto
;     SCENE_addString "out/script/scene/scene_1182_4.bin"
;     
;     SCENE_fakeBlackoutsOn
;     ; wait for blackout after collapse scene 1
;     SCENE_waitForDspOnOffCounter 6
;     SCENE_showSubWindow
;     SCENE_installCustomLineInterrupt
;     SCENE_waitForDspOnOffCounter 7
;     
;     cut_waitForFrameMinSec 0 18.443
;     cut_swapAndShowBuf
;     
;       ; "i was worried"
;       SCENE_startNewStringAuto
;       SCENE_addString "out/script/scene/scene_1182_5.bin"
;       ; wait for blackout to hide sub window
;       SCENE_waitForDspOnOffCounter 8
;       SCENE_hideSubWindow
;       SCENE_uninstallCustomLineInterrupt
;       SCENE_waitForDspOnOffCounter 9
;       SCENE_fakeBlackoutsOff
;     cut_waitForFrameMinSec 0 20.663-0.100
;     cut_subsOff
;   
;     ;=====
;     ; atolshan/tamrin
;     ;=====
;     
;     cut_waitForFrameMinSec 0 27.407
;     cut_swapAndShowBuf
;     
;       ; "protect me...?"
;       SCENE_startNewStringAuto
;       SCENE_addString "out/script/scene/scene_1182_6.bin"
;     cut_waitForFrameMinSec 0 31.269
;     cut_subsOff
;     
;     cut_waitForFrameMinSec 0 32.427
;     cut_swapAndShowBuf
;       ; "you must be imagining"
; ;       SCENE_startNewStringAuto
;       cut_startNewString $1D0
;       SCENE_addString "out/script/scene/scene_1182_7.bin"
;     cut_waitForFrameMinSec 0 35.032
;     cut_subsOff
;   
;     ;=====
;     ; haslam
;     ;=====
;     
;     cut_waitForFrameMinSec 0 38.158
;     cut_swapAndShowBuf
;     
;     ; line continues past this point, but the transition that occurs here
;     ; is a full-screen sprite overlay. having a border over it would look stupid,
;     ; so we'll just take the hit.
;     cut_waitForFrameMinSec 0 40.778-0.600
;     cut_subsOff
;     
;     ;=====
;     ; falna shout
;     ;=====
;     
; ;     SCENE_setUpAutoPlace $20 $10
;     
;     cut_waitForFrameMinSec 0 42.050-0.500
;     ; "father!"
;     cut_startNewString $3C
;     SCENE_addString "out/script/scene/scene_1182_8.bin"
;     
;     cut_waitForFrameMinSec 0 42.050
;     cut_swapAndShowBuf
;     
;       ; "could you be..."
;       cut_startNewString $20
;       SCENE_addString "out/script/scene/scene_1182_9.bin"
;     cut_waitForFrameMinSec 0 43.286
;     cut_subsOff
;     
;     cut_waitForFrameMinSec 0 45.180
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 0 49.087
;     cut_subsOff
;     
;     ; "emerald dragon"
;     cut_startNewString $20
;     SCENE_addString "out/script/scene/scene_1182_10.bin"
;     cut_waitForFrameMinSec 0 50.744
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 0 52.313
;     cut_subsOff
;     
;     cut_terminator
;     
;   subtitleScript_part2_end:
; .ends

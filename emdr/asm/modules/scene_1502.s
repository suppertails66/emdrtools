;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1502"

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

; TEST
; unbackgroundMetabank "scene_1002_rsrc1d", $5000, $9FFF
; ; have to do this so emdr_patch can compute the correct updated size for the
; ; block. we don't want to unbackground this range because we can't actually use
; ; it (only banks 6A-86 are available).
; fillWithFF metabank_scene_1002_rsrc1d,$A000,$FFFF

; ; unbackgroundMetabank "scene_1002_rsrc2d", $1800, $9FFF
; unbackgroundMetabank "scene_1002_rsrc2c", $5800, $FFFF
; unbackgroundMetabank "scene_1002_rsrc2d", $0000, $9FFF
; fillWithFF metabank_scene_1002_rsrc2d,$A000,$FFFF

; makeFreeSection "scene_1002_rsrc1c test",metabank_scene_1002_rsrc1c
;   .asc "test data"
; .ends

unbackgroundMetabank "scene_1502_rsrc1c", $4000, $FFFF
unbackgroundMetabank "scene_1502_rsrc1d", $0000, $9FFF
; have to do this so emdr_patch can compute the correct updated size for the
; block. we don't want to unbackground this range because we can't actually use
; it (only banks 6A-86 are available).
fillWithFF metabank_scene_1502_rsrc1d,$A000,$FFFF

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

makeOverwriteSection "title load 1",auto_sceneMainBank,auto_writeVramPatternsStd+($4647-$4641)
  jmp doGrpLoadCheck
.ends

makeFreeSection "title load 2",auto_sceneMainBank
  doGrpLoadCheck:
    tma #$10
    cmp #$7A
    bne @notTitleGrp
    lda $29.b
    cmp #$F3
    bne @notTitleGrp
    lda $2A.b
    cmp #$9A
    bne @notTitleGrp
    @prologueTitleGrp:
      ; set new data src
      lda #<((prologueTitleGrp&$1FFF)+$8000)
      sta $29.b
      lda #>((prologueTitleGrp&$1FFF)+$8000)
      sta $2A.b
      ; set src banks
      lda #$68+auto_baseDataBlockOffset+((((((:prologueTitleGrp)-metabank_scene_1502_rsrc1a)*$10000)+prologueTitleGrp)/$2000)&$FF)
      tam #$10
      ina
      tam #$20
      ina
      tam #$40
      bra @done
    @notTitleGrp:
    
    @done:
    ; make up work
    lda $12.b
    bne +
      jmp auto_writeVramPatternsStd+($464B-$4641)
    +:
    jmp auto_writeVramPatternsStd+($464E-$4641)
.ends

makeSemiSuperfreeSection "title load 3",metabank_scene_1502_rsrc1a,metabank_scene_1502_rsrc1d
  prologueTitleGrp:
    .incbin "out/rsrc/prologue_title_cmp.bin"
.ends

;============================
; custom line interrupt for wavy effect on fire scene
;============================

makeOverwriteSection "wavy line interrupt 1",auto_sceneMainBank,$45E1
  jmp doWavyLineInterruptHijackCheck
.ends

makeFreeSection "wavy line interrupt 2",auto_sceneMainBank
  doWavyLineInterruptHijackCheck:
    ; make up work: check for end of line target array
    cmp #$FF
    bne +
      ; if at end of array and new crop on, activate our effect.
      ; otherwise, we're done here.
      lda newRcrOn.w
      bne @activateNewRcr
      jmp $45A2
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
      sta auto_lineInterruptHandler+($45A0-$458C).w
      lda #>doNewRcrHandler
      sta auto_lineInterruptHandler+($45A1-$458C).w
      inc rcrStateHandler_waitingForFrameEnd@wavyLineHijacked.w
      jmp auto_lineInterruptHandler+($45A4-$458C).w
    +:
    ; make up work
    lda $2CDD.w,Y
    jmp $45E5
    
  restoreOriginalWavyLineHandler:
    ; restore original handler
    lda #$DE
    sta auto_lineInterruptHandler+($45A0-$458C).w
    lda #$45
    sta auto_lineInterruptHandler+($45A1-$458C).w
    rts
.ends

;============================
; custom line interrupt for final scene
;============================

makeFreeSection "final scene line interrupt 1",auto_sceneMainBank
  finalSceneLineInterrupt1:
    ; 344 cycles
;    ldx #43
    ; 360 cycles
    ldx #45
    -:
      ; 2 cycles
      nop
      ; 2 cycles
      dex
      ; 4 cycles
      bne -
    
    ; bg off, sprites on
;     jsr turnOffBgAndTurnOnSprites
    lda CRL_M.b
    and #$7F
    st0 #vdp_reg_cr
    sta vdp_dataLo.w
    
    ; bg color = black
    stz $0402.w
    stz $0403.w
    stz $0404.w
    stz $0405.w
    
    ; schedule next interrupt
    st0 #$06
    st1 #<(144+$24+rcr_base_line-1)
    st2 #>(144+$24+rcr_base_line-1)
    
    ; new interrupt handler
    lda #<finalSceneLineInterrupt2
    sta auto_lineInterruptHandlerPtr+0.w
    lda #>finalSceneLineInterrupt2
    sta auto_lineInterruptHandlerPtr+1.w
    
    ; return from interrupt
    @done:
    lda REG_BOX.b
    sta vdp_select.w
    ply
    plx
    pla
    rti
    
  finalSceneLineInterrupt2:
    ; 344 cycles
    ldx #43
    -:
      ; 2 cycles
      nop
      ; 2 cycles
      dex
      ; 4 cycles
      bne -
    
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
      jsr getBgcPtr
      sta $0404.w
      inx
      jsr getBgcPtr
      sta $0405.w
    +:
    
    ; restore whatever state we were initially in
    lda CRL_M.b
    st0 #vdp_reg_cr
    sta vdp_dataLo.w
    
    ; disable line interrupt
    st0 #$06
    st1 #$00
    st2 #$00
    
    ; new interrupt handler
    ; (should get overwritten in vsync interrupt, but just in case)
    lda #<finalSceneLineInterrupt1
    sta auto_lineInterruptHandlerPtr+0.w
    lda #>finalSceneLineInterrupt1
    sta auto_lineInterruptHandlerPtr+1.w
    
    bra finalSceneLineInterrupt1@done
.ends

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
  defaultSubtitleScriptPtr:
    ;==========================
    ; init
    ;==========================
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
    SCENE_spriteFloodOn
    
    ; TEST
;     SCENE_showSubWindow
;     SCENE_installCustomLineInterrupt
    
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
    ; 
    ;==========================
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D8_1FC
    
    cut_waitForFrameMinSec 0 29.355
    
    ; "twenty years ago"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_0.bin"
    cut_waitForFrameMinSec 0 31.355
    cut_swapAndShowBuf
    
    ; "an enormous castle"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_1.bin"
    cut_waitForFrameMinSec 0 32.846
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOn
    
    ; "its coming was"
    cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_2.bin"
    ; we don't have enough room to fit everything in memory at once,
    ; but need to get a few characters in now so that this line will
    ; be rendered and ready to go when it's needed.
    ; do those now, then the rest once subs are shut off.
    .incbin "out/script/scene/scene_1502_2.bin" READ 16
    
    ; blackout before army scene
    SCENE_waitForDspOnOffCounter 3
    SCENE_showSubWindow
    SCENE_installCustomLineInterrupt
    
    cut_waitForFrameMinSec 0 36.960
    cut_subsOff
    
    .incbin "out/script/scene/scene_1502_2.bin" SKIP 16
    .db sceneOp_finishCurrentLine
    
    cut_waitForFrameMinSec 0 38.083
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 41.778+0.100
    cut_subsOff
    
    cut_waitForFrameMinSec 0 53.986
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_army
    
    ; "the royal army was"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_3.bin"
    cut_waitForFrameMinSec 0 56.986
    cut_swapAndShowBuf
    
    ; "it seemed that, through"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_4.bin"
    cut_waitForFrameMinSec 1 1.477
    cut_swapAndShowBuf
    
    ; "the protracted conflict"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_5.bin"
    cut_waitForFrameMinSec 1 4.499
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 7.192+0.100
    cut_subsOff
    
    ; blackout after army scene
;     SCENE_waitForDspOnOffCounter 5
;     SCENE_hideSubWindow
;     SCENE_installCustomLineInterrupt
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D8_1FC
    
    ; "and yet"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_6.bin"
    cut_waitForFrameMinSec 1 12.327
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 13.327
    cut_subsOff
    
    SCENE_fakeBlackoutsOff
    
    ; "the appearance of a single"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_7.bin"
    cut_waitForFrameMinSec 1 15.521
    cut_swapAndShowBuf
    
    ; "the man's name"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_8.bin"
    cut_waitForFrameMinSec 1 19.717
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 21.669
    cut_subsOff
    
;     SCENE_waitForDspOnOffCounter 5
    ; although the screen fades out and in here, there is no actual
    ; DSPOFF/DSPON, so we can't sync to that
    cut_waitForFrameMinSec 1 21.669+0.500
    ; we can get away with having the box turned off here despite the sprite
    ; background, as the bottom portion of it where the subtitles are displayed
    ; is fully covered by the tile layer at the point when the text appears.
    SCENE_hideSubWindow
    
    ; HACK: the game uses tile 0x7EF to fill the top part of the background here,
    ; probably by mistake, so we need to make sure it's empty
    cut_writeVram $87,nullTile&$1FFF,$7EF0,$20
    ; reset alloc to make sure the next subtitle won't be in that area
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D8_1FC
    
    ; "ostracon"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1502_9.bin"

    ; end of blackout before ostracon scene
;     SCENE_waitForDspOnOffCounter 6
    
    cut_waitForFrameMinSec 1 24.926
    cut_swapAndShowBuf
    
      ; "hurry, atolshan"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1502_10.bin"
    cut_waitForFrameMinSec 1 26.532
    cut_subsOff
    
    ; just to be immensely difficult, the game actually switches to a lower
    ; vertical resolution for this final scene, completely removing the bottom
    ; part of the screen where the subtitles should go from the display.
    ; to deal with this, we have to extend the screen vertically and use a
    ; line interrupt to crop out the background from the bottom part of the
    ; screen.
    
    cut_waitForFrameMinSec 2 13.459-0.400
;     cut_writeMem $87,setUpNextFrameLineInt@doScene1502FinalCrop&$1FFF,$FF
    ; set up new crop interrupt
    cut_callRoutine setUpFinalScreen
    ; on the next frame, modify the screen size
    ; (has to be delayed so that raster crop will come into effect first and
    ; cover the glitched graphics this would otherwise reveal)
    cut_callRoutine resizeFinalScreen
    
    cut_waitForFrameMinSec 2 13.459
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 15.470
    cut_subsOff
    
    cut_terminator
  
  setUpFinalScreen:
    ; move subtitles up so they are at the same absolute screen position as
    ; for the normal screen size
    lda #defaultSubtitleBaseY-$28
    sta subtitleBaseY.w
    
    ; enable alt line interrupt handler
    lda #$FF
    sta setUpNextFrameLineInt@doScene1502FinalCrop.w
    sta newRcrOn.w
    
    rts
  
  resizeFinalScreen:
    ; VDR +=
    st0 #$0D
    st1 #$8F+$24
    st2 #$00
    
    ; VCR -=
    st0 #$0E
    st1 #$34-$24
    st2 #$00
    
    rts
  
;   spriteAllocArray_1C0_1FC:
;     .db $1C0 / 2
;     .db $1C2 / 2
;     .db $1C4 / 2
;     .db $1C6 / 2
;     .db $1C8 / 2
;     .db $1CA / 2
;     .db $1CC / 2
;     .db $1CE / 2
;   spriteAllocArray_1D0_1FC:
;     .db $1D0 / 2
;     .db $1D2 / 2
;     .db $1D4 / 2
;     .db $1D6 / 2
  spriteAllocArray_army:
    .db $000 / 2
    .db $002 / 2
    .db $004 / 2
    .db $006 / 2
    .db $008 / 2
    .db $00A / 2
    .db $00C / 2
    .db $00E / 2
    .db $010 / 2
    .db $012 / 2
    .db $014 / 2
    .db $016 / 2
    .db $018 / 2
    .db $01A / 2
    .db $01C / 2
    .db $01E / 2
  spriteAllocArray_1D8_1FC:
    .db $1D8 / 2
    .db $1DA / 2
    .db $1DC / 2
    .db $1DE / 2
;   spriteAllocArray_1E0_1FC:
    .db $1E0 / 2
    .db $1E2 / 2
    .db $1E4 / 2
    .db $1E6 / 2
    .db $1E8 / 2
    .db $1EA / 2
    .db $1EC / 2
    .db $1EE / 2
;   spriteAllocArray_1F0_1FC:
    .db $1F0 / 2
    .db $1F2 / 2
    .db $1F4 / 2
    .db $1F6 / 2
    .db $1F8 / 2
    .db $1FA / 2
    ; array terminator
    .dw $FFFF
  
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
.ends

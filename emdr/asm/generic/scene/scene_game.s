
; scene player for main game engine

;============================
; 
;============================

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

.define defaultSubtitleEngineOn $00

;============================
; 
;============================

makeSemiSuperfreeSection "scene extra code",metabank_game_farcallarea_start,metabank_game_farcallarea_end-1
; makeFreeSection "scene extra code",metabank_game_bank71
  extraCodeSection_start:
;    .asc "test"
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

makeOverwriteSection "subtitle update 1",metabank_game_main,$4102
  jsr doSubtitleScriptUpdate
.ends

makeFreeSection "subtitle update 2",metabank_game_main
  doSubtitleScriptUpdate:
    ; page in extra banks
    tma #$08
    pha
    tma #$10
    pha
;     lda #$1F
;     clc
;     adc boot.memBase.b
      ; HACK
      lda #$69+((:doSubtitleScriptUpdate_sub)-metabank_game_farcallarea_start)
      tam #$08
      ; even more of a HACK
      lda #$6D
      tam #$10
      jsr doSubtitleScriptUpdate_sub
    pla
    tam #$10
    pla
    tam #$08
    rts
.ends

; makeAppendSection "subtitle update 3","scene extra code"
makeFreeSection "subtitle update 3",metabank_game_bank71
  doSubtitleScriptUpdate_sub:
    ; make up work
    inc $2249.w
    
    jsr newSyncLogic
    
    rts
.ends

; makeAppendSection "subtitle update 4","scene extra code"
makeFreeSection "subtitle update 4",metabank_game_bank71
;   .block "sub update code game"
    .include "generic/scene/segments/update_game.s"
;   .endb
.ends
  
; makeAppendSection "subtitle update 5","scene extra code"
; makeSemiSuperfreeSection "scene memory bank",metabank_game_farcallarea_start,metabank_game_farcallarea_end-1
; makeFreeSection "scene memory bank",metabank_game_bank6D
makeFreeSection "scene memory bank",metabank_game_bank6D_subarea
  ; TODO
;   .block "sub free mem game"
    .include "generic/scene/segments/free_mem.s"
;   .endb
  
  defaultSubtitleScriptPtr:
  subtitleScriptArea:
    .rept $100
      .db $00
    .endr
  subtitleScriptArea_end:
.ends

;============================
; 
;============================

makeFreeSection "subtitle font data 1",metabank_game_main
  subtitle_getFontData:
    sta @param.w
    
    tma #$08
    pha
    lda #$69+((:loadFontCharToBuf_std)-metabank_game_farcallarea_start)
    tam #$08
    ; back up multAY params in case we interrupted that, since the font loader
    ; needs to use it
    lda $00.b
    pha
    lda $01.b
    pha
      ; HACK: assume game isn't printing when subtitles occur, so we don't
      ; need to save this
;       lda auto_printFlags80.b
;       pha
      ; enable bold font
      lda #$08
      sta auto_printFlags80.b
      
      makeSelfModifyingLdx "@param",$00
      phx
        jsr loadFontCharToBuf_std@enterWithCodepointOnX
      plx
;       pla
;       sta auto_printFlags80.b
      jsr getFontCharWidth_std@enterWithCodepointOnX
      sta @result.w
    pla
    sta $01.b
    pla
    sta $00.b
    pla
    tam #$08
    makeSelfModifyingLda "@result",$00
    rts
.ends

;============================
; font
;============================

makeFreeSection "fixed mem 1",metabank_game_main
;   .include "generic/scene/segments/fixed_mem.s"
  ; HACK: only the variables we need
  subtitleEngineOn:
    .db $00
  subtitleDisplayOn:
    .db $00
    
  ; moved out of subtitle handler bank for convenience
  newScriptResetAreaStart:
    syncVar:
      .db $00
    syncFrameCounter:
      .dw $0000
    globalSyncFrameCounter:
      .dw $0000
    syncFrameCounterAtLastVarSync:
      .dw $0000
    blockVramWrites:
      .db $00
  newScriptResetAreaEnd:
.ends

;==============================================================================
; sprite injection
;==============================================================================

;============================
; 
;============================

makeOverwriteSection "subtitle sprite injection 1",metabank_game_main,$5C54
  farcall doSubtitleSpriteInjection
.ends

makeSuperfreeFarcallSection "subtitle sprite injection 2"
; makeFreeSection "subtitle sprite injection 2",metabank_game_bank71
  doSubtitleSpriteInjection:
    ; make up work
    lda #$02
    sta REG_BOX.b
    st0 #$02
    
    tma #$10
    pha
      ; HACK
      lda #$6D
      tam #$10
      
      lda #$FF
      sta blockVramWrites.w
      
      ; add subtitle sprites to start of table if on
      lda subtitleDisplayOn.w
      beq @noSceneSprites
      
      lda currentSubtitleSpriteAttributeQueueSize.w
      beq @noSceneSprites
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
      @noSceneSprites:
      
;       stz blockVramWrites.w
    
    pla
    tam #$10
    
    rts
.ends

makeOverwriteSection "subtitle sprite injection 3",metabank_game_main,$5C90
  farcall doSpriteVramWriteBlockEnd
.ends

; TODO: can probably go in main bank for performance reasons
; makeFreeSection "subtitle sprite injection 4",metabank_game_bank71
makeSuperfreeFarcallSection "subtitle sprite injection 4"
  doSpriteVramWriteBlockEnd:
    stz blockVramWrites.w
    
    ; make up work
    lda $2215.w
    sta $0003.w
    rts
.ends

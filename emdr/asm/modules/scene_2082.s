;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_2082"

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

unbackgroundMetabank "scene_2082_rsrc1d", $7800, $9FFF
fillWithFF metabank_scene_2082_rsrc1d,$A000,$FFFF

unbackgroundMetabank "scene_2082_rsrc2c", $B000, $FFFF
unbackgroundMetabank "scene_2082_rsrc2d", $0000, $9FFF
fillWithFF metabank_scene_2082_rsrc2d,$A000,$FFFF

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

.define numHaslamTilemapPatchSegments 2

makeSemiSuperfreeSection "scene_2082 grp patch 1",metabank_scene_2082_rsrc1a,metabank_scene_2082_rsrc1d
  loadGrpPatch1_tiles:
    lda #<((grpPatch1_tiles_end-grpPatch1_tiles)/2)
    sta $10.b
    lda #>((grpPatch1_tiles_end-grpPatch1_tiles)/2)
    sta $11.b
    
    clx
    -:
      ; this gets destroyed, but only runs once, so we don't bother to
      ; reset it before starting
      @fetch1_op:
      lda $A000+(grpPatch1_tiles&$1FFF).w,X
      sta $0002.w
      @fetch2_op:
      lda $A000+(grpPatch1_tiles&$1FFF)+1.w,X
      sta $0003.w
      
      inx
      inx
      
;       inc $A000+(@fetch_op&$1FFF)+1.w
      bne +
        inc $A000+(@fetch1_op&$1FFF)+2.w
        inc $A000+(@fetch2_op&$1FFF)+2.w
      +:
      
      lda $10.b
      bne +
        dec $11.b
      +:
      dec $10.b
      
      lda $10.b
      ora $11.b
      bne -
    rts
    
  grpPatch1_tiles:
    .incbin "out/grp/scene2082_patch1.bin"
  grpPatch1_tiles_end:
  
  .rept 5 INDEX count
    grpPatch1_map_line{count}_0:
      .incbin {"out/maps/scene2082_patch1.bin"} SKIP ($40*count) READ $40
  .endr
.ends

makeSemiSuperfreeSection "scene_2082 grp patch 2",metabank_scene_2082_rsrc2a,metabank_scene_2082_rsrc2d
  importData_split "rsrc_raw/grp/scene_2082_haslam_turn_tilemap_700_E80.bin","haslamTurnTilemapPatch1",numHaslamTilemapPatchSegments,(($E80-$700)*2)/numHaslamTilemapPatchSegments
.ends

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

; makeOverwriteSection "doFullVramClear hack 1",\
;     auto_sceneMainBank,(auto_doFullVramClear+($47C2-$47BE))
;   jmp doScene2082FullVramClear
; .ends
; 
; makeAppendSection "doFullVramClear hack  2","scene extra code"
;   doScene2082FullVramClear:
;     ; make up work (set high byte of clear size)
;     lda #$80
;     sta $11.b
;     
;     lda dspOnOffCounter.w
;     cmp #$33
;     beq @doSmallClear
;     cmp #$2D
;     beq @doSmallClear
;     cmp #$1B
;     beq @doSmallClear
;     cmp #$15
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

makeOverwriteSection "special scene pattern load 1",auto_sceneMainBank,(auto_writeVramPatternsStd+($464B-$4641))
  jmp doSpecialScenePatternLoadCheck
.ends

makeFreeSection "special scene pattern load 2",auto_sceneMainBank
  doSpecialScenePatternLoadCheck:
    lda dspOnOffCounter.w
    
    ; haslam turn
    cmp #$30
    bne +
      lda #<($0600-$10)
      sta $10.b
      lda #>($0600-$10)
      sta $11.b
      bra @done
    +:
    
    @done:
    jmp auto_writeVramPatternData+($4771-$4771)
.ends

;============================
; special hack for not overwriting patterns before special scene
;============================

; makeOverwriteSection "special scene pattern load 1",auto_sceneMainBank,$4773
;   jmp doSpecialScenePatternLoadCheck
; .ends
; 
; makeFreeSection "special scene pattern load 2",auto_sceneMainBank
;   doSpecialScenePatternLoadCheck:
;     ; check for "special scene" load
;     lda dspOnOffCounter.w
;     cmp #$26
;     bne @normal
;     lda $10.b
;     bne @normal
;     lda $11.b
;     cmp #$07
;     beq @doSpecial
;     
;     @normal:
;     ; make up work
;     lda $2816.w,X
;     jmp $4776
;     
;     @doSpecial:
;     @specialLoop:
;       ; we are loading 0x700 tile patterns to VRAM $1000 (tile $100).
;       ; we want to exclude $3100-$3E00 (tiles $310-$3E0) from the write.
;       ; once we have writen the first $210 patterns, burn off the part
;       ; of the input data we don't care about and set output position
;       ; to where it needs to be after that.
;       lda $10.b
;       cmp #<($700-$210)
;       bne +
;       lda $11.b
;       cmp #>($700-$210)
;       bne +
;         ldy #$D0
;         @burnLoop:
;           ; set up banks?
;           jsr $47A6
;           ; burn one pattern of input data
;           phy
;           ldy #32
;             -:
;               jsr $4341
;               dey
;               bne -
;           ply
;           
;           dey
;           bne @burnLoop
;         ; set MAWR to the new target
;         lda #$00
;         sta REG_BOX.b
;         st0 #$00
;         st1 #<$3E00
;         st2 #>$3E00
;         lda #$02
;         sta REG_BOX.b
;         st0 #$02
;         
;         ; update remaining pattern count
;         lda #<($700-($210+$D0))
;         sta $10.b
;         lda #>($700-($210+$D0))
;         sta $11.b
;         
; ;         bra @specialLoop
;       +:
;       
;       ; set up banks?
;       jsr $47A6
;       ; write next pattern
;       jsr $46DA
;       lda $10.b
;       bne +
;         dec $11.b
;       +:
;       dec $10.b
;       lda $11.b
;       ora $10.b
;       bne @specialLoop
;     jmp $46D4
; .ends

;============================
; 
;============================

; makeAppendSection "setUpSpecialTransferScene 1","scene extra code"
;   setUpSpecialTransferScene:
;     ; block until mawr available
;     lda blockVramWrites.w
;     beq +
;       ; break call
;       pla
;       pla
;       rts
;     +:
;     
;     ; set dma src
;     st0 #$10
;     st1 #<$0000
;     st2 #>$0000
;     ; set dma dst
;     st0 #$11
;     st1 #<$0800
;     st2 #>$0800
;     ; set dma length
;     st0 #$12
;     st1 #<$07FF
;     st2 #>$07FF
;     
;     ; modify the active queue to reflect this new layout
;     lda #$20
;     jsr offsetActiveSubtitleQueuePatternNum
;     
;     ; immediately write that to SAT
;     st0 #0
;     st1 #<$7F00
;     st2 #>$7F00
;     st0 #2
; ;     cly
;     lda currentSubtitleSpriteAttributeQueueSize.w
;     lsr
;     lsr
;     lsr
;     tay
;     lda currentSubtitleSpriteAttributeQueuePtr+0.w
;     sta @blockInstr_op+1.w
;     lda currentSubtitleSpriteAttributeQueuePtr+1.w
;     sta @blockInstr_op+2.w
;     -:
;       ; newZpFreeReg was set to current queue in
;       ; offsetActiveSubtitleQueuePatternNum
; ;       lda (newZpFreeReg),Y
; ;       sta $0002.w
; ;       iny
; ;       lda (newZpFreeReg),Y
; ;       sta $0003.w
; ;       iny
;       @blockInstr_op:
;       tia $0000,$0002,$0008
;       
;       lda #8
;       clc
;       adc @blockInstr_op+1.w
;       sta @blockInstr_op+1.w
;       cla
;       adc @blockInstr_op+2.w
;       sta @blockInstr_op+2.w
;       
; ;       cpy currentSubtitleSpriteAttributeQueueSize.w
; ;       bne -
;       dey
;       bne -
;     
;     ; force SAT->SATB transfer
; ;     jsr boot.jmp_callBios
; ;     bit EX_SPRDMA.w
;     st0 #$13
;     st1 #<$7F00
;     st2 #>$7F00
;     
;     ; move to equivalent position in sprite alloc array
;     ; (currentSpriteAllocArrayOffset is deliberately left at its original
;     ; value to avoid overwriting the data we just copied)
; ;     lda #<spriteAllocArray_afterSpecialSceneTransition
; ;     sta spriteAllocArrayBase+0.w
; ;     lda #>spriteAllocArray_afterSpecialSceneTransition
; ;     sta spriteAllocArrayBase+1.w
;     
;     rts
;   
;   ; A = amount
;   offsetActiveSubtitleQueuePatternNum:
;     asl
;     sta @op+1.w
;     stz @op2+1.w
;     bcc +
;       inc @op2+1.w
;     +:
;     
;     lda currentSubtitleSpriteAttributeQueueSize.w
;     beq @done
;     
;     lda currentSubtitleSpriteAttributeQueuePtr+0.w
;     sta newZpFreeReg+0.b
;     lda currentSubtitleSpriteAttributeQueuePtr+1.w
;     sta newZpFreeReg+1.b
;     ldy #4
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
;       bcs @done
;       tay
;       
;       cmp currentSubtitleSpriteAttributeQueueSize.w
;       bcc -
;     @done:
;     rts
; .ends
; 
; ;============================
; ; stop the game from screwing with unused tilemap area for no reason
; ; when we're using it for graphics data
; ;============================
; 
; makeOverwriteSection "readback update check 1",auto_sceneMainBank,$6D7B
;   jmp doReadbackUpdateCheck1
; .ends
; 
; makeAppendSection "readback update check 2","scene extra code"
;   doReadbackUpdateCheck1:
;     ; make up work
;     sta $6DC9.w
;     stz $00.b
;     
;     ; if we're about to screw with vram pointlessly in the atolshan+karschwal
;     ; scene, don't do it!
;     lda dspOnOffCounter.w
;     cmp #$3F
;     bne +
; ;       lda $10.b
; ;       cmp #<$0B85
; ;       bne +
; ;       lda $11.b
; ;       cmp #>$0B85
; ;       bne +
; 
; ;       lda $10.b
; ;       sec
; ;       sbc #<$0800
; ;       lda $11.b
; ;       sbc #>$0800
; ;       bcs +
;       lda $11.b
;       cmp #$08
;       bcc +
;         rts
;     +:
;     
;     ; make up work
;     jmp $6D80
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
  
  spriteAllocArray_guards:
    .db $1C8 / 2
    .db $1CA / 2
    .db $1CC / 2
    .db $1CE / 2
    .db $1D0 / 2
    .db $1D2 / 2
    .db $1D4 / 2
    .db $1D6 / 2
    .db $1D8 / 2
    .db $1DA / 2
    .db $1DC / 2
    .db $1DE / 2
    .db $1E0 / 2
    .db $1E2 / 2
    .db $1E4 / 2
    .db $1E6 / 2
    .db $1E8 / 2
    .db $1EA / 2
    .db $1EC / 2
    .db $1EE / 2
    .db $1F0 / 2
    .db $1F2 / 2
    .db $1F4 / 2
    .db $1F6 / 2
    .db $1F8 / 2
    .db $1FA / 2
    ; array terminator
    .dw $FFFF
  
  spriteAllocArray_haslamTurn1:
;     SCENE_makeSpriteAllocArray_byRange \
;       $024,$028,\
;       $034,$03A
;     SCENE_makeSpriteAllocArray_byRange \
;       $024,$02A,\
;       $034,$03A
    SCENE_makeSpriteAllocArray_byRange \
      $024,$028,\
      $034,$03A,\
      $022,$024
  
  spriteAllocArray_haslamTurn2:
    SCENE_makeSpriteAllocArray_byRange \
      $03A,$040
  
  spriteAllocArray_atolVendi1:
    SCENE_makeSpriteAllocArray_byRange \
      $1EA,$1FC,\
      $01C,$020,\
      $03C,$040,\
      $094,$0AC
  
  ; this is really a subset of the above array, and could be optimized by
  ; pointing into the middle of that sequence.
  ; but we don't need the space, so it's not worth wasting time on.
  spriteAllocArray_atolVendi2:
    SCENE_makeSpriteAllocArray_byRange \
      $01C,$020,\
      $03C,$040,\
      $094,$0AC
  
  spriteAllocArray_atolVendi3:
;     SCENE_makeSpriteAllocArray_byRange \
;       $1EC,$1FC,\
;       $01C,$020,\
;       $03C,$040,\
;       $094,$0AC
    SCENE_makeSpriteAllocArray_byRange \
      $1EC,$1FC,\
      $03C,$040,\
      $094,$0AC
  
  spriteAllocArray_atolVendi4:
    SCENE_makeSpriteAllocArray_byRange \
      $1EA,$1FC,\
      $01C,$020,\
      $03C,$040,\
      $180,$190,\
      $094,$0AC
  
;   nullTile:
;     .rept $20
;       .db $00
;     .endr
  
  turnSpritesOff:
    rmb6 CRL_M.b
    rts
  
  turnSpritesOn:
    smb6 CRL_M.b
    rts
  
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
    
    ; wait for cd audio to start
    SYNC_varTime 2 $00
  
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
    
    cut_waitForFrameMinSec 0 15.595-1.000
    
    ; "an ambush"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_2.bin"
    cut_waitForFrameMinSec 0 15.595
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 16.922
    cut_subsOff
    
    ; "what are you doing!?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_5.bin"
    cut_waitForFrameMinSec 0 22.975
    cut_swapAndShowBuf
    
      ; "tamrin!"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2082_7.bin"
    cut_waitForFrameMinSec 0 24.899
    cut_subsOff
    
    cut_waitForFrameMinSec 0 25.523
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 25.523+1.500
    cut_subsOff
    
    cut_waitForFrameMinSec 0 35.782-1.000
    
    ; "this crest"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_10.bin"
    cut_waitForFrameMinSec 0 35.782
    cut_swapAndShowBuf
    
      ; "somebody!"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2082_11.bin"
    cut_waitForFrameMinSec 0 37.734
    cut_subsOff
    
    cut_waitForFrameMinSec 0 39.154
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 42.784
    cut_subsOff
  
    ; "huh"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_13.bin"
    cut_waitForFrameMinSec 0 45.173
    cut_swapAndShowBuf
  
    ; "what are they"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_14.bin"
    cut_waitForFrameMinSec 0 46.603
    cut_swapAndShowBuf
  
    ; "the soldiers are"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_15.bin"
    cut_waitForFrameMinSec 0 48.378
    cut_swapAndShowBuf
    
      ; "what're they talking about"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2082_16.bin"
;     cut_waitForFrameMinSec 0 50.362
;     cut_subsOff
    
    cut_waitForFrameMinSec 0 50.913
    cut_swapAndShowBuf
  
    ; "these guys"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_17.bin"
    cut_waitForFrameMinSec 0 52.718
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 54.025
    cut_subsOff
  
    cut_waitForFrameMinSec 1 5.758-2.000
    
    ; "my warmest greetings"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_18.bin"
    cut_waitForFrameMinSec 1 5.758
    cut_swapAndShowBuf
  
    ; "lady fiaru"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_19.bin"
    cut_waitForFrameMinSec 1 8.426
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 11.910
    cut_subsOff
  
    ; "fiaru?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_20.bin"
    cut_waitForFrameMinSec 1 13.450
    cut_swapAndShowBuf
  
    ; "strati?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_21.bin"
    cut_waitForFrameMinSec 1 15.082
    cut_swapAndShowBuf
  
    ; "what are you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_22.bin"
    cut_waitForFrameMinSec 1 17.080
    cut_swapAndShowBuf
  
    ; "i'm..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_23.bin"
    cut_waitForFrameMinSec 1 20.030
    cut_swapAndShowBuf
    
      ; "the crest on"
      SCENE_spriteFloodOn
      cut_startNewString -1
      .incbin "out/script/scene/scene_2082_24.bin" READ 12
    cut_waitForFrameMinSec 1 21.197
    cut_subsOff
  
;     SCENE_addString "out/script/scene/scene_2082_24.bin"
    .incbin "out/script/scene/scene_2082_24.bin" SKIP 12
    .db sceneOp_finishCurrentLine
    
    ; blackout before tiridates closeup
    ; FIXME: can probably just turn this into a tile overlay and get rid
    ; of the sub window
    ; (scene is completely static and i'm not sure why they didn't do this to
    ; begin with)
    ; and now done!
;     SCENE_waitForDspOnOffCounter $25
;     SCENE_showSubWindow
    SCENE_waitForDspOnOffCounter $26
    .rept 5 INDEX count
      SCENE_writeVramFromRsrcBlock $68+auto_baseDataBlockOffset,metabank_scene_2082_rsrc1a,{"grpPatch1_map_line{count}"},1,$40,$0000+((23+count)*$40)+(0)
    .endr
    
    cut_waitForFrameMinSec 1 22.352
    cut_swapAndShowBuf
  
    ; "i welcome you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_25.bin"
    cut_waitForFrameMinSec 1 26.950
    cut_swapAndShowBuf
  
    ; "o lawful heir"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_26.bin"
    cut_waitForFrameMinSec 1 29.453
    cut_swapAndShowBuf
    
    SCENE_spriteFloodOff
    
    ; blackout after tiridates closeup
;     SCENE_waitForDspOnOffCounter $27
;     SCENE_hideSubWindow
    
    cut_waitForFrameMinSec 1 33.322
    cut_subsOff
    
    ;==========================
    ; part 2
    ;==========================
    
    ; wait for cd audio to start
    SYNC_varTime 4 $00
    
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_2082_rsrc2a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_2082_rsrc2a,metabank_scene_2082_rsrc2d
  subtitleScript_part2_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_2082_rsrc2a,subtitleScript_part3_start,subtitleScript_part3_end
    
    ; HACK: unfortunately, this long segment of contiguous dialogue
    ; needs to end with a specific pattern alignment that will place the
    ; final line at 1EC-1FC, so it can continue being displayed as we
    ; continue into a more complex scene with less space available.
    ; i've simply set up an allocation array with the necessary rotation
    ; applied to get the result we want.
    ; any alteration to the dialogue between here and the next sub-off command
    ; will require a corresponding change to the allocation array.
    ; (actually, we've gotten lucky and the necessary rotation for this
    ; exact set of dialogue is, by pure coincidence, no rotation at all)
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    SCENE_setSpriteAllocArrayBase spriteAllocArray_guards
  
    ; "man, to think that"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_28.bin"
    cut_waitForFrameMinSec 0 2.084
    cut_swapAndShowBuf
  
    ; "i bet they'll"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_29.bin"
    cut_waitForFrameMinSec 0 5.707
    cut_swapAndShowBuf
  
    ; "if lady fiaru"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_30.bin"
    cut_waitForFrameMinSec 0 8.521
    cut_swapAndShowBuf
  
    ; "we horus will"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2082_31.bin"
;     cut_waitForFrameMinSec 0 10.313
;     cut_swapAndShowBuf
  
    ; "like lord tiridates said"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_31.bin"
    cut_waitForFrameMinSec 0 12.609
    cut_swapAndShowBuf
  
    ; "the restoration of"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_32.bin"
;     cut_waitForFrameMinSec 0 14.752
    cut_waitForFrameMinSec 0 16.352
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 19.126
    cut_subsOff
    
    ;==========================
    ; haslam turn scene
    ;==========================
    
    ; blackout before falna/haslam scene
    SCENE_waitForDspOnOffCounter $2F
    SCENE_showSubWindow
    SCENE_waitForDspOnOffCounter $30
    
    ; uninhibit sprite clear and refresh
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$00
    
    cut_waitForFrameMinSec 0 27.686-1.500
  
    ; "i wonder how long"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_35.bin"
    cut_waitForFrameMinSec 0 27.686
    cut_swapAndShowBuf
    
      ; "who knows"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2082_36.bin"
    cut_waitForFrameMinSec 0 29.943
    cut_subsOff
    
;     cut_waitForFrameMinSec 0 30.613-1.000
    
    cut_waitForFrameMinSec 0 30.613
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_haslamTurn1
    
      ; "when we're locked up"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2082_37.bin"
    cut_waitForFrameMinSec 0 30.613+1.500
    cut_subsOff
    
    cut_waitForFrameMinSec 0 33.427
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_haslamTurn2
    ; "hell if i know"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_38.bin"
    
    cut_waitForFrameMinSec 0 36.001
    cut_swapAndShowBuf
    
    ; restore tilemap
;     SCENE_writeVramFromRsrcBlock $68+auto_baseDataBlockOffset,metabank_scene_2082_rsrc2a,"haslamTurnTilemapPatch1",1,($800-$700),$700
;     SCENE_writeVramFromRsrcBlock $68+auto_baseDataBlockOffset,metabank_scene_2082_rsrc2a,"haslamTurnTilemapPatch2",1,($E80-$D00),$D00
    SCENE_writeVramFromRsrcBlock $68+auto_baseDataBlockOffset,metabank_scene_2082_rsrc2a,"haslamTurnTilemapPatch1",numHaslamTilemapPatchSegments,(($E80-$700)*2)/numHaslamTilemapPatchSegments,$700
    
    ; - write data for first half of line to 700-800 (sprites 24-28)
    ;   and D00-E80 (sprites 34-3A)
    ; - modify mid-line tilemap transfer not to overwrite those areas
    ; - write second half of line to E80-1000 (sprites 3A-40)
    ; - display second half, then overwrite 700-800 and D00-E80 with
    ;   the needed tilemap data for the animation
    ; - once the animation has begun and the initial frame is no longer
    ;   displayed, overwrite 0-100 with empty data to form a blank SAT
    ;   so the subtitles can be shut off during the blackout period
    ;   - ...wait, why bother? just turn off sprites at whatever point
    ;     the subtitles need to go away during the blackout.
    ;     next scene doesn't use sprites, and even if it did, they get turned
    ;     back on automatically (i think).
    
;     cut_waitForFrameMinSec 0 36.861
    
    ; blackout after falna/haslam scene
    SCENE_waitForDspOnOffCounter $31
    SCENE_hideSubWindow
    
    cut_waitForFrameMinSec 0 37.362
    cut_callRoutine turnSpritesOff
    cut_subsOff
    
    ; end of blackout before fist
    SCENE_waitForDspOnOffCounter $32
    ; HACK: see hack for this scene in scene_std which specifically disables
    ; sprites when starting this subscene.
    ; enable them now.
    ; this avoids a 1-frame glitch from the game using the dirty sprite table.
    cut_callRoutine turnSpritesOn
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    cut_waitForFrameMinSec 0 41.476-1.000
    
    ; "check your temper"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_39.bin"
    cut_waitForFrameMinSec 0 41.476
    cut_swapAndShowBuf
    
    ; "you're only wasting"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_40.bin"
    cut_waitForFrameMinSec 0 43.646
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 46.042
    cut_subsOff
    
    ; "stop!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_42.bin"
    cut_waitForFrameMinSec 0 55.227
    cut_swapAndShowBuf
    
    ; load new script data
    cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_2082_rsrc2a,metabank_scene_2082_rsrc2d
  subtitleScript_part3_start:
    cut_waitForFrameMinSec 0 55.227+1.500
    cut_subsOff
    
    ; blackout before atolshan+vendidad 1
    SCENE_waitForDspOnOffCounter $3B
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1EA_1FC
    SCENE_setSpriteAllocArrayBase spriteAllocArray_atolVendi4
    
    cut_waitForFrameMinSec 0 59.058
    
    ; "vendidad"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_44.bin"
    cut_waitForFrameMinSec 1 0.058
    cut_swapAndShowBuf
    
      ; "here in the"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2082_45.bin"
    cut_waitForFrameMinSec 1 0.058+1.500
    cut_subsOff
    
    cut_waitForFrameMinSec 1 2.594
    cut_swapAndShowBuf
    
    ; "the effect of"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_46.bin"
    cut_waitForFrameMinSec 1 4.906
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 8.177
    cut_subsOff
    
    cut_waitForFrameMinSec 1 9.448-1.000
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_atolVendi2
    
    ; "if you were"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_48.bin"
    cut_waitForFrameMinSec 1 9.448
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_atolVendi1
    
    ; "your body would"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_49.bin"
    cut_waitForFrameMinSec 1 12.189
    cut_swapAndShowBuf
    
;     cut_waitForFrameMinSec 1 16.980
;     cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    ; "but..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_50.bin"
    cut_waitForFrameMinSec 1 16.980
    cut_swapAndShowBuf
    
      SCENE_setSpriteAllocArrayBase spriteAllocArray_atolVendi3
    
      ; "i awaited"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2082_52.bin"
    cut_waitForFrameMinSec 1 19.555
    cut_subsOff
    
    cut_waitForFrameMinSec 1 20.750
    cut_swapAndShowBuf
    
    ; "you must believe"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_53.bin"
    cut_waitForFrameMinSec 1 25.952
    cut_swapAndShowBuf
    
    ; "in your destiny"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_54.bin"
    cut_waitForFrameMinSec 1 27.804
    cut_swapAndShowBuf
    
    ; "and in your"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_55.bin"
    cut_waitForFrameMinSec 1 30.017
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 33.398
    cut_subsOff
    
    ; "tamrin"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2082_56.bin"
    cut_waitForFrameMinSec 1 37.055
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 37.055+1.500
    cut_subsOff
    
    cut_terminator
  subtitleScript_part3_end:
.ends

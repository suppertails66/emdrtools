;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_2382"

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


; we need around 256 bytes for resources which absolutely must go in main
; (mostly raster interrupt handler and associated resources).
; we can make room for this by putting our new credits code in the extra
; bank.
; old credits routines
; unbackgroundMetabank "scene_2382_main", $7BAF, $7CAE
; oh, it appears that by great fortune, this whole block of credits-related
; stuff is either unused or will be disused in the translation
; (custom glyph data, etc.), so let's just ditch that
unbackgroundMetabank "scene_2382_main", $7DC8, $7F29

; preloaded data block
unbackgroundMetabank "scene_2382_rsrc0a", $0800, $1FFF
unbackgroundMetabank "scene_2382_rsrc0a", $4100, $7FFF
; fillWithFF metabank_scene_2382_rsrc0a,$8000,$FFFF
unbackgroundMetabank "scene_2382_rsrc0b", $5E80, $7FFF

unbackgroundMetabank "scene_2382_rsrc1d", $4000, $7FFF
fillWithFF metabank_scene_2382_rsrc1d,$8000,$FFFF

;==============================================================================
; top-level defines
;==============================================================================

.define kerning_runLenBase 3

;==============================================================================
; memory
;==============================================================================

.define credits_compBuf $2CDD

;==============================================================================
; routines
;==============================================================================

;==============================================================================
; resources
;==============================================================================

;============================
; 
;============================

; product of these two numbers must be greater than size of any file to be loaded
.define numPreSubLoadSegs 8
.define bytesPerPreSubLoadSeg $180

makeSemiSuperfreeSection "scene_2382 prerendered subs 1",metabank_scene_2382_rsrc0a,metabank_scene_2382_rsrc0b
  importData_split "out/grp/scene2382_subs_0.bin","preSub_0_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg
  importData_split "out/grp/scene2382_subs_1.bin","preSub_1_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg
  importData_split "out/grp/scene2382_subs_7.bin","preSub_7_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg
;   preSub_99_grp_0:
;   .incbin "out/grp/scene2382_subs_99.bin"
.ends

makeSemiSuperfreeSection "scene_2382 prerendered subs 2",metabank_scene_2382_rsrc0a,metabank_scene_2382_rsrc0b
  preSub_0_map_0:
  .incbin "out/maps/scene2382_subs_0.bin"
  preSub_1_map_0:
  .incbin "out/maps/scene2382_subs_1.bin"
  preSub_7_map_0:
  .incbin "out/maps/scene2382_subs_7.bin"
;   preSub_99_map_0:
;   .incbin "out/maps/scene2382_subs_99.bin"
.ends

;============================
; 
;============================

makeSemiSuperfreeSection "scene_2382 credits rsrc",metabank_scene_2382_rsrc1a,metabank_scene_2382_rsrc1d
  ; NOTE: this block must be <= 0x2001 bytes in size
;   .block "creditsFontDataBlock"
  creditsFontDataBlock_start:
    kerningTable_index:
      .incbin "out/font/tall/kerning_index.bin"
    kerningTable_data:
      .incbin "out/font/tall/kerning_data.bin"
    creditsFont_width:
      .incbin "out/font/tall/width.bin"
    creditsFont_data:
      .incbin "out/font/tall/font.bin"
  creditsFontDataBlock_end:
;   .endb
.ends

.if (creditsFontDataBlock_end-creditsFontDataBlock_start) > $2001
  .fail "Bad creditsFontDataBlock size: max is $2001. Actual size would be printed here, but wla-dx somehow cannot do that despite the fact that it clearly knows the result, since this assertion got triggered in the first place: ",HEX (creditsFontDataBlock_end-creditsFontDataBlock_start),"\n"
.endif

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

makeOverwriteSection "ad_play sync 1",auto_sceneMainBank,$66CB
  jsr doAdPlaySync
.ends

; makeFreeSection "ad_play sync 2",auto_sceneMainBank
makeAppendSection "ad_play sync 2","scene extra code"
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

makeOverwriteSection "ad_cplay sync 1",auto_sceneMainBank,$66D5
  jsr doAdCplaySync
.ends

;============================
; don't clear all of vram when this would overwrite subtitle graphics
;============================

makeOverwriteSection "doFullVramClear hack 1",\
    auto_sceneMainBank,(auto_doFullVramClear+($47C2-$47BE))
  jmp doScene2382FullVramClear
.ends

makeAppendSection "doFullVramClear hack 2","scene extra code"
  doScene2382FullVramClear:
    ; make up work (set high byte of clear size)
    lda #$80
    sta $11.b
    
    lda dspOnOffCounter.w
;     cmp #$33
;     beq @doSmallClear
;     cmp #$2D
;     beq @doSmallClear
;     cmp #$1B
;     beq @doSmallClear
    ; final scene
    cmp #$2E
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

; makeFreeSection "special scene pattern load 2",auto_sceneMainBank
makeAppendSection "special scene pattern load 2","scene extra code"
  doSpecialScenePatternLoadCheck:
    lda dspOnOffCounter.w
    
    ; atolshan+tamrin sprite patch
    ; (used in two different scenes)
    cmp #$26
    beq @doAtolTamSpriteCheck
    cmp #$20
    beq @doAtolTamSpriteCheck
    cmp #$1C
    bne +
    @doAtolTamSpriteCheck:
    lda $11.b
    bne +
    lda $10.b
    cmp #$20
    bne +
      lda #<($0020-$04)
      sta $10.b
      lda #>($0020-$04)
      sta $11.b
      bra @done
    +:
    
    ; emerald dragon turning to mountain
    cmp #$2C
    bne +
    lda $11.b
    cmp #$01
    bne +
    lda $10.b
    cmp #$68
    bne +
      lda #<($0168-$60)
      sta $10.b
      lda #>($0168-$60)
      sta $11.b
      bra @done
    +:
    
    @done:
    jmp auto_writeVramPatternData+($4771-$4771)
.ends

;============================
; dragon overlay sprites
;============================

makeOverwriteSection "dragon horiz left sprite def 1",auto_sceneMainBank,$674F,$96
  ; in all cases, we are interchanging arguments to place the base last,
  ; so its sprites will be the ones dropped
  .db $02
  .dw $68A7,$0000,$0000
  .dw dragonHorizLeftBaseSpriteDef,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $6945,$0000,$0000
  .dw dragonHorizLeftBaseSpriteDef,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $69E9,$0000,$0000
  .dw dragonHorizLeftBaseSpriteDef,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $6A9F,$0000,$0000
  .dw $68A7,$0000,$0000
  .dw dragonHorizLeftBaseSpriteDef,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $6AAF,$0000,$0000
  .dw $68A7,$0000,$0000
  .dw dragonHorizLeftBaseSpriteDef,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $6AA7,$0000,$0000
  .dw $68A7,$0000,$0000
  .dw dragonHorizLeftBaseSpriteDef,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $6AA7,$0000,$0000
  .dw $6B4F,$0000,$0000
  .dw dragonHorizLeftBaseSpriteDef,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $6AA7,$0000,$0000
  .dw $6AB7,$0000,$0000
  .dw dragonHorizLeftBaseSpriteDef,$0000,$0000
  .dw $0000
.ends

makeOverwriteSection "dragon horiz left overlay sprites 1",auto_sceneMainBank,$67E5,$C2
  dragonHorizLeftBaseSpriteDef:
  ; 2b pattern offset (pre-offset to the left by 1 bit)
  ; 1b y (signed)
  ; 1b x (signed)
  ; 2b attributes
  .db $0A,$01,$D0,$B0,$10,$00
  .db $00,$01,$B0,$A0,$11,$00
  .db $D0,$00,$80,$90,$10,$00
  .db $18,$00,$80,$A0,$11,$00
  .db $C6,$00,$A0,$B0,$00,$00
  .db $C8,$00,$20,$40,$10,$00
  .db $C0,$00,$00,$70,$00,$00
  .db $CA,$00,$20,$70,$10,$00
  .db $E0,$00,$00,$50,$31,$00
  .db $00,$00,$80,$00,$31,$00
  .db $90,$00,$C0,$C0,$30,$00
  .db $96,$00,$A0,$90,$00,$00
  .db $70,$00,$C0,$60,$31,$00
  .db $50,$00,$C0,$40,$31,$00
  .db $26,$00,$80,$60,$00,$00
  .db $26,$00,$80,$50,$00,$00
  .db $26,$00,$10,$70,$00,$02
  .db $26,$00,$80,$40,$00,$00
  .db $26,$00,$A0,$30,$00,$00
  .db $26,$00,$A0,$20,$00,$00
  .db $2C,$00,$B0,$20,$01,$00
  .db $20,$00,$80,$20,$11,$00
  .db $92,$00,$90,$80,$00,$00
  .db $30,$00,$C0,$20,$11,$00
;   .db $D2,$00,$40,$50,$10,$00
;   .db $F0,$00,$40,$60,$11,$00
  .db $B0,$00,$C0,$E0,$11,$00
  .db $A0,$00,$80,$E0,$31,$00
  .db $80,$00,$80,$C0,$31,$00
  .db $10,$00,$C0,$00,$11,$00
  .db $60,$00,$80,$60,$31,$00
  .db $40,$00,$80,$40,$31,$00
  
  .db $D2,$00,$40,$50,$10,$00
  .db $F0,$00,$40,$60,$11,$00
  .db $FF,$FF
.ends

;============================
; dragon mountain overlay
;============================

makeOverwriteSection "dragon mountain sprite def 1",auto_sceneMainBank,$76E4,$2D
  ; in all cases, we are interchanging arguments to place the base last,
  ; so its sprites will be the ones dropped
  .db $02
;   .dw dragonMountainBaseSpriteDef1,$0000,$0000
;   .dw dragonMountainBaseSpriteDef2,$0000,$0000
  .dw dragonMountainBaseSpriteDef2,$0000,$0000
  .dw dragonMountainBaseSpriteDef1,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $7871,$0000,$0000
  .dw $78B5,$0000,$0000
  .dw $0000
  
  .db $02
  .dw $7965,$0000,$0000
  .dw $7985,$0000,$0000
  .dw $0000
.ends

makeOverwriteSection "dragon mountain overlay sprites 1",auto_sceneMainBank,$7711,$C2
  dragonMountainBaseSpriteDef1:
  ; 2b pattern offset (pre-offset to the left by 1 bit)
  ; 1b y (signed)
  ; 1b x (signed)
  ; 2b attributes
  .db $0A,$01,$D0,$40,$18,$00
  .db $00,$01,$B0,$40,$19,$00
  .db $D0,$00,$80,$60,$18,$00
  .db $18,$00,$80,$40,$19,$00
  .db $C6,$00,$A0,$40,$08,$00
  .db $C8,$00,$20,$B0,$18,$00
  .db $C0,$00,$00,$80,$08,$00
  .db $CA,$00,$20,$80,$18,$00
  .db $E0,$00,$00,$90,$39,$00
  .db $00,$00,$80,$E0,$39,$00
  .db $90,$00,$C0,$30,$38,$00
  .db $96,$00,$A0,$60,$08,$00
  .db $70,$00,$C0,$80,$39,$00
  .db $50,$00,$C0,$A0,$39,$00
  .db $26,$00,$80,$90,$08,$00
  .db $26,$00,$80,$B0,$08,$00
  .db $26,$00,$10,$80,$08,$02
  .db $26,$00,$80,$A0,$08,$00
  .db $26,$00,$A0,$C0,$08,$00
  .db $26,$00,$A0,$D0,$08,$00
  .db $2C,$00,$B0,$C0,$09,$00
  .db $20,$00,$80,$C0,$19,$00
  .db $92,$00,$90,$70,$08,$00
  .db $30,$00,$C0,$C0,$19,$00
;   .db $D2,$00,$40,$A0,$18,$00
;   .db $F0,$00,$40,$80,$19,$00
  .db $B0,$00,$C0,$00,$19,$00
  .db $A0,$00,$80,$00,$39,$00
  .db $80,$00,$80,$20,$39,$00
  .db $10,$00,$C0,$E0,$19,$00
  .db $60,$00,$80,$80,$39,$00
  .db $40,$00,$80,$A0,$39,$00
  
  .db $D2,$00,$40,$A0,$18,$00
  .db $F0,$00,$40,$80,$19,$00
  .db $FF,$FF
.ends

makeOverwriteSection "dragon mountain overlay sprites 2",auto_sceneMainBank,$77D3,$9E
  dragonMountainBaseSpriteDef2:
  ; 2b pattern offset (pre-offset to the left by 1 bit)
  ; 1b y (signed)
  ; 1b x (signed)
  ; 2b attributes
  .db $C4,$00,$10,$B0,$08,$00
  .db $3C,$00,$E0,$E0,$09,$00
  .db $26,$00,$00,$F0,$08,$00
  .db $26,$00,$00,$E0,$08,$00
  .db $68,$01,$10,$F0,$08,$00
  .db $68,$01,$10,$00,$08,$00
  .db $2C,$01,$10,$D0,$09,$00
  .db $3A,$00,$00,$C0,$08,$00
  .db $28,$00,$00,$40,$09,$00
  .db $C2,$00,$F0,$60,$08,$00
  .db $26,$00,$00,$B0,$08,$02
  .db $9A,$00,$E0,$20,$18,$00
  .db $26,$00,$E0,$C0,$08,$03
  .db $26,$00,$F0,$C0,$08,$03
  .db $BC,$00,$F0,$40,$09,$00
  .db $B8,$00,$E0,$00,$09,$00
  .db $38,$00,$E0,$D0,$08,$00
  .db $62,$01,$00,$D0,$08,$00
  .db $60,$01,$F0,$D0,$08,$00
  .db $4C,$01,$10,$C0,$08,$00
  .db $48,$01,$10,$10,$09,$00
  .db $28,$01,$10,$30,$09,$00
  .db $44,$01,$00,$00,$09,$00
  .db $24,$01,$00,$20,$09,$00
  .db $40,$01,$F0,$E0,$09,$00
  .db $20,$01,$F0,$00,$09,$00
  .db $FF,$FF
.ends

;============================
; end overlay sprites
;============================

makeOverwriteSection "end overlay sprite def 1",auto_sceneMainBank,$7A1F,$D
  ; type flag, or maybe subsection count?
  .db $02
  
  ; invert order of drawing so that last sprites from def 1 are dropped
  
  ; src data
;   .dw endOverlaySpriteDef1
  .dw endOverlaySpriteDef2
  ; ?
  .db $00,$00,$00,$00
  
  ; src data
;   .dw endOverlaySpriteDef2
  .dw endOverlaySpriteDef1
  ; ?
  .db $00,$00,$00,$00
  
  ; probably another 2 bytes of data after this?
.ends

  ; sub window allows us to drop the following for a 1-sprite gain each:
  ; - 190-194
  ; - 174+176?
  ; - 1A0-1A4
  ; - 1B0+1B2?
  ; which is enough for one full subtitle line, which should suffice.
  ; sprites here are based at sprite $140 (vram $5000).

makeOverwriteSection "end overlay sprites 1",auto_sceneMainBank,$7A2E,$C2
  endOverlaySpriteDef1:
  ; 2b pattern offset (pre-offset to the left by 1 bit)
  ; 1b y (signed)
  ; 1b x (signed)
  ; 2b attributes
;   .db $E8,$00,$A0,$C0,$10,$02
;   .db $E2,$00,$80,$D0,$30,$02
;   .db $E0,$00,$40,$C0,$10,$02
;   .db $C0,$00,$40,$A0,$11,$02
;   .db $A0,$00,$40,$80,$11,$02
;   .db $90,$00,$C0,$40,$31,$02
;   .db $80,$00,$80,$40,$31,$02
;   .db $60,$00,$80,$20,$31,$02
;   .db $70,$00,$C0,$20,$31,$02
;   .db $58,$00,$00,$50,$11,$02
;   .db $50,$00,$00,$30,$11,$02
;   .db $4A,$00,$40,$20,$10,$02
;   .db $48,$00,$40,$D0,$10,$01
;   .db $48,$00,$00,$A0,$10,$00
;   .db $40,$00,$20,$B0,$11,$01
;   .db $40,$00,$20,$80,$11,$00
;   .db $30,$00,$20,$30,$31,$01
;   .db $30,$00,$00,$10,$31,$00
;   .db $20,$00,$00,$F0,$31,$01
;   .db $20,$00,$00,$D0,$31,$00
;   .db $18,$00,$F0,$D0,$01,$01
;   .db $18,$00,$F0,$B0,$01,$00
;   .db $14,$00,$F0,$90,$01,$01
;   .db $14,$00,$E0,$A0,$01,$00
;   .db $10,$00,$D0,$80,$01,$01
;   .db $0A,$00,$C0,$A0,$10,$01
;   .db $0A,$00,$B0,$90,$10,$00
;   .db $02,$00,$80,$C0,$10,$01
;   .db $02,$00,$80,$A0,$10,$00
;   .db $10,$00,$80,$80,$01,$00
;   .db $00,$00,$90,$B0,$30,$01
;   .db $00,$00,$90,$80,$30,$00
;   .db $FF,$FF
  .db $E8,$00,$A0,$C0,$10,$02
  .db $E2,$00,$80,$D0,$30,$02
;   .db $E0,$00,$40,$C0,$10,$02
;   .db $C0,$00,$40,$A0,$11,$02
;   .db $A0,$00,$40,$80,$11,$02
  .db $90,$00,$C0,$40,$31,$02
  .db $80,$00,$80,$40,$31,$02
  .db $60,$00,$80,$20,$31,$02
  .db $70,$00,$C0,$20,$31,$02
  .db $58,$00,$00,$50,$11,$02
  .db $50,$00,$00,$30,$11,$02
  .db $4A,$00,$40,$20,$10,$02
  .db $48,$00,$40,$D0,$10,$01
  .db $48,$00,$00,$A0,$10,$00
  .db $40,$00,$20,$B0,$11,$01
  .db $40,$00,$20,$80,$11,$00
  .db $30,$00,$20,$30,$31,$01
  .db $30,$00,$00,$10,$31,$00
  .db $20,$00,$00,$F0,$31,$01
  .db $20,$00,$00,$D0,$31,$00
  .db $18,$00,$F0,$D0,$01,$01
  .db $18,$00,$F0,$B0,$01,$00
  .db $14,$00,$F0,$90,$01,$01
  .db $14,$00,$E0,$A0,$01,$00
  .db $10,$00,$D0,$80,$01,$01
  .db $0A,$00,$C0,$A0,$10,$01
  .db $0A,$00,$B0,$90,$10,$00
  .db $02,$00,$80,$C0,$10,$01
  .db $02,$00,$80,$A0,$10,$00
  .db $10,$00,$80,$80,$01,$00
  .db $00,$00,$90,$B0,$30,$01
  .db $00,$00,$90,$80,$30,$00
  
  .db $A0,$00,$40,$80,$11,$02
  .db $C0,$00,$40,$A0,$11,$02
  .db $E0,$00,$40,$C0,$10,$02
  .db $FF,$FF
.ends

makeOverwriteSection "end overlay sprites 2",auto_sceneMainBank,$7AF0,$9E
  endOverlaySpriteDef2:
  ; 2b pattern offset (pre-offset to the left by 1 bit)
  ; 1b y (signed)
  ; 1b x (signed)
  ; 2b attributes
;   .db $1C,$01,$D0,$B0,$00,$02
;   .db $60,$00,$40,$00,$11,$03
;   .db $60,$00,$40,$E0,$11,$03
;   .db $DE,$00,$80,$B0,$00,$02
;   .db $60,$00,$00,$70,$10,$03
;   .db $60,$00,$20,$70,$30,$03
;   .db $60,$00,$20,$50,$31,$03
;   .db $60,$00,$C0,$60,$01,$03
;   .db $60,$00,$80,$60,$31,$03
;   .db $B8,$00,$E0,$60,$11,$02
;   .db $B4,$00,$D0,$60,$01,$02
;   .db $1E,$01,$F0,$F0,$00,$02
;   .db $18,$01,$E0,$E0,$01,$02
;   .db $30,$01,$C0,$00,$31,$02
;   .db $10,$01,$C0,$E0,$11,$02
;   .db $20,$01,$80,$00,$31,$02
;   .db $00,$01,$80,$E0,$31,$02
;   .db $D8,$00,$20,$A0,$10,$02
;   .db $D2,$00,$A0,$A0,$10,$02
;   .db $D0,$00,$90,$90,$10,$02
;   .db $DA,$00,$F0,$80,$00,$02
;   .db $B0,$00,$E0,$80,$01,$02
;   .db $A8,$00,$00,$80,$11,$02
;   .db $C8,$00,$00,$B0,$11,$02
;   .db $F8,$00,$E0,$C0,$01,$02
;   .db $F0,$00,$C0,$C0,$11,$02
;   .db $FF,$FF
  .db $1C,$01,$D0,$B0,$00,$02
  .db $60,$00,$40,$00,$11,$03
  .db $60,$00,$40,$E0,$11,$03
  .db $DE,$00,$80,$B0,$00,$02
  .db $60,$00,$00,$70,$10,$03
  .db $60,$00,$20,$70,$30,$03
  .db $60,$00,$20,$50,$31,$03
  .db $60,$00,$C0,$60,$01,$03
  .db $60,$00,$80,$60,$31,$03
  .db $B8,$00,$E0,$60,$11,$02
  .db $B4,$00,$D0,$60,$01,$02
  .db $1E,$01,$F0,$F0,$00,$02
  .db $18,$01,$E0,$E0,$01,$02
  .db $30,$01,$C0,$00,$31,$02
  .db $10,$01,$C0,$E0,$11,$02
  .db $20,$01,$80,$00,$31,$02
  .db $00,$01,$80,$E0,$31,$02
  .db $D8,$00,$20,$A0,$10,$02
  .db $D2,$00,$A0,$A0,$10,$02
  .db $D0,$00,$90,$90,$10,$02
  .db $DA,$00,$F0,$80,$00,$02
  .db $B0,$00,$E0,$80,$01,$02
  .db $A8,$00,$00,$80,$11,$02
  .db $C8,$00,$00,$B0,$11,$02
  .db $F8,$00,$E0,$C0,$01,$02
  .db $F0,$00,$C0,$C0,$11,$02
  .db $FF,$FF
.ends

;============================
; credits text
;============================

; we're being lazy and just overwriting the original text in-place here.
; there's tons of extra room, so it should be fine even without compression.
makeOverwriteSection "credits text 1",metabank_scene_2382_rsrc1a,$4002,$1FFE
  .incbin "out/script/credits/credits_string.bin"
.ends

;============================
; credits
;============================

;=====
; init new lines
;=====

makeOverwriteSection "credits new line init 1",auto_sceneMainBank,$7D35
  jsr credits_doNewLineInit
.ends

; makeFreeSection "credits new line init 2",auto_sceneMainBank
makeAppendSection "credits new line init 2","scene extra code"
  credits_doNewLineInit:
    ; make up work
    sta $00.b
    
    ; clear comp and shift bufs
    clx
    cla
    -:
      sta credits_compBuf.w,X
      sta credits_shiftBuf.w,X
      inx
      cpx #32
      bne -
    ; reset x-pos, prev char, etc.
    sta credits_x.w
    sta credits_prevChar.w
    
    ; make up work
    cly
    rts
  
  credits_shiftBuf:
    .rept 32
      .db $00
    .endr
  credits_x:
    .db $00
  credits_prevChar:
    .db $00
.ends

;=====
; compose new section
;=====

makeOverwriteSection "credits new section 1",auto_sceneMainBank,$7D4D
  jmp credits_prepNewSection
.ends

; makeFreeSection "credits new section 2",auto_sceneMainBank
makeAppendSection "credits new section 2","scene extra code"
  credits_prepNewSection:
    ; move back to triggering codepoint
    dey
    
    jsr credits_doNewPatternSetup
    
    ; fill new comp buf
    jsr credits_fillCompBuf
    
    jsr credits_sendFilledBuf
    
    ; update remaining 16-pixel block count
    dec $00.b
    
    ; check if done (final char was terminator)
    lda ($8E),Y
    beq @flushCheck
    
    ; HACK: actually, we need to apply this if the NEXT character is the
    ; terminator too, because we're looping back around to the game's
    ; own terminator check.
    ; if we have content remaining and didn't hit the terminator, but
    ; will immediately hit it on the next loop, then we'll never get
    ; back to this code and the extra content will remain unprinted.
    iny
    lda ($8E),Y
    dey
    cmp #$00
    bne @notDone
    ; HACK: rrrrrrrrrgh
      jsr credits_doNewPatternSetup
      jsr credits_sendFilledBuf
      dec $00.b
      bra @notDone
    
    @flushCheck:
    ; if we've reached the end of the string, but didn't fully print
    ; all content (final subtraction of 16 wasn't 0 or negative),
    ; we have to do an additional transfer to finish
    lda credits_x.w
    beq @done
    bmi @done
      jsr credits_doNewPatternSetup
      jsr credits_sendFilledBuf
      ; update remaining 16-pixel block count
      dec $00.b
    @done:
    ; point to second byte of termination sequence
    iny
    jmp $7D6E
    
    @notDone:
    ; skip last handled char
    iny
    jmp $7D38
  
  credits_doNewPatternSetup:
    ; right side of old shift buf becomes left side of new comp buf;
    ; right side of new comp buf becomes empty
    clx
    -:
      lda credits_shiftBuf+1.w,X
      sta credits_compBuf+0.w,X
      stz credits_compBuf+1.w,X
      inx
      inx
      cpx #32
      bne -
    rts
  
  credits_sendFilledBuf:
    ; send filled buf to vram
    phy
      clx
      jsr $7DAE
      ldx #$01
      jsr $7DAE
      ldx #$10
      jsr $7DAE
      ldx #$11
      jsr $7DAE
    ply
    rts
  
  credits_fillCompBuf:
    @loop:
      ; done if upcoming char is terminator
      lda ($8E),Y
;       beq @doneNoSubtract
      beq @done
      
;       pha
      phy
        jsr credits_printChar
      ply
;       pla
;       sta credits_prevChar.w
      
      ; done if buffer filled
      lda credits_x.w
      cmp #16
      bcs @done
      
      ; note that Y is left pointing to the last character we encountered
      ; when the loop is broken, so the caller can check for the terminator
      iny
      bra @loop
    
    @done:
    ; subtract 16 from x.
    ; this may underflow at the end of the input;
    ; we want this to happen, because if it doesn't underflow, there's more
    ; content in the shift buffer that needs to be flushed before we finish.
    lda credits_x.w
    sec
    sbc #16
    sta credits_x.w
    @doneNoSubtract:
    rts
  
  ; A = codepoint
  credits_printChar:
    sta @baseCodepoint.w
    sta credits_prevChar.w
    ; pre-fetch next char for future kerning
    iny
      lda ($8E),Y
    dey
    sta @nextCodepoint.w
    
    ; load font banks
    tma #$10
    pha
    tma #$20
    pha
    ; HACK: we are implicitly assuming that all font data combined is
    ; contiguous starting from creditsFontDataBlock_start and <= 0x2001 bytes
    ; in size
    lda #$68+auto_baseDataBlockOffset+(((:creditsFontDataBlock_start)-metabank_scene_2382_rsrc1a)*8)+((creditsFontDataBlock_start/$2000)&$FF)
    tam #$10
    ina
    tam #$20
      ; convert codepoint to raw index
      makeSelfModifyingLda "@baseCodepoint",$00
      sec
      sbc #$20
      sta @rawIndex.w
      
      ; look up char data (16 bytes per slot)
      stz @fontCharOffsetHi.w
      .rept 4
        asl
        rol @fontCharOffsetHi.w
      .endr
      clc
      adc #<((creditsFont_data-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000)
      sta @fontLoad_op+1.w
      makeSelfModifyingLda "@fontCharOffsetHi",$00
      adc #>((creditsFont_data-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000)
      sta @fontLoad_op+2.w
      
      cly
      clx
      
      ; character goes to left half of buffer if x <= 4 or 12
      lda credits_x.w
      and #$07
      cmp #5
      bcc +
        inx
      +:
      
      -:
        @fontLoad_op:
        lda $0000.w,Y
        sta credits_shiftBuf.w,X
        inx
        inx
        iny
        cpy #16
        bne -
      
      ; shift according to current x
      lda credits_x.w
      and #$07
      beq @shiftDone
      tax
      cmp #5
      bcc @rightShift
      @leftShift:
        lda leftShiftInverseTable-5.w,X
        sta @leftShiftTarget.w
        clx
        -:
          stz credits_shiftBuf+0.w,X
          lda credits_shiftBuf+1.w,X
          makeSelfModifyingBra "@leftShiftTarget",$00
          .rept 3
            asl
            rol credits_shiftBuf+0.w,X
          .endr
          sta credits_shiftBuf+1.w,X
          
          inx
          inx
          cpx #32
          bne -
        bra @shiftDone
      @rightShift:
        lda rightShiftInverseTable-1.w,X
        sta @rightShiftTarget.w
        clx
        -:
          stz credits_shiftBuf+1.w,X
          lda credits_shiftBuf+0.w,X
          makeSelfModifyingBra "@rightShiftTarget",$00
          .rept 4
            lsr
            ror credits_shiftBuf+1.w,X
          .endr
          sta credits_shiftBuf+0.w,X
          
          inx
          inx
          cpx #32
          bne -
      @shiftDone:
      
      ; merge shift buffer with comp:
      ; - if x < 8, OR buffers together directly
      ; - if x >= 8, OR left side of shift with right side of comp
      clx
      lda credits_x.w
      cmp #8
      bcs @rightSideComp
      @leftSideComp:
        -:
          lda credits_shiftBuf+0.w,X
          ora credits_compBuf+0.w,X
          sta credits_compBuf+0.w,X
          inx
          cpx #32
          bne -
        bra @compDone
      @rightSideComp:
        -:
          lda credits_shiftBuf+0.w,X
          ora credits_compBuf+1.w,X
          sta credits_compBuf+1.w,X
          inx
          inx
          cpx #32
          bne -
      @compDone:
      
      ; apply width
      makeSelfModifyingLdx "@rawIndex",$00
      lda (creditsFont_width-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000.w,X
      clc
      adc credits_x.w
      sta credits_x.w
    
      ; pre-apply kerning between current and next characters
      ; (we need to do this last to ensure the buffer is actually filled to
      ; capacity)
      makeSelfModifyingLda "@nextCodepoint",$00
      jsr getCharKerning
      clc
      adc credits_x.w
      sta credits_x.w
    pla
    tam #$20
    pla
    tam #$10
    
    rts
  
  rightShiftInverseTable:
    .db $03*4,$02*4,$01*4,$00*4
  leftShiftInverseTable:
    .db $00*4,$01*4,$02*4
  
  ; A = current character
  ; ** BANK(S) CONTAINING FONT SHOULD ALREADY BE LOADED **
  ; returns A = kerning between previous and current characters
  getCharKerning:
    phx
    phy
      ; save current char
;       sta mainMem_scratchWord0_hi.w
      sta @currentChar.w
      
      ; zp_scratchWord1 = pointer to kerning index
;       lda fontKerningIndexLoTable.w,X
;       sta zp_scratchWord1+0.b
;       lda fontKerningIndexHiTable.w,X
;       sta zp_scratchWord1+1.b
      
      ; do nothing if prev char is unset (null)
      lda credits_prevChar.w
      beq @done_null
      ; convert to indexed form
      ; (codepoints are actually stored in the data raw, so we don't want this)
;      sec
;      sbc #fontBaseIndex
;      sta mainMem_scratchWord0_lo.w
      
      ; convert to indexed form
      makeSelfModifyingLda "@currentChar",$00
      ; do nothing if current char is unset (null)
      beq @done_null
      sec
      sbc #$20
      
      ; look up offset to kerning data from index and add to base position
      ; WARNING: we are implicitly limiting the maximum number of characters
      ; to 0x80 by doing this
      asl
      tay
      
      ; check if offset is 0xFFFF (no kerning with this character)
      lda (kerningTable_index-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000+0.w,Y
      and (kerningTable_index-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000+1.w,Y
      cmp #$FF
      beq @done_null
      
      lda (kerningTable_index-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000+0.w,Y
      clc
      adc #<((kerningTable_index-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000)
      sta @lookupBase_op+1.w
      sta @repeatBase_op+1.w
      lda (kerningTable_index-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000+1.w,Y
      adc #>((kerningTable_index-creditsFontDataBlock_start)+(creditsFontDataBlock_start&$1FFF)+$8000)
      sta @lookupBase_op+2.w
      sta @repeatBase_op+2.w
      
      ; X = default kerning = -1
      ldx #$FF
      cly
      @checkLoop:
        ; fetch next byte
;         lda (zp_scratchWord1.b),Y
        @lookupBase_op:
        lda $0000.w,Y
        iny
        
        ; check for 0xF0 == terminator
        ; if terminator, assume null kerning
        cmp #$F0
        beq @done_null
        bcc @notIncrement
          ; kerning += signed value.
          ; this should rarely be anything other than 0xFF, so it's probably
          ; not worth doing this calculation via proper arithmetic.
          -:
            dex
            ina
            bne -
          bra @checkLoop
        @notIncrement:
        
        ; 0xE0-0xEF == repeat
        cmp #$E0
        bcc @notRepeat
          ; save upper value of range
          and #$0F
          clc
          adc #kerning_runLenBase
          sta @repeatRangeUpper.w
          
          ; get prev char
          lda credits_prevChar.w
          ; subtract base value of run
          sec
;           sbc (zp_scratchWord1.b),Y
          @repeatBase_op:
          sbc $0000.w,Y
          iny
          ; no match if prev char < range base
          bcc @checkLoop
          
          ; no match if >= upper value of range
;           cmp mainMem_scratchWord0_hi.w
          makeSelfModifyingCmp "@repeatRangeUpper",$00
          bcs @checkLoop
          
          ; matched
          bra @matched
        @notRepeat:
        
        ; literal
        ; if ID of previous character, use current kerning
        cmp credits_prevChar.w
        bne @checkLoop
    
      @matched:
      txa
      bra @done
    
    @done_null:
    cla
    
    @done:
    ply
    plx
    rts
.ends

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
;   spriteAllocArray_1B0_1FC:
;     .db $1B0 / 2
;     .db $1B2 / 2
;     .db $1B4 / 2
;     .db $1B6 / 2
;   spriteAllocArray_1B8_1FC:
;     .db $1B8 / 2
;     .db $1BA / 2
;     .db $1BC / 2
;     .db $1BE / 2
;   spriteAllocArray_1C0_1FC:
;     .db $1C0 / 2
;     .db $1C2 / 2
;   spriteAllocArray_1C4_1FC:
;     .db $1C4 / 2
;     .db $1C6 / 2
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
  spriteAllocArray_1E8_1FC:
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
  
  ; can use this for pretty much everything up through haslam+falna scene
  spriteAllocArray_std:
    SCENE_makeSpriteAllocArray_byRange \
      $020,$040,\
      $1E0,$1FC
  spriteAllocArray_std_revOrder:
    SCENE_makeSpriteAllocArray_byRange \
      $1E0,$1FC,\
      $020,$040
  
  ; second atolshan+tamrin shot, where we need several lines
  spriteAllocArray_atolTam2:
    SCENE_makeSpriteAllocArray_byRange \
      $1F4,$1FC,\
      $18C,$1B0
  
  spriteAllocArray_dragonEnd1:
    SCENE_makeSpriteAllocArray_byRange \
      $1E0,$1FA,\
      $1D0,$1E0
  
  ; emerald dragon turning to mountain
  ; TODO: check exactly what's covered by the sub window here.
  ; also, we may be able to drop the separate array and just have this as
  ; a subset of the basic alloc array.
  spriteAllocArray_dragonMountain:
;     SCENE_makeSpriteAllocArray_byRange \
;       $1EC,$1FC
;       $1E2,$1FA,\
    SCENE_makeSpriteAllocArray_byRange \
      $1E2,$1FC,\
      $08E,$090,\
      $09C,$09E,\
      $0B8,$0C0,\
      $0CE,$0D0,\
      $0EC,$0F0
  
  ; we have up through 140 for the second segment here.
  ; will need to cut down a vram clear.
  ; and probably rework sprite stuff due to the full-screen
  ; overlay at the end (exactly 6 sprites available without changes).
  ; sub window allows us to drop the following for a 1-sprite gain each:
  ; - 190-194
  ; - 176
  ; - 1A0-1A4
  ; - 1B0+1B2?
  ; which is enough for one full subtitle line, which should suffice.
  spriteAllocArray_final:
    SCENE_makeSpriteAllocArray_byRange \
      $1E2,$1FA,\
      $0D0,$100
  
  nullTile:
    .rept $20
      .db $00
    .endr
  
;   turnSpritesOff:
;     rmb6 CRL_M.b
;     rts
;   
;   turnSpritesOn:
;     smb6 CRL_M.b
;     rts
  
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
    
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack&$1FFF,$FF
  
    ; TEST
;     SCENE_waitForDspOnOffCounter 1
    SCENE_fakeBlackoutsOn
  
    ;==========================
    ; part 1
    ;==========================
    
    SCENE_showSubWindow
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    SCENE_setSpriteAllocArrayBase spriteAllocArray_std
    
    cut_waitForFrameMinSec 0 1.000
    ; auto_baseDataBlockOffset is 3, but actual base for the preloaded block is 2
    SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_2382_rsrc0a,"preSub_0_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg,$0800
    
    ; HACK: rrrrrrrrrrrrrgh
;     cut_writeMemWord $F8,$1400+(($D0+1)*2),$0000
;     cut_writeMemWord $F8,$1400+(($D0+2)*2),$01FF
    
    ; have to force this due to fade-in.
    ; uses hack in line interrupt handler instead.
;     cut_writePalette $0D0,6
;     preSubPalPatch:
;     .incbin "out/rsrc_raw/pal/scene2382_subs_line.pal" READ 6
    
    ; "the holy land"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2382_0.bin"
    SYNC_varTime $01 $8C
    cut_waitForFrameMinSec 0 2.393
;     cut_swapAndShowBuf
    SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_2382_rsrc0a,"preSub_0_map",1,$200,$0700
    
    SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_2382_rsrc0a,"preSub_1_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg,$7800
    
    ; "and the long-held"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_2382_1.bin"
    cut_waitForFrameMinSec 0 6.409
;     cut_swapAndShowBuf
    SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_2382_rsrc0a,"preSub_1_map",1,$200,$0700
    
    ; game on one occasion crashed around this point.
    ; i believe the subtitle disappeared while the game continued to loop the
    ; mouth animation for a while, then hit the BRK handler and printed the
    ; usual crash screen.
    ; there's a 99% chance this is the result of something i did, but it
    ; must be due to some interrupt-related race condition, as i haven't
    ; been able to reproduce it.
    ;
    ; this was most likely caused by the MPRs being restored in the wrong order
    ; in sceneOp_writeVram_handler. that issue has been fixed, so hopefully
    ; this is no longer a concern.
    
    ; "but this world"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_2.bin"
    
    cut_waitForFrameMinSec 0 10.745-0.300
;     cut_subsOff
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack&$1FFF,$00
    
    ; blackout after dragon horiz 1
    SCENE_waitForDspOnOffCounter $2
    SCENE_hideSubWindow
    
    SYNC_varTime $02 $2B0
    cut_waitForFrameMinSec 0 11.481
    cut_swapAndShowBuf
    
    ; "we dragons"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_3.bin"
    cut_waitForFrameMinSec 0 18.016
    cut_swapAndShowBuf
    
      ; "atolshan"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2382_4.bin"
    cut_waitForFrameMinSec 0 23.385-0.100
    cut_subsOff
    
    ; HACK
    SCENE_setSpriteAllocArrayBase spriteAllocArray_std
    
    SYNC_varTime $03 $5B9
    cut_waitForFrameMinSec 0 24.454
    cut_swapAndShowBuf
    
    ; "the silver scale"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_5.bin"
    
    SCENE_setScriptReloadTarget $68+2,metabank_scene_2382_rsrc0a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_2382_rsrc0a,metabank_scene_2382_rsrc0b
  subtitleScript_part2_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_2382_rsrc1a,subtitleScript_part3_start,subtitleScript_part3_end
    
    cut_waitForFrameMinSec 0 26.532
    cut_swapAndShowBuf
    
    ; "but with my power"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_6.bin"
    cut_waitForFrameMinSec 0 31.721
    cut_swapAndShowBuf
    
;       ; "return with me"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_2382_7.bin"
      SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_2382_rsrc0a,"preSub_7_grp",numPreSubLoadSegs,bytesPerPreSubLoadSeg,$0800
    cut_waitForFrameMinSec 0 37.561-0.100
    cut_subsOff
    
    ; blackout before dragon horiz 2
    SCENE_waitForDspOnOffCounter $6
    SCENE_showSubWindow
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack&$1FFF,$FF
    
    SYNC_varTime $04 $90A
    cut_waitForFrameMinSec 0 38.641
    SCENE_writeVramFromRsrcBlock $68+2,metabank_scene_2382_rsrc0a,"preSub_7_map",1,$200,$0700
;     cut_swapAndShowBuf
    
    ; "we shall build"
    SCENE_setSpriteAllocArrayBase spriteAllocArray_std_revOrder
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_8.bin"
    
    cut_waitForFrameMinSec 0 43.503-0.200
;     cut_subsOff
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doScene2382PrerenderedSubHack&$1FFF,$00
    
    ; blackout after dragon horiz 2
    SCENE_waitForDspOnOffCounter $8
    SCENE_hideSubWindow
    
    SYNC_varTime $05 $A50
    cut_waitForFrameMinSec 0 44.098
    cut_swapAndShowBuf
    
      ; "emerald dragon"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2382_9.bin"
    cut_waitForFrameMinSec 0 49.238
    cut_subsOff
    
    SYNC_varTime $06 $BD2
    cut_waitForFrameMinSec 0 50.544
    cut_swapAndShowBuf
    
    ; "i will..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_10.bin"
    cut_writeBackQueueToAltSat $0700
    
    ; blackout before dragon horiz 3
    SCENE_waitForDspOnOffCounter $A
    
    ; this is in the middle of a blackout; we have to use an alt sat to switch
    ; immediately
    cut_waitForFrameMinSec 0 52.808
    cut_swapAndShowBuf
    ; HACK: temporarily switch main sat location to $0700
    ; immediately overwrite SAT_ADR to avoid 1-frame glitch
    cut_writeMem $F8,$2215&$1FFF,$07
    ; modify code that sets SAT_ADR on each redraw
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$07
    ; uninhibit sprite clear and refresh
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$00
    cut_showWithAltSat $0700
;     cut_writeBackQueueToAltSat $7F00
    
    cut_waitForFrameMinSec 0 53.754
    cut_subsOff
    
    ; HACK: restore original sat location
    ; immediately overwrite SAT_ADR to avoid 1-frame glitch
    cut_writeMem $F8,$2215&$1FFF,$7F
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7F
;     cut_showWithAltSat $7F00
    
    ; "i will remain"
    SCENE_setSpriteAllocArrayBase spriteAllocArray_std_revOrder
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_11.bin"
    
    SYNC_varTime $07 $D7B
    cut_waitForFrameMinSec 0 57.609
    cut_swapAndShowBuf
    
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2382_13.bin"
;     cut_waitForFrameMinSec 1 1.196
    cut_waitForFrameMinSec 1 1.359
    cut_subsOff
    
    SYNC_varTime $09 $F72
    cut_waitForFrameMinSec 1 6.026
    cut_swapAndShowBuf
    
      SCENE_spriteFloodOn
      ; "after all"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2382_14.bin"
;     cut_waitForFrameMinSec 1 6.026+1.500
    cut_waitForFrameMinSec 1 7.303
    cut_subsOff
    
    ; blackout before atolshan turn
    ; TODO: can probably patch over static sprite overlay with tiles and get
    ; rid of sub window
    SCENE_waitForDspOnOffCounter $14
    SCENE_showSubWindow
    
    SYNC_varTime $0A $104B
    cut_waitForFrameMinSec 1 9.660
    cut_swapAndShowBuf
    
      SCENE_spriteFloodOff
      ; "i'll never leave"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2382_15.bin"
    cut_waitForFrameMinSec 1 12.586
    cut_subsOff
    
    ; blackout after atolshan turn
    SCENE_waitForDspOnOffCounter $16
    SCENE_hideSubWindow
    
    SYNC_varTime $0B $113D
    cut_waitForFrameMinSec 1 13.723
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 16.846
    cut_subsOff
    
;     SYNC_varTime $0C $12DF
;     cut_waitForFrameMinSec 1 13.723
;     cut_swapAndShowBuf
    
    ; wait for block load
    SYNC_varTime $0D $13EB
    
    ; load new script data
    cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_2382_rsrc1a,metabank_scene_2382_rsrc1d
  subtitleScript_part3_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_2382_rsrc1a,subtitleScript_part4_start,subtitleScript_part4_end
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    SYNC_varTime $0E $14D2
;     cut_waitForFrameMinSec 1 29.002
    
    ; "anyway"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_16.bin"
    
    cut_waitForFrameMinSec 1 30.871
    cut_swapAndShowBuf
    
    ; "guess maybe"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_17.bin"
    cut_waitForFrameMinSec 1 32.343
    cut_swapAndShowBuf
    
      ; "well then, i'll"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2382_19.bin"
    cut_waitForFrameMinSec 1 35.437
    cut_subsOff
    
    SYNC_varTime $0F $1657
    cut_waitForFrameMinSec 1 37.776
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 39.756
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_atolTam2
    
;     cut_waitForFrameMinSec 1 41.010-0.800
    cut_waitForFrameMinSec 1 41.010-0.900
    
    ; "chaperoning"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_20.bin"
    
    SYNC_varTime $10 $17A0
    cut_waitForFrameMinSec 1 41.010
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 42.850
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C8_1FC
    
    SYNC_varTime $11 $1891
;     cut_waitForFrameMinSec 1 45.044
    
    ; "excuse me"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_21.bin"
    
    cut_waitForFrameMinSec 1 45.799
    cut_swapAndShowBuf
    
    ; "what's that"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_22.bin"
    cut_waitForFrameMinSec 1 47.154
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 49.357-0.500
    cut_subsOff
    
    cut_waitForFrameMinSec 1 58.953-2.000
    
    ; "atolshan, tamrin"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_24.bin"
    
    SYNC_varTime $13 $1BD2
    cut_waitForFrameMinSec 1 58.953
    cut_swapAndShowBuf
    
    ; "you've no plans"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_25.bin"
    cut_waitForFrameMinSec 2 1.153
    cut_swapAndShowBuf
    
    ; "then why don't you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_26.bin"
    cut_waitForFrameMinSec 2 3.951
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 7.486
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_atolTam2
    
    ; "i like the sound"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_27.bin"
    
    SYNC_varTime $14 $1E31
    cut_waitForFrameMinSec 2 9.100
    cut_swapAndShowBuf
    
    ; "what do you say"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_28.bin"
    cut_waitForFrameMinSec 2 11.068
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 12.063+0.500
    cut_subsOff
    
    ; "even if i say"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_29.bin"
    
    SYNC_varTime $15 $1F3F
    cut_waitForFrameMinSec 2 14.850
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 17.912
    cut_subsOff
    
    ; "hmm, well..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_30.bin"
    
    SYNC_varTime $16 $2072
    cut_waitForFrameMinSec 2 18.742
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 18.742+1.500
    cut_subsOff
    
    ; tile 7EF must be clear for ending
;     cut_writeVram $87,nullTile&$1FFF,$7EF0,$20
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D0_1FC
    SCENE_setSpriteAllocArrayBase spriteAllocArray_dragonEnd1
    
    ; "young people"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_31.bin"
    
    ; enable special sprite hiding for final scene
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2382-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene2382&$1FFF,$FF
    
    ; load new script data
    cut_jump subtitleScript_part3_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part3_end:
.ends

makeSemiSuperfreeSection "subtitle section 4",metabank_scene_2382_rsrc1a,metabank_scene_2382_rsrc1d
  subtitleScript_part4_start:
    ;==========================
    ; final segment
    ;==========================
    
    ; wait for load + cd audio
    SYNC_varTime $17 $00
    
    ; blackout before final dragon scene 1 (pan)
    SCENE_waitForDspOnOffCounter $28
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 0 0.086
    cut_swapAndShowBuf
    
    ; "perhaps you have not"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_32.bin"
    cut_waitForFrameMinSec 0 2.182
    cut_swapAndShowBuf
    
      ; "being young"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_2382_33.bin"
;     cut_waitForFrameMinSec 0 5.310
;     cut_subsOff
    
    cut_waitForFrameMinSec 0 6.001
    cut_swapAndShowBuf
    
    ; blackout before final dragon scene 2 (group shot)
;     SCENE_waitForDspOnOffCounter $2A
;     SCENE_hideSubWindow
    
    cut_waitForFrameMinSec 0 10.920
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_dragonMountain
    
    ; "tread the path"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_34.bin"
    cut_waitForFrameMinSec 0 12.656
    cut_swapAndShowBuf
    
    ; "even should it be"
    cut_startNewString -1
    .incbin "out/script/scene/scene_2382_35.bin" READ 24
;     SCENE_addString "out/script/scene/scene_2382_35.bin"
    
    ; blackout before final dragon scene 3 (turn to mountain)
    SCENE_waitForDspOnOffCounter $2C
    SCENE_showSubWindow
    
    .incbin "out/script/scene/scene_2382_35.bin" SKIP 24
    .db sceneOp_finishCurrentLine
    
    cut_waitForFrameMinSec 0 15.848
    cut_swapAndShowBuf
    
    ; "that is the proof"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_36.bin"
    cut_waitForFrameMinSec 0 21.612
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 24.777
    cut_subsOff
    
    ; blackout before final dragon scene 4 (credits)
;     SCENE_waitForDspOnOffCounter $2E
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_final
    
    ; needs a delay to avoid overwriting content before fade completes
;     cut_waitForFrameMinSec 0 26.095-1.500
    
    ; "yes"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_37.bin"
    cut_waitForFrameMinSec 0 26.095
;     cut_waitForFrameMinSec 0 27.359
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 30.677+0.600
    cut_subsOff
    
    ; tile 7EF must be clear for ending
    cut_writeVram $87,nullTile&$1FFF,$7EF0,$20
    
    ; "take upon yourselves"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_39.bin"
    cut_waitForFrameMinSec 0 33.132
    cut_swapAndShowBuf
    
    ; "fleeting and beautiful"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_2382_40.bin"
    cut_waitForFrameMinSec 0 35.446
    cut_swapAndShowBuf
    
    ; close window after last line ends
;     SCENE_setSubWindowSpeed 1
    cut_waitForFrameMinSec 0 40.406
    cut_subsOff
    SCENE_doSubWindowCloseAni
    
    ; have to do this or the final image won't show!
    ; boy, i'm glad i sat through the whole credits sequence just in case!!
    SCENE_fakeBlackoutsOff
    
    cut_terminator
  subtitleScript_part4_end:
.ends

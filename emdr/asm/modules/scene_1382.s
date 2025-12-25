;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1382"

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

; unbackgroundMetabank "scene_1382_rsrc1d", $5000, $9FFF
; ; have to do this so emdr_patch can compute the correct updated size for the
; ; block. we don't want to unbackground this range because we can't actually use
; ; it (only banks 6A-86 are available).
; fillWithFF metabank_scene_1382_rsrc1d,$A000,$FFFF

; preloaded data block
unbackgroundMetabank "scene_1382_rsrc0a", $7000, $FFFF
unbackgroundMetabank "scene_1382_rsrc0b", $0000, $FFFF
unbackgroundMetabank "scene_1382_rsrc0c", $0000, $7FFF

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
    cmp #$6A
    bne @notTitleGrp
    lda $29.b
    cmp #$86
    bne @notTitleGrp
    lda $2A.b
    cmp #$85
    bne @notTitleGrp
    @titleGrp:
      ; set new data src
      lda #<((titleGrp&$1FFF)+$8000)
      sta $29.b
      lda #>((titleGrp&$1FFF)+$8000)
      sta $2A.b
      ; set src banks
      lda #$68+2+((((((:titleGrp)-metabank_scene_1382_rsrc0a)*$10000)+titleGrp)/$2000)&$FF)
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

makeSemiSuperfreeSection "title load 3",metabank_scene_1382_rsrc0a,metabank_scene_1382_rsrc0c
; makeFreeSection "title load 3",metabank_scene_1382_rsrc0a
  titleGrp:
    .incbin "out/grp/title_cmp.bin"
.ends

;============================
; use new tilemap
;============================

; makeOverwriteSection "title map load 1",auto_sceneMainBank,auto_tilemap_vramWrite2+($4647-$4641)
;   jmp doGrpLoadCheck
; .ends
; 
makeFreeSection "title tilemap load 2",auto_sceneMainBank
  fetchNextTitleTilemapByte:
    @load_op:
    lda titleMap.w
    inc @load_op+1.w
    bne +
      inc @load_op+2.w
    +:
    rts
    
  titleMap:
    .incbin "out/maps/title.bin"
.ends

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
  defaultSubtitleScriptPtr:
    cut_terminator
.ends

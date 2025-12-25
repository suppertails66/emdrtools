;==============================================================================
; unbackgrounds
;==============================================================================

; unused space at end of bank
;unbackgroundMetabank "boot", $3FFC, $3FFF

;==============================================================================
; includes
;==============================================================================

.include "modules/boot/memory.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; DEBUG
;==============================================================================

.if DEBUG_BOOT_TO_SCENE != 0
  makeOverwriteSection "debug: boot to scene 1",metabank_boot,$4076
;     lda #$27
    lda #DEBUG_BOOT_TO_SCENE_TARGET_SCENE
  .ends
.elif DEBUG_BOOT_TO_VISUAL_MODE != 0
  makeOverwriteSection "debug: boot to visual mode 1",metabank_boot,$4076
;     lda #$27
    lda #$24
  .ends
.endif

;==============================================================================
; no backup track
;==============================================================================

makeOverwriteSection "no backup track 1",metabank_boot,$4038
  ; set both first and second tracks to normal base track
;  lda #$01
  lda #$00
.ends

makeOverwriteSection "no backup track 2",metabank_boot,$403F
  ; don't set backup track
  rts
.ends

;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "shoot"

;==============================================================================
; top-level includes
;==============================================================================

.include "modules/shoot/memory.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; unused space at end of bank
; unbackgroundMetabank "shoot_main", $5CC0, $5FFF
unbackgroundMetabank "shoot_bank69", $7790, $7FFF
unbackgroundMetabank "shoot_bank7E", $8140, $9FFF

;==============================================================================
; modifications
;==============================================================================

;============================
; load new graphics
;============================
  
makeOverwriteSection "slot new line 1",metabank_shoot_main,$4641
  jmp doNewGrpLoad
.ends

makeFreeSection "slot new text 2",metabank_shoot_bank69
  doNewGrpLoad:
    ; make up work
    jsr boot.jmp_callBios
    bit EX_SETWRT.w
    
    ; check src
    lda $29.b
    cmp #$7E
    bne @normal
    lda $2A.b
    cmp #$9E
    beq @new
    
    @normal:
    jmp $4647
    
    @new:
    tma #$10
    pha
    lda #$7E
    tam #$10
      lda #<newShootBoxGrp
      sta $29.b
      lda #>newShootBoxGrp
      sta $2A.b
      
      lda #<((newShootBoxGrp_end-newShootBoxGrp)/2)
      sta $10.b
      lda #>((newShootBoxGrp_end-newShootBoxGrp)/2)
      sta $11.b
      
      cly
      -:
        lda ($29),Y
        sta $0002.w
        iny
        lda ($29),Y
        sta $0003.w
        iny
        bne +
          inc $2A.b
        +:
        
        ; decrement remaing word count
        lda $10.b
        bne +
          dec $11.b
        +:
        dec $10.b
        
        ; done if zero
        lda $11.b
        ora $10.b
        bne -
    pla
    tam #$10
    
    ; set up as though we'd decompressed, just in case it matters
    lda #$0C
    sta $29.b
    lda #$A6
    sta $2A.b
    jmp $46D4
.ends

makeFreeSection "slot new text 3",metabank_shoot_bank7E
  newShootBoxGrp:
    .incbin "out/rsrc_raw/grp/shoot_boxes.bin"
  newShootBoxGrp_end:
.ends

;============================
; alterations to existing english text
;============================

; the japanese "mistake" -> "miss" abbreviation actually works here, if only
; by accident, since you're shooting at targets and literally "missing" them.
; i'm just cleaning up a few oddities.

makeOverwriteSection "slot msg 1",metabank_shoot_bank69,$6D6B
;  .asc "   NICE NO MISS!  "
  .asc " NICE! NO MISSES! "
.ends

makeOverwriteSection "slot msg 2",metabank_shoot_bank69,$6D91
;  .asc "   NICE 1 MISS!   "
  ; okay, this is purely editorial on my part, but "nice" is an odd thing to say
  ; if you missed a target
  .asc " NOT BAD! 1 MISS! "
.ends

;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "slot"

;==============================================================================
; top-level includes
;==============================================================================

.include "modules/slot/memory.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; unused space at end of bank
; unbackgroundMetabank "slot_main", $5CC0, $5FFF
unbackgroundMetabank "slot_bank69", $7390, $7FFF

; disused strings
unbackgroundMetabank "slot_bank69", $6BE2, $723B

;==============================================================================
; string replacements
;==============================================================================

.rept 49 INDEX count
  makeFreeSection {"slot string {count}"},metabank_slot_bank69
    slot_bank69_ptrtable_0x2B80_{count}:
      .incbin {"out/script/slot_strings/slot_bank69_ptrtable_0x2B80_{count}.bin"}
  .ends
  
  makeOverwriteSection {"slot string ptr table {count}"},metabank_slot_bank69,$6B80+(count*2)
    .dw slot_bank69_ptrtable_0x2B80_{count}
  .ends
.endr

;==============================================================================
; new text system
;==============================================================================

;============================
; new line init
;============================
  
makeOverwriteSection "slot new line 1",metabank_slot_bank69,$68DC
  jmp doNewSlotLineSetup
.ends

makeFreeSection "slot new text 2",metabank_slot_bank69
  doNewSlotLineSetup:
    ; make up work
    jsr $6B67
    
    ; clear shift buf
    clx
    cla
    -:
      sta shiftBuf.w,X
      inx
      cpx #32
      bne -
    ; reset x-pos, prev char, etc.
    sta print_x.w
    sta print_lastCharX.w
    ; HACK
    lda #3
    sta remainingLineSegments.w
    
    jmp $68DF
.ends

;============================
; 
;============================
  
makeOverwriteSection "slot new text 1",metabank_slot_bank69,$68E0
  jmp doNewSlotPrintStep
.ends

makeFreeSection "slot new text 2",metabank_slot_bank69
  doNewSlotPrintStep:
    jsr fillCurrentPrintBuf
    inc $30A2.w
    lda $30A2.w
    cmp #$04
    bne @done
    
    ; transfer pattern buffers to vram
    phy
      jsr $6959
    ply
    
    stz $30A2
    
    ; HACK: force all lines to be space-padded
    dec remainingLineSegments.w
    bne @done
    
    ; reached terminator?
    lda ($10),Y
    bne +
      rts
    +:
    @done:
    jmp $68E0
  
  fillCurrentPrintBuf:
    ; _B = dst for 1bpp data
    ; (why the game does a cumbersome manual derivation by adding to the
    ; base value instead of just using a table like this is beyond me)
    lda $30A2.w
    asl
    tax
    lda patternBufAddrTable+0.w,X
    sta _BL.b
    lda patternBufAddrTable+1.w,X
    sta _BH.b
    
    ; init dst buffer
    phy
      ; left-shift old shift buf by 4 pixels
      clx
      -:
        lda shiftBuf+1.w,X
        .rept 4
          asl
          rol shiftBuf+0.w,X
        .endr
        
        sta shiftBuf+1.w,X
        
        inx
        inx
        cpx #32
        bne -
      
      cla
      cly
      clx
      ; if position was < 8, take the right side of the result;
      ; otherwise, take the left
      lda print_lastCharX.w
      cmp #8
      bcs +
        inx
      +:
      
      -:
        ; half of shift buf becomes left half of new data
        lda shiftBuf+0.w,X
        sta (_BL.b),Y
        iny
        ; clear right half of new data
        cla
        sta (_BL.b),Y
        iny
        
        inx
        inx
        cpy #32
        bne -
        
      clx
      -:
        ; clear shift buf
        ; (so we get empty patterns after hitting terminator)
        stz shiftBuf+0.w,X
        inx
        cpx #32
        bne -
    ply
      
    -:
      lda ($10),Y
      beq @done
      
      iny
      jsr writeCharToCompBuf
      
      lda print_x.w
      cmp #12
      bcc -
    
    @done:
    ; TODO: any need to clear out the 4px on the right side of the buffer?
    ; overflow data (beyond 12px in width) gets written there.
    
    lda print_x.w
    sec
    sbc #12
    sta print_x.w
    rts
  
  ; A = codepoint
  ; _B = dst
  writeCharToCompBuf:
;     sec
;     sbc #$20
    phy
      jsr printChar
    ply
    
    rts
  
  ; A = codepoint
  ; _B = dst
  printChar:
    ; convert codepoint to raw index
    sec
    sbc #$20
    sta @rawIndex.w
    
    ; look up char data (10 bytes per slot)
    stz @fontCharOffsetHi.w
    asl
    sta @addLo_op+1.w
    rol @fontCharOffsetHi.w
    pha
      lda @fontCharOffsetHi.w
      sta @addHi_op+1.w
    pla
    
    .rept 2
      asl
      rol @fontCharOffsetHi.w
    .endr
    
    clc
    @addLo_op:
    adc #$00
    pha
      lda @fontCharOffsetHi.w
      @addHi_op:
      adc #$00
      sta @fontCharOffsetHi.w
    pla
    
    clc
    adc #<font_data
    sta @fontLoad_op+1.w
    makeSelfModifyingLda "@fontCharOffsetHi",$00
    adc #>font_data
    sta @fontLoad_op+2.w
    
    cly
    clx
    
    ; character goes to left half of buffer if x <= 4 or 12
    lda print_x.w
    and #$07
    cmp #5
    bcc +
      inx
    +:
    
    -:
      @fontLoad_op:
      lda $0000.w,Y
      sta shiftBuf+6.w,X
      inx
      inx
      iny
      cpy #10
      bne -
    
    ; shift according to current x
    lda print_x.w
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
        stz shiftBuf+0.w,X
        lda shiftBuf+1.w,X
        makeSelfModifyingBra "@leftShiftTarget",$00
        .rept 3
          asl
          rol shiftBuf+0.w,X
        .endr
        sta shiftBuf+1.w,X
        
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
        stz shiftBuf+1.w,X
        lda shiftBuf+0.w,X
        makeSelfModifyingBra "@rightShiftTarget",$00
        .rept 4
          lsr
          ror shiftBuf+1.w,X
        .endr
        sta shiftBuf+0.w,X
        
        inx
        inx
        cpx #32
        bne -
    @shiftDone:
    
    ; merge shift buffer with comp:
    ; - if x < 8, OR buffers together directly
    ; - if x >= 8, OR left side of shift with right side of comp
    cly
    lda print_x.w
    cmp #8
    bcs @rightSideComp
    @leftSideComp:
      -:
        lda shiftBuf+0.w,Y
        ora (_BL.b),Y
        sta (_BL.b),Y
        iny
        cpy #32
        bne -
      bra @compDone
    @rightSideComp:
      -:
        lda shiftBuf+0.w,Y
        and #$F0
        iny
        ora (_BL.b),Y
        sta (_BL.b),Y
        iny
        cpy #32
        bne -
    @compDone:
    
    ; apply width
    lda print_x.w
    sta print_lastCharX.w
    makeSelfModifyingLdx "@rawIndex",$00
    lda font_width.w,X
    clc
    adc print_x.w
    sta print_x.w
    
    rts
  
  rightShiftInverseTable:
    .db $03*4,$02*4,$01*4,$00*4
  leftShiftInverseTable:
    .db $00*4,$01*4,$02*4
  
  
  
  patternBufAddrTable:
    .rept 4 INDEX count
      .dw $3022+($20*count)
    .endr
    
  print_x:
    .db $00
  print_lastCharX:
    .db $00
  remainingLineSegments:
    .db $00
  
  shiftBuf:
    .rept 32
      .db $00
    .endr
  
  font_data:
    .incbin "out/font/std_raw/font.bin"
  font_width:
    .incbin "out/font/std_raw/width.bin"
.ends

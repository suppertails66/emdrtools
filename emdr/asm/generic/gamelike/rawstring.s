
; standard raw string handling modifications

;============================
; new global variables
;============================

makeFreeSection "rawstring globals 1",auto_rawstringMainBank
  ; indicates whether next dte operation targets first (00) or second (FF)
  ; of dte pair.
  ; needs to be global so state can easily be saved and restored during
  ; word wrap checks.
  
  .ifdef useSimpleDte
    dteFlag:
      .db $00
  .else
    dteStateArea:
      dteFlag:
        .db $00
  ;       dteFlag:
  ;         .db $00
      dteRetAddr:
        .dw $0000
      dteDecodeBuf:
        ; note that dictionary generator limits max recursion depth...
        ; but not maximum output symbol length.
        ; ugh, TODO
;         .rept 16
        ; FIXME: are we REALLY this pressed for space in the error module?
        ; never mind, just use old compression for that
;         .if currentModuleName == "error"
;           .rept 16
;         .else
;           .rept 24
;         .endif
        .rept 24
          .db $00
        .endr
      dteDecodeBuf_end:
    dteStateArea_end:
  .endif
.ends

;==============================================================================
; character handling
;==============================================================================

;============================
; handle input values of
; 0x20+ (other than 0x60) as
; 1b literals
;============================

makeOverwriteSection "rawstring 80+ as 1b 1",auto_rawstringBank,\
    (auto_printRawChar+($602E-$6026))
  jmp auto_printRawChar_handleAscii
.ends

;============================
; do not do 12x16 1b->2b
; codepoint conversion
;============================

makeOverwriteSection "no 12x16 1b -> 2b codepoint conversion",\
    auto_rawstringBank,(auto_printLiteral_12x16_1b)
  nop
  nop
  nop
.ends

;==============================================================================
; word wrap
;==============================================================================

; save and restore these for word wrap check:
; - textPtr
; - dteFlag
; - currentStringQueuePos ($2B7F)
; - currentNumberQueuePos ($2B80)
; - printMode (contains current font type)
; - numPushedTextStates
; - on the off chance kerning is implemented, we'll have to save the
;   prevChar value too
; text speed doesn't need to be saved (we won't process those ops).

; - if we start from within a substring print, we should not trigger another
;   one after it ends. otherwise, we'd lose the original buffer contents, which
;   still need to be printed. we could save it, of course, but that seems like
;   overkill for a very niche situation that probably will never happen
;   (substring A contains a breakable character, and is joined to substring B
;   by an unbreakable sequence).

; entry points:
; - getNextWordWidth
;   - provide initial offset as param?
; - getStringWidth

; - saveStatusForWordWrap
; - restoreStatusForWordWrap

; - getWidthToNextWordDivider
;   - this continues up to the next word divider of any kind (visible or not).
;     caller can then check what was encountered and take action accordingly.

; - peekNextRawstringByte
;   - backs up pos and dte state, reads byte, restores state, returns read byte.
;     needed for doing post-visible-divider punctuation check.

; - we begin performing the check when we encounter any word divider
;   - if divider was hyphen, dash, or ellipsis, check if immediately following
;     character is question mark or exclamation mark. if so, this is not
;     actually a divider, so cancel the wrap check.
; - read ahead until:
;   - we encounter any word divider
;   - we encounter terminator and are not in a subsequence
;   - if numPushedTextStates was initially nonzero, and we have encountered a
;     terminator, and subsequently encounter any substring op
; - if divider was space, we're definitely done.
;   don't add its width to the total.
; - if the divider we encountered was hyphen, dash, or ellipsis, add width to
;   total, then check if immediately following character is question mark or
;   exclamation mark.
;   if so, this is not actually a divider, so add that following character's
;   width to the total and continue loop.
;   - to simplify matters, we will assume such sequences will never be split
;     up by ops. a call to fetchTextByte, with the current position and
;     dteFlag saved in case restoration is needed, is sufficient.
; - once encountered, return the divider and the width, and leave the stream
;   at its current position so caller can do any additional checks?
;   what would caller actually need to check for?

makeFreeSection "decodeDte 1",auto_rawstringBank
  .ifdef useSimpleDte
    decodeAndAdvanceDte:
      cmp #$80
      bcc @done
    .if currentModuleName != "mbman"
        asl
        tax
        
        lda dteFlag.w
        eor #$FF
        sta dteFlag.w
        bne @first
        @second:
          inx
          bra @final
        @first:
          ; decrement src
          lda auto_zp_textPtr+0.b
          bne +
            dec auto_zp_textPtr+1.b
          +:
          dec auto_zp_textPtr+0.b
        @final:
        
        lda dteTable.w,X
    .else
      farcall doMbmanDteLookup
    .endif
      @done:
      rts
  .else
    decodeAndAdvanceDte:
      cmp #$00
      bne +
        lda dteFlag.w
        ; return the zero value we just read from dteFlag as the character!
        beq @done
        
        @dteEnd:
        ; if terminator, and we are in a dte sequence, the sequence is now over,
        ; and we must return to the original content
        stz dteFlag.w
        lda dteRetAddr+0.w
        sta auto_zp_textPtr+0.b
        lda dteRetAddr+1.w
        sta auto_zp_textPtr+1.b
        
        ; fetch next character
        jsr auto_fetchTextByte
        ; that character may be the start of a new dte sequence,
        ; so drop through to the next check
;         bra decodeAndAdvanceDte
      +:
      cmp #$80
      bcc @done
        pha
          ; if we encounter a dte character at all, dte must not be active
          ; (because we decode the full sequence immediately),
          ; so reset
          sta dteFlag.w
          lda auto_zp_textPtr+0.b
          sta dteRetAddr+0.w
          lda auto_zp_textPtr+1.b
          sta dteRetAddr+1.w
        
          ; auto_zp_textPtr = putpos (start of buffer)
;           bsr setTextPtrToDteBuf
          lda #<dteDecodeBuf
          sta auto_zp_textPtr+0.b
          lda #>dteDecodeBuf
          sta auto_zp_textPtr+1.b
        pla
        
        ; recursively decode the sequence
        cly
        bsr dteDecodeStep
        
        ; add terminator
        cla
        sta (auto_zp_textPtr.b),Y
        
        ; return first char of result (and advance input)
;         lda (auto_zp_textPtr.b)
        jsr auto_fetchTextByte
        
        ; reset text pointer to buf start
;         bsr setTextPtrToDteBuf
      @done:
      rts
    
    ; A = dte sequence
    ; Y = output position
    ; ** called recursively! **
    ; be careful with use of self-modifying code!
    dteDecodeStep:
      ; multiply by 3
;       and #$7F
;       sta @multAdd.w
;       ; the lowest value that results in 0x100 or more when multplied by 3 is
;       ; 0x56, so set the high byte of the addition to 1 if the target value
;       ; is equal or greater to that
;       stz @multAddHi.w
; ;       cmp #$56
; ;       rol @multAddHi.w
;       asl
;       clc
;       makeSelfModifyingAdc "@multAdd",$00
;       rol @multAddHi.w
;       
;       clc
;       adc #<dteTable
;       sta @loadDte_op+1.w
;       makeSelfModifyingLda "@multAddHi",$00
;       adc #>dteTable
;       sta @loadDte_op+2.w

      ; multiply by 4
      and #$7F
      stz @multAddHi.w
      asl
      asl
      rol @multAddHi.w
      
      clc
      adc #<dteTable
      sta @loadDte_op+1.w
      makeSelfModifyingLda "@multAddHi",$00
      adc #>dteTable
      sta @loadDte_op+2.w
      
      clx
      @loop:
        @loadDte_op:
        lda $0000.w,X
        
        beq @done
        bpl +
          ; recursive dte seq
          sta @recursiveLoad.w
          
          lda @loadDte_op+1.w
          pha
          lda @loadDte_op+2.w
          pha
          phx
            makeSelfModifyingLda "@recursiveLoad",$00
            jsr dteDecodeStep
          plx
          pla
          sta @loadDte_op+2.w
          pla
          sta @loadDte_op+1.w
          
          bra @loopEnd
        +:
        
        ; literal
        sta (auto_zp_textPtr.b),Y
        iny
        
        ; DEBUG: bounds check on output array
        cpy #(dteDecodeBuf_end-dteDecodeBuf)
        bcc +
          brk
        +:
        
        @loopEnd:
        inx
;         cpx #3
        cpx #4
        bne @loop
      
      @done:
      rts
  .endif
.ends

.if (currentModuleName != "mbman")
  makeFreeSection "decodeDte 2",auto_rawstringBank
    .ifdef useSimpleDte
      dteTable:
        .incbin "out/script/script_dictionary_2b.bin"
    .else
      dteTable:
        .incbin "out/script/script_dictionary.bin"
    .endif
  .ends
.else
  makeSemiSuperfreeSection "decodeDte 2",metabank_mbman_bank6A,metabank_mbman_bank6B
    .ifdef useSimpleDte
      doMbmanDteLookup:
          asl
          tax
          
          lda dteFlag.w
          eor #$FF
          sta dteFlag.w
          bne @first
          @second:
            inx
      ;       ; increment src
      ;       inc auto_zp_textPtr+0.b
      ;       bne +
      ;         inc auto_zp_textPtr+1.b
      ;       +:
            bra @final
          @first:
            ; decrement src
            lda auto_zp_textPtr+0.b
            bne +
              dec auto_zp_textPtr+1.b
            +:
            dec auto_zp_textPtr+0.b
          @final:
          
          lda dteTable.w,X
        @done:
        rts
        
      dteTable:
        .incbin "out/script/script_dictionary_2b.bin"
    .else
      dteTable:
        .incbin "out/script/script_dictionary.bin"
    .endif
  .ends
.endif

;============================
; 
;============================

makeOverwriteSection "auto word wrap 1",\
    auto_rawstringBank,(auto_printRawString+($6013-$6000))
  jmp doRawstringWordWrapCheck
.ends

makeFreeSection "auto word wrap 2",auto_rawstringBank
  doRawstringWordWrapCheck:
    ; make up work
    jsr auto_fetchTextByte
    ; save fetched value
;     sta @firstReadValue.w
    
    ; do nothing if an op
;     cmp #$20
;     bcc @resumeFromOriginal
    
    ; decode dte
;    lda @firstReadValue.w
    jsr decodeAndAdvanceDte
    sta @firstReadValue.w
    
    ; do nothing if in 8x8 mode
    lda auto_printMode.w
    and #$03
    cmp #$01
    beq @resumeFromOriginal
    
    ; do nothing if not printing to window
    bbs3 auto_zp_printFlags84,@resumeFromOriginal
    
    ; do nothing if a dummy print
    ; (this is used for calculating window widths, and obviously in that case
    ; we don't actually know the width of the window in advance, so applying
    ; wrapping doesn't make sense)
    lda dummyPrintOn.w
    bne @resumeFromOriginal
    
    ; check for word dividers
    lda @firstReadValue.w
    cmp #fontChar_space
    beq @doWrapCheck
    cmp #fontChar_hyphen
    beq @doVisibleWrapCheck
    cmp #fontChar_ellipsis
    beq @doVisibleWrapCheck
    cmp #fontChar_dash
    bne @resumeFromOriginal
    @doVisibleWrapCheck:
      ; if next value is "?" or "!", forming a sequence such as "...!",
      ; this is NOT a divider, and we don't check for wrapping
      jsr peekNextRawstringByte
      cmp #fontChar_questionMark
      beq @resumeFromOriginal
      cmp #fontChar_exclamationMark
      beq @resumeFromOriginal
      ; get width of character we read
      lda @firstReadValue.w
    @doWrapCheck:
    jsr rawstring_getFontCharWidth
    
    ; with that as base width, measure size to next word divider
    jsr getWidthToNextWordDivider
    sta @width.w
    
    ; HACK: check if we are printing to the standard-size dialogue window
    ; (width 0x1E, height 0x09, base x 0x02) and, if so, reduce the allowed
    ; width by 4px.
    ; the standard dialogue window is designed to have an internal margin of
    ; 4px on each side (i.e. no content in the tiles containing the window
    ; border), and this maintains that.
    ldx #1
    lda auto_zp_printWindow_tileW.b
    cmp #$1E
    bne @notStdDialogueWindow
    lda auto_zp_printWindow_tileH.b
    cmp #$09
    bne @notStdDialogueWindow
    lda auto_windowTextBaseX.w
    cmp #2
    bne @notStdDialogueWindow
      dex
    @notStdDialogueWindow:
    stx @extraRightMarginSkipBra.w
    
    ; convert window width in tiles to pixels.
    ; this figure includes the border tiles; we need to exclude the
    ; rightmost 4 pixels when determining whether we can fit content,
    ; since those are covered by the right-side border.
    lda auto_zp_printWindow_tileW.b
    asl
    ; -4px
    dea
    
    makeSelfModifyingBra "@extraRightMarginSkipBra",$01
    ; -4px
    dea
    
    asl
    asl
    ; HACK: the load game menu reports the width of the window as 0x28 tiles,
    ; i.e. wider than the screen, causing overflow here.
    ; screen for carry-out here and assume there will never be auto-wrapping
    ; in such a case.
    bcs @resumeFromOriginal
    ; for simpler CMP
    ina
    sta @maxWidth.w
    
    ; convert current x-pos to pixels
    lda auto_zp_windowTextCurrentX.b
    asl
    asl
    clc
    adc printWindow_subX.w
    ; add width of pending word
    makeSelfModifyingAdc "@width",$00
    ; if we overflowed the width of a byte, word will definitely not fit
    bcs @wordWillNotFit
    ; if <= max width, word will fit, so print normally
    makeSelfModifyingCmp "@maxWidth",$00
    bcc @resumeFromOriginal
    ; FIXME
;    beq @resumeFromOriginal
    
    @wordWillNotFit:
      ; otherwise, print the pending character if it's not a space
      lda @firstReadValue.w
      cmp #fontChar_space
      beq +
        ; FIXME: strictly speaking, we're printing one more character than
        ; we're supposed to here, which only matters for non-instant printing.
        ; chances are no one will ever notice.
;        bsr @normal
        jsr auto_printRawChar
      +:
      ; do a newline
      lda #fontChar_newline
      bra @normal
      
    ; resume normal processing
    @resumeFromOriginal:
    makeSelfModifyingLda "@firstReadValue",$00
    @normal:
    jmp auto_printRawString+($6016-$6000)
.ends

makeFreeSection "printCharUsingCurrentFont 2",auto_rawstringBank
  ; A = target char
  rawstring_getFontCharWidth:
    sta _AH.b
    ; set up target font and bold flag
    rmb3 auto_printFlags80
    lda auto_printMode.w
    bpl +
      ; bold on
      smb3 auto_printFlags80
    +:
    and #$03
;    sta currentPrintingFont.w
    
    ; HACK: copy of code in printing module, stored locally to avoid
    ; doing two farcalls for every single width lookup
;    lda currentPrintingFont.w
    bne +
      farcall getFontCharWidth_std
      rts
    +:
    farcall getFontCharWidth_narrow
    rts
.ends

makeFreeSection "peekNextRawstringByte",auto_rawstringBank
  peekNextRawstringByte:
    lda auto_zp_textPtr+0.b
    pha
    lda auto_zp_textPtr+1.b
    pha
    .ifdef useSimpleDte
      lda dteFlag.w
      pha
    .else
      ; dumb but unfortunately necessary (we may hit the end of the current
      ; dte sequence, then immediately encounter and start a new one,
      ; replacing the contents of the buffer)
      tii dteStateArea,peekNextRawstringByte@dteAreaBak,(dteStateArea_end-dteStateArea)
    .endif
    
      jsr auto_fetchTextByte
      jsr decodeAndAdvanceDte
      sta @result.w
      
    .ifdef useSimpleDte
      pla
      sta dteFlag.w
    .else
      tii peekNextRawstringByte@dteAreaBak,dteStateArea,(dteStateArea_end-dteStateArea)
    .endif
    pla
    sta auto_zp_textPtr+1.b
    pla
    sta auto_zp_textPtr+0.b
    makeSelfModifyingLda "@result",$00
    rts
    
    .ifndef useSimpleDte
      @dteAreaBak:
      .rept (dteStateArea_end-dteStateArea)
        .db $00
      .endr
    .endif
.ends

makeFreeSection "getWidthToNextWordDivider",auto_rawstringBank
  ; A = initial width
;   getWidthToNextWordDivider_withTextAdvance:
;     sta getWidthToNextWordDivider@width.w
;     lda #3
;     bra getWidthToNextWordDivider@entry
  
  doGetWidthSkip:
    -:
      pha
      jsr auto_fetchTextByte
      pla
      dea
      bne -
    rts
  
  getWidthToNextWordDivider:
    ; save initial width
    sta @width.w
;     
;     cla
;     @entry:
;     sta @statusSaveBra.w
;     sta @statusRestoreBra.w
    
    ; save initial printing state
;     makeSelfModifyingBra "@statusSaveBra",$00
;     @statusSaveStart:
      jsr saveStatusForWordWrap
;     @statusSaveDone:
    
    stz @finishedSubstringPrint.w
    lda #-(@done-@loop)
    sta @loopEndBra+1.w
    
    @loop:
      jsr auto_fetchTextByte
      @checkStart:
      cmp #$00
      bne @notTerminator
        ; if in a dte seq, this is the end of the sequence, NOT a real terminator
        .ifndef useSimpleDte
          lda dteFlag.w
          beq +
            ; you know, this self-modifying loop i thought was so clever seems
            ; pretty annoying now
            jmp @doDteEndLoop
          +:
        .endif
        
        ; if not in a substring, we're done
        lda auto_numPushedTextStates.w
        beq @done
        ; flag that we finished a substring
        sta @finishedSubstringPrint.w
        ; restore old text state
        jsr auto_popPrevTextState
        bra @loop
      @notTerminator:
      cmp #$20
      bcs @notOp
        tax
        lda printOpWidthCheckSkipTable.w,X
        bmi @notSkipOp
          ; skip op: skip specified number of bytes in stream
          beq @loop
            bsr doGetWidthSkip
            bra @loop
        @notSkipOp:
        ; FE = treat as end of word
;        cmp #$FE
        ina
        ina
        beq @done
        ; FD = call original handler
;        cmp #$FD
;         ina
;         bne @notOriginalCallOp
          ; HACK: for substring print ops (1A-1E), do not trigger print if
          ; we started from a substring, finished printing it, and
          ; are now about to start a new substring.
          ; if we do so, we may overwrite the buffer that was originally
          ; being printed from when the wrap check was triggered.
          ; this seems a scenario unlikely to occur in practice (would require
          ; an unwrappable sequence to spill out of one substring and continue
          ; into another).
          cpx #$1A
          bcc +
          cpx #$1F
          bcs +
            lda restoreStatusForWordWrap@numPushedTextStates.w
            beq +
              makeSelfModifyingLda "@finishedSubstringPrint",$00
              bne @done
          +:
          
          ; call whatever the original handler for the op was
          txa
          jsr auto_rawstringOpHandler
          bra @loop
        @notOriginalCallOp:
        ; this shouldn't be reached
      @notOp:
      jsr decodeAndAdvanceDte
      
      ; HACK: this is a special shortcut for a 4px space that we aren't going
      ; to use and won't worry about autowrapping
      cmp #$60
      beq @done
      
      ; literal: get width
      pha
        jsr rawstring_getFontCharWidth
        sta @pendingCharWidth.w
      pla
      
      ; check for word dividers
      ; divider space does not contribute toward total width
      ; TODO: we're wasting time looking up the width for this above, but it's
      ; less trouble to implement
      cmp #fontChar_space
      beq @done
      cmp #fontChar_hyphen
      beq @doVisibleWrapCheck
      cmp #fontChar_ellipsis
      beq @doVisibleWrapCheck
      cmp #fontChar_dash
      bne @literalDone
      @doVisibleWrapCheck:
        ; if next value is "?" or "!", forming a sequence such as "...!",
        ; this is NOT a divider, and we simply add the first character's
        ; width to the total and continue
        jsr peekNextRawstringByte
        cmp #fontChar_questionMark
        beq @literalDone
        cmp #fontChar_exclamationMark
        beq @literalDone
;           ; this is a visible word divider, so add its size to the total width
;           lda @pendingCharWidth.w
;           clc
;           adc @width.w
;           sta @width.w
;           ; we're now done
;           bra @done
        ; literally break the loop
        stz @loopEndBra+1.w
      @literalDone:
      ; add width to total
      makeSelfModifyingLda "@pendingCharWidth",$00
      clc
      adc @width.w
      sta @width.w
      @loopEndBra:
      bra @loop
    @done:
    
    ; restore initial printing state
;     makeSelfModifyingBra "@statusRestoreBra",$00
    jsr restoreStatusForWordWrap
    
    ; return computed width
    makeSelfModifyingLda "@width",$00
    rts
    
    .ifndef useSimpleDte
      @doDteEndLoop:
      cla
      jsr decodeAndAdvanceDte
      ; the next byte we read may be an op, so loop back to the op checks
      jmp @checkStart
    .endif
.ends

makeFreeSection "printOpWidthCheckSkipTable",auto_rawstringBank
  ; FF = special handling
  ; FE = considered word end if encountered
  ; FD = call original handler
  ; anything else = count of bytes to advance
  printOpWidthCheckSkipTable:
    ; 00=[end]
    .db $FF
    ; 01=[opt]
    .db $FE
    ; 02=[setx]
    .db $FE
    ; 03=[sety]
    .db $FE
    ; 04=[textmode_full]
    .db $FD
    ; 05=[textmode_8x8]
    ; (we don't autowrap 8x8 text)
    .db $FE
    ; 06=[textmode_half]
    .db $FD
    ; 07=[oldtextmode]
    ; NOTE: technically would be an issue if used to revert to 8x8 mode,
    ; but i don't think that will happen in practice?
    .db $FD
    ; 08=[space4px]
    .db $FE
    ; 09=[unspace4px]
    .db $FE
    ; 0A=[br4px]
    .db $FE
    ; 0B=[unbr4px]
    .db $FE
    ; 0C=[clear]
    .db $FE
    ; 0D=\n
    .db $FE
    ; 0E=[printmode_katakana]
    .db $FD
    ; 0F=[printmode_hiragana]
    .db $FD
    ; 10=[speed]
    .db $01
    ; 11=[delay]
    .db $01
    ; 12=[wait]
    ; FIXME?
    .db $00
    ; 13=[name]
    .db $FD
    ; 14=[/c]
    .db $00
    ; 15=[c]
    .db $01
    ; 16=[openwin_defaultpos]
    .db $FE
    ; 17=[dummy17]
    ; FIXME?
    .db $00
    ; 18=[openwin]
    .db $FE
    ; 19=[closetopwin]
    .db $FE
    ; 1A=[str]
    .db $FD
    ; 1B=[num]
    .db $FD
    ; 1C=[num8x8]
    ; (we don't autowrap 8x8 text)
    .db $FE
    ; 1D=[str_n]
    .db $FD
    ; 1E=[num_n]
    .db $FD
    ; 1F=[dummy1F]
    ; note that this is used e.g. as "invisible" padding when printing numbers
    .db $00
.ends

makeFreeSection "saveStatusForWordWrap",auto_rawstringBank
  saveStatusForWordWrap:
    lda auto_zp_textPtr+0.b
    sta restoreStatusForWordWrap@zp0.w
    lda auto_zp_textPtr+1.b
    sta restoreStatusForWordWrap@zp1.w
    .ifdef useSimpleDte
      lda dteFlag.w
      sta restoreStatusForWordWrap@dteFlag.w
    .else
;       .redefine remainingBytes (dteStateArea_end-dteStateArea)
;       .redefine transferNum 0
;       .while (remainingBytes > 0)
;         .redefine bytesThisLoop 8
;         .if (remainingBytes < bytesThisLoop)
;           .redefine bytesThisLoop remainingBytes
;         .endif
;         
;         tii dteStateArea+(transferNum*8),\
;           restoreStatusForWordWrap@dteAreaBak+(transferNum*8),\
;           8
;         .redefine remainingBytes (remainingBytes-bytesThisLoop)
;       .endr
      ; screw it, i'm pretty sure line interrupts aren't used anywhere
      ; this happens, and a copy of this size shouldn't produce any noticeable
      ; effects on anything else
      tii dteStateArea,restoreStatusForWordWrap@dteAreaBak,(dteStateArea_end-dteStateArea)
    .endif
    lda auto_printMode.w
    sta restoreStatusForWordWrap@printMode.w
    lda auto_numPushedTextStates.w
    sta restoreStatusForWordWrap@numPushedTextStates.w
    lda auto_zp_printingStackPos.b
    sta restoreStatusForWordWrap@zp_printingStackPos.w
    lda auto_currentStringQueuePos.w
    sta restoreStatusForWordWrap@currentStringQueuePos.w
    lda auto_currentNumberQueuePos.w
    sta restoreStatusForWordWrap@currentNumberQueuePos.w
    rts
.ends

makeFreeSection "restoreStatusForWordWrap",auto_rawstringBank
  restoreStatusForWordWrap:
    makeSelfModifyingLda "@zp0",$00
    sta auto_zp_textPtr+0.b
    makeSelfModifyingLda "@zp1",$00
    sta auto_zp_textPtr+1.b
    .ifdef useSimpleDte
      makeSelfModifyingLda "@dteFlag",$00
      sta dteFlag.w
    .else
      tii restoreStatusForWordWrap@dteAreaBak,dteStateArea,(dteStateArea_end-dteStateArea)
    .endif
    makeSelfModifyingLda "@printMode",$00
    sta auto_printMode.w
    makeSelfModifyingLda "@numPushedTextStates",$00
    sta auto_numPushedTextStates.w
    makeSelfModifyingLda "@zp_printingStackPos",$00
    sta auto_zp_printingStackPos.b
    makeSelfModifyingLda "@currentStringQueuePos",$00
    sta auto_currentStringQueuePos.w
    makeSelfModifyingLda "@currentNumberQueuePos",$00
    sta auto_currentNumberQueuePos.w
    rts
  
  .ifndef useSimpleDte
    @dteAreaBak:
      .rept (dteStateArea_end-dteStateArea)
        .db $00
      .endr
    @dteAreaBak_end:
  .endif
.ends

;==============================================================================
; ignore unnecessary commands during dummy prints
;==============================================================================

;============================
; no speed op
;============================

makeOverwriteSection "speed op 1",\
    auto_rawstringBank,(auto_textPrintOp_speed+($6162-$6159))
  jmp doRawstringSpeedExtra
.ends

makeFreeSection "speed op 2",auto_rawstringBank
  doRawstringSpeedExtra:
    tst #$FF,dummyPrintOn.w
    bne +
      ; make up work
      sta auto_currentlyPrintingTextSpeed.w
    +:
    rts
.ends

;============================
; no delay op
;============================

makeOverwriteSection "delay op 1",\
    auto_rawstringBank,(auto_textPrintOp_delay+($6171-$6166))
  jmp doRawstringDelayExtra
.ends

makeFreeSection "delay op 2",auto_rawstringBank
  doRawstringDelayExtra:
    tst #$FF,dummyPrintOn.w
    bne +
      ; make up work
      sta auto_threadExecDelayArray.w,X
      jmp auto_textPrintOp_delay+($6174-$6166)
    +:
    ; do not destroy call and break interpreter loop
    rts
.ends

;============================
; no wait op
;============================

makeOverwriteSection "wait op 1",\
    auto_rawstringBank,(auto_textPrintOp_wait+($6178-$6178))
  jmp doRawstringWaitExtra
.ends

makeFreeSection "wait op 2",auto_rawstringBank
  doRawstringWaitExtra:
    lda dummyPrintOn.w
    bne +
      ; make up work
      inc auto_textStopFlag.w
    +:
    rts
.ends

;==============================================================================
; 
;==============================================================================

;============================
; double text speed for non-instant printing
;============================

makeOverwriteSection "double text speed 1",\
    auto_rawstringBank,(auto_printRawString+($600C-$6000))
;  sbc #$10
  sbc #$10/2
.ends

;============================
; 
;============================

makeOverwriteSection "print inline numbers as 12x16 1",\
    auto_rawstringBank,(auto_textPrintOp_num+($61DE-$61DE))
  ; font set command = 0x04 (12x16) instead of 0x06 (8x16)
;  lda #$06
  lda #$04
.ends

makeOverwriteSection "print inline numbers as 12x16 2",\
    auto_rawstringBank,(auto_textPrintOp_numN+($61CB-$61CB))
  ; font set command = 0x04 (12x16) instead of 0x06 (8x16)
;  lda #$06
  lda #$04
.ends

;============================
; 
;============================

; FIXME: actually module-global

makeOverwriteSection "monospace padding for inline numbers 1",\
    auto_rawstringMainBank,(auto_outputLeadingDigitsAsSpace+($51CE-$51CE))
;  lda #fontChar_space
  lda #fontChar_digitSpace
.ends


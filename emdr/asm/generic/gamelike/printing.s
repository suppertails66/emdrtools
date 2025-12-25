
;==============================================================================
; standard character printing modifications
;==============================================================================

; number of lines of 1bpp data stored in font
.define font_inputLineCount_std 10
; actual output height of font after applying padding
.define font_outputLineCount_std 12
; padding at top of character
.define font_numEmptyPreLines_std 1
; padding at bottom of character
.define font_numEmptyPostLines_std 1

.define font_inputLineCount_narrow 10
.define font_outputLineCount_narrow 12
.define font_numEmptyPreLines_narrow 1
.define font_numEmptyPostLines_narrow 1



.define font_baseCodepoint $20

.define fontId_std $00
.define fontId_narrow $01

;============================
; new global variables
;============================

makeFreeSection "printing globals 1",auto_printingMainBank
  ; tracks fine x-position while printing.
  ; the original game handles everything in terms of half-tile (4-pixel) units.
  ; we need full pixel-level control, so this byte ranges from 0 to 3 to allow
  ; us to know the needed fine offset.
  ; it goes in the main bank so it can be accessed from, and manually reset if
  ; needed, from any part of the module.
  printWindow_subX:
    .db $00
  currentPrintingFont:
    .db fontId_std
  ; nonzero to skip actual printing and anything related to it.
  ; used to disable printing so routines can be used for width computations.
  dummyPrintOn:
    .db $00
  pendingAutoOffset:
    .db $00
.ends

;============================
; generic
;============================

;=====
; fonts and loaders
;=====

.macro makeFontLoader ARGS fontName
  ;=====
  ; compute position of character's font data
  ;=====
  
  .if fontName == "std"
    ldx _AH.b
    @enterWithCodepointOnX:
    bbr3 auto_printFlags80,@noBoldSetup
      ; default settings
      ; normal bold shift
      lda #(@boldShiftBraArea_end-@boldShiftBraArea_start)
      sta @leftShiftBra.w
      ; left-weighted gap
      lda #$01
      sta @rightWeightBra.w
      ; no gap override
      stz @disableGapPreservation.w
      
      ; bit 7 = set for left-shifted bold generation
      lda fontBoldCorrectionTable_\1-font_baseCodepoint.w,X
      bpl +
        stz @leftShiftBra.w
        ; apply additional offset so that gap weighting applies to the same
        ; relative column as normal
        dec @rightWeightBra.w
      +:
      
      ; bit 0 = set for right-weighted gap
      lsr
      bcc +
        inc @rightWeightBra.w
      +:
      
      ; bit 1 = set for no gap (overrides bit 0)
      lsr
      bcc +
        dec @disableGapPreservation.w
      +:
    @noBoldSetup:
    txa
  .else
    lda _AH.b
  .endif
  
  ; subtract font base from raw codepoint to get raw character index
  sec
  sbc #font_baseCodepoint
  
  ; multiply by size of character
  ldy #font_inputLineCount_\1
  jsr auto_multAY
  
  ; add font base pos
  clc
  adc #<fontData_\1
  sta @copySrcOp+1.w
  lda auto_zp_multAYResultHi.b
  adc #>fontData_\1
  sta @copySrcOp+2.w
  
  ;=====
  ; copy data to font buffer
  ;=====
  
  ; TODO: could easily be optimized since we'll probably just have one blank
  ; line at the start and end of the data, but until that's decided for sure,
  ; let's stick with this generic solution

  clx
  
  ; clear pre lines
  -:
    stz auto_fontCharBuf+0.w,X
    stz auto_fontCharBuf+1.w,X
    inx
    inx
    cpx #((font_numEmptyPreLines_\1)*2)
    bcc -
  
  ; copy font data
  cly
  -:
    @copySrcOp:
    lda $0000.w,Y
    sta auto_fontCharBuf+0.w,X
    
    ; TEST: bold font generation
    ; (i think i may have coincidentally come up with the exact same algorithm
    ; that kaze no densetsu xanadu uses)
    ; if implemented, it would probably be best to have a "correction table"
    ; for the font (probably main only, narrow has no reason to use this)
    ; that indicates (a.) whether we should apply the 1-pixel gap preservation
    ; algorithm at all, and (b.) if so, whether the final left shift should be
    ; applied. there is usually a specific side to put the gap on that looks
    ; best for each individual character based on its natural curvature
    ; (e.g. right gap looks good for 'b', but left for 'd').
    ; and some characters like 'w' might actually look best if we left a
    ; 2-pixel gap by left-shifting the mask and ORing it with itself.
    ; maybe also an option to generate the bold part by doing a left
    ; rather than a right shift, which would look better on many characters
    ; with a baked-in 1-pixel gap on the left side (e.g. 'i', 'l') and also
    ; resolve issues with the 8-pixel-wide '...' character.
    ; have that option as bit 7, i suppose.
    
    .if fontName == "std"
      ; use former katakana flag (bit 3 of flags80) as bold flag
      bbr3 auto_printFlags80,+
        eor #$FF
        asl
        and auto_fontCharBuf+0.w,X
        lsr
        lsr
        and auto_fontCharBuf+0.w,X
        ; distance self-modified to 0, 1, or 2 based on gap weighting
        ; and bold shift direction
        makeSelfModifyingBra "@rightWeightBra",$00
          asl
          asl
        ; double gap
    ;     sta @cutoutMask.w
    ;     asl
    ;     makeSelfModifyingOra "@cutoutMask",$00
        eor #$FF
        makeSelfModifyingOra "@disableGapPreservation",$00
        pha
          lda auto_fontCharBuf+0.w,X
          makeSelfModifyingBra "@leftShiftBra",$00
          @boldShiftBraArea_start:
            asl
            bra @boldShiftDone
          @boldShiftBraArea_end:
            lsr
          @boldShiftDone:
          ora auto_fontCharBuf+0.w,X
          sta auto_fontCharBuf+0.w,X
        pla
        and auto_fontCharBuf+0.w,X
        sta auto_fontCharBuf+0.w,X
      +:
    .endif
    
    ; right half is always empty
    stz auto_fontCharBuf+1.w,X
    inx
    inx
    iny
    cpy #font_inputLineCount_\1
    bcc -
  
  ; clear post lines
  -:
    stz auto_fontCharBuf+0.w,X
    stz auto_fontCharBuf+1.w,X
    inx
    inx
    cpx #((font_outputLineCount_\1)*2)
    bcc -
  
  ; TODO: not sure if we'll ever call this from any code that expects to get
  ; back carry clear to indicate success. can be removed if not.
  clc
  rts
.endm
  
makeSuperfreeFarcallSection "loadFontCharToBuf_std"
  ; TODO: multiple font support?
  
  ; _AH = 1b codepoint (must be literal, not op or dte sequence)
  ; copies result to auto_fontCharBuf
  loadFontCharToBuf_std:
    makeFontLoader "std"
  ; duplicate of above for use in subtitle scenes, where we could theoretically
  ; interrupt an existing print and...
  ; wait, why would we be showing subtitles if the game is printing? never mind
;   loadFontCharToBuf_std_subtitle:
;     makeFontLoader "std"
  
;     ;=====
;     ; compute position of character's font data
;     ;=====
;     
;     ; subtract font base from raw codepoint to get raw character index
;     lda _AH.b
;     sec
;     sbc #font_baseCodepoint
;     ; multiply by size of character
;     ldy #font_inputLineCount_std
;     jsr auto_multAY
;     
;     ; add font base pos
;     clc
;     adc #<fontData_std
;     sta @copySrcOp+1.w
;     lda auto_zp_multAYResultHi.b
;     adc #>fontData_std
;     sta @copySrcOp+2.w
;     
;     ;=====
;     ; copy data to font buffer
;     ;=====
;     
;     ; TODO: could easily be optimized since we'll probably just have one blank
;     ; line at the start and end of the data, but until that's decided for sure,
;     ; let's stick with this generic solution
; 
;     clx
;     
;     ; clear pre lines
;     -:
;       stz auto_fontCharBuf+0.w,X
;       stz auto_fontCharBuf+1.w,X
;       inx
;       inx
;       cpx #(font_numEmptyPreLines_std*2)
;       bcc -
;     
;     ; copy font data
;     cly
;     -:
;       @copySrcOp:
;       lda $0000.w,Y
;       sta auto_fontCharBuf+0.w,X
;       ; right half is always empty
;       stz auto_fontCharBuf+1.w,X
;       inx
;       inx
;       iny
;       cpy #font_inputLineCount_std
;       bcc -
;     
;     ; clear post lines
;     -:
;       stz auto_fontCharBuf+0.w,X
;       stz auto_fontCharBuf+1.w,X
;       inx
;       inx
;       cpx #(font_outputLineCount_std*2)
;       bcc -
;     
;     ; TODO: not sure if we'll ever call this from any code that expects to get
;     ; back carry clear to indicate success. can be removed if not.
;     clc
;     rts
  
  ; TEST
  .if currentModuleName == "game"
    ovlScene_font:
  .endif
  fontData_std:
    .incbin "out/font/std_raw/font.bin"
  
  ; bit 0 set = weight preserved 1-pixel gaps to right instead of left
  ; bit 1 set = gap preservation algorithm disabled
  ; bit 7 set = generate bold version by shifting left rather than right.
  ;             also means that width does not increase when this character
  ;             is bolded.
  
  fontBoldCorrectionTable_std:
  ;$20   SP  !   "   #   $   %   &   '   (   )   *   +   ,   -   .   /
    .db $80,$80,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
  ;$30   0   1   2   3   4   5   6   7   8   9   :   ;   <   =   >   ?
    .db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$80,$00,$80,$00
  ;$40   @   A   B   C   D   E   F   G   H   I   J   K   L   M   N   O
    .db $80,$00,$00,$00,$00,$00,$00,$01,$00,$00,$00,$00,$00,$02,$02,$00
  ;$50   P   Q   R   S   T   U   V   W   X   Y   Z   [   \   ]  ... DSH
    .db $00,$01,$00,$00,$00,$00,$02,$00,$02,$02,$00,$00,$00,$00,$80,$00
  ;$60   `   a   b   c   d   e   f   g   h   i   j   k   l   m   n   o
    .db $00,$00,$01,$00,$00,$00,$00,$00,$01,$80,$00,$02,$80,$00,$01,$00
  ;$70   p   q   r   s   t   u   v   w   x   y   z   {   |   }   ~   
    .db $00,$00,$01,$00,$00,$00,$02,$00,$02,$00,$00,$02,$00,$02,$00,$00
    
  ; _AH = 1b codepoint (must be literal, not op or dte sequence)
  ; returns A = width of character
  getFontCharWidth_std:
;     lda _AH.b
;    sec
;    sbc #font_baseCodepoint
;     tax

    ; TODO: it's quite a simple optimization to reduce the font width table
    ; to nybble rather than byte width, since we're never going to need widths
    ; of 16 or more
;     lda _AH.b
;     sec
;     sbc font_baseCodepoint
;     lsr
;     lda fontWidthTable_std.w,X
;     bcc +
;       .rept 4
;         lsr
;       .ends
;     +:
;     and #$0F

    ldx _AH.b
    @enterWithCodepointOnX:
    lda fontWidthTable_std-font_baseCodepoint.w,X
    ; if bold, check if width needs to increase
    bbr3 auto_printFlags80,@notBold
      ; if left-shift flag set, width is same as original.
      ; otherwise, width increases by 1.
      tst #$80,fontBoldCorrectionTable_std-font_baseCodepoint.w,X
      bne +
        ina
      +:
    @notBold:
    rts
  
  ; TEST
  .if currentModuleName == "game"
    ovlScene_fontWidthTable:
  .endif
  fontWidthTable_std:
    .incbin "out/font/std_raw/width.bin"
.ends
  
makeSuperfreeFarcallSection "loadFontCharToBuf_narrow"
  ; TODO: if space is needed, it's probably feasible to derive this from
  ; the main font similarly to how the bold font is handled.
  ; rather than a "correction table", we'd have a mask for each codepoint
  ; in which set bits correspond to the pixel columns that should be kept.
  ; this would come at the cost of having to do a shift loop* to exclude
  ; those pixels (plus, of course, the additional complexity in general).
  ; * can probably do self-modified BRAs for speed.
  ;   or more like replace ASLs with ROLs for kept pixels?
  ; some letters like "M" will always look awkward without manual correction,
  ; so that would need to be accounted for as well (manual overrides for
  ; values of "00" in the mask table?).
  
  ; a simpler optimization would be to remove characters from this
  ; font that aren't needed for display in the game, such as the digit set
  ; or most of the special characters/punctuation, and have a remapping table
  ; that turns normal game codepoints into font-local ones.
  ; the normal game font can be used for unmapped codepoints.
  ; however, that would be a 0x60-byte table, and each font character is only
  ; 0xA bytes long, so we'd need 10+ omitted characters just to break even.
  ; maybe not worth the investment.

  ; _AH = 1b codepoint (must be literal, not op or dte sequence)
  ; copies result to auto_fontCharBuf
  loadFontCharToBuf_narrow:
    makeFontLoader "narrow"
  
  fontData_narrow:
    .incbin "out/font/narrow_raw/font.bin"
.ends
  
; makeSuperfreeFarcallSection "loadFontCharToBuf_bold"
;   loadFontCharToBuf_bold:
;     makeFontLoader "bold"
;   
;   fontData_bold:
;     .incbin "out/font/bold_raw/font.bin"
; .ends

;=====
; font width tables
;=====
  
makeSuperfreeFarcallSection "getFontCharWidth_narrow"
  getFontCharWidth_narrow:
    ldx _AH.b
    lda fontWidthTable_narrow-font_baseCodepoint.w,X
    ; TEST
;     ina
    rts
  
  fontWidthTable_narrow:
    .incbin "out/font/narrow_raw/width.bin"
.ends
  
; makeSuperfreeFarcallSection "getFontCharWidth_bold"
;   getFontCharWidth_bold:
;     ldx _AH.b
;     lda fontWidthTable_bold-font_baseCodepoint.w,X
;     rts
;   
;   fontWidthTable_bold:
;     .incbin "out/font/bold_raw/width.bin"
; .ends

;=====
; remove automatic character wrapping
;=====

makeOverwriteSection "disable character wrap check",auto_printingBank,\
    (auto_checkIfCharOfSizeWillFit+($668A-$668A))
  braAndFillBytes ($669C-$668A)
.ends

;============================
; new width handling
;============================

;=====
; movement check
;=====

makeFreeSection "printing pos change check",auto_printingBank
  checkForPrintingPosChange_window:
    lda auto_zp_windowTextCurrentX.b
    makeSelfModifyingCmp "@last_windowTextCurrentX",$FF
    bne @changed
    
    lda auto_zp_windowTextCurrentY.b
    makeSelfModifyingCmp "@last_windowTextCurrentY",$FF
    bne @changed
    
    lda auto_zp_printWindow_baseTileX.b
    makeSelfModifyingCmp "@last_printWindow_baseTileX",$FF
    bne @changed
    
    lda auto_zp_printWindow_baseTileY.b
    makeSelfModifyingCmp "@last_printWindow_baseTileY",$FF
    bne @changed
    
    lda auto_zp_printWindow_tileW.b
    makeSelfModifyingCmp "@last_printWindow_tileW",$FF
    bne @changed
    
    lda auto_zp_printWindow_tileH.b
    makeSelfModifyingCmp "@last_printWindow_tileH",$FF
    bne @changed
    
    ; all positions matched: do nothing
    rts
    
    @changed:
    ; reset subx
    stz printWindow_subX.w
    rts
  
  checkForPrintingPosChange_noWindow:
    lda auto_zp_currentTargetScreenX.b
    makeSelfModifyingCmp "@last_currentTargetScreenX",$FF
    bne checkForPrintingPosChange_window@changed
    
    lda auto_zp_currentTargetScreenY.b
    makeSelfModifyingCmp "@last_currentTargetScreenY",$FF
    bne checkForPrintingPosChange_window@changed
    
    rts
.ends

makeFreeSection "printing pos change update 1",auto_printingBank
  updateSavedPrintingPos_window:
    lda auto_zp_windowTextCurrentX.b
    sta checkForPrintingPosChange_window@last_windowTextCurrentX.w
    lda auto_zp_windowTextCurrentY.b
    sta checkForPrintingPosChange_window@last_windowTextCurrentY.w
    
    lda auto_zp_printWindow_baseTileX.b
    sta checkForPrintingPosChange_window@last_printWindow_baseTileX.w
    lda auto_zp_printWindow_baseTileY.b
    sta checkForPrintingPosChange_window@last_printWindow_baseTileY.w
    
    lda auto_zp_printWindow_tileW.b
    sta checkForPrintingPosChange_window@last_printWindow_tileW.w
    lda auto_zp_printWindow_tileH.b
    sta checkForPrintingPosChange_window@last_printWindow_tileH.w
    
    rts
.ends

makeFreeSection "printing pos change update 2",auto_printingBank
  updateSavedPrintingPos_noWindow:
    lda auto_zp_currentTargetScreenX.b
    sta checkForPrintingPosChange_noWindow@last_currentTargetScreenX.w
    lda auto_zp_currentTargetScreenY.b
    sta checkForPrintingPosChange_noWindow@last_currentTargetScreenY.w
    rts
.ends

;=====
; position update
;=====

makeOverwriteSection "new advanceWindowRelXWithAutoLinebreak 1",auto_printingBank,\
    (auto_advanceWindowRelXWithAutoLinebreak+($66B5-$66B5)),3
  jmp new_advanceWindowRelXWithAutoLinebreak
.ends

makeFreeSection "new advanceWindowRelXWithAutoLinebreak 2",auto_printingBank
  ; TODO: currently, this uses bit 7 as a flag to indicate that the provided
  ; width is in pixels instead of half-tiles, so that this routine can remain
  ; compatible with unmodified printing routines.
  ; this feature can probably be removed once all routines are modified
  new_advanceWindowRelXWithAutoLinebreak:
    asl
    bcs @pixel
    @halftile:
      lsr
      ; make up work
      clc
      adc auto_zp_windowTextCurrentX.b
      ; jump to old routine
      jmp auto_advanceWindowRelXWithAutoLinebreak+($66B8-$66B5)
    @pixel:
      lsr
      
      sta @addVal.w
      lda auto_zp_windowTextCurrentX.b
      asl
      asl
      clc
      makeSelfModifyingAdc "@addVal",$00
      adc printWindow_subX.w
      pha
        and #$03
        sta printWindow_subX.w
      pla
      lsr
      lsr
      sta auto_zp_windowTextCurrentX.b
      
      rts
.ends

;============================
; unified print routines for 16px-high text
;============================

;=====
; 
;=====

makeFreeSection "printCharUsingCurrentFont 1",auto_printingBank
  printCharUsingCurrentFont:
    ; all that matters here is the height field; x is now ignored (any
    ; automatic wrapping in x will have to be done at the word level)
;    lda #$03
    ldy #$04
    jsr auto_checkIfCharOfSizeWillFit
    
    ; get width of target char and save for future use
;     farcall getFontCharWidth
;     sta @lastCharWidth.w
    jsr getFontCharWidth
    sta @lastCharWidth.w
    
    lda dummyPrintOn.w
    bne +
      jsr auto_setCurrentTargetScreenXyFromWindowPos
      jsr writeCharToScreenUsingCurrentFont
    +:
    
    ; flag newline size as 16px
    ; TODO: surely no longer needed since the automatic word wrap originally
    ; done here is now removed?
    smb1 auto_printFlags80
    ; x += 12px
;    lda #$03
    makeSelfModifyingLda "@lastCharWidth",$00
    ; TEMP?
    ora #$80
    jsr auto_advanceWindowRelXWithAutoLinebreak
    
    rts
.ends

makeFreeSection "printCharUsingCurrentFont 2",auto_printingBank
  getFontCharWidth:
    lda currentPrintingFont.w
    bne +
      farcall getFontCharWidth_std
      rts
    +:
    farcall getFontCharWidth_narrow
    rts
.ends

;=====
; 
;=====

makeFreeSection "printCharUsingCurrentFont_noWindow 1",auto_printingBank
  printCharUsingCurrentFont_noWindow:
    farcall getFontCharWidth
    sta printCharUsingCurrentFont@lastCharWidth.w
    
    lda dummyPrintOn.w
    bne +
      jsr writeCharToScreenUsingCurrentFont
    +:
    
    ; x += 12px
;     lda #$03
;     clc
;     adc auto_zp_currentTargetScreenX.b
;     sta auto_zp_currentTargetScreenX.b
    
    ; update main and sub x
    lda auto_zp_currentTargetScreenX.b
    asl
    asl
    clc
    adc printWindow_subX.w
;    clc
    adc printCharUsingCurrentFont@lastCharWidth.w
    pha
      and #$03
      sta printWindow_subX.w
    pla
    lsr
    lsr
    sta auto_zp_currentTargetScreenX.b
    rts
.ends

;=====
; 
;=====

makeFreeSection "writeCharToScreenUsingCurrentFont 1",auto_printingBank
  writeCharToScreenUsingCurrentFont:
    ;=====
    ; char buffer setup
    ;=====
    
    ; retrieve bitmap data for font char
    jsr auto_get12x16FontCharData
    
    ; right-shift bitmap by 0-7 pixels, depending on halftile and subpixel
    ; alignment. input data is limited to 8 pixels in width and the buffer
    ; is 16 pixels wide, so this will never overflow.
    lda printWindow_subX.w
    bbr0 auto_zp_currentTargetScreenX,+
      clc
      adc #$04
    +:
    ; save alignment for future use
    sta @pixelAlignment.w
    ; skip shifting if already aligned
    beq +
      tax
      jsr rightShiftFontCharBufferNPixels_12Lines
    +:
    
    ; determine width of transfer.
    ; depending on alignment and character width, we will transfer either 1 or 2
    ; patterns horizontally.
    lda printCharUsingCurrentFont@lastCharWidth.w
    ; save to X (we'll be using this in the next step)
    tax
    clc
    adc @pixelAlignment.w
    ; a result of 8 or less means that we only have to transfer content to one
    ; pattern (using the "right-side" method)
    cmp #9
    cla
    bcc +
      ina
    +:
    sta @transferWidth.w
    
    ; compute target mask for right side.
    ; this is a mask with bits set from the top according to the width of
    ; the character, shifted per the pixel alignment and then inverted.
    
;    ldx printCharUsingCurrentFont@lastCharWidth.w
    ; cap transferrable width at 8 (anything beyond that is assumed empty space)
    cpx #9
    bcc +
      ldx #8
    +:
    lda printingPixelAlignmentMaskTable.w,X
    
;     ; if transferring two patterns, shift left
; ;    ldx @transferWidth.w
;     makeSelfModifyingLdx "@transferWidth",$00
;     beq +
;       ldx @pixelAlignment.w
;       beq @rightSideMaskCalcDone
;       -:
;         asl
;         dex
;         bne -
;       bra @rightSideMaskCalcDone
;     +:
    
    ; if transferring one pattern, shift right
    stz @multiPatternRightMask.w
;    ldx @pixelAlignment.w
    makeSelfModifyingLdx "@pixelAlignment",$00
    beq +
    -:
      lsr
      ror @multiPatternRightMask.w
      dex
      bne -
    +:
    
    @rightSideMaskCalcDone:
    
    ; if a multi-transfer, use the shiftout rather than the raw mask
    makeSelfModifyingLdx "@transferWidth",$00
    beq +
      eor #$FF
      sta @leftSideMask.w
      makeSelfModifyingLda "@multiPatternRightMask",$00
    +:
    
    ; final result is inverted (set bit = pixel to keep)
    eor #$FF
    sta @rightSideMask.w
    
    ;=====
    ; split into two cases depending on whether y-pos is aligned
    ;=====
    
    bbs0 auto_zp_currentTargetScreenY,@yNotAligned
    @yAligned:
      
      ;=====
      ; top tile pair
      ;=====
      
      @yAlignedTop:
        
        ; convert target position to tilemap addr
        jsr auto_getTilemapPos
        ; read number of required tiles
        lda @transferWidth.w
        ina
        jsr auto_readNWordsFromTilemap
        ; target lines 2-8 for composition
        jsr auto_setFontTileCompositeLineRange_04_10
        
        ; handle left side only if multi-transfer
        lda @transferWidth.w
        beq +
          ;=====
          ; left
          ;=====
          
          ; read back the left tile, doing some magic to detect if it is not
          ; yet allocated and allocating a new tile if so
          jsr auto_readBackAndAllocTileAtRwBufPlus0
          
          ; mask pixels according to alignment
;           makeSelfModifyingLdx "@pixelAlignment",$00
;           lda printingPixelAlignmentMaskTable.w,X
          makeSelfModifyingLda "@leftSideMask",$00
          ; set src index for data to be composited:
          ; 0 = left half of buffer, no vertical offset
          ; 1 = right half of buffer, no vertical offset
          clx
          jsr auto_compositeFontCharWithTile_customMask
          
          ; write updated tile to vram
          jsr auto_writeCurrentVramTileAndPrepTilemapNum
        +:
        
        ;=====
        ; right
        ;=====
        
        ; target "first" (only) tile if a single-tile transfer
        lda @transferWidth.w
        asl
        tay
        jsr auto_readBackAndAllocTileAtRwBufPlusY
        
        ; if transfer size is zero, source is left half of font buffer.
        ; otherwise, right.
        ldx @transferWidth.w
        makeSelfModifyingLda "@rightSideMask",$00
        jsr auto_compositeFontCharWithTile_customMask
      
        jsr auto_writeCurrentVramTileAndPrepTilemapNum
        
        ; update tilemap
        lda @transferWidth.w
        ina
        jsr auto_writeNWordsToTilemap
      
      ;=====
      ; bottom tile pair
      ;=====
      
      @yAlignedBottom:
      
        jsr auto_getTilemapPos_withYOffset1
        ; read number of required tiles
        lda @transferWidth.w
        ina
        jsr auto_readNWordsFromTilemap
        jsr auto_setFontTileCompositeLineRange_00_0C
        
        ; handle left side only if multi-transfer
        lda @transferWidth.w
        beq +
          ;=====
          ; left
          ;=====
          
          jsr auto_readBackAndAllocTileAtRwBufPlus0
          
          ; mask pixels according to alignment
;          ldx @pixelAlignment.w
;          lda printingPixelAlignmentMaskTable.w,X
          lda @leftSideMask.w
          ; src = line 6
          ldx #(6*2)+0
          jsr auto_compositeFontCharWithTile_customMask
          
          ; write updated tile to vram
          jsr auto_writeCurrentVramTileAndPrepTilemapNum
        +:
        
        ;=====
        ; right
        ;=====
        
        lda @transferWidth.w
        asl
        tay
        jsr auto_readBackAndAllocTileAtRwBufPlusY
        
        ; src = right half of font buf if multi-transfer
        lda #(6*2)+0
        clc
        adc @transferWidth.w
        tax
        lda @rightSideMask.w
        jsr auto_compositeFontCharWithTile_customMask
      
        jsr auto_writeCurrentVramTileAndPrepTilemapNum
        
        ; update tilemap
        lda @transferWidth.w
        ina
        jmp auto_writeNWordsToTilemap
    @yNotAligned:
      
      ;=====
      ; top tile pair
      ;=====
      
      @yUnalignedTop:
        
        ; convert target position to tilemap addr
        jsr auto_getTilemapPos
        ; read number of required tiles
        lda @transferWidth.w
        ina
        jsr auto_readNWordsFromTilemap
        jsr auto_setFontTileCompositeLineRange_0C_10
        
        ; handle left side only if multi-transfer
        lda @transferWidth.w
        beq +
          ;=====
          ; left
          ;=====
          
          jsr auto_readBackAndAllocTileAtRwBufPlus0
          
          ; mask pixels according to alignment
;           ldx @pixelAlignment.w
;           lda printingPixelAlignmentMaskTable.w,X
          lda @leftSideMask.w
          ; set src index for data to be composited:
          ; 0 = left half of buffer, no vertical offset
          ; 1 = right half of buffer, no vertical offset
          clx
          jsr auto_compositeFontCharWithTile_customMask
          
          ; write updated tile to vram
          jsr auto_writeCurrentVramTileAndPrepTilemapNum
        +:
        
        ;=====
        ; right
        ;=====
        
        ; target "first" (only) tile if a single-tile transfer
        lda @transferWidth.w
        asl
        tay
        jsr auto_readBackAndAllocTileAtRwBufPlusY
        
        ; if transfer size is zero, source is left half of font buffer.
        ; otherwise, right.
        ldx @transferWidth.w
        lda @rightSideMask.w
        jsr auto_compositeFontCharWithTile_customMask
      
        jsr auto_writeCurrentVramTileAndPrepTilemapNum
        
        ; update tilemap
        lda @transferWidth.w
        ina
        jsr auto_writeNWordsToTilemap
      
      ;=====
      ; middle tile pair
      ;=====
      
      @yUnalignedMiddle:
      
        jsr auto_getTilemapPos_withYOffset1
        ; read number of required tiles
        lda @transferWidth.w
        ina
        jsr auto_readNWordsFromTilemap
        jsr auto_setFontTileCompositeLineRange_00_10
        
        ; handle left side only if multi-transfer
        lda @transferWidth.w
        beq +
          ;=====
          ; left
          ;=====
          
          jsr auto_readBackAndAllocTileAtRwBufPlus0
          
          ; mask pixels according to alignment
;           ldx @pixelAlignment.w
;           lda printingPixelAlignmentMaskTable.w,X
          lda @leftSideMask.w
          ; src = line 2
          ldx #(2*2)+0
          jsr auto_compositeFontCharWithTile_customMask
          
          ; write updated tile to vram
          jsr auto_writeCurrentVramTileAndPrepTilemapNum
        +:
        
        ;=====
        ; right
        ;=====
        
        lda @transferWidth.w
        asl
        tay
        jsr auto_readBackAndAllocTileAtRwBufPlusY
        
        ; src = right half of font buf if multi-transfer
        lda #(2*2)+0
        clc
        adc @transferWidth.w
        tax
        lda @rightSideMask.w
        jsr auto_compositeFontCharWithTile_customMask
      
        jsr auto_writeCurrentVramTileAndPrepTilemapNum
        
        ; update tilemap
        lda @transferWidth.w
        ina
        jsr auto_writeNWordsToTilemap
      
      ;=====
      ; bottom tile pair
      ;=====
      
      @yUnalignedBottom:
      
        jsr auto_getTilemapPos_withYOffset2
        ; read number of required tiles
        lda @transferWidth.w
        ina
        jsr auto_readNWordsFromTilemap
        jsr auto_setFontTileCompositeLineRange_00_04
        
        ; handle left side only if multi-transfer
        lda @transferWidth.w
        beq +
          ;=====
          ; left
          ;=====
          
          jsr auto_readBackAndAllocTileAtRwBufPlus0
          
          ; mask pixels according to alignment
;           ldx @pixelAlignment.w
;           lda printingPixelAlignmentMaskTable.w,X
          lda @leftSideMask.w
          ; src = line 10
          ldx #(10*2)+0
          jsr auto_compositeFontCharWithTile_customMask
          
          ; write updated tile to vram
          jsr auto_writeCurrentVramTileAndPrepTilemapNum
        +:
        
        ;=====
        ; right
        ;=====
        
        lda @transferWidth.w
        asl
        tay
        jsr auto_readBackAndAllocTileAtRwBufPlusY
        
        ; src = right half of font buf if multi-transfer
        lda #(10*2)+0
        clc
        adc @transferWidth.w
        tax
        lda @rightSideMask.w
        jsr auto_compositeFontCharWithTile_customMask
      
        jsr auto_writeCurrentVramTileAndPrepTilemapNum
        
        ; update tilemap
        lda @transferWidth.w
        ina
        jmp auto_writeNWordsToTilemap
.ends

makeFreeSection "writeCharToScreenUsingCurrentFont 2",auto_printingBank
  ; table of masks used to remove non-composited pixels from input.
  ; 0px offset = $00 (all pixels are replaced)
  ; 1px offset = $80 (only leftmost pixel is kept)
  ; 2px offset = $C0 (leftmost 2 pixels are kept)
  ; etc.
  ; the "8px offset" of $FF is used for computing the right-side mask
  printingPixelAlignmentMaskTable:
    .rept 9 INDEX count
      .db ($FF<<(8-count))&$FF
    .endr
  ; inverse of above table, for handling right side of character
;   printingPixelAlignmentMaskTableInverse:
;     .rept 9 INDEX count
;       .db ($FF<<(8-count))~$FF
;     .endr
.ends

;=====
; 
;=====

makeFreeSection "char buffer shifter 1",auto_printingBank
  ; X = number of pixels (1-7)
  rightShiftFontCharBufferNPixels_12Lines:
    lda #font_outputLineCount_std*2
  rightShiftFontCharBufferNPixels_ADiv2Lines:
    ; if shift is 5 or more pixels, minimize number of shifts by instead
    ; shifting left by the inverse amount
    cpx #5
    bcc +
      pha
        lda (rightShiftToLeftRemapTable-5).w,X
        tax
      pla
      jmp leftShiftFontCharBufferNPixels_ADiv2Lines
    +:
    
    sta @lineCounter.w
    
    ; set up self-modifying bra for line count
    lda charBufShiftBranchInstrSizeTable-1.w,X
    sta @branchInstr.w
    
    clx
    -:
      lda auto_fontCharBuf.w,X
      makeSelfModifyingBra "@branchInstr",$00
      .rept 4
        lsr
        ror auto_fontCharBuf+1.w,X
      .endr
      sta auto_fontCharBuf.w,X
      
      inx
      inx
      makeSelfModifyingCpx "@lineCounter",$00
      bcc -
    rts
.ends

makeFreeSection "char buffer shifter 2",auto_printingBank
  ; starts at entry 5, since we don't need any lower values
  rightShiftToLeftRemapTable:
    .rept 3 INDEX count
      .db (8-(count+5))
    .endr
.ends
  
makeFreeSection "char buffer shifter 3",auto_printingBank
  ; starts at entry 1, since we'll never shift 0 pixels
  charBufShiftBranchInstrSizeTable:
    .rept 4 INDEX count
      .db ((4-(count+1))*4)
    .endr
.ends

makeFreeSection "char buffer shifter 4",auto_printingBank
  ; X = number of pixels (1-3)
;  leftShiftFontCharBufferNPixels_12Lines:
;    lda #font_outputLineCount_std*2
  leftShiftFontCharBufferNPixels_ADiv2Lines:
    sta @lineCounter.w
    
    ; set up self-modifying bra for line count
    ; (skipping first entry of table so that 1 = 8 bytes, 2 = 4 bytes, etc.)
    lda charBufShiftBranchInstrSizeTable-0.w,X
    sta @branchInstr.w
    
    clx
    -:
      ; swap left/right halves of buffer, then left-shift right side into left
      ; side
;       lda auto_fontCharBuf+1.w,X
;       ldy auto_fontCharBuf.w,X
;       sta auto_fontCharBuf.w,X
;       tya
      ; since input is never more than 8px wide, we can optimize this by assuming
      ; the right half of the buffer to be empty
      lda auto_fontCharBuf.w,X
      stz auto_fontCharBuf.w,X
      
      makeSelfModifyingBra "@branchInstr",$00
      .rept 3
        asl
        rol auto_fontCharBuf.w,X
      .endr
      sta auto_fontCharBuf+1.w,X
      
      inx
      inx
      makeSelfModifyingCpx "@lineCounter",$00
      bcc -
    rts
.ends

;============================
; 12x16
;============================

;=====
; new character lookup
;=====

; unbackground disused font copy code (60D8-611E)
unbackgroundMetabank auto_printingBankName,auto_get12x16FontCharData+($60D5-$60D2),(auto_get12x16FontDataIfSpecialChar_end-1)
; unbackgroundMetabank auto_printingBank,specialGlyphsMapping_12x16,(specialFontGlyphs_12x16_end)

makeOverwriteSection "12x16: new printing 1",auto_printingBank,\
    (auto_get12x16FontCharData+($60D2-$60D2)),3
;   farcall loadFontCharToBuf
;   rts
  jmp loadFontCharToBuf
.ends

makeFreeSection "12x16: new printing 2",auto_printingBank
  loadFontCharToBuf:
    lda currentPrintingFont.w
    bne +
      farcall loadFontCharToBuf_std
      rts
    +:
    farcall loadFontCharToBuf_narrow
    rts
.ends

;=====
; new auto_printChar12x16
;=====

unbackgroundMetabank auto_printingBankName,auto_printChar12x16+3,(auto_printChar12x16_end-1)

makeOverwriteSection "new auto_printChar12x16 1",auto_printingBank,\
    (auto_printChar12x16+($6000-$6000))
  jmp new_printChar12x16
.ends

makeFreeSection "new auto_printChar12x16 2",auto_printingBank
  new_printChar12x16:
    ; set font
    lda #fontId_std
    sta currentPrintingFont.w
    jmp checkForPosResetAndPrintChar_window
.ends

makeFreeSection "new auto_printChar12x16 3",auto_printingBank
  checkForPosResetAndPrintChar_window:
    ; HACK: if window has the dimensions of a standard portrait window,
    ; and y-pos is 2 (8px from top of window), set it and the base pos
    ; to 1 instead.
    ; this ensures we always have enough room for 5 lines of text
    ; in portrait windows.
    ; given the width of the window, the original limit of 3 lines of text
    ; for portrait dialogue is completely unreasonable for english text (and
    ; honestly is quite constrained even in japanese; I'm surprised they
    ; didn't bump it upward 4 pixels like this to get an extra line.)
    lda auto_zp_printWindow_tileW.b
    cmp #$13
    bne @notPortraitWindow
    lda auto_zp_printWindow_tileH.b
    cmp #$0B
    bne @notPortraitWindow
;     lda auto_windowTextBaseY.w
;     cmp #1
;     bne @notPortraitWindow
    lda auto_zp_windowTextCurrentY.b
    cmp #2
    bne @notPortraitWindow
      lda #$01
      sta auto_windowTextBaseY.w
      sta auto_zp_windowTextCurrentY.b
    @notPortraitWindow:
    
    ; HACK: as above for standard dialogue window.
    ; in this case, reset base x to 1, but leave y as-is.
;     lda auto_zp_printWindow_tileW.b
;     cmp #$1E
;     bne @notStdDialogueWindow
;     lda auto_zp_printWindow_tileH.b
;     cmp #$09
;     bne @notStdDialogueWindow
;     lda auto_windowTextBaseX.w
;     cmp #2
;     bne @notStdDialogueWindow
;     lda auto_zp_windowTextCurrentX.b
;     cmp #2
;     bne @notStdDialogueWindow
;       lda #$01
;       sta auto_windowTextBaseX.w
;       sta auto_zp_windowTextCurrentX.b
;     @notStdDialogueWindow:
    
    jsr checkForPrintingPosChange_window

    ; HACK: if pending auto-center offset exists, apply it
    lda pendingAutoOffset.w
    beq +
    @applyAutoOffset:
      lda pendingAutoOffset.w
      lsr
      lsr
      clc
      adc auto_zp_windowTextCurrentX.b
      sta auto_zp_windowTextCurrentX.b
      
      lda pendingAutoOffset.w
      and #$03
      sta printWindow_subX.w
      
      stz pendingAutoOffset.w
    +:
    
    jsr printCharUsingCurrentFont
    jmp updateSavedPrintingPos_window
.ends

;=====
; new auto_printChar12x16_noWindow
;=====

unbackgroundMetabank auto_printingBankName,(auto_printChar12x16_noWindow+3),(auto_printChar12x16_noWindow_end-1)

makeOverwriteSection "new auto_printChar12x16_noWindow 1",auto_printingBank,\
    (auto_printChar12x16_noWindow+($6014-$6014))
  jmp new_printChar12x16_noWindow
.ends

makeFreeSection "new auto_printChar12x16 2",auto_printingBank
  new_printChar12x16_noWindow:
    ; set font
    lda #fontId_std
    sta currentPrintingFont.w
    jmp checkForPosResetAndPrintChar_noWindow
.ends

makeFreeSection "new auto_printChar12x16 3",auto_printingBank
  checkForPosResetAndPrintChar_noWindow:
    jsr checkForPrintingPosChange_window
    jsr printCharUsingCurrentFont
    jmp updateSavedPrintingPos_window
.ends

;=====
; new auto_write12x16CharToScreen
;=====

; unbackgroundMetabank auto_printingBankName,(auto_write12x16CharToScreen),(auto_write12x16CharToScreen_end-1)
; 
; makeFreeSection "new auto_write12x16CharToScreen 1",auto_printingBank
;   new_write12x16CharToScreen:
;     
;     rts
; .ends

;============================
; 8x16
;============================

;=====
; new auto_printChar8x16
;=====

unbackgroundMetabank auto_printingBankName,auto_printChar8x16+3,(auto_printChar8x16_end-1)

makeOverwriteSection "new auto_printChar8x16 1",auto_printingBank,\
    (auto_printChar8x16+($6432-$6432))
  jmp new_printChar8x16
.ends

makeFreeSection "new auto_printChar8x16 2",auto_printingBank
  new_printChar8x16:
    ; set font
    lda #fontId_narrow
    sta currentPrintingFont.w
    jmp checkForPosResetAndPrintChar_window
.ends

;=====
; new auto_printChar8x16_noWindow
;=====

; FIXME
; unbackgroundMetabank auto_printingBankName,(auto_printChar8x16_noWindow+3),(auto_printChar8x16_noWindow_end-1)

makeOverwriteSection "new auto_printChar8x16_noWindow 1",auto_printingBank,\
    (auto_printChar8x16_noWindow+($6446-$6446))
  jmp new_printChar8x16_noWindow
.ends

makeFreeSection "new auto_printChar8x16 2",auto_printingBank
  new_printChar8x16_noWindow:
    lda #fontId_narrow
    sta currentPrintingFont.w
    jmp checkForPosResetAndPrintChar_noWindow
.ends

;=====
; all 8x16 subroutines are now disused, so unbackground that entire range,
; netting us a cool ~0x168 bytes
;=====

unbackgroundMetabank auto_printingBankName,(auto_write8x16CharToScreen),(auto_get8x16FontCharData_end-1)

;============================
; 8x8
;============================

makeOverwriteSection "extra write8x8CharToScreen 1",auto_printingBank,\
    (auto_write8x8CharToScreen+($62FF-$62FF))
  jsr doWrite8x8CharToScreen_extra
.ends

makeFreeSection "extra write8x8CharToScreen 2",auto_printingBank
  doWrite8x8CharToScreen_extra:
    ; HACK: if input character is $7E (numspace), treat as $20 (regular space)
    ; instead. least bad option available to maintain ascii compatibility
    ; ($20 as "normal" space) while keeping different fonts at parity.
    lda _AH.b
    cmp #fontChar_digitSpace
    bne +
      lda #fontChar_space
      sta _AH.b
    +:
    
    ; make up work
    jmp auto_get8x8FontCharData
.ends

;============================
; 
;============================

makeOverwriteSection "doNewlineIfLineNotEmpty 1",auto_printingBank,\
    (auto_doNewlineIfLineNotEmpty+($66C4-$66C4))
  jmp doNewlineIfLineNotEmpty_extra
.ends

makeFreeSection "doNewlineIfLineNotEmpty 2",auto_printingBank
  doNewlineIfLineNotEmpty_extra:
    ; do window reset check.
    ; this routine can be called from within code, not just in the text
    ; printing systems. in some cases, it's the very first thing called
    ; after switching windows, before anything has been printed
    ; (this happens in the "give" item menu, for instance).
    ; we need to make sure we catch such cases, or we'll get spurious
    ; line breaks on empty lines.
    jsr checkForPrintingPosChange_window
    
    ; if subx nonzero, line is not empty
    lda printWindow_subX.w
    beq +
      jmp auto_doNewlineIfLineNotEmpty+($66CB-$66C4)
    +:
    
    ; make up work
;     lda auto_zp_printWindow_baseTileX.b
    lda auto_zp_windowTextCurrentX.b
    cmp auto_windowTextBaseX.w
    jmp auto_doNewlineIfLineNotEmpty+($66C9-$66C4)
.ends

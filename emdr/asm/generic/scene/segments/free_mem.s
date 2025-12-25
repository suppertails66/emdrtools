  ; 0 = queue A is back (write), queue B is front (display)
  ; 1 = queue B is back, queue A is front
  subtitleDisplayQueueParity:
    .db $00
  subtitleDisplayQueuePointerArray:
    .dw subtitleSpriteAttributeQueueA
    .dw subtitleSpriteAttributeQueueB
  subtitleDisplayQueueSizeArray:
    .db $00
    .db $00
;  subtitleDisplayBackQueuePutPos:
;    .dw $0000
;  subtitleDisplayBackQueuePutPos:
;    .db $00
;  subtitleDisplayQueueCurrentX:
;    .db $00
  
  subtitleSpriteAttributeQueueA:
    .ds _sizeof_SpriteAttribute*maxNumSubtitleSprites,$00
  subtitleSpriteAttributeQueueB:
    .ds _sizeof_SpriteAttribute*maxNumSubtitleSprites,$00
  
  currentSubtitleSpriteAttributeQueuePtr:
    .dw $0000
  currentSubtitleSpriteAttributeQueueSize:
    .db $00
  
  subtitleScriptPtr:
;    .dw subtitleScriptData
    .dw defaultSubtitleScriptPtr
  
  queuedSubsOffTime:
    .dw $0000
  queuedSubsOffIsOn:
    .db $00
  
  lineFloodModeOn:
;     .ifdef noDefaultLineFloodMode
      .db $00
;     .else
;       .db $FF
;     .endif
  
;  subtitleSpriteClearNeeded:
;    .db $00
  
  ; reset to this at start of new subtitle
;  fontSpriteBaseVramTarget:
;    .dw $0000
  ; next converted font sprite goes here
;  fontSpriteNextVramTarget:
;    .dw $0000
  
;  subtitleBaseX:
;    .db 128
  subtitleBaseY:
    .db defaultSubtitleBaseY
  
  currentSubtitlePaletteIndex:
    .db $FF
  
  ; these fields need to be reset to zero at the start of a new string
  newLineClearAreaStart:
    ; these fields additionally need to be reset to zero
    ; at the start of a new line
;    newLineClearAreaStart:
      subtitleCharCompBuffer:
        .ds subtitleCharCompBufferSize,$00
      subtitleCharCompBufferEnd:
      
      subtitleCompBuffer:
        ; only the first composition buffer is cleared in the reset.
        ; the rest are cleared procedurally during the composition process
        .ds bytesPerSpritePatternPlane,$00
      subtitleCompBufferEnd:
    
      ; pre-padding to allow for single transfer of last 3 planes
      ; also used to clear out memory blocks with TAI
      dropShadowBufferAPrePad:
      blockClearWord:
        .dw $0000
      dropShadowBufferA:
        .ds bytesPerSpritePatternPlane,$00
      dropShadowBufferAEnd:
      
      dropShadowBufferB:
        .ds bytesPerSpritePatternPlane,$00
      dropShadowBufferBEnd:
      
      charShiftBufferA:
        .ds bytesPerSpritePatternPlane,$00
      charShiftBufferAEnd:
      charShiftBufferB:
        .ds bytesPerSpritePatternPlane,$00
      charShiftBufferBEnd:
      
      activeSubtitleXPos:
        .db $00
;    newLineClearAreaEnd:
      
    ; size in sprites of the next sprite attribute to be generated
    ; (1 or 2, or 0 before the first sprite is completed)
    nextSpriteAttrWidth:
      .db $00
    
    ; number of sprites from currentLineSpriteAttrStartPtr to attribute
    ; generator queue end
    currentLineSpriteCount:
      .db $00
    
    spriteGrpGenAndTransferNeeded:
      .db $00
    
    spriteAttrGenAndTransferNeeded:
      .db $00
  newLineClearAreaEnd:
  
  newStringClearAreaStart:
    activeSubtitleLineNum:
      .db $00
    currentSubSpriteCount:
      .db $00
    ; hack to get two groups of subtitles
    groupNonemptyLineCountArray:
      group1NonemptyLineCount:
        .db $00
      group2NonemptyLineCount:
        .db $00
; /*    groupAttributeStartArray:
;       .dw $0000
;       .dw $0000
;     groupAttributeSizeArray:
;       .db $00
;       .db $00 */
  newStringClearAreaEnd:
  
  
  ; tile ID of next sprite's base position in VRAM
  ; (add nextSpriteAttrWidth to get target for next graphics write)
  nextSpriteAttrVramBase:
    .dw $0000
  
  ; pointer to start of current line's sprite attributes in the
  ; sprite attribute queue.
  ; when the end of the line is reached, we have to apply an
  ; x-offset from here to the end of the queue to center the sprites.
  currentLineSpriteAttrStartPtr:
    .dw $0000
  
  ; if null ($0000), this feature is disabled.
  ; otherwise, this is a pointer to an array of 8-bit values where each entry
  ; identifies the next sprite tile to assign, overriding the normal
  ; behavior of sequentially assigning tiles (the argument to
  ; sceneOp_startNewString is ignored).
  ; 
  ; since we assume double-width sprites in all cases, these values are the
  ; hardware IDs of each tile divided by 2, so e.g. $10 in the array means that
  ; sprites $20 and $21 will be assigned next. this allows assigning to the
  ; full range of VRAM using 8-bit values.
  ; 
  ; the array is terminated with a word of $FFFF; when this is reached,
  ; the array wraps back to the start.
;   spriteAllocArrayBase:
;     .dw $0000
;   ; the current offset within spriteAllocArrayBase.
;   ; make sure to reset this when spriteAllocArrayBase is changed, or it may
;   ; point to an out-of-range position.
;   currentSpriteAllocArrayOffset:
;     .db $00
  
  getCurrentSpriteAllocArrayByte:
    .db $A2 ; LDX #$XX
      currentSpriteAllocArrayOffset:
      .db $00
  getSpriteAllocArrayByteWithOffset:
    .db $BD ; LDA $XXXX,X
      spriteAllocArrayBase:
      .dw $0000
    rts
  
;   subSpriteFlickerOn:
;     .db $FF

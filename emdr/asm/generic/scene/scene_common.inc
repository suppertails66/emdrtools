
;==============================================================================
; 
;==============================================================================

;===================================
; misc
;===================================

.enumid 0
;/----------------------------\
;     DON'T CHANGE THESE
; terminator needs to be null,
; and subtitle generator system
; uses hardcoded linebreak value of 2
.enumid sceneOp_terminator
.enumid sceneOp_waitForFrame
.enumid sceneOp_br
;\----------------------------/
.enumid sceneOp_subsOffNoClear
.enumid sceneOp_subsOnNoClear
.enumid sceneOp_swapAndShowBuf
.enumid sceneOp_subsOff
.enumid sceneOp_finishCurrentLine
.enumid sceneOp_setPalette
.enumid sceneOp_writeMem
.enumid sceneOp_writeMemWord
;.enumid sceneOp_setCropOn
.enumid sceneOp_startNewString
.enumid sceneOp_waitForSyncVar
.enumid sceneOp_writePalette
.enumid sceneOp_writeVram
.enumid sceneOp_jump
.enumid sceneOp_jumpIfMaskedEq
.enumid sceneOp_jumpIfMaskedNe
.enumid sceneOp_jumpIfLessThan
.enumid sceneOp_queueSubsOff
.enumid sceneOp_showWithAltSat
.enumid sceneOp_writeBackQueueToAltSat
; .enumid sceneOp_setBoxFadeLevel
; .enumid sceneOp_setLineFloodMode
; .enumid sceneOp_jumpIfLastSyncIdEq
.enumid sceneOp_swapBuf
.enumid sceneOp_loadNewScriptSegment
.enumid sceneOp_callRoutine


.define numSubtitleCompBufferLines 4
.define spritesPerSubtitleCompLineBuffer 8
.define maxNumSubtitleSprites spritesPerSubtitleCompLineBuffer*numSubtitleCompBufferLines
; allocate an extra sprite per line to allow for the outlining algorithm
; (which uses two extra pixel columns, and possibly needs an extra pattern.
; the extra allocation here is not actually USED, but ensures the generated
; outline gets sent.)
.define bytesPerSubtitleCompLineBuffer bytesPerSpritePatternPlane*(spritesPerSubtitleCompLineBuffer+1)
.define sizeOfAllSubtitleCompBuffers numSubtitleCompBufferLines*bytesPerSubtitleCompLineBuffer

; we use a 24-pixel wide area to compose the character data,
; i.e. 3 bytes per line
.define bytesPerSubtitleCharCompBufferLine 3
.define subtitleCharCompBufferSize linesPerRawSceneFontChar*bytesPerSubtitleCharCompBufferLine

; minimum value is 1, to allow outline to be generated above
.define numSubtitleFontCharTopPaddingLines 1
.define numSubtitleFontCharBottomPaddingLines spritePatternH-linesPerRawSceneFontChar-numSubtitleFontCharTopPaddingLines

.define satVramAddr $7F00

; G/R/B
.define defaultSubColor ($7<<3)|($7<<6)|($7)
.define defaultSubShadowColor $0000

; FIXME: this generates more than the 32 sprites than can fit in the queue
; if flood mode is on and all 4 possible lines are used
.define lineFloodModeTargetSpriteCount 9

.define sceneOp_writeMem_pointerBase $C000
.define sceneOp_writeMemWord_pointerBase $A000

.define sceneOp_writeVram_pointerBase $A000

;=====
; speed settings.
; if an action is reliably fast enough,
; it's possible to handle more than one per vsync cycle
;=====

; maximum number of script ops to handle per cycle
; (including character literals, which are costly to render,
; hence the limit of 1)
;.define maxScriptActionsPerIteration 2
; max sprite attributes to generate per cycle
;.define maxSpriteAttrTransfersPerIteration 4
; max sprite graphics to transfer to vram per cycle
;.define maxSpriteGrpTransfersPerIteration 2

;=============================
; structs
;=============================

.struct SubtitleCompBufferLineState
  startPtr              dw
  pixelW                db
  numPatterns           db
  ; the fields below are used during queue evaluation
  ; during composition, this is set to the number of
  ; patterns remaining to be converted and sent
  patternTransfersLeft  db
  ; current getpos
  currentPtr            dw
.endst

.struct SpriteAttribute
  y             dw
  x             dw
  pattern       dw
  flags         dw
.endst

.struct VramTransferStatus
  transferOn            db
  currentStatePtr       dw
  vramPutPos            dw
  lineNum               db
.endst

;===================================
; macros for commonly-needed patch operations
;===================================

.macro fixSprOff ARGS addr
  .bank 0 slot 0
  .orga addr
  .section "fixSprOff \@" overwrite
    ; instead of turning sprites off entirely,
    ; just clear non-subtitle ones out
    ; (NOTE: this takes effect one frame later
    ; than shutting them off entirely would,
    ; so use caution)
    jsr clearAndSendSubtitleExclusionOverwrite
  .ends
.endm

.macro fixDspOff ARGS addr
  .bank 0 slot 0
  .orga addr
  .section "fixDspOff \@" overwrite
    ; turn off only the background
    jsr EX_BGOFF
  .ends
.endm

.macro fixDspOffWithSprClrAndSync ARGS addr
  .bank 0 slot 0
  .orga addr
  .section "fixDspOffWithSprClrAndSync \@" overwrite
    ; swap the order of the operations here --
    ; clear non-sub sprites, wait for sync so
    ; that the effect kicks in the frame after that,
    ; then turn BG off.
    ; this ensures that all layers disappear simultaneously
    ; instead of the sprites disappearing one frame after
    ; the background
    jsr clearAndSendSubtitleExclusionOverwrite
    jsr waitForSync
    jsr EX_BGOFF
  .ends
.endm

.macro fixSprOff_doVarSync ARGS addr
  .bank 0 slot 0
  .orga addr
  .section "fixSprOff_doVarSync \@" overwrite
    ; instead of turning sprites off entirely,
    ; just clear non-subtitle ones out
    ; (NOTE: this takes effect one frame later
    ; than shutting them off entirely would,
    ; so use caution)
    jsr incrementSyncVarCounterAndSprClr
  .ends
.endm

.macro fixDspOff_doVarSync ARGS addr
  .bank 0 slot 0
  .orga addr
  .section "fixDspOff \@" overwrite
    ; turn off only the background
    jsr incrementSyncVarCounterAndBgOff
  .ends
.endm

.macro fixDspOffWithSprClrAndSync_doVarSync ARGS addr
  .bank 0 slot 0
  .orga addr
  .section "fixDspOffWithSprClrAndSync_doVarSync \@" overwrite
    ; swap the order of the operations here --
    ; clear non-sub sprites, wait for sync so
    ; that the effect kicks in the frame after that,
    ; then turn BG off.
    ; this ensures that all layers disappear simultaneously
    ; instead of the sprites disappearing one frame after
    ; the background
    jsr clearAndSendSubtitleExclusionOverwrite
    jsr waitForSync
    jsr incrementSyncVarCounterAndBgOff
  .ends
.endm

;===================================
; scene op macros
;===================================

; FIXME: i'm pretty sure the pce cpu is not clocked
; at exactly 60 frames per second, but is this correct?
;.define framesPerSecond 59.9400599401
;.define framesPerSecond 60
;.define framesPerSecond 60.2585034014
; if you're wondering what the hell this number is:
; i empirically determined while working on the previous game that i had to
; speed up my reference recordings from 41000 hz to 44290 hz to get them to sync
; with the actual game. so this is (41000/44290) * 60.   <-- NOTE FROM FUTURE SELF:
;                                                            how'd you manage to
;                                                            typo 44100 twice in a row!?
; somehow, apparently, it works(?)
; too fast?
;.define framesPerSecond 59.7426055543
.define framesPerSecond 59.7426055543+0.08

.macro cut_resetCompBuffers
  .db sceneOp_resetCompBuffers
.endm

.macro cut_setPalette ARGS palIndex
  .db sceneOp_setPalette
    .db palIndex
.endm

.macro cut_waitForFrame ARGS time
  .if (time+SYNC_offset) - SYNC_time < 0
;    .fail
    .db sceneOp_waitForFrame
      .dw 0
  .else
    .db sceneOp_waitForFrame
      .dw ((time+SYNC_offset) - SYNC_time)
  .endif
.endm

; audacity can report times in absolutely goddamn every format there is...
; except 60fps frames
.macro cut_waitForFrameMinSec ARGS min, sec
  cut_waitForFrame ((min*60)+sec)*framesPerSecond
.endm

.macro cut_prepAndSendGrp ARGS tileIndex
  .db sceneOp_prepAndSendGrp
    .dw tileIndex
.endm

.macro cut_swapAndShowBuf
  .db sceneOp_swapAndShowBuf
.endm

.macro cut_subsOff
  .db sceneOp_subsOff
.endm

.macro cut_writeMem ARGS bank, bankOffset, byteVal
  .db sceneOp_writeMem
    .db bank
    .dw bankOffset+sceneOp_writeMem_pointerBase
    .db byteVal
.endm

.macro cut_writeMemWord ARGS bank, bankOffset, wordVal
  .db sceneOp_writeMemWord
    .db bank
    .dw bankOffset+sceneOp_writeMemWord_pointerBase
    .dw wordVal
.endm

; .macro cut_setCropOn ARGS val
;   .db sceneOp_setCropOn
;     .db val
; .endm

.macro cut_resetSyncTimerFromAdpcm
  .db sceneOp_resetSyncTimerFromAdpcm
.endm

.macro cut_waitForAdpcm ARGS counter
  .db sceneOp_waitForAdpcm
    .db counter
;    .dw time
.endm

; .macro cut_writePalette ARGS dst, sz
;   .db sceneOp_writePalette
;     .dw sz
;     .dw dst
; .endm

.macro cut_writePalette ARGS dst, sz
  .db sceneOp_writePalette
    .dw sz
    .dw dst
.endm

.macro cut_writeVram ARGS srcBank, offset, dst, sz
  .db sceneOp_writeVram
    .db srcBank
    .dw offset
    .dw sz
    .dw dst
.endm

.macro cut_queueSubsOff ARGS time
  .if (time+SYNC_offset) - SYNC_time < 0
    .fail
  .endif

  .db sceneOp_queueSubsOff
    .dw ((time+SYNC_offset) - SYNC_time)
.endm

.macro cut_terminator
  .db sceneOp_terminator
.endm

.macro cut_startNewString ARGS dstaddr
  .db sceneOp_startNewString
    .dw dstaddr
.endm

.macro cut_subsOffNoClear
  .db sceneOp_subsOffNoClear
.endm

.macro cut_subsOnNoClear
  .db sceneOp_subsOnNoClear
.endm

.macro cut_jump ARGS dst
;  @base:
  @cut_jump_base_\@:
  .db sceneOp_jump
    .dw dst-@cut_jump_base_\@
.endm

.macro cut_jumpIfMaskedEq ARGS addr, mask, cmpValue, dst
  @cut_jumpIfMaskedEq_base_\@:
  .db sceneOp_jumpIfMaskedEq
    .dw addr
    .db mask
    .db cmpValue
    .dw dst-@cut_jumpIfMaskedEq_base_\@
.endm

.macro cut_jumpIfMaskedNe ARGS addr, mask, cmpValue, dst
  @cut_jumpIfMaskedNe_base_\@:
  .db sceneOp_jumpIfMaskedNe
    .dw addr
    .db mask
    .db cmpValue
    .dw dst-@cut_jumpIfMaskedNe_base_\@
.endm

.macro cut_jumpIfLessThan ARGS addr, cmpValue, dst
  @cut_jumpIfLessThan_base_\@:
  .db sceneOp_jumpIfLessThan
    .dw addr
    ; mask
    .db $FF
    .db cmpValue
    .dw dst-@cut_jumpIfLessThan_base_\@
.endm

.macro cut_waitForSyncVar ARGS counter
  .db sceneOp_waitForSyncVar
    .db counter
.endm

.macro cut_showWithAltSat ARGS addr
  .db sceneOp_showWithAltSat
    .dw addr
.endm

.macro cut_writeBackQueueToAltSat ARGS addr
  .db sceneOp_writeBackQueueToAltSat
    .dw addr
.endm

; .macro cut_setBoxFadeLevel ARGS level
;   .db sceneOp_setBoxFadeLevel
;     .db level
; .endm

; .macro cut_setLineFloodMode ARGS mode
;   .db sceneOp_setLineFloodMode
;     .db mode
; .endm

; .macro cut_jumpIfLastSyncIdEq ARGS value, target
;   .db sceneOp_jumpIfLastSyncIdEq
;     .db value
;     .dw target
; .endm

.macro cut_swapBuf
  .db sceneOp_swapBuf
.endm

.macro cut_loadNewScriptSegment ARGS bank, bankOffset, size
  .db sceneOp_loadNewScriptSegment
    .db bank
    .dw bankOffset
    ; write size with reverse endianness for convenience
    .db >size
    .db <size
.endm

.macro cut_callRoutine ARGS target
  .db sceneOp_callRoutine
    .dw target
.endm

;===================================
; scene timing hack(?)
;===================================

;.print "here1"
.define SYNC_time 0
.define SYNC_offset 0

.macro SYNC_setTime ARGS newtime
;  .print "here2"
  .redefine SYNC_time newtime
.endm

.macro SYNC_adpcmTime ARGS index, newtime
;  .print "here3"
;  .redefine SYNC_time time
;  cut_resetSyncTimer
  
;  cut_resetSyncTimerFromAdpcm (newtime-SYNC_time)
  cut_waitForAdpcm index
;  cut_resetSyncTimerFromAdpcm
  .redefine SYNC_time newtime
.endm

.macro SYNC_varTime ARGS index, newtime
;  .print "here4"
  cut_waitForSyncVar index
  .redefine SYNC_time newtime
.endm

.macro SYNC_adjustForDelay ARGS offset
  .redefine SYNC_offset (SYNC_offset-(offset))
.endm



.define SCENE_autoPlaceBaseAddr $01C0
.define SCENE_autoPlaceSeparation $18
.define SCENE_autoPlaceParity 0

.define SCENE_currentAutoPlaceAddr SCENE_autoPlaceBaseAddr

.macro SCENE_startNewStringAuto
  cut_startNewString SCENE_currentAutoPlaceAddr
  
  .ifeq SCENE_autoPlaceParity 0
;    cut_prepAndSendGrp SCENE_autoPlaceBaseAddr
    .redefine SCENE_currentAutoPlaceAddr SCENE_currentAutoPlaceAddr+SCENE_autoPlaceSeparation
    .redefine SCENE_autoPlaceParity 1
  .else
;    cut_prepAndSendGrp SCENE_autoPlaceBaseAddr+SCENE_autoPlaceSeparation
    .redefine SCENE_currentAutoPlaceAddr SCENE_currentAutoPlaceAddr-SCENE_autoPlaceSeparation
    .redefine SCENE_autoPlaceParity 0
  .endif
.endm

.macro SCENE_setUpAutoPlace ARGS baseAddr separation
  .redefine SCENE_autoPlaceBaseAddr baseAddr
  .redefine SCENE_autoPlaceSeparation separation
  SCENE_resetAutoPlaceParity
.endm

.macro SCENE_resetAutoPlaceParity
  .redefine SCENE_autoPlaceParity 0
  .redefine SCENE_currentAutoPlaceAddr SCENE_autoPlaceBaseAddr
.endm




; NOTE: maximum delay is 119 frames
.macro SCENE_textBoxOffWithDelay ARGS delay
  cut_setBoxFadeLevel 8+delay
.endm

; NOTE: maximum delay is 120 frames
.macro SCENE_textBoxOnWithDelay ARGS delay
  cut_setBoxFadeLevel (-8)-delay
.endm

.macro SCENE_textBoxOff
  SCENE_textBoxOffWithDelay 0
.endm

.macro SCENE_textBoxOn
  SCENE_textBoxOnWithDelay 0
.endm



.macro SCENE_addString ARGS filename
  .incbin filename
  ; terminator
  .db sceneOp_finishCurrentLine
.endm



; call with all target sprite numbers in raw system format.
; this automatically generates an FFFF-terminated array of the values,
; halved.
.macro SCENE_makeSpriteAllocArray
  .while NARGS > 0
    .if (\1 # 2) != 0
      .fail "SCENE_makeSpriteAllocArray: non-even sprite ID: \1"
    .endif
    
    .db (\1 / 2)
    .shift
  .endr
  .dw $FFFF
.endm

.macro SCENE_makeSpriteAllocArray_byRun
  .while NARGS > 0
    .if NARGS < 2
      .fail "SCENE_makeSpriteAllocArray_byRun: wrong number of args \1"
    .endif
    
    .if (\1 # 2) != 0
      .fail "SCENE_makeSpriteAllocArray_byRun: non-even sprite ID: \1"
    .endif
    
    .rept (\2 / 2) INDEX sprCount
      .db (\1 / 2) + sprCount
    .endr
    
    .rept 2
      .shift
    .endr
  .endr
  .dw $FFFF
.endm

.macro SCENE_makeSpriteAllocArray_byRange
  .while NARGS > 0
    .if NARGS < 2
      .fail "SCENE_makeSpriteAllocArray_byRange: wrong number of args \1"
    .endif
    
    .if (\1 # 2) != 0
      .fail "SCENE_makeSpriteAllocArray_byRange: non-even sprite ID: \1"
    .endif
    
    .rept ((\2 - \1) / 2) INDEX sprCount
;       .print "adding: ",HEX \1 / 2 + sprCount,"\n"
      .db (\1 / 2) + sprCount
    .endr
    
    .rept 2
      .shift
    .endr
  .endr
  .dw $FFFF
.endm

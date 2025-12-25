
;=========================
; memory
;=========================

.define currentLineInterruptNum $28
.define currentThreadId $2C
.define adpcmFetchPos $2E
.define adpcmFetchSrc_lo $2F
.define adpcmFetchSrc_hi $30
.define compressedTextSrc_lo $31
.define compressedTextSrc_hi $32
.define compressedTextCmdByte $33
; tracks number of cmdByte bits processed -- starts at 0x01 and shifted left
; after each operation
.define compressedTextCmdProgress $35
.define vramTargetAddr_lo $3A
.define vramTargetAddr_hi $3B
.define baseMapRsrcBank $3F

.define currentDataBlockPtr_lo $43
.define currentDataBlockPtr_hi $44

; x-pos is handled with a 4-pixel parity.
; 0 = 0px, 1 = 4px, 2 = 8px, etc.
; also seems to apply to y-pos.
; these are set to the exact screen position to be targeted by the
; current print operation.
.define currentTargetScreenX $71
.define currentTargetScreenY $72
; if printing via window, these are added to the window position to get
; the actual position of the target tiles on the screen, i.e. they are the
; current x/y positions of the text relative to the window's interior.
.define windowTextCurrentX $73
.define windowTextCurrentY $74

; temporary, used for both x- and y-pos
;.define print???NextX? $75
; these are in units of tiles, not "4pxes"
.define printWindow_baseTileX $77
.define printWindow_baseTileY $78
.define printWindow_tileW $79
.define printWindow_tileH $7A
.define printWindow_tilemapRestoreAreaBase $7B

.define textPtr $7C

; bit 1 = if set, add 4 (16px) to y on newline, and clear this flag afterward.
;         otherwise, add 2 (8px).
; bit 3 = if set, print 1b sjis kana as katakana. otherwise, hiragana.
; bit 5 = if set, use "portrait-width" dialogue box by default;
;         otherwise, use "full width"?
.define printFlags80 $80
; bit 1 = if set, always use the system card font for printing 8x8 text, even if
;         the target symbol is included in the game's custom font (which includes
;         only a replacement set of digits).
.define printFlags83 $83
; bit 3 = if set, not printing in window?
.define printFlags84 $84

.define EB94StackPos $8C
.define scriptDataStackPos $92
.define currentScriptPtr_lo $93
.define currentScriptPtr_hi $94
.define scriptSubPointer_lo $95
.define scriptSubPointer_hi $96
.define currentScriptThreadId $97
.define currentScriptPauseFlag $A1
.define scriptIndexItem $A4
.define scriptTargetPtrTableAddr_lo $A5
.define scriptTargetPtrTableAddr_hi $A6
.define scriptTargetPtrTableBank $A7
.define scriptTargetThingId $A8
.define uncompressedStringPtr_lo $A9
.define uncompressedStringPtr_hi $AA
.define currentStringTable $AB

; seems to be a stack used for gamescript operations.
; note that this is at the start of the cpu stack area, growing downward,
; with the assumption that neither stack will grow large enough to collide.
.define scriptDataStack $2100

.define input $2633
.define pendingMapRsrcId $263A
.define pendingSubmapId $263B
; the block ID which the current contents of the adpcm buffer came from
.define currentAdpcmBufBlockSrcId $2642
; "block" (resource) id of current map
.define currentMapRsrcId $2643
; use currentThreadId as index into this to get next currentThreadId
; to evaluate? essentially, a single-linked list of threads.
; terminated by any entry >= 0x26 (0x27 appears to be the value the game uses).
.define nextThreadIdArray $2644
; index of first thread to update?
.define initialThreadId $266A
.define threadPriorityArray $266C
.define thread27Priority $2693
.define threadExecPosArray_even $2694
.define threadExecPosArray_odd $26B9
.define threadBankArray $26E0
.define threadExecDelayArray $2706
.define threadSelectedOptionArray $2752
.define scriptBaseBankArray $2ABC
.define scriptPtrLoArray $2A70
.define scriptPtrHiArray $2A96
.define stackPos $2B55
; for handling embedded substrings -- if nonzero when normal printing
; terminates, print routine knows to pop old state and continue loop
.define numPushedTextStates $2B56
.define currentlyPrintingTextSpeed $2B57
.define currentlyPrintingTextDelayCounter $2B58
.define printMode $2B5B
.define textStopFlag $2B5C
.define currentTextStackParamsArray_size $2B5E
.define currentTextStackParamsArray $2B5F
.define currentStringQueuePos $2B7F
.define currentNumberQueuePos $2B80
; ?
.define staticSpriteXLoArray $2D01
; ?
.define staticSpriteXHiArray $2D21
; ?
.define staticSpriteYLoArray $2D41
; ?
.define staticSpriteYHiArray $2D61

.define vramTilemapRwBufferSize $2EA5
.define vramTilemapRwBuffer $2EA6

.define mapStringBlockBaseBank $2F49

; 64 bytes.
; each entry gives the high byte of a vram address (i.e. a 16-tile group)
; which is currently allocated for displaying text.
.define textAllocatedVramHighByteArray $2FF5
; 64 bytes
; flags which tiles of the range covered by the corresponding high byte
; are used (first 8 tiles?)
.define textAllocatedVramSubBitArray_lowHalf $3035
; 64 bytes
; as above for other 8 tiles
.define textAllocatedVramSubBitArray_highHalf $3075

; incoming font data for next character to print
.define fontCharBuf $30D9

.define vramTileDataReadbackBuffer $30F9

; reset to these values for box clear, newline, etc?
.define windowTextBaseX $311B
.define windowTextBaseY $311C
.define openWindowCount $3121
; e.g. npc dialogue gets written here, presumably after being prepared
; or decompressed or something, and then printed
.define textBuffer $3123

; user-configured print speed setting (zero if instant)
.define userPrintSpeed $322B

; user-configured walk speed
; (if debug on and dash button held, overriden to 0x20; otherwise,
; reset with user's chosen value)
;.define userWalkSpeed $322E

; this is copied to currentStringTable when scripts are started
.define scriptStringTableTarget $327A

.define adpcmFetchBuf $3490

; used for registering menu options, at least.
; see e.g. 6D:7622
.define currentWindowOptionRegistryBase $3251

.define bgScrollRefreshFlag $4157
.define currentTextBank $515A

.define compressedRunLenNybbleParity $551D
.define compressedRunRemainingLen $5553
.define compressedLookbackGetpos $5588
.define compressedLookbackPutpos $5591

; used for saving e.g. window size and position data
.define EB94Stack $EB94
; a "list" in which each entry has the form:
; - 1b option count for this window
; - array:
;   - 1b x-pos of option
;   - 1b y-pos of option
.define windowOptionRegistry $EC54

;=========================
; routines
;=========================

.define jmp_start $4000
.define jmp_farcall_bank69 $4003
.define jmp_farcall_bank6A $4006
.define jmp_farcall_bank6B $4009
.define jmp_farcall_bank6C $400C
.define jmp_farcall_bank6D $400F
.define jmp_farcall_bank6E $4012
.define jmp_farcall_bank6F $4015
.define jmp_farcall_bank70 $4018
.define jmp_getNthLinkInMapBlock5LinkList $401E
.define jmp_printTextFromFollowingPtr_instant $403C
.define jmp_jumpThreadExecToFollowingAddr $403F
.define jmp_yield_withDelay $4042
.define jmp_killCurrentThread $4045
.define jmp_startThreadThroughFollowingSpecifier $4060

.define start $4082
.define resetLineInterruptState $414B
.define handleNextLineInterrupt $414D
.define flagBgScrollForRefresh $417B
.define waitForIrq $4194

.define allocTextTile $4241
.define deallocTextTile $42BA
.define isTileTextAllocated $4325

; just an rts, but is called at least once
.define rts_4352 $4352

.define pushToEB94Stack $456D
.define popFromEB94Stack $4577
.define seekEntryAOfStringTableYX $4582
.define seekEntryAOfStringTable $4586
.define multAY $45BB

.define loadMapResourceBanksAndGetPtrHi $4746
.define loadBanksForPointerAndGetHiByte $475E
.define setUpMapResourceBlockAccess $479A

.define getNthLinkInMapBlock5LinkList_includingSize $47BE
.define getNthLinkInMapBlock5LinkList $47FE

.define farcall_mapRsrcBank $4851
.define farcall_bank69 $4857
.define farcall_bank6A $485D
.define farcall_bank6B $4863
.define farcall_bank6C $4869
.define farcall_bank6D $486F
.define farcall_bank6E $4875
.define farcall_bank6F $487B
.define farcall_bank70 $4881
.define farcall_bank71 $4887

.define getNthLinkInAdpcmBufLinkList $48C9

.define openDefaultDialogueWindowIfNoneExists $4930
.define drawWindow_preservingParams $4978
.define drawWindowAndSetDefaultTextPosForStdDialogue $4985
.define closeTopWindowIfAny $4990
.define closeAllWindows $49A0
.define closeWindowsAboveLevel $49A1

.define waitForNextFrame $4A64
.define useFollowingJumpTable $4A76
.define startOptionsMenu $4AAA
; ?
.define setOptionsMenuState $4AB1
.define playWindowOpenSound $4ACD

.define jumpThreadExecToFollowingAddr $4B16
.define startThreadThroughFollowingSpecifier $4B33
.define setUpSpriteFromFollowingData $4D52

.define printTextFromFollowingPtr_withUserSpeed $5006
.define printTextFromFollowingPtr_instant $500A
.define printSomething_withUserSpeed $5027
.define printSomething_instant $502B
.define printFrom3123WithCurrentY_instant $5044
.define printInstant $504C
.define print $504D
.define saveCurrentTextState $510C
.define loadPrevTextState $5117
.define pushCurrentTextState $5122
.define popPrevTextState $513C
.define fetchTextByte $5156
.define copyStringAtFollowingPtrToStdPrepBuf $516B
.define copyStringAtFollowingPtr $5173
.define copyStringToStdPrepBuf $518B
.define copyStringStd $519B
.define makeNumPrintable_YDigits $51BA
.define convertLeadingDigitsToSpaces $51CA
.define convertLeadingDigitsToSkipChars $51CE
.define writeByteAndZeroToOutputStr $51F8
.define writeZeroToOutputStr $5200

.define saveScreenXyPosOfOption $5204
.define setTextPosToOption $5227

.define execAllThreads $5446
.define execThread $5460
.define startThreadWithPriority $547C
.define yield_withDelay $54BF
.define yield $54C4
.define yieldToAY $54CC
.define killCurrentThread $54E1
.define killXThread $54E3

.define setCompressedTextSrc $5500
.define fetchNextCompressionRunLenNybble $551C
.define initCompressedText $553C
.define fetchNextCompressedTextByte $5552

.define setAdpcmFetchSrc $55E3
.define fetchNextByteOfAdpcmBufferedData $55EA

.define allocSpaceForWindowTilemap $570A

.define xyPosToVramAddr $59AF
.define write2WordsToTilemap $59F5
.define writeNWordsToTilemap $59F7
.define write2VerticalWordsToTilemap $5A46
.define writeNVerticalWordsToTilemap $5A48
.define read2WordsFromTilemap $5AC0
.define readNWordsFromTilemap $5AC2
.define read2VerticalWordsFromTilemap $5B15
.define readNVerticalWordsFromTilemap $5B17

.define writeFromVramReadbackBuffer $5B93
.define readToVramReadbackBuffer $5BA5

.define refreshScreenForFrame $5C3C

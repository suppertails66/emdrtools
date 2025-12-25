
.define memFlags $20
; set to $68 via call to EX_MEMOPEN at boot
.define memBase $21
; set to $87 by adding 0x1F to memBase
.define lastMemPage $22

.define currentProgramId $2616
.define currentSomethingId $261F
; the current put position in arcadeCardCachedIdArray (i.e. the least recently
; used slot, where the next piece of data to get cached will go)
.define currentArcadeCardCacheSlot $2620
; array containing IDs of programs (resources?) cached to arcade card
.define arcadeCardCachedIdArray $2621
.define currentArcadeCardAdpcmBufCacheSlot $2629
.define arcadeCardAdpcmBufCachedIdArray $262A

; jump table for access by external modules
.define jmp_startup $3B00
.define jmp_loadPossiblyCachedResource $3B03
;.define jmp_func3B06 $3B06
.define jmp_loadBlockAdpcmBufAreaIfPresent $3B06
.define jmp_setUpForProgramLoad $3B09
.define jmp_adpcmCplay $3B0C
.define jmp_adpcmStop $3B0F
.define jmp_setUpForAdpcmCplay $3B12
.define jmp_adpcmTrans $3B15
.define jmp_cdPlay $3B18
.define jmp_doSomethingAndCdPlay $3B1B
.define jmp_callBios $3B1E
.define jmp_callBios_withAutoRetry $3B21
.define jmp_callPsgBios $3B24

.define startup $3B27
.define loadAndRunProgram $3B55
.define loadPossiblyCachedResource $3B7C
.define loadBlockAdpcmBufAreaIfPresent $3BA1
.define setUpForAdpcmCplay $3BD1
.define adpcmCplay $3BE4
.define adpcmStop $3BF1
.define setUpForProgramLoad $3C07
.define callBios_withAutoRetry $3CFB
.define callBios $3CFF
.define saveBiosParamRegs $3D3E
.define restoreBiosParamRegs $3D49
.define callPsgBios $3D54
.define adpcmTrans $3D63
.define cdPlay $3D81
.define doSomethingAndCdPlay $3DB0
.define cacheToArcadeCardAndAbortIfPossible $3DCE
.define loadFromArcadeCardCacheAndAbortIfPossible $3DBF
.define loadAdpcmBufFromArcadeCardCacheAndAbortIfPossible $3E22
.define cacheAdpcmBufToArcadeCardAndAbortIfPossible $3E34

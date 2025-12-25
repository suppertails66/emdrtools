.if 0
  .include "disasm/game_82_common.inc"
.endif

;============================
; variables
;============================

.define bank6E_managedWindowBaseXArray $7BAE
.define bank6E_managedWindowBaseYArray $7BB1
.define bank6E_managedWindowWArray $7BB4
.define bank6E_managedWindowHArray $7BB7

.define bank6E_currentSubstringCallDepth $7E56

.define bank6E_substringBankCallStack $EDB4
.define bank6E_activeManagedWindowIndex $EDEA

;============================
; routines
;============================

.define bank6E_startSomethingScript $6001
.define bank6E_startScriptIfSomething $6011

.define bank6E_incrementSubWordAndGetResult $6287
.define bank6E_decrementSubWordAndGetResult $6295

.define bank6E_add5ToScriptPos $6449
.define bank6E_add4ToScriptPosAndPause $644D
.define bank6E_add4ToScriptPos $6451
.define bank6E_add3ToScriptPosAndPause $6455
.define bank6E_add3ToScriptPos $6457
.define bank6E_add2ToScriptPosAndPause $645B
.define bank6E_add2ToScriptPos $645D
.define bank6E_add1ToScriptPosAndPause $6461
.define bank6E_add1ToScriptPos $6463
.define bank6E_addYToScriptPos $6466
.define bank6E_addAToScriptPos $6467

.define bank6E_pushScriptByte $6471
.define bank6E_pushScriptWord $6483
.define bank6E_popScriptWord $6497
.define bank6E_peekTopScriptWord $64AB

.define bank6E_prepAndPrintInstant $654C

.define bank6E_bankedPtrLookupAndIdSearch $79D8

.define bank6E_restoreActiveWindowTilemapArea $7C01
.define bank6E_tempSaveCurrentWindowPos $7C51
.define bank6E_restoreTempSavedWindowPos $7C66
.define bank6E_loadActiveManagedWindowPos $7C7B
.define bank6E_setPrepSrc $7CD2
.define bank6E_fetchNextPrepByte $7CDF
.define bank6E_setPrepSrcAndFindYthString $7CF0
.define bank6E_findYthString $7D0E
.define bank6E_prepStringWithStdBufCheck $7D18
.define bank6E_prepStringWithNoBufChecks $7D1B
.define bank6E_initSubstringCall $7E55
.define bank6E_endSubstringCall $7E60
.define bank6E_writeCharToDst $7E6F

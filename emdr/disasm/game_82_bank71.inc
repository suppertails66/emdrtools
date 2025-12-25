.if 0
  .include "disasm/game_82_common.inc"
.endif

.define bank71_printRawString $6000
.define bank71_printRawChar $6026
.define bank71_fetchWindowOpenParams $61BC
.define bank71_rawToOutputCodepoint $62E4

.define bank71_getSpellName $64B9
.define bank71_getPartyCharacterName $6517
.define bank71_writeColoredThingName $6526
.define bank71_writeColoredPartyCharacterName $6532
.define bank71_prepFromStringTable $6587


;=========================
; memory
;=========================



;=========================
; routines
;=========================

.define jmp_start $4000

.define farcall_dynamic $51BF
.define farcall_bank69 $51C5
.define farcall_bank6A $51CB
.define farcall_bank6B $51D1
.define farcall_bank6C $51D7
.define farcall_bank6D $51DD
.define farcall_bank6E $51E3
.define farcall_bank6F $51E9
.define farcall_bank70 $51EF
.define farcall_bank71 $51F5

.define start $5313

.define copyStringAtFollowingPtrToStdPrepBuf $5592
.define copyStringAtFollowingPtr $559A
.define copyStringToStdPrepBuf $55B2
.define copyStringStd $55C2

.define printTextFromFollowingPtr_withUserSpeed $5830
.define printTextFromFollowingPtr_instant $5834
.define printSomething_withUserSpeed $5851
.define printSomething_instant $5855
.define printFrom3123WithCurrentY_instant $5868
.define printInstant $5870
.define print $5871

.define seekEntryAOfStringTableYX $549B
.define seekEntryAOfStringTable $549F

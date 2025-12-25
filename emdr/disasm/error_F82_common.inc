.define startup $4F4C

.define farcall_mapRsrcBank $4DE3
.define farcall_bank69 $4DE9
.define farcall_bank6A $4DEF
.define farcall_bank6B $4DF5
.define farcall_bank6C $4DFB
.define farcall_bank6D $4E01
.define farcall_bank6E $4E07
.define farcall_bank6F $4E0D
.define farcall_bank70 $4E13
.define farcall_bank71 $4E19

.define jumpThreadExecToFollowingAddr $55E5
.define startThreadThroughFollowingSpecifier $5602

.define execAllThreads $4AF5
.define execThread $4B0F
.define startThreadWithPriority $4B2B
.define yield_withDelay $4B6E
.define yield $4B73
.define yieldToAY $4B7B
.define killCurrentThread $4B90
.define killXThread $4B92

.define seekEntryAOfStringTableYX $50E7
.define seekEntryAOfStringTable $50EB

.define copyStringAtFollowingPtrToStdPrepBuf $51DE
.define copyStringAtFollowingPtr $51E6
.define copyStringToStdPrepBuf $51FE
.define copyStringStd $520E

.define printTextFromFollowingPtr_withUserSpeed $547C
.define printTextFromFollowingPtr_instant $5480
.define printSomething_withUserSpeed $549D
.define printSomething_instant $54A1
; actually prints from 31AB here, but whatever
.define printFrom3123WithCurrentY_instant $54B4
.define printInstant $54BC
.define print $54BD

.define fetchTextByte $55AF

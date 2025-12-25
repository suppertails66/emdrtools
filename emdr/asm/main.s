;==============================================================================
; basic includes
;==============================================================================

.include "include/pce_sys.inc"
.include "include/pce_cdbios.inc"

;==============================================================================
; auto-generated global files
;==============================================================================

.include "gen/metabanks.inc"
.include "gen/stringsizes.inc"

;==============================================================================
; debug flags
;==============================================================================

.define DEBUG_BOOT_TO_VISUAL_MODE 0

; 1002: tamrin/atolshan farewell
.define sceneBlockId_01 $20
; 1182: intro cutscene
; (line interrupts)
.define sceneBlockId_flashback $23
; 1282: "a tale from dragon's nest"
.define sceneBlockId_prologue $25
  ; 1382: nec logo + title screen (not in visual test)
  .define sceneBlockId_title $27
; 1402: tamrin/atolshan reunion
; (has line interrupt code, though i'm 99% sure it isn't used)
.define sceneBlockId_03 $28
; 1502: atolshan departs for ishbern, dramatic title sequence
; (line interrupts)
.define sceneBlockId_02 $2A
; 1702: silver dragon cutscene
.define sceneBlockId_04 $2E
; 1882: baggin's dramatic death
; (adpcm audio)
.define sceneBlockId_05 $31
; 1A02: ostracon holds haslam hostage
.define sceneBlockId_06 $34
; 1B82: yaman's dramatic death, saoshuyant's dramatic intro
; (adpcm audio)
.define sceneBlockId_07 $37
; 1D02: tamrin's dramatic revelation
.define sceneBlockId_08 $3A
; 1F82: unused placeholder for a scene that was never implemented
.define sceneBlockId_garVisual $3F
; 2002: unused placeholder for a scene that was never implemented
.define sceneBlockId_tilVisual $40
; 2082: captured by the horus
.define sceneBlockId_09 $41
; 2202: ending part 1 (automatically continues into part 2)
; (adpcm audio)
.define sceneBlockId_ending $44
; 2382: ending part 2 + credits
.define sceneBlockId_ending2 $47
; 2482: ostracon flees
; (adpcm audio)
.define sceneBlockId_os01 $49
; 2502: ostracon breaks crystal
; (adpcm audio)
.define sceneBlockId_os02 $4A

.define DEBUG_BOOT_TO_SCENE 0
.define DEBUG_BOOT_TO_SCENE_TARGET_SCENE sceneBlockId_prologue

;==============================================================================
; basic configuration
;==============================================================================

.emptyfill $FF

; stiiiiiiill waiting on those dynamic bank sizes

; .memorymap
;    defaultslot     2
;    ; ROM area
;    slotsize        $2000
;    slot            0       $0000
;    slot            1       $2000
;    slot            2       $4000
;    slot            3       $6000
;    slot            4       $8000
;    slot            5       $A000
;    slot            6       $C000
;    slot            7       $E000
; .endme

.memorymap
   defaultslot     0
   
   slotsize        $10000
   slot            0       $0000
.endme

; everything goes in the only slot
.slot 0

.rombankmap
  bankstotal numMetabanks
  
  banksize $10000
  banks numMetabanks
.endro

; ROMNAME should be defined via the -D argument in the wla-dx invocation
.background ROMNAME

;==============================================================================
; top-level defines
;==============================================================================

;============================
; misc
;============================

.define metabankSize $10000

;==============================================================================
; top-level macros
;==============================================================================

;============================
; math
;============================

.macro aslByPowerOf2 ARGS multiplier
  .redefine aslByPowerOf2_loopCount (log(multiplier)/log(2))
  .redefine aslByPowerOf2_loopCountCheck floor(aslByPowerOf2_loopCount)
  
  .if (aslByPowerOf2_loopCount != aslByPowerOf2_loopCountCheck)
    .print "aslByPowerOf2: argument (\1) is not a power of 2\n"
    .fail
  .endif
  
  .rept aslByPowerOf2_loopCount
    asl
  .endr
.endm

.macro lsrByPowerOf2 ARGS multiplier
  .redefine lsrByPowerOf2_loopCount (log(multiplier)/log(2))
  .redefine lsrByPowerOf2_loopCountCheck floor(aslByPowerOf2_loopCount)
  
  .if (lsrByPowerOf2_loopCount != lsrByPowerOf2_loopCountCheck)
    .print "lsrByPowerOf2: argument (\1) is not a power of 2\n"
    .fail
  .endif
  
  .rept lsrByPowerOf2_loopCount
    lsr
  .endr
.endm

;============================
; metabanking
;============================

.macro unbackgroundMetabank ARGS name, start, end
;   .redefine test (metabank_\1*metabankSize)+start
;   .redefine test2 (metabank_\1*metabankSize)+end
;   .print test," ",test2,"\n"
  
;   .print "\1 \2 \3\n"
  
  .if ((start < metabank_\1_loadAddr)||(end >= (metabank_\1_loadAddr+metabank_\1_size)))
    .print "Bad metabank unbackground: ",name," ",start," ",end,"\n"
    .print metabank_\1_loadAddr," ",(metabank_\1_loadAddr+metabank_\1_size),"\n"
    .fail
  .endif
  
  .unbackground ((metabank_\1*metabankSize)+start) ((metabank_\1*metabankSize)+end)
.endm

.macro unbackgroundMetabankByRawOffset ARGS name, start, end
  unbackgroundMetabank name, metabank_\1_loadAddr+start, metabank_\1_loadAddr+end
.endm

.function oneIfNonzero(val) abs(sign(val))
.function zeroIfNonzero(val) abs( (oneIfNonzero(val)-1) )

;============================
; sectioning
;============================

.macro makeSectionWithBanks ARGS name,specifiers,bankStart,bankEnd
;  .print content,"\n"
  .if (NARGS == 2)
    .section "\1" \2
  .elif (NARGS == 3)
    .section "\1" \2 BANKS \3
  .else
    .section "\1" \2 BANKS \3-\4
  .endif
.endm

.macro makeSemiSuperfreeSection ARGS name,bankStart,bankEnd
  .if NARGS == 2
    makeSectionWithBanks name,semisuperfree,bankStart
  .else
    makeSectionWithBanks name,semisuperfree,bankStart,bankEnd
  .endif
.endm

.macro makeOverwriteSection ARGS name,metabank,offset,size
  .if NARGS >= 4
    .section "\1" BANK \2 ORGA \3 SIZE \4 OVERWRITE
  .elif NARGS >= 3
    .section "\1" BANK \2 ORGA \3 OVERWRITE
  .endif
.endm

.macro makeLabel ARGS name,metabank,offset
  .section "\1" BANK \2 ORGA \3 OVERWRITE
    \1:
  .ends
.endm

.macro makeFreeSection ARGS name,metabank
  .section "\1" BANK \2 FREE
.endm

.macro makeAppendSection ARGS name,appendSectionName
  .section name APPENDTO appendSectionName AUTOPRIORITY
.endm

.macro makeFinalAppendSection ARGS name,appendSectionName
  .section name APPENDTO appendSectionName PRIORITY -1
.endm

.macro fillWithFF ARGS metabank,start,end
  makeOverwriteSection "fillWithFF \@",metabank,start
    .rept ((end+1)-start)
      .db $FF
    .endr
  .ends
.endm

;============================
; 
;============================

.macro setCurrentModuleName ARGS name
  .redefine currentModuleName \1
.endm

;============================
; self-modifying code shortcuts
;============================

; creates two labels:
; - LABELNAME_op, pointing to the start of the generated instruction
; - LABELNAME, pointing to the contents
.macro makeSelfModifyingLda ARGS label,defaultValue
  {label}_op:
    ; lda #XX
    .db $A9
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingLdx ARGS label,defaultValue
  {label}_op:
    ; ldx #XX
    .db $A2
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingLdy ARGS label,defaultValue
  {label}_op:
    ; ldx #XX
    .db $A4
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingCmp ARGS label,defaultValue
  {label}_op:
    ; cmp #XX
    .db $C9
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingCpx ARGS label,defaultValue
  {label}_op:
    ; cpx #XX
    .db $E0
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingCpy ARGS label,defaultValue
  {label}_op:
    ; cpy #XX
    .db $C0
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingAdc ARGS label,defaultValue
  {label}_op:
    ; adc #XX
    .db $69
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingOra ARGS label,defaultValue
  {label}_op:
    ; ora #XX
    .db $09
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingBra ARGS label,defaultValue
  {label}_op:
    ; bra $XX
    .db $80
  {label}:
    ; param
    .db defaultValue
.endm

.macro makeSelfModifyingAnd ARGS label,defaultValue
  {label}_op:
    ; and #XX
    .db $29
  {label}:
    ; param
    .db defaultValue
.endm

;============================
; 
;============================

.macro makeClaEntryPoint ARGS label
    ; bit #$XX
    .db $89
  {label}:
    cla
.endm

;============================
; 
;============================

.macro braAndFillBytes ARGS distance ISOLATED
  .if distance < 2
    .fail "braAndFillBytes: bad distance (must be positive and at least long enough for BRA instruction)"
  .endif
  
  bra +
    .rept (distance-2)
      nop
    .endr
  +:
.endm

;============================
; 
;============================

; opcode for new dynamic box size command
.define scriptop_dynamicBoxSize $B5

.macro overwriteMapDynamicBox ARGS metabank,offset
  makeOverwriteSection "overwriteMapDynamicBox \@",metabank,offset
    .db scriptop_dynamicBoxSize
  .ends
.endm

;============================
; a goddamn nightmare
;============================

.macro getFileSize ARGS filename,defName
  .fopen \1 fp
  .fsize fp {defName}
  .fclose fp
.endm

.macro importData_split ARGS filename,label,splitPieces,splitSize
  .fopen \1 fp
  .fsize fp importData_split_inFileSize
  .fclose fp
  
  .redefine importData_split_numFullPieces (importData_split_inFileSize / splitSize) & $FFFF
  
  .redefine importData_split_numPartialPieces 0
  .redefine importData_split_partialPieceNumRealBytes (importData_split_inFileSize # splitSize)
  .redefine importData_split_partialPieceNumFillerBytes splitSize-importData_split_partialPieceNumRealBytes
  .if importData_split_partialPieceNumRealBytes != 0
    .redefine importData_split_numPartialPieces 1
  .endif
  
  .redefine importData_split_numOverflowPieces (splitPieces-(importData_split_numFullPieces+importData_split_numPartialPieces))
  
  .if importData_split_numOverflowPieces < 0
    .fail "importData_split: Too few segments specified to fully contain file '\1'"
  .endif
  
;   .print importData_split_numFullPieces," ",importData_split_numPartialPieces," ",importData_split_numOverflowPieces,"\n"
;   .print importData_split_partialPieceNumRealBytes," ",importData_split_partialPieceNumFillerBytes,"\n"
  
;   .section "importData_split \@ 1" superfree
    .rept importData_split_numFullPieces INDEX count
      {label}_{count}:
        .incbin \1 SKIP count*splitSize READ splitSize
      {label}_{count}_end:
    .endr
    
    .rept importData_split_numPartialPieces INDEX count
      {label}_{count+importData_split_numFullPieces}:
        .incbin \1 SKIP (count+importData_split_numFullPieces)*splitSize READ importData_split_partialPieceNumRealBytes
        
        .rept importData_split_partialPieceNumFillerBytes
          .db $00
        .endr
      {label}_{count+importData_split_numFullPieces}_end:
    .endr
    
    .rept importData_split_numOverflowPieces INDEX count
      {label}_{count+importData_split_numFullPieces+importData_split_numPartialPieces}:
        .rept splitSize
          .db $00
        .endr
      {label}_{count+importData_split_numFullPieces+importData_split_numPartialPieces}_end:
    .endr
;   .ends
  
  .undef importData_split_inFileSize
.endm

;============================
; pseudo-nested namespaces
;============================

; to simulate nested namespaces, we cobble together a "stack" out of macros
; to track the current/previous total namespace

.define maxNamespaceStackSize 8
.define currentNamespace ""
.define currentNamespaceDepth 0
; "default" namespace
.define namespaceStack0 ""
; .define lastNamespace ""

.macro printVal ARGS val
  .print \1
.endm

.macro redefineWithConcat ARGS redefName,baseVal,addedVal
  .redefine \1 \2\3
.endm

.macro concatNumberedName ARGS redefName,baseVal,name,num
  redefineWithConcat \1,\2,\3\4
.endm

.macro copyVar ARGS value,dst
;   .print "copyVar: ",dst," / ",value," / ",{value},"\n"
  .redefine \2 \1
.endm

.macro copyVarToDerefedDst ARGS value,dst
;   .print "copyVarToDerefedDst: ",dst," / ",value," / ",{value},"\n"
  .redefine {dst} value
.endm

.macro derefAndCopyVar ARGS varName,dst
;   .print "derefAndCopyVar: ",dst," / ",varName," / ",{varName},"\n"
  .redefine \2 {varName}
.endm

.macro copyWithDoubleDeref ARGS src,dst
;   .print "copyWithDoubleDeref: ",dst," / ",src," / ",{src},"\n"
  .redefine {dst} {src}
.endm

.macro concatString ARGS dst,first,second
  .redefine \1 "\2\3"
.endm

.macro pushNamespace ARGS value
  .if (currentNamespaceDepth >= maxNamespaceStackSize)
    .fail "Namespace stack overflow"
  .endif
  
; ;  .print "test: ", { "namespaceStack{currentNamespaceDepth}" }
;   .redefine test { "namespaceStack{currentNamespaceDepth}" }
;   .redefine test {test}
;   .print "test is: ",test,"\n"
; ;  .print "test2 is: ",test2,"\n"
;   printVal test
  
;   .print "1: test = ",{"namespaceStack{currentNamespaceDepth}"},"\n"
  
  ; temp0 = string containing current namespace
  derefAndCopyVar {"namespaceStack{currentNamespaceDepth}"},"includeWithNestedNamespace_temp0"
  ; temp0 = string containing concatenation of current namespace with new,
  ; adding underscore between if not first namespace
  .if (currentNamespaceDepth != 0)
    concatString "includeWithNestedNamespace_temp0",includeWithNestedNamespace_temp0,"_"
  .endif
  concatString "includeWithNestedNamespace_temp0",includeWithNestedNamespace_temp0,value
;  derefAndCopyVar {"namespaceStack{currentNamespaceDepth}"},"includeWithNestedNamespace_temp0"
;  .print includeWithNestedNamespace_temp0,"\n"
  
  .redefine currentNamespaceDepth currentNamespaceDepth+1
  
;   .print "now: ",includeWithNestedNamespace_temp0,"\n"
  
  copyVarToDerefedDst includeWithNestedNamespace_temp0,{"namespaceStack{currentNamespaceDepth}"}
;  .redefine {"namespaceStack{currentNamespaceDepth}"} {"{includeWithNestedNamespace_temp0}"}
;   copyWithDoubleDeref {"namespaceStack{currentNamespaceDepth}"},{"{includeWithNestedNamespace_temp0}"}
;   .print "test2 = ",{"namespaceStack{currentNamespaceDepth}"},"\n"
  .redefine currentNamespace {"namespaceStack{currentNamespaceDepth}"}
  .redefine currentNamespace {currentNamespace}
  .print "now in namespace: ",currentNamespace,"\n"
  
;  .undefine includeWithNestedNamespace_temp0
  
;   derefAndCopyVar {"namespaceStack{currentNamespaceDepth}"},"includeWithNestedNamespace_temp0"
;   .print includeWithNestedNamespace_temp0,"\n"
.endm

.macro popNamespace
  .if (currentNamespaceDepth <= 0)
    .fail "Namespace stack underflow"
  .endif
  
  .redefine currentNamespaceDepth currentNamespaceDepth-1
.endm

.macro topNamespace ARGS dst
  derefAndCopyVar {"namespaceStack{currentNamespaceDepth}"},"includeWithNestedNamespace_temp0"
  copyVar includeWithNestedNamespace_temp0,\1
.endm

;============================
; string tables
;============================

.macro startStrTableSection ARGS bankName,fileNameBase
  .section "makeStrTableInclude \2 \@" BANK metabank_\1 FREE
.endm

;==============================================================================
; unbackgrounds
;==============================================================================

;==============================================================================
; modules
;==============================================================================

;============================
; map scripts
;============================

; ** THESE MUST COME FIRST, BECAUSE REFERENCING A LABEL IN AN EXTERNAL
;    NAMESPACE APPARENTLY DOES NOT WORK IF THE NAMESPACE DEFINITION DOES NOT
;    LEXICALLY PRECEDE THE REFERENCE. **
; game module needs to refer to data embedded in the script area to make
; its subtitle index area.
; sure hope we never have to do it the other way around or i guess this'll just
; be impossible!



.macro prepMapInc ARGS id
  .redefine mapId id
  .redefine mapIdString {"{%.2X{mapId}}"}
  .redefine mapNamespaceName {"map{mapIdString}"}
.endm

; functions can't be defined multiple times within different namespaces,
; apparently, so this has to go outside and before all the map includes
.function getPushCmdLen(val) ((val < $E)*1) + (((val >= $D) && (val < $100))*2) + (((val >= $100) && (val < $10000))*3)

; wla-dx will not correctly handle an include within a loop, so yes, these must be
; manually handled one by one like this

prepMapInc $02
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $03
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $04
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $05
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $06
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $07
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $08
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $09
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $0A
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $0B
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $0C
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $0D
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $0E
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $0F
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $10
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $11
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $12
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $13
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $14
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $15
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $16
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $17
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $18
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $19
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $1A
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $1B
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $1C
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $1D
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $50
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $51
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $52
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

prepMapInc $53
pushNamespace mapNamespaceName
  .include "modules/map.s" NAMESPACE currentNamespace ISOLATED
popNamespace

;============================
; all other non-scene files
;============================

pushNamespace "boot"
  .include "modules/boot.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "game"
  .include "modules/game.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "mbman"
  .include "modules/mbman.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "error"
  .include "modules/error.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "slot"
  .include "modules/slot.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "shoot"
  .include "modules/shoot.s" NAMESPACE currentNamespace ISOLATED
popNamespace

;============================
; scenes
;============================

pushNamespace "scene_1002"
  .include "modules/scene_1002.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1182"
  .include "modules/scene_1182.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1282"
  .include "modules/scene_1282.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1382"
  .include "modules/scene_1382.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1402"
  .include "modules/scene_1402.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1502"
  .include "modules/scene_1502.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1702"
  .include "modules/scene_1702.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1882"
  .include "modules/scene_1882.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1A02"
  .include "modules/scene_1A02.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1B82"
  .include "modules/scene_1B82.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_1D02"
  .include "modules/scene_1D02.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_2082"
  .include "modules/scene_2082.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_2202"
  .include "modules/scene_2202.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_2382"
  .include "modules/scene_2382.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_2482"
  .include "modules/scene_2482.s" NAMESPACE currentNamespace ISOLATED
popNamespace

pushNamespace "scene_2502"
  .include "modules/scene_2502.s" NAMESPACE currentNamespace ISOLATED
popNamespace

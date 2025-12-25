
;==============================================================================
; generic resources for "game-like" modules
;==============================================================================

; "game-like" modules use the following paradigm:
; - MPR2 = fixed bank (module "kernel")
; - MPR3 = free code bank for farcall code
; - MPR4-6 = used for data access
; - MPR7 = "extra memory" in page 87 (switched to BIOS ROM when needed)
; these modules also use the same basic threading system, print routines, etc.

; this format is used by:
; - game
; - mbman
; - error

.define fontChar_newline $0D

.define fontChar_space $20
.define fontChar_exclamationMark $21
.define fontChar_hyphen $2D
.define fontChar_period $2E
.define fontChar_questionMark $3F
.define fontChar_ellipsis $5E
.define fontChar_dash $5F

; NEW
.define fontChar_digitSpace $7E

;============================
; farcall
; 
; REQUIRED DEFINES:
;   farcallarea_start
;   farcallarea_end
;   farcall_bank69
;============================

; ; internal generator for farcall/farjmp
; .macro gen_farcallorJmp ARGS instr,label
;   \1 (farcall_bank69)+(6*((:label)-farcallarea_start))
;   bit label.w
; .endm

.macro farcall ARGS label
  ; HACK: what we'd really like to do here is:
  ;   if (:label-farcallarea_start) == 0
  ;     jsr farcall_bank69
  ;   elif (:label-farcallarea_start) == 1
  ;     jsr farcall_bank6A
  ;   else
  ;   ...
  ; 
  ; unfortunately, the label's actual value is not known until link time,
  ; while if/else constructs are evaluated at compile time.
  ; so instead, we have to make this work as an equation that can be resolved
  ; during linking.
  ;
  ; all farcall routines are sequentially located and 6 bytes each (except the
  ; final one, which is shorter, but that doesn't matter for this purpose),
  ; so we can simply do a multiplication by 6 here.
  ; because of the restriction described above, we can't check for a bad bank
  ; value and give an error if it's not actually in the callable area.
  
;   gen_farcallorJmp "jsr",label
  jsr (farcall_bank69)+(6*((:label)-farcallarea_start))
  bit label.w
.endm

; .macro farjmp ARGS label
; ;   jmp (farcall_bank69)+(6*((:label)-farcallarea_start))
; ;   bit label.w
;   gen_farcallorJmp "jmp",label
; .endm

; for cases where we're farcalling an existing routine which does not have a
; label in wla-dx, and we therefore can't get the bank number from the linker
.macro farcall_oldcode ARGS dst,bank
  jsr (farcall_bank69)+(6*(bank-$69))
  bit dst.w
.endm

.macro makeSuperfreeFarcallSection ARGS name
;  concatString makeSuperfreeFarcallSection_temp0,currentModule,currentNamespace
;  concatString makeSuperfreeFarcallSection_temp0,makeSuperfreeFarcallSection_temp0,": "
;   makeSemiSuperfreeSection makeSuperfreeFarcallSection_temp0,farcallarea_start,farcallarea_end
  makeSemiSuperfreeSection name,farcallarea_start,farcallarea_end
.endm

;============================
; string tables
; 
; REQUIRED DEFINES:
;============================

.macro rewriteYXStrTableRef ARGS metabankNum,baseAddr,label
;  .print metabankNum," ",baseAddr,"\n"
  .section "rewriteYXStrTableRef \1 \2" BANK metabankNum ORGA baseAddr OVERWRITE
    ldy #>label
    ldx #<label
  .ends
.endm

.macro rewriteStringRef ARGS metabankNum,baseAddr,label
  .section "rewriteStringRef \1 \2" BANK metabankNum ORGA baseAddr OVERWRITE
    bit label.w
  .ends
.endm

.macro rewriteStringPtr ARGS metabankNum,baseAddr,label
;  .print "\1 \2 \3\n"
  .section "rewriteStringPtr \1 \2" BANK metabankNum ORGA baseAddr OVERWRITE
    .dw label
  .ends
.endm

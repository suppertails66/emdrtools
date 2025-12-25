;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "game"

;==============================================================================
; top-level includes
;==============================================================================

.include "gen/game/printing.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/game/rawstring.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/game/rawstring_main.inc" NAMESPACE currentNamespace ISOLATED

.include "modules/game/memory.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; unused space at end of bank
unbackgroundMetabank "game_main", $5E40, $5FFF
unbackgroundMetabank "game_bank69", $7E40, $7FFF
unbackgroundMetabank "game_bank6A", $7D40, $7FFF
unbackgroundMetabank "game_bank6B", $7A10, $7FFF
unbackgroundMetabank "game_bank6C", $7E90, $7FFF
; unbackgroundMetabank "game_bank6D", $79C0, $7FFF
; HACK: the last part of this bank is reserved for memory used by the
; subtitle system. when subtitles are in use, this bank is loaded in MPR4
; rather than MPR3.
; because of (sigh) wla-dx limitations, we have no way of simply putting
; the reserved memory in that location and referring to it as-is; the
; assembler can only treat it as though it were in one location, MPR3.
; so instead, we have a separate "virtual" bank in MPR4 that we write the
; subtitle memory data to, then manually paste that over the reserved area
; after running the assembler.
unbackgroundMetabank "game_bank6D", $79C0, $7A00
  unbackgroundMetabank "game_bank6D_subarea", $9A00, $9FFF
unbackgroundMetabank "game_bank6E", $7EA0, $7FFF
unbackgroundMetabank "game_bank6F", $7F80, $7FFF
unbackgroundMetabank "game_bank70", $7F90, $7FFF
; unbackgroundMetabank "game_bank71", $7900, $7FFF
unbackgroundMetabank "game_bank71", $78F1, $7FFF
unbackgroundMetabank "game_bank73", $6950, $7FFF

; string tables
.include "gen/unbg/game_bank69_table_0x3AD6.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank6A_table_0x442C.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank71_table_0x12595.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank71_table_0x13090.inc" NAMESPACE currentNamespace ISOLATED

; hardcoded strings
.include "gen/unbg/game_bank69_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank6A_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank6B_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank6C_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank6D_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank6E_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank6F_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank70_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/game_bank73_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; top-level defines
;==============================================================================

;============================
; banking
;============================

.define farcallarea_start metabank_game_farcallarea_start
; end is exclusive in our definition but must be inclusive for wla-dx's purposes
.define farcallarea_end (metabank_game_farcallarea_end-1)

;==============================================================================
; sub-includes
;==============================================================================

.include "generic/gamelike.inc" NAMESPACE currentNamespace ISOLATED
.include "generic/scene.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; generic modifications
;==============================================================================

.include "generic/gamelike/rawstring.s" NAMESPACE currentNamespace ISOLATED
.include "generic/gamelike/printing.s" NAMESPACE currentNamespace ISOLATED

.include "generic/scene/scene_game.s" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; string replacements
;==============================================================================

;============================
; new tables
;============================

; can't do this -- no includes in macros
; makeStrTableInclude "game_bank69","game_bank69_table_0x3AD6"
; makeStrTableInclude "game_bank6A","game_bank6A_table_0x442C"
; makeStrTableInclude "game_bank71","game_bank71_table_0x12595"
; makeStrTableInclude "game_bank71","game_bank71_table_0x13090"

startStrTableSection "game_bank69","game_bank69_table_0x3AD6"
  .include "gen/strtbl/game_bank69_table_0x3AD6.inc" NAMESPACE currentNamespace ISOLATED
.ends

startStrTableSection "game_bank6A","game_bank6A_table_0x442C"
  .include "gen/strtbl/game_bank6A_table_0x442C.inc" NAMESPACE currentNamespace ISOLATED
.ends

startStrTableSection "game_bank71","game_bank71_table_0x12595"
  .include "gen/strtbl/game_bank71_table_0x12595.inc" NAMESPACE currentNamespace ISOLATED
.ends

startStrTableSection "game_bank71","game_bank71_table_0x13090"
  .include "gen/strtbl/game_bank71_table_0x13090.inc" NAMESPACE currentNamespace ISOLATED
.ends

;============================
; use new tables
;============================

rewriteYXStrTableRef metabank_game_bank69,$7CDE,game_bank69_table_0x3AD6_0
rewriteYXStrTableRef metabank_game_bank69,$7D6D,game_bank69_table_0x3AD6_7
rewriteYXStrTableRef metabank_game_bank69,$7E0A,game_bank69_table_0x3AD6_11

rewriteYXStrTableRef metabank_game_bank6A,$6784,game_bank6A_table_0x442C_10
rewriteYXStrTableRef metabank_game_bank6A,$73A2,game_bank6A_table_0x442C_40
rewriteYXStrTableRef metabank_game_bank6A,$73BF,game_bank6A_table_0x442C_46
rewriteYXStrTableRef metabank_game_bank6A,$778D,game_bank6A_table_0x442C_0
rewriteYXStrTableRef metabank_game_bank6A,$7B62,game_bank6A_table_0x442C_22
rewriteYXStrTableRef metabank_game_bank6A,$7C91,game_bank6A_table_0x442C_27

rewriteYXStrTableRef metabank_game_bank71,$649C,game_bank71_table_0x12595_0
rewriteYXStrTableRef metabank_game_bank71,$64A7,game_bank71_table_0x12595_186
rewriteYXStrTableRef metabank_game_bank71,$64AD,game_bank71_table_0x12595_177
rewriteYXStrTableRef metabank_game_bank71,$64B3,game_bank71_table_0x12595_161
rewriteYXStrTableRef metabank_game_bank71,$64BE,game_bank71_table_0x13090_108
; rewriteYXStrTableRef metabank_game_bank71,$64DC,game_bank71_table_0x13090_5
rewriteYXStrTableRef metabank_game_bank71,$64DC,game_bank71_table_0x12595_5
rewriteYXStrTableRef metabank_game_bank71,$651C,game_bank71_table_0x12595_145
rewriteYXStrTableRef metabank_game_bank71,$6548,game_bank71_table_0x12595_0
rewriteYXStrTableRef metabank_game_bank71,$654E,game_bank71_table_0x12595_186
rewriteYXStrTableRef metabank_game_bank71,$6556,game_bank71_table_0x12595_5
rewriteYXStrTableRef metabank_game_bank71,$655C,game_bank71_table_0x12595_5
rewriteYXStrTableRef metabank_game_bank71,$656D,game_bank71_table_0x12595_145

; uses seekEntryAOfStringTable instead of seekEntryAOfStringTableYX, manually
; setting the target address
.section "bank71 manual string table update" BANK metabank_game_bank71 ORGA $7081 OVERWRITE
  ldx #<game_bank71_table_0x13090_0
  stx $7C.b
  ldx #>game_bank71_table_0x13090_0
  stx $7D.b
.ends

;============================
; update references to hardcoded strings that are also part of string tables
;============================

rewriteStringRef metabank_game_bank69,$7D15,game_bank69_table_0x3AD6_10

rewriteStringRef metabank_game_bank6A,$76D0,game_bank6A_table_0x442C_3
rewriteStringRef metabank_game_bank6A,$7709,game_bank6A_table_0x442C_4
rewriteStringRef metabank_game_bank6A,$779B,game_bank6A_table_0x442C_5
rewriteStringRef metabank_game_bank6A,$790D,game_bank6A_table_0x442C_7
rewriteStringRef metabank_game_bank6A,$7917,game_bank6A_table_0x442C_8
rewriteStringRef metabank_game_bank6A,$7921,game_bank6A_table_0x442C_9
rewriteStringRef metabank_game_bank6A,$792E,game_bank6A_table_0x442C_20
rewriteStringRef metabank_game_bank6A,$7942,game_bank6A_table_0x442C_21
rewriteStringRef metabank_game_bank6A,$7A5B,game_bank6A_table_0x442C_24
rewriteStringRef metabank_game_bank6A,$7AC3,game_bank6A_table_0x442C_24
rewriteStringRef metabank_game_bank6A,$7B77,game_bank6A_table_0x442C_25
rewriteStringRef metabank_game_bank6A,$7B8E,game_bank6A_table_0x442C_26

; moved to new indices to accommodate additional system menu options
; rewriteStringRef metabank_game_bank6A,$7C11,game_bank6A_table_0x442C_31
; rewriteStringRef metabank_game_bank6A,$7C4A,game_bank6A_table_0x442C_32
rewriteStringRef metabank_game_bank6A,$7C11,game_bank6A_table_0x442C_32
rewriteStringRef metabank_game_bank6A,$7C4A,game_bank6A_table_0x442C_33

rewriteStringRef metabank_game_bank6A,$7103,game_bank6A_table_0x442C_36
rewriteStringRef metabank_game_bank6A,$71DF,game_bank6A_table_0x442C_37
rewriteStringRef metabank_game_bank6A,$7376,game_bank6A_table_0x442C_38
rewriteStringRef metabank_game_bank6A,$7382,game_bank6A_table_0x442C_39
rewriteStringRef metabank_game_bank6A,$7360,game_bank6A_table_0x442C_46
rewriteStringRef metabank_game_bank6A,$7165,game_bank6A_table_0x442C_52
rewriteStringRef metabank_game_bank6A,$71EC,game_bank6A_table_0x442C_52
rewriteStringRef metabank_game_bank6A,$6E59,game_bank6A_table_0x442C_53
rewriteStringRef metabank_game_bank6A,$6E60,game_bank6A_table_0x442C_54

rewriteStringRef metabank_game_bank71,$650B,game_bank71_table_0x12595_3
rewriteStringRef metabank_game_bank71,$64E9,game_bank71_table_0x12595_4
rewriteStringRef metabank_game_bank71,$6569,game_bank71_table_0x12595_4

; self-modified "A B C" string in debug menu
rewriteStringPtr metabank_game_bank69,$7432,(game_bank69_0x3446+($744B-$7446))

;============================
; insert new hardcoded strings
;============================

.include "gen/string_sets/game_bank69_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/game_bank6A_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/game_bank6B_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/game_bank6C_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/game_bank6D_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/game_bank6E_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/game_bank6F_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/game_bank70_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/game_bank73_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

;============================
; updated hardcoded string references
;============================

.include "gen/string_overwrites/game_bank69_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/game_bank6A_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/game_bank6B_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/game_bank6C_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/game_bank6D_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/game_bank6E_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/game_bank6F_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/game_bank70_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/game_bank73_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; scripting system modifications
;==============================================================================

; mercifully, the scripting system is found only in this module, so we don't
; have to jump through the hoops of writing generic code here

;============================
; 
;============================

makeOverwriteSection "script system dynamic size op 1",metabank_game_bank6E,$61A0
  .dw scriptop_dynamicBoxSize_handler
.ends

makeFreeSection "script system dynamic size op 2",metabank_game_bank6E
  scriptop_dynamicBoxSize_handler:
    ; set up as though printing
    
    ; set dst for prepped text
    lda #$23
    sta $7E.b
    lda #$31
    sta $7F.b
    ; set string table
    lda scriptStringTableTarget.w
    sta currentStringTable.b
    
    ; fetch target string num from (assumed) A1 op that follows this
    ; and prep that string
    iny
    lda (currentScriptPtr_lo.b),Y
    farcall_oldcode bank6E_prepStringWithStdBufCheck,$6E
    
    lda #$01
    ; NOTE: note that we reset only the text x/y position here.
    ; the dummy print does depend in part on the currently existing window size
    ; parameters: 
    ; - the normal line overflow checks must see the print as being in a valid
    ;   position to fit on a line (i.e. yPos + 2 must not exceed windowH)
    ; - half-tile x-position must not exceed the hardcoded limit of 0x40 (otherwise,
    ;   it will wrap to 0)
    ; this op is only used in cases where the game already set up a valid window,
    ; so we only need to reset x/y to 1 to get the result we want.
    ; TODO: do these need to be pushed and restored?
    sta auto_zp_windowTextCurrentX.b
    sta auto_zp_windowTextCurrentY.b
    sta dummyPrintOn.w
    stz printWindow_subX.w
      jsr printFrom3123WithCurrentY_instant
    stz dummyPrintOn.w
    
    farcall finishDynamicSizeOp
    
    ; end call in usual manner, opening the new window
    jmp $6B85
.ends

makeSemiSuperfreeSection "script system dynamic size op 3",metabank_game_bank69,metabank_game_bank71
  finishDynamicSizeOp:
    ; convert target width from half-tiles to whole
    lda auto_zp_windowTextCurrentX.b
;    ina
    asl
    asl
    clc
    adc printWindow_subX.w
    pha
      ; account for the +1 base for currentX,
;       ; but also subtract 1 from computed width to account for blank
;       ; pixel column on right of string
      sec
      sbc #4
      sta @origWidth_op+1.w
    pla
    adc #3
      lsr
      lsr
      lsr
      ; we need 1 extra tile compared to whatever this gives us, because
      ; we have to account for the window interior
      ina
      
      ; that becomes the width of the new window
      sta auto_zp_printWindow_tileW.b
      pha
        ; center horizontally
        lda #$20
        sec
        sbc auto_zp_printWindow_tileW.b
        lsr
        sta auto_zp_printWindow_baseTileX.b
      pla
      dea
    
    ; offset is (windowInteriorSize-stringSize)/2
;     @pixelWidth_op:
;     lda #$00
    asl
    asl
    asl
    sec
    @origWidth_op:
    sbc #$00
    bcc +
      lsr
      sta pendingAutoOffset.w
    +:
    rts
.ends

;==============================================================================
; menu modifications
;==============================================================================

;============================
; routines for printing
; material in narrow font
;============================

makeFreeSection "print instant narrow 1",metabank_game_main
  printInstant_narrow:
    ; HACK: game was never designed to allow printing to start in anything
    ; other than mode 0. we very forcefully disable the normal reset code,
    ; which is in the middle of a long routine, by temporarily overwriting it.
    
    lda printMode.w
    pha
      lda #$02
      sta printMode.w
    
      ; this changes STZ printMode [$2B5B] to LDA $2B5B, which in the context of
      ; the routine makes it functionally useless and causes whatever print mode
      ; was already selected to be used
      lda #$AD
      sta $506C.w
        cla
        jsr $504D
      ; restore STZ that we overwrote
      lda #$9C
      sta $506C.w
    pla
    sta printMode.w
    
    rts
.ends

makeFreeSection "printItemName_narrow_instant 1",metabank_game_bank71
  printItemName_narrow_instant:
    ldy #>game_bank71_table_0x12595_5
    ldx #<game_bank71_table_0x12595_5
    jsr seekEntryAOfStringTableYX
    jmp printInstant_narrow
.ends

makeFreeSection "printPartyMemberName_narrow_instant 1",metabank_game_bank71
  printPartyMemberName_narrow_instant:
    ldy #>game_bank71_table_0x12595_145
    ldx #<game_bank71_table_0x12595_145
    jsr seekEntryAOfStringTableYX
    jmp printInstant_narrow
.ends

makeFreeSection "printLocationName_narrow_instant 1",metabank_game_bank71
  printLocationName_narrow_instant:
    cmp #$FD
    bcc +
    ; debug locations
      sec
      sbc #$FD
      ldy #>game_bank71_table_0x12595_0
      ldx #<game_bank71_table_0x12595_0
      bra @done
    ; standard locations
    +:
    ldy #>game_bank71_table_0x12595_186
    ldx #<game_bank71_table_0x12595_186
    
    @done:
    jsr seekEntryAOfStringTableYX
    jmp printInstant_narrow
.ends

;============================
; item stats display
;============================

;=====
; narrow font for item name
;=====

makeOverwriteSection "item stats display: name 1",metabank_game_bank69,$7C94
  farcall printItemName_narrow_instant
.ends

;=====
; base x-pos of right side of weapon range display
;=====

makeOverwriteSection "item stats display: range 1",metabank_game_bank69,$7D74
  lda #$0F-2
.ends

;=====
; color change buffer
;=====

makeOverwriteSection "item stats display: color change buffer 1",metabank_game_bank69,$7CB2
  sta game_bank69_0x3E2D+1.w
.ends

;============================
; item info details
; (for key items only?)
;============================

;=====
; narrow font for item name
;=====

makeOverwriteSection "item info details: name 1",metabank_game_bank6A,$7775
  farcall printItemName_narrow_instant
.ends

;============================
; item menu
;============================

;=====
; self-modified "use" option color
;=====

makeOverwriteSection "item menu: use color 1",metabank_game_bank6A,$74FF
  sta game_bank6A_0x43A0+6.w
.ends

makeOverwriteSection "item menu: use color 2",metabank_game_bank6A,$7530
  ldy game_bank6A_0x43A0+6.w
.ends

;=====
; self-modified "drop" option color
;=====

makeOverwriteSection "item menu: drop color 1",metabank_game_bank6A,$751A
  stx game_bank6A_0x43A0+20.w
.ends

makeOverwriteSection "item menu: drop color 2",metabank_game_bank6A,$7544
  ldy game_bank6A_0x43A0+20.w
.ends

;============================
; item menu use/give/drop menu
;============================

;=====
; narrow font for selected item name in prompt window
;=====

makeOverwriteSection "item use/give/drop menu: item name 1",metabank_game_bank6A,$74E5
  farcall printItemName_narrow_instant
.ends

;=====
; alt prompt string for using an item as opposed to transferring it
;=====

makeOverwriteSection "item use/give/drop menu: alt use item prompt 1",metabank_game_bank6A,$759C
  bit useItemOnWhoMsg.w
.ends

makeFreeSection "item use/give/drop menu: alt use item prompt 2",metabank_game_bank6A
  useItemOnWhoMsg:
    .incbin "out/script/game_new/game_new_useOnWho.bin"
.ends

;============================
; equipment menu
;============================

;=====
; narrow font for item name
;=====

makeOverwriteSection "equipment menu: name 1",metabank_game_bank6A,$6E04
  farcall printItemName_narrow_instant
.ends

;============================
; status menu
;============================

;=====
; stats page: window x
;=====

makeOverwriteSection "status menu: stats page x 1",metabank_game_bank6A,$667F
  lda #$12
.ends

;=====
; stats page: window w
;=====

makeOverwriteSection "status menu: stats page width 1",metabank_game_bank6A,$6687
  lda #$0E-2
.ends

;============================
; system menu
;============================

;=====
; cursor w
;=====

makeOverwriteSection "system menu: cursor w 1",metabank_game_bank6A,$7B92
  ldy #$02+1
.ends

;============================
; shop party buyer select
;============================

;=====
; narrow font for character name
;=====

; makeOverwriteSection "shop party buyer select menu: name 1",metabank_game_bank6A,$7A9C
;   farcall printPartyMemberName_narrow_instant
; .ends

;=====
; window width
;=====

makeOverwriteSection "shop party buyer select menu: window width 1",metabank_game_bank6E,$764A
  lda #$09+2
.ends

;=====
; x-pos of count of carried items
;=====

makeOverwriteSection "shop party buyer select menu: number pos 1",metabank_game_bank6A,$7AA2
  lda #$0F+3
.ends

;=====
; use new buffer
;=====

makeOverwriteSection "shop party buyer select menu: new num buffer 1",metabank_game_bank6A,$7AAF
  sta game_bank6A_0x5B06+0.w
.ends

;=====
; window position offset
;=====

; makeOverwriteSection "shop party buyer select menu: pos offset 1",metabank_game_bank6E,$7652
;   jsr drawPartyBuyerWindow_new
; .ends
; 
; makeFreeSection "shop party buyer select menu: pos offset 2",metabank_game_bank6E
;   drawPartyBuyerWindow_new:
;     dec printWindow_baseTileX.b
;     ; make up work
;     jsr drawWindow_preservingParams
;     inc printWindow_baseTileX.b
;     rts
; .ends

;============================
; shop party seller select
;============================

;=====
; narrow font for character name
; (shared with lineup order menu)
;=====

; makeOverwriteSection "shop party seller select menu: name 1",metabank_game_bank6A,$7A50
;   farcall printPartyMemberName_narrow_instant
; .ends

;=====
; window width
;=====

makeOverwriteSection "shop party seller select menu: window width 1",metabank_game_bank6E,$7637
  lda #$07+2
.ends

;=====
; cursor width
; (shared with buy menu)
;=====

makeOverwriteSection "shop party seller select menu: cursor width 1",metabank_game_bank6E,$766B
  ldy #$02+1
.ends

;=====
; window position offset
;=====

; makeOverwriteSection "shop party seller select menu: pos offset 1",metabank_game_bank6E,$763F
;   jsr drawPartySellerWindow_new
; .ends
; 
; makeFreeSection "shop party seller select menu: pos offset 2",metabank_game_bank6E
;   drawPartySellerWindow_new:
;     dec printWindow_baseTileX.b
;     ; make up work
;     jsr drawWindow_preservingParams
;     inc printWindow_baseTileX.b
;     rts
; .ends

;============================
; lineup order menu
;============================

;=====
; window width
;=====

makeOverwriteSection "lineup order menu: window width 1",metabank_game_bank6A,$7A0C
  lda #$07+2
.ends

;=====
; cursor width
;=====

makeOverwriteSection "lineup order menu: cursor width 1",metabank_game_bank6A,$7984
  ldy #$02+1
.ends

;============================
; status menu
;============================

;=====
; narrow font for character name
;=====

makeOverwriteSection "status menu: name 1",metabank_game_bank6A,$78FD
  jsr printActivePartMemberName_narrow
.ends

makeFreeSection "status menu: name 2",metabank_game_bank6A
  printActivePartMemberName_narrow:
    ldy $3223.w
    jsr printTextFromFollowingPtr_instant
;     bit game_bank6A_0x467C.w
    bit activePartyMemberPrintStr_narrow.w
    rts
    
  ; HACK: should really be a new string in the script, but this is all we need
  activePartyMemberPrintStr_narrow:
    ; [narrow]
    .db $06
    ; [name]
    .db $13
      ; target
      .db $FE
    .db $00
.ends

;============================
; info menu
;============================

;=====
; cursor width
;=====

makeOverwriteSection "info menu: cursor width 1",metabank_game_bank6A,$76AB
  ldy #$02+1
.ends

;============================
; party menu
;============================

;=====
; cursor width
;=====

makeOverwriteSection "party menu: cursor width 1",metabank_game_bank6A,$7945
  ldy #$02+2
.ends

;============================
; inline script-text op
; buffer
;============================

; i really should have just left this alone, but it's already in the script
; and this is the path of least resistance

makeOverwriteSection "inline script-text op buffer 1",metabank_game_bank6E,$70DB
  sta game_bank6E_0xD0EF.w
.ends

;============================
; select menu
;============================

;=====
; width of menu
;=====

makeOverwriteSection "select menu width 1",metabank_game_bank6A,$617F
  lda #$07+2
.ends

;=====
; width of selection cursor
;=====

makeOverwriteSection "select menu cursor width 1",metabank_game_bank6A,$60F7
  ; note that selection cursor width has granularity of 12px
;  ldy #$02
  ldy #$03
.ends

;============================
; select menu self-modifications
;============================

; various pieces of this menu's generator string are modified in code to produce
; the desired result; we have to update the target positions to match the new
; string

;=====
; color argument of map option
; (changed to red if disabled)
;=====

makeOverwriteSection "select menu self-modify: map color 1",metabank_game_bank6A,$6193
  stx game_bank6A_0x4311+11.w
.ends

makeOverwriteSection "select menu self-modify: map color 2",metabank_game_bank6A,$610D
  ldy game_bank6A_0x4311+11.w
.ends

;=====
; color argument of save option
; (changed to red if disabled)
;=====

makeOverwriteSection "select menu self-modify: save color 1",metabank_game_bank6A,$61C1
  sta game_bank6A_0x4311+28.w
.ends

makeOverwriteSection "select menu self-modify: save color 2",metabank_game_bank6A,$61CB
  sta game_bank6A_0x4311+28.w
.ends

makeOverwriteSection "select menu self-modify: save color 2",metabank_game_bank6A,$612C
  ldy game_bank6A_0x4311+28.w
.ends

;=====
; color argument of teleposta option
; (changed to red if disabled)
;=====

makeOverwriteSection "select menu self-modify: teleposta color 1",metabank_game_bank6A,$61BC
  sty game_bank6A_0x4311+38.w
.ends

makeOverwriteSection "select menu self-modify: teleposta color 2",metabank_game_bank6A,$611F
  ldy game_bank6A_0x4311+38.w
.ends

;=====
; position of teleposta's [opt] specifier
; (overwritten with terminator if teleposta not obtained in order to prevent
; it from appearing in the menu)
;=====

makeOverwriteSection "select menu self-modify: teleposta opt 1",metabank_game_bank6A,$61A9
  sty game_bank6A_0x4311+34.w
.ends

;============================
; left-side hud
;============================

;=====
; move level/status indicator right
;=====

makeOverwriteSection "left-side hud: level/status move 1",metabank_game_bank6A,$73CD
  lda #$0D+1
.ends

;============================
; battle main menu
;============================

;=====
; widen cursor
;=====

makeOverwriteSection "battle main menu cursor size 1",metabank_game_bank6F,$6A1D
  ldy #$01+1
.ends

;============================
; battle debug run menu
;============================

;=====
; widen cursor
;=====

makeOverwriteSection "battle debug run menu cursor size 1",metabank_game_bank6F,$6B68
  ldy #$00+1
.ends

;============================
; location names in (e.g.?) warp menu
;============================

makeOverwriteSection "warp menu location name size 1",metabank_game_bank6A,$6E11
  farcall printLocationName_narrow_instant
.ends

;============================
; hp recovery message: no fixed-width number
;============================

makeOverwriteSection "hp recovery no fixed width 1",metabank_game_bank6C,$7B82
  ; when recovering hp using an item on the overworld, the original game
  ; for some reason uses fixed-width 3-digit output, which adds leading
  ; spaces to pad the number to the specified width.
  ; we don't want that, so we specify 0 to use only as many digits as needed.
;  lda #$03
  lda #$00
.ends

;==============================================================================
; expanded system menu
;==============================================================================

makeOverwriteSection "extra system menu options 1",metabank_game_bank6A,$7BD8
  jmp doExtraSystemMenuOptionCheck
.ends

makeFreeSection "extra system menu options 2",metabank_game_bank6A
  doExtraSystemMenuOptionCheck:
    dea
    bne +
    ; walk speed setting
      jmp $7C47
    +:
    
    ; new voice setting menu
    
    ; open menu window
    jsr printTextFromFollowingPtr_instant
    bit game_bank6A_table_0x442C_34.w
    
    ; select default option (bit 0 of $88 clear = adpcm off)
    ; note the idiosyncratic behavior that both 0 and 1 select the first option
    ; in the menu
    lda #$01
    bbs0 $88,+
      ina
    +:
    ; cursor size
    ldy #$01
    jsr startOptionsMenu
    ; wait for user selection
    -:
      jsr yield
      lda $2A24.w,X
      beq -
    
    jsr closeTopWindowIfAny
    bmi @done
    ; if not cancelled
      ; get inverse of bit 0
      ; (option 0 = on, option 1 = off)
;       dea
      and #$01
      sta @set_op+1.w
      
      lda $88.b
      and #$FE
      @set_op:
      ora #$00
      sta $88.b
    @done:
    jmp $7BDB
.ends

;==============================================================================
; fix out-of-battle agility and action point increase messages
;==============================================================================

; these don't cause the text to pause in the original game so that they
; display at a consistent speed in battle, but disappear immediately
; outside of battle. we now check for them and use alternate versions
; as needed.

makeOverwriteSection "stat up fix 1",metabank_game_bank6C,$7D24
  farcall doNewStatUpMsgChecks
.ends

; makeSemiSuperfreeSection "stat up fix 2",metabank_game_bank69,metabank_game_bank71
makeFreeSection "stat up fix 2",metabank_game_bank6C
  doNewStatUpMsgChecks:
    cmp #$0D
    bne +
    ; agility
      lda #<statUp_agl
      sta textPtr+0.b
      lda #>statUp_agl
      bra @new
    +:
    cmp #$0E
    bne @orig
      ; action points
      lda #<statUp_action
      sta textPtr+0.b
      lda #>statUp_action
      @new:
      sta textPtr+1.b
      lda userPrintSpeed.w
      jmp print.w
    
    @orig:
    farcall_oldcode $6B9A,$70
    rts
    
  statUp_agl:
    .incbin "out/script/game_new/game_new_statup_agl.bin"
  statUp_action:
    .incbin "out/script/game_new/game_new_statup_action.bin"
.ends

;==============================================================================
; misc tweaks
;==============================================================================

;============================
; always enable debug dash
; (hold button 1 when walking)
;============================

makeOverwriteSection "debug dash always on 1",metabank_game_bank6A,$60AF
  nop
  nop
  nop
.ends

;============================
; cutscenes always skippable
;============================

makeOverwriteSection "cutscene skip always on 1",metabank_game_bank6E,$73C9
  nop
  nop
  nop
.ends

;============================
; reduce size of smallest
; selection cursor
;============================

; the smallest selection cursor is 24px wide in the original game.
; i don't believe this size will be usable in english for anything other than
; the numbered option lists found in dialogue. however, with the narrower
; english font, it's actually too wide for that purpose; we'd have to pad the
; numerals with ridiculous margins.
; so i'm reducing this width, globally, from 24px to 16px, which i believe is
; the smallest size that the existing graphics can allow.

makeOverwriteSection "24px selection cursor to 16px 1",metabank_game_bank69,$6EAC
  ; x-offset for rightmost of the two sprites that make up the cursor?
;  .db $08
  .db $00
.ends

;==============================================================================
; battle speedup
;==============================================================================

;============================
; 
;============================

; makeFreeSection "battle speedup self-mod 1",metabank_game_bank70
;   writeAddrPerSpeedup:
;     phx
;     tsx
;       lda $2102.w,X
;       sta $3D.b
;       lda $2103.w,X
;       sta $3E.b
;       
;       ldy #2
;       lda ($3D),Y
;       sta @write_op+1.w
;       iny
;       lda ($3D),Y
;       sta @write_op+2.w
;       iny
;       ; skip second dummy op
;       iny
;       
;       lda JOY.w
;       lsr
;       bcc +
;       ; if button 1 pressed (speedup on), use alt value
;         iny
;       +:
;       
;       lda ($3D),Y
;       @write_op:
;       sta $0000.w
;       
;     plx
;     rts
; .ends

;============================
; move units at 8px per frame
;============================

makeOverwriteSection "battle speedup fast move 1",metabank_game_bank70,$6D30
  jsr doBattleFastMoveCheck
.ends

makeOverwriteSection "battle speedup fast move 2",metabank_game_bank70,$6D4E
  jmp doBattleFastMoveEnd
.ends

makeFreeSection "battle speedup fast move 3",metabank_game_bank70
  doBattleFastMoveCheck:
    ; make up work
    jsr $6D99.w
    
    jsr checkIfSpeedupOn
    
    @speedupChecked:
    ; number of times to loop the movement step
    lda #$04
    bcc +
      ; if button 1 pressed (speedup on), use alt value
      lda #$01
    +:
    sta $6D36.w
    
    ; number of pixels to move per frame
    ; HACK: not thread safe (this is part of a subroutine that is called
    ; elsewhere); we are assuming nothing else will call this while the
    ; current unit is moving
    @end:
    lda #$02
    bcc +
      ; if button 1 pressed (speedup on), use alt value
      lda #$08
    +:
    sta $6D89.w
    rts
  
  doBattleFastKnockbackCheck:
    jsr checkIfSpeedupOn
    
    @speedupChecked:
    ; number of times to loop the movement step
;     lda #$04
    bcc +
      ; if button 1 pressed (speedup on), use alt value
      lda #$01
    +:
    sta $27C4.w,X
    
    bcc +
      ; timer for delay after being hit
;       lda #$3C
      lda #$05
      sta $2882.w,X
    +:
    
    ; HACK: not thread safe
    bra doBattleFastMoveCheck@end
    
  doBattleFastMoveEnd:
    ; reset non-thread-safe unit move value
    clc
    bsr doBattleFastMoveCheck@end
;     bra doBattleFastMoveCheck@speedupChecked
    jmp $6D09
.ends

;============================
; fast "knockback attacks" (usually used by bosses)
;============================

makeOverwriteSection "battle speedup fast knockback 1",metabank_game_bank70,$7173
  jsr doBattleFastKnockbackCheck
.ends

makeOverwriteSection "battle speedup fast knockback 2",metabank_game_bank70,$71AA
  jmp doBattleFastMoveEnd
.ends

;============================
; reduce flash time after unit hit
;============================

makeOverwriteSection "battle speedup fast hit 1",metabank_game_bank70,$70D7
  farcall doBattleFastHitCheck
  nop
  nop
.ends

makeSemiSuperfreeSection "battle speedup fast hit 3",metabank_game_bank69,metabank_game_bank71
  doBattleFastHitCheck:
    ; make up work
    sta $27EA.w,X
    
    lda JOY.w
    lsr
    
    ; number of frames to wait before finishing
    lda #$3C
    bcc +
      ; if button 1 pressed (speedup on), use alt value
      ; (5 is apparently the minimum required to ensure that the hit unit
      ; will flash white for at least 1 frame)
      lda #$05
    +:
    
    ; make up work
    sta $2882.w,X
    rts
.ends

;============================
; reduce enemy spell length
;============================

makeOverwriteSection "battle speedup fast enemy spell 1",metabank_game_bank70,$70A1
  farcall doBattleFastEnemySpellCheck
  nop
  nop
.ends

makeSemiSuperfreeSection "battle speedup fast enemy spell 3",metabank_game_bank69,metabank_game_bank71
  doBattleFastEnemySpellCheck:
    ; make up work
    sta $2836.w,X
    
    lda JOY.w
    lsr
    
    ; number of frames to wait before finishing
    lda #$3C
    bcc +
      ; if button 1 pressed (speedup on), use alt value
;       lda #$01
      lda #$05
    +:
    
    ; make up work
    sta $2882.w,X
    rts
.ends

;============================
; reduce length of death sequence
;============================

makeOverwriteSection "battle speedup fast death 1",metabank_game_bank70,$71DB
  jsr doBattleFastDeathCheck
.ends

makeFreeSection "battle speedup fast death 2",metabank_game_bank70
  doBattleFastDeathCheck:
;     jsr checkIfSpeedupOn
    farcall doBattleFastDeathCheck_2
    sta $71ED.w
    rts
.ends

makeSemiSuperfreeSection "battle speedup fast death 3",metabank_game_bank69,metabank_game_bank71
  doBattleFastDeathCheck_2:
    lda JOY.w
    lsr
    
    ; number of times to loop the wait step
    lda #$10
    bcc +
      ; if button 1 pressed (speedup on), use alt value
      cla
;       lda #$01
    +:
    sta $2882.w,X
    
    ; number of idle frames per loop
    lda #$03
    bcc +
      ; if button 1 pressed (speedup on), use alt value
      cla
    +:
    rts
.ends

;============================
; reduce length of delays from e.g. healing spells
;============================

makeOverwriteSection "battle speedup spells 1",metabank_game_bank70,$7D3F
  jsr doBattleFastSpellCheck
.ends

makeFreeSection "battle speedup spells 2",metabank_game_bank70
  ; returns carry set if speedup on, clear if not
  checkIfSpeedupOn:
    pha
      lda JOY.w
      lsr
    pla
    rts
  
  doBattleFastSpellCheck:
    bsr checkIfSpeedupOn
    
    ; make up work: load delay length
    lda $7D57.w,Y
    
    bcc +
      ; if button 1 pressed (speedup on), use alt value
;       lda #$01
      lda #$05
    +:
    rts
.ends

;============================
; skip flashing animations for all-enemy spells
;============================

makeOverwriteSection "battle speedup all-enemy flash 1",metabank_game_bank70,$7962,32
  farcall doBattleFastAllEnemyFlashSetup
  lsr
  bcs @done
  -:
    farcall doBattleFastAllEnemyFlashCheck
    lda #$03
    jsr yield_withDelay
    dec $28F4.w,X
    bne -
  @done:
  dec $35E2.w
  jmp killCurrentThread
.ends

makeSemiSuperfreeSection "battle speedup all-enemy flash 2",metabank_game_bank69,metabank_game_bank71
  doBattleFastAllEnemyFlashSetup:
    lda JOY.w
    lsr
    bcc +
      ; return bit 0 set
;       lda #$01
      rol
      rts
    +:
    
    ; do setup
    lda #$0A
    sta $28F4.w,X
    
    ; return bit 0 clear
    cla
    rts
  
  doBattleFastAllEnemyFlashCheck:
;     jsr farcall_bank69
;     bit $6E2D.w
    farcall_oldcode $6E2D,$69
    lda #$02
    sta COLOR_CMD.w
    rts
.ends

;============================
; reduce length of delays from e.g. fired arrows and spell projectiles
;============================

; makeOverwriteSection "battle speedup projectiles 1",metabank_game_bank70,$7B9A
;   farcall doBattleFastProjectileCheck
; .ends

; makeSemiSuperfreeSection "battle speedup projectiles 3",metabank_game_bank69,metabank_game_bank71
makeFreeSection "battle speedup projectiles 3",metabank_game_bank6C
;   doBattleFastProjectileCheck:
;     pha
;       lda JOY.w
;       lsr
;     pla
;     
;     bcc +
;       makeSelfModifyingBra "@suppress",0
;       @suppress_start:
;       ; if button 1 pressed (speedup on), use alt value
;       lda #$01
;       @suppress_end:
;     +:
;     
;     ; make up work
;     sta $28F4.w,X
;     lda $2940.w,X
;     rts
;   
;   doTamrinLaserStart:
;     lda #(doBattleFastProjectileCheck@suppress_end-doBattleFastProjectileCheck@suppress_start)
;     sta doBattleFastProjectileCheck@suppress.w
;     
;     ; make up work
;     jsr $4A94
;     cmp #$80
;     bcc +
;       lda #$FB
;       sta $35BC.w
;       lda #$C4
;       sta $35B8.w
;       lda #$09
;       sta $35B9.w
;     +:
;     rts
;   
;   doTamrinLaserEnd:
;     ; make up work
;     farcall_oldcode $6EA5,$6F
;     farcall_oldcode $7F10,$6F
;     stz doBattleFastProjectileCheck@suppress.w
;     rts
;   
;   doParticleCutterStart:
;     ; make up work
; ;     farcall_oldcode $7F02,$6F
; ;     farcall_oldcode $78B0,$6F
; ;     lda #$15
;     farcall_oldcode $6CD5,$6F
;     
;     lda #(doBattleFastProjectileCheck@suppress_end-doBattleFastProjectileCheck@suppress_start)
;     sta doBattleFastProjectileCheck@suppress.w
;     
;     farcall_oldcode $7F10,$6F
;     
;     stz doBattleFastProjectileCheck@suppress.w
;     
;     rts
;   
; ;   doParticleCutterEnd:
; ;     ; make up work
; ;     farcall_oldcode $6EA5,$6F
; ;     farcall_oldcode $7F10,$6F
; ;     stz doBattleFastProjectileCheck@suppress.w
; ;     rts
;   
;   doZendiegLavaStart:
;     lda #(doBattleFastProjectileCheck@suppress_end-doBattleFastProjectileCheck@suppress_start)
;     sta doBattleFastProjectileCheck@suppress.w
;     
;     ; make up work
;     ldx #$08
;     -:
;       phx
;       
;       lda #$20
;       jsr $4ACD
;       farcall_oldcode $7F02,$6F
;       lda #$07
;       farcall_oldcode $7E66,$6F
;       
;       plx
;       dex
;       bne -
;     
;     ; wait for all fired segments to collide
;     farcall_oldcode $7F10,$6F
;     
;     stz doBattleFastProjectileCheck@suppress.w
;     
;     rts
  
  doTamrinLaserStart:
    lda JOY.w
    lsr
    bcc +
      lda #1
      sta doProjectileSpecialSpeedup1@suppress.w
      ; only play one laser sound and do it now
      lda #$18
      jsr playWindowOpenSound
    +:
    
    ; make up work
    jsr $4A94
    cmp #$80
    bcc +
      lda #$FB
      sta $35BC.w
      ; amount of damage = 2500
      lda #$C4
      sta $35B8.w
      lda #$09
      sta $35B9.w
    +:
    
    ldx #$08
    -:
      phx
        ; spawn laser
        farcall_oldcode $7F02,$6F
        lda doProjectileSpecialSpeedup1@suppress.w
        bne ++
          lda #$18
          jsr playWindowOpenSound
          ; wait 7 frames
          lda #$07
          farcall_oldcode $7E66,$6F
        ++:
      plx
      dex
      bne -
    
    farcall_oldcode $6EA5,$6F
    ; wait for end of collision calculations
    farcall_oldcode $7F10,$6F
    
    stz doProjectileSpecialSpeedup1@suppress.w
    rts
  
  doParticleCutterStart:
    ; make up work
;     farcall_oldcode $7F02,$6F
;     farcall_oldcode $78B0,$6F
;     lda #$15
    farcall_oldcode $6CD5,$6F
    
    lda JOY.w
    lsr
    bcc +
      lda #1
      sta doProjectileSpecialSpeedup1@suppress.w
    +:
    
    farcall_oldcode $7F10,$6F
    
    stz doProjectileSpecialSpeedup1@suppress.w
    
    rts
  
;   doParticleCutterEnd:
;     ; make up work
;     farcall_oldcode $6EA5,$6F
;     farcall_oldcode $7F10,$6F
;     stz doProjectileSpecialSpeedup1@suppress.w
;     rts
  
  doZendiegLavaStart:
    lda JOY.w
    lsr
    bcc +
      lda #1
      sta doProjectileSpecialSpeedup1@suppress.w
      lda #$20
      jsr playWindowOpenSound
    +:
    
    ; make up work
    ldx #$08
    -:
      phx
      
        ; spawn segment
        farcall_oldcode $7F02,$6F
        lda doProjectileSpecialSpeedup1@suppress.w
        bne ++
          lda #$20
          jsr playWindowOpenSound
          ; wait 7 frames
          lda #$07
          farcall_oldcode $7E66,$6F
        ++:
      
      plx
      dex
      bne -
    
    ; wait for all fired segments to collide
    farcall_oldcode $7F10,$6F
    
    stz doProjectileSpecialSpeedup1@suppress.w
    
    rts

  ; rather than going through all of the above complexity, simply remove
  
  doProjectileSpecialSpeedup2:
  doProjectileSpecialSpeedup1:
    ; TODO: doing this for all projectile attacks may break something;
    ; restrict to only attacks which need it?
;     lda doBattleFastProjectileCheck@suppress.w
;     beq @doYield
    
    ; certain attacks such as tamrin's laser need to force suppression of the
    ; yield here if the first phase of their animation was skipped
;     makeSelfModifyingLda "@suppress",$00
;     bne +
;     lda JOY.w
;     lsr
;     bcs +
;     @doYield:
;       ; make up work
;       jsr yield
;     +:
;     
;     ; make up work
;     farcall_oldcode $7CC2,$70

;     makeSelfModifyingLda "@suppress",$00
;     bne @noYield
;     lda JOY.w
;     and #$01
    lda JOY.w
    and #$01
    makeSelfModifyingOra "@suppress",$00
    @done:
    rts
;     @noYield:
;     cla
;     rts
;     @yield:
;     lda #$01
;     rts
  
  doProjectileSpecialSpeedup_main_makeup1:
    farcall_oldcode $7CC2,$70
    farcall_oldcode $7C0C,$70
    lda #$02
    farcall_oldcode $7B2B,$70
    rts
  
  doProjectileSpecialSpeedup_main_makeup2:
    farcall_oldcode $7CC2,$70
    farcall_oldcode $7C0C,$70
    lda #$02
    farcall_oldcode $7B60,$70
    rts
.ends

; ;============================
; ; suppress speedup for tamrin laser
; ;============================
; 
; ; it appears the game relies on the laser animation itself to generate the list
; ; of struck targets, so it can't simply be skipped with other changes
; 
; makeOverwriteSection "tamrin laser no speedup 1",metabank_game_bank6F,$7604
;   farcall doTamrinLaserStart
;   jmp $761A
; .ends
; 
; ; makeSemiSuperfreeSection "tamrin laser no speedup 2",metabank_game_bank69,metabank_game_bank71
; ; .ends
; 
; makeOverwriteSection "tamrin laser no speedup 3",metabank_game_bank6F,$762E
;   farcall doTamrinLaserEnd
; ;   jmp $761A
; .ends
; 
; ;============================
; ; suppress speedup for particle cutter
; ;============================
; 
; makeOverwriteSection "particle cutter no speedup 1",metabank_game_bank6F,$71DE
;   farcall doParticleCutterStart
; .ends
; 
; ;============================
; ; suppress speedup for zandieg lava
; ;============================
; 
; makeOverwriteSection "zandieg lava no speedup 1",metabank_game_bank6F,$7B8C
;   farcall doZendiegLavaStart
;   jmp $7BA3
; .ends
; 
; ; makeOverwriteSection "zandieg lava no speedup 3",metabank_game_bank6F,$762E
; ;   farcall doZandiegLavaEnd
; ; .ends

;============================
; suppress speedup for tamrin laser
;============================

; unbackground space freed by below change
; unbackgroundMetabank "game_bank6F", $760A, $7633

; it appears the game relies on the laser animation itself to generate the list
; of struck targets, so it can't simply be skipped with other changes

makeOverwriteSection "tamrin laser no speedup 1",metabank_game_bank6F,$7604
  farcall doTamrinLaserStart
  jmp $7634
.ends

;============================
; suppress speedup for particle cutter
;============================

makeOverwriteSection "particle cutter no speedup 1",metabank_game_bank6F,$71DE
  farcall doParticleCutterStart
.ends

;============================
; suppress speedup for zandieg lava
;============================

; unbackground space freed by below change
; unbackgroundMetabank "game_bank6F", $7B92, $7BA2

makeOverwriteSection "zandieg lava no speedup 1",metabank_game_bank6F,$7B8C
  farcall doZendiegLavaStart
  jmp $7BA3
.ends

; makeOverwriteSection "zandieg lava no speedup 3",metabank_game_bank6F,$762E
;   farcall doZandiegLavaEnd
; .ends

;============================
; do wait skip for projectile attacks such as above
;============================

makeOverwriteSection "projectile special speedup 1",metabank_game_bank70,$7ABA
; ;   farcall doProjectileSpecialSpeedup1
;   jsr doProjectileSpecialSpeedup_main
; ;   jsr $7CC2

;   jmp doProjectileSpecialSpeedup_main1
  
  jsr doProjectileSpecialSpeedup_main
  bcs +
    jsr yield
  +:
;   jsr doProjectileSpecialSpeedup_main_makeup
  farcall doProjectileSpecialSpeedup_main_makeup1
.ends

makeOverwriteSection "projectile special speedup 2",metabank_game_bank70,$7AF9
;   farcall doProjectileSpecialSpeedup2
;   jsr doProjectileSpecialSpeedup_main
  
;   jmp doProjectileSpecialSpeedup_main2
  jsr doProjectileSpecialSpeedup_main
  bcs +
    jsr yield
  +:
;   jsr doProjectileSpecialSpeedup_main_makeup
  farcall doProjectileSpecialSpeedup_main_makeup2
.ends

; makeFreeSection "projectile special speedup 3",metabank_game_bank70
;   doProjectileSpecialSpeedup_main1:
;     farcall doProjectileSpecialSpeedup1
;     lsr
;     bcs +
;       jsr yield
;     +:
;     jmp $7ABD
; .ends
;     
; makeFreeSection "projectile special speedup 4",metabank_game_bank70
;   doProjectileSpecialSpeedup_main2:
;     farcall doProjectileSpecialSpeedup1
;     lsr
;     bcs +
;       jsr yield
;     +:
;     jmp $7AFC
; .ends
    
makeFreeSection "projectile special speedup 4",metabank_game_bank70
  doProjectileSpecialSpeedup_main:
    farcall doProjectileSpecialSpeedup1
    lsr
    rts
  
;   doProjectileSpecialSpeedup_main_makeup:
;     jsr $7CC2
;     jsr $7C0C
;     lda #$02
;     rts
.ends




;============================
; reduce length of shake from e.g. destruction ruby
;============================

makeOverwriteSection "battle speedup circle ani 1",metabank_game_bank70,$720D
  bra doBattleFastCircleAniCheck_1
.ends

makeOverwriteSection "battle speedup circle ani 2",metabank_game_bank70,$7227
    ; move work
    jmp doBattleFastCircleAniCheck_end
  doBattleFastCircleAniCheck_1:
    jmp doBattleFastCircleAniCheck_2
.ends

makeFreeSection "battle speedup circle ani 3",metabank_game_bank70
  doBattleFastCircleAniCheck_end:
    ; make up work
    dec $35E2
    jmp $6D09
    
  doBattleFastCircleAniCheck_2:
    ; make up work
    ldx $2C.b
    
;     farcall doBattleFastCircleAniCheck_sub
    lda JOY.w
    lsr
    bcc +
      jmp $7224
    +:
    jmp $720F
.ends

;============================
; skip e.g. self-destruct animation??
; this will probably break things
;============================

; may or may not do what i was trying to make it do, but doesn't actually
; speed up the self-destruct animation, just makes it invisible.
; let's not bother.

; FIXME: uncommenting this is somehow breaking the game even when the
; code seemingly never runs??
; may be an underlying issue that this was coincidentally exposing.
; crash when trying to do something with a list of objects(?) when
; tamrin attempted to cast vast -- code at $584D triggered an assert
; and jumped to a brk.
; possibly related to having too many objects, somehow?
; it appears that one extra object somehow became "stuck" in this array,
; causing more slots to be filled than intended. (this extra object persists
; even on the overworld.)
; i can't tell whether this is related to this extra code being active or not.
; i haven't encountered the problem otherwise.

; well, the issue seems to stop happening when this code is removed, so let's
; assume that's the culprit for now.
; monitor arrays at $2E85/$2E95 -- should always be empty (all FF) after a
; battle. if the first entry is not FF at that point, something is wrong.

; ...oh, it's because i didn't load the thread id into X before clearing
; the delay counter. yeah, that would do it.
; in any event, this doesn't actually do what i wanted, so that was all
; a really big waste of time. wonderful!

; makeOverwriteSection "battle speedup self-destruct 1",metabank_game_bank70,$79FE,31
;   battleSpeedupSelfDestruct:
;     farcall doBattleFastSelfDestructSetup
;     lsr
;     bcs @done
;     -:
;       jsr yield
;       jsr $7CC2
;       dec $28F4.w,X
;       bne -
;     @done:
;     farcall doBattleFastSelfDestructEnd
;     jmp $4B56
; .ends
; 
; makeSemiSuperfreeSection "battle speedup self-destruct 2",metabank_game_bank69,metabank_game_bank71
;   doBattleFastSelfDestructSetup:
;     ; make up work
;     ldx currentThreadId.b
;     
;     lda JOY.w
;     lsr
;     bcc +
;       cla
;       sta $28F4.w,X
;       ; return bit 0 set
; ;       lda #$01
;       rol
;       rts
;     +:
;     
;     ; do setup
; ;     ldx currentThreadId.b
;     farcall_oldcode $7A1D,$70
;     ; return zero
;     cla
;     rts
;   
;   doBattleFastSelfDestructEnd:
;     dec $35E2.w
;     ldy $298C.w,X
;     ldx $2D81.w,Y
;     ; FIXME: is calling this with bank70 paged out safe?
;     ; no reads from that area in the called routine?
;     jsr $4C72
;     rts
; .ends
; 
; ; the end portion of the modified routine is jumped to from other routines,
; ; so update those too
; 
; makeOverwriteSection "battle speedup self-destruct 3",metabank_game_bank70,$7AE9
;   jmp battleSpeedupSelfDestruct@done
; .ends
; 
; makeOverwriteSection "battle speedup self-destruct 4",metabank_game_bank70,$7B28
;   jmp battleSpeedupSelfDestruct@done
; .ends

;============================
; skip "lightning balls" effect
;============================

makeOverwriteSection "battle speedup lightning 1",metabank_game_bank6F,$7974
  jmp doBattleLightningCheck
.ends

makeFreeSection "battle speedup lightning 2",metabank_game_bank6F
  checkSpeedup_bank6F:
    lda JOY.w
    lsr
;     bcc +
;       ; if button 1 pressed (speedup on), use alt value
;       lda #$01
;     +:
    rts
    
  doBattleLightningCheck:
    ; make up work (print message)
    jsr $6CD2
    
    bsr checkSpeedup_bank6F
    bcc +
      ; skip, but play sound effect
      lda #$21
      jsr playWindowOpenSound
      jmp $7991
    +:
    jmp $7977
    
  doBattleCloneCheck:
    bsr checkSpeedup_bank6F
    bcs +
      ; wait for effect to finish
      jsr $7F10
    +:
    rts
.ends

;============================
; skip tamrin laser effect
;============================

; makeOverwriteSection "battle speedup projectiles 1",metabank_game_bank6F,$7972
;   farcall doBattleLightningCheck
; .ends
; 
; makeSemiSuperfreeSection "battle speedup lightning 2",metabank_game_bank69,metabank_game_bank71
;   doBattleLightningCheck:
;     ; make up work
;     sta $AF.b
;     farcall_oldcode $6CD2,$6F
;     
;     pha
;       lda JOY.w
;       lsr
;     pla
;     
;     bcc +
;       ; if button 1 pressed (speedup on), use alt value
;       lda #$01
;     +:
;     
;     ; make up work
;     sta $28F4.w,X
;     lda $2940.w,X
;     rts
; .ends

;============================
; skip clone effect
;============================

; FIXME: not sure this is OK (palette fade still occurs)

makeOverwriteSection "battle speedup clone 1",metabank_game_bank6F,$7C91
  jsr doBattleCloneCheck
.ends

;============================
; speed up self-destruct effect
;============================

makeOverwriteSection "battle speedup self-destruct 1",metabank_game_bank6F,$7BE0
  farcall doBattleSelfDestructCheck
  nop
  nop
.ends

makeSemiSuperfreeSection "battle speedup self-destruct 2",metabank_game_bank69,metabank_game_bank71
  doBattleSelfDestructCheck:
    ; make up work
    farcall_oldcode $7F09,$6F
    farcall_oldcode $7C23,$6F
    
    lda JOY.w
    lsr
    
    lda #$06
    bcc +
      ; if button 1 pressed (speedup on), use alt value
;       lda #$01
      cla
    +:
    
    rts
.ends

;==============================================================================
; subtitles
;==============================================================================

;============================
; trigger on activation from script
;============================

.macro makeSubtitleRef ARGS adpcmSrc,subSrcBank,subSrcPtr,subSrcSize
;  .print "\1 \2 \3 \4\n"
  .if (subSrcSize > (subtitleScriptArea_end-subtitleScriptArea))
    .fail "Subtitle script too large: \1 \2 \3 \4"
  .endif
  
  .dw adpcmSrc
  .db subSrcBank
  .dw ((subSrcPtr)&$1FFF)+$A000
  .dw subSrcSize
.endm

.macro makeScriptBlockSubtitleRef ARGS adpcmSrc,blockNamespace,labelBase
  ; wla-dx has some issue that prevents this from working with namespaces
;   makeSubtitleRef adpcmSrc,$73+({blockNamespace}_script.{labelBase}/$2000),\
;     {blockNamespace}_script.{labelBase},\
;     (({blockNamespace}_script.{labelBase}_end)-({blockNamespace}_script.{labelBase}))
  
  ; but at least copy-pasting the whole sequence manually works!!
  .dw adpcmSrc
  .db $73+({blockNamespace}_script.{labelBase}/$2000)
  .dw (({blockNamespace}_script.{labelBase})&$1FFF)+$A000
  .dw (({blockNamespace}_script.{labelBase}_end)-({blockNamespace}_script.{labelBase}))
.endm

makeOverwriteSection "trigger subtitles 1",metabank_game_bank6E,$718A
  jmp checkForAdpcmSubtitles
.ends

makeFreeSection "trigger subtitles 2",metabank_game_bank6E
  checkForAdpcmSubtitles:
    ; fetch adpcm target to _DL/_CH/_CL (L/M/H).
    ; top bit of M will be set if this is playback from the preloaded buffer.
    jsr $7203
    
    farcall startSubtitleIfMatched
    
    ; make up work
    ldy #$02
    lda (currentScriptPtr_lo),Y
    jmp $718E
.ends

; makeSemiSuperfreeSection "trigger subtitles 3",metabank_game_bank69,metabank_game_bank71
makeFreeSection "trigger subtitles 3",metabank_game_bank6C
    startSubtitleIfMatched:
    clx
    @subSearchLoop:
      ; check for terminator
      lda subtitleIndex+0.w,X
      and subtitleIndex+1.w,X
      cmp #$FF
      beq @done
      
      ; check for match
      lda subtitleIndex+0.w,X
      cmp _DL.b
      bne @continueSearchLoop
      
      lda subtitleIndex+1.w,X
      cmp _CH.b
      bne @continueSearchLoop
      
      ; matched: start this subtitle
      bsr startSubtitle
      bra @done
      
      @continueSearchLoop:
      txa
      clc
      adc #7
      tax
      bra @subSearchLoop
      
    @done:
    rts
  
  startSubtitle:
    tma #$10
    pha
    tma #$20
    pha
    tma #$40
    pha
      ; HACK
      lda #$6D
      tam #$10
      lda subtitleIndex+2.w,X
      tam #$20
      ina
      tam #$40
      
      farcall resetForScriptStart
      
      lda subtitleIndex+3.w,X
      sta @srcOp+1.w
      lda subtitleIndex+4.w,X
      sta @srcOp+2.w
      
      ; copy src data to dst
      lda #<defaultSubtitleScriptPtr
      sta @dstOp+1.w
      sta subtitleScriptPtr+0.w
      lda #>defaultSubtitleScriptPtr
      sta @dstOp+2.w
      sta subtitleScriptPtr+1.w
      
      lda subtitleIndex+5.w,X
      sta @sizeLo.w
      lda subtitleIndex+6.w,X
      sta @sizeHi.w
      
      clx
      -:
        @srcOp:
        lda $0000.w,X
        @dstOp:
        sta defaultSubtitleScriptPtr.w,X
        
        inx
        bne +
          inc @srcOp+2.w
          inc @dstOp+2.w
        +:
        
        makeSelfModifyingLda "@sizeLo",$00
        makeSelfModifyingOra "@sizeHi",$00
        beq @done
        
        lda @sizeLo.w
        bne +
          dec @sizeHi.w
        +:
        dec @sizeLo.w
        bra -
      @done:
      
      ; start engine
      lda #$FF
      sta subtitleEngineOn.w
    pla
    tam #$40
    pla
    tam #$20
    pla
    tam #$10
    rts
  
  ; NOTE: base sector for all disc-streamed adpcm data is $3002.
  ; add this to the offset listed in this table to get the actual sector number
  ; of the data on the disc.
  subtitleIndex:
    ; sector $65, len $7: white dragon calling atolshan at start of game
    makeScriptBlockSubtitleRef $0065,"map16","gameScene_0065_subtitles"
    ; sector $484, len $10: balsom calling atolshan in hill of prayer temple
;     makeSubtitleRef $0484,$00,$0000,$0000
    makeScriptBlockSubtitleRef $0484,"map0A","gameScene_0484_subtitles"
    makeScriptBlockSubtitleRef $08CC,"map0A","gameScene_08CC_subtitles"
    makeScriptBlockSubtitleRef $0A57,"map10","gameScene_0A57_subtitles"
;     makeScriptBlockSubtitleRef $0CFD,"map04","gameScene_0CFD_subtitles"
    ; HACK: this subtitle is actually for clip 0xCFD. 0xCE1 and 0xCFD play
    ; back-to-back, and 0xCFD requires us to print a substantial amount of
    ; text right at the start of playback; by starting the subtitles early,
    ; we can print it immediately so it's ready to display by the time the
    ; first clip finishes, and then we can sync up to the start of the second
    ; line's playback in order to show it.
    makeScriptBlockSubtitleRef $0CE1,"map04","gameScene_0CFD_subtitles"
    makeScriptBlockSubtitleRef $1281,"map12","gameScene_1281_subtitles"
    makeScriptBlockSubtitleRef $2277,"map0D","gameScene_2277_subtitles"
    makeScriptBlockSubtitleRef $2277,"map0D","gameScene_2277_subtitles"
    makeScriptBlockSubtitleRef $22A9,"map0D","gameScene_22A9_subtitles"
    makeScriptBlockSubtitleRef $22D1,"map0D","gameScene_22D1_subtitles"
    makeScriptBlockSubtitleRef $230C,"map0D","gameScene_230C_subtitles"
    makeScriptBlockSubtitleRef $238A,"map0D","gameScene_238A_subtitles"
    makeScriptBlockSubtitleRef $2F3C,"map50","gameScene_2F3C_subtitles"
    makeScriptBlockSubtitleRef $306B,"map10","gameScene_306B_subtitles"
    makeScriptBlockSubtitleRef $330E,"map06","gameScene_330E_subtitles"
    makeScriptBlockSubtitleRef $3851,"map51","gameScene_3851_subtitles"
    .dw $FFFF
.ends

;============================
; increment sync var on successful AD_CPLAY
;============================

makeOverwriteSection "subtitle sync AD_CPLAY 1",metabank_game_bank6E,$71E3
  jsr doSubtitleSyncAdCplay
.ends

makeFreeSection "subtitle sync AD_CPLAY 2",metabank_game_bank6E
  doSubtitleSyncAdPlay:
    ; make up work
    jsr boot.jmp_callBios
    bit AD_PLAY.w
    bra incrementSyncVarCounterExt
    
  doSubtitleSyncAdCplay:
    ; make up work
    jsr boot.jmp_adpcmCplay
    ; !!! drop through !!!
  incrementSyncVarCounterExt:
    sei
      nop
      inc syncVar.w
      
      lda syncFrameCounter+0.w
      sta syncFrameCounterAtLastVarSync+0.w
      lda syncFrameCounter+1.w
      sta syncFrameCounterAtLastVarSync+1.w
    
      ; we actually want this value plus one, since we know that
      ; syncFrameCounter will be incremented at the next sync period
      ; and that incremented value is what the scripts check against
      inc syncFrameCounterAtLastVarSync+0.w
      bne +
        inc syncFrameCounterAtLastVarSync+1.w
      +:
    cli
    rts
.ends

;============================
; increment sync var on successful AD_PLAY
;============================

makeOverwriteSection "subtitle sync AD_PLAY 1",metabank_game_bank6E,$71BC
  jsr doSubtitleSyncAdPlay
.ends

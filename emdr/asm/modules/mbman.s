;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "mbman"

.define useSimpleDte 1

;==============================================================================
; top-level includes
;==============================================================================

.include "gen/mbman/printing.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/mbman/rawstring.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/mbman/rawstring_main.inc" NAMESPACE currentNamespace ISOLATED

.include "modules/mbman/memory.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; unused space at end of bank
unbackgroundMetabank "mbman_main", $5FB0, $5FFF
unbackgroundMetabank "mbman_bank69", $7F40, $7FFF
unbackgroundMetabank "mbman_bank6A", $7AF0, $7FFF
unbackgroundMetabank "mbman_bank6B", $6530, $7FFF

; unbackgroundMetabank "mbman_bank69",auto_specialGlyphsMapping_8x16,(auto_specialGlyphsMapping_8x16_end-1)
; unbackgroundMetabank "mbman_bank69",auto_specialFontGlyphs_8x16,(auto_specialFontGlyphs_8x16_end-1)

; string tables
.include "gen/unbg/mbman_bank69_table_0x3D89.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/mbman_bank6A_table_0x5967.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/mbman_bank6A_table_0x5A9A.inc" NAMESPACE currentNamespace ISOLATED

; hardcoded strings
.include "gen/unbg/mbman_main_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/unbg/mbman_bank6A_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; defines
;==============================================================================

;============================
; banking
;============================

.define farcallarea_start metabank_mbman_farcallarea_start
.define farcallarea_end (metabank_mbman_farcallarea_end-1)

;============================
; textscript
;============================



;============================
; printing
;============================

;==============================================================================
; memory
;==============================================================================

;============================
; existing
;============================

;=====
; 
;=====



;============================
; 
;============================

;==============================================================================
; routines
;==============================================================================

;============================
; existing
;============================



;==============================================================================
; sub-includes
;==============================================================================

.include "generic/gamelike.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; generic modifications
;==============================================================================

.include "generic/gamelike/rawstring.s" NAMESPACE currentNamespace ISOLATED
.include "generic/gamelike/printing.s" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; string replacements
;==============================================================================

;============================
; new tables
;============================

startStrTableSection "mbman_bank69","mbman_bank69_table_0x3D89"
  .include "gen/strtbl/mbman_bank69_table_0x3D89.inc" NAMESPACE currentNamespace ISOLATED
.ends

startStrTableSection "mbman_bank6A","mbman_bank6A_table_0x5967"
  .include "gen/strtbl/mbman_bank6A_table_0x5967.inc" NAMESPACE currentNamespace ISOLATED
.ends

startStrTableSection "mbman_bank6A","mbman_bank6A_table_0x5A9A"
  .include "gen/strtbl/mbman_bank6A_table_0x5A9A.inc" NAMESPACE currentNamespace ISOLATED
.ends

;============================
; use new tables
;============================

rewriteYXStrTableRef metabank_mbman_bank69,$7D6F,mbman_bank69_table_0x3D89_0

rewriteYXStrTableRef metabank_mbman_bank6A,$795D,mbman_bank6A_table_0x5967_0
rewriteYXStrTableRef metabank_mbman_bank6A,$7A90,mbman_bank6A_table_0x5A9A_0

;============================
; update references to hardcoded strings that are also part of string tables
;============================

rewriteStringRef metabank_mbman_bank69,$7D85,mbman_bank69_table_0x3D89_5

;============================
; insert new hardcoded strings
;============================

.include "gen/string_sets/mbman_main_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_sets/mbman_bank6A_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

;============================
; updated hardcoded string references
;============================

.include "gen/string_overwrites/mbman_main_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/string_overwrites/mbman_bank6A_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

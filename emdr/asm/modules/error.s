;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "error"

.define useSimpleDte 1

;==============================================================================
; top-level includes
;==============================================================================

.include "gen/error/printing.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/error/rawstring.inc" NAMESPACE currentNamespace ISOLATED
.include "gen/error/rawstring_main.inc" NAMESPACE currentNamespace ISOLATED

.include "modules/error/memory.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; unused space at end of bank
; unbackgroundMetabank "error_main", $5CC0, $5FFF
; 5E00-5EFF is reserved for a buffer (decompression?)
unbackgroundMetabank "error_main", $5CC0, $5DFF
unbackgroundMetabank "error_main", $5F00, $5FFF
unbackgroundMetabank "error_bank69", $7D40, $7FFF
unbackgroundMetabank "error_bank6B", $61F0, $7FFF

; string tables
.include "gen/unbg/error_bank68_table_0x1B00.inc" NAMESPACE currentNamespace ISOLATED

; hardcoded strings
; .include "gen/unbg/error_main_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; defines
;==============================================================================

;============================
; banking
;============================

.define farcallarea_start metabank_error_farcallarea_start
.define farcallarea_end (metabank_error_farcallarea_end-1)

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

startStrTableSection "error_main","error_bank68_table_0x1B00"
  .include "gen/strtbl/error_bank68_table_0x1B00.inc" NAMESPACE currentNamespace ISOLATED
.ends

;============================
; use new tables
;============================

;rewriteYXStrTableRef metabank_mbman_bank69,$7D6F,mbman_bank69_table_0x3D89_0

;============================
; update references to hardcoded strings that are also part of string tables
;============================

; rewriteStringRef metabank_game_bank69,$7D15,game_bank69_table_0x3AD6_10

rewriteStringRef metabank_error_main,$4167-1,error_bank68_table_0x1B00_0
rewriteStringRef metabank_error_main,$40C4-1,error_bank68_table_0x1B00_1
rewriteStringRef metabank_error_main,$40DA-1,error_bank68_table_0x1B00_2
rewriteStringRef metabank_error_main,$40F0-1,error_bank68_table_0x1B00_3
rewriteStringRef metabank_error_main,$4106-1,error_bank68_table_0x1B00_4
rewriteStringRef metabank_error_main,$4117-1,error_bank68_table_0x1B00_5
rewriteStringRef metabank_error_main,$4128-1,error_bank68_table_0x1B00_6
rewriteStringRef metabank_error_main,$4298-1,error_bank68_table_0x1B00_7
rewriteStringRef metabank_error_main,$426C-1,error_bank68_table_0x1B00_8

;============================
; insert new hardcoded strings
;============================

; .include "gen/string_sets/error_main_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
; .include "gen/string_sets/error_bank6A_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

;============================
; updated hardcoded string references
;============================

; .include "gen/string_overwrites/error_main_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED
; .include "gen/string_overwrites/error_bank6A_strings_hardcoded.inc" NAMESPACE currentNamespace ISOLATED

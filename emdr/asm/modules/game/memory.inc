; .include "disasm/game_82_common.inc"
; .include "disasm/game_82_bank69.inc"
; .include "disasm/game_82_bank6A.inc"

; includeWithNestedNamespace "disasm/game_82_common.inc","common"
; includeWithNestedNamespace "disasm/game_82_bank69.inc","bank69"
; includeWithNestedNamespace "disasm/game_82_bank6A.inc","bank6A"

;pushNamespace "common"
  .include "disasm/game_82_common.inc" NAMESPACE currentNamespace ISOLATED
;popNamespace

;pushNamespace "bank69"
  .include "disasm/game_82_bank69.inc" NAMESPACE currentNamespace ISOLATED
;popNamespace

;pushNamespace "bank6A"
  .include "disasm/game_82_bank6A.inc" NAMESPACE currentNamespace ISOLATED
;popNamespace

  .include "disasm/game_82_bank6B.inc" NAMESPACE currentNamespace ISOLATED
  .include "disasm/game_82_bank6C.inc" NAMESPACE currentNamespace ISOLATED
  .include "disasm/game_82_bank6D.inc" NAMESPACE currentNamespace ISOLATED
  .include "disasm/game_82_bank6E.inc" NAMESPACE currentNamespace ISOLATED
  .include "disasm/game_82_bank6F.inc" NAMESPACE currentNamespace ISOLATED
  .include "disasm/game_82_bank70.inc" NAMESPACE currentNamespace ISOLATED
  .include "disasm/game_82_bank71.inc" NAMESPACE currentNamespace ISOLATED
  .include "disasm/game_82_bank72.inc" NAMESPACE currentNamespace ISOLATED
  .include "disasm/game_82_bank73.inc" NAMESPACE currentNamespace ISOLATED

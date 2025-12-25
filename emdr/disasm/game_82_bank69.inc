.if 0
  .include "disasm/game_82_common.inc"
.endif

;=========================
; memory
;=========================

.define bank69_buttonRepeatNextActivationTimer $6E5E
; most recent state of pressed buttons.
; must remain constant for a set amount of time to begin triggering
; auto-repeat
.define bank69_buttonRepeatCurrentHoldState $6E5F

;=========================
; routines
;=========================

.define bank69_switchToMap $6730
.define bank69_fadeCdAudio $676D
.define bank69_prepBlockAdpcmBufData $6784

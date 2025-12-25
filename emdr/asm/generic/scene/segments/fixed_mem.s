  subtitleEngineOn:
    .db defaultSubtitleEngineOn
  rcrCropTargetsMultipleLines:
    .db $00
  nextRcrCropTargetsMultipleLines:
    .db $00
  ; this needs to be available to the rcr interrupt handler,
  ; and we don't want to waste time having it page in a new bank
  subtitleDisplayOn:
    .db $00
  prevSubtitleDisplayOn:
    .db $00
  satTransferHasOccurredSinceLastSubtitleStateSwitch:
    .db $00
  satTransferHasOccurredSinceLastRcrStateSwitch:
    .db $00
  ; line interrupt handler needs to check this to know whether to reload
  ; the palette or not at the end of the screen
  paletteBlackoutFlags:
    .db $00

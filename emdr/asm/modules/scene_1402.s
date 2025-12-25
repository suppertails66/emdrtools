;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1402"

;==============================================================================
; top-level includes
;==============================================================================

.include {"gen/{currentModuleName}/scene_main.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_init.inc"} NAMESPACE currentNamespace ISOLATED
.include {"gen/{currentModuleName}/scene_extra.inc"} NAMESPACE currentNamespace ISOLATED

;==============================================================================
; unbackgrounds
;==============================================================================

; ; unused space at end of bank
; unbackgroundMetabank "game_main", $5E40, $5FFF

; unbackgroundMetabank "scene_1002_rsrc2c", $5800, $FFFF
; unbackgroundMetabank "scene_1002_rsrc2d", $0000, $9FFF
; fillWithFF metabank_scene_1002_rsrc2d,$A000,$FFFF

; makeFreeSection "scene_1002_rsrc1c test",metabank_scene_1002_rsrc1c
;   .asc "test data"
; .ends

;==============================================================================
; top-level defines
;==============================================================================

;==============================================================================
; memory
;==============================================================================

;==============================================================================
; routines
;==============================================================================

;==============================================================================
; resources
;==============================================================================

; makeSemiSuperfreeSection "scene_1002 grp patch",metabank_scene_1002_rsrc2a,metabank_scene_1002_rsrc2d
; ;   finalGrpPatch:
; ;     .incbin "
;   importData_split "rsrc_raw/grp/scene_1002_final_patch.bin","finalGrpPatch",16,$200
; .ends

;==============================================================================
; sub-includes
;==============================================================================

.include "generic/scene.inc" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; generic modifications
;==============================================================================

.include "generic/scene/scene_std.s" NAMESPACE currentNamespace ISOLATED

; .include "generic/scene/scene_raster.s" NAMESPACE currentNamespace ISOLATED

;==============================================================================
; scene-specific modifications
;==============================================================================

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
  defaultSubtitleScriptPtr:
    ;==========================
    ; init
    ;==========================
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
;     SCENE_spriteFloodOn
    
    ; TEST
;     SCENE_showSubWindow
;     SCENE_installCustomLineInterrupt
    
    ; wait for cd audio to start
    SYNC_varTime 2 $00
  
    ; TEST
;     SCENE_waitForDspOnOffCounter 1
;     SCENE_fakeBlackoutsOn
    
    ;==========================
    ; wait until safe start point
    ;==========================
    
;     cut_waitForFrameMinSec 0 2.000
  
    ;==========================
    ; part 1
    ;==========================
    
    cut_startNewString $1F4
    SCENE_addString "out/script/scene/scene_1402_0.bin"
    cut_waitForFrameMinSec 0 12.129
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 13.528
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    
    ; "huh"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1402_1.bin"
;     cut_waitForFrameMinSec 0 14.902
;     cut_swapAndShowBuf

    ; "what a relief"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_2.bin"
    cut_waitForFrameMinSec 0 16.164
    cut_swapAndShowBuf

    ; "i was so worried"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_3.bin"
    cut_waitForFrameMinSec 0 18.923
    cut_swapAndShowBuf
    
      ; "i was afraid i might not"
      cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_1402_4.bin"
      .incbin "out/script/scene/scene_1402_4.bin" READ 20
    cut_waitForFrameMinSec 0 20.546
    cut_subsOff

    .incbin "out/script/scene/scene_1402_4.bin" SKIP 20
    .db sceneOp_finishCurrentLine
    cut_waitForFrameMinSec 0 22.102
    cut_swapAndShowBuf
    
      ; "'protect me'...?"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1402_5.bin"
    cut_waitForFrameMinSec 0 25.965
    cut_subsOff
    
    cut_waitForFrameMinSec 0 27.488
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 30.471
    cut_subsOff

    ; "heh heh"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1402_6.bin"
;     cut_waitForFrameMinSec 0 35.875
;     cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D4_1FC

    ; "c'mon, i'll"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_7.bin"
    cut_waitForFrameMinSec 0 35.875
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 40.912
    cut_subsOff
    
    cut_waitForFrameMinSec 1 5.821
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC

    ; "atolshan!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_8.bin"
    cut_waitForFrameMinSec 1 6.821
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 8.503
    cut_subsOff
    
    ;==========================
    ; part 2
    ;==========================
    
    ; wait for cd audio to start
    SYNC_varTime 4 $00
    
    cut_waitForFrameMinSec 0 11.286

    ; "atolshan!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_9.bin"
    cut_waitForFrameMinSec 0 12.286
    cut_swapAndShowBuf
    
      ; "m-my strength"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1402_10.bin"
    cut_waitForFrameMinSec 0 14.027
    cut_subsOff
    
    cut_waitForFrameMinSec 0 15.905
    cut_swapAndShowBuf
    
    ; "is this..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_11.bin"
    cut_waitForFrameMinSec 0 20.287
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 25.100
    cut_subsOff
    
    cut_waitForFrameMinSec 0 31.461
    
    ; "atolshan, hang in there!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_12.bin"
    cut_waitForFrameMinSec 0 33.461
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 36.615
    cut_subsOff
    
    ; "here i was trying"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_13.bin"
    cut_waitForFrameMinSec 0 44.582
    cut_swapAndShowBuf
    
    ; "i'm so pathetic"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_14.bin"
    cut_waitForFrameMinSec 0 47.395
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOn
    
    cut_waitForFrameMinSec 0 49.781
    cut_subsOff
    
    ; "no, that's not true"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_15.bin"
    cut_waitForFrameMinSec 0 52.637
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOff
    
    ; "of course you're super strong"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_16.bin"
    cut_waitForFrameMinSec 0 55.530
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 59.908
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E4_1FC
    
    ; "i love you, atolshan"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_17.bin"
    cut_waitForFrameMinSec 1 4.759
    cut_swapAndShowBuf
    
    SCENE_fakeBlackoutsOn
    
    ; "t-tamrin"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1402_18.bin"
    cut_waitForFrameMinSec 1 7.386
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 9.686
    cut_subsOff
    
    SCENE_fakeBlackoutsOff
    
;     cut_waitForFrameMinSec 5 0.000
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D8_1FC
;     
;     cut_waitForFrameMinSec 0 29.355
;     
;     ; "twenty years ago"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_0.bin"
;     cut_waitForFrameMinSec 0 31.355
;     cut_swapAndShowBuf
;     
;     ; "an enormous castle"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_1.bin"
;     cut_waitForFrameMinSec 0 32.846
;     cut_swapAndShowBuf
;     
;     SCENE_fakeBlackoutsOn
;     
;     ; "its coming was"
;     cut_startNewString -1
; ;     SCENE_addString "out/script/scene/scene_1502_2.bin"
;     ; we don't have enough room to fit everything in memory at once,
;     ; but need to get a few characters in now so that this line will
;     ; be rendered and ready to go when it's needed.
;     ; do those now, then the rest once subs are shut off.
;     .incbin "out/script/scene/scene_1502_2.bin" READ 16
;     
;     ; blackout before army scene
;     SCENE_waitForDspOnOffCounter 3
;     SCENE_showSubWindow
;     SCENE_installCustomLineInterrupt
;     
;     cut_waitForFrameMinSec 0 36.960
;     cut_subsOff
;     
;     .incbin "out/script/scene/scene_1502_2.bin" SKIP 16
;     .db sceneOp_finishCurrentLine
;     
;     cut_waitForFrameMinSec 0 38.083
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 0 41.778
;     cut_subsOff
;     
;     cut_waitForFrameMinSec 0 53.986
;     
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_army
;     
;     ; "the royal army was"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_3.bin"
;     cut_waitForFrameMinSec 0 56.986
;     cut_swapAndShowBuf
;     
;     ; "it seemed that, through"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_4.bin"
;     cut_waitForFrameMinSec 1 1.477
;     cut_swapAndShowBuf
;     
;     ; "the protracted conflict"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_5.bin"
;     cut_waitForFrameMinSec 1 4.499
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 1 7.192
;     cut_subsOff
;     
;     ; blackout after army scene
; ;     SCENE_waitForDspOnOffCounter 5
; ;     SCENE_hideSubWindow
; ;     SCENE_installCustomLineInterrupt
;     
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D8_1FC
;     
;     ; "and yet"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_6.bin"
;     cut_waitForFrameMinSec 1 12.327
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 1 13.327
;     cut_subsOff
;     
;     SCENE_fakeBlackoutsOff
;     
;     ; "the appearance of a single"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_7.bin"
;     cut_waitForFrameMinSec 1 15.521
;     cut_swapAndShowBuf
;     
;     ; "the man's name"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_8.bin"
;     cut_waitForFrameMinSec 1 19.717
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 1 21.669
;     cut_subsOff
;     
; ;     SCENE_waitForDspOnOffCounter 5
;     ; although the screen fades out and in here, there is no actual
;     ; DSPOFF/DSPON, so we can't sync to that
;     cut_waitForFrameMinSec 1 21.669+0.500
;     ; we can get away with having the box turned off here despite the sprite
;     ; background, as the bottom portion of it where the subtitles are displayed
;     ; is fully covered by the tile layer at the point when the text appears.
;     SCENE_hideSubWindow
;     
;     ; HACK: the game uses tile 0x7EF to fill the top part of the background here,
;     ; probably by mistake, so we need to make sure it's empty
;     cut_writeVram $87,nullTile&$1FFF,$7EF0,$20
;     ; reset alloc to make sure the next subtitle won't be in that area
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1D8_1FC
;     
;     ; "ostracon"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1502_9.bin"
; 
;     ; end of blackout before ostracon scene
; ;     SCENE_waitForDspOnOffCounter 6
;     
;     cut_waitForFrameMinSec 1 24.926
;     cut_swapAndShowBuf
;     
;       ; "hurry, atolshan"
;       cut_startNewString -1
;       SCENE_addString "out/script/scene/scene_1502_10.bin"
;     cut_waitForFrameMinSec 1 26.532
;     cut_subsOff
;     
;     ; just to be immensely difficult, the game actually switches to a lower
;     ; vertical resolution for this final scene, completely removing the bottom
;     ; part of the screen where the subtitles should go from the display.
;     ; to deal with this, we have to extend the screen vertically and use a
;     ; line interrupt to crop out the background from the bottom part of the
;     ; screen.
;     
;     cut_waitForFrameMinSec 2 13.459-0.400
; ;     cut_writeMem $87,setUpNextFrameLineInt@doScene1502FinalCrop&$1FFF,$FF
;     ; set up new crop interrupt
;     cut_callRoutine setUpFinalScreen
;     ; on the next frame, modify the screen size
;     ; (has to be delayed so that raster crop will come into effect first and
;     ; cover the glitched graphics this would otherwise reveal)
;     cut_callRoutine resizeFinalScreen
;     
;     cut_waitForFrameMinSec 2 13.459
;     cut_swapAndShowBuf
;     
;     cut_waitForFrameMinSec 2 15.470
;     cut_subsOff
    
    cut_terminator
  
  spriteAllocArray_1C0_1FC:
    .db $1C0 / 2
    .db $1C2 / 2
    .db $1C4 / 2
    .db $1C6 / 2
    .db $1C8 / 2
    .db $1CA / 2
    .db $1CC / 2
    .db $1CE / 2
    .db $1D0 / 2
    .db $1D2 / 2
  spriteAllocArray_1D4_1FC:
    .db $1D4 / 2
    .db $1D6 / 2
    .db $1D8 / 2
    .db $1DA / 2
    .db $1DC / 2
    .db $1DE / 2
;   spriteAllocArray_1E0_1FC:
    .db $1E0 / 2
    .db $1E2 / 2
  spriteAllocArray_1E4_1FC:
    .db $1E4 / 2
    .db $1E6 / 2
    .db $1E8 / 2
    .db $1EA / 2
    .db $1EC / 2
    .db $1EE / 2
;   spriteAllocArray_1F0_1FC:
    .db $1F0 / 2
    .db $1F2 / 2
    .db $1F4 / 2
    .db $1F6 / 2
    .db $1F8 / 2
;     .db $1FA / 2
    ; array terminator
    .dw $FFFF
  
;   spriteAllocArray_semifinal:
; ;     SCENE_makeSpriteAllocArray_byRange \
; ;       $038,$040,\
; ;       $1F8,$1FC
;     SCENE_makeSpriteAllocArray_byRange \
;       $038,$040,\
;       $1F8,$1FC
;   
;   spriteAllocArray_final:
;     SCENE_makeSpriteAllocArray_byRange \
;       $178,$1B8
.ends

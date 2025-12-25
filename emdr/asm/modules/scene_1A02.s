;==============================================================================
; global settings
;==============================================================================

setCurrentModuleName "scene_1A02"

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

unbackgroundMetabank "scene_1A02_rsrc1d", $5800, $9FFF
fillWithFF metabank_scene_1A02_rsrc1d,$A000,$FFFF

unbackgroundMetabank "scene_1A02_rsrc2d", $2800, $9FFF
fillWithFF metabank_scene_1A02_rsrc2d,$A000,$FFFF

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

;==============================================================================
; scene-specific modifications
;==============================================================================

;============================
; remove unneeded sprites from ostracon orb
;============================

; the developers apparently didn't optimize this as well as they did in the
; intro, and there aren't enough sprites to show the orb overlay at the
; same time as the subtitles. manually cull the ones that are hidden by the
; sub window.

makeOverwriteSection "orb sprites 1",auto_sceneMainBank,$691F,$C2
  ; 2b pattern offset (pre-offset to the left by 1 bit)
  ; 1b y (signed)
  ; 1b x (signed)
  ; 2b attributes
  .db $00,$00,$B0,$80,$11,$00
  .db $08,$00,$D0,$80,$01,$00
  .db $20,$00,$B0,$A0,$11,$00
  .db $28,$00,$D0,$A0,$10,$00
  .db $30,$00,$F0,$A0,$30,$00
  .db $12,$00,$F0,$90,$30,$00
  .db $0E,$00,$E0,$90,$00,$00
  .db $14,$00,$00,$80,$00,$00
  .db $18,$00,$10,$80,$10,$00
  .db $32,$00,$E0,$80,$10,$00
  .db $62,$00,$A0,$90,$00,$00
  .db $0C,$00,$90,$A0,$00,$00
  .db $10,$00,$A0,$A0,$00,$00
  .db $4A,$00,$90,$C0,$00,$00
  .db $32,$00,$A0,$C0,$00,$00
  .db $32,$00,$A0,$D0,$00,$00
  .db $A6,$00,$90,$D0,$00,$00
  .db $D0,$00,$30,$80,$31,$00
  .db $B0,$00,$30,$A0,$30,$00
  .db $A2,$00,$90,$E0,$00,$00
  .db $AA,$00,$90,$F0,$10,$00
  .db $32,$00,$A0,$E0,$00,$00
  .db $32,$00,$F0,$C0,$30,$00
  .db $32,$00,$B0,$C0,$30,$00
  .db $32,$00,$D0,$B0,$30,$00
  .db $A0,$00,$90,$B0,$10,$00
;   .db $BE,$00,$60,$B0,$00,$00
  .db $32,$00,$10,$B0,$30,$00
;   .db $32,$00,$50,$B0,$00,$00
  .db $32,$00,$30,$C0,$30,$00
  .db $32,$00,$F0,$D0,$30,$00
  .db $32,$00,$30,$D0,$10,$00
  .db $FF,$FF
.ends

makeOverwriteSection "orb sprites 2",auto_sceneMainBank,$69E1,$AA
  .db $2A,$00,$50,$D0,$10,$00
  .db $F0,$00,$30,$E0,$10,$00
  .db $F2,$00,$50,$E0,$10,$00
  .db $E0,$00,$30,$F0,$31,$00
  .db $50,$00,$F0,$E0,$31,$00
  .db $70,$00,$F0,$10,$31,$00
  .db $68,$00,$D0,$00,$11,$00
  .db $40,$00,$B0,$E0,$30,$00
  .db $4E,$00,$E0,$F0,$00,$00
  .db $42,$00,$B0,$F0,$10,$00
  .db $60,$00,$B0,$00,$10,$00
  .db $66,$00,$C0,$10,$00,$00
  .db $32,$00,$D0,$F0,$00,$00
  .db $88,$00,$D0,$20,$11,$00
  .db $82,$00,$B0,$30,$10,$00
  .db $66,$00,$C0,$20,$00,$00
  .db $66,$00,$B0,$10,$00,$00
  .db $80,$00,$A0,$20,$10,$00
  .db $F8,$00,$90,$00,$11,$00
  .db $C0,$00,$30,$20,$31,$00
  .db $90,$00,$F0,$30,$31,$00
  .db $32,$00,$30,$10,$10,$00
  .db $32,$00,$B0,$D0,$30,$00
;   .db $B6,$00,$50,$10,$00,$00
;   .db $BA,$00,$60,$10,$00,$00
  .db $32,$00,$F0,$00,$30,$00
  .db $A8,$00,$D0,$40,$10,$00
  .db $B2,$00,$30,$40,$00,$00
  .db $FF,$FF
.ends

;============================
; special hack for not overwriting patterns before special scene
;============================

makeOverwriteSection "special scene pattern load 1",auto_sceneMainBank,$4773
  jmp doSpecialScenePatternLoadCheck
.ends

makeFreeSection "special scene pattern load 2",auto_sceneMainBank
  doSpecialScenePatternLoadCheck:
    ; check for "special scene" load
    lda dspOnOffCounter.w
    cmp #$26
    bne @normal
    lda $10.b
    bne @normal
    lda $11.b
    cmp #$07
    beq @doSpecial
    
    @normal:
    ; make up work
    lda $2816.w,X
    jmp $4776
    
    @doSpecial:
    @specialLoop:
      ; we are loading 0x700 tile patterns to VRAM $1000 (tile $100).
      ; we want to exclude $3100-$3E00 (tiles $310-$3E0) from the write.
      ; once we have writen the first $210 patterns, burn off the part
      ; of the input data we don't care about and set output position
      ; to where it needs to be after that.
      lda $10.b
      cmp #<($700-$210)
      bne +
      lda $11.b
      cmp #>($700-$210)
      bne +
        ldy #$D0
        @burnLoop:
          ; set up banks?
          jsr $47A6
          ; burn one pattern of input data
          phy
          ldy #32
            -:
              jsr $4341
              dey
              bne -
          ply
          
          dey
          bne @burnLoop
        ; set MAWR to the new target
        lda #$00
        sta REG_BOX.b
        st0 #$00
        st1 #<$3E00
        st2 #>$3E00
        lda #$02
        sta REG_BOX.b
        st0 #$02
        
        ; update remaining pattern count
        lda #<($700-($210+$D0))
        sta $10.b
        lda #>($700-($210+$D0))
        sta $11.b
        
;         bra @specialLoop
      +:
      
      ; set up banks?
      jsr $47A6
      ; write next pattern
      jsr $46DA
      lda $10.b
      bne +
        dec $11.b
      +:
      dec $10.b
      lda $11.b
      ora $10.b
      bne @specialLoop
    jmp $46D4
.ends

;==============================================================================
; subtitle script
;==============================================================================

;============================
; 
;============================

makeAppendSection "subtitle script 1","scene extra code"
  spriteAllocArray_1B0_1FC:
    .db $1B0 / 2
    .db $1B2 / 2
    .db $1B4 / 2
    .db $1B6 / 2
  spriteAllocArray_1B8_1FC:
    .db $1B8 / 2
    .db $1BA / 2
    .db $1BC / 2
    .db $1BE / 2
  spriteAllocArray_1C0_1FC:
    .db $1C0 / 2
    .db $1C2 / 2
  spriteAllocArray_1C4_1FC:
    .db $1C4 / 2
    .db $1C6 / 2
    .db $1C8 / 2
    .db $1CA / 2
    .db $1CC / 2
    .db $1CE / 2
  spriteAllocArray_1D0_1FC:
    .db $1D0 / 2
    .db $1D2 / 2
  spriteAllocArray_1D4_1FC:
    .db $1D4 / 2
  spriteAllocArray_1D6_1FC:
    .db $1D6 / 2
  spriteAllocArray_1D8_1FC:
    .db $1D8 / 2
    .db $1DA / 2
  spriteAllocArray_1DC_1FC:
    .db $1DC / 2
    .db $1DE / 2
  spriteAllocArray_1E0_1FC:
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
  spriteAllocArray_1F4_1FC:
    .db $1F4 / 2
    .db $1F6 / 2
    .db $1F8 / 2
    ; the game sometimes uses bg tile 7FE as filler in backgrounds.
    ; i'm not sure this was really intended (i'm guessing "unused" areas
    ; were filled with FFFF, and in some cases these inadvertantly ended
    ; up on screen), but we should avoid using sprite 1FA unless needed
    ; in order to prevent this empty tile from getting corrupted.
;     .db $1FA / 2
    ; array terminator
    .dw $FFFF
  
  ;   - 5C0-7FF and DC0-FFF in the tilemap is cut off by the sub box
  ;   - bg tiles 4B8-4F8 (4B80-4F80 = sprites 12E-13E) are covered by the box
  ;   - bg tiles 340-348 (3400-3480 = sprites D0-E0) are covered by the box
  ;   - after scrolling 256 pixels in x, the y-scroll is shifted down to
  ;     the lower half of the map in order to complete the pan, leaving all
  ;     of 0-7FF available
  ;   - panning stops before all of hothro's right side is visible
  spriteAllocArray_groupPan:
    SCENE_makeSpriteAllocArray_byRange \
      $018,$020,\
      $038,$040,\
      $0D0,$0E0,\
      $12E,$13E
  
  spriteAllocArray_special:
    SCENE_makeSpriteAllocArray_byRange \
      $000,$020,\
      $0C4,$0F8
  
;   spriteAllocArray_falnaAtolshan1:
;     SCENE_makeSpriteAllocArray_byRange \
;       $000,$020,\
;       $1E0,$1FA
  
;   spriteAllocArray_tamrin:
;     SCENE_makeSpriteAllocArray_byRange \
;       $01C,$020,\
;       $1C4,$1C8,\
;       $1D4,$1D8,\
;       $1F8,$1FC
;   
  nullTile:
    .rept $20
      .db $00
    .endr
  
.block "scene 1A02 subtitle data"
  doScriptReload:
    cut_loadNewScriptSegment 0,0,0
  defaultSubtitleScriptPtr:
    ;==========================
    ; init
    ;==========================
    
    SCENE_setUpAutoPlace $1B0 $20
    
    cut_setPalette $0D
    
;     SCENE_showSubWindow
    SCENE_installCustomLineInterrupt
;     SCENE_spriteInhibitDuringFakeBlackoutOff
    
    ; wait for cd audio to start
    SYNC_varTime 2 $00
  
    ; TEST
;     SCENE_waitForDspOnOffCounter 1
    SCENE_fakeBlackoutsOn
    
    ;==========================
    ; wait until safe start point
    ;==========================
    
;     cut_waitForFrameMinSec 0 2.000
  
    ;==========================
    ; part 1
    ;==========================
    
    ; atolshan: "soko ka..." = 1DC+
    ; ostracon: "matteita" = 1D0+
    ; tamrin: "nani are!?" = 1C0+-
    ; ostracon: "kisama ra" = absolutely nothing free, overwrite bits that
    ;                         aren't being displayed/are never shown
    ;   - 5C0-7FF and DC0-FFF in the tilemap is cut off by the sub box
    ;   - bg tiles 4B8-4F8 (4B80-4F80 = sprites 12E-13E) are covered by the box
    ;   - bg tiles 340-348 (3400-3480 = sprites D0-E0) are covered by the box
    ;   - after scrolling 256 pixels in x, the y-scroll is shifted down to
    ;     the lower half of the map in order to complete the pan, leaving all
    ;     of 0-7FF available
    ;   - panning stops before all of hothro's right side is visible
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D0_1FC
    
    cut_waitForFrameMinSec 0 19.216-1.000
    
    ; "where are you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_1.bin"
    cut_waitForFrameMinSec 0 19.216
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 21.830+0.100
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1DC_1FC
    
    ; "there you are..."
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_2.bin"
    cut_waitForFrameMinSec 0 24.589
    cut_swapAndShowBuf
    
    ; "ostracon!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_3.bin"
    cut_waitForFrameMinSec 0 27.378
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 28.711
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1D0_1FC
    
    ; "i've been waiting"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_5.bin"
    cut_waitForFrameMinSec 0 39.088
    cut_swapAndShowBuf
    
    ; "atolshan!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_6.bin"
    cut_waitForFrameMinSec 0 41.940
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 43.329
    cut_subsOff
    
    ; "what is that!?"
    cut_startNewString -1
;     SCENE_disableCustomSpriteAlloc
;     cut_startNewString $1EC
    SCENE_addString "out/script/scene/scene_1A02_7.bin"
    cut_waitForFrameMinSec 0 44.471
    cut_swapAndShowBuf
    
      ; "so the rumors"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1A02_8.bin"
    cut_waitForFrameMinSec 0 45.892
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1B8_1FC
    
    ; end of blackout after ostracon arm scene
    SCENE_waitForDspOnOffCounter $0F
    
    cut_waitForFrameMinSec 0 47.250
    cut_swapAndShowBuf
    
;     cut_waitForFrameMinSec 0 53.004
;     cut_subsOff
    
    ; blackout before bg-only panning group shot
    SCENE_waitForDspOnOffCounter $10
    cut_waitForFrameMinSec 0 53.004-0.100
    cut_subsOff
    SCENE_showSubWindow
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_groupPan
    SCENE_spriteFloodOn
    
    ; end of blackout before bg-only panning group shot
    SCENE_waitForDspOnOffCounter $11
    
    ; "this arm"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_10.bin"
    cut_waitForFrameMinSec 0 54.731
    cut_swapAndShowBuf
    
    ; "it tells me"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_11.bin"
    cut_waitForFrameMinSec 1 0.283
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 5.059-0.100
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    ; blackout after bg-only panning group shot
    SCENE_waitForDspOnOffCounter $12
    SCENE_spriteFloodOff
    ; HACK: game uses an absurd number of sprites for the orb overlay in this
    ; scene, leaving us without enough slots to show subtitles as well.
    ; to counteract this, activate special mode which, rather than switching sprites
    ; off/on/off again during sub box line interrupts, blacks out sprite palette
    ; 0 and un-blacks it out at the end of the frame.
    ; this allows us to not use a sprite flood here, which frees up additional
    ; sprite slots for showing subtitles.
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02&$1FFF,$FF
    
    ; "look!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_13.bin"
    cut_waitForFrameMinSec 1 9.897
    cut_swapAndShowBuf
    
    ; "do you know what"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_14.bin"
    cut_waitForFrameMinSec 1 11.893
    cut_swapAndShowBuf
    
    ; set up blank sat for hiding subtitles during non-refreshed period
    ; in the next scene
    .rept $10 INDEX count
      cut_writeVram $87,nullTile&$1FFF,$7E00+(count*$10),$20
    .endr
    
    ; end of blackout after bg-only panning group shot
;     SCENE_waitForDspOnOffCounter $12
;     SCENE_hideSubWindow

    ; sprite data for orb is at 6910
    ; see code at 5501
    
    ; blackout after ostracon orb scene
    SCENE_waitForDspOnOffCounter $14
    SCENE_hideSubWindow
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02&$1FFF,$00
;     SCENE_spriteFloodOff
    
    cut_waitForFrameMinSec 1 15.063-0.500
    cut_subsOff
    cut_showWithAltSat $7E00
    
    ; clear normal sat to avoid flashing dirty sprite table for a frame
    .rept $10 INDEX count
      cut_writeVram $87,nullTile&$1FFF,$7F00+(count*$10),$20
    .endr
  
    ;==========================
    ; part 2
    ;==========================
    
    ; wait for cd audio to start
    SYNC_varTime 4 $00
    
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1A02_rsrc2a,subtitleScript_part2_start,subtitleScript_part2_end
    ; load new script data
    cut_jump doScriptReload
.endb
.ends

makeSemiSuperfreeSection "subtitle section 2",metabank_scene_1A02_rsrc2a,metabank_scene_1A02_rsrc2d
  subtitleScript_part2_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1A02_rsrc2a,subtitleScript_part3_start,subtitleScript_part3_end
    
    ; "haslam!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_15.bin"
    cut_waitForFrameMinSec 0 1.863
    cut_swapAndShowBuf
    
      ; "what!?"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1A02_16.bin"
    cut_waitForFrameMinSec 0 3.036
    cut_subsOff
    
    cut_waitForFrameMinSec 0 3.674
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 5.151
    cut_subsOff
    
    ; still having problems with sprites popping in a frame too late! why??
    ; well, no goddamn doubt the NEXT scene will force me to fix the issue
    ; instead of taking a convenient out, if the established pattern holds.
    SCENE_fakeBlackoutsOff
    
    cut_waitForFrameMinSec 0 10.108
    
    SCENE_fakeBlackoutsOn
    
    cut_waitForFrameMinSec 0 14.108
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    ; blackout before ostracon orb scene 2
    SCENE_waitForDspOnOffCounter $1C
    SCENE_showSubWindow
    ; HACK
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02&$1FFF,$FF
    
    ; "whether i spare him"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_18.bin"
    cut_waitForFrameMinSec 0 16.108
    cut_swapAndShowBuf
    
    ; blackout after ostracon orb scene 2
    SCENE_waitForDspOnOffCounter $1E
    SCENE_hideSubWindow
    cut_writeMem ($68+((rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02-$4000)/$2000)),\
      rcrStateHandler_waitingForPicEnd@doRcrSpritePalHiding_scene1A02&$1FFF,$00
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1B0_1FC
    SCENE_spriteFloodOn
    
    cut_waitForFrameMinSec 0 20.621
    cut_subsOff
    
    ; "oh, the agony"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_21.bin"
    cut_waitForFrameMinSec 0 26.287
    cut_swapAndShowBuf
    
    ; "what sight could"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_22.bin"
    cut_waitForFrameMinSec 0 27.929
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 0 34.331
    cut_subsOff
    
    ; "what do you want"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_24.bin"
    cut_waitForFrameMinSec 0 35.288
    cut_swapAndShowBuf
    
      ; "your lives"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1A02_25.bin"
    cut_waitForFrameMinSec 0 37.110-0.250
    cut_subsOff
    ; blackout before ostracon -> atolshan pan 1
    SCENE_waitForDspOnOffCounter $24
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 0 38.160
    cut_swapAndShowBuf
    
      ; "..would that i could"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1A02_26.bin"
    cut_waitForFrameMinSec 0 41.278-0.700
    cut_subsOff
    
    cut_waitForFrameMinSec 0 41.278
    cut_swapAndShowBuf
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_1B0_1FC
;     SCENE_spriteFloodOn
    
    ; "no, for now"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_27.bin"
    cut_waitForFrameMinSec 0 43.980
    cut_swapAndShowBuf
    
    ; "i have chosen"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_28.bin"
    cut_waitForFrameMinSec 0 45.964
    cut_swapAndShowBuf
    
    ; ** repeat above line at new location **
    cut_waitForFrameMinSec 0 43.980+1.000
    SCENE_disableCustomSpriteAlloc
    cut_startNewString $C4
;     cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_28.bin"
    ; prep alt sat with these subtitles at $F00
    cut_writeBackQueueToAltSat $0F00
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_special
    
    ; blackout after ostracon -> atolshan pan 1
    ; (and before very special overwrite-sprite-table scene)
    ; here, we will HAVE to do something to prevent part of the data
    ; from being loaded, because the game overwrites basically the
    ; entirety of vram (despite using only a fraction of it).
    ; detect that this graphic is being loaded under these conditions
    ; and skip loading the last part of the tilemap (f00-1000)?
    ; we can then:
    ; - put an alternate satb containing only our subtitles there during
    ;   the previous scene
    ; - switch to that satb during the blackout
    ; - manually modify the game's SAT target (see code at ~43DB) to
    ;   this location for the duration of this scene, undoing it at
    ;   the next blackout
    ;
    ; - exclude vram $3200-$3DFF from being written when vram data for
    ;   next scene is loaded
    ; - put subtitle sprites to be shown across transition in that area
    ;   (sprite patterns C0-F8)
    ;   - specifically, print the same line twice -- once at a "safe"
    ;     location for this scene, then prep the same line at $C0 and
    ;     switch to it before the transition. this will ensure ostracon
    ;     is off screen when the second copy displays.
    SCENE_waitForDspOnOffCounter $26
    ; start showing alt table now, before game can overwrite the existing
    ; sprite table at 7F00
    cut_showWithAltSat $0F00
    ; HACK: temporarily switch main sat location to $0F00
    ; immediately overwrite SAT_ADR to avoid 1-frame glitch
    cut_writeMem $F8,$2215&$1FFF,$0F
    ; modify code that sets SAT_ADR on each redraw
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$0F
    ; uninhibit sprite clear and refresh, since game turns those off here
    ; ...oh wait, actually i think WE may have been the ones who inhibited them.
    ; well, this works, so whatever.
    cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
    cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$00
    SCENE_hideSubWindow
    SCENE_waitForDspOnOffCounter $27
    
    ; "you bastard"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_29.bin"
    cut_waitForFrameMinSec 0 51.645
    cut_swapAndShowBuf
    
    ; "what do you mean!?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_30.bin"
    cut_waitForFrameMinSec 0 53.683
    cut_swapAndShowBuf
    
    ; "lord garcia never"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_31.bin"
    cut_waitForFrameMinSec 0 56.123
    cut_swapAndShowBuf
    
    ; "a petty human"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_32.bin"
    cut_waitForFrameMinSec 1 0.821
    ; write to proper sat location so we can show this across the transition
;     cut_writeBackQueueToAltSat $7F00
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 3.778-0.500
    cut_subsOff
    
    ; blackout after special scene
    SCENE_waitForDspOnOffCounter $28
;     cut_subsOff
    ; HACK: restore original sat location
    cut_writeMem $F8,$2215&$1FFF,$7F
    cut_writeMem ($68+(($43E1-$4000)/$2000)),$43E1&$1FFF,$7F
    ; uninhibit sprite clear and refresh
;     cut_writeMem ($68+(($4062-$4000)/$2000)),$4062&$1FFF,$00
;     cut_writeMem ($68+(($406F-$4000)/$2000)),$406F&$1FFF,$00
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1B0_1FC
    
    ; load new script data
    cut_jump subtitleScript_part2_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part2_end:
.ends

makeSemiSuperfreeSection "subtitle section 3",metabank_scene_1A02_rsrc2a,metabank_scene_1A02_rsrc2d
  subtitleScript_part3_start:
    ; set up script reload
    SCENE_setScriptReloadTarget $68+auto_baseDataBlockOffset,metabank_scene_1A02_rsrc2a,subtitleScript_part4_start,subtitleScript_part4_end
    
    ; "surely you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_33.bin"
    cut_waitForFrameMinSec 1 4.879
    cut_swapAndShowBuf
    
    ; "why is it"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_34.bin"
    
    cut_waitForFrameMinSec 1 8.872
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    ; "they have left"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_35.bin"
    cut_waitForFrameMinSec 1 12.248
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 15.938
    cut_subsOff
    
;     SCENE_setSpriteAllocArrayBase spriteAllocArray_falnaAtolshan1
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    
    ; "now you hold it"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_36.bin"
    cut_waitForFrameMinSec 1 17.287
    cut_swapAndShowBuf
    
    ; "you act like"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_37.bin"
    cut_waitForFrameMinSec 1 19.366
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 23.040
    cut_subsOff
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    
    ; "fool!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_38.bin"
    cut_waitForFrameMinSec 1 23.797
    cut_swapAndShowBuf
    
    ; "of course"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_39.bin"
    cut_waitForFrameMinSec 1 25.356
    cut_swapAndShowBuf
    
    ; "it is because"
;     cut_startNewString -1
;     SCENE_addString "out/script/scene/scene_1A02_41.bin"
;     cut_waitForFrameMinSec 1 27.312
;     cut_swapAndShowBuf
    
    ; "because you fail"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_40.bin"
    cut_waitForFrameMinSec 1 27.312
    cut_swapAndShowBuf
    
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1E0_1FC
    
    ; "you carelessly throw away"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_41.bin"
    cut_waitForFrameMinSec 1 29.139
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 32.262
    cut_subsOff
    
    ; "what!?"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_42.bin"
    cut_waitForFrameMinSec 1 33.086
    cut_swapAndShowBuf
    
    ; "falna!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_43.bin"
    cut_waitForFrameMinSec 1 34.527
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 35.527
    cut_subsOff
    
    ; "enough"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_44.bin"
    cut_waitForFrameMinSec 1 36.256
    cut_swapAndShowBuf
    
    ; "tell us what you"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_45.bin"
    cut_waitForFrameMinSec 1 38.038
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 1 39.624
    cut_subsOff
    
    cut_waitForFrameMinSec 1 43.679-2.000
    SCENE_setSpriteAllocArrayBase spriteAllocArray_1C0_1FC
    
    ; "you know of the legends"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_46.bin"
    cut_waitForFrameMinSec 1 43.679
    cut_swapAndShowBuf
    
      ; "avesta, which"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1A02_47.bin"
    
    ; blackout before ostracon -> atolshan pan 2
    SCENE_waitForDspOnOffCounter $32
    SCENE_showSubWindow
    
    cut_waitForFrameMinSec 1 50.339
    cut_swapAndShowBuf
    
    ; "even now sleeps"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_48.bin"
    cut_waitForFrameMinSec 1 53.733
    cut_swapAndShowBuf
    
    ; "and only one"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_49.bin"
    cut_waitForFrameMinSec 1 58.390
    cut_swapAndShowBuf
    
    ; "the chief of"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_50.bin"
;     cut_waitForFrameMinSec 2 2.430
    cut_waitForFrameMinSec 2 0.701
    cut_swapAndShowBuf
    
    ; blackout after ostracon -> atolshan pan 2
    SCENE_waitForDspOnOffCounter $34
    SCENE_hideSubWindow
    
    cut_waitForFrameMinSec 2 5.384
    cut_subsOff
    
    ; "find avesta and"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_51.bin"
    cut_waitForFrameMinSec 2 6.969
    cut_swapAndShowBuf
    
      ; "and haslam?"
      cut_startNewString -1
      SCENE_addString "out/script/scene/scene_1A02_52.bin"
    cut_waitForFrameMinSec 2 9.818-0.400
    cut_subsOff
    
    cut_waitForFrameMinSec 2 10.818
    cut_swapAndShowBuf
    
    ; load new script data
    cut_jump subtitleScript_part3_start-(defaultSubtitleScriptPtr-doScriptReload)
  subtitleScript_part3_end:
.ends

makeSemiSuperfreeSection "subtitle section 4",metabank_scene_1A02_rsrc2a,metabank_scene_1A02_rsrc2d
  subtitleScript_part4_start:
    cut_waitForFrameMinSec 2 12.341
    cut_subsOff
    
    ; "ostracon!"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_55.bin"
    cut_waitForFrameMinSec 2 19.793
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 21.275
    cut_subsOff
    
    ; "i will give you this"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_56.bin"
    cut_waitForFrameMinSec 2 23.828
    cut_swapAndShowBuf
    
    ; "i shall await"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_57.bin"
    cut_waitForFrameMinSec 2 28.007
    cut_swapAndShowBuf
    
    ; "but i won't"
    cut_startNewString -1
    SCENE_addString "out/script/scene/scene_1A02_58.bin"
    cut_waitForFrameMinSec 2 31.383
    cut_swapAndShowBuf
    
    cut_waitForFrameMinSec 2 33.729
    cut_subsOff
    
    cut_terminator
  subtitleScript_part4_end:
.ends

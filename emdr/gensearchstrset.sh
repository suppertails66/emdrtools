set -o errexit

make searchstrmaker_pce

function makeSearchStr() {
  infile=$1
  name=$2
  start=$3
  end=$4
  
  echo "  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,"
  echo "    \"${name}\","
  ./searchstrmaker_pce "$infile" -s "$start" -f "$end"
  echo "    );"
}

function makeWordReadDefine() {
  baseValName=$1
  baseValRefAddr=$2
  offsetValRefAddr=$3
  defName=$4
  
  echo "  output2bDefineReadFromStream(ifs,"
  echo "    defMap.at(\"${baseValName}\").intVal - loadAddr + ($offsetValRefAddr - $baseValRefAddr),"
  echo "    oss, defMap, definePrefix, \"${defName}\");"
}

function makeByteReadDefine() {
  baseValName=$1
  baseValRefAddr=$2
  offsetValRefAddr=$3
  defName=$4
  
  echo "  output1bDefineReadFromStream(ifs,"
  echo "    defMap.at(\"${baseValName}\").intVal - loadAddr + ($offsetValRefAddr - $baseValRefAddr),"
  echo "    oss, defMap, definePrefix, \"${defName}\");"
}

function makeRelativeWordDefine() {
  baseValName=$1
  baseValRefAddr=$2
  offsetValRefAddr=$3
  defName=$4
  
  echo "  output2bDefine(oss, defMap, definePrefix,"
  echo "    \"${defName}\","
  echo "    defMap.at(\"${baseValName}\").intVal + ($offsetValRefAddr - $baseValRefAddr));"
#  echo "      + ($offsetValRefAddr - $baseValRefAddr));"
}

#======================================================
# print
#======================================================

# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_04_10" 0x11f 0x125
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_00_0C" 0x125 0x12A
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_0C_10" 0x12A 0x130
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_00_04" 0x130 0x135
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_00_10" 0x135 0x13A
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_08_10" 0x13A 0x140
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_00_08" 0x140 0x145
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange" 0x145 0x14C

# makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile_withOppositeMaskAndSrcOffset" 0x1DC 0x1E1
# makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile_withMaskAndSrcOffset" 0x1E1 0x1E8
# makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile" 0x1E8 0x23A

#====================
# 
#====================

# makeSearchStr "base/game_82_bank6C.bin" "get8x16FontCharData" 0x513 0x5B8
#   makeWordReadDefine "get8x16FontCharData" 0x6513 0x6530 "specialGlyphsMapping_8x16"
#   makeRelativeWordDefine "specialGlyphsMapping_8x16" 0x6959 0x69D4 "specialGlyphsMapping_8x16_end"
#   makeRelativeWordDefine "specialGlyphsMapping_8x16" 0x6959 0x69D4 "specialFontGlyphs_8x16"
#   makeRelativeWordDefine "specialFontGlyphs_8x16" 0x69D4 0x6FA4 "specialFontGlyphs_8x16_end"
# makeSearchStr "base/error_F82_bank69.bin" "get8x16FontCharData" 0x770 0x812

# makeSearchStr "base/game_82_bank6C.bin" "copyAXToFontBuffer" 0x418 0x432
#   makeWordReadDefine "copyAXToFontBuffer" 0x6418 0x6424 "fontCharBuf"

# makeSearchStr "base/game_82_bank6C.bin" "get12x16FontCharData" 0xD2 0xEA
# makeSearchStr "base/game_82_bank6C.bin" "get12x16FontCharDataIfSpecialChar" 0xEA 0x11F
#   makeWordReadDefine "get12x16FontCharDataIfSpecialChar" 0x60EA 0x60F5 "specialGlyphsMapping_12x16"
#   makeRelativeWordDefine "specialGlyphsMapping_12x16" 0x67D7 0x67E7 "specialGlyphsMapping_12x16_end"
#   makeRelativeWordDefine "specialGlyphsMapping_12x16_end" 0x67D7 0x67E7 "specialFontGlyphs_12x16"
#   makeRelativeWordDefine "specialFontGlyphs_12x16" 0x67E7 0x68A7 "specialFontGlyphs_12x16_end"

# makeSearchStr "base/game_82_bank6C.bin" "printChar8x8" 0x2E5 0x2F5
# makeSearchStr "base/game_82_bank6C.bin" "printChar8x8_noWindow" 0x2F5 0x2FF
# makeSearchStr "base/game_82_bank6C.bin" "write8x8CharToScreen" 0x2FF 0x3C2
# makeSearchStr "base/game_82_bank6C.bin" "get8x8FontCharData" 0x3C2 0x3FD
# makeSearchStr "base/game_82_bank6C.bin" "get8x8FontCharDataIfSpecialChar" 0x3FD 0x40B
# 
# makeSearchStr "base/game_82_bank6C.bin" "printChar8x16" 0x432 0x446
# makeSearchStr "base/game_82_bank6C.bin" "printChar8x16_noWindow" 0x446 0x450
# makeSearchStr "base/game_82_bank6C.bin" "write8x16CharToScreen" 0x450 0x513
# #makeSearchStr "base/game_82_bank6C.bin" "get8x16FontCharData" 0x513 0x52C
# #makeSearchStr "base/game_82_bank6C.bin" "get8x16FontCharDataIfSpecialChar" 0x52C 0x549

#====================
# common
#====================

# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_04_10" 0x11F 0x125
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_00_0C" 0x125 0x12A
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_0C_10" 0x12A 0x130
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_00_04" 0x130 0x135
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_00_10" 0x135 0x13A
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_08_10" 0x13A 0x140
# makeSearchStr "base/game_82_bank6C.bin" "setFontTileCompositeLineRange_00_08" 0x140 0x145

# makeSearchStr "base/game_82_bank6C.bin" "getTilemapPos_withYOffset2" 0x14C 0x16B
# makeSearchStr "base/game_82_bank6C.bin" "getTilemapPos_withYOffset1" 0x150 0x16B
# makeSearchStr "base/game_82_bank6C.bin" "getTilemapPos" 0x153 0x16B
# makeSearchStr "base/game_82_bank6C.bin" "getTilemapPos_withYOffset" 0x154 0x16B
# makeSearchStr "base/game_82_bank6C.bin" "readBackAndAllocTileAtRwBufPlus2" 0x175 0x1BA
# makeSearchStr "base/game_82_bank6C.bin" "readBackAndAllocTileAtRwBufPlus0" 0x178 0x1BA
# makeSearchStr "base/game_82_bank6C.bin" "writeCurrentVramTileAndPrepTilemapNum" 0x1BA 0x1CD
# makeSearchStr "base/game_82_bank6C.bin" "convertCurrentVramAddrToTileNum" 0x1CD 0x1DC
# # makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile_withOppositeMaskAndSrcOffset" 0x1DC 0x23A
# # makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile_withMaskAndSrcOffset" 0x1E1 0x23A
# # makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile_mask0F" 0x1E4 0x23A
# # makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile" 0x1E8 0x23A
# # makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile_maskF0" 0x1EB 0x23A
# # makeSearchStr "base/game_82_bank6C.bin" "compositeFontCharWithTile_mask00" 0x1EE 0x23A
# makeSearchStr "base/game_82_bank6C.bin" "setPrintingTextColorTo1" 0x23A 0x258
# makeSearchStr "base/game_82_bank6C.bin" "setPrintingTextColorTo0" 0x23E 0x258
# makeSearchStr "base/game_82_bank6C.bin" "setPrintingTextColor" 0x240 0x258

#====================
# 8x8
#====================

# makeSearchStr "base/game_82_bank6C.bin" "rightShiftCharBufBy4_12Lines" 0x25F 0x282
# makeSearchStr "base/game_82_bank6C.bin" "rightShiftCharBufBy4_ADivTwoLines" 0x261 0x282

#====================
# window
#====================

# makeSearchStr "base/game_82_bank6C.bin" "pushPrintPosThenResetPosAndBaseToDefault" 0x606 0x62E
# makeSearchStr "base/game_82_bank6C.bin" "resetWindowToBaseXAndY" 0x623 0x62E
# makeSearchStr "base/game_82_bank6C.bin" "resetWindowToBaseX" 0x628 0x62E
# makeSearchStr "base/game_82_bank6C.bin" "popCurrentWindow" 0x62E 0x642
# makeSearchStr "base/game_82_bank6C.bin" "windowXyToVramAddr_withYOffset" 0x642 0x64B
# 
# makeSearchStr "base/game_82_bank6C.bin" "checkIfCharOfSizeWillFit" 0x68A 0x6B5
# makeSearchStr "base/game_82_bank6C.bin" "advanceWindowRelXWithAutoLinebreak" 0x6B5 0x6C4
# makeSearchStr "base/game_82_bank6C.bin" "doNewlineIfLineNotEmpty" 0x6C4 0x6EF
# makeSearchStr "base/game_82_bank6C.bin" "doNewline" 0x6CB 0x6EF
# makeSearchStr "base/game_82_bank6C.bin" "setCurrentTargetScreenXyFromWindowPos" 0x6EF 0x700

# makeSearchStr "base/game_82_bank6C.bin" "doNewlineIfLineNotEmpty" 0x6C4 0x6EF

#======================================================
# rawstring
#======================================================

#====================
# 
#====================

# makeSearchStr "base/game_82_bank71.bin" "printRawString" 0x0 0x26
#   makeWordReadDefine "printRawString" 0x6000 0x6014 "fetchTextByte"
# makeSearchStr "base/game_82_bank71.bin" "printRawChar" 0x26 0x7E
#   makeRelativeWordDefine "printRawChar" 0x6026 0x603A "printRawChar_handle2bSjis"
#   makeRelativeWordDefine "printRawChar" 0x6026 0x6062 "printRawChar_handle60"
#   makeRelativeWordDefine "printRawChar" 0x6026 0x6065 "printRawChar_handleAscii"
#   makeRelativeWordDefine "printRawChar" 0x6026 0x6079 "printRawChar_handleOp"
# makeSearchStr "base/game_82_bank71.bin" "handleRawstringOp_1A" 0x225 0x241
#   makeByteReadDefine "handleRawstringOp_1A" 0x6225 0x623B "zp_textPtr"
# #  makeByteReadDefine "handleRawstringOp_1A" 0x6225 0x623F "zp_textPtr_hi"
# 
# # makeWordReadDefine "printRawString" 0x6000 0x6004 "currentlyPrintingTextSpeed"
# # makeWordReadDefine "printRawString" 0x6000 0x6009 "currentlyPrintingTextDelayCounter"
# # makeWordReadDefine "printRawString" 0x6000 0x6014 "fetchTextByte"
# makeWordReadDefine "printRawChar_handleAscii" 0x6065 0x6077 "printRawChar_printModeJumpTable"
# makeWordReadDefine "printRawChar_printModeJumpTable" 0x60BF 0x60BF "printRawChar_handle12x16"
# makeWordReadDefine "printRawChar_printModeJumpTable" 0x60BF 0x60C1 "printRawChar_handle8x8"
# makeWordReadDefine "printRawChar_printModeJumpTable" 0x60BF 0x60C3 "printRawChar_handle8x16"
# makeWordReadDefine "printRawChar_printModeJumpTable" 0x60BF 0x60C5 "printRawChar_handleDummy"

# makeSearchStr "base/game_82_bank71.bin" "printLiteral_12x16_1b" 0xC7 0xDB
# #makeSearchStr "base/game_82_bank71.bin" "printLiteral_8x8" 0xDB 0xEC
# #makeSearchStr "base/game_82_bank71.bin" "printLiteral_8x16" 0xEC 0xFD
#   makeRelativeWordDefine "printLiteral_12x16_1b" 0x60C7 0x60DB "printLiteral_8x8"
#   makeRelativeWordDefine "printLiteral_12x16_1b" 0x60C7 0x60EC "printLiteral_8x16"

# #makeSearchStr "base/game_82_bank71.bin" "raw1bCodepointTo2b" 0x2E4 0x466
# makeSearchStr "base/game_82_bank71.bin" "raw1bCodepointTo2b" 0x2E4 0x326
#   makeRelativeWordDefine "raw1bCodepointTo2b" 0x62E4 0x6326 "raw1bCodepointTo2b_conversionTables"
#   makeRelativeWordDefine "raw1bCodepointTo2b" 0x62E4 0x6466 "raw1bCodepointTo2b_conversionTables_end"

# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_numN" 0x1CB 0x1D7
# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_num8x8" 0x1D7 0x1DE
# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_num" 0x1DE 0x1F2
# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_strN" 0x21E 0x225
# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_str" 0x225 0x241
# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_name" 0x241 0x25E

# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_name" 0x110 0x121

# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_wait" 0x178 0x182
# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_speed" 0x159 0x166
# makeSearchStr "base/game_82_bank71.bin" "textPrintOp_delay" 0x166 0x178

# makeSearchStr "base/game_82_main.bin" "pushCurrentTextState" 0x1122 0x113C
# makeSearchStr "base/game_82_main.bin" "popPrevTextState" 0x113C 0x1156
# makeSearchStr "base/game_82_main.bin" "pushToPrintingStack" 0x56D 0x577
# makeSearchStr "base/game_82_main.bin" "popFromPrintingStack" 0x577 0x582
# makeSearchStr "base/game_82_main.bin" "outputLeadingDigitsAsSpace" 0x11CE 0x11F8

# makeSearchStr "base/game_82_bank71.bin" "rawstringOpHandlerTable" 0x79 0x7E

#makeSearchStr "base/game_82_bank71.bin" "rawstringOp02Handler" 0x135 0x147
# makeSearchStr "base/game_82_bank71.bin" "rawstring12x12PrintHandler" 0xC7 0xDB

#======================================================
# scene
#======================================================

#====================
# 
#====================

# makeSearchStr "base/scene_1002_bank7E.bin" "sceneInitRoutine1" 0x0 0x2C
# makeSearchStr "base/scene_1002_main.bin" "sceneMainLoop" 0x61 0xAD
# makeSearchStr "base/scene_1002_main.bin" "irqHandler" 0xF2 0x143

# makeSearchStr "base/scene_1002_main.bin" "sceneOp_callRoutineWithXYA" 0x185D 0x1877
# makeSearchStr "base/scene_1002_main.bin" "sceneOp_callBiosNoParams" 0x1877 0x1888

# makeSearchStr "base/scene_1002_main.bin" "writeVramPatternsStd" 0x641 0x6DA
# makeSearchStr "base/scene_1002_main.bin" "unk_vramWriteEnd1" 0x216 0x22B
# makeSearchStr "base/scene_1002_main.bin" "unk_vramWriteEnd2" 0x22B 0x24A
# makeSearchStr "base/scene_1002_main.bin" "setUpColorCmdIfPalUpdateNeeded" 0xE5D 0xE6B
# makeSearchStr "base/scene_1002_main.bin" "writeVramPatternData" 0x771 0x7A6

# makeSearchStr "base/scene_1002_main.bin" "loadDataBlock" 0x223C 0x2251

# makeSearchStr "base/scene_1182_main.bin" "writeVramData_alt1" 0x91D 0x9A0
# makeSearchStr "base/scene_1182_main.bin" "setUpLineInterruptsForFrame" 0x606 0x61D

# makeSearchStr "base/scene_1882_main.bin" "playAdpcm" 0x23A6 0x2409

# makeSearchStr "base/scene_1182_main.bin" "rollingLineIntHandler" 0x5AD 0x5D9
# makeSearchStr "base/scene_1182_main.bin" "wavyLineIntHandler" 0x5D9 0x606

# makeSearchStr "base/scene_1882_main.bin" "tilemap_vramWrite1" 0x7F7 0x87C
# makeSearchStr "base/scene_1882_main.bin" "miscVramWrite1" 0x7BE 0x7E1
# makeSearchStr "base/scene_1882_main.bin" "miscVramWrite2" 0x892 0x915
makeSearchStr "base/scene_1882_main.bin" "miscVramWrite3" 0x260E 0x26B8

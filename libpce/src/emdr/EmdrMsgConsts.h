#ifndef EMDRMSGCONSTS_H
#define EMDRMSGCONSTS_H


#include "util/TStream.h"
#include "emdr/EmdrMsgConstsRaw.h"
#include "emdr/EmdrMsgConstsPrep.h"
#include <string>
#include <vector>
#include <map>

namespace Pce {


class EmdrMsgConsts {
public:
  const static int opcodeBase = 0x00;
  const static int opcodeRangeEnd = 0x20;
  
  // there are essentially two text systems:
  // one for "prepped" text that's preprocessed and buffered before printing,
  // and another for "raw" text that's printed directly.
  // the preprocessing step changes the meaning of certain opcodes (mostly
  // to alias low-level commands not needed for prepped text into text color
  // change shortcuts), and the systems are therefore incompatible.
  // so, we have to have different sets of handlers based on the mode.
  enum Mode {
    mode_raw = 0,
    mode_prep,
    mode_scene
  };
  
  // some aspects of the encoding differ depending on the font, so we have to
  // track this
  enum Font {
    font_12x16 = 0,
    font_8x8,
    font_8x16
  };
  
  // 1b sjis sequences are converted to either hiragana or katakana based on
  // this setting (but only for 12x16 and 8x16 fonts)
  enum ShortKanaType {
    shortKanaType_hiragana = 0,
    shortKanaType_katakana,
  };
  
  // shared opcodes that need to be referenced elsewhere
  const static int opcode_end = 0x00;
  const static int opcode_textModeFull = 0x04;
  const static int opcode_textMode8x8 = 0x05;
  const static int opcode_textModeHalf = 0x06;
  // not truly shared, but we can treat it as such for some purposes
  const static int opcode_restoreTextMode = 0x07;
  const static int opcode_clear = 0x0C;
  const static int opcode_br = 0x0D;
  const static int opcode_printModeKatakana = 0x0E;
  const static int opcode_printModeHiragana = 0x0F;
  const static int opcode_wait = 0x12;
  
  const static int transOp_setFont_std = 0x04;
  const static int transOp_setFont_8x8 = 0x05;
  const static int transOp_setFont_narrow = 0x06;
  const static int transOp_setFont_bold = 0x0E;
  const static int transOp_setFont_nobold = 0x0F;
  
  static int getOpArgsSize(Mode mode, int opcode);
  static int numDismPreOpLinebreaks(Mode mode, int opcode);
  static int numDismPostOpLinebreaks(Mode mode, int opcode);
  static bool isOp(Mode mode, int opcode);
  static bool isInlineableOp(Mode mode, int opcode);
  
  static Mode modeNameToValue(std::string name);
  
  static std::vector<int> getSceneBlockIds();
  static std::vector<int> getSceneRsrcBlockIds();
protected:
  
};


}


#endif

#include "emdr/EmdrMsgConstsPrep.h"
#include "emdr/EmdrMsgDismException.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include <iostream>

using namespace BlackT;

namespace Pce {


int EmdrMsgConstsPrep::getOpArgsSize(int opcode) {
//  if ((opcode < opcodeBase) || (opcode >= opcodeRangeEnd)) {
  if (!isOp(opcode)) {
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConstsPrep::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }

  switch (opcode) {
/*  case opcode_setX:
  case opcode_setY:
  case opcode_setSpeed:
  case opcode_delay:
  case opcode_setColor:*/
  case opcode_substr:
    return 1;
    break;
  default:
    return 0;
    break;
  }
}

int EmdrMsgConstsPrep::numDismPreOpLinebreaks(int opcode) {
  if (!isOp(opcode)) {
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConstsPrep::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }
  
  switch (opcode) {
  case opcode_setX:
  case opcode_setY:
  case opcode_clear:
    return 1;
    break;
  default:
    return 0;
    break;
  }
}

int EmdrMsgConstsPrep::numDismPostOpLinebreaks(int opcode) {
  if (!isOp(opcode)) {
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConstsPrep::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }
  
  switch (opcode) {
  case opcode_setX:
  case opcode_setY:
  case opcode_br:
  case opcode_clear:
    return 1;
    break;
  default:
    return 0;
    break;
  }
}

bool EmdrMsgConstsPrep::isOp(int opcode) {
  // special-case multi-byte 1B subops
/*  if (((opcode & 0xFF00) == 0x1B00)
      && ((opcode == opcode_subop1B_end)
          || (opcode == opcode_subop1B_setTextPage)
          || (opcode == opcode_subop1B_setTextPal)
          || (opcode == opcode_subop1B_03)
          || (opcode == opcode_subop1B_setTextPage04)
          || (opcode == opcode_subop1B_setTextPage05)
          || (opcode == opcode_subop1B_setTextPage06)
          )
      ) {
    return true;
  }*/
  
  if ((opcode >= opcodeBase) && (opcode < opcodeRangeEnd)) return true;
  
  return false;
}

bool EmdrMsgConstsPrep::isInlineableOp(int opcode) {
  switch (opcode) {
  case opcode_instant:
  case opcode_setX:
  case opcode_setY:
  case opcode_textModeFull:
  case opcode_textMode8x8:
  case opcode_textModeHalf:
  case opcode_swapHalfTextMode:
  case opcode_space4px:
  case opcode_unspace4px:
  case opcode_br4px:
  case opcode_unbr4px:
//  case opcode_clear:
  case opcode_br:
  case opcode_printModeKatakana:
  case opcode_printModeHiragana:
  case opcode_setSpeed:
  case opcode_delay:
//  case opcode_wait:
  case opcode_13:
  case opcode_color0:
  case opcode_setColor:
  case opcode_color2:
  case opcode_color4:
  case opcode_color3:
  case opcode_color5:
  case opcode_color1:
  case opcode_color7:
  case opcode_13generator:
  case opcode_1Dgenerator:
  case opcode_1Egenerator:
  case opcode_substr:
    return true;
  default:
    return false;
    break;
  }
}


}

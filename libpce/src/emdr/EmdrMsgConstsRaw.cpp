#include "emdr/EmdrMsgConstsRaw.h"
#include "emdr/EmdrMsgDismException.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include <iostream>

using namespace BlackT;

namespace Pce {


int EmdrMsgConstsRaw::getOpArgsSize(int opcode) {
//  if ((opcode < opcodeBase) || (opcode >= opcodeRangeEnd)) {
  if (!isOp(opcode)) {
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConstsRaw::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }

  switch (opcode) {
  case opcode_setX:
  case opcode_setY:
  case opcode_setSpeed:
  case opcode_delay:
  case opcode_13:
  case opcode_setColor:
  case opcode_1D:
  case opcode_numHalfWidthFromParam:
    return 1;
    break;
  case opcode_openWindowAndResetTextPos:
  case opcode_openWindow:
    return 4;
    break;
  default:
    return 0;
    break;
  }
}

int EmdrMsgConstsRaw::numDismPreOpLinebreaks(int opcode) {
  if (!isOp(opcode)) {
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConstsRaw::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }
  
  switch (opcode) {
  case opcode_setX:
  case opcode_setY:
  case opcode_clear:
  case opcode_openWindowAndResetTextPos:
  case opcode_openWindow:
    return 1;
    break;
  default:
    return 0;
    break;
  }
}

int EmdrMsgConstsRaw::numDismPostOpLinebreaks(int opcode) {
  if (!isOp(opcode)) {
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConstsRaw::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }
  
  switch (opcode) {
  case opcode_setX:
  case opcode_setY:
  case opcode_br:
  case opcode_clear:
  case opcode_openWindowAndResetTextPos:
  case opcode_openWindow:
    return 1;
    break;
  default:
    return 0;
    break;
  }
}

bool EmdrMsgConstsRaw::isOp(int opcode) {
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

bool EmdrMsgConstsRaw::isInlineableOp(int opcode) {
  switch (opcode) {
  case opcode_instant:
  case opcode_setX:
  case opcode_setY:
  case opcode_textModeFull:
  case opcode_textMode8x8:
  case opcode_textModeHalf:
  case opcode_restoreTextMode:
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
  case opcode_openWindowAndResetTextPos:
  case opcode_color4:
  case opcode_openWindow:
  case opcode_closeTopWindow:
  case opcode_1A:
  case opcode_numHalfWidth:
  case opcode_num8x8:
  case opcode_1D:
  case opcode_numHalfWidthFromParam:
    return true;
  default:
    return false;
    break;
  }
}


}

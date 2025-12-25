#include "emdr/EmdrMsgConsts.h"
#include "emdr/EmdrMsgDismException.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include "exception/TGenericException.h"
#include <iostream>

using namespace BlackT;

namespace Pce {


int EmdrMsgConsts::getOpArgsSize(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return EmdrMsgConstsRaw::getOpArgsSize(opcode);
    break;
  case mode_prep:
    return EmdrMsgConstsPrep::getOpArgsSize(opcode);
    break;
  case mode_scene:
    // HACK: we just need this so emdr_scriptbuild's dictionary compressor
    // can handle linebreaks correctly, so always return 0
    return 0;
    break;
  default:
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConsts::getOpArgsSize()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

int EmdrMsgConsts::numDismPreOpLinebreaks(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return EmdrMsgConstsRaw::numDismPreOpLinebreaks(opcode);
    break;
  case mode_prep:
    return EmdrMsgConstsPrep::numDismPreOpLinebreaks(opcode);
    break;
  default:
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConsts::numDismPreOpLinebreaks()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

int EmdrMsgConsts::numDismPostOpLinebreaks(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return EmdrMsgConstsRaw::numDismPostOpLinebreaks(opcode);
    break;
  case mode_prep:
    return EmdrMsgConstsPrep::numDismPostOpLinebreaks(opcode);
    break;
  default:
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConsts::numDismPostOpLinebreaks()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

bool EmdrMsgConsts::isOp(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return EmdrMsgConstsRaw::isOp(opcode);
    break;
  case mode_prep:
    return EmdrMsgConstsPrep::isOp(opcode);
    break;
  case mode_scene:
    // HACK
    return (opcode < 0x20);
    break;
  default:
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConsts::isOp()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

bool EmdrMsgConsts::isInlineableOp(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return EmdrMsgConstsRaw::isInlineableOp(opcode);
    break;
  case mode_prep:
    return EmdrMsgConstsPrep::isInlineableOp(opcode);
    break;
  default:
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgConsts::isInlineableOp()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

EmdrMsgConsts::Mode EmdrMsgConsts::modeNameToValue(std::string name) {
  if (name.compare("raw") == 0) return mode_raw;
  else if (name.compare("prep") == 0) return mode_prep;
  else if (name.compare("scene") == 0) return mode_scene;
  else {
    throw TGenericException(T_SRCANDLINE,
                            "EmdrMsgConsts::modeNameToValue()",
                            std::string("Invalid mode name: ")
                              + name);
  }
  
  return mode_raw;
}

std::vector<int> EmdrMsgConsts::getSceneBlockIds() {
  int temp[] = {
    0x20, 0x23, 0x25, 0x27, 0x28, 0x2A, 0x2E, 0x31, 0x34,0x37, 0x3A, 0x3F, 0x40,
    0x41, 0x44, 0x47, 0x49, 0x4A
    };
  return std::vector<int>(
    temp, temp + (sizeof(temp) / sizeof(int))
    );
}

std::vector<int> EmdrMsgConsts::getSceneRsrcBlockIds() {
  int temp[] = {
    0x21, 0x22, 0x26, 0x29, 0x2B, 0x2C, 0x2D, 0x2F, 0x30, 0x32, 0x33, 0x35,
    0x36, 0x38, 0x39, 0x3C, 0x3D, 0x3E, 0x42, 0x43, 0x45, 0x46, 0x48
    };
  return std::vector<int>(
    temp, temp + (sizeof(temp) / sizeof(int))
    );
}


}

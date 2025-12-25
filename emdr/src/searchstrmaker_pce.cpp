//#include "pce/PcePalette.h"
#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TOpt.h"
#include "exception/TGenericException.h"
#include <vector>
#include <string>
#include <sstream>
#include <iostream>
#include <iomanip>
#include <ctime>

using namespace std;
using namespace BlackT;
//using namespace Pce;

std::string getNumStr(int num) {
  std::string str = TStringConversion::intToString(num);
  while (str.size() < 2) str = string("0") + str;
  return str;
}

std::string getHexWordNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  return string("$") + str;
}

std::string as1bHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return str;
}

string as1bHexPrefix(int num) {
  return "$" + as1bHex(num) + "";
}

string as2bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as2bHexPrefix(int num) {
  return "$" + as2bHex(num) + "";
}

enum OpFlags {
  opFlagsNone,
  opFlagsSuspicious
};

enum GeneratorMode {
  //===================
  // 6502
  //===================
  generate6502Abs,
  generate6502AbsX,
  generate6502AbsY,
  generate6502A,
  generate6502Immed,
  generate6502Implied,
  generate6502IndX,
  generate6502Indirect,
  generate6502IndY,
  generate6502Relative,
  generate6502ZP,
  generate6502ZPX,
  generate6502ZPY,
  //===================
  // 65C02
  //===================
  generate65C02AbsIndX,
  generate65C02ZPInd,
  generate65C02ZPRel,
  //===================
  // HuC6280
  //===================
  generateHuC6280AbsIndX,
  generateHuC6280ZPRel,
  generateHuC6280Blk,
  generateHuC6280ImAbs,
  generateHuC6280ImAbsX,
  generateHuC6280ImZP,
  generateHuC6280ImZPX,
};

struct OpInfo {
  const char* name;
  const char* recString;
  OpFlags flags;
  GeneratorMode mode;
};

struct OpMatchResult {
  OpMatchResult()
    : matched(false),
      size(0),
      matchedOp(NULL) { }
  
  bool matched;
  int size;
  const OpInfo* matchedOp;
};

OpInfo opcodes[] = {
  //===================
  // 6502
  //===================
  { "adc", "01110001xxxxxxxx", opFlagsNone, generate6502IndY },
  { "adc", "01101101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "adc", "01111101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "adc", "01111001xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "adc", "01101001xxxxxxxx", opFlagsNone, generate6502Immed },
  { "adc", "01100001xxxxxxxx", opFlagsNone, generate6502IndX },
  { "adc", "01100101xxxxxxxx", opFlagsNone, generate6502ZP },
  { "adc", "01110101xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "and", "00110001xxxxxxxx", opFlagsNone, generate6502IndY },
  { "and", "00101101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "and", "00111101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "and", "00111001xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "and", "00101001xxxxxxxx", opFlagsNone, generate6502Immed },
  { "and", "00100001xxxxxxxx", opFlagsNone, generate6502IndX },
  { "and", "00100101xxxxxxxx", opFlagsNone, generate6502ZP },
  { "and", "00110101xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "asl", "00001110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "asl", "00011110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "asl", "00001010", opFlagsNone, generate6502A },
  { "asl", "00000110xxxxxxxx", opFlagsNone, generate6502ZP },
  { "asl", "00010110xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "bcc", "10010000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "bcs", "10110000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "beq", "11110000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "bit", "00101100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "bit", "00100100xxxxxxxx", opFlagsNone, generate6502ZP },
  { "bmi", "00110000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "bne", "11010000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "bpl", "00010000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "brk", "00000000", opFlagsSuspicious, generate6502Implied },
  { "bvc", "01010000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "bvs", "01110000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "clc", "00011000", opFlagsNone, generate6502Implied },
  { "cld", "11011000", opFlagsNone, generate6502Implied },
  { "cli", "01011000", opFlagsNone, generate6502Implied },
  { "clv", "10111000", opFlagsNone, generate6502Implied },
  { "cmp", "11010001xxxxxxxx", opFlagsNone, generate6502IndY },
  { "cmp", "11001101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "cmp", "11011101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "cmp", "11011001xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "cmp", "11001001xxxxxxxx", opFlagsNone, generate6502Immed },
  { "cmp", "11000001xxxxxxxx", opFlagsNone, generate6502IndX },
  { "cmp", "11000101xxxxxxxx", opFlagsNone, generate6502ZP },
  { "cmp", "11010101xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "cpx", "11101100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "cpx", "11100000xxxxxxxx", opFlagsNone, generate6502Immed },
  { "cpx", "11100100xxxxxxxx", opFlagsNone, generate6502ZP },
  { "cpy", "11001100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "cpy", "11000000xxxxxxxx", opFlagsNone, generate6502Immed },
  { "cpy", "11000100xxxxxxxx", opFlagsNone, generate6502ZP },
  { "dec", "11001110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "dec", "11011110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "dec", "11000110xxxxxxxx", opFlagsNone, generate6502ZP },
  { "dec", "11010110xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "dex", "11001010", opFlagsNone, generate6502Implied },
  { "dey", "10001000", opFlagsNone, generate6502Implied },
  { "eor", "01010001xxxxxxxx", opFlagsNone, generate6502IndY },
  { "eor", "01001101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "eor", "01011101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "eor", "01011001xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "eor", "01001001xxxxxxxx", opFlagsNone, generate6502Immed },
  { "eor", "01000001xxxxxxxx", opFlagsNone, generate6502IndX },
  { "eor", "01000101xxxxxxxx", opFlagsNone, generate6502ZP },
  { "eor", "01010101xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "inc", "11101110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "inc", "11111110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "inc", "11100110xxxxxxxx", opFlagsNone, generate6502ZP },
  { "inc", "11110110xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "inx", "11101000", opFlagsNone, generate6502Implied },
  { "iny", "11001000", opFlagsNone, generate6502Implied },
  { "jmp", "01001100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "jmp", "01101100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Indirect },
  { "jsr", "00100000xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "lda", "10110001xxxxxxxx", opFlagsNone, generate6502IndY },
  { "lda", "10101101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "lda", "10111101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "lda", "10111001xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "lda", "10101001xxxxxxxx", opFlagsNone, generate6502Immed },
  { "lda", "10100001xxxxxxxx", opFlagsNone, generate6502IndX },
  { "lda", "10100101xxxxxxxx", opFlagsNone, generate6502ZP },
  { "lda", "10110101xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "ldx", "10101110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "ldx", "10111110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "ldx", "10100010xxxxxxxx", opFlagsNone, generate6502Immed },
  { "ldx", "10100110xxxxxxxx", opFlagsNone, generate6502ZP },
  { "ldx", "10110110xxxxxxxx", opFlagsNone, generate6502ZPY },
  { "ldy", "10101100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "ldy", "10111100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "ldy", "10100000xxxxxxxx", opFlagsNone, generate6502Immed },
  { "ldy", "10100100xxxxxxxx", opFlagsNone, generate6502ZP },
  { "ldy", "10110100xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "lsr", "01000110xxxxxxxx", opFlagsNone, generate6502ZP },
  { "lsr", "01001110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "lsr", "01011110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "lsr", "01001010", opFlagsNone, generate6502A },
  { "lsr", "01010110xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "nop", "11101010", opFlagsNone, generate6502Implied },
  { "ora", "00010001xxxxxxxx", opFlagsNone, generate6502IndY },
  { "ora", "00001101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "ora", "00011101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "ora", "00011001xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "ora", "00001001xxxxxxxx", opFlagsNone, generate6502Immed },
  { "ora", "00000001xxxxxxxx", opFlagsNone, generate6502IndX },
  { "ora", "00000101xxxxxxxx", opFlagsNone, generate6502ZP },
  { "ora", "00010101xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "pha", "01001000", opFlagsNone, generate6502Implied },
  { "php", "00001000", opFlagsNone, generate6502Implied },
  { "pla", "01101000", opFlagsNone, generate6502Implied },
  { "plp", "00101000", opFlagsNone, generate6502Implied },
  { "rol", "00101110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "rol", "00111110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "rol", "00101010", opFlagsNone, generate6502A },
  { "rol", "00100110xxxxxxxx", opFlagsNone, generate6502ZP },
  { "rol", "00110110xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "ror", "01101110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "ror", "01111110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "ror", "01101010", opFlagsNone, generate6502A },
  { "ror", "01100110xxxxxxxx", opFlagsNone, generate6502ZP },
  { "ror", "01110110xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "rti", "01000000", opFlagsNone, generate6502Implied },
  { "rts", "01100000", opFlagsNone, generate6502Implied },
  { "sbc", "11110001xxxxxxxx", opFlagsNone, generate6502IndY },
  { "sbc", "11101101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "sbc", "11111101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "sbc", "11111001xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "sbc", "11101001xxxxxxxx", opFlagsNone, generate6502Immed },
  { "sbc", "11101011", opFlagsNone, generate6502Immed },
  { "sbc", "11100001xxxxxxxx", opFlagsNone, generate6502IndX },
  { "sbc", "11100101xxxxxxxx", opFlagsNone, generate6502ZP },
  { "sbc", "11110101xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "sec", "00111000", opFlagsNone, generate6502Implied },
  { "sed", "11111000", opFlagsNone, generate6502Implied },
  { "sei", "01111000", opFlagsNone, generate6502Implied },
  { "sta", "10010001xxxxxxxx", opFlagsNone, generate6502IndY },
  { "sta", "10001101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "sta", "10011101xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "sta", "10011001xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsY },
  { "sta", "10000001xxxxxxxx", opFlagsNone, generate6502IndX },
  { "sta", "10000101xxxxxxxx", opFlagsNone, generate6502ZP },
  { "sta", "10010101xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "stx", "10001110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "stx", "10000110xxxxxxxx", opFlagsNone, generate6502ZP },
  { "stx", "10010110xxxxxxxx", opFlagsNone, generate6502ZPY },
  { "sty", "10001100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "sty", "10000100xxxxxxxx", opFlagsNone, generate6502ZP },
  { "sty", "10010100xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "tax", "10101010", opFlagsNone, generate6502Implied },
  { "tay", "10101000", opFlagsNone, generate6502Implied },
  { "tsx", "10111010", opFlagsNone, generate6502Implied },
  { "txa", "10001010", opFlagsNone, generate6502Implied },
  { "txs", "10011010", opFlagsNone, generate6502Implied },
  { "tya", "10011000", opFlagsNone, generate6502Implied },
  //===================
  // 65C02
  //===================
  { "bra", "10000000xxxxxxxx", opFlagsNone, generate6502Relative },
  { "ora", "00010010xxxxxxxx", opFlagsNone, generate65C02ZPInd },
  { "and", "00110010xxxxxxxx", opFlagsNone, generate65C02ZPInd },
  { "eor", "01010010xxxxxxxx", opFlagsNone, generate65C02ZPInd },
  { "adc", "01110010xxxxxxxx", opFlagsNone, generate65C02ZPInd },
  { "sta", "10010010xxxxxxxx", opFlagsNone, generate65C02ZPInd },
  { "lda", "10110010xxxxxxxx", opFlagsNone, generate65C02ZPInd },
  { "cmp", "11010010xxxxxxxx", opFlagsNone, generate65C02ZPInd },
  { "sbc", "11110010xxxxxxxx", opFlagsNone, generate65C02ZPInd },
  { "tsb", "00000100xxxxxxxx", opFlagsNone, generate6502ZP },
  { "trb", "00010100xxxxxxxx", opFlagsNone, generate6502ZP },
  { "bit", "00110100xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "stz", "01100100xxxxxxxx", opFlagsNone, generate6502ZP },
  { "stz", "01110100xxxxxxxx", opFlagsNone, generate6502ZPX },
  { "rmb0", "00000111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "rmb1", "00010111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "rmb2", "00100111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "rmb3", "00110111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "rmb4", "01000111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "rmb5", "01010111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "rmb6", "01100111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "rmb7", "01110111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "smb0", "10000111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "smb1", "10010111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "smb2", "10100111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "smb3", "10110111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "smb4", "11000111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "smb5", "11010111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "smb6", "11100111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "smb7", "11110111xxxxxxxx", opFlagsNone, generate6502ZP },
  { "bit", "10001001xxxxxxxx", opFlagsNone, generate6502Immed },
  { "inc", "00011010", opFlagsNone, generate6502Implied },
  { "dec", "00111010", opFlagsNone, generate6502Implied },
  { "phy", "01011010", opFlagsNone, generate6502Implied },
  { "ply", "01111010", opFlagsNone, generate6502Implied },
  { "phx", "11011010", opFlagsNone, generate6502Implied },
  { "plx", "11111010", opFlagsNone, generate6502Implied },
  { "tsb", "00001100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "trb", "00011100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "bit", "00111100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "jmp", "01111100xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02AbsIndX },
  { "stz", "10011100xxxxxxxxxxxxxxxx", opFlagsNone, generate6502Abs },
  { "stz", "10011110xxxxxxxxxxxxxxxx", opFlagsNone, generate6502AbsX },
  { "bbr0", "00001111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbr1", "00011111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbr2", "00101111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbr3", "00111111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbr4", "01001111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbr5", "01011111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbr6", "01101111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbr7", "01111111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbs0", "10001111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbs1", "10011111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbs2", "10101111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbs3", "10111111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbs4", "11001111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbs5", "11011111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbs6", "11101111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  { "bbs7", "11111111xxxxxxxxxxxxxxxx", opFlagsNone, generate65C02ZPRel },
  //===================
  // HuC6280
  //===================
  { "sxy", "00000010", opFlagsNone, generate6502Implied },
  { "sax", "00100010", opFlagsNone, generate6502Implied },
  { "say", "01000010", opFlagsNone, generate6502Implied },
  { "cla", "01100010", opFlagsNone, generate6502Implied },
  { "clx", "10000010", opFlagsNone, generate6502Implied },
  { "cly", "11000010", opFlagsNone, generate6502Implied },
  { "st0", "00000011xxxxxxxx", opFlagsNone, generate6502Immed },
  { "st1", "00010011xxxxxxxx", opFlagsNone, generate6502Immed },
  { "st2", "00100011xxxxxxxx", opFlagsNone, generate6502Immed },
  { "tma", "01000011xxxxxxxx", opFlagsNone, generate6502Immed },
  { "tam", "01010011xxxxxxxx", opFlagsNone, generate6502Immed },
  { "tii", "01110011xxxxxxxxxxxxxxxxxxxxxxxx"
           "xxxxxxxxxxxxxxxxxxxxxxxx", opFlagsNone, generateHuC6280Blk },
  { "tst", "10000011xxxxxxxxxxxxxxxx", opFlagsNone, generateHuC6280ImZP },
  { "tst", "10010011xxxxxxxxxxxxxxxxxxxxxxxx", opFlagsNone,
      generateHuC6280ImAbs },
  { "tst", "10100011xxxxxxxxxxxxxxxx", opFlagsNone, generateHuC6280ImZPX },
  { "tst", "10110011xxxxxxxxxxxxxxxxxxxxxxxx", opFlagsNone,
      generateHuC6280ImAbsX },
  { "tdd", "11000011xxxxxxxxxxxxxxxxxxxxxxxx"
           "xxxxxxxxxxxxxxxxxxxxxxxx", opFlagsNone, generateHuC6280Blk },
  { "tin", "11010011xxxxxxxxxxxxxxxxxxxxxxxx"
           "xxxxxxxxxxxxxxxxxxxxxxxx", opFlagsNone, generateHuC6280Blk },
  { "tia", "11100011xxxxxxxxxxxxxxxxxxxxxxxx"
           "xxxxxxxxxxxxxxxxxxxxxxxx", opFlagsNone, generateHuC6280Blk },
  { "tai", "11110011xxxxxxxxxxxxxxxxxxxxxxxx"
           "xxxxxxxxxxxxxxxxxxxxxxxx", opFlagsNone, generateHuC6280Blk },
  { "bsr", "01000100xxxxxxxx", opFlagsNone, generate6502Relative },
  { "csl", "01010100", opFlagsNone, generate6502Implied },
  { "csh", "11010100", opFlagsNone, generate6502Implied },
  { "set", "11110100", opFlagsNone, generate6502Implied },
};

struct OpArg {
  OpArg()
    : isWildcardable(false) { }
  
  std::vector<unsigned char> rawContent;
  std::string formattedContent;
  bool isWildcardable;
};

struct OpArgs {
  std::vector<OpArg> args;
};

void readRawArgContent(TStream& src, OpArg& dst, int size) {
  for (int i = 0; i < size; i++) dst.rawContent.push_back(src.get());
}

void readOpArgAddrByte(TStream& src, OpArgs& dst) {
  OpArg arg;
  readRawArgContent(src, arg, 1);
  src.seekoff(-1);
  arg.formattedContent = as1bHexPrefix(src.readu8());
  arg.isWildcardable = true;
  
  dst.args.push_back(arg);
}

void readOpArgAddrWord(TStream& src, OpArgs& dst) {
  OpArg arg;
  readRawArgContent(src, arg, 2);
  src.seekoff(-2);
  arg.formattedContent = as2bHexPrefix(src.readu16le());
  arg.isWildcardable = true;
  
  dst.args.push_back(arg);
}

void readOpArgLiteralByte(TStream& src, OpArgs& dst) {
  OpArg arg;
  readRawArgContent(src, arg, 1);
  src.seekoff(-1);
  arg.formattedContent = as1bHexPrefix(src.readu8());
  arg.isWildcardable = false;
  
  dst.args.push_back(arg);
}

void readOpArgLiteralWord(TStream& src, OpArgs& dst) {
  OpArg arg;
  readRawArgContent(src, arg, 2);
  src.seekoff(-2);
  arg.formattedContent = as2bHexPrefix(src.readu16le());
  arg.isWildcardable = false;
  
  dst.args.push_back(arg);
}

OpArgs readOpArgs(TStream& src, const OpInfo& op) {
  OpArgs result;
  
  switch (op.mode) {
  case generate6502Abs:
    readOpArgAddrWord(src, result);
    break;
  case generate6502AbsX:
    readOpArgAddrWord(src, result);
    result.args.back().formattedContent += ",X";
    break;
  case generate6502AbsY:
    readOpArgAddrWord(src, result);
    result.args.back().formattedContent += ",Y";
    break;
  case generate6502A:
    break;
  case generate6502Immed:
    // note that we have no idea whether the immediate might be part of an
    // address, so user must take care of wildcarding those manually
    readOpArgLiteralByte(src, result);
    result.args.back().formattedContent
      = std::string("#") + result.args.back().formattedContent;
    break;
  case generate6502Implied:
    break;
  case generate6502IndX:
    readOpArgAddrByte(src, result);
    result.args.back().formattedContent
      = std::string("(") + result.args.back().formattedContent + ",X)";
    break;
  case generate6502Indirect:
    readOpArgAddrWord(src, result);
    result.args.back().formattedContent
      = std::string("(") + result.args.back().formattedContent + ")";
    break;
  case generate6502IndY:
    readOpArgAddrByte(src, result);
    result.args.back().formattedContent
      = std::string("(") + result.args.back().formattedContent + "),Y";
    break;
  case generate6502Relative:
    // we assume relative distances should be unchanged, so these are not
    // wildcardable
    readOpArgLiteralByte(src, result);
    result.args.back().formattedContent
      = std::string("[+") + result.args.back().formattedContent + "]";
    break;
  case generate6502ZP:
    readOpArgAddrByte(src, result);
    break;
  case generate6502ZPX:
    readOpArgAddrByte(src, result);
    result.args.back().formattedContent
      = std::string("") + result.args.back().formattedContent + ",X";
    break;
  case generate6502ZPY:
    readOpArgAddrByte(src, result);
    result.args.back().formattedContent
      = std::string("") + result.args.back().formattedContent + ",Y";
    break;
  //===================
  // 65C02
  //===================
  case generate65C02AbsIndX:
    readOpArgAddrWord(src, result);
    result.args.back().formattedContent
      = std::string("(") + result.args.back().formattedContent + ",X)";
    break;
  case generate65C02ZPInd:
    readOpArgAddrByte(src, result);
    result.args.back().formattedContent
      = std::string("") + result.args.back().formattedContent + ",X";
    break;
  case generate65C02ZPRel:
    readOpArgAddrByte(src, result);
//    result.args.back().formattedContent
//      = std::string("(") + result.args.back().formattedContent + ")";
    readOpArgLiteralByte(src, result);
    break;
  //===================
  // HuC6280
  //===================
  case generateHuC6280AbsIndX:
    break;
  case generateHuC6280ZPRel:
    break;
  case generateHuC6280Blk:
    readOpArgAddrWord(src, result);
    readOpArgAddrWord(src, result);
    readOpArgLiteralWord(src, result);
    break;
  case generateHuC6280ImAbs:
    readOpArgLiteralByte(src, result);
    result.args.back().formattedContent
      = std::string("#") + result.args.back().formattedContent + "";
    readOpArgAddrWord(src, result);
    break;
  case generateHuC6280ImAbsX:
    readOpArgLiteralByte(src, result);
    result.args.back().formattedContent
      = std::string("#") + result.args.back().formattedContent + "";
    readOpArgAddrWord(src, result);
    result.args.back().formattedContent
      = std::string("") + result.args.back().formattedContent + ",X";
    break;
  case generateHuC6280ImZP:
    readOpArgLiteralByte(src, result);
    result.args.back().formattedContent
      = std::string("#") + result.args.back().formattedContent + "";
    readOpArgAddrByte(src, result);
    break;
  case generateHuC6280ImZPX:
    readOpArgLiteralByte(src, result);
    result.args.back().formattedContent
      = std::string("#") + result.args.back().formattedContent + "";
    readOpArgAddrByte(src, result);
    result.args.back().formattedContent
      = std::string("") + result.args.back().formattedContent + ",X";
    break;
  default:
    throw TGenericException(T_SRCANDLINE,
                            "readOpArgs()",
                            "unhandled op mode");
    break;
  }
  
  return result;
}

OpMatchResult tryMatchOp(TStream& src, const OpInfo& op) {
  // this is all hilariously inefficient, but given the very limited use this
  // utility will be getting, it's really not a big deal
  
  OpMatchResult result;
  result.matched = false;
  
  int initialPos = src.tell();
  
  int pos = 0;
  int currentByte = 0;
  int mask = 0;
  while (true) {
    if (op.recString[pos] == 0x00) {
      result.size = ((pos + 7) / 8);
      result.matched = true;
      result.matchedOp = &op;
      return result;
    }
    
    if ((pos % 8) == 0) {
      if (src.eof()) break;
      currentByte = src.readu8();
      mask = 0x80;
    }
    
    // if next bit is literal, fail if it doesn't match input
    bool isSet = ((currentByte & mask) != 0);
    if ((op.recString[pos] == '0') && isSet) break;
    else if ((op.recString[pos] == '1') && !isSet) break;
    // otherwise, ignore it
    
    mask >>= 1;
    ++pos;
  }
  
  src.seek(initialPos);
  return result;
}

OpMatchResult tryMatchNextOp(TStream& src) {
  OpMatchResult result;
  for (int i = 0; i < sizeof(opcodes) / sizeof(OpInfo); i++) {
    result = tryMatchOp(src, opcodes[i]);
    if (result.matched) return result;
  }
  
  return result;
}

int main(int argc, char* argv[]) {
  if (argc < 2) {
    std::cout << "Search string generator (PC-Engine)" << std::endl;
    std::cout << "Usage: " << argv[0] << " <infile> [args]" << std::endl;
    std::cout << "Arguments:" << std::endl;
    std::cout << "  -s    Set starting position of code" << std::endl;
    std::cout << "  -f    Set end position of code" << std::endl;
    std::cout << "Input file should be raw HuC6280 code."
      << std::endl;
    return 0;
  }
  
  std::string inFileName(argv[1]);
  
  int codeStartPos = 0;
  int codeEndPos = -1;
  
  TOpt::readNumericOpt(argc, argv, "-s", &codeStartPos);
  TOpt::readNumericOpt(argc, argv, "-f", &codeEndPos);
  
  TBufStream ifs;
  {
    TBufStream rawIfs;
    rawIfs.open(inFileName.c_str());
    rawIfs.seek(codeStartPos);
    if (codeEndPos == -1) codeEndPos = rawIfs.size();
    
    while (rawIfs.tell() < codeEndPos) {
      ifs.put(rawIfs.get());
    }
  }
  
  ifs.seek(0);
  while (!ifs.eof()) {
    int startPos = ifs.tell();
    
    OpMatchResult matchResult = tryMatchNextOp(ifs);
    if (!matchResult.matched) {
      // treat as 1b literal?
      // TODO
      std::cerr << "Invalid code at " << codeStartPos + ifs.tell() << std::endl;
//      std::cerr << (int)(unsigned char)ifs.peek() << std::endl;
      return 1;
    }
    
    int endPos = ifs.tell();
    ifs.seek(startPos);
    int opcode = ifs.readu8();
    
    OpArgs args = readOpArgs(ifs, *(matchResult.matchedOp));
    
    // generate search string
    {
      std::ostringstream oss;
      oss << as1bHex(opcode);
      if (args.args.size() > 0) {
        for (int i = 0; i < args.args.size(); i++) {
          for (const auto& item: args.args[i].rawContent) {
            oss << " ";
            if (args.args[i].isWildcardable)
              oss << "* ";
            else
              oss << as1bHex((int)item);
          }
        }
      }
      
      while (oss.str().size() < 8) oss << " ";
      oss << " \" ";
      
//      std::cout << "\" " << oss.str() << " \"" << std::endl;
      std::cout << "    \" " << oss.str();
    }
    
    // print disassembly + raw content as comment
    {
      std::ostringstream oss;
      oss << "// ";
        oss << matchResult.matchedOp->name;
        if (args.args.size() > 0) {
          oss << " ";
          for (int i = 0; i < args.args.size(); i++) {
            if (i != 0) oss << ",";
            oss << args.args[i].formattedContent;
          }
        }
        while (oss.str().size() < 15) oss << " ";
        oss << " ; ";
        oss << as1bHex(opcode);
        if (args.args.size() > 0) {
          for (int i = 0; i < args.args.size(); i++) {
            for (const auto& item: args.args[i].rawContent) {
              oss << " ";
              oss << as1bHex((int)item);
            }
          }
        }
        oss << "";
      
      std::cout << oss.str() << std::endl;
    }
    
    ifs.seek(endPos);
  }
  
  return 0;
}

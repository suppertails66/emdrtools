#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TParse.h"
#include "emdr/EmdrMapBlock.h"
#include "exception/TGenericException.h"
#include <string>
#include <map>
#include <iostream>
#include <fstream>
#include <sstream>

using namespace std;
using namespace BlackT;
using namespace Pce;

const static int sectorSize = 0x800;
const static int blockSizeInBytes = sectorSize * 0x80;

std::string asHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  return str;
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

std::string getNumStr(int num) {
  std::string str = TStringConversion::intToString(num);
  while (str.size() < 2) str = string("0") + str;
  return str;
}

std::string getHexByteNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 2) str = string("0") + str;
  return string("$") + str;
}

std::string getHexWordNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  return string("$") + str;
}



int getParam(TBufStream& ifs, int target) {
  int pushVal = ifs.readu8();
  if ((pushVal & 0xF0) != 0xC0) {
    throw TGenericException(T_SRCANDLINE,
                            "getParam()",
                            std::string("bad param at ")
                            + TStringConversion::intToString(ifs.tell() - 1));
  }
  
  if ((pushVal & 0x0F) == 0x0E) {
    pushVal = ifs.readu8();
  }
  else if ((pushVal & 0x0F) == 0x0F) {
    throw TGenericException(T_SRCANDLINE,
                            "getParam()",
                            std::string("word push at ")
                            + TStringConversion::intToString(ifs.tell() - 1));
  }
  else {
    pushVal = pushVal & 0x0F;
  }
  
  if (ifs.readu8() != 0xD5) {
    throw TGenericException(T_SRCANDLINE,
                            "getParam()",
                            std::string("unexpected non-top at ")
                            + TStringConversion::intToString(ifs.tell() - 1));
  }
  
  int cmd = ifs.readu8();
  if (cmd != target) {
    throw TGenericException(T_SRCANDLINE,
                            "getParam()",
                            std::string("unexpected target at ")
                            + TStringConversion::intToString(ifs.tell() - 1)
                            + ": expected "
                            + TStringConversion::intToString(target,
                                TStringConversion::baseHex)
                            + ", got "
                            + TStringConversion::intToString(cmd,
                                TStringConversion::baseHex));
  }
  
  if (ifs.readu8() != 0xE0) {
    throw TGenericException(T_SRCANDLINE,
                            "getParam()",
                            std::string("unexpected non-pop at ")
                            + TStringConversion::intToString(ifs.tell() - 1));
  }
  
  return pushVal;
}

int main(int argc, char* argv[]) {
  if (argc < 3) {
    std::cout << "Emerald Dragon (PCE) script window generation sequence dumper"
      << std::endl;
    std::cout << "Usage: " << argv[0]
      << " <mapcode> <offset>"
      << std::endl;
    return 0;
  }
  
  std::string mapName = std::string("map") + std::string(argv[1]);
  int offset = TStringConversion::stringToInt(std::string(argv[2]));
  
  TBufStream ifs;
  ifs.open((std::string("maps/") + mapName + "/indexAndScripts.bin").c_str());
  
  ifs.seek(offset);
  
  int xPos = getParam(ifs, 0x17);
  int yPos = getParam(ifs, 0x18);
  int width = getParam(ifs, 0x19);
  int height = getParam(ifs, 0x1A);
  
  std::cout << "overwriteWindowSizeSetup "
    << as2bHexPrefix(offset)
    << ", "
    << as2bHexPrefix(ifs.tell())
    << ", " << xPos
    << ", " << yPos
    << ", " << width
    << ", " << height
    << std::endl;
  std::cout << "overwriteWindowSizeSetup_xCenter "
    << as2bHexPrefix(offset)
    << ", "
    << as2bHexPrefix(ifs.tell())
    << ", STRINGNAME_staticWidth"
    << ", " << yPos
    << ", " << height
    << std::endl;
  
  return 0;
}

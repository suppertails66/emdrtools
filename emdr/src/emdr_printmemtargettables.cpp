#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TGraphic.h"
#include "util/TStringConversion.h"
#include "util/TPngConversion.h"
#include "util/TCsv.h"
#include "util/TSoundFile.h"
#include <string>
#include <iostream>
#include <iomanip>
#include <ctime>

using namespace std;
using namespace BlackT;
//using namespace Pce;

std::string as1bHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return str;
}

std::string as2bHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  while (str.size() < 4) str = std::string("0") + str;
  return str;
}

std::string as1bHexPrefix(int value) {
  return std::string("$") + as1bHex(value);
}

std::string as2bHexPrefix(int value) {
  return std::string("$") + as2bHex(value);
}

/*std::string getNumStr(int num) {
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
}*/

int main(int argc, char* argv[]) {
  TBufStream ifs;
  ifs.open("base/game_82_bank6E.bin");
  
  std::cout << "Byte targets: " << std::endl;
  for (int i = 0; i < 0x73; i++) {
    ifs.seek(0x740 + i);
    int lo = ifs.readu8();
    ifs.seek(0x7B3 + i);
    int hi = ifs.readu8();
    int target = (hi << 8) | lo;
    std::cout << "  " << as1bHex(i) << ": "
      << as2bHexPrefix(target)
      << std::endl;
  }
  
  std::cout << std::endl;
  std::cout << "Word targets: " << std::endl;
  for (int i = 0; i < 0x31; i++) {
    ifs.seek(0x826 + i);
    int lo = ifs.readu8();
    ifs.seek(0x857 + i);
    int hi = ifs.readu8();
    int target = (hi << 8) | lo;
    std::cout << "  " << as1bHex(i) << ": "
      << as2bHexPrefix(target)
      << std::endl;
  }
  
  return 0;
}

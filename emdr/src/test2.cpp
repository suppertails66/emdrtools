#include "pce/PcePalette.h"
#include "emdr/RuxCmp.h"
#include "emdr/RuxCmpOld.h"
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
using namespace Pce;

std::string getNumStr(int num) {
  std::string str = TStringConversion::intToString(num);
  while (str.size() < 2) str = string("0") + str;
  return str;
}

std::string getHexByteNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 2) str = string("0") + str;
  return str;
}

int main(int argc, char* argv[]) {
  // valid maps are 0x02-0x1D and 0x50-0x53
  for (int i = 2; ; ) {
    std::string mapNumStr = getHexByteNumStr(i);
    std::cout << "importbank \"map" << mapNumStr << "_script\""
      << " \"out/maps/map" << mapNumStr << "/indexAndScripts.bin\""
      << " \"out/maps/map" << mapNumStr << "/indexAndScripts.bin\""
      << " 0x0 0x0 0x0" << std::endl;
    
    if (i == 0x1D) i = 0x50;
    else if (i == 0x53) break;
    else ++i;
  }
  
  return 0;
}

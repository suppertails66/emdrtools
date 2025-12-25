#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TSort.h"
#include "exception/TException.h"
#include "exception/TGenericException.h"
#include <algorithm>
#include <vector>
#include <string>
#include <map>
#include <iostream>
#include <fstream>
#include <sstream>
#include <iomanip>
#include <cmath>

using namespace std;
using namespace BlackT;

typedef std::map<unsigned long int, std::vector<int> > AddrToOpMap;
AddrToOpMap textscrAddrToOpMap;

string as3bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 3) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as2bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 2) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as2bHexPrefix(int num) {
  return "$" + as2bHex(num) + "";
}

/*const int tableBase = (0xC000) + (0x7D40 - 0x6000);
const int numOps = 0x20 - 0;
std::string inFileName("base/game_82.bin");
std::string labelBase("textPrepStep");*/
/*std::string inFileName("base/game_82.bin");
std::string labelBase("textPrint");
const int tableBase = (0x12000) + (0x607E - 0x6000);
const int numOps = 0x20 - 0;*/
/* std::string inFileName("base/game_82.bin");
std::string labelBase("gameScript-0x00");
const int tableBase = (0xC000) + (0x6894 - 0x6000);
const int numOps = 0x75 - 0;*/
/*std::string inFileName("base/game_82.bin");
std::string labelBase("gameScript");
const int tableBase = (0xC000) + (0x6173 - 0x6000);
const int numOps = 0x10 - 0;
const int displayedOpOffset = 0xA0;*/
/*std::string inFileName("base/game_82.bin");
std::string labelBase("gameScript");
const int tableBase = (0xC000) + (0x6196 - 0x6000);
const int numOps = 0xC - 0;
const int displayedOpOffset = 0xB0;*/
/*std::string inFileName("base/game_82.bin");
std::string labelBase("gameScript");
const int tableBase = (0xC000) + (0x61B1 - 0x6000);
const int numOps = 0x10 - 0;
const int displayedOpOffset = 0xD0;*/
std::string inFileName("base/game_82.bin");
std::string labelBase("gameScript");
const int tableBase = (0xC000) + (0x61D4 - 0x6000);
const int numOps = 0x12 - 0;
const int displayedOpOffset = 0xE0;

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "Textscript disassembly comment label adder" << endl;
    cout << "Usage: " << argv[0] << " [dis_infile] [dis_outfile]" << endl;
    
    return 0;
  }
  
  std::ifstream fileifs(argv[1]);
  std::ofstream fileofs(argv[2]);
  
  {
    TBufStream ifs;
    ifs.open(inFileName.c_str());
    for (int i = 0; i < numOps; i++) {
/*      ifs.seek(tableBase + i);
      int lo = ifs.readu8();
      ifs.seek(tableBase + numOps + i);
      int hi = ifs.readu8();
      
      int value = lo | (hi << 8);
      cerr << hex << value << endl; */
      
/*      ifs.seek(tableBase + i);
      unsigned int lo = ifs.readu8();
      ifs.seek(tableBase + numOps + i);
      unsigned int hi = ifs.readu8();
      unsigned int value = (hi << 8) | lo;*/
      
      ifs.seek(tableBase + (i * 2));
      unsigned int value = ifs.readu16le();
      
      cerr << hex << value << endl;
      
      textscrAddrToOpMap[value].push_back(i);
//      cout << TStringConversion::intToString(value, TStringConversion::baseHex)
//        << endl;
    }
  }
  
  while (fileifs.good()) {
    fileifs.get();
    if (!fileifs.good()) break;
    fileifs.unget();
    
    std::string line;
    std::getline(fileifs, line);
    
    std::istringstream ifs;
    ifs.str(line);
    
    std::string start;
    ifs >> start;
    
    // comments
    if ((start.size() == 0)
        || ((start.size() > 0) && (start[0] == ';'))) {
      fileofs << line << endl;
      continue;
    }
//    TBufStream ifs;
//    ifs.writeString(line);
    
    std::string numstr = string("0x") + start;
    unsigned long int addr = TStringConversion::stringToInt(numstr);
    
//    cout << hex << addr << endl;
//    char c; cin >> c;
    
    AddrToOpMap::iterator findIt = textscrAddrToOpMap.find(addr);
    if (findIt != textscrAddrToOpMap.end()) {
      fileofs << endl;
      for (unsigned int i = 0; i < findIt->second.size(); i++) {
        int opNum = findIt->second[i];
        
//        fileofs << "; script op " << as2bHex(opNum) << endl;
        fileofs << "; " << labelBase << " op 0x" << as2bHex(opNum + displayedOpOffset) << endl;
        
      }
      
      fileofs << endl;
      fileofs << line << endl;
      
//      int opNum = findIt->second;
      
//      fileofs << endl << "; script op " << as2bHex(opNum) << endl << endl;
//      fileofs << line << endl;
    }
    else {
      fileofs << line << endl;
    }
  }
  
  return 0;
}

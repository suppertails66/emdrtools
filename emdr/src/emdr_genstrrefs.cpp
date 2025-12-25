#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TParse.h"
#include <string>
#include <iostream>
#include <iomanip>
#include <ctime>

using namespace std;
using namespace BlackT;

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

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "Usage: " << argv[0] << " <infile> <namewidth>" << endl;
    return 0;
  }
  
  TBufStream ifs;
  ifs.open(argv[1]);
  
  int nameWidth = TStringConversion::stringToInt(string(argv[2]));
  
  while (!ifs.eof()) {
    std::string line;
    ifs.getLine(line);
    if (line.empty()) continue;
    
    {
      TBufStream ifs;
      ifs.writeString(line);
      ifs.seek(0 + nameWidth);
      std::string bankStr;
      for (int i = 0; i < 2; i++) bankStr += ifs.get();
      
      ifs.seekoff(7);
      std::string ptrStr;
      for (int i = 0; i < 4; i++) ptrStr += ifs.get();
      
      std::cout << "blockStringMap.addCallRef(0x" << bankStr
        << ", 0x" << ptrStr << ");" << std::endl;
    }
  }
  
  return 0;
}

#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TBufStream.h"
#include "util/TFileManip.h"
#include "util/TStringConversion.h"
#include "util/TOpt.h"
#include "util/TArray.h"
#include <iostream>
#include <string>
#include <map>

using namespace std;
using namespace BlackT;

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

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "Data -> named word ASM define generator" << endl;
    cout << "Usage: " << argv[0] << " <infile> <namebase>" << endl;
    
    return 0;
  }
  
  char* infile = argv[1];
  std::string nameBase(argv[2]);
  
  TBufStream ifs;
  ifs.open(infile);
  
  int num = 0;
  while (!ifs.eof()) {
    std::string name = nameBase + "_"
      + TStringConversion::intToString(num * 2,
          TStringConversion::baseHex).substr(2, std::string::npos);
    
    int next = ifs.readu16le();
    std::cout << ".define " << name << " " << as1bHexPrefix(next) << std::endl;
    
    ++num;
  }
  
  return 0;
}

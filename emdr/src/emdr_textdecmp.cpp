#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TParse.h"
#include "emdr/EmdrCmp.h"
#include <string>
#include <map>
#include <iostream>
#include <fstream>
#include <sstream>

using namespace std;
using namespace BlackT;
using namespace Pce;

int main(int argc, char* argv[]) {
  if (argc < 5) {
    std::cout << "Emerald Dragon (PCE) text decompression tool" << std::endl;
    std::cout << "Usage: " << argv[0]
      << " <infile> <outfile> <offset> <endpos>"
      << std::endl;
    return 0;
  }
  
  std::string inFileName(argv[1]);
  std::string outFileName(argv[2]);
  int offset = TStringConversion::stringToInt(std::string(argv[3]));
  int endPos = TStringConversion::stringToInt(std::string(argv[4]));
  
  TBufStream ifs;
  ifs.open(inFileName.c_str());
  ifs.seek(offset);
  
  TBufStream ofs;
  EmdrCmp::decmpText(ifs, ofs, endPos - offset);
  
  ofs.save(outFileName.c_str());
  
  return 0;
}

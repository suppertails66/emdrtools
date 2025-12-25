#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TParse.h"
#include "emdr/EmdrCmp.h"
#include "emdr/EmdrCmpBetter.h"
#include "emdr/EmdrCmpBetterAlt.h"
#include "emdr/EmdrCmpBetterAlt2.h"
#include <string>
#include <map>
#include <iostream>
#include <fstream>
#include <sstream>

using namespace std;
using namespace BlackT;
using namespace Pce;

int main(int argc, char* argv[]) {
  if (argc < 3) {
    std::cout << "Emerald Dragon (PCE) text compression tool" << std::endl;
    std::cout << "Usage: " << argv[0]
      << " <infile> <outfile>"
      << std::endl;
    return 0;
  }
  
  std::string inFileName(argv[1]);
  std::string outFileName(argv[2]);
  
  TBufStream ifs;
  ifs.open(inFileName.c_str());
  
  TBufStream ofs;
//  EmdrCmp::cmpText(ifs, ofs);
  EmdrCmpBetter::cmpText(ifs, ofs);
  
  ofs.save(outFileName.c_str());
  
/*  ifs.seek(0);
  TBufStream ofs2;
  EmdrCmpBetterAlt2::cmpText(ifs, ofs2);
  
  std::cout << "orig: " << std::hex << ofs.size() << std::endl;
  std::cout << "new:  " << std::hex << ofs2.size() << std::endl;
  
  ofs2.save(outFileName.c_str());*/
  
  return 0;
}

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

std::string getHexWordNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  return string("$") + str;
}

int main(int argc, char* argv[]) {
  RuxCmp::ByteMap byteMap;
  
//  std::cerr << sizeof(RuxCmp::ByteMapNode) << std::endl;
//  return 0;
  
  TBufStream ifs;
//  ifs.open("test3.bin");
  ifs.open("test_rsrc15_rev0.bin");
  
/*  while (!ifs.eof()) {
    int pos = ifs.tell();
    char next = ifs.get();
    byteMap.addByte(next, pos);
  }*/
  
/*  for (int i = 0; i < 0x100; i++) {
    int pos = ifs.tell();
    char next = ifs.get();
    byteMap.addByte(next, pos);
  }*/
  
/*//  for (int i = 0; i < 10; i++) {
//    ifs.seek(0x7B60);
//    ifs.seek(0x32B9C);
//    ifs.seek(0x32F80);
//    ifs.seek(0x32B98);
//    ifs.seek(0x3086C);
    ifs.seek(0x10F4);
    RuxCmp::ByteMap::MatchResult result = byteMap.getBestMatchingSeqPos(ifs);
    std::cout << "result: " << std::hex << result.pos << " " << std::hex << result.len << std::endl;
//  }*/
  
  double t = clock();
  
  TBufStream ofs;
  RuxCmp::cmpRux(ifs, ofs);
  
  t = clock() - t;
  
//  TBufStream ofs;
//  RuxCmpOld::cmpRux(ifs, ofs);
  
//  ifs.seek(0);
//  TBufStream ofs3;
//  RuxCmpOld::cmpRux(ifs, ofs3);

  // orig algorithm yields 176733.
  // with positions as sets, 176817.
  // what's the issue?
  
  TBufStream ofs2;
  ofs.seek(0);
  RuxCmp::decmpRux(ofs, ofs2);
  
  ifs.seek(0);
  ofs2.seek(0);
  if (ifs.size() != ofs2.size()) {
    std::cerr << "produced bad file (size mismatch)" << std::endl;
  }
  while (!ifs.eof()) {
    if (ifs.get() != ofs2.get()) {
      std::cerr << "produced bad file (content mismatch)" << std::endl;
      break;
    }
  }
  
//  ofs3.save("test_cmp_old.bin");
  ofs.save("test_cmp_new.bin");
  
  double resultTime = t / (double)CLOCKS_PER_SEC;
  std::cout << "time: " << resultTime << std::endl;
  std::cout << "size: " << ofs.tell() << std::endl;
  
  return 0;
}

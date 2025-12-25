#include "emdr/EmdrScriptReader.h"
#include "emdr/EmdrMsgConsts.h"
#include "emdr/EmdrMapBlock.h"
#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TGraphic.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TPngConversion.h"
#include "util/TFreeSpace.h"
#include "util/TBitmapFont.h"
#include <cctype>
#include <string>
#include <vector>
#include <iostream>
#include <sstream>
#include <fstream>

using namespace std;
using namespace BlackT;
using namespace Pce;

const static int sectorSize = 0x800;
const static int blockSizeInBytes = sectorSize * 0x80;
const static int rsrcBankFillTolerance = 2;

int getBlockSectorNum(int blockNum) {
  return (blockNum * blockSizeInBytes) + 0x1000;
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

void patchMap(int mapNum, std::string mapFileDir, TBufStream& ofs) {
//  std::cout << "patching map " << as1bHex(mapNum) << std::endl;
  
  std::string mapId = std::string("map") + as1bHex(mapNum);
  std::string mapInputPath = mapFileDir + mapId + "/";
  
  std::cout << mapId << std::endl;
  
  EmdrMapBlock mapBlock;
  mapBlock.load(mapInputPath);
  
  ofs.seek(getBlockSectorNum(mapNum));
  int size = mapBlock.write(ofs);
  
  // update block size
  ofs.seek(0x1000 + mapNum);
  ofs.writeu8((size + (sectorSize - 1)) / sectorSize);
}

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "Emerald Dragon (PCE) disc patcher" << endl;
    cout << "Usage: " << argv[0] << " [infile] [outfile]"
      << endl;
    return 0;
  }
  
  string inFile(argv[1]);
  string outFile(argv[2]);
  
  TBufStream ofs;
  ofs.open(inFile.c_str());
  
  for (int i = 2; ; ) {
    patchMap(i, "out/maps/", ofs);
    
    if (i == 0x1D) i = 0x50;
    else if (i == 0x53) break;
    else ++i;
  }
  
  // update sizes of scene rsrc blocks
  auto sceneRsrcBlockIds = EmdrMsgConsts::getSceneRsrcBlockIds();
  for (auto id: sceneRsrcBlockIds) {
    int sectorNum = (id * 0x80) + 2;
    int basePos = sectorNum * sectorSize;
    int endPos = basePos + blockSizeInBytes;
    
    // HACK: we use the same heuristic end position detection as the metabanker
    // tool -- find the last non-FF byte, then allow two bytes of leeway for
    // having meaningful FF bytes at the end of the data.
    // long story short: put a dummy null after your data if you don't want
    // trouble.
    ofs.seek(endPos - 1);
    while (ofs.tell() >= basePos) {
      if ((int)(unsigned char)ofs.peek() != 0xFF) {
        ofs.get();
        break;
      }
      ofs.seekoff(-1);
    }
    if (ofs.tell() == basePos) ofs.seek(endPos - rsrcBankFillTolerance);
    int size = (ofs.tell() - basePos) + rsrcBankFillTolerance;
    if (size > blockSizeInBytes) size = blockSizeInBytes;
    
    int outputSize = (size + (sectorSize - 1)) / sectorSize;
    
//    if (id == 0x22) {
//      std::cerr << std::hex << basePos << " " << endPos << " " << ofs.tell() << " " << outputSize << std::endl;
//    }
    
    // update block size
    ofs.seek(0x1000 + id);
    int oldSize = ofs.readu8();
    ofs.seekoff(-1);
    
//    if (id == 0x26) {
//      std::cerr << size << " " << outputSize << " " << oldSize << std::endl;
//    }
    
    // size of 0x80 isn't valid; in this case, assume we simply haven't yet
    // updated the block with FF padding (instead of the original garbage)
    // and use the original size
    if (outputSize == 0x80) outputSize = oldSize;
    
    // correct for the case where we haven't actually put anything in the free
    // area
    if ((outputSize == oldSize + 1)
        && (size - (oldSize * sectorSize) == rsrcBankFillTolerance)) {
      outputSize = oldSize;
    }
    
    ofs.writeu8(outputSize);
  }
  
  // overwrite special alt-slot areas for subtitles in game module
  {
    TBufStream ifs;
    ifs.open("out/metabanks/game_bank6D_subarea.bin");
    
    std::cerr << "size: " << ifs.tell() << std::endl;
    
    ofs.seek(0x4B000 + (0x9A00 - 0x8000));
    while (!ifs.eof()) ofs.put(ifs.get());
  }
  
  ofs.save(outFile.c_str());
  
  return 0;
}

#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TParse.h"
#include "emdr/EmdrMapBlock.h"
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

std::string as1bHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return str;
}

int getBlockSectorNum(int blockNum) {
  return (blockNum * blockSizeInBytes) + 0x1000;
}

void dumpMap(TBufStream& iso, int blockNum, std::string prefix) {
  std::cout << "dumping map " << as1bHex(blockNum) << std::endl;
  
  // get block size from index
  iso.seek(0x1000 + blockNum);
  int targetBlockSizeInSectors = iso.readu8();
  
  // only occurs on map 0x4F, which i'm at this point certain isn't valid
  // and am only messing with out of curiosity
  if (targetBlockSizeInSectors == 0xFF) {
    std::cout << "  invalid block size, reducing to maximum" << std::endl;
    targetBlockSizeInSectors = 0x70;
  }
  
  iso.seek(getBlockSectorNum(blockNum));
//  TBufStream ifs;
//  ifs.writeFrom(iso, targetBlockSizeInSectors * sectorSize);
  EmdrMapBlock mapBlock;
  mapBlock.read(iso, targetBlockSizeInSectors);
  
  std::string outPrefix = prefix + "map" + as1bHex(blockNum) + "/";
  mapBlock.save(outPrefix);
}

int main(int argc, char* argv[]) {
  if (argc < 3) {
    std::cout << "Emerald Dragon (PCE) map block dumper tool" << std::endl;
    std::cout << "Usage: " << argv[0]
      << " <iso> <outprefix>"
      << std::endl;
    return 0;
  }
  
  std::string inFileName(argv[1]);
  std::string outPrefix(argv[2]);
  
  TBufStream iso;
  iso.open(inFileName.c_str());
  
/*  - disc blocks 02-1D, inclusive?
    - but block 4f looks like it has a map header.
      doesn't follow the same layout as other maps, though...
    - maps at 4F+ look like they might be old versions or duplicates of actual maps?
      but maybe they're just rarely-used variants or something.
      - 4F = ? can't get to load by hacking warp menu.
             only map i can find that has actual routines assigned to the jump table
             at the start of the map header.
             first two are just rts, but third one does something.
             appears to start by calling $3842, which is not a valid code location.
             maybe this is another leftover from ys or something?
      - 50 = unfinished version of the final "world map" area, with the big ocean
             dungeon simply a large discolored void?
             leaving and returning puts you on block 07 map instead.
             actually, maybe this is what happens if you return to this area after
             completing the dungeon?
      - 51 = final dungeon dupe?
      - 52 = carriage travel map?
      - 53 = ? can't get to load
      - maps seem to end there*/
  
//  dumpMap(iso, 0xA, outPrefix);
  
  for (int i = 2; i < 0x1E; i++) {
    dumpMap(iso, i, outPrefix);
  }
  
//  for (int i = 0x4F; i < 0x54; i++) {
  for (int i = 0x50; i < 0x54; i++) {
    dumpMap(iso, i, outPrefix);
  }
  
  return 0;
}

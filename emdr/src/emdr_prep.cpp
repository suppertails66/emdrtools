#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TParse.h"
#include <string>
#include <map>
#include <iostream>
#include <fstream>
#include <sstream>

using namespace std;
using namespace BlackT;

const static int sectorSize = 0x800;

void dumpSegment(TBufStream& ifs, int offset, int size, std::string dst) {
  ifs.seek(offset);
  TBufStream ofs;
  ofs.writeFrom(ifs, size);
  TFileManip::createDirectoryForFile(dst);
  ofs.save(dst.c_str());
}

void dumpSectorSegment(TBufStream& ifs, int sectorNum, int numSectors, std::string dst) {
  dumpSegment(ifs, sectorNum * sectorSize, numSectors * sectorSize, dst);
}

int main(int argc, char* argv[]) {
  if (argc < 1) {
    std::cout << "Emerald Dragon (PCE) build prep tool" << std::endl;
    std::cout << "Usage: " << argv[0]
//      << " <mode> <scriptfile> <metabankfile> [args]"
      << std::endl;
    return 0;
  }
  
  TBufStream ifs;
  ifs.open("emdr_02.iso");
  
  dumpSectorSegment(ifs, 2, 0x03, "base/boot_2.bin");
  
  return 0;
}

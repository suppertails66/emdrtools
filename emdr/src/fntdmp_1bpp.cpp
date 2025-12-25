#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TBufStream.h"
#include "util/TFileManip.h"
#include "util/TStringConversion.h"
#include "util/TGraphic.h"
#include "util/TPngConversion.h"
#include "util/TOpt.h"
#include "util/TArray.h"
#include "util/TByte.h"
#include "util/TFileManip.h"
#include <iostream>
#include <string>

using namespace std;
using namespace BlackT;
//using namespace Pce;

int patternsPerRow = 16;

int fontPatternW = 16;
int fontPatternH = 16;

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "1bpp raw font dumper" << endl;
    cout << "Usage: " << argv[0] << " <infile> <outfile> [options]" << endl;
    
    cout << "Options: " << endl;
    cout << "  -s   " << "Set starting offset" << endl;
    cout << "  -r   " << "Set patterns per row" << endl;
    cout << "  -n   " << "Set number of patterns" << endl;
    cout << "  -w   " << "Set pattern width" << endl;
    cout << "  -h   " << "Set pattern height" << endl;
//    cout << "  -p   " << "Set palette line" << endl;
    
    return 0;
  }
  
  char* infile = argv[1];
  char* outfile = argv[2];
  
  int startOffset = 0;
  TOpt::readNumericOpt(argc, argv, "-s", &startOffset);
  
//  TOpt::readNumericOpt(argc, argv, "-r", &patternsPerRow);
  
/*  PcePaletteLine palLine;
  bool hasPalLine = false;
  char* palOpt = TOpt::getOpt(argc, argv, "-p");
  if (palOpt != NULL) {
    TBufStream ifs;
    ifs.open(palOpt);
    palLine.read(ifs);
    
    hasPalLine = true;
  } */
  
  int numPatterns = -1;
  TOpt::readNumericOpt(argc, argv, "-n", &numPatterns);
  
  TOpt::readNumericOpt(argc, argv, "-w", &fontPatternW);
  TOpt::readNumericOpt(argc, argv, "-h", &fontPatternH);
  
//  TIfstream ifs(infile, ios_base::binary);
  TBufStream ifs;
  ifs.open(infile);
  ifs.seek(startOffset);
  
  if (numPatterns == -1) {
    numPatterns = (ifs.size() - startOffset)
      / (fontPatternW * fontPatternH / 8);
  }
  int outputW = patternsPerRow * fontPatternW;
  int outputH = (numPatterns / patternsPerRow) * fontPatternH;
  // deal with edge case
  if ((numPatterns % patternsPerRow) != 0) outputH += fontPatternH;
  
  TGraphic dst;
  dst.resize(outputW, outputH);
  dst.clearTransparent();
  
//  int pos = startOffset;
  int x = 0;
  int y = 0;
  for (int i = 0; i < numPatterns; i++) {
//    PcePattern pattern;
//    pattern.read(ifs);
    
    for (int j = 0; j < fontPatternH; j++) {
      int row;
      int mask;
      if (fontPatternW > 8) {
        row = ifs.readu16be();
        mask = 0x8000;
      }
      else {
        row = ifs.readu8();
        mask = 0x80;
      }
      
      for (int k = 0; k < fontPatternW; k++) {
        if ((row & mask) != 0) {
          dst.setPixel(x + k, y + j, TColor(255, 255, 255));
        }
        row <<= 1;
      }
    }
    
//    pattern.toGraphic(dst, x, y, NULL, true);
    
    x += fontPatternW;
    if (((x / fontPatternW) % patternsPerRow) == 0) {
      x = 0;
      y += fontPatternH;
    }
  }
  
  TPngConversion::graphicToRGBAPng(string(outfile), dst);
  
  return 0;
}

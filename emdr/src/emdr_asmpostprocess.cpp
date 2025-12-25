#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TStringSearch.h"
#include "util/TParse.h"
#include "emdr/EmdrMsgConsts.h"
#include "exception/TGenericException.h"
#include <unordered_map>
#include <cctype>
#include <string>
#include <vector>
#include <iostream>
#include <sstream>
#include <fstream>

using namespace std;
using namespace BlackT;
using namespace Pce;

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

string asHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  return str;
}

struct LabelEntry {
  std::string name;
  int bank;
  int orga;
};

void assertSceneBlockSizes(const std::map<std::string,LabelEntry>& labels,
    std::string sceneName) {
  int areaStartPos = labels.at(sceneName + ".defaultSubtitleScriptPtr").orga;
  // HACK
//  int maxSize = 0xFFF0 - areaStartPos;
  int maxSize = 0xFE00 - areaStartPos;
  
  // ending scenes can use FE00-FFF0 because they don't need to preserve
  // the active save file's data
  if ((sceneName.compare("scene_2202") == 0)
      || (sceneName.compare("scene_2382") == 0)) {
    maxSize = 0xFFF0 - areaStartPos;
  }
  
  int id = 2;
  while (true) {
    std::string checkName = sceneName + ".subtitleScript_part"
      + TStringConversion::intToString(id)
      + "_start";
    
    if (labels.find(checkName) == labels.end()) break;
    
    int startPos = labels.at(checkName).orga;
    int endPos = labels.at(sceneName + ".subtitleScript_part"
      + TStringConversion::intToString(id)
      + "_end").orga;
    
    int size = endPos - startPos;
    
    // HACK
    if (size > maxSize) {
      throw TGenericException(T_SRCANDLINE,
                              "assertSceneBlockSizes()",
                              std::string("")
                              + sceneName
                              + ": script block at "
                              + checkName
                              + " is too large"
                              + " (max "
                              + TStringConversion::intToString(maxSize)
                              + ", actual "
                              + TStringConversion::intToString(size)
                              + ")");
    }
    
    std::cout << checkName << " OK: "
      << TStringConversion::intToString(size)
      << "/"
      << TStringConversion::intToString(maxSize)
      << " bytes"
      << std::endl;
    
    ++id;
  }
}

int main(int argc, char* argv[]) {
  if (argc < 1) {
    cout << "Emerald Dragon (PCE) assembly postprocessor" << endl;
    cout << "Usage: " << argv[0] << ""
      << endl;
    return 0;
  }
  
  std::map<std::string,LabelEntry> labels;
  {
    TBufStream ifs;
    ifs.open("asm/metabanks.sym");
    while (!ifs.eof()) {
      std::string line;
      ifs.getLine(line);
      if (line.compare("[labels]") == 0) break;
    }
    
    while (!ifs.eof()) {
      std::string line;
      ifs.getLine(line);
      if (line.empty()) continue;
      if (line[0] == '[') break;
      
      TBufStream lineIfs;
      lineIfs.writeString(line);
      lineIfs.seek(0);
      
      LabelEntry entry;
      
      std::string bank = "0x";
      while (!lineIfs.eof() && isxdigit(lineIfs.peek())) bank += lineIfs.get();
      entry.bank = TStringConversion::stringToInt(bank);
      
      TParse::matchChar(lineIfs, ':');
      
      std::string orga = "0x";
      while (!lineIfs.eof() && isxdigit(lineIfs.peek())) orga += lineIfs.get();
      entry.orga = TStringConversion::stringToInt(orga);
      
//      TParse::matchChar(lineIfs, ' ');
      lineIfs.get();
      
//      std::cerr << orga << " " << std::hex << entry.orga << std::endl;
      
      while (!lineIfs.eof()) entry.name += lineIfs.get();
      
      labels[entry.name] = entry;
    }
  }
  
  {
    TBufStream ifs;
    ifs.open("out/metabanks.bin");
    
    auto sceneBlockIds = EmdrMsgConsts::getSceneBlockIds();
    for (auto id: sceneBlockIds) {
      int sectorNum = (id * 0x80) + 2;
      std::string sectorNumStr = asHex(sectorNum);
      std::string sceneIdStr = std::string("scene_") + sectorNumStr;
      
      if (labels.find(sceneIdStr + "." + "extraCodeSection_start")
          == labels.end()) continue;
      
      LabelEntry& srcStart = labels.at(sceneIdStr + "."
        + "extraCodeSection_start");
      LabelEntry& srcEnd = labels.at(sceneIdStr + "."
        + "extraCodeSection_end");
      LabelEntry& dstStart = labels.at(sceneIdStr + "."
        + "extraCodeSection_copySrc");
//      LabelEntry& dstEnd = labels.at(sceneIdStr + "."
//        + "extraCodeSection_copySrc_end");
      
      int size = srcEnd.orga - srcStart.orga;
      
//      std::cerr << srcStart.bank << " " << srcStart.orga << " "
//        << size << std::endl;
//      std::cerr << dstStart.bank << " " << dstStart.orga << " "
//        << size << std::endl;
      
/*      for (int i = 0; i < size; i++) {
        ifs.seek((srcStart.bank * 0x10000) + srcStart.orga + i);
        char next = ifs.get();
        ifs.seek((dstStart.bank * 0x10000) + dstStart.orga + i);
        ifs.put(next);
      }*/
      
      {
        ifs.seek((srcStart.bank * 0x10000) + srcStart.orga);
        std::string temp;
        ifs.readFixedLenString(temp, size);
        ifs.seek((dstStart.bank * 0x10000) + dstStart.orga);
        ifs.writeString(temp);
      }
      
      // fill in transfer size, because wla-dx is completely useless and
      // categorically unable to do so on its own
      LabelEntry& targetOp = labels.at(sceneIdStr + "."
        + "setUpExtraCodeSection@tiiOp");
      ifs.seek((targetOp.bank * 0x10000) + targetOp.orga + 5);
      ifs.writeu16le(size);
  
      // assert that multi-script-block cutscenes don't overflow the available
      // space, because wla-dx is completely useless and categorically unable
      // to do so on its own
//      std::cout << "=== Checking subtitle script block sizes ===" << std::endl;
      assertSceneBlockSizes(labels, sceneIdStr);
    }
    
    ifs.save("out/metabanks.bin");
  }
  
  
  return 0;
}


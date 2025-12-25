#include "emdr/EmdrScriptGenStream.h"
#include "emdr/EmdrTranslationSheet.h"
#include "emdr/EmdrMsgConsts.h"
#include "emdr/EmdrMsgDismException.h"
#include "emdr/EmdrMapBlock.h"
#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TGraphic.h"
#include "util/TStringConversion.h"
#include "util/TCsv.h"
#include "util/TFileManip.h"
#include "util/TFreeSpace.h"
#include <string>
#include <iostream>
#include <fstream>
#include <map>
#include <set>

using namespace std;
using namespace BlackT;
using namespace Pce;

const static int sectorSize = 0x800;
const static int blockSizeInBytes = sectorSize * 0x80;

int getBlockSectorNum(int blockNum) {
  return (blockNum * blockSizeInBytes) + 0x1000;
}

TThingyTable tableStd;
TThingyTable tableSpecial;
TThingyTable tableCredits;

std::string asHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  return str;
}

std::string as2bHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  while (str.size() < 4) str = std::string("0") + str;
  return str;
}

std::string as1bHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return str;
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

std::string labelNameSubstitute(std::string input) {
  for (auto& c: input) if (c == '-') c = '_';
  return input;
}

void addGenericString(TStream& src, int offset, EmdrScriptGenStream& dst,
                    TThingyTable& table,
                    std::string name = "") {
  src.seek(offset);
  dst.addGenericString(src, table, name);
}

void addGenericSeqStrings(TStream& src, int offset, int count,
                    EmdrScriptGenStream& dst,
                    TThingyTable& table,
                    std::string name = "") {
  src.seek(offset);
  for (int i = 0; i < count; i++) {
//    std::cerr << i << std::endl;
    dst.addGenericString(src, table, name);
  }
}

int getBlockSize(TBufStream& iso, int blockNum) {
  iso.seek(0x1000 + blockNum);
  return iso.readu8();
}

void getBlock(TBufStream& iso, int blockNum, TBufStream& dst) {
  int targetBlockSizeInSectors = getBlockSize(iso, blockNum);
  iso.seek(getBlockSectorNum(blockNum));
  dst.writeFrom(iso, targetBlockSizeInSectors * sectorSize);
}

void addMap(TBufStream& iso, int blockNum, EmdrScriptGenStream& dst) {
  std::cout << "dumping map " << as1bHex(blockNum) << std::endl;
  
  dst.addSetChapter(std::string("map_") + as1bHex(blockNum),
    std::string("Map ") + as1bHex(blockNum) + " text");
  
  // get block size from index
  int targetBlockSizeInSectors = getBlockSize(iso, blockNum);
  
  // only occurs on map 0x4F, which i'm at this point certain isn't valid
  // and am only messing with out of curiosity
/*  if (targetBlockSizeInSectors == 0xFF) {
    std::cout << "  invalid block size, reducing to maximum" << std::endl;
    targetBlockSizeInSectors = 0x70;
  }*/
  
  iso.seek(getBlockSectorNum(blockNum));
//  TBufStream ifs;
//  ifs.writeFrom(iso, targetBlockSizeInSectors * sectorSize);
  EmdrMapBlock mapBlock;
  mapBlock.read(iso, targetBlockSizeInSectors);
  
  int tableNum = 0;
  for (const auto& item: mapBlock.textTables) {
    std::cout << "dumping table " << tableNum << "/" << mapBlock.textTables.size() - 1 << std::endl;
    
    std::string tableName = std::string("map_") + as1bHex(blockNum)
      + "_table_" + as1bHex(tableNum);
  
    dst.addSetPage(tableName,
      std::string("Table ") + as1bHex(tableNum) + " text");
    dst.addSetRegion(tableName);
    
    TBufStream ifs;
    ifs.write((char*)item.data(), item.size());
    ifs.seek(0);
    
    int stringNum = 0;
    while (!ifs.eof()) {
//      std::cout << "dumping string " << stringNum << std::endl;
      
      std::string id = std::string("map-")
        + as1bHex(blockNum)
        + "-table-"
        + as1bHex(tableNum)
        + "-"
        + as2bHex(stringNum);
      dst.addScriptString(ifs, tableStd, id, EmdrMsgConsts::mode_prep);
      
      ++stringNum;
    }
    
    ++tableNum;
  }
  
//  std::string outPrefix = prefix + "map" + as1bHex(blockNum) + "/";
//  mapBlock.save(outPrefix);
}
        
/*void outputIncludeAndOverwrite(int refBankNum, int refPtrLo, std::string strId,
                               std::string strOutputBase,
                               std::ostream& ofsStringInclude,
                               std::ostream& ofsStringOverwrite) {
  ofsStringOverwrite << ".bank " << refBankNum << " slot 0" << std::endl;
  ofsStringOverwrite << ".orga " << getHexWordNumStr(refPtrLo) << std::endl;
  ofsStringOverwrite << ".section \"str ref overwrite "
      << strId << "\" overwrite" << std::endl;
    ofsStringOverwrite << "  .dl " << labelNameSubstitute(strId) << std::endl;
  ofsStringOverwrite << ".ends" << std::endl << std::endl;
  
  ofsStringInclude << ".slot 0" << std::endl;
  ofsStringInclude << ".section \"str include "
      << strId << "\" superfree" << std::endl;
    ofsStringInclude << "  " << labelNameSubstitute(strId) << ":" << std::endl;
    ofsStringInclude << "    .incbin \"" << strOutputBase << strId
      << ".bin\"" << std::endl;
  ofsStringInclude << ".ends" << std::endl << std::endl;
}

struct StringSectionInfo {
  enum Type {
    type_none,
    type_chapter,
    type_page
  };
  
  StringSectionInfo()
    : firstStringPos(-1),
      type(type_none) { }
  StringSectionInfo(int firstStringPos__, std::string name__ = "",
      Type type__ = type_chapter)
    : firstStringPos(firstStringPos__),
      name(name__),
      type(type__) { }
  
  int firstStringPos;
  std::string name;
  Type type;
};

StringSectionInfo stringSectionInfoArray[] = {
  StringSectionInfo(0x0, "Intro"),
  StringSectionInfo(0x36D, "Magazine and some menus"),
//    StringSectionInfo(0x36D, "Miscellaneous", StringSectionInfo::type_page),
//    StringSectionInfo(0x36D, "Race schedule menu", StringSectionInfo::type_page),
//    StringSectionInfo(0x7B7, "Seminar", StringSectionInfo::type_page),
  StringSectionInfo(0xD77, "Amateur race"),
  StringSectionInfo(0xE6A, "Auto shop"),
    StringSectionInfo(0xE6A, "Basic interface", StringSectionInfo::type_page),
    StringSectionInfo(0xFA6, "Parts and tune-up descriptions", StringSectionInfo::type_page),
    StringSectionInfo(0x1334, "Final race prep", StringSectionInfo::type_page),
    StringSectionInfo(0x16FA, "Parts and tune-up menus", StringSectionInfo::type_page),
  StringSectionInfo(0x17A6, "Car dealership"),
  StringSectionInfo(0x1B89, "Car info menu"),
    StringSectionInfo(0x1B89, "Info window", StringSectionInfo::type_page),
    StringSectionInfo(0x23D1, "Parts and upgrades list", StringSectionInfo::type_page),
    StringSectionInfo(0x24DC, "Miscellaneous", StringSectionInfo::type_page),
  StringSectionInfo(0x2520, "Security guard job"),
  StringSectionInfo(0x2925, "Sound test"),
  StringSectionInfo(0x2B43, "Main menus and displays, common menu components"),
  StringSectionInfo(0x2C61, "Miscellaneous dialogue"),
  StringSectionInfo(0x2D33, "Short car names"),
  StringSectionInfo(0x2DE6, "Item names"),
  StringSectionInfo(0x2EAA, "Auto shop search scenes"),
  StringSectionInfo(0x33CD, "Ending cutscene"),
  StringSectionInfo(0x3911, "Game over cutscene"),
  StringSectionInfo(0x3A68, "Arcade job"),
  StringSectionInfo(0x3D60, "King introduction cutscene"),
  StringSectionInfo(0x43A9, "Takahiro (shitennou 1) race"),
  StringSectionInfo(0x488A, "Bank cutscene"),
  StringSectionInfo(0x4BF5, "Kayo/Mami at apartment 1"),
  StringSectionInfo(0x4DD9, "Kayo/Mami at apartment 2"),
  StringSectionInfo(0x5059, "Mami (shitennou 3) race"),
  StringSectionInfo(0x53CD, "Time limit cutscene 1"),
  StringSectionInfo(0x568A, "Driver's license renewal"),
    StringSectionInfo(0x568A, "Main dialogue", StringSectionInfo::type_page),
    StringSectionInfo(0x5961, "Quiz questions", StringSectionInfo::type_page),
  StringSectionInfo(0x617F, "Masaomi (shitennou 2) intro/race"),
  StringSectionInfo(0x6813, "Generic races"),
//  StringSectionInfo(0x6935, "Generic races"),
  StringSectionInfo(0x6ACF, "Imamura visits"),
  StringSectionInfo(0x6D91, "Ryouichi (shitennou 4) race"),
  StringSectionInfo(0x7012, "Ordered item delivery"),
  StringSectionInfo(0x7364, "Zero Yon agency calls"),
  StringSectionInfo(0x75B2, "Final race"),
  StringSectionInfo(0x7B34, "Miscellaneous"),
    StringSectionInfo(0x7B34, "Arcade race game results", StringSectionInfo::type_page),
    StringSectionInfo(0x7B65, "Name/password entry", StringSectionInfo::type_page),
    StringSectionInfo(0x7BFD, "Vs. mode menus, save management", StringSectionInfo::type_page),
    
};

struct StringSizeInfo {
  StringSizeInfo()
    : windowX(-1),
      windowY(-1),
      windowW(-1),
      windowH(-1) { }
  
  int windowX;
  int windowY;
  int windowW;
  int windowH;
};*/

class BlockStringMap {
public:
  struct Entry {
    int bankNum;
//    std::unordered_set<int> triggerCallRefs;
    std::set<int> pointerRefs;
  };
  
  BlockStringMap(TBufStream& ifs__, std::string nameBase__)
    : ifs(ifs__),
      nameBase(nameBase__),
      baseBank(0x68),
      loadAddr(0x6000) { }
  
  TBufStream& ifs;
  std::string nameBase;
  int baseBank;
  int loadAddr;
  
  void addCallRef(int bankNum, int triggerCallLogicalAddr) {
    int callAddrRaw = ((bankNum - baseBank) * 0x2000)
      + (triggerCallLogicalAddr - loadAddr);
    int ptrAddrRaw = callAddrRaw + 4;
    ifs.seek(ptrAddrRaw);
    int ptr = ifs.readu16le();
    
    // assumes string is in same bank as pointer
    int stringAddrRaw = ((bankNum - baseBank) * 0x2000)
      + (ptr - loadAddr);
    
    Entry& entry = addrToEntry[stringAddrRaw];
    entry.bankNum = bankNum;
    entry.pointerRefs.insert(ptrAddrRaw);
    
//    std::cerr << std::hex << ptr << " " << stringAddrRaw << " " << ptrAddrRaw << std::endl;
  }
  
  void outputContent(EmdrScriptGenStream& dst,
    std::map<int,std::string>* addrToId = NULL) {
    int bankNum = -1;
    for (const auto& it: addrToEntry) {
      // do not separately dump any strings that are part of a table
/*      for (const auto& item: addrToId) {
        auto findIt = blockStringMap.addrToEntry.find(item.first);
        if (findIt != blockStringMap.addrToEntry.end()) {
          std::cout << std::hex << item.first << " is " << item.second << std::endl;
          for (const auto& item: findIt->second.
  //        blockStringMap.addrToEntry.erase(findIt);
        }
      }*/
      
      int stringAddrRaw = it.first;
      const Entry& entry = it.second;
      
      if (addrToId != NULL) {
        auto findIt = addrToId->find(stringAddrRaw);
        if (findIt != addrToId->end()) {
//          std::cout << std::hex << stringAddrRaw << " is a string table entry: " << findIt->second << std::endl;
          for (const auto& item: entry.pointerRefs) {
//            std::cout << "  update ref: " << std::hex << (item & 0x1FFF) + 0x6000
//              << std::endl;
            int ptr = (item & 0x1FFF);
            // HACK: assume first 0x2000 bytes are MPR2, anything else is MPR3
            if (item < 0x2000) ptr += 0x4000;
            else ptr += 0x6000;
            
            std::cout << "rewriteStringRef x,$" << as2bHex(ptr - 1) << "," << findIt->second
              << std::endl;
            //<< " (raw: " << item << ")" << std::endl;
          }
  //        blockStringMap.addrToEntry.erase(findIt);
          
          // ignore these entries (they'll be dumped with the table)
          continue;
        }
      }
      
      if (entry.bankNum != bankNum) {
        bankNum = entry.bankNum;
        std::string tableId = nameBase + "_bank" + as1bHex(bankNum);
        dst.addSetPage(tableId, std::string("Hardcoded block strings: ") + tableId);
        dst.addSetRegion(tableId);
      }
      
      std::string id = nameBase + "_bank" + as1bHex(bankNum) + "_"
        + TStringConversion::intToString(stringAddrRaw,
            TStringConversion::baseHex);
      
      ifs.seek(stringAddrRaw);
      dst.addScriptString(ifs, tableStd, id, EmdrMsgConsts::mode_raw);
      
      // HACK: add pointer references to string
      EmdrScriptGenStreamEntry& dismEntry = dst.entries.back();
      {
        int num = 0;
        for (const auto& item: entry.pointerRefs) {
          // HACK
//          int ptr = item & 0x1FFF;
//          if (item < 0x2000) ptr += 0x4000;
//          else ptr += 0x6000;
          int ptr = item;
          
          dismEntry.propertyMap[std::string("hardcoded_ref_")
            + TStringConversion::intToString(num)]
            = TStringConversion::intToString(ptr);
          ++num;
        }
      }
    }
  }
  
  std::map<int, Entry> addrToEntry;
  
protected:
  
};

void dumpStringTable(TBufStream& ifs, EmdrScriptGenStream& dst,
    int baseBank, int loadAddr, int bank, int tablePtr, int stringCount,
    std::string idText, std::string nameText = "",
    std::map<int,std::string>* addrToId = NULL) {
  int tableAddrRaw = ((bank - baseBank) * 0x2000) + (tablePtr - loadAddr);
  
  std::string tableId = idText + "_bank" + as1bHex(bank)
    + "_table_"
    + TStringConversion::intToString(tableAddrRaw,
        TStringConversion::baseHex);
  std::string tableName = nameText;
  if (tableName.empty()) {
    tableName = std::string("String table: ") + tableId;
  }
  
  dst.addSetPage(tableId, tableName);
  dst.addSetRegion(tableId);
  
  ifs.seek(tableAddrRaw);
  for (int i = 0; i < stringCount; i++) {
    std::string id = tableId + "_" + TStringConversion::intToString(i);
    std::cout << "dumping " << id << " (" << std::hex << ifs.tell() << ")" << std::endl;
    
    if (addrToId != NULL) {
      (*addrToId)[ifs.tell()] = id;
    }
    
    dst.addScriptString(ifs, tableStd, id, EmdrMsgConsts::mode_raw);
  }
}

void dumpYXStringTable(TBufStream& ifs, EmdrScriptGenStream& dst,
    int baseBank, int loadAddr, int bank, int callAddr, int stringCount,
    std::string idText, std::string nameText = "",
    std::map<int,std::string>* addrToId = NULL) {
  int baseAddrRaw = ((bank - baseBank) * 0x2000) + (callAddr - loadAddr);
  ifs.seek(baseAddrRaw - 3);
  int tablePtrHi = ifs.readu8();
  ifs.seekoff(1);
  
  int tablePtrLo = ifs.readu8();
  int tablePtr = (tablePtrHi << 8) | tablePtrLo;
  
  dumpStringTable(ifs, dst, baseBank, loadAddr, bank, tablePtr, stringCount,
    idText, nameText, addrToId);
}

void dumpPointerTable(TBufStream& ifs, EmdrScriptGenStream& dst,
    int baseBank, int loadAddr, int bank, int tablePtr, int stringCount,
    std::string idText, std::string nameText = "",
    TThingyTable* table = &tableStd, bool doScriptConversion = true) {
  int tableAddrRaw = ((bank - baseBank) * 0x2000) + (tablePtr - loadAddr);
  
  std::string tableId = idText + "_bank" + as1bHex(bank)
    + "_ptrtable_"
    + TStringConversion::intToString(tableAddrRaw,
        TStringConversion::baseHex);
  std::string tableName = nameText;
  if (tableName.empty()) {
    tableName = std::string("Pointer table: ") + tableId;
  }
  
//  dst.addSetPage(tableId, tableName);
  dst.addSetRegion(tableId);
  
  for (int i = 0; i < stringCount; i++) {
    ifs.seek(tableAddrRaw + (i * 2));
    int ptr = ifs.readu16le();
    
    int offset = (ptr & 0x1FFF) + ((bank - baseBank) * 0x2000);
    ifs.seek(offset);
    
    std::string id = tableId + "_" + TStringConversion::intToString(i);
    std::cout << "dumping " << id << " (" << std::hex << ifs.tell() << ")" << std::endl;
    if (doScriptConversion) {
      dst.addScriptString(ifs, *table, id, EmdrMsgConsts::mode_raw,
        doScriptConversion);
    }
    else {
      dst.addRawTerminatedString(ifs, 0x00, *table, id);
    }
  }
}

void dumpCredits(TBufStream& ifs, EmdrScriptGenStream& dst,
    TThingyTable& table, std::string idBase) {
  EmdrSubStringCollection subStrings;
  int offset = ifs.tell();
  
  while (!ifs.eof()) {
    // get 1b ???
    EmdrSubString infoStr;
    infoStr.content += std::string("<$") + as1bHex(ifs.readu8()) + ">";
    infoStr.visible = false;
    subStrings.push_back(infoStr);
    
    // get string
    EmdrSubString contentStr;
    while (!ifs.eof()) {
      if (ifs.peek() == 0x00) {
        break;
      }
      
      TThingyTable::MatchResult result = table.matchId(ifs);
      if (result.id == -1) {
        throw TGenericException(T_SRCANDLINE,
                                "dumpCredits()",
                                std::string("Bad character in credits at ")
                                + TStringConversion::intToString(ifs.tell()));
      }
      
      contentStr.content += table.getEntry(result.id);
    }
    contentStr.visible = true;
    subStrings.push_back(contentStr);
    
    // add terminator
    for (int i = 0; i < 2; i++) {
      EmdrSubString infoStr;
      infoStr.content += std::string("<$") + as1bHex(ifs.readu8()) + ">";
      infoStr.visible = false;
      subStrings.push_back(infoStr);
    }
    
    // end of sequence check
//    std::cerr << std::hex << ifs.tell() << std::endl;
    if (ifs.peek() == 0x00) {
      ifs.get();
      if (ifs.peek() == 0x00) {
        ifs.seekoff(-1);
        for (int i = 0; i < 2; i++) {
          EmdrSubString infoStr;
          infoStr.content += std::string("<$") + as1bHex(ifs.readu8()) + ">";
          infoStr.visible = false;
          subStrings.push_back(infoStr);
        }
        break;
      }
      else {
        ifs.seekoff(-1);
      }
    }
  }
  
  std::map<std::string, std::string> propertyMap;
  
  dst.addSplitString(subStrings, offset, ifs.tell() - offset,
    idBase, propertyMap);
}

int main(int argc, char* argv[]) {
  TFileManip::createDirectory("script/orig");
  TFileManip::createDirectory("asm/gen");
  
  tableStd.readUtf8("table/orig/emdr_12x16.tbl");
  tableSpecial.readUtf8("table/orig/emdr_special.tbl");
  tableCredits.readUtf8("table/orig/emdr_credits.tbl");
  
  EmdrTranslationSheet sheetAll;
  
  TBufStream iso;
  iso.open("emdr_02.iso");
  
  //=============================================
  // read window sizing info from gamescripts
  //=============================================
  
/*  std::map<int, StringSizeInfo> stringSizes;
  
  {
    TBufStream ifs;
    rom.seek(0x20000);
    ifs.writeFrom(rom, 0x8000);
    
    std::vector<StringSizeInfo> sizeInfo(8);
    for (int i = 0; i < ifs.size(); ) {
      ifs.seek(i);
      int op = ifs.readu8();
      
      // gamescript op 0x1C
      //
      // open a window
      // - 1b target slot
      // - 1b y
      // - 1b x
      // - 1b h
      // - 1b w
      if ((op == 0x1C) && (ifs.remaining() >= 5)) {
        int slot = ifs.readu8();
        int y = ifs.readu8();
        int x = ifs.readu8();
        int h = ifs.readu8();
        int w = ifs.readu8();
        
        // validate
        if (slot >= 8) goto not1C;
        // windows can occupy off-screen positions that are then shown via
        // scrolling, so allow that to an extent
        if (x >= 0x40) goto not1C;
        if (y >= 0x40) goto not1C;
        if (w > 32) goto not1C;
        if (h > 32) goto not1C;
        if (w < 4) goto not1C;
        if (h < 4) goto not1C;
        
        StringSizeInfo& currentInfo = sizeInfo.at(slot);
        
        currentInfo.windowX = x;
        currentInfo.windowY = y;
        currentInfo.windowW = w;
        currentInfo.windowH = h;
        
        i = ifs.tell();
        continue;
      }
      not1C:
      
      // run textscript via direct pointer.
      // op 0x4C does the same via indirect pointer, but there's not much
      // we can do about that.
      // 
      // - 1b target slot num
      // - 2b pointer to target script
      if ((op == 0x1E) && (ifs.remaining() >= 3)) {
        int slot = ifs.readu8();
        int ptr = ifs.readu16le();
        
        // validate
        if (slot >= 8) goto not1E;
        
        StringSizeInfo& currentInfo = sizeInfo.at(slot);
        
        // don't use if not initialized
        if (currentInfo.windowW == -1) goto not1E;
        
        stringSizes[ptr - 0x4000] = currentInfo;
        
        i = ifs.tell();
        continue;
      }
      not1E:
      
      ++i;
    }
    
  }*/
  
  //=============================================
  // header
  //=============================================
  
  EmdrScriptGenStream streamAll;

  streamAll.addAddFont("std_raw", "emdr_raw.tbl");
  streamAll.addAddFont("std_prep", "emdr_prep.tbl");
  streamAll.addAddFont("narrow_raw", "emdr_raw.tbl");
  streamAll.addAddFont("narrow_prep", "emdr_prep.tbl");
  streamAll.addAddFont("bold_raw", "emdr_raw.tbl");
  streamAll.addAddFont("bold_prep", "emdr_prep.tbl");
  streamAll.addAddFont("scene", "emdr_scene.tbl");
  streamAll.addAddFont("tall", "emdr_credits.tbl");
/*  streamAll.addAddFont("monospace", "emdr.tbl");
  streamAll.addAddFont("monospace_it", "emdr.tbl");
  streamAll.addAddFont("italic", "emdr.tbl");
  streamAll.addAddFont("bold", "emdr.tbl");
  streamAll.addAddFont("name", "emdr_name.tbl");
  streamAll.addAddFont("asciistrict", "ascii.tbl");*/
  
  //=============================================
  // maps
  //=============================================
  
  streamAll.addSetBook("maps", "Map text");
  streamAll.addSetMetaRegion("maps");
  
//  streamAll.addSetRegion("maps");
  
  streamAll.addGenericLine("#SETMODE(\"prep\")");
  
  streamAll.addSetFont("std_prep");
  
/*  for (int i = 2; i < 0x1E; i++) {
    addMap(iso, i, streamAll);
  }
  
//  for (int i = 0x4F; i < 0x54; i++) {
  for (int i = 0x50; i < 0x54; i++) {
    addMap(iso, i, streamAll);
  }*/
  
  // valid maps are 0x02-0x1D and 0x50-0x53
  for (int i = 2; ; ) {
    addMap(iso, i, streamAll);
//    break;
    if (i == 0x1D) i = 0x50;
    else if (i == 0x53) break;
    else ++i;
  }
  
  //=============================================
  // game module
  //=============================================
  
  streamAll.addGenericLine("#SETMODE(\"raw\")");
  streamAll.addSetFont("std_raw");
  
  streamAll.addSetBook("game", "Game module text");
  streamAll.addSetMetaRegion("game");
  
  {
    // read block 1
    TBufStream ifs;
    getBlock(iso, 1, ifs);
    
    BlockStringMap blockStringMap(ifs, "game");
    
    // all "print from following pointer" calls.
    // many of these are actually recycled bits of the string tables below;
    // these are filtered using the contents of the tables and will not
    // actually be dumped.
    // references to such strings must be manually updated.
    blockStringMap.addCallRef(0x69, 0x67F4);
    blockStringMap.addCallRef(0x69, 0x6809);
    blockStringMap.addCallRef(0x69, 0x72EC);
    blockStringMap.addCallRef(0x69, 0x7439);
    blockStringMap.addCallRef(0x69, 0x7453);
    blockStringMap.addCallRef(0x69, 0x745A);
    blockStringMap.addCallRef(0x69, 0x7CAA);
    blockStringMap.addCallRef(0x69, 0x7CB5);
    blockStringMap.addCallRef(0x69, 0x7D12);
    blockStringMap.addCallRef(0x69, 0x7D18);
    blockStringMap.addCallRef(0x69, 0x7D1E);
    blockStringMap.addCallRef(0x69, 0x7DE6);
    blockStringMap.addCallRef(0x69, 0x7E14);
    blockStringMap.addCallRef(0x69, 0x7E1A);
    blockStringMap.addCallRef(0x6A, 0x61D1);
    blockStringMap.addCallRef(0x6A, 0x62BD);
    blockStringMap.addCallRef(0x6A, 0x6659);
    blockStringMap.addCallRef(0x6A, 0x6663);
    blockStringMap.addCallRef(0x6A, 0x666D);
    blockStringMap.addCallRef(0x6A, 0x6E18);
    blockStringMap.addCallRef(0x6A, 0x6E56);
    blockStringMap.addCallRef(0x6A, 0x6E5D);
    blockStringMap.addCallRef(0x6A, 0x7100);
    blockStringMap.addCallRef(0x6A, 0x7162);
    blockStringMap.addCallRef(0x6A, 0x71DC);
    blockStringMap.addCallRef(0x6A, 0x71E9);
    blockStringMap.addCallRef(0x6A, 0x735D);
    blockStringMap.addCallRef(0x6A, 0x7373);
    blockStringMap.addCallRef(0x6A, 0x737F);
    blockStringMap.addCallRef(0x6A, 0x73D2);
    blockStringMap.addCallRef(0x6A, 0x73E0);
    blockStringMap.addCallRef(0x6A, 0x7413);
    blockStringMap.addCallRef(0x6A, 0x745C);
    blockStringMap.addCallRef(0x6A, 0x7465);
    blockStringMap.addCallRef(0x6A, 0x7473);
    blockStringMap.addCallRef(0x6A, 0x74A7);
    blockStringMap.addCallRef(0x6A, 0x74EB);
    blockStringMap.addCallRef(0x6A, 0x751D);
    // HACK: remove this recycled string for the message that will be translated
    // as "on whom?" when using an item on someone;
    // we're replacing it with a new, separate one, and we don't want to
    // double-overwrite it in the assembler (it'll work, but depends on the
    // overwrites occurring in the correct order lexically, which is unreliable)
//    blockStringMap.addCallRef(0x6A, 0x7599);
    blockStringMap.addCallRef(0x6A, 0x75CE);
    blockStringMap.addCallRef(0x6A, 0x7637);
    blockStringMap.addCallRef(0x6A, 0x7685);
    blockStringMap.addCallRef(0x6A, 0x769D);
    blockStringMap.addCallRef(0x6A, 0x76A3);
    blockStringMap.addCallRef(0x6A, 0x76CD);
    blockStringMap.addCallRef(0x6A, 0x7706);
    blockStringMap.addCallRef(0x6A, 0x7798);
    blockStringMap.addCallRef(0x6A, 0x790A);
    blockStringMap.addCallRef(0x6A, 0x7914);
    blockStringMap.addCallRef(0x6A, 0x791E);
    blockStringMap.addCallRef(0x6A, 0x792B);
    blockStringMap.addCallRef(0x6A, 0x7939);
    blockStringMap.addCallRef(0x6A, 0x793F);
    blockStringMap.addCallRef(0x6A, 0x7A58);
    blockStringMap.addCallRef(0x6A, 0x7AB2);
    blockStringMap.addCallRef(0x6A, 0x7AC0);
    blockStringMap.addCallRef(0x6A, 0x7B74);
    blockStringMap.addCallRef(0x6A, 0x7B85);
    blockStringMap.addCallRef(0x6A, 0x7B8B);
    blockStringMap.addCallRef(0x6A, 0x7C0E);
    blockStringMap.addCallRef(0x6A, 0x7C47);
    blockStringMap.addCallRef(0x6B, 0x75ED);
    blockStringMap.addCallRef(0x6B, 0x7685);
    blockStringMap.addCallRef(0x6B, 0x768C);
    blockStringMap.addCallRef(0x6B, 0x7697);
    blockStringMap.addCallRef(0x6B, 0x769E);
    blockStringMap.addCallRef(0x6B, 0x76AF);
    blockStringMap.addCallRef(0x6B, 0x770E);
    blockStringMap.addCallRef(0x6B, 0x776F);
    blockStringMap.addCallRef(0x6C, 0x7B64);
    blockStringMap.addCallRef(0x6C, 0x7B8A);
    blockStringMap.addCallRef(0x6C, 0x7BAA);
    blockStringMap.addCallRef(0x6C, 0x7E17);
    blockStringMap.addCallRef(0x6D, 0x7507);
    blockStringMap.addCallRef(0x6E, 0x70E3);
    blockStringMap.addCallRef(0x6E, 0x754E);
    blockStringMap.addCallRef(0x6F, 0x636D);
    blockStringMap.addCallRef(0x6F, 0x6CDF);
    blockStringMap.addCallRef(0x6F, 0x7E69);
    blockStringMap.addCallRef(0x70, 0x6A49);
    blockStringMap.addCallRef(0x70, 0x6B3F);
    blockStringMap.addCallRef(0x70, 0x6B52);
    blockStringMap.addCallRef(0x71, 0x6566);
    blockStringMap.addCallRef(0x73, 0x6610);
    blockStringMap.addCallRef(0x73, 0x6690);
    blockStringMap.addCallRef(0x73, 0x6697);
    blockStringMap.addCallRef(0x73, 0x67D3);
    blockStringMap.addCallRef(0x73, 0x67DA);
    blockStringMap.addCallRef(0x73, 0x6870);
    
    // uses of copyStringAtFollowingPointer and variants...
    blockStringMap.addCallRef(0x69, 0x7461);
    blockStringMap.addCallRef(0x69, 0x746D);
    blockStringMap.addCallRef(0x69, 0x7479);
    blockStringMap.addCallRef(0x69, 0x7485);
    blockStringMap.addCallRef(0x6C, 0x7E22);
    blockStringMap.addCallRef(0x6E, 0x7E88);
    blockStringMap.addCallRef(0x71, 0x64C5);
    blockStringMap.addCallRef(0x71, 0x64D1);
    blockStringMap.addCallRef(0x71, 0x64E6);
    blockStringMap.addCallRef(0x71, 0x6508);
    blockStringMap.addCallRef(0x71, 0x6527);
    blockStringMap.addCallRef(0x71, 0x6533);
    
    streamAll.addSetChapter("game_stringtables", "String tables");
    
    std::map<int, std::string> addrToId;
    
    // several subsets used...
//    dumpYXStringTable(ifs, streamAll, 0x68, 0x6000, 0x69, 0x7CE2, 29,
//      "game", "", &addrToId);
    // last two "empty strings" are actually a buffer for some data
    // and get overwritten
    dumpYXStringTable(ifs, streamAll, 0x68, 0x6000, 0x69, 0x7CE2, 27,
      "game", "", &addrToId);
    // subset of the above table
//    dumpYXStringTable(ifs, streamAll, 0x68, 0x6000, 0x69, 0x7D71, 22,
//      "game");
    // subset of the above table
//    dumpYXStringTable(ifs, streamAll, 0x68, 0x6000, 0x69, 0x7E0E, 18,
//      "game");
    
    // numerous subsets used...
    dumpYXStringTable(ifs, streamAll, 0x68, 0x6000, 0x6A, 0x7791, 55,
      "game", "", &addrToId);
//    dumpYXStringTable(ifs, streamAll, 0x68, 0x6000, 0x6A, 0x6788, 47,
//      "game");
    
    dumpYXStringTable(ifs, streamAll, 0x68, 0x6000, 0x71, 0x64A0, 254,
      "game", "", &addrToId);
//    dumpYXStringTable(ifs, streamAll, 0x68, 0x6000, 0x71, 0x6571, 109,
//      "game");
    
    dumpStringTable(ifs, streamAll, 0x68, 0x6000, 0x71, 0x7090, 131,
      "game", "", &addrToId);
    
    streamAll.addSetChapter("game_hardcoded", "Hardcoded strings");
    blockStringMap.outputContent(streamAll, &addrToId);
  }
  
  //=============================================
  // shoot module
  //=============================================
  
  streamAll.addSetBook("shoot", "Casino shooting minigame");
  streamAll.addSetMetaRegion("shoot");
  
  {
    TBufStream ifs;
    getBlock(iso, 0x4B, ifs);
    
    streamAll.addSetChapter("shoot_text", "Text strings");
    
    dumpPointerTable(ifs, streamAll, 0x68, 0x6000, 0x69, 0x7092, 33,
      "shoot", "", &tableSpecial, false);
  }
  
  //=============================================
  // slot module
  //=============================================
  
  streamAll.addSetBook("slot", "Casino slot minigame");
  streamAll.addSetMetaRegion("slot");
  
  {
    TBufStream ifs;
    getBlock(iso, 0x4C, ifs);
    
    streamAll.addSetChapter("slot_text", "Text strings");
    
    dumpPointerTable(ifs, streamAll, 0x68, 0x6000, 0x69, 0x6B80, 49,
      "slot", "", &tableSpecial, false);
  }
  
  //=============================================
  // mbman module
  //=============================================
  
  streamAll.addSetBook("mbman", "Memory Base 128 manager");
  streamAll.addSetMetaRegion("mbman");
  
  {
    TBufStream ifs;
    getBlock(iso, 0x1E, ifs);
    
    BlockStringMap blockStringMap(ifs, "mbman");
    
    blockStringMap.loadAddr = 0x4000;
    blockStringMap.addCallRef(0x68, 0x41EB);
    // buffer for "BANK 00", etc. strings -- don't dump
//    blockStringMap.addCallRef(0x68, 0x428A);
    blockStringMap.addCallRef(0x68, 0x441B);
    blockStringMap.addCallRef(0x68, 0x447E);
    blockStringMap.addCallRef(0x68, 0x44D3);
    blockStringMap.addCallRef(0x68, 0x453B);
    blockStringMap.addCallRef(0x68, 0x4543);
    blockStringMap.loadAddr = 0x6000;
    blockStringMap.addCallRef(0x6A, 0x78F9);
    blockStringMap.addCallRef(0x6A, 0x7945);
    
    std::map<int, std::string> addrToId;
    
    streamAll.addSetChapter("mbman_stringtables", "String tables");
    
    dumpStringTable(ifs, streamAll, 0x68, 0x6000, 0x69, 0x7D89, 6,
      "mbman", "", &addrToId);
    
    dumpStringTable(ifs, streamAll, 0x68, 0x6000, 0x6A, 0x7967, 12,
      "mbman", "", &addrToId);
//    dumpStringTable(ifs, streamAll, 0x68, 0x6000, 0x6A, 0x7967, 12,
//      "mbman", "", &addrToId);
    dumpStringTable(ifs, streamAll, 0x68, 0x6000, 0x6A, 0x7A9A, 10,
      "mbman", "", &addrToId);
    
    streamAll.addSetChapter("mbman_hardcoded", "Hardcoded strings");
    blockStringMap.outputContent(streamAll, &addrToId);
  }
  
  //=============================================
  // error module
  //=============================================
  
  streamAll.addSetBook("error", "Error program");
  streamAll.addSetMetaRegion("error");
  
  {
    TBufStream ifs;
    getBlock(iso, 0x1F, ifs);
    
    BlockStringMap blockStringMap(ifs, "error");
    
    blockStringMap.loadAddr = 0x4000;
    blockStringMap.addCallRef(0x68, 0x40C0);
    blockStringMap.addCallRef(0x68, 0x40D6);
    blockStringMap.addCallRef(0x68, 0x40EC);
    blockStringMap.addCallRef(0x68, 0x4102);
    blockStringMap.addCallRef(0x68, 0x4113);
    blockStringMap.addCallRef(0x68, 0x4124);
    blockStringMap.addCallRef(0x68, 0x4163);
    blockStringMap.addCallRef(0x68, 0x4268);
    blockStringMap.addCallRef(0x68, 0x4294);
//    blockStringMap.loadAddr = 0x6000;
//    blockStringMap.addCallRef(0x6A, 0x78F9);
//    blockStringMap.addCallRef(0x6A, 0x7945);
    
    std::map<int, std::string> addrToId;
    
    streamAll.addSetChapter("error_stringtables", "String tables");
    
    dumpStringTable(ifs, streamAll, 0x68, 0x4000, 0x68, 0x5B00, 9,
      "error", "", &addrToId);
    
    streamAll.addSetChapter("error_hardcoded", "Hardcoded strings");
    blockStringMap.outputContent(streamAll, &addrToId);
  }
  
  //=============================================
  // new in-game strings
  //=============================================
  
  streamAll.addSetBook("game_new", "New in-game strings");
  streamAll.addSetMetaRegion("game_new");
  streamAll.addSetRegion("game_new");
  
  streamAll.addSetSize(-1, -1);
//  streamAll.addSetFailOnBoxOverflow(false);
  
  {
    // use item menu: "on whom?"
    streamAll.addPlaceholderString("game_new_useOnWho");
    
    streamAll.addPlaceholderString("game_new_statup_int");
    streamAll.addPlaceholderString("game_new_statup_str");
    streamAll.addPlaceholderString("game_new_statup_def");
    streamAll.addPlaceholderString("game_new_statup_maxhp");
    streamAll.addPlaceholderString("game_new_statup_agl");
    streamAll.addPlaceholderString("game_new_statup_action");
  }
  
  //=============================================
  // credits
  //=============================================
  
  streamAll.addSetBook("credits", "Credits text");
  streamAll.addSetMetaRegion("credits");
  
  streamAll.addSetFont("tall");
//  streamAll.addSetSize(256, -1);
  streamAll.addSetSize(-1, -1);
//  streamAll.addSetFailOnBoxOverflow(true);
  
  {
    TBufStream ifs;
    // base block for scene is 0x47, but credits text is from an additional
    // pack of content in block 0x48, which is apparently loaded to banks 6B+
//    getBlock(iso, 0x47, ifs);
    getBlock(iso, 0x48, ifs);
    
//    streamAll.addSetChapter("credits_stringtables", "String tables");
    
//    dumpStringTable(ifs, streamAll, 0x68, 0x4000, 0x68, 0x5B00, 9,
//      "credits");

    ifs.seek(0x4002);
    streamAll.addSetRegion("credits");
    dumpCredits(ifs, streamAll, tableCredits, "credits_string");
  }
  
  //=============================================
  // in-game scenes
  //=============================================
  
  streamAll.addSetBook("scene_game", "In-game scene subtitles");
  streamAll.addSetMetaRegion("scene_game");
  
  streamAll.addSetFont("scene");
  streamAll.addSetSize(240, 2);
  streamAll.addSetFailOnBoxOverflow(true);
  
  int gameSceneIdArray[] = {
    0x65,
    0x484,
    0x8CC,
    0xA57,
    0xCFD,
    0x1281,
    0x2277,
    0x22A9,
    0x22D1,
    0x230C,
    0x231C,
    0x2345,
    0x2352,
    0x2358,
    0x238A,
    0x23D0,
    0x2F3C,
    0x306B,
    0x306E,
    0x330E,
    0x3851
  };
  
  for (int i = 0; i < (int)sizeof(gameSceneIdArray) / (int)sizeof(int); i++) {
    std::string numStr = asHex(gameSceneIdArray[i]);
    std::string sceneIdStr = std::string("scene_game_") + numStr;
    
    streamAll.addSetChapter(sceneIdStr, std::string("In-game scene ")
      + sceneIdStr + " subtitles");
    streamAll.addSetRegion(sceneIdStr);
    streamAll.addPlaceholderStringSet(sceneIdStr, 10, true);
  }
  
  streamAll.addSetSize(-1, -1);
  streamAll.addSetFailOnBoxOverflow(false);
  
  //=============================================
  // scenes
  //=============================================
  
  streamAll.addSetBook("scene", "Scene subtitles");
  streamAll.addSetMetaRegion("scene");
  
  streamAll.addSetFont("scene");
  streamAll.addSetSize(240, 2);
  streamAll.addSetFailOnBoxOverflow(true);
  
  auto sceneBlockIds = EmdrMsgConsts::getSceneBlockIds();
  for (auto id: sceneBlockIds) {
    int sectorNum = (id * 0x80) + 2;
    std::string sectorNumStr = asHex(sectorNum);
    std::string sceneIdStr = std::string("scene_") + sectorNumStr;
    
    streamAll.addSetChapter(sceneIdStr, std::string("Scene ")
      + sectorNumStr + " subtitles");
    streamAll.addSetRegion(sceneIdStr);
    streamAll.addPlaceholderStringSet(sceneIdStr, 100, true);
    
/*    {
      std::string inFile = std::string("base/")
        + sceneIdStr
        + "_main.bin";
      generateSceneMainIncludes(inFile,
        sceneIdStr, sceneIdStr + "_main", "auto_", 0x4000,
        std::string("asm/gen/") + sceneIdStr + "/");
    }
    
    {
      std::string inFile = std::string("base/")
        + sceneIdStr
        + "_bank7E.bin";
      generateSceneInitIncludes(inFile,
        sceneIdStr, sceneIdStr + "_bank7E", "auto_", 0x8000,
        std::string("asm/gen/") + sceneIdStr + "/");
    }
    
    {
      generateSceneExtraIncludes(
        sceneIdStr, sceneIdStr + "_extra", "auto_", 0xE800, 0x17F0,
        std::string("asm/gen/") + sceneIdStr + "/");
    }*/
  }
  
  streamAll.addSetSize(-1, -1);
  streamAll.addSetFailOnBoxOverflow(false);
  
  //=============================================
  // export sheets
  //=============================================
  
  {
    std::ofstream ofs;
    ofs.open("script/orig/spec.txt");
    streamAll.exportToSheet(sheetAll, ofs, "dlog");
    sheetAll.exportCsv("script/orig/script.csv");
  }
  
  
  return 0;
}

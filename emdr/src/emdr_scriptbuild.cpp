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
#include "util/TStringSearch.h"
#include <map>
#include <unordered_map>
#include <cctype>
#include <string>
#include <vector>
#include <iostream>
#include <sstream>
#include <fstream>

// if 1, and the file (outPrefix + "script_dictionary.bin") exists, then
// that existing dictionary will be read in instead of generating a new one.
// note that the "simple" byte-pair compression dictionary used for other
// things is regenerated regardless.
#define USE_CACHED_DICTIONARY_IF_AVAILABLE 1

using namespace std;
using namespace BlackT;
using namespace Pce;

const static int textCharsStart = 0x20;
const static int textCharsEnd = textCharsStart + 0x60;
const static int textEncodingMax = 0x100;
const static int maxDictionarySymbols = textEncodingMax - textCharsEnd;

//TThingyTable tableStd;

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

void binToDcb(TStream& ifs, std::ostream& ofs) {
  int constsPerLine = 16;
  
  while (true) {
    if (ifs.eof()) break;
    
    ofs << "  .db ";
    
    for (int i = 0; i < constsPerLine; i++) {
      if (ifs.eof()) break;
      
      TByte next = ifs.get();
      ofs << as1bHexPrefix(next);
      if (!ifs.eof() && (i != constsPerLine - 1)) ofs << ",";
    }
    
    ofs << std::endl;
  }
}

//==============================================================
// compressor
//==============================================================

typedef std::map<std::string, int> UseCountTable;
//typedef std::map<std::string, double> EfficiencyTable;
typedef std::map<double, std::string> EfficiencyTable;

EmdrMsgConsts::Mode getModeFromFontName(std::string name) {
  if ((name.compare("std_prep") == 0)
      || (name.compare("narrow_prep") == 0)
      || (name.compare("bold_prep") == 0)) {
    return EmdrMsgConsts::mode_prep;
  }
  else if ((name.compare("std_raw") == 0)
      || (name.compare("narrow_raw") == 0)
      || (name.compare("bold_raw") == 0)) {
    return EmdrMsgConsts::mode_raw;
  }
  else if ((name.compare("scene") == 0)) {
    return EmdrMsgConsts::mode_scene;
  }
  
  throw TGenericException(T_SRCANDLINE,
                          "getModeFromFontName()",
                          std::string("Unknown font name: ")
                            + name);
}

bool isCompressible(std::string& str, EmdrMsgConsts::Mode mode,
                    bool recursive = false) {
  for (int i = 0; i < str.size(); i++) {
 /*   if (mode == EmdrMsgConsts::mode_prep) {
      if (
        ((unsigned char)str[i] != 0x04)
        && ((unsigned char)str[i] != 0x05)
        && ((unsigned char)str[i] != 0x06)
        && ((unsigned char)str[i] != 0x07)
        && ((unsigned char)str[i] != 0x0C)
        && ((unsigned char)str[i] != 0x0D)
        && ((unsigned char)str[i] != 0x0E)
        && ((unsigned char)str[i] != 0x0F)
        && ((unsigned char)str[i] != 0x12)
        && ((unsigned char)str[i] != 0x14)
        && ((unsigned char)str[i] != 0x16)
        && ((unsigned char)str[i] != 0x17)
        && ((unsigned char)str[i] != 0x18)
        && ((unsigned char)str[i] != 0x19)
        && ((unsigned char)str[i] != 0x1A)
        && ((unsigned char)str[i] != 0x1B)
        && ((unsigned char)str[i] < textCharsStart)
        ) {
        return false;
      }
    }
    else {*/
      if ((unsigned char)str[i] < textCharsStart) return false;
//    }
    
    if (!recursive) {
      if ((unsigned char)str[i] >= textCharsEnd) return false;
    }
    else {
      // HACK: no recursive multi-byte compression sequences
//      if ((unsigned char)str[i] == 0xFF) return false;
    }
    
    // HACK: don't compress ASCII digits, which are used for VARDIGIT params
    if ((str[i] >= '0') && (str[i] <= '9')) return false;
    
//    if ((unsigned char)str[i] == fontEmphToggleOp) return false;
  }
  
  return true;
}

void addStringToUseCountTable(std::string& input,
                        UseCountTable& useCountTable,
                        int minLength, int maxLength,
                        EmdrMsgConsts::Mode mode,
                        bool recursive = false) {
  int total = input.size() - minLength;
  if (total <= 0) return;
  
  for (int i = 0; i < total; ) {
    int basePos = i;
    for (int j = minLength; j < maxLength; j++) {
      int length = j;
      if (basePos + length >= input.size()) break;
      
      std::string str = input.substr(basePos, length);
      
      // HACK: avoid analyzing parameters of control sequences
      // the ops themselves are already ignored in the isCompressible check;
      // we just check when an op enters into the first byte of the string,
      // then advance the check position so the parameter byte will
      // never be considered
//      if ((str.size() > 0) && ((unsigned char)str[0] < textCharsStart)) {
//        unsigned char value = str[0];
//        if ((value == 0x02) // "L"
//            || (value == 0x05) // "P"
//            || (value == 0x06)) { // "W"
//          // skip the argument byte
//          i += 1;
//        }
//        break;
//      }
      if (str.size() > 0) {
        unsigned char value = str[0];
        if (EmdrMsgConsts::isOp(mode, value)) {
          // skip the arguments
          i += EmdrMsgConsts::getOpArgsSize(mode, value);
          break;
        }
        // HACK: skip 2-byte compression sequences
//        else if (value == 0xFF) {
//          i += 1;
//          break;
//        }
      }
      
      if (!isCompressible(str, mode, recursive)) break;
      
      ++(useCountTable[str]);
    }
    
    // skip literal arguments to ops
//    if ((unsigned char)input[i] < textCharsStart) {
//      ++i;
//      int opSize = numOpParamWords((unsigned char)input[i]);
//      i += opSize;
//    }
//    else {
//      ++i;
//    }
    ++i;
  }
}

void addRegionsToUseCountTable(EmdrScriptReader::NameToRegionMap& input,
                        UseCountTable& useCountTable,
                        int minLength, int maxLength,
                        bool recursive = false) {
  for (EmdrScriptReader::NameToRegionMap::iterator it = input.begin();
       it != input.end();
       ++it) {
    EmdrScriptReader::ResultCollection& results = it->second.strings;
    for (EmdrScriptReader::ResultCollection::iterator jt = results.begin();
         jt != results.end();
         ++jt) {
//      std::cerr << jt->srcOffset << std::endl;
      if (jt->isLiteral) continue;
      if (jt->isNotCompressible) continue;
      
      EmdrMsgConsts::Mode mode = getModeFromFontName(jt->finalFontName);
      
      addStringToUseCountTable(jt->str, useCountTable,
                               minLength, maxLength,
                               mode, recursive);
    }
  }
}

void buildEfficiencyTable(UseCountTable& useCountTable,
                        EfficiencyTable& efficiencyTable,
                        std::unordered_map<int, int>& recursionDepthMap,
                        int dictCodeLen = 1,
                        int maxRecursionDepth = -1) {
  for (UseCountTable::iterator it = useCountTable.begin();
       it != useCountTable.end();
       ++it) {
    std::string str = it->first;
    // penalize by 1 byte (length of the dictionary code)
    double strLen = str.size() - dictCodeLen;
    double uses = it->second;
//    efficiencyTable[str] = strLen / uses;
    
    if (maxRecursionDepth != -1) {
      bool limitReached = false;
      for (const auto c: str) {
        int val = (unsigned char)c;
        auto findIt = recursionDepthMap.find(val);
        // stop if any entry in the string exceeds the max recursion depth
        if ((findIt != recursionDepthMap.end())
            && (findIt->second >= maxRecursionDepth)) {
          limitReached = true;
          break;
        }
      }
      
      if (limitReached) continue;
    }
    
    // wow i'm dumb
//    efficiencyTable[strLen / uses] = str;
    // TODO: prefer shorter strings if equally efficient
    if (strLen == 0) continue;
    efficiencyTable[(double)1 / (strLen * uses)] = str;
  }
}

void applyDictionaryEntry(std::string entry,
                          EmdrScriptReader::NameToRegionMap& input,
                          std::string replacement) {
  for (EmdrScriptReader::NameToRegionMap::iterator it = input.begin();
       it != input.end();
       ++it) {
    EmdrScriptReader::ResultCollection& results = it->second.strings;
    int index = -1;
    for (EmdrScriptReader::ResultCollection::iterator jt = results.begin();
         jt != results.end();
         ++jt) {
      ++index;
      
      if (jt->isNotCompressible) continue;
      
      // HACK: set mode based on whatever the final font was
      EmdrMsgConsts::Mode mode = getModeFromFontName(jt->finalFontName);
      
      std::string str = jt->str;
      if (str.size() < entry.size()) continue;
      
      std::string newStr;
      int i;
      for (i = 0; i < str.size() - entry.size(); ) {
        if (EmdrMsgConsts::isOp(mode, (unsigned char)str[i])) {
//          int numParams = numOpParamWords((unsigned char)str[i]);
//          
//          newStr += str[i];
//          for (int j = 0; j < numParams; j++) {
//            newStr += str[i + 1 + j];
//          }
//          
//          ++i;
//          i += numParams;
          
//          newStr += str[i];
//          ++i;
//          continue;
          
          int numParams = EmdrMsgConsts::getOpArgsSize(mode, (unsigned char)str[i]);
          newStr += str[i++];
          for (int j = 0; j < numParams; j++) {
            newStr += str[i + j];
          }
          i += numParams;
          
          continue;
        }
        
        if (entry.compare(str.substr(i, entry.size())) == 0) {
          newStr += replacement;
          i += entry.size();
        }
        else {
          newStr += str[i];
          ++i;
        }
      }
      
      while (i < str.size()) newStr += str[i++];
      
      jt->str = newStr;
    }
  }
}

// FIXME: come now, explain to me why LOWERING the max recursion depth
// is INCREASING the efficiency of the compression.
// i've clearly screwed something up here.
void generateCompressionDictionary(
    EmdrScriptReader::NameToRegionMap& results,
    std::string outputDictFileName,
    int minLen = 2,
    int lenLimit = 4,
    bool recursive = true,
    int maxRecursionDepth = -1) {
  
  // TODO: if further compaction is desired, FF could be reserved for an
  // extended (multi-byte) compression sequence, where e.g. FF 80+ targets
  // additional entries. (which need to be at least 3 bytes each to be
  // efficient. would we need to rework things to check the efficiency
  // of assigning each command to a single vs. multi-byte sequence?)
  // but i don't believe we'll need such a scheme here, so i'm not planning
  // to bother.
  
  TBufStream dictOfs;
  std::unordered_map<int, int> recursionDepthMap;
  for (int i = 0; i < maxDictionarySymbols; i++) {
//    cerr << i << endl;
    UseCountTable useCountTable;
    addRegionsToUseCountTable(results, useCountTable,
      minLen, lenLimit, recursive);
    EfficiencyTable efficiencyTable;
    buildEfficiencyTable(useCountTable, efficiencyTable, recursionDepthMap,
      1, maxRecursionDepth);
    
//    std::cout << efficiencyTable.begin()->first << std::endl;
    
    // if no compressions are possible, give up
    if (efficiencyTable.empty()) break;
    
    std::string symToReplace = efficiencyTable.begin()->second;
    int symbol = i + textCharsEnd;
    
    int recursionDepth = -1;
    for (const auto c: symToReplace) {
      int val = (unsigned char)c;
/*      if (val >= textCharsEnd) {
        if (recursionDepthMap.find(val) == recursionDepthMap.end()) {
          recursionDepthMap[val] = 1;
        }
        else {
          ++(recursionDepthMap[val]);
        }
      }*/
//      std::cerr << "x: " << std::hex << val << std::endl;
      auto findIt = recursionDepthMap.find(val);
      if ((findIt != recursionDepthMap.end())
          && (findIt->second > recursionDepth)) {
        recursionDepth = findIt->second;
      }
    }
    ++recursionDepth;
    recursionDepthMap[symbol] = recursionDepth;
//    std::cerr << "x2: " << std::hex << recursionDepthMap[symbol] << std::endl;
    
    applyDictionaryEntry(efficiencyTable.begin()->second,
                         results,
                         std::string() + (char)symbol);
    
    // debug
    TBufStream temp;
    temp.writeString(efficiencyTable.begin()->second);
    temp.seek(0);
    std::cout << std::hex << i << " (" << recursionDepth << ")" << ": ";
    binToDcb(temp, cout);
//    std::cout << "\"";
//    while (!temp.eof()) {
//      std::cout << table.getEntry(temp.get());
//    }
//    std::cout << "\"" << std::endl;
    
    dictOfs.writeString(efficiencyTable.begin()->second);
    // FIXME: relies on 0 as fill char
    dictOfs.alignToBoundary(lenLimit - 1);
  }
  
/*  for (int i = 0; i < 0x80; i++) {
//    cerr << i << endl;
    UseCountTable useCountTable;
    addRegionsToUseCountTable(results, useCountTable, 3, 5, false);
    EfficiencyTable efficiencyTable;
    buildEfficiencyTable(useCountTable, efficiencyTable, 2);
    
//    std::cout << efficiencyTable.begin()->first << std::endl;
    
    // if no compressions are possible, give up
    if (efficiencyTable.empty()) break;
    
//    int symbol = i;
    int symbol1 = 0xFF;
    int symbol2 = i;
    applyDictionaryEntry(efficiencyTable.begin()->second,
                         results,
                         std::string() + (char)symbol1 + (char)symbol2);
    
    // debug
    TBufStream temp;
    temp.writeString(efficiencyTable.begin()->second);
    temp.seek(0);
    std::cout << std::hex << i << ": ";
    binToDcb(temp, cout);
//    std::cout << "\"";
//    while (!temp.eof()) {
//      std::cout << table.getEntry(temp.get());
//    }
//    std::cout << "\"" << std::endl;
    
    dictOfs.writeString(efficiencyTable.begin()->second);
  }*/
  
/*  for (int i = 0x80; i < 0x100; i++) {
//    cerr << i << endl;
    UseCountTable useCountTable;
    addRegionsToUseCountTable(results, useCountTable, 4, 5, true);
    EfficiencyTable efficiencyTable;
    buildEfficiencyTable(useCountTable, efficiencyTable, 2);
    
//    std::cout << efficiencyTable.begin()->first << std::endl;
    
    // if no compressions are possible, give up
    if (efficiencyTable.empty()) break;
    
//    int symbol = i;
    int symbol1 = 0xFF;
    int symbol2 = i;
    applyDictionaryEntry(efficiencyTable.begin()->second,
                         results,
                         std::string() + (char)symbol1 + (char)symbol2);
    
    // debug
    TBufStream temp;
    temp.writeString(efficiencyTable.begin()->second);
    temp.seek(0);
    std::cout << std::hex << i << ": ";
    binToDcb(temp, cout);
//    std::cout << "\"";
//    while (!temp.eof()) {
//      std::cout << table.getEntry(temp.get());
//    }
//    std::cout << "\"" << std::endl;
    
    dictOfs.writeString(efficiencyTable.begin()->second);
  }*/
  
//  dictOfs.save((outPrefix + "dictionary.bin").c_str());
  dictOfs.save(outputDictFileName.c_str());
}

// merge a set of NameToRegionMaps into a single NameToRegionMap
void mergeResultMaps(
    std::vector<EmdrScriptReader::NameToRegionMap*>& allSrcPtrs,
    EmdrScriptReader::NameToRegionMap& dst) {
  int targetOutputId = 0;
  for (std::vector<EmdrScriptReader::NameToRegionMap*>::iterator it
        = allSrcPtrs.begin();
       it != allSrcPtrs.end();
       ++it) {
    EmdrScriptReader::NameToRegionMap& src = **it;
    for (EmdrScriptReader::NameToRegionMap::iterator jt = src.begin();
         jt != src.end();
         ++jt) {
      if (jt->second.propertyIsTrue("uncompressible")) continue;
      dst[TStringConversion::intToString(targetOutputId++)] = jt->second;
    }
  }
}

// undo the effect of mergeResultMaps(), applying any changes made to
// the merged maps back to the separate originals
void unmergeResultMaps(
    EmdrScriptReader::NameToRegionMap& src,
    std::vector<EmdrScriptReader::NameToRegionMap*>& allSrcPtrs) {
  int targetInputId = 0;
  for (std::vector<EmdrScriptReader::NameToRegionMap*>::iterator it
        = allSrcPtrs.begin();
       it != allSrcPtrs.end();
       ++it) {
    EmdrScriptReader::NameToRegionMap& dst = **it;
    for (EmdrScriptReader::NameToRegionMap::iterator jt = dst.begin();
         jt != dst.end();
         ++jt) {
      if (jt->second.propertyIsTrue("uncompressible")) continue;
      jt->second = src[TStringConversion::intToString(targetInputId++)];
    }
  }
}

//==============================================================
// export functions
//==============================================================

void outputPrefixedStringInclude(std::ostream& includeOfs,
    std::string prefix, std::string name, std::string value) {
  includeOfs << ".define " << prefix << name
    << " \"" << value << "\""
    << std::endl;
}

void outputPrefixedNumInclude(std::ostream& includeOfs,
    std::string prefix, std::string name, int value) {
  if (value >= 0) {
    includeOfs << ".define " << prefix << name
      << " " << TStringConversion::intToString(value, TStringConversion::baseHex)
      << std::endl;
  }
  else {
    includeOfs << ".define " << prefix << name
      << " " << TStringConversion::intToString(value, TStringConversion::baseDec)
      << std::endl;
  }
}

void readScript(std::string filename, EmdrScriptReader::NameToRegionMap& dst,
                std::string localeId) {
  TBufStream ifs;
  ifs.open(filename.c_str());
  EmdrScriptReader(ifs, dst, localeId)();
}

void exportGenericString(EmdrScriptReader::ResultString& str,
                         std::string prefix, bool omitEmpty = false) {
  if (omitEmpty && (str.str.size() <= 0)) return;
  
  std::string outName = prefix + str.id + ".bin";
  TFileManip::createDirectoryForFile(outName);
  
  TBufStream ofs;
  ofs.writeString(str.str);
  
  if (!str.propertyIsTrue("noTerminator")) {
    ofs.writeu8(EmdrMsgConsts::opcode_end);
  }
  
  if (ofs.size() <= 0) return;
  
  ofs.save(outName.c_str());
}

void exportGenericRegion(EmdrScriptReader::ResultCollection& results,
                         std::string prefix, bool omitEmpty = false) {
  for (EmdrScriptReader::ResultCollection::iterator it = results.begin();
       it != results.end();
       ++it) {
//    if (it->str.size() <= 0) continue;
    EmdrScriptReader::ResultString& str = *it;
    exportGenericString(str, prefix, omitEmpty);
  }
}

/*void exportGenericSceneString(EmdrScriptReader::ResultString& str,
                         std::string prefix, bool omitEmpty = false) {
  if (omitEmpty && (str.str.size() <= 0)) return;
  
  std::string outName = prefix + str.id + ".bin";
  TFileManip::createDirectoryForFile(outName);
  
  TBufStream ofs;
  ofs.writeString(str.str);
  
  if (!str.propertyIsTrue("noTerminator")) {
    ofs.writeu8(0xFF);
  }
  
  if (ofs.size() <= 0) return;
  
  ofs.save(outName.c_str());
}

void exportGenericSceneRegion(EmdrScriptReader::ResultCollection& results,
                         std::string prefix, bool omitEmpty = false) {
  for (EmdrScriptReader::ResultCollection::iterator it = results.begin();
       it != results.end();
       ++it) {
//    if (it->str.size() <= 0) continue;
    EmdrScriptReader::ResultString& str = *it;
    exportGenericSceneString(str, prefix, omitEmpty);
  }
}*/

void exportGenericRegionWithIncludes(
    EmdrScriptReader::ResultCollection& results,
    std::string prefix,
    std::ostream& includeOfs, std::string mapIncNameStr,
    std::string nameSuffix) {
  exportGenericRegion(results, prefix);
  
  int index = 0;
  for (auto& str: results) {
    outputPrefixedStringInclude(includeOfs, mapIncNameStr,
      nameSuffix + TStringConversion::intToString(index++),
      prefix + str.id + ".bin");
  }
}

void exportGenericRegionMap(EmdrScriptReader::NameToRegionMap& results,
                         std::string prefix) {
  for (auto it: results) {
    exportGenericRegion(it.second.strings, prefix);
  }
}

std::string strIdToLabel(std::string str) {
  for (auto& c: str) if (c == '-') c = '_';
  return str;
}

/*void exportMainTextOverwriteInclude(EmdrScriptReader::ResultCollection& results,
                         std::string outPrefix) {
  std::ostringstream overwriteOss;
  std::ostringstream dataOss;
  
  int overwriteSectionNum = 0;
  for (auto& str: results) {
//    if (it->str.size() <= 0) continue;
    
    int origPos = str.originalOffset;
    std::string labelName = strIdToLabel(str.id);
    
    TBufStream data;
    data.writeString(str.str);
    if (!str.propertyIsTrue("noTerminator")) {
      data.writeu8(EmdrMsgConsts::opcode_end);
    }
    data.seek(0);
    
    if (data.size() <= 0) continue;
    
    overwriteOss << ".section \"maintext overwrite include "
      << overwriteSectionNum
      << "\" BANK metabank_maintext SLOT 0"
      << " ORGA " << getHexWordNumStr(origPos + 0x4000)
      << " FORCE" << std::endl;
    overwriteOss << "  text_jumpToPossiblyNewLoc"
      << " " << labelName
      << std::endl;
    overwriteOss << ".ends" << std::endl;
    overwriteOss << std::endl;
    
    dataOss << "makeSemiSuperfreeSection \"maintext data include "
      << overwriteSectionNum
      << "\""
      << ",metabank_newtext,metabank_maintext"
      << std::endl;
    dataOss << "  " << labelName << ":" << std::endl;
    
    binToDcb(data, dataOss);
    dataOss << ".ends" << std::endl;
    dataOss << std::endl;
    
    ++overwriteSectionNum;
  }
  
  {
    TBufStream ofs;
    ofs.writeString(overwriteOss.str());
    std::string outName(outPrefix + "_overwrite.inc");
    TFileManip::createDirectoryForFile(outName);
    ofs.save(outName.c_str());
  }
  
  {
    TBufStream ofs;
    ofs.writeString(dataOss.str());
    std::string outName(outPrefix + "_data.inc");
    TFileManip::createDirectoryForFile(outName);
    ofs.save(outName.c_str());
  }
}*/

void mergeIntoRegion(EmdrScriptReader::ResultRegion& dst,
                     const EmdrScriptReader::ResultRegion& src) {
  for (const auto& str: src.strings) {
    dst.strings.push_back(str);
  }
}

void mergeIntoRegionIfExists(EmdrScriptReader::ResultRegion& dst,
                             const EmdrScriptReader::NameToRegionMap& regions,
                             std::string regionName) {
  auto findIt = regions.find(regionName);
  if (findIt == regions.end()) return;
  mergeIntoRegion(dst, findIt->second);
}

void exportMapDynamicSizingInclude(EmdrMapBlock& mapBlock, int mapNum,
    std::string filename) {
  TFileManip::createDirectoryForFile(filename);
  std::ofstream ofs(filename.c_str());
  
  BlackT::TArray<BlackT::TByte> chunk_indexAndScripts;
  TBufStream ifs;
  ifs.write((char*)mapBlock.chunk_indexAndScripts.data(),
    mapBlock.chunk_indexAndScripts.size());
  TStringSearchResultList results = TStringSearch::searchFullStream(ifs,
    "D5 1A E0 16 A1");
  
  for (const auto& result: results) {
//    if ((mapNum == 0x18)) continue;
    // HACK: nanai village medicine seller.
    // dynamic sizing is inexplicably breaking this one box and i don't feel
    // like spending more time on it than i have to.
    if ((mapNum == 0x18)
        && (
        (result.offset == (0x3650 - 3))
        || (result.offset == (0x3637 - 3))
        )
        ) continue;
    else if ((mapNum == 0x1B)
        && (
        // yaman grave
        (result.offset == (0x3642 - 3))
        )
        ) continue;
    
    int basePos = result.offset;
    ifs.seek(basePos - 1);
    int prevByte = ifs.readu8();
    int h = -1;
    if ((prevByte >= 0xC0) && (prevByte <= 0xCD)) {
      // op: push nybble
      h = prevByte & 0x0F;
    }
    else {
      ifs.seek(basePos - 2);
      prevByte = ifs.readu8();
      // op: push byte
      if (prevByte == 0xCE) {
        h = ifs.readu8();
      }
    }
    
    // not a valid sequence
    if (h < 0) continue;
    // tall enough for more than one line
    if (h >= 5) continue;
    
    ofs << "  overwriteMapDynamicBox activeMapScriptMetabank,"
      << as2bHexPrefix(basePos + 3) << std::endl;
  }
}

void regenMapStringTables(EmdrScriptReader::NameToRegionMap& input,
    int mapNum, std::string mapFileDir, std::string outPrefix) {
  std::string mapId = std::string("map") + as1bHex(mapNum);
  std::string mapInputPath = mapFileDir + mapId + "/";
  EmdrMapBlock mapBlock;
  mapBlock.load(mapInputPath);
  
  {
    for (int i = 0; i < mapBlock.textTables.size(); i++) {
      std::string regionName = std::string("map") + "_" + as1bHex(mapNum)
        + "_table_" + as1bHex(i);
      const EmdrScriptReader::ResultRegion& region = input.at(regionName);
      
/*      std::string stringBaseId = std::string("map") + "-" + as1bHex(mapNum)
        + "-table-" + as1bHex(i);
      
      int stringId = 0;
      while (true) {
        std::string targetStrId = stringBaseId + "-" + as2bHex(stringId);
        
        
        
        ++stringId;
      }*/
      
      TBufStream ofs;
      for (const auto& item: region.strings) {
        ofs.writeString(item.str);
        ofs.put(0x00);
      }
      
      ofs.seek(0);
      mapBlock.textTables[i].resize(ofs.size());
      ofs.read((char*)mapBlock.textTables[i].data(), ofs.size());
    }
  }
  
  // HACK: doesn't really belong here, but has to happen
  exportMapDynamicSizingInclude(mapBlock,
    mapNum,
    std::string("asm/gen/map_script/dynamic_window_overwrites_")
      + as1bHex(mapNum)
      + ".inc");
  
  mapBlock.save(mapInputPath);
}
  
void exportAsmStringUnbackground(EmdrScriptReader::ResultRegion& region,
    std::string outFileName, std::string targetMetabankName,
    int bankOffset, int loadAddr) {
  
  std::ostringstream oss;
  
  for (const auto& item: region.strings) {
    int mappedAddr = (item.originalOffset - (bankOffset * 0x2000));
    if (mappedAddr < 0) {
      throw TGenericException(T_SRCANDLINE,
                              "exportAsmUnbackground()",
                              "bad offset");
    }
    mappedAddr += loadAddr;
    
    oss << "  unbackgroundMetabank \"" << targetMetabankName << "\""
      << "," << as2bHexPrefix(mappedAddr)
      << "," << as2bHexPrefix(mappedAddr + item.originalSize - 1)
      << std::endl;
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}
  
void exportAsmStringTable(EmdrScriptReader::ResultRegion& region,
    std::string outFileName, std::string labelPrefix = "") {
  
  std::ostringstream oss;
  
  for (const auto& item: region.strings) {
/*    int mappedAddr = (item.originalOffset - (bankOffset * 0x2000));
    if (mappedAddr < 0) {
      throw TGenericException(T_SRCANDLINE,
                              "exportAsmUnbackground()",
                              "bad offset");
    }
    mappedAddr += loadAddr;
    
    oss << "  unbackgroundMetabank \"" << targetMetabankName << "\""
      << "," << as2bHexPrefix(mappedAddr)
      << "," << as2bHexPrefix(mappedAddr + item.originalSize - 1)
      << std::endl;*/
    TBufStream ofs;
    ofs.writeString(item.str);
    ofs.put(0x00);
    ofs.seek(0);
    
    oss << "  " << labelPrefix << strIdToLabel(item.id) << ":" << std::endl;
    binToDcb(ofs, oss);
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}
  
void exportAsmStringGenerator(EmdrScriptReader::ResultRegion& region,
    std::string outFileName, std::string targetMetabankName,
    std::string labelPrefix = "") {
  
  std::ostringstream oss;
  
  int num = 0;
  for (const auto& item: region.strings) {
    TBufStream ofs;
    ofs.writeString(item.str);
    ofs.put(0x00);
    ofs.seek(0);
    
    oss << ".section \"" << targetMetabankName << " hardcoded strings "
      << num
      << "\""
      << " BANK metabank_" << targetMetabankName << " FREE" << std::endl;
    
    oss << "  " << labelPrefix << strIdToLabel(item.id) << ":" << std::endl;
    binToDcb(ofs, oss);
    
    oss << ".ends" << std::endl;
    
    ++num;
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}
  
void exportAsmStringOverwrite(EmdrScriptReader::ResultRegion& region,
    std::string outFileName, std::string targetMetabankName,
    int bankOffset, int loadAddr) {
  
  std::ostringstream oss;
  
  for (const auto& item: region.strings) {
    int num = 0;
    while (true) {
      std::string name = std::string("hardcoded_ref_")
        + TStringConversion::intToString(num);
      if (!item.hasProperty(name)) break;
      
      int rawOffset = TStringConversion::stringToInt(
        item.properties.at(name));
      int mappedAddr = (rawOffset - (bankOffset * 0x2000));
      if (mappedAddr < 0) {
        throw TGenericException(T_SRCANDLINE,
                                "exportAsmStringOverwrite()",
                                "bad offset");
      }
      mappedAddr += loadAddr;
      
      oss << "  rewriteStringPtr metabank_" << targetMetabankName
        << "," << as2bHexPrefix(mappedAddr)
        << "," << strIdToLabel(item.id)
        << std::endl;
      
      ++num;
    }
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}

void exportStringTableAsmData(EmdrScriptReader::ResultRegion& region,
    std::string outFileBase, std::string targetMetabankName,
    int bankOffset, int loadAddr) {
  exportAsmStringUnbackground(region,
    std::string("asm/gen/unbg/") + outFileBase + ".inc",
    targetMetabankName, bankOffset, loadAddr);
  exportAsmStringTable(region,
    std::string("asm/gen/strtbl/") + outFileBase + ".inc");
}

void exportHardcodedSectionAsmData(EmdrScriptReader::ResultRegion& region,
    std::string outFileBase, std::string targetMetabankName,
    int bankOffset, int loadAddr) {
  exportAsmStringUnbackground(region,
    std::string("asm/gen/unbg/") + outFileBase + "_strings_hardcoded.inc",
    targetMetabankName, bankOffset, loadAddr);
  exportAsmStringGenerator(region,
    std::string("asm/gen/string_sets/") + outFileBase + "_strings_hardcoded.inc",
    targetMetabankName);
  exportAsmStringOverwrite(region,
    std::string("asm/gen/string_overwrites/") + outFileBase + "_strings_hardcoded.inc",
    targetMetabankName, bankOffset, loadAddr);
//  exportAsmStringTable(region,
//    std::string("asm/gen/strtbl/") + outFileBase + ".inc");
}





//==============================================================
// main
//==============================================================

int main(int argc, char* argv[]) {
  if (argc < 4) {
    cout << "Emerald Dragon (PCE) script builder" << endl;
    cout << "Usage: " << argv[0] << " [inprefix] [outprefix] [locale]"
      << endl;
    return 0;
  }
  
//  string infile(argv[1]);
  string inPrefix(argv[1]);
  string outPrefix(argv[2]);
  string localeId(argv[3]);

//  tableStd.readUtf8("table/emdr_en.tbl");
  
  //=====
  // read script
  //=====
  
  EmdrScriptReader::NameToRegionMap scriptResults;
  
  readScript((inPrefix + "spec.txt"), scriptResults, localeId);
  
  auto sceneBlockIds = EmdrMsgConsts::getSceneBlockIds();
  
  //=====
  // HACK: need uncompressed subtitle files for prerendering some lines
  //=====
  
  for (auto id: sceneBlockIds) {
    int sectorNum = (id * 0x80) + 2;
    std::string sectorNumStr = asHex(sectorNum);
    std::string sceneIdStr = std::string("scene_") + sectorNumStr;
    
    exportGenericRegion(scriptResults.at(sceneIdStr).strings,
      outPrefix
      + "scene_uncompressed/"
//      + sceneIdStr
      + "/", true);
  }
  
  //=====
  // read files to be updated
  //=====
  
/*  TBufStream isoIfs;
  isoIfs.open("tenma_02_build.iso");
  
  TBufStream battleIfs;
  battleIfs.open("out/base/battle_1D.bin");*/
  
  // HACK: retroactively flag scene subtitles as uncompressible at build time,
  // because it's easier than building this functionality into the script
  // generator system
  // (now using compression for subtitles, so this isn't needed)
/*  for (auto id: sceneBlockIds) {
    int sectorNum = (id * 0x80) + 2;
    std::string sectorNumStr = asHex(sectorNum);
    std::string sceneIdStr = std::string("scene_") + sectorNumStr;
    
    for (auto& item: scriptResults.at(sceneIdStr).strings) {
      item.isNotCompressible = 1;
    }
  }*/
  
  // HACK
/*  for (auto& item: scriptResults.at("credits").strings) {
    item.isNotCompressible = 1;
  }
  
  for (auto& item: scriptResults.at("slot_bank69_ptrtable_0x2B80").strings) {
    item.isNotCompressible = 1;
  }*/
  
  // i wrote this code so long ago i don't even remember the helpful features
  // i added for things like this
  scriptResults.at("credits")
    .properties["uncompressible"] = "1";
  scriptResults.at("slot_bank69_ptrtable_0x2B80")
    .properties["uncompressible"] = "1";
  
  //=====
  // compress main
  //=====
  
  // temporary; these are compressed separately with a simpler method
  // FIXME: this actually worsens the compression ratio of the other parts
  // of the game! how??
  for (auto& item: scriptResults) {
    if ((item.second.metaRegion.compare("scene") == 0)
        || (item.second.metaRegion.compare("scene_game") == 0)
        || (item.second.metaRegion.compare("mbman") == 0)
        || (item.second.metaRegion.compare("error") == 0)) {
//      std::cout << item.first << std::endl;
      item.second.properties["uncompressible"] = "1";
    }
  }
  
  {
    EmdrScriptReader::NameToRegionMap allStrings;
    
    std::vector<EmdrScriptReader::NameToRegionMap*> allSrcPtrs;
    allSrcPtrs.push_back(&scriptResults);
    
    // merge everything into one giant map for compression
    mergeResultMaps(allSrcPtrs, allStrings);
    
    #if USE_CACHED_DICTIONARY_IF_AVAILABLE
    if (TFileManip::fileExists(outPrefix + "script_dictionary.bin")) {
      TBufStream dictIfs;
      dictIfs.open((outPrefix + "script_dictionary.bin").c_str());
      
      int index = 0;
      while (!dictIfs.eof()) {
        int symbol = index + textCharsEnd;
        std::string srcStr;
        for (int i = 0; i < 4; i++) {
          char next = dictIfs.get();
          if (next != 0x00) srcStr += next;
        }
        applyDictionaryEntry(srcStr,
                             allStrings,
                             std::string() + (char)symbol);
        ++index;
      }
    }
    else {
    #endif
      {
        // compress
        generateCompressionDictionary(
          allStrings, outPrefix + "script_dictionary.bin",
          2, 5, true, 1);
      }
    #if USE_CACHED_DICTIONARY_IF_AVAILABLE
    }
    #endif
    
    // restore results from merge back to individual containers
    unmergeResultMaps(allStrings, allSrcPtrs);
  }
  
  //=====
  // compress simple
  //=====
  
  {
    EmdrScriptReader::NameToRegionMap allStrings;
    
    for (auto& item: scriptResults) {
      if ((item.second.metaRegion.compare("scene") == 0)
          || (item.second.metaRegion.compare("mbman") == 0)
          || (item.second.metaRegion.compare("error") == 0)) {
        item.second.properties["uncompressible"] = "0";
        allStrings[item.first] = item.second;
//        std::cout << item.first << std::endl;
      }
    }
    
//    std::vector<EmdrScriptReader::NameToRegionMap*> allSrcPtrs;
//    allSrcPtrs.push_back(&scriptResults);
    
    // merge everything into one giant map for compression
//    mergeResultMaps(allSrcPtrs, allStrings);
    
    {
      // compress
      generateCompressionDictionary(
        allStrings, outPrefix + "script_dictionary_2b.bin",
        2, 3, false);
    }
    
    // restore results from merge back to individual containers
//    unmergeResultMaps(allStrings, allSrcPtrs);
    
    for (auto& item: scriptResults) {
      if ((item.second.metaRegion.compare("scene") == 0)
          || (item.second.metaRegion.compare("mbman") == 0)
          || (item.second.metaRegion.compare("error") == 0)
          ) {
        item.second = allStrings.at(item.first);
      }
    }
  }
  
  //=========================
  // export
  //=========================
  
  //=====
  // maps
  //=====
  
  // valid maps are 0x02-0x1D and 0x50-0x53
  for (int i = 2; ; ) {
    regenMapStringTables(scriptResults, i, "out/maps/", outPrefix);
    
    if (i == 0x1D) i = 0x50;
    else if (i == 0x53) break;
    else ++i;
  }
  
  //=====
  // game
  //=====
  
  exportStringTableAsmData(scriptResults.at("game_bank69_table_0x3AD6"),
    "game_bank69_table_0x3AD6",
    "game_bank69", 0x69 - 0x68, 0x6000);
  exportStringTableAsmData(scriptResults.at("game_bank6A_table_0x442C"),
    "game_bank6A_table_0x442C",
    "game_bank6A", 0x6A - 0x68, 0x6000);
  exportStringTableAsmData(scriptResults.at("game_bank71_table_0x12595"),
    "game_bank71_table_0x12595",
    "game_bank71", 0x71 - 0x68, 0x6000);
  exportStringTableAsmData(scriptResults.at("game_bank71_table_0x13090"),
    "game_bank71_table_0x13090",
    "game_bank71", 0x71 - 0x68, 0x6000);
  
  exportHardcodedSectionAsmData(scriptResults.at("game_bank69"),
    "game_bank69",
    "game_bank69", 0x69 - 0x68, 0x6000);
  exportHardcodedSectionAsmData(scriptResults.at("game_bank6A"),
    "game_bank6A",
    "game_bank6A", 0x6A - 0x68, 0x6000);
  exportHardcodedSectionAsmData(scriptResults.at("game_bank6B"),
    "game_bank6B",
    "game_bank6B", 0x6B - 0x68, 0x6000);
  exportHardcodedSectionAsmData(scriptResults.at("game_bank6C"),
    "game_bank6C",
    "game_bank6C", 0x6C - 0x68, 0x6000);
  exportHardcodedSectionAsmData(scriptResults.at("game_bank6D"),
    "game_bank6D",
    "game_bank6D", 0x6D - 0x68, 0x6000);
  exportHardcodedSectionAsmData(scriptResults.at("game_bank6E"),
    "game_bank6E",
    "game_bank6E", 0x6E - 0x68, 0x6000);
  exportHardcodedSectionAsmData(scriptResults.at("game_bank6F"),
    "game_bank6F",
    "game_bank6F", 0x6F - 0x68, 0x6000);
  exportHardcodedSectionAsmData(scriptResults.at("game_bank70"),
    "game_bank70",
    "game_bank70", 0x70 - 0x68, 0x6000);
  exportHardcodedSectionAsmData(scriptResults.at("game_bank73"),
    "game_bank73",
    "game_bank73", 0x73 - 0x68, 0x6000);
  
  //=====
  // mbman
  //=====
  
  exportStringTableAsmData(scriptResults.at("mbman_bank69_table_0x3D89"),
    "mbman_bank69_table_0x3D89",
    "mbman_bank69", 0x69 - 0x68, 0x6000);
  exportStringTableAsmData(scriptResults.at("mbman_bank6A_table_0x5967"),
    "mbman_bank6A_table_0x5967",
    "mbman_bank6A", 0x6A - 0x68, 0x6000);
  exportStringTableAsmData(scriptResults.at("mbman_bank6A_table_0x5A9A"),
    "mbman_bank6A_table_0x5A9A",
    "mbman_bank6A", 0x6A - 0x68, 0x6000);
  
  exportHardcodedSectionAsmData(scriptResults.at("mbman_bank68"),
    "mbman_main",
    "mbman_main", 0x68 - 0x68, 0x4000);
  exportHardcodedSectionAsmData(scriptResults.at("mbman_bank6A"),
    "mbman_bank6A",
    "mbman_bank6A", 0x6A - 0x68, 0x6000);
  
  //=====
  // error
  //=====
  
  exportStringTableAsmData(scriptResults.at("error_bank68_table_0x1B00"),
    "error_bank68_table_0x1B00",
    "error_main", 0x68 - 0x68, 0x4000);
  
  //=====
  // slot
  //=====
  
  exportGenericRegion(scriptResults.at("slot_bank69_ptrtable_0x2B80").strings,
    outPrefix
    + "slot_strings/"
//      + sceneIdStr
    , false);
  
  //=====
  // game new
  //=====
  
  exportGenericRegion(scriptResults.at("game_new").strings,
    outPrefix
    + "game_new/"
    , false);
  
  //=====
  // game scenes
  //=====
  
  for (auto& item: scriptResults) {
    if ((item.second.metaRegion.compare("scene_game") == 0)) {
//      int sectorNum = (id * 0x80) + 2;
//      std::string sectorNumStr = asHex(sectorNum);
//      std::string sceneIdStr = std::string("scene_") + sectorNumStr;
      
      exportGenericRegion(item.second.strings,
        outPrefix
        + "scene_game/"
  //      + sceneIdStr
        , true);
    }
  }
  
  //=====
  // scenes
  //=====
  
  for (auto id: sceneBlockIds) {
    int sectorNum = (id * 0x80) + 2;
    std::string sectorNumStr = asHex(sectorNum);
    std::string sceneIdStr = std::string("scene_") + sectorNumStr;
    
    exportGenericRegion(scriptResults.at(sceneIdStr).strings,
      outPrefix
      + "scene/"
//      + sceneIdStr
      , true);
  }
  
  //=====
  // credits
  //=====
  
  exportGenericRegion(scriptResults.at("credits").strings,
    "out/script/credits/");
  
//  exportAsmStringTable(scriptResults.at("game_bank69_table_0x3AD6"),
//    "asm/gen/stringtables/"
  
/*  exportMainTextOverwriteInclude(scriptResults.at("main").strings,
    "asm/gen/maintext");
  
  exportGenericRegion(scriptResults.at("bank01").strings,
    "out/script/bank01/");
  
  exportGenericRegion(scriptResults.at("specialname").strings,
    "out/script/specialname/");
  
  exportGenericRegion(scriptResults.at("names").strings,
    "out/script/names/");
  
  exportGenericRegion(scriptResults.at("credits").strings,
    "out/script/credits/");
  
  exportGenericRegion(scriptResults.at("new").strings,
    "out/script/new/");*/
  
  //=========================
  // export sizing info
  //=========================
  
  // FIXME: generating a 1MB+ file with tens of thousands of assembler defines,
  // out of which we might use maybe a few dozen, is a bit ridiculous.
  // but it gets the job done the fastest, which is what i'm mostly concerned
  // with.
  {
    std::string outName("asm/gen/stringsizes.inc");
    TFileManip::createDirectoryForFile(outName);
    
//    std::ofstream ofs(outName.c_str());
    TBufStream ofs;
    
    for (const auto& region: scriptResults) {
      for (const auto& string: region.second.strings) {
        std::string id = string.id;
        
        // replace hyphens with underscores to form valid names for assembler
        for (char& c: id) { if (c == '-') c = '_'; }
        
        if (string.hasProperty("GREATESTXEXTENT")) {
          int val = TStringConversion::stringToInt(
            string.properties.at("GREATESTXEXTENT"));
          ofs.writeString(std::string(".define ")
            + id
            + "_staticWidth "
            + TStringConversion::intToString(val)
            + "\n");
        }
        
        if (string.hasProperty("GREATESTYEXTENT")) {
          int val = TStringConversion::stringToInt(
            string.properties.at("GREATESTYEXTENT")) + 1;
          ofs.writeString(std::string(".define ")
            + id
            + "_staticHeight "
            + TStringConversion::intToString(val)
            + "\n");
        }
      }
    }
    
    ofs.save(outName.c_str());
  }
  
  return 0;
}

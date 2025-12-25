#include "emdr/EmdrScriptGenStream.h"
#include "emdr/EmdrMsgConsts.h"
#include "emdr/EmdrMsgDism.h"
#include "emdr/EmdrMsgDismException.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TOfstream.h"
#include "util/TParse.h"
#include "util/TStringSearch.h"
#include "util/TJson.h"
#include "util/TFileManip.h"
#include <map>
#include <vector>
#include <iostream>

using namespace BlackT;

namespace Pce {


EmdrScriptGenStreamEntry::EmdrScriptGenStreamEntry()
  : type(type_none),
    offset(-1),
    size(-1),
    mayNotExist(false) { }

EmdrScriptGenStream::EmdrScriptGenStream() {
  // HACK
  readTableIfExists("table/orig/emdr_12x16.tbl", table_12x16_raw);
  readTableIfExists("table/orig/emdr_8x16.tbl", table_8x16_raw);
  readTableIfExists("table/orig/emdr_8x8.tbl", table_8x8_raw);
  readTableIfExists("table/orig/emdr_12x16_prep.tbl", table_12x16_prep);
  readTableIfExists("table/orig/emdr_8x16_prep.tbl", table_8x16_prep);
  readTableIfExists("table/orig/emdr_8x8_prep.tbl", table_8x8_prep);
  readTableIfExists("table/orig/emdr_1bsjis_hiragana.tbl",
    table_1bsjis_hiragana);
  readTableIfExists("table/orig/emdr_1bsjis_katakana.tbl",
    table_1bsjis_katakana);
  readTableIfExists("table/orig/emdr_2bsjis_hiraganaToKatakana.tbl",
    table_2bsjis_hiraganaToKatakana);
  readTableIfExists("table/orig/emdr_2bsjis_katakanaToHiragana.tbl",
    table_2bsjis_katakanaToHiragana);
}

void EmdrScriptGenStream::exportToSheet(
    EmdrTranslationSheet& dst,
    std::ostream& ofs,
    std::string idPrefix) const {
  
//  int strNum = 0;
  int currentW = -1;
  int currentH = -1;
  std::string currentBook = "";
  std::string currentChapter = "";
  std::string currentPage = "";
  std::string currentFont = "";
  bool failOnYOverflow = false;
  for (unsigned int i = 0; i < entries.size(); i++) {
    const EmdrScriptGenStreamEntry& item = entries[i];
    
    if ((item.type == EmdrScriptGenStreamEntry::type_string)
        ) {
      std::string idString = idPrefix
//          + TStringConversion::intToString(strNum)
//          + "-"
        + TStringConversion::intToString(entries[i].offset,
            TStringConversion::baseHex);
      if (!item.idOverride.empty()) idString = item.idOverride;
      
      BlackT::TJson extraParams;
      extraParams.type = BlackT::TJson::type_object;
      
      ofs << "#STARTSTRING("
        << "\"" << idString << "\""
        << ")" << std::endl;
      
      if (item.offset != -1) {
        ofs << "#SETORIGINALPOS("
          << TStringConversion::intToString(item.offset,
              TStringConversion::baseHex)
          << ", "
          << TStringConversion::intToString(item.size,
              TStringConversion::baseHex)
          << ")" << std::endl;
      }
      
      extraParams.content_object["stringProperties"].type
        = BlackT::TJson::type_object;
      for (const auto& propertyPair: item.propertyMap) {
        ofs << "#SETSTRINGPROPERTY("
          << "\"" << propertyPair.first << "\""
          << ", \"" << propertyPair.second << "\""
          << ")"
          << std::endl;
        
        extraParams.content_object["stringProperties"]
          .content_object[propertyPair.first] = propertyPair.second;
      }
      
      std::string notes = "";
      {
        auto findIt = item.propertyMap.find("autonotes");
        if (findIt != item.propertyMap.end()) {
          notes = findIt->second;
        }
      }
      
      BlackT::TJson extraData;
      extraData.type = BlackT::TJson::type_object;
      
      extraData.content_object["book"]
        = BlackT::TJson(currentBook);
      extraData.content_object["chapter"]
        = BlackT::TJson(currentChapter);
      extraData.content_object["page"]
        = BlackT::TJson(currentPage);
      extraData.content_object["canon_width"]
        = BlackT::TJson(currentW);
      extraData.content_object["canon_height"]
        = BlackT::TJson(currentH);
      extraData.content_object["canon_font"]
        = BlackT::TJson(currentFont);
      extraData.content_object["canon_fail_on_y_overflow"]
        = BlackT::TJson(failOnYOverflow ? 1 : 0);
      extraData.content_object["extra_params"]
        = extraParams;
      
      if (item.subStrings.empty()) {
        dst.addStringEntry(
          idString, item.content, "", "", item.translationPlaceholder,
          notes, extraData);
        if (item.mayNotExist)
          ofs << "#IMPORTIFEXISTS(\"";
        else
          ofs << "#IMPORT(\"";
        
        ofs << idString << "\")" << std::endl;
      }
      else {
        for (int i = 0; i < item.subStrings.size(); i++) {
          const EmdrSubString& subItem = item.subStrings[i];
          
          if (!subItem.visible) {
            ofs << subItem.content << std::endl;
            continue;
          }
          
          // TODO: it may be better to just add an [img] tag or something to the
          // notes and separately upload the images rather than go through the
          // whole backend with the raw portrait IDs
/*          if (subItem.portrait != -1) {
            extraData.content_object["portrait"]
              = BlackT::TJson(subItem.portrait);
            dst.addInlineCommentEntry(
              std::string("[img]proj/emdr/images/portrait_")
              + TStringConversion::intToString(subItem.portrait,
                  TStringConversion::baseHex)
              + ".png[/img]");
          }
          else {
//            auto findIt = extraData.content_object.find("portrait");
//            if (findIt != extraData.content_object.end())
//              extraData.content_object.erase(findIt);
            extraData.content_object.erase("portrait");
          }*/
          
          BlackT::TJson localExtraData = extraData;
          for (const auto& item: subItem.properties) {
            localExtraData.content_object["extra_params"]
              .content_object["stringProperties"]
              .content_object[item.first] = item.second;
          }
          
          if (currentW == -1) {
            // HACK: if width is not explicitly set, assume a default value.
            // this will only be used in the preview tool; final output will not
            // actually be wrapped (wrapping is done dynamically at runtime).
            // if string is flagged as having a nametag, use the "portrait box"
            // width of 140 pixels; otherwise, use the "full box" width of
            // 228 pixels.
            // there are plenty of exceptions to this, but the dynamic wrapping
            // means we don't have to be all that exact.
            const auto findIt = subItem.properties.find("hasPortraitNametag");
            if ((findIt != subItem.properties.end())
                && (TStringConversion::stringToInt(findIt->second) != 0)) {
//              localExtraData.content_object["canon_width"]
//                = BlackT::TJson(140);
              localExtraData.content_object["canon_width"]
                = BlackT::TJson(144);
            }
            else {
              localExtraData.content_object["canon_width"]
                = BlackT::TJson(224);
            }
          }
          
/*          {
            auto findIt = subItem.properties.find("indentation");
            if (findIt != subItem.properties.end()) {
              if (findIt->second.compare("firstLine") == 0) {
                ofs << "#SETAUTOINDENT(\"firstLine\")" << std::endl;
              }
              else if (findIt->second.compare("allLines") == 0) {
                ofs << "#SETAUTOINDENT(\"allLines\")" << std::endl;
              }
              else if (findIt->second.compare("allNonFirstLines") == 0) {
                ofs << "#SETAUTOINDENT(\"allNonFirstLines\")" << std::endl;
              }
              else {
                throw TGenericException(T_SRCANDLINE,
                                        "EmdrScriptGenStream::exportToSheet()",
                                        std::string("Unknown indentation mode: ")
                                          + findIt->second);
              }
            }
            else {
              ofs << "#SETAUTOINDENT(\"none\")" << std::endl;
            }
          }*/
          
          std::string subId = idString
            + "_" + TStringConversion::intToString(i);
          dst.addStringEntry(
            subId, subItem.content, subItem.prefix, subItem.suffix,
            subItem.translationPlaceholder,
            notes, localExtraData);
          
          if (item.mayNotExist)
            ofs << "#IMPORTIFEXISTS(\"";
          else
            ofs << "#IMPORT(\"";
          ofs << subId << "\")" << std::endl;
        }
      }
      
      ofs << "#ENDSTRING()" << std::endl;
      ofs << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setRegion) {
      ofs << "#STARTREGION("
        << "\"" << item.content << "\""
        << ")" << std::endl;
      ofs << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setMetaRegion) {
      ofs << "#STARTMETAREGION("
        << "\"" << item.content << "\""
        << ")" << std::endl;
      ofs << std::endl;
    }
/*    else if (item.type == EmdrScriptGenStreamEntry::type_setNotCompressible) {
      ofs << "#SETNOTCOMPRESSIBLE("
        << (item.notCompressible ? 1 : 0)
        << ")" << endl;
      ofs << endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_addOverwrite) {
      ofs << "#ADDOVERWRITE("
        << TStringConversion::intToString(item.offset,
          TStringConversion::baseHex)
        << ")" << endl;
      ofs << endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_genericLine) {
      ofs << item.content << endl;
      ofs << endl;
    } */
    else if (item.type == EmdrScriptGenStreamEntry::type_comment) {
      dst.addCommentEntry(item.content);
      
      ofs << "//===================================" << std::endl;
      ofs << "// " << item.content << std::endl;
      ofs << "//===================================" << std::endl;
      ofs << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_smallComment) {
      dst.addSmallCommentEntry(item.content);
      
      ofs << "//=====" << std::endl;
      ofs << "// " << item.content << std::endl;
      ofs << "//=====" << std::endl;
      ofs << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_marker) {
      dst.addMarkerEntry(item.content);
      
      ofs << "// === MARKER: " << item.content << std::endl;
      ofs << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_genericLine) {
      ofs << item.content << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setRegionProp) {
      ofs << "#SETREGIONPROPERTY("
        << "\"" << item.propName << "\""
        << ", \"" << item.propValue << "\""
        << ")"
        << std::endl << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setStringProp) {
      ofs << "#SETSTRINGPROPERTY("
        << "\"" << item.propName << "\""
        << ", \"" << item.propValue << "\""
        << ")"
        << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setSize) {
      ofs << "#SETSIZE("
        << item.w
        << ", "
        << item.h
        << ")"
        << std::endl;
      currentW = item.w;
      currentH = item.h;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_addFreeSpace) {
      ofs << "#ADDFREESPACE("
        << TStringConversion::intToString(item.offset,
            TStringConversion::baseHex)
        << ", "
        << TStringConversion::intToString(item.size,
            TStringConversion::baseHex)
        << ")"
        << std::endl;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setBook) {
      dst.addSetBookEntry(item.content, item.name);
      
      currentBook = item.content;
      currentChapter = "";
      currentPage = "";
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setChapter) {
      if (currentBook.empty()) {
        throw TGenericException(T_SRCANDLINE,
                                    "EmdrScriptGenStream::exportToSheet()",
                                    "Set chapter of null book");
      }
      
//      dst.addCommentEntry(item.name);
      dst.addSetChapterEntry(item.content, item.name);
      
      ofs << "//===================================" << std::endl;
      ofs << "// " << item.name << std::endl;
      ofs << "//===================================" << std::endl;
      ofs << std::endl;
      
      currentChapter = item.content;
      currentPage = "";
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setPage) {
      if (currentChapter.empty()) {
        throw TGenericException(T_SRCANDLINE,
                                    "EmdrScriptGenStream::exportToSheet()",
                                    "Set page of null chapter");
      }
      else if (currentBook.empty()) {
        throw TGenericException(T_SRCANDLINE,
                                    "EmdrScriptGenStream::exportToSheet()",
                                    "Set page of null book");
      }
      
//      dst.addSmallCommentEntry(item.name);
      dst.addSetPageEntry(item.content, item.name);
      
      ofs << "//=====" << std::endl;
      ofs << "// " << item.name << std::endl;
      ofs << "//=====" << std::endl;
      ofs << std::endl;
      
      currentPage = item.content;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_addFont) {
      ofs << "#ADDFONT(\"" << item.content << "\", \""
        << item.name
        << "\")"
        << std::endl;
      currentFont = item.content;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setFont) {
      ofs << "#SETFONT(\"" << item.content << "\")"
        << std::endl;
      currentFont = item.content;
    }
    else if (item.type == EmdrScriptGenStreamEntry::type_setFailOnBoxOverflow) {
      ofs << "#SETFAILONBOXOVERFLOW(" << item.intContent << ")"
        << std::endl;
      failOnYOverflow = (item.intContent != 0) ? true : false;
    }
  }
}

void EmdrScriptGenStream::addRawTerminatedString(BlackT::TStream& ifs,
                         int terminator,
                         const BlackT::TThingyTable& table,
                         std::string name) {
  int startPos = ifs.tell();
  std::string result;
  while (!ifs.eof()) {
//    std::cerr << std::hex << ifs.tell() << std::endl;
    TThingyTable::MatchResult matchResult = table.matchId(ifs);
    
    if (matchResult.id == -1) {
      throw TGenericException(T_SRCANDLINE,
                                  "EmdrMsgDismEntry::addRawTerminatedString()",
                                  std::string("Could not match symbol at ")
                                    + TStringConversion::intToString(ifs.tell()));
    }
    
    if (matchResult.id == terminator) break;
    
    result += table.getEntry(matchResult.id);
  }
  
//    std::cerr << "done: " << std::hex << ifs.tell() << std::endl;
  int length = ifs.tell() - startPos;
  
  if (name.empty()) {
    name = std::string("rawstr-")
          + TStringConversion::intToString(startPos,
              TStringConversion::baseHex);
  }
  
  std::map<std::string, std::string> propertyMap;
//  propertyMap["noTerminator"] = "1";
  
  addString(result,
          startPos,
          length,
          name,
          propertyMap);
}

void EmdrScriptGenStream::addRawUnterminatedString(BlackT::TStream& ifs,
                         int length,
                         const BlackT::TThingyTable& table,
                         std::string name) {
  int startPos = ifs.tell();
  int endPos = startPos + length;
  std::string result;
  while (ifs.tell() < endPos) {
    TThingyTable::MatchResult matchResult = table.matchId(ifs);
    if (matchResult.id == -1) {
      throw TGenericException(T_SRCANDLINE,
                                  "EmdrMsgDismEntry::addRawUnterminatedString()",
                                  "Could not match symbol");
    }
    result += table.getEntry(matchResult.id);
  }
  
  if (name.empty()) {
    name = std::string("rawstr-")
          + TStringConversion::intToString(startPos,
              TStringConversion::baseHex);
  }
  
  std::map<std::string, std::string> propertyMap;
  propertyMap["noTerminator"] = "1";
  
  addString(result,
          startPos,
          length,
          name,
          propertyMap);
}

void EmdrScriptGenStream::addGenericString(BlackT::TStream& ifs,
                         const BlackT::TThingyTable& table,
                         std::string name) {
  EmdrMsgDism dism;
  try {
    dism.dism(ifs, table);
  }
  catch (EmdrMsgDismException& e) {
    std::cerr << "exception at " << std::hex << ifs.tell()
      << ": " << e.problem() << std::endl;
    throw e;
  }
  
  if (name.empty()) {
    name = std::string("str-")
          + TStringConversion::intToString(dism.msgContentStartOffset,
              TStringConversion::baseHex);
  }
  
  std::map<std::string, std::string> propertyMap;
/*  if (dism.terminatedByPrompt) {
    propertyMap["terminatedByPrompt"] = "1";
  }*/
  
  addString(dism.getStringForm(table),
          dism.msgContentStartOffset,
          dism.msgEndOffset - dism.msgContentStartOffset,
          name,
          propertyMap);
}

void EmdrScriptGenStream::addGenericStringRelToBase(BlackT::TStream& ifs,
                       int loadAddr, int targetAddr,
                       const BlackT::TThingyTable& table,
                       std::string name) {
  ifs.seek(targetAddr - loadAddr);
  addGenericString(ifs, table, name);
}

void EmdrScriptGenStream::addScriptString(BlackT::TStream& ifs,
                 const BlackT::TThingyTable& table,
                 std::string name,
                 EmdrMsgConsts::Mode mode,
                 bool doScriptConversion) {
  EmdrMsgDism dism;
  dism.doScriptConversion = doScriptConversion;
  dism.table_12x16_raw = &table_12x16_raw;
  dism.table_8x8_raw = &table_8x8_raw;
  dism.table_8x16_raw = &table_8x16_raw;
  dism.table_12x16_prep = &table_12x16_prep;
  dism.table_8x8_prep = &table_8x8_prep;
  dism.table_8x16_prep = &table_8x16_prep;
  dism.table_1bsjis_hiragana = &table_1bsjis_hiragana;
  dism.table_1bsjis_katakana = &table_1bsjis_katakana;
  dism.table_2bsjis_hiraganaToKatakana = &table_2bsjis_hiraganaToKatakana;
  dism.table_2bsjis_katakanaToHiragana = &table_2bsjis_katakanaToHiragana;
  dism.scriptMode = mode;
  try {
    dism.dism(ifs, table);
  }
  catch (EmdrMsgDismException& e) {
    std::cerr << "exception at " << std::hex << ifs.tell()
      << ": " << e.problem() << std::endl;
    throw e;
  }
  
  if (name.empty()) {
    name = std::string("str-")
          + TStringConversion::intToString(dism.msgContentStartOffset,
              TStringConversion::baseHex);
  }
  
  std::map<std::string, std::string> propertyMap;
  
  EmdrSubStringCollection subStrings
    = dism.getSplitStringForm(table);
  addSmallComment(std::string("String start: ") + name);
  addSplitString(subStrings,
          dism.msgContentStartOffset,
          dism.msgEndOffset - dism.msgContentStartOffset,
          name,
          propertyMap);
}

void EmdrScriptGenStream::addString(
    std::string str, int offset, int size, std::string id,
    std::map<std::string, std::string> propertyMap) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_string;
  result.content = str;
  result.offset = offset;
  result.size = size;
  result.idOverride = id;
  result.propertyMap = propertyMap;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSplitString(
    EmdrSubStringCollection& subStrings,
    int offset, int size, std::string id,
    std::map<std::string, std::string> propertyMap) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_string;
//  result.content = str;
  result.subStrings = subStrings;
  result.offset = offset;
  result.size = size;
  result.idOverride = id;
  result.propertyMap = propertyMap;
  entries.push_back(result);
}

void EmdrScriptGenStream::addPlaceholderString(std::string id,
    bool noTerminator) {
//  addString("", 0, 0, id);
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_string;
  result.content = "";
  result.offset = 0;
  result.size = 0;
  result.idOverride = id;

  std::map<std::string, std::string> propertyMap;
  if (noTerminator) {
    propertyMap["noTerminator"] = "1";
  }
  result.propertyMap = propertyMap;
  
  result.mayNotExist = true;
  entries.push_back(result);
}

void EmdrScriptGenStream::addPlaceholderStringSet(std::string id, int count,
    bool noTerminator) {
  for (int i = 0; i < count; i++) {
    addPlaceholderString(id + "_" + TStringConversion::intToString(i),
      noTerminator);
  }
}

void EmdrScriptGenStream::addComment(std::string comment) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_comment;
  result.content = comment;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSmallComment(std::string comment) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_smallComment;
  result.content = comment;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetRegion(std::string name) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setRegion;
  result.content = name;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetMetaRegion(std::string name) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setMetaRegion;
  result.content = name;
  entries.push_back(result);
}

void EmdrScriptGenStream::addGenericLine(std::string content) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_genericLine;
  result.content = content;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetRegionProp(
    std::string name, std::string value) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setRegionProp;
  result.propName = name;
  result.propValue = value;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetStringProp(
    std::string name, std::string value) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setStringProp;
  result.propName = name;
  result.propValue = value;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetSize(int w, int h) {
/*  std::string str = std::string("#SETSIZE(")
    + TStringConversion::intToString(w)
    + ", "
    + TStringConversion::intToString(h)
    + ")";
  addGenericLine(str);*/
  
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setSize;
  result.w = w;
  result.h = h;
  entries.push_back(result);
}

void EmdrScriptGenStream::addFreeSpace(int offset, int size) {
/*  std::string str = std::string("#ADDFREESPACE(")
    + TStringConversion::intToString(offset,
        TStringConversion::baseHex)
    + ", "
    + TStringConversion::intToString(size,
        TStringConversion::baseHex)
    + ")";
  addGenericLine(str);*/
  
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_addFreeSpace;
  result.offset = offset;
  result.size = size;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetBook(std::string id, std::string name) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setBook;
  result.content = id;
  result.name = name;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetChapter(std::string id, std::string name) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setChapter;
  result.content = id;
  result.name = name;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetPage(std::string id, std::string name) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setPage;
  result.content = id;
  result.name = name;
  entries.push_back(result);
}

void EmdrScriptGenStream::addAddFont(
    std::string font, std::string outputTableName) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_addFont;
  result.content = font;
  result.name = outputTableName;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetFont(std::string font) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setFont;
  result.content = font;
  entries.push_back(result);
}

void EmdrScriptGenStream::addSetFailOnBoxOverflow(bool enabled) {
  EmdrScriptGenStreamEntry result;
  result.type = EmdrScriptGenStreamEntry::type_setFailOnBoxOverflow;
  result.intContent = (enabled ? 1 : 0);
  entries.push_back(result);
}

std::string EmdrScriptGenStream::getHexByte(BlackT::TStream& ifs) {
  std::string str = TStringConversion::intToString(ifs.readu8(),
    TStringConversion::baseHex).substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return std::string("<$") + str + ">";
}

void EmdrScriptGenStream::readTableIfExists(
    std::string filename, BlackT::TThingyTable& dst) {
  if (TFileManip::fileExists(filename)) {
    dst.readUtf8(filename);
  }
}


}

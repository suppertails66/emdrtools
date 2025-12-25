#include "emdr/EmdrMsgDism.h"
#include "emdr/EmdrMsgDismException.h"
#include "emdr/EmdrMsgConsts.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include "util/TSjis.h"
#include "exception/TGenericException.h"
#include <list>
#include <iostream>

using namespace BlackT;

namespace Pce {


std::string EmdrMsgDismEntry
  ::getStringForm(const TThingyTable& table,
      bool doScriptConversion, EmdrMsgConsts::Font font,
      EmdrMsgConsts::ShortKanaType shortKanaType,
      const BlackT::TThingyTable* table_1bsjis_hiragana,
      const BlackT::TThingyTable* table_1bsjis_katakana,
      const BlackT::TThingyTable* table_2bsjis_hiraganaToKatakana,
      const BlackT::TThingyTable* table_2bsjis_katakanaToHiragana) const {
  std::string result;
  
  switch (type) {
  case type_string:
  {
    TBufStream ifs;
    ifs.writeString(content);
    ifs.seek(0);
    while (!ifs.eof()) {
      // HACK: deal with special remapping for 1b sjis sequences in 12x16 and
      // 8x16 fonts
      if (doScriptConversion && (font != EmdrMsgConsts::font_8x8)) {
        int next = ifs.readu8();
        ifs.seekoff(-1);
        if ((next < 0xA0) || (next > 0xDF)) {
          
        }
        else {
          const BlackT::TThingyTable* srcTable = NULL;
          switch (shortKanaType) {
          case EmdrMsgConsts::shortKanaType_hiragana:
            srcTable = table_1bsjis_hiragana;
            break;
          case EmdrMsgConsts::shortKanaType_katakana:
            srcTable = table_1bsjis_katakana;
            break;
          default:
            break;
          }
          
          TThingyTable::MatchResult matchResult = srcTable->matchId(ifs);
          if (matchResult.id == -1) {
            throw TGenericException(T_SRCANDLINE,
                                        "EmdrMsgDismEntry::getStringForm()",
                                        "Could not match 1b SJIS symbol");
          }
          
          std::string output = srcTable->getEntry(matchResult.id);
          
          // the above sequence may actually have mapped to a diacriticed
          // hiragana character which must now be remapped to katakana
          if (shortKanaType == EmdrMsgConsts::shortKanaType_katakana) {
/*            TBufStream ifs2;
            ifs2.writeString(output);
            ifs2.seek(0);
            
            std::cerr << ": ";
            while (!ifs2.eof()) std::cerr << " " << std::hex << (int)(unsigned char)ifs2.get();
            std::cerr << std::endl;
            ifs2.seek(0);*/
            
//            std::cerr << output << std::endl;
            
            TThingyTable::MatchResult matchResult
              = srcTable->matchTableEntry(output);
            if ((matchResult.id != -1)
                && table_2bsjis_hiraganaToKatakana->hasEntry(matchResult.id)) {
//              std::cerr << "match: " << std::hex << matchResult.id << std::endl;
              result += table_2bsjis_hiraganaToKatakana->getEntry(matchResult.id);
              continue;
            }
          }
          
          result += output;
          continue;
        }
      }
      
      TThingyTable::MatchResult matchResult = table.matchId(ifs);
      
      if (matchResult.id == -1) {
        throw TGenericException(T_SRCANDLINE,
                                    "EmdrMsgDismEntry::getStringForm()",
                                    "Could not match symbol");
      }
      
      std::string output = table.getEntry(matchResult.id);
      
      // shortKanaType actually applies to ALL kana types.
      // check if input is convertable from hiragana to katakana, and do
      // so if applicable.
      if (doScriptConversion && (font != EmdrMsgConsts::font_8x8)
          && (shortKanaType == EmdrMsgConsts::shortKanaType_katakana)) {
        TBufStream ifs;
        ifs.writeString(output);
        ifs.seek(0);
        
//        std::cerr << ": ";
//        while (!ifs.eof()) std::cerr << " " << std::hex << (int)(unsigned char)ifs.get();
//        std::cerr << std::endl;
//        ifs.seek(0);
        
        // see if the string we acquired as a result of the above can be
        // reverse-mapped to a hiragana entry
        TThingyTable::MatchResult matchResult
          = table_2bsjis_katakanaToHiragana->matchTableEntry(ifs);
        
        // if so, output the string corresponding to the matching katakana
        // codepoint
        if (matchResult.id != -1) {
          std::string output = table.getEntry(matchResult.id);
//          std::cerr << output << std::endl;
          result += output;
          continue;
        }
        
/*        TThingyTable::MatchResult matchResult
          = srcTable->matchTableEntry(output);
        TThingyTable::MatchResult matchResult
          = hiraganaToKatakana(ifs, table_2bsjis_hiraganaToKatakana);
        if (matchResult.id != -1) {
          result += table_2bsjis_hiraganaToKatakana->getEntry(matchResult.id);
          continue;
        }*/
      }
      
//      std::cerr << std::hex << matchResult.id << std::endl;
      result += output;
    }
  }
    break;
  case type_literalString:
  {
    result += content;
  }
    break;
  case type_op:
  {
    // op
    if (!table.hasEntry(opNum)) {
      throw TGenericException(T_SRCANDLINE,
                                  "EmdrMsgDismEntry::getStringForm()",
                                  std::string("Could not match op: ")
                                  + TStringConversion::intToString(opNum,
                                      TStringConversion::baseHex));
    }
    result += table.getEntry(opNum);
    // args
    for (int i = 0; i < content.size(); i++) {
      int value = (unsigned char)content[i];
      result += (std::string("<$")
        + TStringConversion::intToFixedWHexString(value, 2)
        + ">");
    }
  }
    break;
  case type_null:
  {
    result += table.getEntry(0x00);
  }
    break;
  default:
    throw TGenericException(T_SRCANDLINE,
                                "EmdrMsgDismEntry::getStringForm()",
                                "Illegal type");
    break;
  }
  
  return result;
}

TThingyTable::MatchResult EmdrMsgDismEntry::hiraganaToKatakana(
    TStream& ifs,
    const BlackT::TThingyTable* table_2bsjis_hiraganaToKatakana) {
  TThingyTable::MatchResult result;
  result.id = -1;
  result.size = 0;
  if (table_2bsjis_hiraganaToKatakana == NULL) {
    return result;
  }
  
//  if (ifs.remaining() >= 2) {
//    std::cerr << std::hex << (int)(unsigned char)ifs.peek() << std::endl;
//  }
  
  result = table_2bsjis_hiraganaToKatakana->matchId(ifs);
  return result;
}

EmdrMsgDism::EmdrMsgDism()
  : msgType(0),
    msgTypeArg(0),
    msgStartOffset(0),
    msgContentStartOffset(0),
    msgFirstStringStartOffset(-1),
    msgEndOffset(0),
    doScriptConversion(true),
    scriptMode(EmdrMsgConsts::mode_raw),
    font(EmdrMsgConsts::font_12x16),
    shortKanaType(EmdrMsgConsts::shortKanaType_hiragana),
    prepOp07Activated(false),
    // FIXME: something in map05 table0 actually depends on the initial state
    // of this being correct -- is this right?
    oldFont(EmdrMsgConsts::font_12x16),
//    frontTable(NULL),
//    backTable(NULL),
//    usingFrontPage(NULL),
    table_12x16_raw(NULL),
    table_8x8_raw(NULL),
    table_8x16_raw(NULL),
    table_12x16_prep(NULL),
    table_8x8_prep(NULL),
    table_8x16_prep(NULL),
    table_1bsjis_hiragana(NULL),
    table_1bsjis_katakana(NULL) {
  resetFontState();
}

void EmdrMsgDism::dism(BlackT::TStream& ifs,
          const BlackT::TThingyTable& table) {
  if (ifs.eof()) {
    throw EmdrMsgDismException(T_SRCANDLINE,
                                "EmdrMsgDism::dism()",
                                "out of space");
  }
  
  msgStartOffset = ifs.tell();
  
  msgContentStartOffset = ifs.tell();
  
  // try to read data
  while (true) {
    if (ifs.eof()) {
      throw EmdrMsgDismException(T_SRCANDLINE,
                                  "EmdrMsgDism::dism()",
                                  "out of space");
    }
    
    int basePos = ifs.tell();
    EmdrMsgDismEntry entry;
    
//    bool nullCharsAllowed = false;
//    if (dismMode == dismMode_raw) nullCharsAllowed = true;

/*    if (usingFrontPage != NULL) {
      if (*usingFrontPage) srcTable = frontTable;
      else srcTable = backTable;
    }*/
    const TThingyTable* srcTable = getTargetTable();
    if (srcTable == NULL) srcTable = &table;
    
    std::string strContent;
    // null strings need to be preserved
    if (tryStringRead(ifs, *srcTable, strContent)
        && (strContent.size() > 0)
        ) {
      entry.type = EmdrMsgDismEntry::type_string;
      entry.content = strContent;
      entries.push_back(entry);
      
      if (msgFirstStringStartOffset == -1)
        msgFirstStringStartOffset = basePos;
      
      continue;
    }
    else {
      ifs.seek(basePos);
    }
    
    // not a string: check for ops
    
    // terminator
    int opNum = ifs.readu8();
    
    if (opNum == EmdrMsgConsts::opcode_end) break;
      
/*    if ((msgFirstStringStartOffset == -1)
        && (opNum == EmdrMsgConsts::opcode_color))
      msgFirstStringStartOffset = basePos;*/
    
/*    if (nullCharsAllowed && (opNum == 0x00)) {
//      std::cerr << std::hex << opNum << std::endl;
      entry.type = EmdrMsgDismEntry::type_null;
      entries.push_back(entry);
      continue;
    }*/
    
/*    if (opNum < EmdrMsgConsts::opcodeBase) {
//      std::cout << basePos << " " << opNum << std::endl;
      throw EmdrMsgDismException(T_SRCANDLINE,
                                  "EmdrMsgDism::dism()",
                                  "not valid string");
    }
    
    if (opNum >= EmdrMsgConsts::opcodeRangeEnd) {
//      std::cout << basePos << " " << opNum << std::endl;
      throw EmdrMsgDismException(T_SRCANDLINE,
                                  "EmdrMsgDism::dism()",
                                  "not valid string");
    }*/
    
    if (!EmdrMsgConsts::isOp(scriptMode, opNum)) {
      throw EmdrMsgDismException(T_SRCANDLINE,
                                  "EmdrMsgDism::dism()",
                                  "not valid string");
    }
    
    int opArgsSize = EmdrMsgConsts::getOpArgsSize(scriptMode, opNum);
    if (ifs.remaining() < opArgsSize) {
      throw EmdrMsgDismException(T_SRCANDLINE,
                                  "EmdrMsgDism::dism()",
                                  "not enough space for op args");
    }
    
    // TODO: check for VARDIGIT args?
    
    entry.type = EmdrMsgDismEntry::type_op;
    entry.opNum = opNum;
    for (int i = 0; i < opArgsSize; i++) entry.content += ifs.get();
    
    // validate op arguments
    // TODO?
    
    updateFontStateForOp(opNum);
    
/*    if (usingFrontPage != NULL) {
      if (opNum == EmdrMsgConsts::opcode_selectFrontPal) {
        *usingFrontPage = true;
//        continue;
      }
      
      if (opNum == EmdrMsgConsts::opcode_selectBackPal) {
        *usingFrontPage = false;
//        continue;
      }
    }*/
    
    entries.push_back(entry);
    
    // check for special terminators
    // TODO?
//    if (opNum == EmdrMsgConsts::opcode_jump) break;
//    if (opNum == EmdrMsgConsts::opcode_subop1B_end) break;
  }
  
  msgEndOffset = ifs.tell();
}

std::string EmdrMsgDism::getHexByte(BlackT::TStream& ifs) {
  std::string str = TStringConversion::intToString(ifs.readu8(),
    TStringConversion::baseHex).substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return std::string("<$") + str + ">";
}

bool EmdrMsgDism::hasStringContent() const {
  for (EmdrMsgDismEntryCollection::const_iterator it = entries.cbegin();
       it != entries.cend();
       ++it) {
    if (it->type == EmdrMsgDismEntry::type_string) return true;
  }
  
  return false;
}

void EmdrMsgDism::stripInitialNonStringContent() {
  EmdrMsgDismEntryCollection oldEntries = entries;
  entries.clear();
  
  EmdrMsgDismEntryCollection::iterator it = oldEntries.begin();
  while (it != oldEntries.end()) {
    if (it->type == EmdrMsgDismEntry::type_string) break;
//    if ((it->type == EmdrMsgDismEntry::type_op)
//        && (it->opNum == EmdrMsgConsts::)) break;
    
    ++it;
  }
  
  while (it != oldEntries.end()) {
    entries.push_back(*it);
    ++it;
  }
  
  msgContentStartOffset = msgFirstStringStartOffset;
}

std::string EmdrMsgDism::getStringForm(const TThingyTable& table,
                            bool noAutoLinebreak) {
  std::string result;
  
  int lineNum = 0;
  for (EmdrMsgDismEntryCollection::const_iterator it = entries.cbegin();
       it != entries.cend();
       ++it) {
    const EmdrMsgDismEntry& item = *it;
    
    if (item.type == EmdrMsgDismEntry::type_op) {
      int linebreakCount
        = EmdrMsgConsts::numDismPreOpLinebreaks(scriptMode, item.opNum);
      for (int i = 0; i < linebreakCount; i++) {
        result += "\n";
      }
    }
    
/*    if (!noAutoLinebreak
        && (item.type == EmdrMsgDismEntry::type_op)
        && (item.opNum == EmdrMsgConsts::opcode_br)
        && (lineNum == 4)) {
      // HACK: replace box-breaking linebreaks with an alternate sequence
      // to explicitly notate that a box break should occur here
      // (for use in the translation)
//      result += "\\p";
      result += "#BOXPAUSE()";
    }
    else {*/
      result += item.getStringForm(table, doScriptConversion, font,
        shortKanaType, table_1bsjis_hiragana, table_1bsjis_katakana,
        table_2bsjis_hiraganaToKatakana,
        table_2bsjis_katakanaToHiragana);
//    }
    
    if (item.type == EmdrMsgDismEntry::type_op) {
      int linebreakCount
        = EmdrMsgConsts::numDismPostOpLinebreaks(scriptMode, item.opNum);
      for (int i = 0; i < linebreakCount; i++) {
        result += "\n";
      }
      
      if (item.opNum == EmdrMsgConsts::opcode_br) {
//        result += "\n";
        ++lineNum;
        
        // text boxes are automatically broken every three lines
/*        if (!noAutoLinebreak
            && (lineNum >= 3)) {
          result += "\n";
          lineNum = 0;
        }*/
      }
    }
  }
  
  // strip trailing linebreaks
  while (result.back() == '\n') result = result.substr(0, result.size() - 1);
  
  return result;
}

EmdrSubStringCollection EmdrMsgDism::getSplitStringForm(
    const BlackT::TThingyTable& table) {
  resetFontState();
  EmdrSubStringCollection result;
  
  EmdrMsgDismEntryCollection::const_iterator it = entries.cbegin();
  int lineNum = 0;
  int portraitNum = -1;
  while (it != entries.cend()) {
//    result.push_back(generateNextSubString(entries, it, table));
    
/*    const TThingyTable* srcTable = &table;
    if (usingFrontPage != NULL) {
      if (*usingFrontPage) srcTable = frontTable;
      else srcTable = backTable;
    }*/
//    const TThingyTable* srcTable = getTargetTable();
//    if (srcTable == NULL) srcTable = &table;
    
    generateNextSubStrings(entries, it, table, result, lineNum, portraitNum);
  }
  
  return result;
}

bool EmdrMsgDism::tryStringRead(BlackT::TStream& ifs,
                                 const BlackT::TThingyTable& table,
                                 std::string& dst) {
  if (ifs.eof()) return false;
  
  while (!ifs.eof()) {
    unsigned int basePos = ifs.tell();
    
    // any special validity checks go here...
    
    ifs.seek(basePos);
    
    // check for valid terminating content
    // (any op, including terminator)
//    unsigned char first = ifs.peek();
    int first = ifs.readu8();
    ifs.seekoff(-1);
    
//    if ((first >= EmdrMsgConsts::opcodeBase)
//        && (first < EmdrMsgConsts::opcodeRangeEnd)) {
    if (EmdrMsgConsts::isOp(scriptMode, first)) {
      bool ignore = false;
      
      // HACK: specially ignore the sequence 190322, ("call 0x2203"), used for
      // printing the protagonist's name.
      // this is given a hardcoded abbreviation to a more easily typed sequence.
/*      if (((first == 0x19) || (first == 0x05))
          && (ifs.remaining() >= 3)) {
        ifs.seekoff(1);
        int param = ifs.readu16le();
        ifs.seekoff(-3);
        if (param == 0x2203) {
          ignore = true;
        }
        else {
          
        }
      }*/
      
      if (!ignore)
        return true;
    }
    
    // HACK: deal with special remapping for 1b sjis sequences in 12x16 and
    // 8x16 fonts
/*    if (doScriptConversion && (font != EmdrMsgConsts::font_8x8)) {
      int next = ifs.readu8();
      ifs.seekoff(-1);
      if ((next < 0xA0) || (next > 0xDF)) {
        
      }
      else {
        const BlackT::TThingyTable* srcTable = NULL;
        switch (shortKanaType) {
        case EmdrMsgConsts::shortKanaType_hiragana:
          srcTable = table_1bsjis_hiragana;
          break;
        case EmdrMsgConsts::shortKanaType_katakana:
          srcTable = table_1bsjis_katakana;
          break;
        default:
          break;
        }
        
        TThingyTable::MatchResult matchResult = srcTable->matchId(ifs);
        if (matchResult.id == -1) {
          return false;
        }
        
        ifs.seekoff(-matchResult.size);
        for (int i = 0; i < matchResult.size; i++)
          dst += ifs.get();
//        dst += srcTable->getEntry(matchResult.id);
        
        continue;
      }
    }*/
    
    // try to match next character
    TThingyTable::MatchResult matchResult = table.matchId(ifs);
    if (matchResult.id == -1) {
      std::cerr << "rejecting: " << std::hex << ifs.tell() << " " << std::hex << (int)(unsigned char)ifs.peek() << " " << first << std::endl;
      return false;
    }
    
    // if matched, add raw content
    ifs.seekoff(-matchResult.size);
    for (int i = 0; i < matchResult.size; i++)
      dst += ifs.get();
    
    // if EOF, string is not terminated and therefore invalid
//    if (ifs.eof()) return false;
  }
  
  return false;
}

void EmdrMsgDism::generateNextSubStrings(
    const EmdrMsgDismEntryCollection& input,
    EmdrMsgDismEntryCollection::const_iterator& it,
    const BlackT::TThingyTable& table,
    EmdrSubStringCollection& dst,
    int& lineNum,
    int& portraitNum) {
  EmdrSubString result;
//  int lineNum = 0;
  bool typeSet = false;
  bool needsAutoPause = false;
  int pendingNumLinebreaks = 0;
  bool fullyTerminated = false;
  bool cleared = false;
  int startingLineNum = lineNum;
  while (it != input.cend()) {
    const EmdrMsgDismEntry& item = *it;
//    const TThingyTable* srcTable = &table;
    
    // HACK: wait commands followed by a linebreak start a new box of text
    // (the linebreak is necessary to keep text from continuing on the
    // current line).
    // we don't want to have to deal with those extra linebreaks, so we
    // detect this combination and avoid inlineing it.
/*    bool previousWasWait = false;
    if (it != input.cbegin()) {
      --it;
      previousWasWait = ((it->type == EmdrMsgDismEntry::type_op)
          && (it->opNum == EmdrMsgConsts::opcode_wait));
      ++it;
    }*/
    
/*    if (usingFrontPage != NULL) {
      if (*usingFrontPage) srcTable = frontTable;
      else srcTable = backTable;
    }*/
    const TThingyTable* srcTable = getTargetTable();
    if (srcTable == NULL) srcTable = &table;
    
    if (!typeSet) {
      if (item.type == EmdrMsgDismEntry::type_op) {
        
        // linebreaks that IMMEDIATELY FOLLOW a wait command are not inlineable
/*        if (previousWasWait && (item.opNum == EmdrMsgConsts::opcode_br)) {
          result.visible = false;
        }
        else*/ if (EmdrMsgConsts::isInlineableOp(scriptMode, item.opNum)) {
          result.visible = true;
        }
        else {
          result.visible = false;
        }
      }
      else {
        // literal
        result.visible = true;
      }
      
      typeSet = true;
      continue;
    }
    else {
      if (item.type == EmdrMsgDismEntry::type_op) {
        bool isInlineable = EmdrMsgConsts::isInlineableOp(scriptMode, item.opNum);
        
/*        if (previousWasWait && (item.opNum == EmdrMsgConsts::opcode_br)) {
          isInlineable = false;
        }*/
        
        if ((item.opNum == EmdrMsgConsts::opcode_end)) {
          fullyTerminated = true;
        }
//        else if (item.opNum == EmdrMsgConsts::opcode_clear) {
//          cleared = true;
//        }
        
        if (result.visible && !isInlineable) {
          break;
        }
        else if (!result.visible && isInlineable) {
          break;
        }
      }
      else {
        // literal
        if (!result.visible) {
          break;
        }
      }
    }
    
    ++it;
    
    if (item.type == EmdrMsgDismEntry::type_op) {
//      if (item.opNum == EmdrMsgConsts::opcode_wait)
//        lastWasWait = true;
//      else
//        lastWasWait = false;
      
      // TODO: convert all this to this game's encoding set
 /*     if (usingFrontPage != NULL) {
        if (item.opNum == EmdrMsgConsts::opcode_selectFrontPal) {
          *usingFrontPage = true;
        }
        else if (item.opNum == EmdrMsgConsts::opcode_selectBackPal) {
          *usingFrontPage = false;
        }
        // box clear resets page to back
        else if (item.opNum == EmdrMsgConsts::opcode_clear) {
          *usingFrontPage = false;
        }
      }*/
      
//      std::cerr << "before: " << std::hex << item.opNum << " " << scriptMode << " " << font << " " << shortKanaType << " " << prepOp07Activated << std::endl;
      updateFontStateForOp(item.opNum);
//      std::cerr << "after: " << std::hex << item.opNum << " " << scriptMode << " " << font << " " << shortKanaType << " " << prepOp07Activated << std::endl;
      
      int linebreakCount
        = EmdrMsgConsts::numDismPreOpLinebreaks(scriptMode, item.opNum);
      for (int i = 0; i < linebreakCount; i++) {
        result.content += "\n";
      }
    }
//    else {
//      lastWasWait = false;
//    }
    
    if ((item.type == EmdrMsgDismEntry::type_op)
        && ((item.opNum == EmdrMsgConsts::opcode_textModeFull)
//            || (item.opNum == EmdrMsgConsts::opcode_textMode8x8)
            || (item.opNum == EmdrMsgConsts::opcode_textModeHalf)
            || (item.opNum == EmdrMsgConsts::opcode_printModeKatakana)
            || (item.opNum == EmdrMsgConsts::opcode_printModeHiragana)
            || (item.opNum == EmdrMsgConsts::opcode_restoreTextMode)
            )) {
      // don't place in the output.
      // 8x8 commands get kept because they're rarely used and do matter
      // for our purposes.
    }
    else if ((item.type == EmdrMsgDismEntry::type_op)
        && (item.opNum == EmdrMsgConsts::opcode_br)) {
      result.content += item.getStringForm(*srcTable,
        doScriptConversion, font,
        shortKanaType, table_1bsjis_hiragana, table_1bsjis_katakana,
        table_2bsjis_hiraganaToKatakana,
        table_2bsjis_katakanaToHiragana);
    }
    else {
      result.content += item.getStringForm(*srcTable,
        doScriptConversion, font,
        shortKanaType, table_1bsjis_hiragana, table_1bsjis_katakana,
        table_2bsjis_hiraganaToKatakana,
        table_2bsjis_katakanaToHiragana);
    }
    
    if (item.type == EmdrMsgDismEntry::type_op) {
      if (item.opNum != EmdrMsgConsts::opcode_br) {
        int linebreakCount
          = EmdrMsgConsts::numDismPostOpLinebreaks(scriptMode, item.opNum);
        
        for (int i = 0; i < linebreakCount; i++) {
          result.content += "\n";
        }
      }
      
      if (item.opNum == EmdrMsgConsts::opcode_br) {
        result.content += "\n";
        ++lineNum;
        ++pendingNumLinebreaks;
      }
    }
  }
  
  if (it == input.cend())
    fullyTerminated = true;
  
  // strip trailing linebreaks
  while (result.content.back() == '\n')
    result.content = result.content.substr(0, result.content.size() - 1);
  
  // convert nametags to prefixes.
  // nametags:
  // - appear on the first line only
  // - MAY begin with op10 (set speed) followed by ascii "0"
  // - begin with op16 (set color to 2)
  // - end with op14 (set color to 0) followed by a linebreak
  // - contain only literals (no opcodes) between start and end
  
  if (doScriptConversion) {
    // save font state
    EmdrMsgConsts::Font temp_font = font;
    EmdrMsgConsts::ShortKanaType temp_shortKanaType = shortKanaType;
    bool temp_prepOp07Activated = prepOp07Activated;
    
    // we've normalized the output to a standard font, so using a single table
    // for processing it should be fine
    resetFontState();
    const TThingyTable* srcTable = getTargetTable();
    if (srcTable == NULL) srcTable = &table;
    
    SymbolList rawContent;
    reverseDismLiteralString(result.content, *srcTable, rawContent);
    SymbolListSequence splitSeq;
//    splitNametag(rawContent, *srcTable, splitSeq, srcTable->getEntry(0xED00), 8);
    splitSymbolList(rawContent, "\n", splitSeq);
    
    int startPoint = 0;
    
    if ((splitSeq.size() >= 2) && (splitSeq[0].size() >= 2)
    		&& (splitSeq[0][0].compare(srcTable->getEntry(0x10)) == 0)
    		&& (splitSeq[0][1].compare("0") == 0)
    		) {
      startPoint += 2;
    }
    
    if ((splitSeq.size() >= 2) && (splitSeq[0].size() >= 3)
        && (splitSeq[0][startPoint + 0].compare(srcTable->getEntry(0x16)) == 0)
        && (splitSeq[0][splitSeq[0].size() - 2].compare(srcTable->getEntry(0x14)) == 0)
        ) {
//      if (!(splitSeq[0][0].compare(srcTable->getEntry(0x16)) == 0)
//          && !(splitSeq[0][splitSeq[0].size() - 2].compare(srcTable->getEntry(0x14)) == 0)) {
//        goto nametagDone;
//      }
      
      for (int i = startPoint + 1; i < splitSeq[0].size() - 2; i++) {
        const auto& item = splitSeq[0][i];
        // HACK: anything beginning with '[' or '\' is assumed to be an op
        if ((item.size() <= 0)
            || (item[0] == '[')
            || (item[0] == '\\')) {
          goto nametagDone;
        }
      }
      
      std::string nametagCharStr;
      for (int i = startPoint + 1; i < splitSeq[0].size() - 2; i++) {
        nametagCharStr += splitSeq[0][startPoint + i];
      }
      
      
      std::string nametag;
      std::string content;
      for (const auto& item: splitSeq[0]) nametag += item;
//      std::cerr << "nametag: " << nametag << std::endl;
      // linebreak
//      nametag += srcTable->getEntry(0x0D);
       nametag += '\n';
      
      for (int i = 1; i < splitSeq.size(); i++) {
        for (const auto& item: splitSeq[i]) content += item;
//        if (i != splitSeq.size() - 1) content += srcTable->getEntry(0x0D);
        if (i != splitSeq.size() - 1) content += '\n';
      }
      
      result.prefix = nametag;
      result.content = content;
      
//      result.properties["hasNametag"] = "1";
      
      // if the nametag belongs to a character with a portrait,
      // flag it as such so future processing can assume that the string
      // belongs to a reduced-width "portrait" textbox
      // TODO: fill in the rest of these
      if ((nametagCharStr.compare("アトルシャン") == 0)
          || (nametagCharStr.compare("タムリン") == 0)
          || (nametagCharStr.compare("ホスロウ") == 0)
          || (nametagCharStr.compare("名医ワラムル") == 0)
          || (nametagCharStr.compare("白龍") == 0)
          
          ) {
        result.properties["hasPortraitNametag"] = "1";
      }
    }
    nametagDone:
    
    // restore old font state
    font = temp_font;
    shortKanaType = temp_shortKanaType;
    prepOp07Activated = temp_prepOp07Activated;
  }
  
  // - set flag if first line is indented
  // - set flag if all lines are intented (or empty!).
  //   don't use this if there is only one line.
  // - if any line is indented by more than 2 spaces, don't use any special
  //   modes -- these require manual handling
  
/*  {
    SymbolList rawContent;
    reverseDismLiteralString(result.content, table, rawContent);
    SymbolListSequence splitSeq;
    // split by literal newline ("\n", not "\\n")
    splitSymbolList(rawContent, "\n", splitSeq);
    
    std::vector<int> intendationPerLine;
    std::vector<bool> lineIsEmpty;
    std::vector<int> widthOfLine;
    for (const auto& line: splitSeq) {
      intendationPerLine.push_back(0);
      widthOfLine.push_back(0);
      lineIsEmpty.push_back(false);
      
      if (line.size() < 2) {
        lineIsEmpty.back() = true;
        continue;
      }
      
      for (const auto& sym: line) {
        if (sym.compare("　") == 0) {
          ++intendationPerLine.back();
        }
        
        int codepoint = table.matchTableEntry(sym).id;
        
        int width = 0;
        const auto findIt = codepointWidthMap.find(codepoint);
        if (findIt != codepointWidthMap.end()) {
          widthOfLine.back() += findIt->second;
        }
      }
    }
    
    bool firstLineIsIndented = false;
    bool allLinesAreIndented = true;
    bool allNonFirstLinesAreIndented = false;
    bool deepIndentationExists = false;
    
    if ((intendationPerLine.size() > 0)
        && !lineIsEmpty[0]
        && (intendationPerLine[0] > 0)
        && (intendationPerLine[0] <= 2)) {
      firstLineIsIndented = true;
    }
    
    for (int i = 1; i < intendationPerLine.size(); i++) {
      if (!lineIsEmpty[i]
          && (intendationPerLine[i] <= 0)
          ) {
        allLinesAreIndented = false;
        break;
      }
    }
    
    // if there is more than one line and all lines other than the first are
    // indented, set flags accordingly
    if ((intendationPerLine.size() > 1) && allLinesAreIndented
        && !firstLineIsIndented) {
      allLinesAreIndented = false;
      allNonFirstLinesAreIndented = true;
    }
    
    // all lines are not indented if first line is not indented
    if (!firstLineIsIndented) allLinesAreIndented = false;
    
    for (int i = 0; i < intendationPerLine.size(); i++) {
      if (intendationPerLine[i] > 2) {
        deepIndentationExists = true;
        break;
      }
    }
    
    // if any line is long enough to wrap automatically, the wrapped text
    // on the next line will not be indented, so it doesn't count as an
    // indented line.
    // therefore, all lines can't be indented in this case.
    for (int i = 0; i < intendationPerLine.size(); i++) {
      if (widthOfLine[i] >= 190) {
        allLinesAreIndented = false;
        break;
      }
    }
    
    if (deepIndentationExists) {
    
    }
    else if (allLinesAreIndented
             && (intendationPerLine.size() > 1)) {
      result.properties["indentation"] = "allLines";
    }
    else if (allNonFirstLinesAreIndented) {
      result.properties["indentation"] = "allNonFirstLines";
    }
    else if (firstLineIsIndented) {
      result.properties["indentation"] = "firstLine";
    }
  }
  
  {
    SymbolList rawContent;
    reverseDismLiteralString(result.content, table, rawContent);
    SymbolListSequence splitSeq;
    splitNametag(rawContent, table, splitSeq, table.getEntry(0xED00), 8);
    
    if (splitSeq.size() == 2) {
      std::string nametag;
      std::string content;
      for (const auto& item: splitSeq[0]) nametag += item;
      nametag += table.getEntry(0xED00);
      for (const auto& item: splitSeq[1]) content += item;
      
      result.prefix = nametag;
      result.content = content;
    }
  }
  
  // trailing quote detection
  // (quoted text that is split across multiple boxes will end with a
  // closing quote in a box with no open quote, which is why this is separate
  // from nametag detection)
  {
    SymbolList rawContent;
    reverseDismLiteralString(result.content, table, rawContent);
    SymbolListSequence splitSeq;
    splitSymbolList(rawContent, table.getEntry(0xEE00), splitSeq);
    
    if ((splitSeq.size() == 2)
        && (!containsNonWhitespace(splitSeq[1], table))) {
      std::string content;
      for (const auto& item: splitSeq[0]) content += item;
      
      std::string suffix;
      suffix += table.getEntry(0xEE00);
      for (const auto& item: splitSeq[1]) suffix += item;
      
      result.content = content;
      result.suffix = suffix;
    }
  }
  
  // open "double quote" detection (the protagonist's dialogue is formatted
  // by using these, with no nametag)
  {
    std::string initialPrefix = result.prefix;
    std::string initialContent = result.content;
    std::string initialSuffix = result.suffix;
    
    SymbolList rawContent;
    reverseDismLiteralString(result.content, table, rawContent);
    SymbolListSequence splitSeq;
    splitNametag(rawContent, table, splitSeq, table.getEntry(0xEF00), 3);
    
    if (splitSeq.size() == 2) {
      std::string nametag;
      std::string content;
      for (const auto& item: splitSeq[0]) nametag += item;
      nametag += table.getEntry(0xEF00);
      for (const auto& item: splitSeq[1]) content += item;
      
      result.prefix = nametag;
      result.content = content;
    
      // trailing "double quote" detection
      // (only done if an open quote was found; gil's dialogue generally
      // isn't more than one box long)
      {
        SymbolList rawContent;
        reverseDismLiteralString(result.content, table, rawContent);
        SymbolListSequence splitSeq;
        splitSymbolList(rawContent, table.getEntry(0xF000), splitSeq);
        
        if ((splitSeq.size() == 2)
            && (!containsNonWhitespace(splitSeq[1], table))) {
          std::string content;
          for (const auto& item: splitSeq[0]) content += item;
          
          std::string suffix;
          suffix += table.getEntry(0xF000);
          for (const auto& item: splitSeq[1]) suffix += item;
          
          result.content = content;
          result.suffix = suffix;
        }
        else {
          // if no closing tag found, revert all changes
          result.prefix = initialPrefix;
          result.content = initialContent;
          result.suffix = initialSuffix;
        }
      }
    }
  }*/
  
  if (result.content.size() > 0) {
    dst.push_back(result);
  }
  
  if (cleared) lineNum = 0;
}

void EmdrMsgDism::outputLinebreaks(EmdrSubString& dst,
    const BlackT::TThingyTable& table, int count) {
  EmdrMsgDismEntry brEntry;
  brEntry.type = EmdrMsgDismEntry::type_op;
  brEntry.opNum = EmdrMsgConsts::opcode_br;
  std::string output = brEntry.getStringForm(table);
  for (int i = 0; i < count; i++) {
    dst.content += output;
    dst.content += "\n";
  }
}

void EmdrMsgDism::reverseDismLiteralString(
    const std::string& src, const BlackT::TThingyTable& table,
    SymbolList& dstSymbolList) {
  TBufStream stringIfs;
  stringIfs.writeString(src);
  stringIfs.seek(0);
  while (!stringIfs.eof()) {
    std::string line;
    stringIfs.getLine(line);
    
    TBufStream ifs;
    ifs.writeString(line);
    ifs.seek(0);
    
    while (!ifs.eof()) {
      TThingyTable::MatchResult result = table.matchTableEntry(ifs);
      if (result.id == -1) {
        throw TGenericException(T_SRCANDLINE,
                                "EmdrMsgDism::reverseDismLiteralString()",
                                std::string("Unable to match content: ")
                                  + TStringConversion::intToString(ifs.tell())
                                  + " "
           + TStringConversion::intToString((unsigned char)ifs.peek())
                                  + " "
                                  + line);
      }
      
//      dstCodeList.push_back(result.id);
      dstSymbolList.push_back(table.getEntry(result.id));
    }
    
    // add linebreak if not last line
    if (!stringIfs.eof()) dstSymbolList.push_back("\n");
  }
}

void EmdrMsgDism::splitSymbolList(
    const SymbolList& src, std::string splitSym, SymbolListSequence& dst) {
  SymbolList currentList;
  bool lastWasSplit = false;
  for (const auto& item: src) {
    if (item.compare(splitSym) == 0) {
      dst.push_back(currentList);
      currentList.clear();
      lastWasSplit = true;
    }
    else {
      currentList.push_back(item);
      lastWasSplit = false;
    }
  }
  
  // add final list
  if (!currentList.empty() || lastWasSplit) dst.push_back(currentList);
}

bool EmdrMsgDism::containsSymbol(const SymbolList& src, std::string sym) {
  for (const auto& item: src) {
    if (item.compare(sym) == 0) return true;
  }
  return false;
}

bool EmdrMsgDism::containsNonWhitespace(
    const SymbolList& src, const BlackT::TThingyTable& table) {
  for (const auto& item: src) {
    if (!(
        // space
        (item.compare(table.getEntry(0x20)) == 0)
        // end
          || (item.compare(table.getEntry(EmdrMsgConsts::opcode_end)) == 0)
        // linebreak
          || (item.compare(table.getEntry(EmdrMsgConsts::opcode_br)) == 0)
        // wait
          || (item.compare(table.getEntry(EmdrMsgConsts::opcode_wait)) == 0)
        // actual linebreaks
          || (item.compare("\n") == 0)
        )
      ) {
      return true;
    }
  }
  
  return false;
}

/*void EmdrMsgDism::splitNametag(
    const SymbolList& src, const BlackT::TThingyTable& table,
    SymbolListSequence& dst, std::string splitSym, int tagSizeLimit) {
  SymbolListSequence splitContent;
  splitSymbolList(src, splitSym, splitContent);
  
  if ((splitContent.size() != 2)
      || (splitContent[0].size() > tagSizeLimit)
      // japanese comma
      || (containsSymbol(splitContent[0], table.getEntry(0xE200)))
      // linebreak
      || (containsSymbol(splitContent[0], table.getEntry(0xF1FF)))
      ) {
    dst.push_back(src);
    return;
  }
  
  dst = splitContent;
}*/

const BlackT::TThingyTable* EmdrMsgDism::getTargetTable() const {
  if (!doScriptConversion) return NULL;
  
  switch (scriptMode) {
  case EmdrMsgConsts::mode_raw:
    switch (font) {
    case EmdrMsgConsts::font_12x16:
      return table_12x16_raw;
      break;
    case EmdrMsgConsts::font_8x8:
      return table_8x8_raw;
      break;
    case EmdrMsgConsts::font_8x16:
      return table_8x16_raw;
      break;
    default:
      break;
    }
    break;
  case EmdrMsgConsts::mode_prep:
    switch (font) {
    case EmdrMsgConsts::font_12x16:
      return table_12x16_prep;
      break;
    case EmdrMsgConsts::font_8x8:
      return table_8x8_prep;
      break;
    case EmdrMsgConsts::font_8x16:
      return table_8x16_prep;
      break;
    default:
      break;
    }
    break;
  default:
    break;
  }
  
  throw TGenericException(T_SRCANDLINE,
                          "EmdrMsgDism::getTargetTable()",
                          std::string("Bad mode state: ")
                            + TStringConversion::intToString(scriptMode)
                            + " "
                            + TStringConversion::intToString(font));
}

void EmdrMsgDism::updateFontStateForOp(int opNum) {
  if (doScriptConversion) {
    switch (opNum) {
    case EmdrMsgConsts::opcode_textModeFull:
      oldFont = font;
      font = EmdrMsgConsts::font_12x16;
      break;
    case EmdrMsgConsts::opcode_textMode8x8:
      oldFont = font;
      font = EmdrMsgConsts::font_8x8;
      break;
    case EmdrMsgConsts::opcode_textModeHalf:
      oldFont = font;
      font = EmdrMsgConsts::font_8x16;
      break;
    case EmdrMsgConsts::opcode_printModeKatakana:
      shortKanaType = EmdrMsgConsts::shortKanaType_katakana;
      break;
    case EmdrMsgConsts::opcode_printModeHiragana:
      shortKanaType = EmdrMsgConsts::shortKanaType_hiragana;
      break;
    default:
      break;
    }
    
    switch (scriptMode) {
    case EmdrMsgConsts::mode_raw:
      switch (opNum) {
      case EmdrMsgConstsRaw::opcode_restoreTextMode:
        font = oldFont;
        break;
      default:
        break;
      }
      break;
    case EmdrMsgConsts::mode_prep:
      // in prep mode, every first use of op 07 is internally converted to
      // op 06 (switch to 8x16), and every second use remains as op 07
      switch (opNum) {
      case EmdrMsgConstsPrep::opcode_swapHalfTextMode:
        if (prepOp07Activated) {
          font = oldFont;
        }
        else {
          oldFont = font;
          font = EmdrMsgConsts::font_8x16;
        }
        prepOp07Activated = !prepOp07Activated;
        break;
      default:
        break;
      }
      break;
    default:
      break;
    }
  }
}

void EmdrMsgDism::resetFontState() {
  font = EmdrMsgConsts::font_12x16;
//  oldFont = EmdrMsgConsts::font_12x16;
  shortKanaType = EmdrMsgConsts::shortKanaType_hiragana;
  prepOp07Activated = false;
}


}

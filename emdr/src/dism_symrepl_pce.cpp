#include "pce/okiadpcm.h"
#include "pce/PcePalette.h"
#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TGraphic.h"
#include "util/TStringConversion.h"
#include "util/TPngConversion.h"
#include "util/TCsv.h"
#include "util/TFileManip.h"
#include "util/TStringSearch.h"
#include "util/TParse.h"
#include "exception/TGenericException.h"
#include <vector>
#include <string>
#include <map>
#include <iostream>
#include <sstream>

using namespace std;
using namespace BlackT;
using namespace Pce;

// TODO: make configurable
const static int leftSideWidth = 29;
const static int addrWidth = 6;

struct Symbol {
  enum Type {
    type_int,
    type_string
  };
  
  Type type;
  std::string strVal;
  int intVal;
};

struct SymbolList {
  
  std::map<std::string, Symbol> nameToVal;
  std::map<std::string, std::string> stringValToName;
};

struct BaseEntry {
  std::string leftContent;
  std::string mainContent;
};

struct IncludedFileEntry {
  
};

void readSymbolList(SymbolList& dst, TBufStream& scriptIfs,
    std::map<std::string, IncludedFileEntry> includedFileList
      = std::map<std::string, IncludedFileEntry>()) {
/*  if (recursionDepth >= 100) {
    throw TGenericException(T_SRCANDLINE,
                            "readSymbolList()",
                            "Recursion limit reached");
  }*/
   
  while (!scriptIfs.eof()) {
    std::string line;
    scriptIfs.getLine(line);
    
    TBufStream ifs;
    ifs.writeString(line);
    ifs.seek(0);
    
    TParse::skipSpace(ifs);
    
    // ignore empty or whitespace-only lines
    if (ifs.eof()) continue;
    
    // ignore comment lines
    if (ifs.peek() == ';') {
      continue;
    }
    
    std::string cmd = TParse::getSpacedSymbol(ifs);
    if (cmd.compare(".include") == 0) {
      std::string name = TParse::matchString(ifs);
      if (!TFileManip::fileExists(name)) {
        throw TGenericException(T_SRCANDLINE,
                                "readSymbolList()",
                                std::string("Included nonexistent file: ")
                                + name);
      }
      
      // do not allow files to be included more than once,
      // as this doesn't make sense for what we're doing
      if (includedFileList.find(name) == includedFileList.end()) {
        includedFileList[name] = IncludedFileEntry();
        TBufStream includeIfs;
        includeIfs.open(name.c_str());
        readSymbolList(dst, includeIfs, includedFileList);
      }
    }
    else if (cmd.compare(".define") == 0) {
      std::string name = TParse::getSpacedSymbol(ifs);
      
      Symbol sym;
      
      TParse::skipSpace(ifs);
      if (ifs.peek() == '$') {
/*        ifs.get();
        std::string convStr("0x");
        convStr += TParse::getSpacedSymbol(ifs);
        sym.type = Symbol::type_int;
        sym.intVal = TStringConversion::stringToInt(convStr);*/
        // HACK: just treat these as string replacements
        sym.type = Symbol::type_string;
        sym.strVal = TParse::getSpacedSymbol(ifs);
      }
      else if (TParse::checkInt(ifs)) {
        sym.type = Symbol::type_int;
        sym.intVal = TParse::matchInt(ifs);
      }
      else {
        continue;
      }
      
      dst.nameToVal[name] = sym;
      if (sym.type == Symbol::type_string) {
        dst.stringValToName[sym.strVal] = name;
      }
    }
  }
}

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "Disassembly symbol replacer" << endl;
    cout << "Usage: " << argv[0] << " <dismfile> <outfile> [options]" << endl;
    cout << "Options: " << endl;
    cout << "  --sym <file>   Adds a symbol file for evaluation" << endl;
    cout << "  --base <file>  Sets disassembly file as base for symbol replacement.\n"
        <<  "                 Raw line data will be drawn from this file, then substituted\n"
        <<  "                 and merged with the primary source file." << endl;
    return 0;
  }
  
  std::string dismFileName(argv[1]);
  std::string outFileName(argv[2]);
  
  SymbolList symbols;
  for (int i = 3; i < argc - 1; i++) {
    if (strcmp(argv[i], "--sym") == 0) {
      std::string filename(argv[i + 1]);
      TBufStream ifs;
      ifs.open(filename.c_str());
      readSymbolList(symbols, ifs);
    }
  }
  
  std::map<std::string, BaseEntry> baseLineToContent;
  for (int i = 3; i < argc - 1; i++) {
    if (strcmp(argv[i], "--base") == 0) {
      std::string filename(argv[i + 1]);
      TBufStream ifs;
      ifs.open(filename.c_str());
      
      while (!ifs.eof()) {
        // read the left part of each line and use it as a key to that line's
        // content
        
        std::string line;
        ifs.getLine(line);
        if (line.empty()) {
          continue;
        }
        
        TBufStream lineIfs;
        lineIfs.writeString(line);
        lineIfs.seek(0);
        
        TParse::skipSpace(lineIfs);
        int leftSpaceSize = lineIfs.tell();
        if (lineIfs.eof() || (lineIfs.peek() == ';')) {
          continue;
        }
        
        // read address portion of line
        std::string addrContent;
        int addrW = std::min(addrWidth, lineIfs.remaining());
        lineIfs.readFixedLenString(addrContent, addrW);
        
        // read full left side of line
        lineIfs.seek(leftSpaceSize);
        std::string leftContent;
        int leftWidth = std::min(leftSideWidth, lineIfs.remaining());
        lineIfs.readFixedLenString(leftContent, leftWidth);
        
        std::string remaining;
        lineIfs.getLine(remaining);
        
        BaseEntry entry;
        entry.leftContent = leftContent;
        entry.mainContent = remaining;
        
        baseLineToContent[addrContent] = entry;
      }
    }
  }
  
  TBufStream ifs;
  ifs.open(dismFileName.c_str());
  
  std::ostringstream oss;
  
  while (!ifs.eof()) {
    std::string line;
    ifs.getLine(line);
    if (line.empty()) {
      oss << std::endl;
      continue;
    }
//    std::cerr << line << std::endl;
    
    TBufStream lineIfs;
    lineIfs.writeString(line);
    lineIfs.seek(0);
    
    TParse::skipSpace(lineIfs);
    int leftSpaceSize = lineIfs.tell();
/*    std::string first = TParse::getSpacedSymbol(lineIfs);
    if ((first.size() > 0) && (first[0] == ';')) {
      oss << line << std::endl;
      continue;
    }*/
    if (lineIfs.eof() || (lineIfs.peek() == ';')) {
      oss << line << std::endl;
      continue;
    }
    
    std::string leftAddr;
    int addrW = std::min(addrWidth, lineIfs.remaining());
    lineIfs.readFixedLenString(leftAddr, addrW);
    
    lineIfs.seek(leftSpaceSize);
    std::string leftContent;
    int leftWidth = std::min(leftSideWidth, lineIfs.remaining());
    lineIfs.readFixedLenString(leftContent, leftWidth);
    
    if (!baseLineToContent.empty()) {
      auto findIt = baseLineToContent.find(leftAddr);
      if (findIt != baseLineToContent.end()) {
  //      std::cerr << "here" << std::endl;
        leftContent = findIt->second.leftContent;
        lineIfs = TBufStream();
        lineIfs.writeString(findIt->second.mainContent);
        lineIfs.seek(0);
      }
      else {
        std::cerr << "Mismatch between primary and base disassembly files."
          << std::endl;
        std::cerr << "  Address " << leftAddr
          << " could not be found in the base file." << std::endl;
        return 1;
      }
    }
    
    for (int i = 0; i < leftSpaceSize; i++) oss << " ";
    oss << leftContent;
//    oss << std::endl;
//    continue;
    
    std::string opName = TParse::getSpacedSymbol(lineIfs);
    TParse::skipSpace(lineIfs);
    
    oss << opName;
    
    std::vector<std::string> args;
    while (!lineIfs.eof()) {
      std::string arg = TParse::getUntilSpaceOrChars(lineIfs, ",");
      if (arg.empty()) break;
      args.push_back(arg);
      TParse::skipSpace(lineIfs);
    }
    
    if (!args.empty()) oss << " ";
    
    for (std::vector<std::string>::size_type i = 0; i < args.size(); i++) {
      if (i != 0) oss << ",";
      
      const auto& item = args[i];
      
      TBufStream ifs;
      ifs.writeString(item);
      ifs.seek(0);
      // don't modify constants
      if (ifs.peek() == '#') {
//        oss << ifs.get();
        oss << item;
        continue;
      }
      
      if (ifs.peek() == '{') {
//        std::string symName = TParse::getUntilChars(ifs, "}");
        oss << item;
        continue;
      }
      
      if (ifs.peek() == '(') {
        oss << ifs.get();
      }
      
      if (ifs.peek() == '[') {
        ifs.get();
        std::string symVal = TParse::getUntilChars(ifs, "]");
        auto findIt = symbols.stringValToName.find(symVal);
        if (findIt != symbols.stringValToName.end()) {
          oss << "{" << findIt->second << " [" << findIt->first << "]" << "}";
//          continue;
        }
        else {
          oss << "[" << symVal << "]";
//          continue;
        }
        
        while (!ifs.eof()) {
          oss << ifs.get();
        }
      }
      else {
        std::string symVal = TParse::getUntilChars(ifs, ")");
        auto findIt = symbols.stringValToName.find(symVal);
        if (findIt != symbols.stringValToName.end()) {
          oss << "{" << findIt->second << " [" << findIt->first << "]" << "}";
          
//          while (!ifs.eof()) {
//            char next = ifs.get();
//            if (next != ' ') oss << next;
//          }
//          continue;
        }
        else {
          oss << symVal;
//          continue;
        }
        
        if (ifs.tell() >= 1) {
          ifs.seekoff(-1);
          if (ifs.peek() == ')') oss << ifs.get();
        }
      }
    }
    
    oss << std::endl;
    
/*    char content[21];
    lineIfs.read(content, sizeof(content));
    int endpos = sizeof(content) - 1;
    while ((endpos > 0) && isspace(content[endpos])) --endpos;
    
    std::string quotestr(content, endpos + 1);
    quotestr += " ";
    oss << "    \"" << quotestr << "\"" << std::endl;*/
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  ofs.save(outFileName.c_str());
  
  return 0;
}

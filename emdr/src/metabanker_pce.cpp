#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TParse.h"
#include "util/TOpt.h"
#include "exception/TException.h"
#include <string>
#include <vector>
#include <map>
#include <iostream>
#include <fstream>
#include <sstream>

using namespace std;
using namespace BlackT;
        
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
}*/

const static int metabankSize = 0x10000;

bool ignoreMissingFiles = false;

std::map<std::string, TBufStream> cachedFiles;

struct MetabankCommand {
  enum Type {
    type_importBank,
    type_addEmptyBank,
    type_outputInclude,
    type_makeBankLabel
  };
  
  Type type;
  std::string name;
  std::string srcFile;
  std::string dstFile;
  int srcOffset;
  int dstOffset;
  int size;
  int loadAddr;
  
  std::vector<std::string> srcCopyNameList;
};

enum Mode {
  mode_none,
  mode_split,
  mode_merge
};

std::string asDollarHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  str = std::string("$") + str;
  return str;
}

class MetabankerFileNotFoundException : public TException {
public:
  MetabankerFileNotFoundException(std::string filename__)
    : filename_(filename__) {
    errorString = std::string("File not found: ")
      + filename_;
  }
  
  std::string filename() const {
    return filename_;
  }
  
  const char* what() const noexcept {
    return errorString.c_str();
  }
protected:
  std::string filename_;
  std::string errorString;
};

TBufStream& getCachableFile(std::string name) {
  auto findIt = cachedFiles.find(name);
  if (findIt != cachedFiles.end()) return findIt->second;
  
  if (!TFileManip::fileExists(name)) {
    throw MetabankerFileNotFoundException(name);
  }
  
  cachedFiles[name] = TBufStream();
  TBufStream& ifs = cachedFiles.at(name);
  ifs.open(name.c_str());
  return ifs;
}

void splitMetabankFile(
    const std::vector<MetabankCommand>& commands, std::string inName) {
  TBufStream ifs;
  ifs.open(inName.c_str());
  for (const auto& command: commands) {
    switch (command.type) {
    case MetabankCommand::type_importBank:
    case MetabankCommand::type_addEmptyBank:
    {
      int nextPos = ifs.tell() + metabankSize;
      if (!command.dstFile.empty()) {
//      TBufStream ofs;
//      if (TFileManip::fileExists(command.dstFile))
//        ofs.open(command.dstFile.c_str());
//      else
//        TFileManip::createDirectoryForFile(command.dstFile);
      
//      try {
        TBufStream& ofs = getCachableFile(command.dstFile);
        
        ofs.seek(command.dstOffset);
        
        ifs.seekoff(command.loadAddr);
      
        int size = command.size;
        if (size == 0) {
          int basePos = ifs.tell();
          // HACK: jesus christ.
          // we have no way of knowing where the file ends, so assume
          // any trailing FF sequence is padding.
          // allow a tolerance of 2 bytes.
          // DO NOT END A FILE WITH A MEANINGFUL SEQUENCE OF MORE THAN 2
          // "FF" BYTES. they will be lost.
          ifs.seek(nextPos - 1);
          while (ifs.tell() >= basePos) {
            if ((int)(unsigned char)ifs.peek() != 0xFF) {
              ifs.get();
              break;
            }
            ifs.seekoff(-1);
          }
          if (ifs.tell() == basePos) ifs.seek(nextPos - 2);
          size = (ifs.tell() - basePos) + 2;
          ifs.seek(basePos);
        }
        
        ofs.writeFrom(ifs, size);
  //      ofs.save(command.dstFile.c_str());
/*      }
      catch (MetabankerFileNotFoundException& e) {
        if (ignoreMissingFiles) {
          std::cout << "Ignoring missing file: " << e.filename() << std::endl;
        }
        else {
          throw e;
        }
      }*/
      }
      
      ifs.seek(nextPos);
    }
      break;
/*    case MetabankCommand::type_addEmptyBank:
    {
      int nextPos = ifs.tell() + metabankSize;
      
      TBufStream ofs;
      if (TFileManip::fileExists(command.dstFile))
        ofs.open(command.dstFile.c_str());
      else
        TFileManip::createDirectoryForFile(command.dstFile);
      
      ofs.seek(command.srcOffset);
      ofs.writeFrom(ifs, command.size);
      
      ofs.save(command.dstFile.c_str());
      ifs.seek(nextPos);
    }
      break;*/
    case MetabankCommand::type_outputInclude:
    {
      
    }
      break;
    case MetabankCommand::type_makeBankLabel:
      break;
    default:
      break;
    }
  }
  
  // output all written files
  for (auto& item: cachedFiles) {
    std::string name = item.first;
    TBufStream& ofs = item.second;
    if (!TFileManip::fileExists(name))
      TFileManip::createDirectoryForFile(name);
    ofs.save(name.c_str());
  }
}

void makeMetabankFile(
    const std::vector<MetabankCommand>& commands, std::string outName) {
  TBufStream ofs;
  for (const auto& command: commands) {
    switch (command.type) {
    case MetabankCommand::type_importBank:
    {
//      TBufStream ifs;
//      ifs.open(command.srcFile.c_str());
      try {
        TBufStream& ifs = getCachableFile(command.srcFile);
        ifs.seek(command.srcOffset);
        
  //      std::cerr << command.srcFile << " " << ifs.size() << " " << command.srcOffset << " " << command.size << std::endl;
        int size = command.size;
        if (size == 0) size = ifs.remaining();
        
        // pre-padding
        for (int i = 0; i < command.loadAddr; i++) ofs.put(0xFF);
        
        // content
        ofs.writeFrom(ifs, size);
        
        // post-padding
        int remainder = metabankSize - (command.loadAddr + size);
        for (int i = 0; i < remainder; i++) ofs.put(0xFF);
        
        // if any copies are to be exported, separately output those
        if (!command.srcCopyNameList.empty()) {
          TBufStream copyOfs;
          ifs.seek(command.srcOffset);
          copyOfs.writeFrom(ifs, size);
          
          for (const auto& item: command.srcCopyNameList) {
            copyOfs.save(item.c_str());
          }
        }
      }
      catch (MetabankerFileNotFoundException& e) {
        if (ignoreMissingFiles) {
          std::cout << "Ignoring missing file: " << e.filename() << std::endl;
        }
        else {
          throw e;
        }
      }
    }
      break;
    case MetabankCommand::type_addEmptyBank:
    {
      for (int i = 0; i < metabankSize; i++) ofs.put(0xFF);
    }
      break;
    case MetabankCommand::type_outputInclude:
    {
      std::ostringstream oss;
      int metabankNum = 0;
      for (const auto& command: commands) {
        switch (command.type) {
        case MetabankCommand::type_importBank:
        case MetabankCommand::type_addEmptyBank:
          oss << ".define metabank_" << command.name
            << " " << asDollarHex(metabankNum) << std::endl;
          oss << "  .define metabank_" << command.name
            << "_loadAddr " << asDollarHex(command.loadAddr) << std::endl;
          oss << "  .define metabank_" << command.name
            << "_size " << asDollarHex(command.size) << std::endl;
          ++metabankNum;
          break;
        case MetabankCommand::type_makeBankLabel:
          oss << ".define metabank_" << command.name
            << " " << asDollarHex(metabankNum) << std::endl;
          break;
        default:
          break;
        }
      }
      
      oss << std::endl;
      oss << ".define numMetabanks"
        << " " << asDollarHex(metabankNum) << std::endl;
      
      TBufStream ofs;
      ofs.writeString(oss.str());
      TFileManip::createDirectoryForFile(command.dstFile);
      ofs.save(command.dstFile.c_str());
    }
      break;
    case MetabankCommand::type_makeBankLabel:
      break;
    default:
      break;
    }
  }
  
//  std::cerr << outName << std::endl;
  TFileManip::createDirectoryForFile(outName);
  ofs.save(outName.c_str());
}

int main(int argc, char* argv[]) {
  if (argc < 4) {
    std::cout << "Metabank splitter/merger" << std::endl;
    std::cout << "Usage: " << argv[0]
      << " <mode> <scriptfile> <metabankfile> [args]"
      << std::endl;
    std::cout << "Mode can be \"merge\" or \"split\"." << std::endl;
    std::cout << "Arguments:" << std::endl;
    std::cout << "  --ignoremissingfiles   Ignore nonexistent files"
      << std::endl;
    return 0;
  }
  
  Mode mode = mode_none;
  
  std::string modeStr(argv[1]);
  
  if (modeStr.compare("split") == 0) {
    mode = mode_split;
  }
  else if (modeStr.compare("merge") == 0) {
    mode = mode_merge;
  }
  else {
    std::cerr << "Unknown mode: " << modeStr << std::endl;
    return 1;
  }
  
  std::string scriptFileStr(argv[2]);
  std::string metabankFileStr(argv[3]);
  
  ignoreMissingFiles = TOpt::hasFlag(argc, argv, "--ignoremissingfiles");
  
  std::vector<MetabankCommand> commands;
  
  TBufStream scriptIfs;
  scriptIfs.open(scriptFileStr.c_str());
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
    if ((ifs.remaining() >= 2)) {
      if (ifs.peek() == '/') {
        ifs.get();
        if (ifs.peek() == '/') continue;
        ifs.seekoff(-1);
      }
    }
    
    MetabankCommand command;
    
    std::string commandName = TParse::getSpacedSymbol(ifs);
    if (commandName.compare("importbank") == 0) {
      command.type = MetabankCommand::type_importBank;
      command.name = TParse::matchString(ifs);
      command.srcFile = TParse::matchString(ifs);
      command.dstFile = TParse::matchString(ifs);
      command.srcOffset = TParse::matchInt(ifs);
      command.size = TParse::matchInt(ifs);
      command.loadAddr = TParse::matchInt(ifs);
      
      // patch at src offset by default.
      // can be manually overriden with DSTOFFSET directive if e.g. we want to
      // import from an ISO but output result to a new, separate file.
      command.dstOffset = command.srcOffset;
      
      while (!ifs.eof()) {
        std::string nextSym = TParse::getSpacedSymbol(ifs);
        if (nextSym.empty()) break;
        
        if (nextSym.compare("DSTOFFSET") == 0) {
          command.dstOffset = TParse::matchInt(ifs);
        }
        else if (nextSym.compare("COPYSRCTO") == 0) {
          command.srcCopyNameList.push_back(TParse::matchString(ifs));
        }
        else {
          std::cerr << "Unknown command: " << nextSym << std::endl;
          return 1;
        }
      }
    }
    else if (commandName.compare("addemptybank") == 0) {
      command.type = MetabankCommand::type_addEmptyBank;
      command.name = TParse::matchString(ifs);
      command.dstFile = TParse::matchString(ifs);
      command.srcOffset = TParse::matchInt(ifs);
      command.size = TParse::matchInt(ifs);
      command.loadAddr = TParse::matchInt(ifs);
      
      command.dstOffset = command.srcOffset;
    }
    else if (commandName.compare("outputinclude") == 0) {
      command.type = MetabankCommand::type_outputInclude;
      command.dstFile = TParse::matchString(ifs);
    }
    else if (commandName.compare("makebanklabel") == 0) {
      command.type = MetabankCommand::type_makeBankLabel;
      command.name = TParse::matchString(ifs);
    }
    else {
      std::cerr << "Unknown command: " << commandName << std::endl;
      return 1;
    }
    
    commands.push_back(command);
  }
  
  switch (mode) {
  case mode_split:
    splitMetabankFile(commands, metabankFileStr);
    break;
  case mode_merge:
    makeMetabankFile(commands, metabankFileStr);
    break;
  default:
    
    break;
  }
  
  return 0;
}

#include "emdr/EmdrCmpBetterAlt2.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TByte.h"
#include "exception/TGenericException.h"
#include <vector>
#include <map>
#include <iostream>
#include <algorithm>

using namespace BlackT;

namespace Pce {

int EmdrCmpBetterAlt2::currentCommandWord = 0;
int EmdrCmpBetterAlt2::currentCommandWordWritePos = 0;
int EmdrCmpBetterAlt2::currentCommandWordBitNum = 0;
int EmdrCmpBetterAlt2::currentSizeByteWritePos = 0;
bool EmdrCmpBetterAlt2::currentSizeByteInitialized = false;

void EmdrCmpBetterAlt2::decmpText(BlackT::TStream& ifs, BlackT::TStream& ofs,
    int inputSize) {
  int endPos = ifs.tell() + inputSize;
  
  int cmdBitMask = 0x00;
  int cmdByte = 0x00;
  
  int compressionLenByte = 0x00;
  bool compressionLenNybblePending = false;
  
  char lookbackBuffer[0x100];
  std::memset(lookbackBuffer, 0, 0x100);
  int lookbackBufferPos = 0xEF;
  
  while (ifs.tell() < endPos) {
    if (cmdBitMask == 0) {
      cmdByte = ifs.readu8();
      cmdBitMask = 0x80;
      
//      std::cerr << "cmd byte: " << std::hex << (ifs.tell() - 1) << " " << cmdByte << std::endl;
    }
    
    int cmd = (cmdByte & cmdBitMask);
    cmdBitMask >>= 1;
    
    // literal
    if (cmd != 0) {
//      std::cerr << "literal" << std::endl;
//      char c;
//      std::cin >> c;
      
      char next = ifs.get();
      
      lookbackBuffer[lookbackBufferPos] = next;
      lookbackBufferPos = (lookbackBufferPos + 1) & 0xFF;
      
      ofs.put(next);
    }
    // lookback
    else {
//      std::cerr << "lookback" << std::endl;
//      char c;
//      std::cin >> c;
      
      int lookbackGetPos = ifs.readu8();
      
/*      int compressionRunLen = 0;
      do {
        int pendingNybble;
        if (!compressionLenNybblePending) {
          compressionLenByte = ifs.readu8();
          pendingNybble = (compressionLenByte & 0xF0) >> 4;
        }
        else {
          pendingNybble = (compressionLenByte & 0x0F);
        }
        
        if (compressionRunLen != 0) {
          pendingNybble <= 4;
        }
        
        compressionRunLen |= pendingNybble;
        
      } while (compressionRunLen == 0x0F);*/
      int compressionRunLen;
      if (!compressionLenNybblePending) {
        compressionLenByte = ifs.readu8();
        compressionRunLen = (compressionLenByte & 0xF0) >> 4;
      }
      else {
        compressionRunLen = (compressionLenByte & 0x0F);
      }
      
      compressionLenNybblePending = !compressionLenNybblePending;
      
      if (compressionRunLen == 0x0E) {
        // TODO
        // fixed-len absolute run
/*        for (int i = 0; i < fixedAbsRunLen; i++) {
          char next = ifs.get();
          
          lookbackBuffer[lookbackBufferPos] = next;
          lookbackBufferPos = (lookbackBufferPos + 1) & 0xFF;
          
          ofs.put(next);
        }*/
      }
      else {
        compressionRunLen += 2;
        
        for (int i = 0; i < compressionRunLen; i++) {
          char next = lookbackBuffer[lookbackGetPos];
          lookbackGetPos = (lookbackGetPos + 1) % 0x100;
          
          lookbackBuffer[lookbackBufferPos] = next;
          lookbackBufferPos = (lookbackBufferPos + 1) % 0x100;
          
          ofs.put(next);
        }
      }
      
    }
  }
}

struct CmpCmd {
  enum Type {
    type_absolute,
    type_lookback
  };
  
  CmpCmd()
    : type(type_absolute),
      basePos(-1),
      len(-1),
      dist(-1) { }
  
  Type type;
  int basePos;
  int len;
  int dist;
  std::vector<TByte> data;
};

void EmdrCmpBetterAlt2::cmpText(BlackT::TStream& ifs, BlackT::TStream& ofs) {
  int ofsBase = ofs.tell();
  
  int uncompressedSize = ifs.remaining();
  
  int dataStart = ofs.tell();
  
  ByteMap byteMap;
  currentCommandWord = 0;
  currentCommandWordWritePos = 0;
  currentCommandWordBitNum = 0;
  currentSizeByteWritePos = 0;
  currentSizeByteInitialized = false;
  
  // init first command word
  currentCommandWordWritePos = ofs.tell();
  ofs.writeu8(0);
  
  std::vector<CmpCmd> cmdList;
  
  while (!ifs.eof()) {
    // find best lookback
    CmpSearchResult bestLookback;
    bestLookback.address = 0;
    bestLookback.length = 0;
    bestLookback = findBestLookback(ifs, byteMap);
    
    // very lazily ascertain whether it would be more efficient
    // to ignore a lookback at this position and just do an absolute
    // command instead
    CmpSearchResult bestLookbackNext;
    bestLookbackNext.address = 0;
    bestLookbackNext.length = 0;
    if (doLookbackIgnoreCheck) {
      if (!ifs.eof()) {
        ifs.seekoff(1);
        bestLookbackNext = findBestLookback(ifs, byteMap);
        ifs.seekoff(-1);
      }
    }
    
    // if lookback is efficient, add it
    if ((bestLookback.length >= minEfficientLookbackSize)
        && (bestLookbackNext.length <= bestLookback.length)
        ) {
//      std::cerr << "lookback: " << std::hex << ifs.tell() << " " << ofs.tell() << " " << currentCommandWord << " " << currentCommandWordBitNum << std::endl;
//      char c;
//      std::cin >> c;
      
      int absoluteLookbackDistance = ifs.tell() - bestLookback.address;
      
      // cap length to maximum possible
      int trueLen = bestLookback.length;
      if (trueLen > maxLookbackLength) trueLen = maxLookbackLength;
      
      if ((trueLen - 2) == fixedAbsRunToken) {
        --trueLen;
      }
      
//      writeLookbackCommand(ifs, ofs, absoluteLookbackDistance, trueLen,
//        byteMap);
      CmpCmd cmd;
      cmd.type = CmpCmd::type_lookback;
      cmd.basePos = ifs.tell();
      cmd.dist = absoluteLookbackDistance;
      cmd.len = trueLen;
      cmdList.push_back(cmd);
      
      // advance ifs
      for (int i = 0; i < trueLen; i++) {
        addByteMapEntry(ifs, byteMap);
        ifs.seekoff(1);
      }
    }
    // otherwise, add an absolute command
    else {
//      std::cerr << "absolute: " << std::hex << ifs.tell() << " " << ofs.tell() << " " << currentCommandWord << " " << currentCommandWordBitNum << std::endl;
//      char c;
//      std::cin >> c;

//      writeAbsoluteCommand(ifs, ofs, byteMap);

      if (cmdList.empty()
          || (cmdList.back().type != CmpCmd::type_absolute)
          || (cmdList.back().data.size() == fixedAbsRunMaxLen)) {
        CmpCmd cmd;
        cmd.type = CmpCmd::type_absolute;
//        cmd.dist = 0;
//        cmd.len = 1;
//        cmd.data = ifs.peek();
        cmdList.push_back(cmd);
      }
      
      addByteMapEntry(ifs, byteMap);
      cmdList.back().data.push_back(ifs.get());
    }
  }
  
  // optimize absolute runs
/*  {
    std::vector<CmpCmd> finalCmds;
    for (std::vector<CmpCmd>::size_type i = 0; i < cmdList.size(); ) {
      if (
    }
  }*/
  
  for (const auto& cmd: cmdList) {
    if (cmd.type == CmpCmd::type_absolute) {
//      std::cout << "absolute: " << cmd.data.size() << std::endl;
      if (cmd.data.size() >= fixedAbsRunMinLen) {
        writeFixedLenAbsoluteCommand(cmd.data, ofs, byteMap);
      }
      else {
        for (const auto& c: cmd.data) {
          writeAbsoluteCommand(c, ofs, byteMap);
        }
      }
    }
    else if (cmd.type == CmpCmd::type_lookback) {
//      std::cout << "lookback: " << std::hex << cmd.basePos << " " << std::hex << cmd.dist << " " << std::hex << cmd.len << std::endl;
      writeLookbackCommand(cmd.basePos, ofs, cmd.dist, cmd.len,
        byteMap);
    }
  }
  
  // write final command word if not empty
  if (currentCommandWordBitNum > 0) {
    // write command word
    int nextpos = ofs.tell();
    ofs.seek(currentCommandWordWritePos);
    ofs.writeu8(currentCommandWord);
    ofs.seek(nextpos);
  }
}

void EmdrCmpBetterAlt2::advanceCommandWordBit(BlackT::TStream& ofs) {
  // check if new command word needed
  ++currentCommandWordBitNum;
  if (currentCommandWordBitNum >= bitsPerCommandWord) {
    // write command word
    int nextpos = ofs.tell();
    ofs.seek(currentCommandWordWritePos);
    ofs.writeu8(currentCommandWord);
    ofs.seek(nextpos);
    
    // write placeholder for command word in output
    currentCommandWordWritePos = ofs.tell();
    ofs.writeu8(0);
    
    // reset fields
    currentCommandWord = 0;
    currentCommandWordBitNum = 0;
  }
}

void EmdrCmpBetterAlt2::writeAbsoluteCommand(BlackT::TByte c,
    BlackT::TStream& ofs,
    ByteMap& byteMap) {
//  addByteMapEntry(ifs, byteMap);
  ofs.put(c);
  
  // set command bit
  currentCommandWord
    |= (1 << (bitsPerCommandWord - currentCommandWordBitNum - 1));
  
  advanceCommandWordBit(ofs);
}

void EmdrCmpBetterAlt2::writeLookbackCommand(int basePos,
    BlackT::TStream& ofs, int absoluteLookbackDistance,
    int lookbackSize,
    ByteMap& byteMap) {
  if (absoluteLookbackDistance > maxLookbackRange) {
    throw TGenericException(T_SRCANDLINE,
                            "EmdrCmpBetterAlt2::writeLookbackCommand()",
                            std::string("Unencodable lookback distance: ")
                              + TStringConversion
                                ::intToString(absoluteLookbackDistance));
  }
  
  if ((lookbackSize <= 0) || (lookbackSize > maxLookbackLength)) {
    throw TGenericException(T_SRCANDLINE,
                            "EmdrCmpBetterAlt2::writeLookbackCommand()",
                            std::string("Unencodable lookback size: ")
                              + TStringConversion::intToString(lookbackSize));
  }
  
  int output = 0;
  
//  std::cerr << "x: " << std::hex << absoluteLookbackDistance << " " << lookbackSize << std::endl;
//  char c;
//  std::cin >> c;
  
//  output |= (absoluteLookbackDistance - 1);
  // source is specified as an absolute position within the decompression
  // buffer, which is written starting at 0xEF
  output |= ((0xEF + basePos - absoluteLookbackDistance) & 0xFF);
  
  // write encoded lookback
  ofs.writeu8(output);
  
  int encodedSize = (lookbackSize - 2) & 0x0F;
  if (!currentSizeByteInitialized) {
    // add new size byte and write size to high nybble
    currentSizeByteWritePos = ofs.tell();
    ofs.writeu8(encodedSize << 4);
  }
  else {
    // write to low nybble of existing byte
    int pos = ofs.tell();
    ofs.seek(currentSizeByteWritePos);
    int value = ofs.readu8();
    value |= encodedSize;
    ofs.seekoff(-1);
    ofs.writeu8(value);
    ofs.seek(pos);
  }
  
  currentSizeByteInitialized = !currentSizeByteInitialized;
  
  // leave command bit clear
//  currentCommandWord
//    |= (1 << (bitsPerCommandWord - currentCommandWordBitNum - 1));
  
  advanceCommandWordBit(ofs);
  
  // advance ifs
//  for (int i = 0; i < lookbackSize; i++) {
//    addByteMapEntry(ifs, byteMap);
//    ifs.seekoff(1);
//  }
}

void EmdrCmpBetterAlt2::writeFixedLenAbsoluteCommand(
    const std::vector<BlackT::TByte>& data,
    BlackT::TStream& ofs, ByteMap& byteMap) {
  // write first byte of data (in place of normal lookback position specifier)
  ofs.writeu8(data.at(0));
  
  for (int i = 0; i < 2; i++) {
    int encodedSize;
    if (i == 0)
      encodedSize = fixedAbsRunToken & 0x0F;
    else
      encodedSize = (data.size() - fixedAbsRunMinLen) & 0x0F;
    
    if (!currentSizeByteInitialized) {
      // add new size byte and write size to high nybble
      currentSizeByteWritePos = ofs.tell();
      ofs.writeu8(encodedSize << 4);
    }
    else {
      // write to low nybble of existing byte
      int pos = ofs.tell();
      ofs.seek(currentSizeByteWritePos);
      int value = ofs.readu8();
      value |= encodedSize;
      ofs.seekoff(-1);
      ofs.writeu8(value);
      ofs.seek(pos);
    }
    
    currentSizeByteInitialized = !currentSizeByteInitialized;
  }
  
  // write remaining data
  for (std::vector<BlackT::TByte>::size_type i = 1; i < data.size(); i++) {
    ofs.writeu8(data.at(i));
  }
  
  advanceCommandWordBit(ofs);
}

void EmdrCmpBetterAlt2::addByteMapEntry(BlackT::TStream& ifs, ByteMap& byteMap) {
//  int curAbsoluteStartPos = ifs.tell();
  
  byteMap.addByte(ifs.peek(), ifs.tell());
  
//  ifs.seek(curAbsoluteStartPos);
}

EmdrCmpBetterAlt2::CmpSearchResult EmdrCmpBetterAlt2::findBestLookback(
    BlackT::TStream& ifs, ByteMap& byteMap) {
  int startPos = ifs.tell();
  CmpSearchResult result;
  result.address = 0;
  result.length = 0;
  
  ByteMap::MatchResult mapResult = byteMap.getBestMatchingSeqPos(ifs);
  result.address = mapResult.pos;
  result.length = mapResult.len;
  
  // extend lookback as far as possible using repeats
  if ((result.length > 0) && (result.address + result.length == startPos)) {
    int seqLen = result.length;
    int extensionLen = 0;
    while (true) {
      for (int i = 0; i < seqLen; i++) {
        if (startPos + result.length + extensionLen >= ifs.size()) goto extensionDone;
        
//        std::cerr << std::hex << result.address + i << " " << std::hex << startPos + result.length + extensionLen << std::endl;
        
        ifs.seek(result.address + i);
        char value = ifs.peek();
        ifs.seek(startPos + result.length + extensionLen);
        if (ifs.peek() != value) goto extensionDone;
        
        ++extensionLen;
      }
    }
    extensionDone:
    result.length += extensionLen;
  }
  
  ifs.seek(startPos);
  return result;
}

int EmdrCmpBetterAlt2::checkMatchingCharLength(BlackT::TStream& ifs,
    int srcStrAddr, int checkStrAddr, int alreadyCheckedChars) {
//  int endPos = ifs.size();
  int maxSrcStrLen = ifs.size() - srcStrAddr;
  
  // FIXME: does this make sense?
  if (maxLookbackLength < maxSrcStrLen) maxSrcStrLen = maxLookbackLength;
  
  // size of the loop formed if the string extends past the current input pos
  int loopLen = srcStrAddr - checkStrAddr;
  
  int result = alreadyCheckedChars;
  for (int i = alreadyCheckedChars; i < maxSrcStrLen; i++) {
/*    char checkChar = 0;
    int targetAddr = checkStrAddr + i;
    if (targetAddr >= srcStrAddr) {
      ifs.seek(checkStrAddr + (i % loopLen));
      checkChar = ifs.get();
    }
    else {
      ifs.seek(targetAddr);
      checkChar = ifs.get();
    } */
    
    int targetAddr = checkStrAddr + (i % loopLen);
    ifs.seek(targetAddr);
    char checkChar = ifs.get();
    
    ifs.seek(srcStrAddr + i);
    if (checkChar != ifs.get()) {
      break;
    }
    
    ++result;
  }
  
  return result;
}

EmdrCmpBetterAlt2::RepSearchResult EmdrCmpBetterAlt2::findBestRepeat(BlackT::TStream& ifs) {
  int startPos = ifs.tell();
  RepSearchResult result;
  result.seqLen = 0;
  result.numRepeats = 0;
  
  if (ifs.remaining() < 3) return result;
  
  for (int i = 1; i <= maxRepeatSeqLen; i++) {
    int numRepsOfLen = countRepeats(ifs, i);
    if ((numRepsOfLen * i) > (result.seqLen * result.numRepeats)) {
      result.seqLen = i;
      result.numRepeats = numRepsOfLen;
    }
  }
  
  ifs.seek(startPos);
  return result;
}

int EmdrCmpBetterAlt2::countRepeats(BlackT::TStream& ifs, int seqLen) {
  int startPos = ifs.tell();
  
  if (ifs.remaining() < seqLen) return 0;
  
  std::vector<char> pattern;
  for (int i = 0; i < seqLen; i++) pattern.push_back(ifs.get());
  
  int repCount = 0;
  while (!ifs.eof()) {
    if (ifs.remaining() < seqLen) break;
    
    bool done = false;
    for (int i = 0; i < seqLen; i++) {
      if (ifs.get() != pattern[i]) {
        done = true;
        break;
      }
    }
    
    if (done) break;
    
    ++repCount;
  }
  
  ifs.seek(startPos);
  return repCount;
}




int EmdrCmpBetterAlt2::ByteMapNode::nextNodeId(0);

EmdrCmpBetterAlt2::ByteMapNode::ByteMapNode()
  : id(nextNodeId++),
    outLinks(256)
//    , inLinks(256)
    {
  
};

EmdrCmpBetterAlt2::ByteMapNode::~ByteMapNode() {
//  for (auto& item: children) {
//    delete item.second;
//  }
}

EmdrCmpBetterAlt2::ByteMap::ByteMap()
  : root(NULL),
    currentPosition(0),
    nextUpdateNode(NULL) {
  root = new ByteMapNode();
  for (int i = 0; i < 256; i++) {
    ByteMapNode* node = new ByteMapNode();
    node->value = (char)i;
    
    ByteMapNode::LinkTarget target;
    target.count = 1;
    target.node = node;
    root->outLinks[(unsigned char)i] = target;
  }
//  leaves[root->id] = root;
  
  // generate complete mapping of links so we don't have to set them up
  // on the fly
  for (int i = 0; i < 256; i++) {
    ByteMapNode* node = root->outLinks.at((unsigned char)i).node;
    for (int j = 0; j < 256; j++) {
      ByteMapNode* targetNode = root->outLinks.at((unsigned char)j).node;
      ByteMapNode::LinkTarget target;
      target.count = 0;
      target.node = targetNode;
      node->outLinks[(unsigned char)j] = target;
      
      target.node = node;
//      targetNode->inLinks[(unsigned char)i] = target;
    }
  }
  
  nextUpdateNode = root;
}

EmdrCmpBetterAlt2::ByteMap::~ByteMap() {
  for (auto& item: root->outLinks) {
    delete item.node;
  }
  delete root;
}

void EmdrCmpBetterAlt2::ByteMap::addByte(char value, int position) {
/*  if (leaves.empty()) {
//    ByteMapNode* node = root->outLinks.at(value);
//    leaves[node->id] = node;
    leaves[root->id] = root;
  }*/
  
  // copy leaf list and clear old one in preparation for adding new entries
//  std::unordered_map<int, ByteMapNode*> leafListCopy = leaves;
//  leaves.clear();
//  for (auto& item: leafListCopy) {
  {
    ByteMapNode* node = nextUpdateNode;
    
    ByteMapNode* targetNode = root->outLinks.at((unsigned char)value).node;
    
    // don't link anything to the root (it automatically gets all the
    // outLinks, and should never have any inLinks)
    if (node != root) {
      ++(node->outLinks.at((unsigned char)targetNode->value).count);
//      ++(targetNode->inLinks.at((unsigned char)node->value).count);
    }
    
    // add position to target node
//    targetNode->positions.push_back(position);
    if (!targetNode->positions.insert(position).second) {
      throw TGenericException(T_SRCANDLINE,
                              "EmdrCmpBetterAlt2::ByteMap::addByte()",
                              "Tried to insert already-existing position");
    }
    
    // add modified node to leaf list
//    leaves[targetNode->id] = targetNode;
    nextUpdateNode = targetNode;
    
    lastCacheString = currentCacheString;
    
    if (currentCacheString.size() < cacheKeySize) {
      currentCacheString += value;
    }
    else {
      for (int i = 0; i < cacheKeySize - 1; i++) {
        currentCacheString[i] = currentCacheString[i + 1];
      }
      currentCacheString[cacheKeySize - 1] = value;
    }
    
    if (currentCacheString.size() >= cacheKeySize) {
      auto& entry = cache.entries[((int)(unsigned char)currentCacheString[0] << 8) | ((int)(unsigned char)currentCacheString[1])];
//      auto& entry = cache.entries[currentCacheString];
      
      if (!entry.positions.insert(position).second) {
        throw TGenericException(T_SRCANDLINE,
                                "EmdrCmpBetterAlt2::ByteMap::addByte()",
          "Cache: Tried to insert already-existing position");
      }
      
      CachePruneQueueEntry cacheEntry;
      cacheEntry.position = position;
      cacheEntry.cacheString = currentCacheString;
      
      cachePruneQueue.push_back(cacheEntry);
      
//      std::cerr << "cache: inserted '" << currentCacheString << "' -> "
//        << position << std::endl;
    }
    
    // don't prune connections to root
    if (node != root) {
      PruneQueueEntry entry;
      
      entry.position = position - 1;
      entry.targetNode = targetNode;
      entry.sourceNode = node;
      entry.value = value;
//      if (lastCacheString.size() >= cacheKeySize) {
//        entry.cacheString = lastCacheString;
////        entry.cacheString = currentCacheString;
//      }
      
      pruneQueue.push_back(entry);
    }
  }
  
  ++currentPosition;
//  std::cerr << currentPosition << " " << pruneQueue.size() << " / " << maxWindowSize << std::endl;
  
  if (pruneQueue.size() >= maxWindowSize) {
    PruneQueueEntry entry = pruneQueue.front();
    pruneQueue.pop_front();
    
    // the value to be removed will always be the least recent one
//    entry.sourceNode->positions.pop_front();
    if (entry.sourceNode->positions.erase(entry.position) == 0) {
      throw TGenericException(T_SRCANDLINE,
                              "EmdrCmpBetterAlt2::ByteMap::addByte()",
                              "Tried to remove nonexistent position");
    }
    
/*    if (!entry.cacheString.empty()) {
      auto& cacheEntry = cache.entries.at(entry.cacheString);
      if (cacheEntry.positions.erase(entry.position) == 0) {
        throw TGenericException(T_SRCANDLINE,
                                "EmdrCmpBetterAlt2::ByteMap::addByte()",
          "Cache: Tried to remove nonexistent position");
      }
      
//      std::cerr << "cache: removed '" << entry.cacheString << "' -> "
//        << entry.position << std::endl;
      
      // TODO: is erasing emptied slots better or worse for efficiency?
//      if (cacheEntry.positions.empty()) {
//        cache.entries.erase(entry.cacheString);
//      }
    }*/
    
//    std::cerr << "pruning: " << entry.position << " " << (int)entry.sourceNode->value << " " << (int)entry.targetNode->value << " " << (entry.sourceNode->outLinks.at(entry.targetNode->value).count) << " " << (entry.targetNode->inLinks.at(entry.sourceNode->value).count) << std::endl;
    
    if (entry.sourceNode != root) {
//      std::cerr << "disconnecting: " << entry.position << " " << (int)entry.sourceNode->value << " " << (int)entry.targetNode->value << " " << (entry.sourceNode->outLinks.at(entry.targetNode->value).count) << " " << (entry.targetNode->inLinks.at(entry.sourceNode->value).count) << std::endl;
      
      --(entry.sourceNode->outLinks.at((unsigned char)entry.targetNode->value).count);
//      --(entry.targetNode->inLinks.at((unsigned char)entry.sourceNode->value).count);
    }
    
  }
  
  // FIXME: is (cacheKeySize - 1) correct?
  if (cachePruneQueue.size() >= maxWindowSize - (cacheKeySize - 1)) {
    CachePruneQueueEntry entry = cachePruneQueue.front();
    cachePruneQueue.pop_front();
    
    if (!entry.cacheString.empty()) {
      auto& cacheEntry = cache.entries.at(((int)(unsigned char)entry.cacheString[0] << 8) | ((int)(unsigned char)entry.cacheString[1]));
//      auto& cacheEntry = cache.entries.at(entry.cacheString);
      if (cacheEntry.positions.erase(entry.position) == 0) {
        throw TGenericException(T_SRCANDLINE,
                                "EmdrCmpBetterAlt2::ByteMap::addByte()",
          "Cache: Tried to remove nonexistent position");
      }
      
//      std::cerr << "cache: removed '" << entry.cacheString << "' -> "
//        << entry.position << std::endl;
      
      // TODO: is erasing emptied slots better or worse for efficiency?
//      if (cacheEntry.positions.empty()) {
//        cache.entries.erase(entry.cacheString);
//      }
    }
  }
  
//  std::cerr << currentPosition << " " << rootHeight << " " << leaves.size() << " " << ByteMapNode::nextNodeId << std::endl;
//  char c;
//  std::cin >> c;
}

EmdrCmpBetterAlt2::ByteMap::MatchResult EmdrCmpBetterAlt2::ByteMap::getBestMatchingSeqPos(BlackT::TStream& src) {
  MatchResult result;
  result.pos = -1;
  result.len = -1;
  
  int startPos = src.tell();
  
  ByteMapNode* node = root;
//  ByteMapNode* smallestPositionSetNode = NULL;
  int depth = 0;
//  int smallestPositionSetNodeDepth = -1;
//  int lowestPossibleStartingPos = -1;
  std::list<int> posSet;
  while (!src.eof()) {
    char next = src.get();
    
    #if RUXCMP_DEBUG_OUTPUT_ON
    std::cerr << std::hex << src.tell() - 1 << " " << (int)next  << " " << depth << std::endl;
    #endif
    
    ByteMapNode::LinkTarget target = node->outLinks.at((unsigned char)next);
    if (target.count == 0) {
      #if RUXCMP_DEBUG_OUTPUT_ON
      std::cerr << "stopped" << std::endl;
      #endif
      // HACK
      ++(posSet.back());
      break;
    }
    ByteMapNode* oldNode = node;
    node = target.node;
    
/*    if ((smallestPositionSetNode == NULL)
        || (node->positions.size() < smallestPositionSetNode->positions.size())) {
      smallestPositionSetNode = node;
      smallestPositionSetNodeDepth = depth;
    }*/
    
    // can happen e.g. if root links to an unmapped node
    if (node->positions.size() == 0) {
      // HACK
      ++(posSet.back());
      break;
    }
    
    if (posSet.empty()) {
//      posSet = node->positions;
      std::vector<int> sortVec;
      // FIXME: arbitrary value
      sortVec.reserve(256);
      
      const auto* srcSet = &(node->positions);
      
      bool cacheHit = false;
      std::string cacheKey;
      if (src.remaining() >= (cacheKeySize - 1)) {
        cacheKey += next;
        for (int i = 0; i < (cacheKeySize - 1); i++) {
          cacheKey += src.get();
        }
        src.seekoff(-(cacheKeySize - 1));
        
//        auto findIt = cache.entries.find(cacheKey);
//        if (findIt != cache.entries.end() && !findIt->second.positions.empty()) {
        int cacheId = ((int)(unsigned char)cacheKey[0] << 8) | ((int)(unsigned char)cacheKey[1]);
        if (!cache.entries[cacheId].positions.empty()) {
          srcSet = &(cache.entries[cacheId].positions);
          cacheHit = true;
/*          std::cerr << "cache: hit '" << cacheKey << "' -> ";
          for (const auto& item: *srcSet) {
            std::cerr << item;
          }
          std::cerr << std::endl;*/
        }
      }
      
      for (const auto& item: *srcSet) {
//        posSet.push_back(item);
        sortVec.push_back(item);
      }
      // TODO: i'd really rather sort this only when we're done, but the
      // code below relies on the last element being the highest.
      // christ, c++ won't sort a list for you, huh?
//      std::sort(posSet.begin(), posSet.end());
      std::sort(sortVec.begin(), sortVec.end());
      for (const auto& item: sortVec) posSet.push_back(item);
      

      #if RUXCMP_DEBUG_OUTPUT_ON
      std::cerr << "loaded posset: ";
      for (const auto& item: posSet) std::cerr << std::hex << item << " ";
      std::cerr << std::endl;
      #endif
      
      if (cacheHit) {
        node = root->outLinks.at((unsigned char)cacheKey[cacheKey.size() - 1]).node;
        depth += (cacheKeySize - 1);
        src.seekoff((cacheKeySize - 1));
        goto posSetUpdateDone;
      }
    }
//    else if (posSet.size() == 1) { }
    else {
      // increment all positions in posSet, then remove any that are not
      // found in the current node's set.
      // if this would result in an empty set, we're done.
      for (auto& item: posSet) ++item;
      
      // if posSet is empty after the checks below (i.e. this node is not one
      // that is actually on the chain we followed to get here, and we are done)
      // then we return this most recent matching position as the final result
      int lastMatchingPos = posSet.back();
      
      #if RUXCMP_DEBUG_OUTPUT_ON
      std::cerr << "input posset: ";
      for (const auto& item: posSet) std::cerr << std::hex << item << " ";
      std::cerr << std::endl;
      
      std::cerr << "checking against posset: ";
      for (const auto& item: node->positions) std::cerr << std::hex << item << " ";
      std::cerr << std::endl;
      #endif
      
/*      auto it1 = node->positions.begin();
      auto it2 = posSet.begin();
      
      // both lists are sorted and values within each list are unique, so:
      // - the next value we want to find is it2.
      //   advance it1 until we reach the end or find something greater than
      //   or equal to it.
      // - if we reached the end, we're done
      // - if equal, advance it2 and repeat
      // - if greater, erase it2, then advance and repeat
      // - when it2 reaches the end of posSet, we're done
      
      while (it2 != posSet.end()) {
        // any positions greater than the end of the window will obviously
        // never be matched, so eliminate them
        if (*it2 >= currentPosition) {
          auto next = it2;
          ++next;
          posSet.erase(it2);
          it2 = next;
          continue;
        }
        
        while ((it1 != node->positions.end()) && (*it1 < *it2)) ++it1;
        
        if (it1 == node->positions.end()) {
          // we reached the end of the position list, and all remaining entries
          // in posSet are greater than the node's position list
          
          // remove everything through the end of posSet
          #if RUXCMP_DEBUG_OUTPUT_ON
          std::cerr << "eliminating end: ";
          #endif
          while (it2 != posSet.end()) {
            #if RUXCMP_DEBUG_OUTPUT_ON
            std::cerr << std::hex << (int)(*it2) << " ";
            #endif
            auto next = it2;
            ++next;
            posSet.erase(it2);
            it2 = next;
          }
          #if RUXCMP_DEBUG_OUTPUT_ON
          std::cerr << std::endl;
          #endif
          
          #if RUXCMP_DEBUG_OUTPUT_ON
          std::cerr << "remaining posset: ";
          for (const auto& item: posSet) std::cerr << std::hex << item << " ";
          std::cerr << std::endl;
          #endif
          
          break;
        }
        else {
//        std::cerr << *it1 << " " << *it2 << std::endl;
        
          if (*it1 == *it2) {
            #if RUXCMP_DEBUG_OUTPUT_ON
            std::cerr << "accepting " << (int)(*it2) << std::endl;
            #endif
            ++it2;
          }
          else {
            #if RUXCMP_DEBUG_OUTPUT_ON
            std::cerr << "removing " << (int)(*it2) << std::endl;
            #endif
            auto next = it2;
            ++next;
            posSet.erase(it2);
            it2 = next;
          }
        }
      }*/
      
      auto it2 = posSet.begin();
      while (it2 != posSet.end()) {
        if (node->positions.find(*it2) == node->positions.end()) {
          auto next = it2;
          ++it2;
          posSet.erase(next);
        }
        else ++it2;
      }
      
      // if no match, the previous node was the end of the chain.
      // use final good pos and stop.
      if (posSet.empty()) {
        #if RUXCMP_DEBUG_OUTPUT_ON
        std::cerr << "set emptied" << std::endl;
        #endif
//        posSet.push_back(lastMatchingPos - depth);
        posSet.push_back(lastMatchingPos);
        goto checkLoopDone;
      }
      
      // if we eliminated all but one possibility, set it to the starting
      // position
//      if (posSet.size() == 1) {
//        posSet.back() -= depth;
//      }
    }
    posSetUpdateDone:
    
    ++depth;
    
    // HACK: edge case i don't feel like doing more work for
    if (src.eof() && (posSet.size() > 1)) {
      // we know the final value is the one that will get used
      posSet.back() += 1;
      break;
    }
    else if (src.eof() && (posSet.size() == 1)) {
      // we know the final value is the one that will get used
      posSet.back() += 1;
      break;
    }
  }
  checkLoopDone:
  
  src.seek(startPos);
  
//  result.len = src.tell() - startPos - 1;
  result.len = depth;
  if (result.len <= 0) return result;
  if (result.pos != -1) return result;
  
  // if we failed to narrow down to one position, then any matched position
  // will do
  if (posSet.size() > 1) {
    #if RUXCMP_DEBUG_OUTPUT_ON
    std::cerr << "final posset: ";
    for (const auto& item: posSet) std::cerr << std::hex << item << " ";
    std::cerr << std::endl;
    #endif
    
    result.pos = posSet.back() - depth;
  }
  else {
    result.pos = posSet.back() - depth;
  }
  
  // in the event that multiple positions are possible, arbitrarily use the most
  // recent one
//  result.pos = posSet.back();
  return result;
}

/*void EmdrCmpBetterAlt2::ByteMap::prune(int position, BlackT::TStream& src) {
  // TODO: very inefficient, should maintain queue of which position went to
  // which node and just pop one link at a time when it's full
  for (auto& item: root->outLinks) {
    ByteMapNode* node = item.second;
    if (node->positions.erase(position) == 0) {
//      throw TGenericException(T_SRCANDLINE,
//                              "EmdrCmpBetterAlt2::ByteMap::prune()",
//                              std::string("Required position value missing"));
    }
  }
}*/


}

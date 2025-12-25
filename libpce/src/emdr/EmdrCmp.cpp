#include "emdr/EmdrCmp.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TByte.h"
#include "exception/TGenericException.h"
#include <vector>
#include <map>
#include <iostream>

using namespace BlackT;

namespace Pce {

EmdrCmp::StringCacheTable EmdrCmp::currentCache = StringCacheTable();
int EmdrCmp::lastCacheClean = 0;
int EmdrCmp::currentCommandWord = 0;
int EmdrCmp::currentCommandWordWritePos = 0;
int EmdrCmp::currentCommandWordBitNum = 0;
int EmdrCmp::currentSizeByteWritePos = 0;
bool EmdrCmp::currentSizeByteInitialized = false;

/*005552  A9 00                lda #$00
005554  D0 31                bne [$5587]
; if no run active
  ; fetch new cmd byte if needed
  005556  46 35                lsr {game_compressedTextCmdProgress [$35]}
  005558  90 0C                bcc [$5566]
    00555A  66 35                ror {game_compressedTextCmdProgress [$35]}
    00555C  B2 31                lda ({game_compressedTextSrc_lo [$31]})
    00555E  E6 31                inc {game_compressedTextSrc_lo [$31]}
    005560  D0 02                bne [$5564]
      005562  E6 32                inc {game_compressedTextSrc_hi [$32]}
    005564  85 33                sta {game_compressedTextCmdByte? [$33]}
  ; check cmd byte
  005566  06 33                asl {game_compressedTextCmdByte? [$33]}
  005568  90 0A                bcc [$5574]
  ; if bit set
    ; literal
    ; fetch and output next byte
    00556A  B2 31                lda ({game_compressedTextSrc_lo [$31]})
    00556C  E6 31                inc {game_compressedTextSrc_lo [$31]}
    00556E  D0 02                bne [$5572]
      005570  E6 32                inc {game_compressedTextSrc_hi [$32]}
    005572  80 1C                bra [$5590]
  ; else
    ; compressed run
    ; fetch next byte
    005574  B2 31                lda ({game_compressedTextSrc_lo [$31]})
    005576  E6 31                inc {game_compressedTextSrc_lo [$31]}
    005578  D0 02                bne [$557C]
      00557A  E6 32                inc {game_compressedTextSrc_hi [$32]}
    ; set as buffer getpos
    00557C  8D 88 55             sta {game_compressedLookbackGetpos [$5588]}
    ; fetch len nybble
    00557F  20 1C 55             jsr {game_fetchNextCompressionRunLenNybble [$551C]}
    ; add 2 to get actual length
    005582  1A                   inc
    005583  1A                   inc
    ; save
    005584  8D 53 55             sta {game_compressedRunRemainingLen [$5553]}
; else (run active)
  ; fetch from buffer
  005587  AD 00 E0             lda {CD_BOOT [$E000]}
  ; increment buffer getpos
  00558A  EE 88 55             inc {game_compressedLookbackGetpos [$5588]}
  ; decrement remaining counter
  00558D  CE 53 55             dec {game_compressedRunRemainingLen [$5553]}
; == possible jump target ==
; write byte to buffer
005590  8D 00 E0             sta {CD_BOOT [$E000]}
; increment buffer putpos
005593  EE 91 55             inc {game_compressedLookbackPutpos [$5591]}
005596  60                   rts*/

void EmdrCmp::decmpText(BlackT::TStream& ifs, BlackT::TStream& ofs,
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
      
      int compressionRunLen;
      if (!compressionLenNybblePending) {
        compressionLenByte = ifs.readu8();
        compressionRunLen = (compressionLenByte & 0xF0) >> 4;
      }
      else {
        compressionRunLen = (compressionLenByte & 0x0F);
      }
      
      compressionRunLen += 2;
      compressionLenNybblePending = !compressionLenNybblePending;
      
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

void EmdrCmp::cmpText(BlackT::TStream& ifs, BlackT::TStream& ofs) {
  int ofsBase = ofs.tell();
  
  int uncompressedSize = ifs.remaining();
  
  int dataStart = ofs.tell();
  
  currentCache = StringCacheTable();
  lastCacheClean = 0;
  currentCommandWord = 0;
  currentCommandWordWritePos = 0;
  currentCommandWordBitNum = 0;
  currentSizeByteWritePos = 0;
  currentSizeByteInitialized = false;
  
  // init first command word
  currentCommandWordWritePos = ofs.tell();
  ofs.writeu8(0);
  
  while (!ifs.eof()) {
    if (autoCacheEmptyThreshold != 0) {
      if (currentCache.size() >= autoCacheEmptyThreshold) currentCache.clear();
    }
    
    if (autoCacheCleanThreshold != 0) {
      if ((ifs.tell() - lastCacheClean) >= autoCacheCleanThreshold) {
        cleanCache(currentCache, ifs.tell());
        lastCacheClean = ifs.tell();
      }
    }
    
    // cache this location
    addCacheEntry(ifs, currentCache);
    
    // find best lookback
    CmpSearchResult bestLookback;
    bestLookback.address = 0;
    bestLookback.length = 0;
    bestLookback = findBestLookback(ifs, currentCache);
    
    // very lazily ascertain whether it would be more efficient
    // to ignore a lookback at this position and just do an absolute
    // command instead
    CmpSearchResult bestLookbackNext;
    bestLookbackNext.address = 0;
    bestLookbackNext.length = 0;
    if (doLookbackIgnoreCheck) {
      if (!ifs.eof()) {
        ifs.seekoff(1);
        bestLookbackNext = findBestLookback(ifs, currentCache);
        ifs.seekoff(-1);
      }
    }
    
//    if ((bestLookbackNext.length > bestLookback.length)) {
//      writeAbsoluteCommand(ifs, ofs);
//      bestLookback = bestLookbackNext;
//      addCacheEntry(ifs, currentCache);
//    }
    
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
      
      writeLookbackCommand(ifs, ofs, absoluteLookbackDistance, trueLen);
    }
    // otherwise, add an absolute command
    else {
      // repeat check
      if ((minRepeatEfficiency > 0)) {
        RepSearchResult bestRepeat = findBestRepeat(ifs);
        int repeatEfficiency = bestRepeat.seqLen * bestRepeat.numRepeats;
        if (repeatEfficiency >= minRepeatEfficiency) {
  //        std::cerr << "repeat: " << std::hex << ifs.tell() << " " << ofs.tell() << " " << currentCommandWord << " " << currentCommandWordBitNum << std::endl;
  //        char c;
  //        std::cin >> c;
          
          // cap to max length
          if (repeatEfficiency > maxLookbackLength)
            repeatEfficiency = maxLookbackLength;
          
          // create absolute command with the target characters
          for (int i = 0; i < bestRepeat.seqLen; i++) {
            writeAbsoluteCommand(ifs, ofs);
          }
          // create lookback covering those characters as many times as needed
          writeLookbackCommand(ifs, ofs, bestRepeat.seqLen, repeatEfficiency);
          
          // skip content covered by the lookback
          //ifs.seekoff(lookbackSize);
  //        for (int i = 0; i < repeatEfficiency; i++) {
  //          addCacheEntry(ifs, currentCache);
  //          ifs.seekoff(1);
  //        }
          
          continue;
        }
      }
      
//      std::cerr << "absolute: " << std::hex << ifs.tell() << " " << ofs.tell() << " " << currentCommandWord << " " << currentCommandWordBitNum << std::endl;
//      char c;
//      std::cin >> c;
      writeAbsoluteCommand(ifs, ofs);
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
  
  // write header
/*  int endpos = ofs.tell();
  ofs.seek(headerStart);
  ofs.writeString(std::string("RUX"));
  // TODO: these are flags?
  ofs.put(0x00);
  ofs.writeu32le(uncompressedSize);
  ofs.seek(endpos);*/
}

void EmdrCmp::advanceCommandWordBit(BlackT::TStream& ofs) {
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

void EmdrCmp::writeAbsoluteCommand(BlackT::TStream& ifs,
    BlackT::TStream& ofs) {
  ofs.put(ifs.get());
  
  // set command bit
  currentCommandWord
    |= (1 << (bitsPerCommandWord - currentCommandWordBitNum - 1));
  
  advanceCommandWordBit(ofs);
}

void EmdrCmp::writeLookbackCommand(BlackT::TStream& ifs,
    BlackT::TStream& ofs, int absoluteLookbackDistance,
    int lookbackSize) {
  if (absoluteLookbackDistance > maxLookbackRange) {
    throw TGenericException(T_SRCANDLINE,
                            "EmdrCmp::writeLookbackCommand()",
                            std::string("Unencodable lookback distance: ")
                              + TStringConversion
                                ::intToString(absoluteLookbackDistance));
  }
  
  if ((lookbackSize <= 0) || (lookbackSize > maxLookbackLength)) {
    throw TGenericException(T_SRCANDLINE,
                            "EmdrCmp::writeLookbackCommand()",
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
  output |= ((0xEF + ifs.tell() - absoluteLookbackDistance) & 0xFF);
  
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
  for (int i = 0; i < lookbackSize; i++) {
    addCacheEntry(ifs, currentCache);
    ifs.seekoff(1);
  }
}

void EmdrCmp::addCacheEntry(BlackT::TStream& ifs,
                          StringCacheTable& cache) {
  int curAbsoluteStartPos = ifs.tell();
  
  if (curAbsoluteStartPos >= stringTableCacheEntrySize) {
    int newEntryPos = curAbsoluteStartPos - stringTableCacheEntrySize;
    ifs.seek(newEntryPos);
    std::string newEntryString;
    for (int i = 0; i < stringTableCacheEntrySize; i++)
      newEntryString += ifs.get();
    
//    cache[newEntryString][newEntryPos] = 0;
    cache[newEntryString].push_back(newEntryPos);
  }
  
  ifs.seek(curAbsoluteStartPos);
}

void EmdrCmp::cleanCache(StringCacheTable& cache, int currentPos) {
  int searchStartPos = currentPos - maxLookbackRange;
  if (searchStartPos < 0) searchStartPos = 0;  
  
  StringCacheTable::iterator cacheIt = cache.begin();
  while (cacheIt != cache.end()) {
    StringCacheSubTable& subTable = cacheIt->second;
    
    // delete any out-of-range table entries
//    bool hasValidEntry = false;
    if (subTable.size() > 0) {
      // search in reverse order so we can stop when out of range
      StringCacheSubTable::iterator searchIt = subTable.end();
      --searchIt;
      
      while (true) {
        // stop when we find an entry beyond the start of the search window
//        int checkAddr = searchIt->first;
        int checkAddr = *searchIt;
        if (checkAddr < searchStartPos) {
          // do nothing: entire table will be deleted
//          if (!hasValidEntry) break;
          
          // delete everything to the "left" of this position
          while (true) {
            bool last = false;
            if (searchIt == subTable.begin()) last = true;
            
            StringCacheSubTable::iterator deleteIt = searchIt;
            if (!last) --searchIt;
            subTable.erase(deleteIt);
            if (last) break;
          }
          break;
        }
        else {
//          hasValidEntry = true;
        }
        
        if (searchIt == subTable.begin()) break;
        --searchIt;
      }
    }
    
    // delete entire table if empty
    if ((subTable.size() == 0)
//        || !hasValidEntry
        ) {
      StringCacheTable::iterator next = cacheIt;
      ++next;
      cache.erase(cacheIt);
      cacheIt = next;
    }
    else {
      ++cacheIt;
    }
  }
}

EmdrCmp::CmpSearchResult EmdrCmp::findBestLookback(
    BlackT::TStream& ifs, StringCacheTable& cache) {
  int startPos = ifs.tell();
  CmpSearchResult result;
  result.address = 0;
  result.length = 0;
  
  // VERSION 3:
  // can now compress 512kb of data in 8 seconds instead of 50.
  // hooray.
  // ...and after more tweaking, we're down to 1.4 seconds.
  // good enough.
  // bet i'd feel like an idiot if i could see how the original
  // compressor worked.
  
//  if (ifs.remaining() < minLookbackSize) return result;
  if (ifs.remaining() < minEfficientLookbackSize) return result;
  if (ifs.remaining() < stringTableCacheEntrySize) return result;
  
  int searchStartPos = ifs.tell() - maxLookbackRange;
  if (searchStartPos < 0) searchStartPos = 0;
  int searchEndPos = startPos;
  
  std::string cacheCode;
  for (int i = 0; i < stringTableCacheEntrySize; i++)
    cacheCode += ifs.get();
  
  StringCacheSubTable& subTable = cache[cacheCode];
  if (subTable.size() > 0) {
    // search in reverse order so we can stop when out of range
    StringCacheSubTable::iterator searchIt = subTable.end();
    --searchIt;
    
    while (true) {
      // stop when we find an entry beyond the start of the search window
//      int checkAddr = searchIt->first;
      int checkAddr = *searchIt;
      if (checkAddr < searchStartPos) break;
/*      if (checkAddr < searchStartPos) {
        // delete everything to the "left" of this position
        while (true) {
          bool last = false;
          if (searchIt == subTable.begin()) last = true;
          
          StringCacheSubTable::iterator deleteIt = searchIt;
          if (!last) --searchIt;
          subTable.erase(deleteIt);
          if (last) break;
        }
        break;
      } */
      
      int matchLen = checkMatchingCharLength(ifs, startPos, checkAddr, 0);
      if (matchLen > result.length) {
        result.address = checkAddr;
        result.length = matchLen;
        
        if ((lookbackSearchCutoffSize > 0)
            && matchLen >= lookbackSearchCutoffSize) break;
      }
      
      if (searchIt == subTable.begin()) break;
      --searchIt;
    }
  }
  
  
  ifs.seek(startPos);
  return result;
}

int EmdrCmp::checkMatchingCharLength(BlackT::TStream& ifs,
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

/*bool EmdrCmp::pruneNonMatchingLookbacks(
    BlackT::TStream& ifs, int checkSeqAddr,
    std::list<CmpSearchResult>& intermedResults,
    int newMinLookbackSize,
    int oldMinLookbackSize) {
  // return true if done
//  if (intermedResults.size() <= 1) return true;
  
  // read the new check sequence
  ifs.seek(checkSeqAddr);
  std::vector<char> checkSeq;
  for (int i = 0; i < newMinLookbackSize; i++) {
    checkSeq.push_back(ifs.get());
  }
  
  // prune any invalidated results
  std::list<CmpSearchResult>::iterator it = intermedResults.begin();
  while (it != intermedResults.end()) {
    CmpSearchResult& result = *it;
    ifs.seek(result.address);
    
    bool failed = false;
//    for (int i = 0; i < newMinLookbackSize; i++) {
    // we don't need to check the whole string, just the new characters
    for (int i = oldMinLookbackSize; i < newMinLookbackSize; i++) {
      char checkChar = 0;
      int targetAddr = result.address + i;
      
      if (targetAddr >= checkSeqAddr) {
        // special case: if target address is at or beyond the check seq address,
        // imitate loop behavior
        int loopLen = checkSeqAddr - result.address;
        ifs.seek(result.address + (i % loopLen));
        checkChar = ifs.get();
      }
      else {
        // otherwise, next character is simply the next in the sequence
        checkChar = ifs.get();
      }
      
      if (checkChar != checkSeq[i]) {
        failed = true;
        break;
      }
    }
    
    if (failed) {
      // if this is the last remaining entry, leave it: it's the final result
      if (intermedResults.size() == 1) return true;
      
      // remove result
      std::list<CmpSearchResult>::iterator nextIt = it;
      ++nextIt;
      intermedResults.erase(it);
      it = nextIt;
    }
    else {
      // update entry
      result.length = newMinLookbackSize;
      ++it;
    }
  }
  
  return false;
} */

EmdrCmp::RepSearchResult EmdrCmp::findBestRepeat(BlackT::TStream& ifs) {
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

int EmdrCmp::countRepeats(BlackT::TStream& ifs, int seqLen) {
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


}

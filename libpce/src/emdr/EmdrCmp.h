#ifndef EMDRCMP_H
#define EMDRCMP_H


#include "util/TStream.h"
#include <string>
#include <list>
#include <map>
#include <unordered_map>

namespace Pce {


class EmdrCmp {
public:
  
  // this compression has the pecularity that the total output size is not known
  // at all, nor is there any sequence which can be used to terminate
  // decompression. it's used for compressing string tables, and the game simply
  // reads as far as it needs to to find the Nth string.
  // thus, the (maximum) input size has to be explicitly provided, because
  // otherwise we have no idea where to stop.
  static void decmpText(BlackT::TStream& ifs, BlackT::TStream& ofs,
    int inputSize);
  
  static void cmpText(BlackT::TStream& ifs, BlackT::TStream& ofs);
  
protected:
  const static int bitsPerCommandWord = 8;
  
  struct CmpSearchResult {
    int address;
    int length;
  };
  
  struct RepSearchResult {
    int seqLen;
    int numRepeats;
  };
  
//  const static int maxLookbackRange = 0x87FF;
  const static int maxLookbackRange = 0x100;
  // arbitrarily chosen value -- the format actually supports
  // unlimited lengths, but lower lengths to check naturally
  // speed up compression.
  // it would probably be reasonable to, in the event that we
  // actually find a lookback of this maximum length, have a special
  // case where we just copy it out as far as we can.
//  const static int maxLookbackSize = 0x200;
//  const static int minLookbackSize = 2;
  const static int minEfficientLookbackSize = 2;
  const static int maxLookbackLength = 0x11;
//  const static int maxLookbackShortSize = 0x10;
  
  // if minRepeatEfficiency is nonzero, upcoming looped sequences of
  // up to maxRepeatSeqLen bytes in size, which extend for a total of at least
  // minRepeatEfficiency bytes, will be prioritized over searching
  // the window for matching lookbacks.
  // results in faster but worse compression.
//  const static int minRepeatEfficiency = 5;
//  const static int minRepeatEfficiency = 6;
  const static int minRepeatEfficiency = 2;
  // ex. a value of 3 will check for "01 01 01...", "01 02 01 02...", and
  // "01 02 03 01 02 03..."
  const static int maxRepeatSeqLen = 1;
  
//  typedef std::map<int, int> StringCacheSubTable;
  typedef std::list<int> StringCacheSubTable;
  typedef std::unordered_map<std::string, StringCacheSubTable> StringCacheTable;
  // size of the strings placed in the cache.
  // also ends up being the implicit minimum size of a lookback.
  // higher = faster, but worse compression
//  const static int stringTableCacheEntrySize = 2;
  const static int stringTableCacheEntrySize = minEfficientLookbackSize;
  // empty the cache whenever it has this many tables in it.
  // lower = faster but with massive reduction in compression level
  const static int autoCacheEmptyThreshold = 0;
  // remove unused tables/entries from cache every time we go through this
  // many bytes in the input.
  // surprisingly, this seems to actually yield a fractional speedup...?
//  const static int autoCacheCleanThreshold = 0xC000;
//  const static int autoCacheCleanThreshold = 0x1001;
  const static int autoCacheCleanThreshold = 0x101;
  // HACK: if we see a lookback this long or longer, assume we can't do better
  // and stop searching there.
  // lower = faster, but worse compression
//  const static int lookbackSearchCutoffSize = 20;
//  const static int lookbackSearchCutoffSize = 16;
  const static int lookbackSearchCutoffSize = 16;
  
  // true for slightly better compression while also halving speed
  const static bool doLookbackIgnoreCheck = true;
  
  static void addCacheEntry(BlackT::TStream& ifs,
                            StringCacheTable& cache);
  static void cleanCache(StringCacheTable& cache, int currentPos);
  
  static CmpSearchResult findBestLookback(BlackT::TStream& ifs,
                                          StringCacheTable& cache);
//  static bool pruneNonMatchingLookbacks(
//      BlackT::TStream& ifs, int checkSeqAddr,
//      std::list<CmpSearchResult>& intermedResults,
//      int newMinLookbackSize,
//      int oldMinLookbackSize);
  static int checkMatchingCharLength(BlackT::TStream& ifs,
      int stringStartPos, int srcAddr, int alreadyCheckedChars);
  
  static RepSearchResult findBestRepeat(BlackT::TStream& ifs);
  static int countRepeats(BlackT::TStream& ifs, int seqLen);
  
  static StringCacheTable currentCache;
  static int lastCacheClean;
  static int currentCommandWord;
  static int currentCommandWordWritePos;
  static int currentCommandWordBitNum;
  static int currentSizeByteWritePos;
  static bool currentSizeByteInitialized;
  
  static void advanceCommandWordBit(BlackT::TStream& ofs);
  static void writeAbsoluteCommand(BlackT::TStream& ifs,
    BlackT::TStream& ofs);
  static void writeLookbackCommand(BlackT::TStream& ifs,
    BlackT::TStream& ofs, int absoluteLookbackDistance,
    int lookbackSize);
  
};


}


#endif

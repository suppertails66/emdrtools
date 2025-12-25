#ifndef RUXCMP_H
#define RUXCMP_H


#include "util/TStream.h"
#include <string>
#include <list>
#include <map>
#include <unordered_map>
#include <set>
#include <unordered_set>
#include <list>
#include <vector>

namespace Pce {


class RuxCmp {
public:
  
  static void decmpRux(BlackT::TStream& ifs, BlackT::TStream& ofs);
  static void cmpRux(BlackT::TStream& ifs, BlackT::TStream& ofs);
  
public:
  
//  const static int maxLookbackRange = 0x87FF;
  const static int maxLookbackRange = 0x1000;

  // well, the implementation is dire, but this is closer to what i
  // wanted. ...aside from running 15 times slower than the old heuristic-
  // based version. well, at least it gives a (slightly) better compression
  // ratio, and it sure as hell isn't nearly as bad as what i was doing
  // initially.
  // 
  // - updates run in "constant" time (actually whatever the time of an insert
  //   into an unordered set is), and upper memory use is bounded by the size of
  //   the window (plus the cache, which uses two-byte entries so the overall
  //   memory usage is pretty negligible)
  // - matching is probably something like O(M^2), where M is the size of the
  //   window, but the worst case only occurs for long repeats of the same value
  //   (values?), which is something we check for separately and should not
  //   encounter much in practice. average case ought to be far better.
  // - should always yield the optimal match
  //   - doesn't account for repeats across the lookback window seam, though.
  //     but it will always return the nearest lookback to the seam, so the
  //     caller can very simply extend the result out as needed if it ends
  //     adjacent to the seam.
  //
  // TODO:
  // - replace nodes' outLinks/inLinks with a global adjacency matrix.
  //   actually, we can probably get rid of the whole concept of "links"
  //   entirely -- just put the fixed set of 256 nodes in an array.
  //   the position tracing takes care of detecting the end of the chain.
  // - optimize calculation of chain base position.
  //   what i'm doing seems naive. surely there's a better way?

  class ByteMap;
  class ByteMapNode {
  public:
    friend class ByteMap;
    
    struct LinkTarget {
      LinkTarget()
        : count(0), node(NULL) { }
      
      int count;
      ByteMapNode* node;
    };
    
    ByteMapNode();
    ~ByteMapNode();
  protected:
    static int nextNodeId;
    
    // id assigned when the node is generated.
    // used as key into leaf array, so that nodes that are destroyed during
    // the prune phase can be removed from the leaf list.
    int id;
    
    char value;
    
//    std::unordered_map<char, ByteMapNode*> outLinks;
//    std::unordered_map<char, ByteMapNode*> inLinks;
//    std::unordered_map<char, LinkTarget> outLinks;
//    std::unordered_map<char, LinkTarget> inLinks;
    std::vector<LinkTarget> outLinks;
//    std::vector<LinkTarget> inLinks;
    
    // a list of offsets within the input at which the byte sequence leading
    // from the root to this node ends (inclusive -- the offset is the position
    // in the input of the byte this node maps to)
//    std::list<int> positions;
    std::unordered_set<int> positions;
  };
  
  class LookupCacheEntry {
  public:
    std::unordered_set<int> positions;
  protected:
    
  };
  
  class LookupCache {
  public:
//    std::unordered_map<std::string, LookupCacheEntry> entries;
    LookupCache()
      : entries(256 * 256) { }
    
    std::vector<LookupCacheEntry> entries;
  protected:
    
  };
  
  class ByteMap {
  public:
    ByteMap();
    ~ByteMap();
    
    struct MatchResult {
      int pos;
      int len;
    };
    
    void addByte(char value, int position);
    MatchResult getBestMatchingSeqPos(BlackT::TStream& src);
  protected:
    ByteMap(const ByteMap& other) { }
    ByteMap& operator=(const ByteMap& other) {
      return *this;
    }
    
    const static int maxWindowSize = RuxCmp::maxLookbackRange;
//    const static int maxWindowSize = 6;
    
    ByteMapNode* root;
    
    int currentPosition;
    
    // a list of leaf nodes of the tree.
    // whenever we add an entry, these nodes are extended with the new entry,
    // and the newly added nodes become the new leaf list.
//    std::unordered_map<int, ByteMapNode*> leaves;
    
    ByteMapNode* nextUpdateNode;
    
    struct PruneQueueEntry {
      int position;
      ByteMapNode* targetNode;
      ByteMapNode* sourceNode;
      char value;
//      std::string cacheString;
    };
    
    struct CachePruneQueueEntry {
      int position;
      std::string cacheString;
    };
    
    std::list<PruneQueueEntry> pruneQueue;
    std::list<CachePruneQueueEntry> cachePruneQueue;
    
    LookupCache cache;
    std::string currentCacheString;
    std::string lastCacheString;
    // HACK: this has to be 2 now (using ints instead of strings for keys)
    const static int cacheKeySize = 2;
  };
  
protected:
  const static int bitsPerCommandWord = 16;
  
  struct CmpSearchResult {
    int address;
    int length;
  };
  
  struct RepSearchResult {
    int seqLen;
    int numRepeats;
  };
  
  // arbitrarily chosen value -- the format actually supports
  // unlimited lengths, but lower lengths to check naturally
  // speed up compression.
  // it would probably be reasonable to, in the event that we
  // actually find a lookback of this maximum length, have a special
  // case where we just copy it out as far as we can.
//  const static int maxLookbackSize = 0x200;
//  const static int minLookbackSize = 2;
  const static int minEfficientLookbackSize = 2;
  const static int maxLookbackLength = 0x110;
  const static int maxLookbackShortSize = 0x10;
  
  // if minRepeatEfficiency is nonzero, upcoming looped sequences of
  // up to maxRepeatSeqLen bytes in size, which extend for a total of at least
  // minRepeatEfficiency bytes, will be prioritized over searching
  // the window for matching lookbacks.
  // results in faster but worse compression.
//  const static int minRepeatEfficiency = 5;
//  const static int minRepeatEfficiency = 6;
  // disable
//  const static int minRepeatEfficiency = 2;
  const static int minRepeatEfficiency = 0;
  // ex. a value of 3 will check for "01 01 01...", "01 02 01 02...", and
  // "01 02 03 01 02 03..."
  const static int maxRepeatSeqLen = 1;
  
  // true for slightly better compression while also halving speed
  const static bool doLookbackIgnoreCheck = false;
  
  static void addByteMapEntry(BlackT::TStream& ifs,
                              ByteMap& byteMap);
  
  static CmpSearchResult findBestLookback(BlackT::TStream& ifs,
                                          ByteMap& byteMap);
//  static bool pruneNonMatchingLookbacks(
//      BlackT::TStream& ifs, int checkSeqAddr,
//      std::list<CmpSearchResult>& intermedResults,
//      int newMinLookbackSize,
//      int oldMinLookbackSize);
  static int checkMatchingCharLength(BlackT::TStream& ifs,
      int stringStartPos, int srcAddr, int alreadyCheckedChars);
  
  static RepSearchResult findBestRepeat(BlackT::TStream& ifs);
  static int countRepeats(BlackT::TStream& ifs, int seqLen);
  
//  static StringCacheTable currentCache;
  static ByteMap byteMap;
//  static int lastCacheClean;
  static int currentCommandWord;
  static int currentCommandWordWritePos;
  static int currentCommandWordBitNum;
  
  static void advanceCommandWordBit(BlackT::TStream& ofs);
  static void writeAbsoluteCommand(BlackT::TStream& ifs,
    BlackT::TStream& ofs, ByteMap& byteMap);
  static void writeLookbackCommand(BlackT::TStream& ifs,
    BlackT::TStream& ofs, int absoluteLookbackDistance,
    int lookbackSize, ByteMap& byteMap);
};


}


#endif

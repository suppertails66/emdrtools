#pragma once


#include "util/TStream.h"
#include "util/TArray.h"
#include "util/TByte.h"
#include <string>
#include <vector>
#include <map>

namespace Pce {


class EmdrMapBlock {
public:
  EmdrMapBlock();
  
  void read(BlackT::TStream& ifs, int sizeInSectors);
  int write(BlackT::TStream& dst) const;
  
  void save(std::string prefix) const;
  void load(std::string prefix);
  
  // always 0x100 bytes long (except in the weird and apparently invalid
  // "map" 0x4F)
//  BlackT::TArray<BlackT::TByte> chunk_index;
  // this is "linked in" at whatever position it appeared at in the file --
  // offsets within the block are not relative to the start of the block,
  // but the start of the file.
  // practically speaking, this means we'll have to put it at the same location
  // (which means the index block also needs to remain the same size).
//  BlackT::TArray<BlackT::TByte> chunk_scriptData;
  
  // it makes more sense to combine the previous two chunks for editing
  // purposes. the script chunk can't be relocated, so we load this merge into
  // the assembler as one contiguous chunk at 0x0000 in memory.
  // the index entries are overwritten with their finalized values when the map
  // is ultimately exported.
  BlackT::TArray<BlackT::TByte> chunk_indexAndScripts;
  
  // this is also "linked in", but since only the initial table index is
  // affected, we can easily regenerate it
//  BlackT::TArray<BlackT::TByte> chunk_text;
  std::vector< BlackT::TArray<BlackT::TByte> > textTables;
  std::map<int, int> textTableNumToRawIndex;
  
  // uses a linked-list format which (as far as i know) doesn't use any kind
  // of explicit offsets, so this can be moved without issue
  BlackT::TArray<BlackT::TByte> chunk_rsrc;
  // for the bios sound driver, so this uses explicit pointers.
  // all we have to do is make sure it's bank-aligned and update the index bank
  // accordingly.
  BlackT::TArray<BlackT::TByte> chunk_sound;
  BlackT::TArray<BlackT::TByte> chunk_adpcmBufRsrc;
  
  int soundChunkAlignment;
protected:
  
  const static std::string serializedName_properties;
  
  static int chunkPosToDirectOffset(BlackT::TStream& ifs);
  static int chunkPosToDirectOffset(int bank, int offset);
  static int chunkPosToAlteredOffset(BlackT::TStream& ifs);
  static int chunkPosToAlteredOffset(int bank, int offset);
  
  static void readChunk(BlackT::TStream& ifs, int pos, int size,
    BlackT::TArray<BlackT::TByte>& dst);
  static void writeChunk(const BlackT::TArray<BlackT::TByte>& src,
    BlackT::TStream& ofs);
  static void saveChunk(const BlackT::TArray<BlackT::TByte>& src,
    std::string filename);
  static void loadChunk(std::string filename,
    BlackT::TArray<BlackT::TByte>& dst);
  
  void readTextChunk(BlackT::TStream& iso, int basePos, int textOffset, int size);
  
};


}

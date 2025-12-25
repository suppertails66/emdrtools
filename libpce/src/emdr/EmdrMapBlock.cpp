#include "emdr/EmdrMapBlock.h"
#include "emdr/EmdrCmp.h"
#include "emdr/EmdrCmpBetter.h"
#include "emdr/EmdrCmpBetterAlt2.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include "util/TFileManip.h"
#include "util/TIniFile.h"
#include "exception/TGenericException.h"
#include <map>
#include <iostream>
#include <fstream>

using namespace BlackT;

namespace Pce {


#define EMDRMAPBLOCK_ASSERT( CONDITION )\
  if (!(CONDITION)) {\
    throw TGenericException(T_SRCANDLINE, "EmdrMapBlock",\
      "Assertion failed: " #CONDITION "");\
  }

const std::string EmdrMapBlock::serializedName_properties("properties.txt");

EmdrMapBlock::EmdrMapBlock()
  : soundChunkAlignment(0) { }

void EmdrMapBlock::read(BlackT::TStream& ifs, int sizeInSectors) {
  int basePos = ifs.tell();
  
  ifs.seek(basePos + (3 * 3));
//  std::cerr << std::hex << ifs.tell() << std::endl;
//  std::cerr << std::hex << sizeInSectors << std::endl;
  int scriptDataOffset = chunkPosToDirectOffset(ifs);
  int textOffset = chunkPosToDirectOffset(ifs);
  int rsrcOffset = chunkPosToDirectOffset(ifs);
  // sound offset uses a 0x8000-based "offset" that isn't really "correct"
  int soundOffset = chunkPosToAlteredOffset(ifs);
  
  soundChunkAlignment = (soundOffset % 0x2000);
  
//  EMDRMAPBLOCK_ASSERT((soundOffset % 0x2000) == 0)
  EMDRMAPBLOCK_ASSERT((rsrcOffset % 0x2000) == 0)
  
  int regularDataEnd = std::min(sizeInSectors, 0x50) * 0x800;
  
  // the order of the chunks is technically not fixed, but all maps put them
  // in the same order, so we don't have to do anything complicated to figure
  // out the chunk sizes
  int indexSize = scriptDataOffset;
  int scriptDataSize = textOffset - scriptDataOffset;
  int textSize = soundOffset - textOffset;
  int soundSize = rsrcOffset - soundOffset;
  int rsrcSize = regularDataEnd - rsrcOffset;
  
//  std::cerr << std::hex << scriptDataOffset << " " << textOffset << " " << rsrcOffset << " " << soundOffset << std::endl;
  
  EMDRMAPBLOCK_ASSERT(indexSize >= 0)
  EMDRMAPBLOCK_ASSERT(scriptDataSize >= 0)
  EMDRMAPBLOCK_ASSERT(textSize >= 0)
  EMDRMAPBLOCK_ASSERT(soundSize >= 0)
  EMDRMAPBLOCK_ASSERT(rsrcSize >= 0)
  
  EMDRMAPBLOCK_ASSERT(scriptDataOffset == 0x100)
  
//  readChunk(ifs, basePos, indexSize, chunk_index);
//  readChunk(ifs, basePos + scriptDataOffset, scriptDataSize, chunk_scriptData);
  readChunk(ifs, basePos, indexSize + scriptDataSize, chunk_indexAndScripts);
  
//  readChunk(ifs, basePos + textOffset, textSize, chunk_text);

  readTextChunk(ifs, basePos, textOffset, textSize);

  readChunk(ifs, basePos + rsrcOffset, rsrcSize, chunk_rsrc);
  
  // remove junk from end of rsrc chunk
  {
    // trace through list and stop at the first "link" that goes beyond
    // the end of the valid data area
    TBufStream rsrcIfs;
    rsrcIfs.write((char*)chunk_rsrc.data(), chunk_rsrc.size());
    rsrcIfs.seek(0);
    std::cout << "  original rsrc size: " << std::hex << chunk_rsrc.size() << std::endl;
    while (rsrcIfs.tell() < rsrcIfs.size() - 2) {
      int size = rsrcIfs.readu16le();
      if ((size <= 1) || ((rsrcIfs.tell() + size - 2) > rsrcIfs.size())) {
        rsrcIfs.seekoff(-2);
        
        chunk_rsrc.resize(rsrcIfs.tell());
        // FIXME: probably unnecessary
        rsrcIfs.seek(0);
        rsrcIfs.read((char*)chunk_rsrc.data(), chunk_rsrc.size());
        
        break;
      }
      else {
        rsrcIfs.seekoff(size - 2);
      }
    }
    std::cout << "  final rsrc size: " << std::hex << chunk_rsrc.size() << std::endl;
    
  }
  
  readChunk(ifs, basePos + soundOffset, soundSize, chunk_sound);
  
  if (sizeInSectors > 0x50) {
    // adpcm-buffered chunk exists
//    ifs.seek(basePos + 0x28000);
    int adpcmChunkSize = (sizeInSectors - 0x50) * 0x800;
//    chunk_adpcmBufRsrc.resize(adpcmChunkSize);
//    ifs.read((char*)chunk_adpcmBufRsrc.data(), adpcmChunkSize);
    readChunk(ifs, basePos + 0x28000, adpcmChunkSize, chunk_adpcmBufRsrc);
  }
}

int EmdrMapBlock::write(BlackT::TStream& dst) const {
  TBufStream ofs;
  
  writeChunk(chunk_indexAndScripts, ofs);
  
  int textOffset = ofs.tell();
  
  // text index placeholders
  ofs.writeu16le(0x0000);
  for (const auto& item: textTableNumToRawIndex) {
    ofs.writeu16le(0x0000);
  }
  
  // write text tables and generate mapping
  std::map<int, int> rawTableIndexToFileOffset;
  {
    int tableNum = 0;
    for (const auto& item: textTables) {
      rawTableIndexToFileOffset[tableNum] = ofs.tell();
//      writeChunk(item, ofs);
      
      // compress and write
      TBufStream ifs;
      ifs.write((char*)item.data(), item.size());
      ifs.seek(0);
      TBufStream cmpOfs;
      EmdrCmpBetter::cmpText(ifs, cmpOfs);
//      EmdrCmpBetterAlt2::cmpText(ifs, cmpOfs);
      cmpOfs.seek(0);
      ofs.writeFrom(cmpOfs, cmpOfs.size());
      
      ++tableNum;
    }
  }
  
  // fill in text index
  int textEndPos = ofs.tell();
  for (const auto& item: textTableNumToRawIndex) {
//    std::cerr << "x: " << item.first << " " << item.second << std::endl;
    ofs.seek(textOffset + (item.first * 2));
    ofs.writeu16le(rawTableIndexToFileOffset.at(item.second));
  }
  ofs.seek(textEndPos);
  
  // maintain original alignment of sound chunk
  {
    int curAlign = ofs.tell() % 0x2000;
    int target = soundChunkAlignment;
    if (curAlign > target) target += 0x2000;
    
    for (int i = 0; i < target - curAlign; i++) {
      ofs.put(0xFF);
    }
  }
//  ofs.alignToBoundary(0x2000);
//  if (soundChunkAlignment > 0)
//    ofs.alignToBoundary(soundChunkAlignment);
  
  int soundOffset = ofs.tell();
  writeChunk(chunk_sound, ofs);
  
  // original game always has resource chunk bank-aligned.
  // i don't see why it would actually need to be, but let's stick with that
  // for now.
//  ofs.alignToBoundary(0x2000);
  {
    int curAlign = ofs.tell() % 0x2000;
    int target = 0;
    if (curAlign > target) target += 0x2000;
    
    for (int i = 0; i < target - curAlign; i++) {
      ofs.put(0xFF);
    }
  }
  
  int rsrcOffset = ofs.tell();
  writeChunk(chunk_rsrc, ofs);
  
  std::cout << "text: " << std::hex << textOffset << std::endl;
  std::cout << "text endpos: " << std::hex << textEndPos << std::endl;
  std::cout << "sound: " << std::hex << soundOffset << std::endl;
  std::cout << "rsrc: " << std::hex << rsrcOffset << std::endl;
  std::cout << "final pos: " << std::hex << ofs.tell() << std::endl;
  
  EMDRMAPBLOCK_ASSERT(ofs.tell() <= 0x28000)
  
  if (chunk_adpcmBufRsrc.size() > 0) {
    ofs.padToSize(0x28000);
    writeChunk(chunk_adpcmBufRsrc, ofs);
  }
  
  // update index
  ofs.seek(0xC);
  // text
  ofs.writeu8(0x0);
  ofs.writeu16le(textOffset);
  // rsrc
  ofs.writeu8(rsrcOffset / 0x2000);
  ofs.writeu16le(rsrcOffset & 0x1FFF);
  // sound
  ofs.writeu8(soundOffset / 0x2000);
  // original game sets top bit of pointer, though i don't think it makes any
  // actual difference -- it's masked off during the lookup step
  ofs.writeu16le((soundOffset & 0x1FFF) | 0x8000);
  
  // write final data to output stream
//  std::cerr << dst.tell() << " " << ofs.size() << std::endl;
  dst.write(ofs.data().data(), ofs.size());
  
  return ofs.size();
}

void EmdrMapBlock::save(std::string prefix) const {
//  saveChunk(chunk_index, prefix + "index" + ".bin");
//  saveChunk(chunk_scriptData, prefix + "scriptData" + ".bin");
  saveChunk(chunk_indexAndScripts, prefix + "indexAndScripts" + ".bin");
  
//  saveChunk(chunk_text, prefix + "text" + ".bin");
  saveChunk(chunk_rsrc, prefix + "rsrc" + ".bin");
  saveChunk(chunk_sound, prefix + "sound" + ".bin");
  saveChunk(chunk_adpcmBufRsrc, prefix + "adpcmBufRsrc" + ".bin");
  
  std::string propertyFileName = prefix + serializedName_properties;
  TFileManip::createDirectoryForFile(propertyFileName);
  std::ofstream ofs(propertyFileName.c_str());
  
  ofs << "[SoundProperties]" << std::endl;
  ofs << "soundChunkAlignment=" << soundChunkAlignment << std::endl;
  ofs << std::endl;
  
  ofs << "[TextProperties]" << std::endl;
  ofs << "numRawTables=" << textTables.size() << std::endl;
  // this does not include the null entry at index 0, so it's one less than
  // the actual number of slots in the index
  ofs << "numTableSlots=" << textTableNumToRawIndex.size() << std::endl;
  ofs << std::endl;
  
  if (textTableNumToRawIndex.size() > 0) {
    ofs << "[TextTableMapping]" << std::endl;
    for (const auto it: textTableNumToRawIndex) {
      ofs << it.first << "=" << it.second << std::endl;
    }
  }
  
  {
    int tableNum = 0;
    for (const auto& item: textTables) {
      std::string filename = prefix + "text_table_"
        + TStringConversion::intToString(tableNum)
        + ".bin";
      TFileManip::createDirectoryForFile(filename);
      
      TBufStream ofs;
      ofs.write((char*)item.data(), item.size());
      ofs.save(filename.c_str());
      
      ++tableNum;
    }
  }
}

void EmdrMapBlock::load(std::string prefix) {
  loadChunk(prefix + "indexAndScripts" + ".bin", chunk_indexAndScripts);
  
  loadChunk(prefix + "rsrc" + ".bin", chunk_rsrc);
  loadChunk(prefix + "sound" + ".bin", chunk_sound);
  loadChunk(prefix + "adpcmBufRsrc" + ".bin", chunk_adpcmBufRsrc);
  
  std::string propertyFileName = prefix + serializedName_properties;
  TIniFile properties;
  properties.readFile(propertyFileName);
  
  EMDRMAPBLOCK_ASSERT(properties.hasSection("TextProperties"))
  EMDRMAPBLOCK_ASSERT(properties.hasKey("TextProperties", "numRawTables"))
  EMDRMAPBLOCK_ASSERT(properties.hasKey("TextProperties", "numTableSlots"))
  EMDRMAPBLOCK_ASSERT(properties.hasSection("TextTableMapping"))
  EMDRMAPBLOCK_ASSERT(properties.hasSection("SoundProperties"))
  EMDRMAPBLOCK_ASSERT(properties.hasKey("SoundProperties", "soundChunkAlignment"))
  
  int numRawTables = TStringConversion::stringToInt(
    properties.valueOfKey("TextProperties", "numRawTables"));
  int numTableSlots = TStringConversion::stringToInt(
    properties.valueOfKey("TextProperties", "numTableSlots"));
  
  soundChunkAlignment = TStringConversion::stringToInt(
    properties.valueOfKey("SoundProperties", "soundChunkAlignment"));
  
  textTables.resize(numRawTables);
  for (int i = 0; i < numRawTables; i++) {
    loadChunk(prefix + "text_table_" + TStringConversion::intToString(i)
      + ".bin",
      textTables[i]);
  }
  
  for (int i = 0; i < numTableSlots; i++) {
    int slotNum = i + 1;
    std::string slotName = TStringConversion::intToString(slotNum);
    EMDRMAPBLOCK_ASSERT(properties.hasKey("TextTableMapping", slotName))
    textTableNumToRawIndex[slotNum] = TStringConversion::stringToInt(
      properties.valueOfKey("TextTableMapping", slotName));
  }
  
/*  bool hasSection(const std::string& section) const;
  bool hasKey(const std::string& section,
              const std::string& key) const;
  std::string valueOfKey(const std::string& section,
                         const std::string& key) const;*/
}

int EmdrMapBlock::chunkPosToDirectOffset(BlackT::TStream& ifs) {
  int bank = ifs.readu8();
  int offset = ifs.readu16le();
  return chunkPosToDirectOffset(bank, offset);
}

int EmdrMapBlock::chunkPosToDirectOffset(int bank, int offset) {
//  std::cerr << std::hex << bank << " " << offset << std::endl;
//  return (bank * 0x2000) + (offset & 0x7FFF);
  return (bank * 0x2000) + offset;
}

int EmdrMapBlock::chunkPosToAlteredOffset(BlackT::TStream& ifs) {
  int bank = ifs.readu8();
  int offset = ifs.readu16le();
  return chunkPosToAlteredOffset(bank, offset);
}

int EmdrMapBlock::chunkPosToAlteredOffset(int bank, int offset) {
  return (bank * 0x2000) + (offset & 0x7FFF);
}

void EmdrMapBlock::readChunk(BlackT::TStream& ifs, int pos, int size,
    BlackT::TArray<BlackT::TByte>& dst) {
  ifs.seek(pos);
  dst.resize(size);
  ifs.read((char*)dst.data(), size);
}

void EmdrMapBlock::writeChunk(const BlackT::TArray<BlackT::TByte>& src,
    BlackT::TStream& ofs) {
  ofs.write((char*)src.data(), src.size());
}

void EmdrMapBlock::saveChunk(const BlackT::TArray<BlackT::TByte>& src,
    std::string filename) {
  TBufStream ofs;
  
  ofs.write((char*)src.data(), src.size());
  
  TFileManip::createDirectoryForFile(filename);
  ofs.save(filename.c_str());
}

void EmdrMapBlock::loadChunk(std::string filename,
    BlackT::TArray<BlackT::TByte>& dst) {
  TBufStream ifs;
  ifs.open(filename.c_str());
  dst.resize(ifs.size());
  ifs.read((char*)dst.data(), dst.size());
}

void EmdrMapBlock::readTextChunk(BlackT::TStream& iso, int basePos,
    int textOffset, int size) {
  TBufStream ifs;
  iso.seek(basePos + textOffset);
  ifs.writeFrom(iso, size);
  
  ifs.seek(0);
  
  // entry 0 should always be null
  int entry0 = ifs.readu16le();
  EMDRMAPBLOCK_ASSERT(entry0 == 0x0000)
  
  // infer number of entries
  int entry1 = ifs.readu16le() - textOffset;
  EMDRMAPBLOCK_ASSERT(entry1 >= 0)
  EMDRMAPBLOCK_ASSERT((entry1 % 2) == 0)
  
  int entryCount = entry1 / 2;
  
  // assert that tables are strictly ascending, so we know entry 1 is the first
  // table and our entry count is therefore correct
  for (int i = 1; i < entryCount; i++) {
    ifs.seek((i - 1) * 2);
    int prev = ifs.readu16le();
    int cur = ifs.readu16le();
    EMDRMAPBLOCK_ASSERT(cur >= prev)
  }
  
  // generate table map
  std::map<int, int> indexToOffset;
  std::map<int, int> offsetToRawTableNum;
  for (int i = 1; i < entryCount; i++) {
    ifs.seek(i * 2);
    int offset = ifs.readu16le() - textOffset;
    indexToOffset[i] = offset;
    
    // compute end position
    int endOffset;
    if (i == (entryCount - 1)) {
      endOffset = size;
    }
    else {
      int nextOffset = ifs.readu16le() - textOffset;
      endOffset = nextOffset;
    }
    
    // unused (reused?) table positions will simply contain the previous
    // offset again, so ignore those
    if (endOffset == offset) continue;
    EMDRMAPBLOCK_ASSERT(endOffset > offset)
    
//    std::cout << std::hex << offset << std::endl;
    
    // if table does not exist, add it and set offset as its canonical position
    if (offsetToRawTableNum.find(offset) == offsetToRawTableNum.end()) {
      offsetToRawTableNum[offset] = textTables.size();
      
      TBufStream ofsDecmp;
      {
        TBufStream ofs;
        ifs.seek(offset);
        ofs.writeFrom(ifs, (endOffset - offset));
        ofs.seek(0);
//        std::cout << std::hex << (int)(unsigned char)ofs.get() << std::endl;
//        ofs.seek(0);
        EmdrCmp::decmpText(ofs, ofsDecmp, ofs.size());
      }
      
      // remove trailing data after last null (which can't possibly be valid)
      ofsDecmp.seek(ofsDecmp.size() - 1);
      while ((ofsDecmp.tell() > 0) && (ofsDecmp.peek() != 0x00))
        ofsDecmp.seekoff(-1);
      
      // HACK: some maps (e.g. 0x0A) have a trailing sequence of
      // "...FF FF FF...00".
      // if this happens, keep trimming.
      if ((ofsDecmp.tell() > 3)) {
        ofsDecmp.seekoff(-3);
        unsigned char c1 = ofsDecmp.get();
        unsigned char c2 = ofsDecmp.get();
        unsigned char c3 = ofsDecmp.get();
        if ((c1 == 0xFF) && (c2 == 0xFF) && (c3 == 0xFF)) {
          ofsDecmp.seekoff(-1);
          while ((ofsDecmp.tell() > 0) && (ofsDecmp.peek() != 0x00))
            ofsDecmp.seekoff(-1);
        }
      }
      
      int ofsDecmpSize = ofsDecmp.tell() + 1;
      
      TArray<TByte> data;
      data.resize(ofsDecmpSize);
      ofsDecmp.seek(0);
//      std::cout << std::hex << (int)(unsigned char)ofsDecmp.get() << std::endl;
//      ofsDecmp.seek(0);
      ofsDecmp.read((char*)data.data(), ofsDecmpSize);
      
      textTables.push_back(data);
//      std::cout << std::hex << (int)(unsigned char)textTables.back().data()[0] << std::endl;
    }
  }
  
  // generate final mapping of table index -> raw table num
  for (auto it: indexToOffset) {
    textTableNumToRawIndex[it.first] = offsetToRawTableNum.at(it.second);
  }
}


}

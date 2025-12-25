#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TStringSearch.h"
#include "emdr/EmdrMsgConsts.h"
#include "exception/TGenericException.h"
#include <unordered_map>
#include <cctype>
#include <string>
#include <vector>
#include <iostream>
#include <sstream>
#include <fstream>

using namespace std;
using namespace BlackT;
using namespace Pce;

std::string as1bHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return str;
}

string as1bHexPrefix(int num) {
  return "$" + as1bHex(num) + "";
}

string as2bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as2bHexPrefix(int num) {
  return "$" + as2bHex(num) + "";
}

string asHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  return str;
}

struct DefinedValue {
  enum Type {
    type_int,
    type_string,
    type_symbol
  };
  
  Type type;
  int intVal;
  std::string stringVal;
};

typedef std::unordered_map<std::string,DefinedValue> DefinitionMap;

void outputStringDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, std::string value) {
  ofs << ".define " << definePrefix << name << " "
    << "\"" << value << "\"" << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_string;
  def.stringVal = value;
  defMap[name] = def;
}

void outputSymbolDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, std::string value) {
  ofs << ".define " << definePrefix << name << " "
    << value << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_symbol;
  def.stringVal = value;
  defMap[name] = def;
}

void output1bDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value) {
  ofs << ".define " << definePrefix << name << " "
    << as1bHexPrefix(value) << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_int;
  def.intVal = value;
  defMap[name] = def;
}

void output2bDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value) {
  ofs << ".define " << definePrefix << name << " "
    << as2bHexPrefix(value) << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_int;
  def.intVal = value;
  defMap[name] = def;
}

void output1bDefineReadFromStream(TBufStream& ifs, int pos,
    std::ostream& ofs,
    DefinitionMap& defMap,
    std::string definePrefix,
    std::string name) {
  ifs.seek(pos);
  int value = ifs.readu8();
  output1bDefine(ofs, defMap, definePrefix, name, value);
}

void output2bDefineReadFromStream(TBufStream& ifs, int pos,
    std::ostream& ofs,
    DefinitionMap& defMap,
    std::string definePrefix,
    std::string name) {
  ifs.seek(pos);
  int value = ifs.readu16le();
  output2bDefine(ofs, defMap, definePrefix, name, value);
}

void outputUniqueRoutineDefine(TBufStream& ifs, std::ostream& ofs,
    DefinitionMap& defMap, std::string definePrefix,
    int loadAddr, std::string name,
    std::string searchStr,
    bool optional = false) {
//  std::cerr << name << std::endl;
  TStringSearchResultList results
    = TStringSearch::searchFullStream(ifs, searchStr);
  if (optional && (results.size() == 0)) {
    return;
  }
  
  if (results.size() != 1) {
    throw TGenericException(T_SRCANDLINE,
                            "outputUniqueRoutineDefine()",
                            std::string("Unable to generate definition ")
                            + name
                            + ": expected 1 result, got "
                            + TStringConversion::intToString(results.size()));
  }
  
  TStringSearchResult result = results.at(0);
  output2bDefine(ofs, defMap, definePrefix, name,
    result.offset + loadAddr);
  output2bDefine(ofs, defMap, definePrefix, name + "_end",
    result.offset + loadAddr + result.size);
}

void outputUnbackground(std::ostream& ofs, std::string metabank,
    std::string definePrefix,
    std::string start, std::string limit) {
  ofs << "unbackgroundMetabank \"" << metabank
    << "\"," << definePrefix << start
    << ",(" << definePrefix << limit << "-1)" << std::endl;
}

void generateGamelikePrintIncludes(std::string basefile,
    std::string moduleName, std::string bankName, std::string definePrefix,
    int loadAddr,
    std::string outPrefix) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  std::ostringstream oss;
  
  outputSymbolDefine(oss, defMap, definePrefix, "printingBank",
    std::string("metabank_") + bankName);
  outputStringDefine(oss, defMap, definePrefix, "printingBankName",
    bankName);
  // HACK
  outputSymbolDefine(oss, defMap, definePrefix, "printingMainBank",
    std::string("metabank_") + moduleName + "_main");
  outputStringDefine(oss, defMap, definePrefix, "printingMainBankName",
    moduleName + "_main");
  
  //===================================
  // printSubmod_12x16
  //===================================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printChar12x16",
    " A9 03    " // lda #$03     ; A9 03
    " A0 04    " // ldy #$04     ; A0 04
    " 20 *  *  " // jsr $668A    ; 20 8A 66
    " 20 *  *  " // jsr $66EF    ; 20 EF 66
    " 44 12    " // bsr [+$12]   ; 44 12
    " 97 *     " // smb1 $80     ; 97 80
    " A9 03    " // lda #$03     ; A9 03
    " 20 *  *  " // jsr $66B5    ; 20 B5 66
    " 60       " // rts          ; 60
    );
    output1bDefineReadFromStream(ifs,
      defMap.at("printChar12x16").intVal - loadAddr + (0x600D - 0x6000),
      oss, defMap, definePrefix, "printFlags80");
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printChar12x16_noWindow",
    " 44 08    " // bsr [+$08]   ; 44 08
    " A9 03    " // lda #$03     ; A9 03
    " 18       " // clc          ; 18
    " 65 *     " // adc $71      ; 65 71
    " 85 *     " // sta $71      ; 85 71
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "write12x16CharToScreen",
    " 20 *  *  " // jsr $60D2    ; 20 D2 60
    " 0F *  03 " // bbr0 $71,$03 ; 0F 71 03
    " 20 *  *  " // jsr $625F    ; 20 5F 62
    " 8F *  43 " // bbs0 $72,$43 ; 8F 72 43
    " 20 *  *  " // jsr $6153    ; 20 53 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $611F    ; 20 1F 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 01    " // ldx #$01     ; A2 01
    " 20 *  *  " // jsr $61E1    ; 20 E1 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $59F5    ; 20 F5 59
    " 20 *  *  " // jsr $6150    ; 20 50 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $6125    ; 20 25 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " A2 0C    " // ldx #$0C     ; A2 0C
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 0D    " // ldx #$0D     ; A2 0D
    " 20 *  *  " // jsr $61E1    ; 20 E1 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 4C *  *  " // jmp $59F5    ; 4C F5 59
    " 20 *  *  " // jsr $6153    ; 20 53 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $612A    ; 20 2A 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 01    " // ldx #$01     ; A2 01
    " 20 *  *  " // jsr $61E1    ; 20 E1 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $59F5    ; 20 F5 59
    " 20 *  *  " // jsr $6150    ; 20 50 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $6135    ; 20 35 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " A2 04    " // ldx #$04     ; A2 04
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 05    " // ldx #$05     ; A2 05
    " 20 *  *  " // jsr $61E1    ; 20 E1 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $59F5    ; 20 F5 59
    " 20 *  *  " // jsr $614C    ; 20 4C 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $6130    ; 20 30 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " A2 14    " // ldx #$14     ; A2 14
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 15    " // ldx #$15     ; A2 15
    " 20 *  *  " // jsr $61E1    ; 20 E1 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 4C *  *  " // jmp $59F5    ; 4C F5 59
    );
    output2bDefineReadFromStream(ifs,
      defMap.at("write12x16CharToScreen").intVal - loadAddr + (0x602E - 0x601E),
      oss, defMap, definePrefix, "read2WordsFromTilemap");
    output2bDefine(oss, defMap, definePrefix,
      "readNWordsFromTilemap",
      defMap.at("read2WordsFromTilemap").intVal + (0x5AC2 - 0x5AC0));
    output2bDefineReadFromStream(ifs,
      defMap.at("write12x16CharToScreen").intVal - loadAddr + (0x6049 - 0x601E),
      oss, defMap, definePrefix, "write2WordsToTilemap");
    output2bDefine(oss, defMap, definePrefix,
      "writeNWordsToTilemap",
      defMap.at("write2WordsToTilemap").intVal + (0x59F7 - 0x59F5));
  
  // HACK: uses a bios call, which is not a direct jsr except in the error
  // module
  if (moduleName.compare("error") == 0) {
    outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
      "get12x16FontCharData",
      " 20 *  *  " // jsr $647F    ; 20 7F 64
      " 90 0F    " // bcc [+$0F]   ; 90 0F
      " A9 61    " // lda #$61     ; A9 61
      " 85 *     " // sta $FA      ; 85 FA
      " A9 31    " // lda #$31     ; A9 31
      " 85 *     " // sta $FB      ; 85 FB
      " A9 01    " // lda #$01     ; A9 01
      " 85 *     " // sta $FF      ; 85 FF
      " 20 60 E0 " // jsr $E060    ; 20 60 E0
      " 60       " // rts          ; 60
      );
  }
  else {
    outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
      "get12x16FontCharData",
      " 20 *  *  " // jsr $60EA    ; 20 EA 60
      " 90 12    " // bcc [+$12]   ; 90 12
      " A9 *     " // lda #$D9     ; A9 D9
      " 85 *     " // sta $FA      ; 85 FA
      " A9 *     " // lda #$30     ; A9 30
      " 85 *     " // sta $FB      ; 85 FB
      " A9 01    " // lda #$01     ; A9 01
      " 85 *     " // sta $FF      ; 85 FF
      " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
      " 2C 60 E0 " // bit $E060    ; 2C 60 E0
      " 60       " // rts          ; 60
      );
  }
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "get12x16FontDataIfSpecialChar",
    " C2       " // cly          ; C2
    " A5 *     " // lda $F9      ; A5 F9
    " D9 *  *  " // cmp $67D8,Y  ; D9 D8 67
    " D0 07    " // bne [+$07]   ; D0 07
    " A5 *     " // lda $F8      ; A5 F8
    " D9 *  *  " // cmp $67D7,Y  ; D9 D7 67
    " F0 07    " // beq [+$07]   ; F0 07
    " C8       " // iny          ; C8
    " C8       " // iny          ; C8
    " C0 10    " // cpy #$10     ; C0 10
    " 90 EC    " // bcc [+$EC]   ; 90 EC
    " 60       " // rts          ; 60
/*    );
  
//  output2bDefineReadFromStream(ifs,
//    defMap.at("get12x16FontDataIfSpecialChar").intVal - loadAddr + (0x60F5 - 0x60EA),
//    oss, defMap, definePrefix, "specialCharList_12x16");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "copySpecial12x16FontChar",*/
    " A9 0C    " // lda #$0C     ; A9 0C
    " 20 *  *  " // jsr $45BB    ; 20 BB 45
    " 18       " // clc          ; 18
    " 69 *     " // adc #$E7     ; 69 E7
    " 8D *  *  " // sta $6115    ; 8D 15 61
    " A5 *     " // lda $00      ; A5 00
    " 69 *     " // adc #$67     ; 69 67
    " 8D *  *  " // sta $6116    ; 8D 16 61
    " A0 17    " // ldy #$17     ; A0 17
    " B9 *  *  " // lda $0000,Y  ; B9 00 00
    " 99 *  *  " // sta $30D9,Y  ; 99 D9 30
    " 88       " // dey          ; 88
    " 10 F7    " // bpl [+$F7]   ; 10 F7
    " 18       " // clc          ; 18
    " 60       " // rts          ; 60
    );
  output2bDefineReadFromStream(ifs,
    defMap.at("get12x16FontDataIfSpecialChar").intVal - loadAddr + (0x60F5 - 0x60EA),
    oss, defMap, definePrefix, "specialGlyphsMapping_12x16");
  output2bDefine(oss, defMap, definePrefix,
    "specialGlyphsMapping_12x16_end",
    defMap.at("specialGlyphsMapping_12x16").intVal + (0x67E7 - 0x67D7));
  output2bDefine(oss, defMap, definePrefix,
    "specialFontGlyphs_12x16",
    defMap.at("specialGlyphsMapping_12x16_end").intVal + (0x67E7 - 0x67E7));
  output2bDefine(oss, defMap, definePrefix,
    "specialFontGlyphs_12x16_end",
    defMap.at("specialFontGlyphs_12x16").intVal + (0x68A7 - 0x67E7));
  
  //===================================
  // printSubmod_common
  //===================================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setFontTileCompositeLineRange_04_10",
    " A9 04    " // lda #$04     ; A9 04
    " A2 10    " // ldx #$10     ; A2 10
    " 80 20    " // bra [+$20]   ; 80 20
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setFontTileCompositeLineRange_00_0C",
    " 62       " // cla          ; 62
    " A2 0C    " // ldx #$0C     ; A2 0C
    " 80 1B    " // bra [+$1B]   ; 80 1B
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setFontTileCompositeLineRange_0C_10",
    " A9 0C    " // lda #$0C     ; A9 0C
    " A2 10    " // ldx #$10     ; A2 10
    " 80 15    " // bra [+$15]   ; 80 15
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setFontTileCompositeLineRange_00_04",
    " 62       " // cla          ; 62
    " A2 04    " // ldx #$04     ; A2 04
    " 80 10    " // bra [+$10]   ; 80 10
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setFontTileCompositeLineRange_00_10",
    " 62       " // cla          ; 62
    " A2 10    " // ldx #$10     ; A2 10
    " 80 0B    " // bra [+$0B]   ; 80 0B
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setFontTileCompositeLineRange_08_10",
    " A9 08    " // lda #$08     ; A9 08
    " A2 10    " // ldx #$10     ; A2 10
    " 80 05    " // bra [+$05]   ; 80 05
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setFontTileCompositeLineRange_00_08",
    " 62       " // cla          ; 62
    " A2 08    " // ldx #$08     ; A2 08
    " 80 00    " // bra [+$00]   ; 80 00
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setFontTileCompositeLineRange",
    " 8D *  *  " // sta $61F7    ; 8D F7 61
    " 8E *  *  " // stx $6236    ; 8E 36 62
    " 60       " // rts          ; 60
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "getTilemapPos_withYOffset2",
    " A9 02    " // lda #$02     ; A9 02
    " 80 04    " // bra [+$04]   ; 80 04
    " A9 01    " // lda #$01     ; A9 01
    " 89 62    " // bit #$62     ; 89 62
    " 8D *  *  " // sta $6160    ; 8D 60 61
    " A5 *     " // lda $71      ; A5 71
    " 4A       " // lsr          ; 4A
    " AA       " // tax          ; AA
    " A5 *     " // lda $72      ; A5 72
    " 4A       " // lsr          ; 4A
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " A8       " // tay          ; A8
    " BF *  03 " // bbs3 $84,$03 ; BF 84 03
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "getTilemapPos_withYOffset1",
    " A9 01    " // lda #$01     ; A9 01
    " 89 62    " // bit #$62     ; 89 62
    " 8D *  *  " // sta $6160    ; 8D 60 61
    " A5 *     " // lda $71      ; A5 71
    " 4A       " // lsr          ; 4A
    " AA       " // tax          ; AA
    " A5 *     " // lda $72      ; A5 72
    " 4A       " // lsr          ; 4A
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " A8       " // tay          ; A8
    " BF *  03 " // bbs3 $84,$03 ; BF 84 03
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "getTilemapPos",
    " 62       " // cla          ; 62
    " 8D *  *  " // sta $6160    ; 8D 60 61
    " A5 *     " // lda $71      ; A5 71
    " 4A       " // lsr          ; 4A
    " AA       " // tax          ; AA
    " A5 *     " // lda $72      ; A5 72
    " 4A       " // lsr          ; 4A
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " A8       " // tay          ; A8
    " BF *  03 " // bbs3 $84,$03 ; BF 84 03
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "getTilemapPos_withYOffset",
    " 8D *  *  " // sta $6160    ; 8D 60 61
    " A5 *     " // lda $71      ; A5 71
    " 4A       " // lsr          ; 4A
    " AA       " // tax          ; AA
    " A5 *     " // lda $72      ; A5 72
    " 4A       " // lsr          ; 4A
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " A8       " // tay          ; A8
    " BF *  03 " // bbs3 $84,$03 ; BF 84 03
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "readBackAndAllocTileAtRwBufPlus2",
    " A0 02    " // ldy #$02     ; A0 02
    " 89 C2    " // bit #$C2     ; 89 C2
    " 8C *  *  " // sty $61C3    ; 8C C3 61
    " B9 *  *  " // lda $2EA7,Y  ; B9 A7 2E
    " BE *  *  " // ldx $2EA6,Y  ; BE A6 2E
    " 8D *  *  " // sta $6191    ; 8D 91 61
    " 20 *  *  " // jsr $6282    ; 20 82 62
    " 20 *  *  " // jsr $4325    ; 20 25 43
    " B0 03    " // bcs [+$03]   ; B0 03
    " 4C *  *  " // jmp $6293    ; 4C 93 62
    " A9 00    " // lda #$00     ; A9 00
    " 29 F0    " // and #$F0     ; 29 F0
    " C9 00    " // cmp #$00     ; C9 00
    " F0 1C    " // beq [+$1C]   ; F0 1C
    " 20 *  *  " // jsr $4241    ; 20 41 42
    " 82       " // clx          ; 82
    " 62       " // cla          ; 62
    " DF *  01 " // bbs5 $84,$01 ; DF 84 01
    " 3A       " // dec          ; 3A
    " 9D *  *  " // sta $30F9,X  ; 9D F9 30
    " 9E *  *  " // stz $30FA,X  ; 9E FA 30
    " 9E *  *  " // stz $3109,X  ; 9E 09 31
    " 9E *  *  " // stz $310A,X  ; 9E 0A 31
    " E8       " // inx          ; E8
    " E8       " // inx          ; E8
    " E0 10    " // cpx #$10     ; E0 10
    " 90 EE    " // bcc [+$EE]   ; 90 EE
    " 60       " // rts          ; 60
    " 20 *  *  " // jsr $6293    ; 20 93 62
    " 4C *  *  " // jmp $4241    ; 4C 41 42
    );
  output2bDefine(oss, defMap, definePrefix,
    "readBackAndAllocTileAtRwBufPlusY",
    defMap.at("readBackAndAllocTileAtRwBufPlus2").intVal + (0x6179 - 0x6175));
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "readBackAndAllocTileAtRwBufPlus0",
    " C2       " // cly          ; C2
    " 8C *  *  " // sty $61C3    ; 8C C3 61
    " B9 *  *  " // lda $2EA7,Y  ; B9 A7 2E
    " BE *  *  " // ldx $2EA6,Y  ; BE A6 2E
    " 8D *  *  " // sta $6191    ; 8D 91 61
    " 20 *  *  " // jsr $6282    ; 20 82 62
    " 20 *  *  " // jsr $4325    ; 20 25 43
    " B0 03    " // bcs [+$03]   ; B0 03
    " 4C *  *  " // jmp $6293    ; 4C 93 62
    " A9 00    " // lda #$00     ; A9 00
    " 29 F0    " // and #$F0     ; 29 F0
    " C9 00    " // cmp #$00     ; C9 00
    " F0 1C    " // beq [+$1C]   ; F0 1C
    " 20 *  *  " // jsr $4241    ; 20 41 42
    " 82       " // clx          ; 82
    " 62       " // cla          ; 62
    " DF *  01 " // bbs5 $84,$01 ; DF 84 01
    " 3A       " // dec          ; 3A
    " 9D *  *  " // sta $30F9,X  ; 9D F9 30
    " 9E *  *  " // stz $30FA,X  ; 9E FA 30
    " 9E *  *  " // stz $3109,X  ; 9E 09 31
    " 9E *  *  " // stz $310A,X  ; 9E 0A 31
    " E8       " // inx          ; E8
    " E8       " // inx          ; E8
    " E0 10    " // cpx #$10     ; E0 10
    " 90 EE    " // bcc [+$EE]   ; 90 EE
    " 60       " // rts          ; 60
    " 20 *  *  " // jsr $6293    ; 20 93 62
    " 4C *  *  " // jmp $4241    ; 4C 41 42
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "writeCurrentVramTileAndPrepTilemapNum",
    " 20 *  *  " // jsr $62BD    ; 20 BD 62
    " 20 *  *  " // jsr $61CD    ; 20 CD 61
    " 09 00    " // ora #$00     ; 09 00
    " A0 00    " // ldy #$00     ; A0 00
    " 99 *  *  " // sta $2EA7,Y  ; 99 A7 2E
    " A5 *     " // lda $6F      ; A5 6F
    " 99 *  *  " // sta $2EA6,Y  ; 99 A6 2E
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "convertCurrentVramAddrToTileNum",
    " A5 *     " // lda $70      ; A5 70
    " 4A       " // lsr          ; 4A
    " 66 *     " // ror $6F      ; 66 6F
    " 4A       " // lsr          ; 4A
    " 66 *     " // ror $6F      ; 66 6F
    " 4A       " // lsr          ; 4A
    " 66 *     " // ror $6F      ; 66 6F
    " 4A       " // lsr          ; 4A
    " 66 *     " // ror $6F      ; 66 6F
    " 60       " // rts          ; 60
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "compositeFontCharWithTile_withOppositeMaskAndSrcOffset",
    " 8F *  0C " // bbs0 $71,$0C ; 8F 71 0C
    " 80 03    " // bra [+$03]   ; 80 03
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "compositeFontCharWithTile_withMaskAndSrcOffset",
    " 8F *  0A " // bbs0 $71,$0A ; 8F 71 0A
    " A9 0F    " // lda #$0F     ; A9 0F
    " 80 07    " // bra [+$07]   ; 80 07
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "compositeFontCharWithTile",
    " 0F *  03 " // bbr0 $71,$03 ; 0F 71 03
    " A9 F0    " // lda #$F0     ; A9 F0
    " 89 62    " // bit #$62     ; 89 62
    " 85 *     " // sta $76      ; 85 76
    " 49 FF    " // eor #$FF     ; 49 FF
    " 8D *  *  " // sta $6206    ; 8D 06 62
    " A0 00    " // ldy #$00     ; A0 00
    " B9 *  *  " // lda $30F9,Y  ; B9 F9 30
    " 5F *  07 " // bbr5 $84,$07 ; 5F 84 07
    " 25 *     " // and $76      ; 25 76
    " 1D *  *  " // ora $30D9,X  ; 1D D9 30
    " 80 02    " // bra [+$02]   ; 80 02
    " 09 FF    " // ora #$FF     ; 09 FF
    " 99 *  *  " // sta $30F9,Y  ; 99 F9 30
    " B9 *  *  " // lda $30FA,Y  ; B9 FA 30
    " 25 *     " // and $76      ; 25 76
    " 80 00    " // bra [+$00]   ; 80 00
    " 1D *  *  " // ora $30D9,X  ; 1D D9 30
    " 99 *  *  " // sta $30FA,Y  ; 99 FA 30
    " B9 *  *  " // lda $3109,Y  ; B9 09 31
    " 25 *     " // and $76      ; 25 76
    " 80 00    " // bra [+$00]   ; 80 00
    " 1D *  *  " // ora $30D9,X  ; 1D D9 30
    " 99 *  *  " // sta $3109,Y  ; 99 09 31
    " B9 *  *  " // lda $310A,Y  ; B9 0A 31
    " 25 *     " // and $76      ; 25 76
    " 80 00    " // bra [+$00]   ; 80 00
    " 1D *  *  " // ora $30D9,X  ; 1D D9 30
    " 99 *  *  " // sta $310A,Y  ; 99 0A 31
    " E8       " // inx          ; E8
    " E8       " // inx          ; E8
    " C8       " // iny          ; C8
    " C8       " // iny          ; C8
    " C0 00    " // cpy #$00     ; C0 00
    " 90 BF    " // bcc [+$BF]   ; 90 BF
    " 60       " // rts          ; 60
    );
  output2bDefine(oss, defMap, definePrefix,
    "compositeFontCharWithTile_mask0F",
    defMap.at("compositeFontCharWithTile_withMaskAndSrcOffset").intVal
      + (0x61E4 - 0x61E1));
  output2bDefine(oss, defMap, definePrefix,
    "compositeFontCharWithTile_maskF0",
    defMap.at("compositeFontCharWithTile").intVal
      + (0x61EB - 0x61E8));
  output2bDefine(oss, defMap, definePrefix,
    "compositeFontCharWithTile_mask00",
    defMap.at("compositeFontCharWithTile").intVal
      + (0x61EE - 0x61E8));
  output2bDefine(oss, defMap, definePrefix,
    "compositeFontCharWithTile_customMask",
    defMap.at("compositeFontCharWithTile").intVal
      + (0x61EF - 0x61E8));
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setPrintingTextColorTo1",
    " A9 01    " // lda #$01     ; A9 01
    " 80 02    " // bra [+$02]   ; 80 02
    " A9 00    " // lda #$00     ; A9 00
    " A2 00    " // ldx #$00     ; A2 00
    " 8E *  *  " // stx $623F    ; 8E 3F 62
    " 8D *  *  " // sta $6241    ; 8D 41 62
    " 44 0E    " // bsr [+$0E]   ; 44 0E
    " 8E *  *  " // stx $6210    ; 8E 10 62
    " 44 09    " // bsr [+$09]   ; 44 09
    " 8E *  *  " // stx $621D    ; 8E 1D 62
    " 44 04    " // bsr [+$04]   ; 44 04
    " 8E *  *  " // stx $622A    ; 8E 2A 62
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setPrintingTextColorTo0",
    " A9 00    " // lda #$00     ; A9 00
    " A2 00    " // ldx #$00     ; A2 00
    " 8E *  *  " // stx $623F    ; 8E 3F 62
    " 8D *  *  " // sta $6241    ; 8D 41 62
    " 44 0E    " // bsr [+$0E]   ; 44 0E
    " 8E *  *  " // stx $6210    ; 8E 10 62
    " 44 09    " // bsr [+$09]   ; 44 09
    " 8E *  *  " // stx $621D    ; 8E 1D 62
    " 44 04    " // bsr [+$04]   ; 44 04
    " 8E *  *  " // stx $622A    ; 8E 2A 62
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setPrintingTextColor",
    " A2 00    " // ldx #$00     ; A2 00
    " 8E *  *  " // stx $623F    ; 8E 3F 62
    " 8D *  *  " // sta $6241    ; 8D 41 62
    " 44 0E    " // bsr [+$0E]   ; 44 0E
    " 8E *  *  " // stx $6210    ; 8E 10 62
    " 44 09    " // bsr [+$09]   ; 44 09
    " 8E *  *  " // stx $621D    ; 8E 1D 62
    " 44 04    " // bsr [+$04]   ; 44 04
    " 8E *  *  " // stx $622A    ; 8E 2A 62
    " 60       " // rts          ; 60
    );
  
  //===================================
  // printSubmod_8x8
  //===================================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printChar8x8",
    " A9 02    " // lda #$02     ; A9 02
    " A8       " // tay          ; A8
    " 20 *  *  " // jsr $668A    ; 20 8A 66
    " 20 *  *  " // jsr $66EF    ; 20 EF 66
    " 44 0F    " // bsr [+$0F]   ; 44 0F
    " A9 02    " // lda #$02     ; A9 02
    " 4C *  *  " // jmp $66B5    ; 4C B5 66
    );
  output2bDefine(oss, defMap, definePrefix,
    "printChar8x8_noWindow",
    defMap.at("printChar8x8").intVal
      + (0x62F5 - 0x62E5));
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printChar8x8_noWindow",
    " 44 08    " // bsr [+$08]   ; 44 08
    " A9 02    " // lda #$02     ; A9 02
    " 18       " // clc          ; 18
    " 65 *     " // adc $71      ; 65 71
    " 85 *     " // sta $71      ; 85 71
    " 60       " // rts          ; 60
    );*/
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "write8x8CharToScreen",
    " 20 *  *  " // jsr $63C2    ; 20 C2 63
    " 8F *  45 " // bbs0 $71,$45 ; 8F 71 45
    " 8F *  1A " // bbs0 $72,$1A ; 8F 72 1A
    " 20 *  *  " // jsr $6135    ; 20 35 61
    " 20 *  *  " // jsr $6153    ; 20 53 61
    " A9 01    " // lda #$01     ; A9 01
    " 20 *  *  " // jsr $5AC2    ; 20 C2 5A
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $61EE    ; 20 EE 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " A9 01    " // lda #$01     ; A9 01
    " 4C *  *  " // jmp $59F7    ; 4C F7 59
    " 20 *  *  " // jsr $6153    ; 20 53 61
    " A9 02    " // lda #$02     ; A9 02
    " 20 *  *  " // jsr $5B17    ; 20 17 5B
    " 20 *  *  " // jsr $613A    ; 20 3A 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $61EE    ; 20 EE 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6140    ; 20 40 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 08    " // ldx #$08     ; A2 08
    " 20 *  *  " // jsr $61EE    ; 20 EE 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " A9 02    " // lda #$02     ; A9 02
    " 4C *  *  " // jmp $5A48    ; 4C 48 5A
    " A9 10    " // lda #$10     ; A9 10
    " 20 *  *  " // jsr $6261    ; 20 61 62
    " 8F *  25 " // bbs0 $72,$25 ; 8F 72 25
    " 20 *  *  " // jsr $6153    ; 20 53 61
    " A9 02    " // lda #$02     ; A9 02
    " 20 *  *  " // jsr $5AC2    ; 20 C2 5A
    " 20 *  *  " // jsr $6135    ; 20 35 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $61EB    ; 20 EB 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 01    " // ldx #$01     ; A2 01
    " 20 *  *  " // jsr $61E4    ; 20 E4 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " A9 02    " // lda #$02     ; A9 02
    " 4C *  *  " // jmp $59F7    ; 4C F7 59
    " 20 *  *  " // jsr $613A    ; 20 3A 61
    " 20 *  *  " // jsr $6153    ; 20 53 61
    " A9 02    " // lda #$02     ; A9 02
    " 20 *  *  " // jsr $5AC2    ; 20 C2 5A
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $61EB    ; 20 EB 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 01    " // ldx #$01     ; A2 01
    " 20 *  *  " // jsr $61E4    ; 20 E4 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " A9 02    " // lda #$02     ; A9 02
    " 20 *  *  " // jsr $59F7    ; 20 F7 59
    " 20 *  *  " // jsr $6140    ; 20 40 61
    " 20 *  *  " // jsr $6150    ; 20 50 61
    " A9 02    " // lda #$02     ; A9 02
    " 20 *  *  " // jsr $5AC2    ; 20 C2 5A
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " A2 08    " // ldx #$08     ; A2 08
    " 20 *  *  " // jsr $61EB    ; 20 EB 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 09    " // ldx #$09     ; A2 09
    " 20 *  *  " // jsr $61E4    ; 20 E4 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " A9 02    " // lda #$02     ; A9 02
    " 4C *  *  " // jmp $59F7    ; 4C F7 59
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "get8x8FontCharData",
    " 9F *  05 " // bbs1 $83,$05 ; 9F 83 05
    " 20 *  *  " // jsr $63FD    ; 20 FD 63
    " 90 32    " // bcc [+$32]   ; 90 32
    " 43 10    " // tma #$10     ; 43 10
    " 48       " // pha          ; 48
    " A9 01    " // lda #$01     ; A9 01
    " 53 10    " // tam #$10     ; 53 10
    " A5 *     " // lda $F9      ; A5 F9
    " BF *  14 " // bbs3 $80,$14 ; BF 80 14
    " C9 A0    " // cmp #$A0     ; C9 A0
    " 90 10    " // bcc [+$10]   ; 90 10
    " C9 C0    " // cmp #$C0     ; C9 C0
    " 90 09    " // bcc [+$09]   ; 90 09
    " C9 E0    " // cmp #$E0     ; C9 E0
    " B0 08    " // bcs [+$08]   ; B0 08
    " 18       " // clc          ; 18
    " 69 20    " // adc #$20     ; 69 20
    " 80 03    " // bra [+$03]   ; 80 03
    " 38       " // sec          ; 38
    " E9 20    " // sbc #$20     ; E9 20
    " A0 08    " // ldy #$08     ; A0 08
    " 20 *  *  " // jsr $45BB    ; 20 BB 45
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " AA       " // tax          ; AA
    " A5 *     " // lda $00      ; A5 00
    " 69 80    " // adc #$80     ; 69 80
    " 44 1F    " // bsr [+$1F]   ; 44 1F
    " 68       " // pla          ; 68
    " 53 10    " // tam #$10     ; 53 10
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "get8x8FontCharDataIfSpecialChar",
    " C2       " // cly          ; C2
    " A5 *     " // lda $F9      ; A5 F9
    " D9 *  *  " // cmp $68A7,Y  ; D9 A7 68
    " F0 06    " // beq [+$06]   ; F0 06
    " C8       " // iny          ; C8
    " C0 0A    " // cpy #$0A     ; C0 0A
    " 90 F6    " // bcc [+$F6]   ; 90 F6
    " 60       " // rts          ; 60
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "copyAXToFontBuffer",
    " 8D *  *  " // sta $6422    ; 8D 22 64
    " 8E *  *  " // stx $6421    ; 8E 21 64
    " 82       " // clx          ; 82
    " C2       " // cly          ; C2
    " B9 *  *  " // lda $0000,Y  ; B9 00 00
    " 9D *  *  " // sta $30D9,X  ; 9D D9 30
    " 9E *  *  " // stz $30DA,X  ; 9E DA 30
    " E8       " // inx          ; E8
    " E8       " // inx          ; E8
    " C8       " // iny          ; C8
    " C0 0C    " // cpy #$0C     ; C0 0C
    " 90 F0    " // bcc [+$F0]   ; 90 F0
    " 18       " // clc          ; 18
    " 60       " // rts          ; 60
    );
  output2bDefineReadFromStream(ifs,
    defMap.at("copyAXToFontBuffer").intVal - loadAddr + (0x6424 - 0x6418),
    oss, defMap, definePrefix, "fontCharBuf");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "rightShiftCharBufBy4_12Lines",
    " A9 18    " // lda #$18     ; A9 18
    " 8D *  *  " // sta $627E    ; 8D 7E 62
    " 82       " // clx          ; 82
    " BD *  *  " // lda $30D9,X  ; BD D9 30
    " 4A       " // lsr          ; 4A
    " 7E *  *  " // ror $30DA,X  ; 7E DA 30
    " 4A       " // lsr          ; 4A
    " 7E *  *  " // ror $30DA,X  ; 7E DA 30
    " 4A       " // lsr          ; 4A
    " 7E *  *  " // ror $30DA,X  ; 7E DA 30
    " 4A       " // lsr          ; 4A
    " 7E *  *  " // ror $30DA,X  ; 7E DA 30
    " 9D *  *  " // sta $30D9,X  ; 9D D9 30
    " E8       " // inx          ; E8
    " E8       " // inx          ; E8
    " E0 18    " // cpx #$18     ; E0 18
    " 90 E4    " // bcc [+$E4]   ; 90 E4
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "rightShiftCharBufBy4_ADivTwoLines",
    " 8D *  *  " // sta $627E    ; 8D 7E 62
    " 82       " // clx          ; 82
    " BD *  *  " // lda $30D9,X  ; BD D9 30
    " 4A       " // lsr          ; 4A
    " 7E *  *  " // ror $30DA,X  ; 7E DA 30
    " 4A       " // lsr          ; 4A
    " 7E *  *  " // ror $30DA,X  ; 7E DA 30
    " 4A       " // lsr          ; 4A
    " 7E *  *  " // ror $30DA,X  ; 7E DA 30
    " 4A       " // lsr          ; 4A
    " 7E *  *  " // ror $30DA,X  ; 7E DA 30
    " 9D *  *  " // sta $30D9,X  ; 9D D9 30
    " E8       " // inx          ; E8
    " E8       " // inx          ; E8
    " E0 18    " // cpx #$18     ; E0 18
    " 90 E4    " // bcc [+$E4]   ; 90 E4
    " 60       " // rts          ; 60
    );
  
  //===================================
  // printSubmod_8x16
  //===================================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printChar8x16",
    " A9 02    " // lda #$02     ; A9 02
    " A0 04    " // ldy #$04     ; A0 04
    " 20 *  *  " // jsr $668A    ; 20 8A 66
    " 20 *  *  " // jsr $66EF    ; 20 EF 66
    " 44 12    " // bsr [+$12]   ; 44 12
    " 97 *     " // smb1 $80     ; 97 80
    " A9 02    " // lda #$02     ; A9 02
    " 20 *  *  " // jsr $66B5    ; 20 B5 66
    " 60       " // rts          ; 60
    );
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printChar8x16_noWindow",
    " 44 08    " // bsr [+$08]   ; 44 08
    " A9 02    " // lda #$02     ; A9 02
    " 18       " // clc          ; 18
    " 65 *     " // adc $71      ; 65 71
    " 85 *     " // sta $71      ; 85 71
    " 60       " // rts          ; 60
    );*/
  output2bDefine(oss, defMap, definePrefix,
    "printChar8x16_noWindow",
    defMap.at("printChar8x16").intVal
      + (0x6446 - 0x6432));
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "write8x16CharToScreen",
    " 20 *  *  " // jsr $6513    ; 20 13 65
    " 0F *  03 " // bbr0 $71,$03 ; 0F 71 03
    " 20 *  *  " // jsr $625F    ; 20 5F 62
    " 8F *  49 " // bbs0 $72,$49 ; 8F 72 49
    " 20 *  *  " // jsr $6153    ; 20 53 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $611F    ; 20 1F 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 0F *  0B " // bbr0 $71,$0B ; 0F 71 0B
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 01    " // ldx #$01     ; A2 01
    " 20 *  *  " // jsr $61E4    ; 20 E4 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $59F5    ; 20 F5 59
    " 20 *  *  " // jsr $6150    ; 20 50 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $6125    ; 20 25 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " A2 0C    " // ldx #$0C     ; A2 0C
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 0F *  0B " // bbr0 $71,$0B ; 0F 71 0B
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 0D    " // ldx #$0D     ; A2 0D
    " 20 *  *  " // jsr $61E4    ; 20 E4 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 4C *  *  " // jmp $59F5    ; 4C F5 59
    " 20 *  *  " // jsr $6153    ; 20 53 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $612A    ; 20 2A 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 0F *  0B " // bbr0 $71,$0B ; 0F 71 0B
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 01    " // ldx #$01     ; A2 01
    " 20 *  *  " // jsr $61E4    ; 20 E4 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $59F5    ; 20 F5 59
    " 20 *  *  " // jsr $6150    ; 20 50 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $6135    ; 20 35 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " A2 04    " // ldx #$04     ; A2 04
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 0F *  0B " // bbr0 $71,$0B ; 0F 71 0B
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 05    " // ldx #$05     ; A2 05
    " 20 *  *  " // jsr $61E4    ; 20 E4 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 20 *  *  " // jsr $59F5    ; 20 F5 59
    " 20 *  *  " // jsr $614C    ; 20 4C 61
    " 20 *  *  " // jsr $5AC0    ; 20 C0 5A
    " 20 *  *  " // jsr $6130    ; 20 30 61
    " 20 *  *  " // jsr $6178    ; 20 78 61
    " A2 14    " // ldx #$14     ; A2 14
    " 20 *  *  " // jsr $61E8    ; 20 E8 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 0F *  0B " // bbr0 $71,$0B ; 0F 71 0B
    " 20 *  *  " // jsr $6175    ; 20 75 61
    " A2 15    " // ldx #$15     ; A2 15
    " 20 *  *  " // jsr $61E4    ; 20 E4 61
    " 20 *  *  " // jsr $61BA    ; 20 BA 61
    " 4C *  *  " // jmp $59F5    ; 4C F5 59
    );
  
  // HACK: uses bios call
  if (moduleName.compare("error") == 0) {
    outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
      "get8x16FontCharData",
      " 20 *  *  " // jsr $6789    ; 20 89 67
      " 90 21    " // bcc [+$21]   ; 90 21
      " A5 *     " // lda $F9      ; A5 F9
      " C9 20    " // cmp #$20     ; C9 20
      " 90 2E    " // bcc [+$2E]   ; 90 2E
      " C9 80    " // cmp #$80     ; C9 80
      " 90 2E    " // bcc [+$2E]   ; 90 2E
      " C9 A0    " // cmp #$A0     ; C9 A0
      " 90 30    " // bcc [+$30]   ; 90 30
      " C9 E0    " // cmp #$E0     ; C9 E0
      " 90 26    " // bcc [+$26]   ; 90 26
      " 80 2A    " // bra [+$2A]   ; 80 2A
      " C2       " // cly          ; C2
      " A5 *     " // lda $F9      ; A5 F9
      " D9 *  *  " // cmp $6AE1,Y  ; D9 E1 6A
      " F0 08    " // beq [+$08]   ; F0 08
      " C8       " // iny          ; C8
      " C0 7B    " // cpy #$7B     ; C0 7B
      " 90 F6    " // bcc [+$F6]   ; 90 F6
      " 60       " // rts          ; 60
      " A9 7B    " // lda #$7B     ; A9 7B
      " A9 0C    " // lda #$0C     ; A9 0C
      " 20 *  *  " // jsr $5120    ; 20 20 51
      " 18       " // clc          ; 18
      " 69 5C    " // adc #$5C     ; 69 5C
      " AA       " // tax          ; AA
      " A5 *     " // lda $00      ; A5 00
      " 69 6B    " // adc #$6B     ; 69 6B
      " 4C *  *  " // jmp $6945    ; 4C 45 69
      " A9 20    " // lda #$20     ; A9 20
      " 85 *     " // sta $F9      ; 85 F9
      " 20 *  *  " // jsr $4DE9    ; 20 E9 4D
      " 2C *  *  " // bit $7BB0    ; 2C B0 7B
      " A5 *     " // lda $F8      ; A5 F8
      " C9 94    " // cmp #$94     ; C9 94
      " D0 06    " // bne [+$06]   ; D0 06
      " A5 *     " // lda $F9      ; A5 F9
      " C9 83    " // cmp #$83     ; C9 83
      " F0 D8    " // beq [+$D8]   ; F0 D8
      " A9 *     " // lda #$61     ; A9 61
      " 85 *     " // sta $FA      ; 85 FA
      " A9 *     " // lda #$31     ; A9 31
      " 85 *     " // sta $FB      ; 85 FB
      " A9 01    " // lda #$01     ; A9 01
      " 85 *     " // sta $FF      ; 85 FF
      " 20 *  *  " // jsr $E060    ; 20 60 E0
      " A2 16    " // ldx #$16     ; A2 16
      " BD *  *  " // lda $3161,X  ; BD 61 31
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $3161,X  ; 3E 61 31
      " 0A       " // asl          ; 0A
      " 90 02    " // bcc [+$02]   ; 90 02
      " 09 80    " // ora #$80     ; 09 80
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $3161,X  ; 3E 61 31
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $3161,X  ; 3E 61 31
      " 0A       " // asl          ; 0A
      " 90 02    " // bcc [+$02]   ; 90 02
      " 09 80    " // ora #$80     ; 09 80
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $3161,X  ; 3E 61 31
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $3161,X  ; 3E 61 31
      " 0A       " // asl          ; 0A
      " BD *  *  " // lda $3162,X  ; BD 62 31
      " 90 02    " // bcc [+$02]   ; 90 02
      " 09 80    " // ora #$80     ; 09 80
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $3161,X  ; 3E 61 31
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $3161,X  ; 3E 61 31
      " 0A       " // asl          ; 0A
      " 90 02    " // bcc [+$02]   ; 90 02
      " 09 80    " // ora #$80     ; 09 80
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $3161,X  ; 3E 61 31
      " 9E *  *  " // stz $3162,X  ; 9E 62 31
      " CA       " // dex          ; CA
      " CA       " // dex          ; CA
      " 10 BF    " // bpl [+$BF]   ; 10 BF
      " 60       " // rts          ; 60
      );
  }
  else {
    outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
      "get8x16FontCharData",
      " 20 *  *  " // jsr $652C    ; 20 2C 65
      " 90 21    " // bcc [+$21]   ; 90 21
      " A5 *     " // lda $F9      ; A5 F9
      " C9 20    " // cmp #$20     ; C9 20
      " 90 2E    " // bcc [+$2E]   ; 90 2E
      " C9 80    " // cmp #$80     ; C9 80
      " 90 2E    " // bcc [+$2E]   ; 90 2E
      " C9 A0    " // cmp #$A0     ; C9 A0
      " 90 30    " // bcc [+$30]   ; 90 30
      " C9 E0    " // cmp #$E0     ; C9 E0
      " 90 26    " // bcc [+$26]   ; 90 26
      " 80 2A    " // bra [+$2A]   ; 80 2A
      " C2       " // cly          ; C2
      " A5 *     " // lda $F9      ; A5 F9
      " D9 *  *  " // cmp $6959,Y  ; D9 59 69
      " F0 08    " // beq [+$08]   ; F0 08
      " C8       " // iny          ; C8
      " C0 7B    " // cpy #$7B     ; C0 7B
      " 90 F6    " // bcc [+$F6]   ; 90 F6
      " 60       " // rts          ; 60
      " A9 7B    " // lda #$7B     ; A9 7B
      " A9 0C    " // lda #$0C     ; A9 0C
      " 20 *  *  " // jsr $45BB    ; 20 BB 45
      " 18       " // clc          ; 18
      " 69 *     " // adc #$D4     ; 69 D4
      " AA       " // tax          ; AA
      " A5 *     " // lda $00      ; A5 00
      " 69 *     " // adc #$69     ; 69 69
      " 4C *  *  " // jmp $6418    ; 4C 18 64
      " A9 20    " // lda #$20     ; A9 20
      " 85 *     " // sta $F9      ; 85 F9
      " 20 *  *  " // jsr $4887    ; 20 87 48
      " 2C *  *  " // bit $62E4    ; 2C E4 62
      " A5 *     " // lda $F8      ; A5 F8
      " C9 94    " // cmp #$94     ; C9 94
      " D0 06    " // bne [+$06]   ; D0 06
      " A5 *     " // lda $F9      ; A5 F9
      " C9 83    " // cmp #$83     ; C9 83
      " F0 D8    " // beq [+$D8]   ; F0 D8
      " A9 *     " // lda #$D9     ; A9 D9
      " 85 *     " // sta $FA      ; 85 FA
      " A9 *     " // lda #$30     ; A9 30
      " 85 *     " // sta $FB      ; 85 FB
      " A9 01    " // lda #$01     ; A9 01
      " 85 *     " // sta $FF      ; 85 FF
      " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
      " 2C *  *  " // bit $E060    ; 2C 60 E0
      " A2 16    " // ldx #$16     ; A2 16
      " BD *  *  " // lda $30D9,X  ; BD D9 30
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $30D9,X  ; 3E D9 30
      " 0A       " // asl          ; 0A
      " 90 02    " // bcc [+$02]   ; 90 02
      " 09 80    " // ora #$80     ; 09 80
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $30D9,X  ; 3E D9 30
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $30D9,X  ; 3E D9 30
      " 0A       " // asl          ; 0A
      " 90 02    " // bcc [+$02]   ; 90 02
      " 09 80    " // ora #$80     ; 09 80
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $30D9,X  ; 3E D9 30
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $30D9,X  ; 3E D9 30
      " 0A       " // asl          ; 0A
      " BD *  *  " // lda $30DA,X  ; BD DA 30
      " 90 02    " // bcc [+$02]   ; 90 02
      " 09 80    " // ora #$80     ; 09 80
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $30D9,X  ; 3E D9 30
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $30D9,X  ; 3E D9 30
      " 0A       " // asl          ; 0A
      " 90 02    " // bcc [+$02]   ; 90 02
      " 09 80    " // ora #$80     ; 09 80
      " 0A       " // asl          ; 0A
      " 3E *  *  " // rol $30D9,X  ; 3E D9 30
      " 9E *  *  " // stz $30DA,X  ; 9E DA 30
      " CA       " // dex          ; CA
      " CA       " // dex          ; CA
      " 10 BF    " // bpl [+$BF]   ; 10 BF
      " 60       " // rts          ; 60
      );
  }
  
  // WARNING: be careful -- any definitions involving something past the point
  // of the bios call are at different relative offsets and can't be handled
  // generically. those must go in the if/else above.
  output2bDefineReadFromStream(ifs,
    defMap.at("get8x16FontCharData").intVal - loadAddr + (0x6530 - 0x6513),
    oss, defMap, definePrefix, "specialGlyphsMapping_8x16");
  output2bDefine(oss, defMap, definePrefix,
    "specialGlyphsMapping_8x16_end",
    defMap.at("specialGlyphsMapping_8x16").intVal + (0x69D4 - 0x6959));
  output2bDefine(oss, defMap, definePrefix,
    "specialFontGlyphs_8x16",
    defMap.at("specialGlyphsMapping_8x16").intVal + (0x69D4 - 0x6959));
  output2bDefine(oss, defMap, definePrefix,
    "specialFontGlyphs_8x16_end",
    defMap.at("specialFontGlyphs_8x16").intVal + (0x6FA4 - 0x69D4));
  output2bDefineReadFromStream(ifs,
    defMap.at("get8x16FontCharData").intVal - loadAddr + (0x653F - 0x6513),
    oss, defMap, definePrefix, "multAY");
  output1bDefineReadFromStream(ifs,
    defMap.at("get8x16FontCharData").intVal - loadAddr + (0x6546 - 0x6513),
    oss, defMap, definePrefix, "zp_multAYResultHi");
  
  //===================================
  // printSubmod_window
  //===================================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "pushPrintPosThenResetPosAndBaseToDefault",
    " AD *  *  " // lda $311B    ; AD 1B 31
    " 20 *  *  " // jsr $456D    ; 20 6D 45
    " A5 *     " // lda $73      ; A5 73
    " 20 *  *  " // jsr $456D    ; 20 6D 45
    " A5 *     " // lda $74      ; A5 74
    " 20 *  *  " // jsr $456D    ; 20 6D 45
    " 17 *     " // rmb1 $80     ; 17 80
    " 20 *  *  " // jsr $623A    ; 20 3A 62
    " A9 01    " // lda #$01     ; A9 01
    " 8D *  *  " // sta $311B    ; 8D 1B 31
    " 8D *  *  " // sta $311C    ; 8D 1C 31
    " AD *  *  " // lda $311C    ; AD 1C 31
    " 85 *     " // sta $74      ; 85 74
    " AD *  *  " // lda $311B    ; AD 1B 31
    " 85 *     " // sta $73      ; 85 73
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "resetWindowToBaseXAndY",
    " AD *  *  " // lda $311C    ; AD 1C 31
    " 85 *     " // sta $74      ; 85 74
    " AD *  *  " // lda $311B    ; AD 1B 31
    " 85 *     " // sta $73      ; 85 73
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "resetWindowToBaseX",
    " AD *  *  " // lda $311B    ; AD 1B 31
    " 85 *     " // sta $73      ; 85 73
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "popCurrentWindow",
    " 20 *  *  " // jsr $666A    ; 20 6A 66
    " 20 *  *  " // jsr $4577    ; 20 77 45
    " 85 *     " // sta $74      ; 85 74
    " 20 *  *  " // jsr $4577    ; 20 77 45
    " 85 *     " // sta $73      ; 85 73
    " 20 *  *  " // jsr $4577    ; 20 77 45
    " 8D *  *  " // sta $311B    ; 8D 1B 31
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "windowXyToVramAddr_withYOffset",
    " 18       " // clc          ; 18
    " 65 *     " // adc $78      ; 65 78
    " A8       " // tay          ; A8
    " A6 *     " // ldx $77      ; A6 77
    " 4C *  *  " // jmp $59AF    ; 4C AF 59
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "checkIfCharOfSizeWillFit",
    " 18       " // clc          ; 18
    " 65 *     " // adc $73      ; 65 73
    " 85 *     " // sta $75      ; 85 75
    " A5 *     " // lda $79      ; A5 79
    " 0A       " // asl          ; 0A
    " 3A       " // dec          ; 3A
    " C5 *     " // cmp $75      ; C5 75
    " B0 05    " // bcs [+$05]   ; B0 05
    " 5A       " // phy          ; 5A
    " 20 *  *  " // jsr $66CB    ; 20 CB 66
    " 7A       " // ply          ; 7A
    " 98       " // tya          ; 98
    " 18       " // clc          ; 18
    " 65 *     " // adc $74      ; 65 74
    " 85 *     " // sta $75      ; 85 75
    " A5 *     " // lda $7A      ; A5 7A
    " 0A       " // asl          ; 0A
    " 3A       " // dec          ; 3A
    " C5 *     " // cmp $75      ; C5 75
    " B0 0A    " // bcs [+$0A]   ; B0 0A
    " 20 *  *  " // jsr $6FA4    ; 20 A4 6F
    " A9 FC    " // lda #$FC     ; A9 FC
    " 18       " // clc          ; 18
    " 65 *     " // adc $74      ; 65 74
    " 85 *     " // sta $74      ; 85 74
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "advanceWindowRelXWithAutoLinebreak",
    " 18       " // clc          ; 18
    " 65 *     " // adc $73      ; 65 73
    " 85 *     " // sta $73      ; 85 73
    " A5 *     " // lda $79      ; A5 79
    " 3A       " // dec          ; 3A
    " 0A       " // asl          ; 0A
    " 1A       " // inc          ; 1A
    " C5 *     " // cmp $73      ; C5 73
    " 90 08    " // bcc [+$08]   ; 90 08
    " 60       " // rts          ; 60
    );
    output1bDefineReadFromStream(ifs,
      defMap.at("advanceWindowRelXWithAutoLinebreak").intVal - loadAddr + (0x66BB - 0x66B5),
      oss, defMap, definePrefix, "zp_printWindow_tileW");
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "doNewlineIfLineNotEmpty",
    " A5 *     " // lda $73      ; A5 73
    " CD *  *  " // cmp $311B    ; CD 1B 31
    " F0 23    " // beq [+$23]   ; F0 23
    " 20 *  *  " // jsr $6628    ; 20 28 66
    " A9 02    " // lda #$02     ; A9 02
    " 1F *  04 " // bbr1 $80,$04 ; 1F 80 04
    " 17 *     " // rmb1 $80     ; 17 80
    " A9 04    " // lda #$04     ; A9 04
    " 18       " // clc          ; 18
    " 65 *     " // adc $74      ; 65 74
    " 85 *     " // sta $74      ; 85 74
    " A5 *     " // lda $7A      ; A5 7A
    " 0A       " // asl          ; 0A
    " 3A       " // dec          ; 3A
    " C5 *     " // cmp $74      ; C5 74
    " B0 0A    " // bcs [+$0A]   ; B0 0A
    " 20 *  *  " // jsr $6FA4    ; 20 A4 6F
    " A9 FC    " // lda #$FC     ; A9 FC
    " 18       " // clc          ; 18
    " 65 *     " // adc $74      ; 65 74
    " 85 *     " // sta $74      ; 85 74
    " 60       " // rts          ; 60
    );
    output1bDefineReadFromStream(ifs,
      defMap.at("doNewlineIfLineNotEmpty").intVal - loadAddr + (0x66DD - 0x66C4),
      oss, defMap, definePrefix, "zp_printWindow_tileH");
    output2bDefineReadFromStream(ifs,
      defMap.at("doNewlineIfLineNotEmpty").intVal - loadAddr + (0x66C7 - 0x66C4),
      oss, defMap, definePrefix, "windowTextBaseX");
    output2bDefine(
      oss, defMap, definePrefix, "windowTextBaseY",
      defMap.at("windowTextBaseX").intVal + 1);
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "doNewline",
    " 20 *  *  " // jsr $6628    ; 20 28 66
    " A9 02    " // lda #$02     ; A9 02
    " 1F *  04 " // bbr1 $80,$04 ; 1F 80 04
    " 17 *     " // rmb1 $80     ; 17 80
    " A9 04    " // lda #$04     ; A9 04
    " 18       " // clc          ; 18
    " 65 *     " // adc $74      ; 65 74
    " 85 *     " // sta $74      ; 85 74
    " A5 *     " // lda $7A      ; A5 7A
    " 0A       " // asl          ; 0A
    " 3A       " // dec          ; 3A
    " C5 *     " // cmp $74      ; C5 74
    " B0 0A    " // bcs [+$0A]   ; B0 0A
    " 20 *  *  " // jsr $6FA4    ; 20 A4 6F
    " A9 FC    " // lda #$FC     ; A9 FC
    " 18       " // clc          ; 18
    " 65 *     " // adc $74      ; 65 74
    " 85 *     " // sta $74      ; 85 74
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setCurrentTargetScreenXyFromWindowPos",
    " A5 *     " // lda $77      ; A5 77
    " 0A       " // asl          ; 0A
    " 18       " // clc          ; 18
    " 65 *     " // adc $73      ; 65 73
    " 85 *     " // sta $71      ; 85 71
    " A5 *     " // lda $78      ; A5 78
    " 0A       " // asl          ; 0A
    " 18       " // clc          ; 18
    " 65 *     " // adc $74      ; 65 74
    " 85 *     " // sta $72      ; 85 72
    " 60       " // rts          ; 60
    );
    output1bDefineReadFromStream(ifs,
      defMap.at("setCurrentTargetScreenXyFromWindowPos").intVal - loadAddr + (0x66F0 - 0x66EF),
      oss, defMap, definePrefix, "zp_printWindow_baseTileX");
    output1bDefineReadFromStream(ifs,
      defMap.at("setCurrentTargetScreenXyFromWindowPos").intVal - loadAddr + (0x66F4 - 0x66EF),
      oss, defMap, definePrefix, "zp_windowTextCurrentX");
    output1bDefineReadFromStream(ifs,
      defMap.at("setCurrentTargetScreenXyFromWindowPos").intVal - loadAddr + (0x66FC - 0x66EF),
      oss, defMap, definePrefix, "zp_windowTextCurrentY");
    output1bDefineReadFromStream(ifs,
      defMap.at("setCurrentTargetScreenXyFromWindowPos").intVal - loadAddr + (0x66F8 - 0x66EF),
      oss, defMap, definePrefix, "zp_printWindow_baseTileY");
    output1bDefineReadFromStream(ifs,
      defMap.at("setCurrentTargetScreenXyFromWindowPos").intVal - loadAddr + (0x66F6 - 0x66EF),
      oss, defMap, definePrefix, "zp_currentTargetScreenX");
    output1bDefineReadFromStream(ifs,
      defMap.at("setCurrentTargetScreenXyFromWindowPos").intVal - loadAddr + (0x66FE - 0x66EF),
      oss, defMap, definePrefix, "zp_currentTargetScreenY");
  
  //=====
  // unbackgrounds
  //=====
  
/*  outputUnbackground(oss, bankName, definePrefix,
    "auto_printChar12x16+3",
    "auto_printChar12x16_end");
  outputUnbackground(oss, bankName, definePrefix,
    "auto_printChar12x16_noWindow+3",
    "auto_printChar12x16_noWindow_end");*/
  
  // unbackground the disused 8x16 font and conversion table
  // (we do this here and not in printing.s so the space is available to
  // anything in the module)
  outputUnbackground(oss, bankName, definePrefix,
    "specialGlyphsMapping_8x16",
    "specialGlyphsMapping_8x16_end");
  outputUnbackground(oss, bankName, definePrefix,
    "specialFontGlyphs_8x16",
    "specialFontGlyphs_8x16_end");
  
  outputUnbackground(oss, bankName, definePrefix,
    "specialGlyphsMapping_12x16",
    "specialGlyphsMapping_12x16_end");
  outputUnbackground(oss, bankName, definePrefix,
    "specialFontGlyphs_12x16",
    "specialFontGlyphs_12x16_end");
  
  //===================================
  // done: output generated file
  //===================================
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  std::string outFileName = outPrefix + "printing.inc";
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}

void generateGamelikeRawstringIncludes(std::string basefile,
    std::string moduleName, std::string bankName, std::string definePrefix,
    int loadAddr,
    std::string outPrefix) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  std::ostringstream oss;
  
  outputSymbolDefine(oss, defMap, definePrefix, "rawstringBank",
    std::string("metabank_") + bankName);
  outputStringDefine(oss, defMap, definePrefix, "rawstringBankName",
    bankName);
  // HACK
/*  outputSymbolDefine(oss, defMap, definePrefix, "rawstringMainBank",
    std::string("metabank_") + moduleName + "_main");
  outputStringDefine(oss, defMap, definePrefix, "rawstringMainBankName",
    moduleName + "_main");*/
  
  //===================================
  // 
  //===================================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printRawString",
    " EF *  10 " // bbs6 $82,$10 ; EF 82 10
    " AD *  *  " // lda $2B57    ; AD 57 2B
    " F0 0B    " // beq [+$0B]   ; F0 0B
    " AD *  *  " // lda $2B58    ; AD 58 2B
    " 38       " // sec          ; 38
    " E9 10    " // sbc #$10     ; E9 10
    " 90 15    " // bcc [+$15]   ; 90 15
    " 8D *  *  " // sta $2B58    ; 8D 58 2B
    " 20 *  *  " // jsr $5156    ; 20 56 51
    " C9 00    " // cmp #$00     ; C9 00
    " F0 0B    " // beq [+$0B]   ; F0 0B
    " 20 *  *  " // jsr $6026    ; 20 26 60
    " A6 *     " // ldx $2C      ; A6 2C
    " AD *  *  " // lda $2B5C    ; AD 5C 2B
    " F0 DC    " // beq [+$DC]   ; F0 DC
    " 18       " // clc          ; 18
    " 60       " // rts          ; 60
    );
  output2bDefineReadFromStream(ifs,
    defMap.at("printRawString").intVal - loadAddr + (0x6014 - 0x6000),
    oss, defMap, definePrefix, "fetchTextByte");
  output1bDefineReadFromStream(ifs,
    defMap.at("printRawString").intVal - loadAddr + (0x6001 - 0x6000),
    oss, defMap, definePrefix, "zp_printFlags82");
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printRawChar",
    " C9 20    " // cmp #$20     ; C9 20
    " 90 4F    " // bcc [+$4F]   ; 90 4F
    " C9 60    " // cmp #$60     ; C9 60
    " F0 34    " // beq [+$34]   ; F0 34
    " C9 80    " // cmp #$80     ; C9 80
    " 90 33    " // bcc [+$33]   ; 90 33
    " C9 A0    " // cmp #$A0     ; C9 A0
    " 90 04    " // bcc [+$04]   ; 90 04
    " C9 E0    " // cmp #$E0     ; C9 E0
    " 90 2B    " // bcc [+$2B]   ; 90 2B
    " 85 *     " // sta $F9      ; 85 F9
    " 20 *  *  " // jsr $5156    ; 20 56 51
    " C9 F2    " // cmp #$F2     ; C9 F2
    " 90 0B    " // bcc [+$0B]   ; 90 0B
    " A6 *     " // ldx $F9      ; A6 F9
    " E0 82    " // cpx #$82     ; E0 82
    " D0 05    " // bne [+$05]   ; D0 05
    " 18       " // clc          ; 18
    " 69 A2    " // adc #$A2     ; 69 A2
    " E6 *     " // inc $F9      ; E6 F9
    " 85 *     " // sta $F8      ; 85 F8
    " EE *  *  " // inc $3122    ; EE 22 31
    " AD *  *  " // lda $2B5B    ; AD 5B 2B
    " 29 03    " // and #$03     ; 29 03
    " C9 02    " // cmp #$02     ; C9 02
    " D0 03    " // bne [+$03]   ; D0 03
    " 4C *  *  " // jmp $60EC    ; 4C EC 60
    " 4C *  *  " // jmp $60CA    ; 4C CA 60
    " 4C *  *  " // jmp $619E    ; 4C 9E 61
    " 85 *     " // sta $F9      ; 85 F9
    " A8       " // tay          ; A8
    " 37 *     " // rmb3 $80     ; 37 80
    " AD *  *  " // lda $2B5B    ; AD 5B 2B
    " 0A       " // asl          ; 0A
    " 90 02    " // bcc [+$02]   ; 90 02
    " B7 *     " // smb3 $80     ; B7 80
    " EE *  *  " // inc $3122    ; EE 22 31
    " AA       " // tax          ; AA
    " 7C *  *  " // jmp ($60BF,X) ; 7C BF 60
    " 0A       " // asl          ; 0A
    " AA       " // tax          ; AA
    " 7C *  *  " // jmp ($607E,X) ; 7C 7E 60
    );
  output2bDefine(oss, defMap, definePrefix,
    "printRawChar_handle2bSjis",
    defMap.at("printRawChar").intVal + (0x603A - 0x6026));
  output2bDefine(oss, defMap, definePrefix,
    "printRawChar_handle60",
    defMap.at("printRawChar").intVal + (0x6062 - 0x6026));
  output2bDefine(oss, defMap, definePrefix,
    "printRawChar_handleAscii",
    defMap.at("printRawChar").intVal + (0x6065 - 0x6026));
  output2bDefine(oss, defMap, definePrefix,
    "printRawChar_handleOp",
    defMap.at("printRawChar").intVal + (0x6079 - 0x6026));
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "handleRawstringOp_1A",
    " AC *  *  " // ldy $2B7F    ; AC 7F 2B
    " EE *  *  " // inc $2B7F    ; EE 7F 2B
    " B9 *  *  " // lda $EDDE,Y  ; B9 DE ED
    " 85 *     " // sta $7E      ; 85 7E
    " B9 *  *  " // lda $EDE4,Y  ; B9 E4 ED
    " 85 *     " // sta $7F      ; 85 7F
    " 20 *  *  " // jsr $5122    ; 20 22 51
    " A5 *     " // lda $7E      ; A5 7E
    " 85 *     " // sta $7C      ; 85 7C
    " A5 *     " // lda $7F      ; A5 7F
    " 85 *     " // sta $7D      ; 85 7D
    " 60       " // rts          ; 60
    );
  output1bDefineReadFromStream(ifs,
    defMap.at("handleRawstringOp_1A").intVal - loadAddr + (0x623B - 0x6225),
    oss, defMap, definePrefix, "zp_textPtr");
  output2bDefineReadFromStream(ifs,
    defMap.at("printRawChar_handleAscii").intVal - loadAddr + (0x6077 - 0x6065),
    oss, defMap, definePrefix, "printRawChar_printModeJumpTable");
  output2bDefineReadFromStream(ifs,
    defMap.at("printRawChar_printModeJumpTable").intVal - loadAddr + (0x60BF - 0x60BF),
    oss, defMap, definePrefix, "printRawChar_handle12x16");
  output2bDefineReadFromStream(ifs,
    defMap.at("printRawChar_printModeJumpTable").intVal - loadAddr + (0x60C1 - 0x60BF),
    oss, defMap, definePrefix, "printRawChar_handle8x8");
  output2bDefineReadFromStream(ifs,
    defMap.at("printRawChar_printModeJumpTable").intVal - loadAddr + (0x60C3 - 0x60BF),
    oss, defMap, definePrefix, "printRawChar_handle8x16");
  output2bDefineReadFromStream(ifs,
    defMap.at("printRawChar_printModeJumpTable").intVal - loadAddr + (0x60C5 - 0x60BF),
    oss, defMap, definePrefix, "printRawChar_handleDummy");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printLiteral_12x16_1b",
    " 20 *  *  " // jsr $62E4    ; 20 E4 62
    " BF *  07 " // bbs3 $84,$07 ; BF 84 07
    " 20 *  *  " // jsr $4869    ; 20 69 48
    " 2C *  *  " // bit $6000    ; 2C 00 60
    " 60       " // rts          ; 60
    " 20 *  *  " // jsr $4869    ; 20 69 48
    " 2C *  *  " // bit $6014    ; 2C 14 60
    " 60       " // rts          ; 60
    );
  output2bDefine(oss, defMap, definePrefix,
    "printLiteral_8x8",
    defMap.at("printLiteral_12x16_1b").intVal + (0x60DB - 0x60C7));
  output2bDefine(oss, defMap, definePrefix,
    "printLiteral_8x8_end",
    defMap.at("printLiteral_12x16_1b").intVal + (0x60EC - 0x60C7));
  output2bDefine(oss, defMap, definePrefix,
    "printLiteral_8x16",
    defMap.at("printLiteral_12x16_1b").intVal + (0x60EC - 0x60C7));
  output2bDefine(oss, defMap, definePrefix,
    "printLiteral_8x16_end",
    defMap.at("printLiteral_12x16_1b").intVal + (0x60FD - 0x60C7));
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "raw1bCodepointTo2b",
    " A5 *     " // lda $F9      ; A5 F9
    " C9 20    " // cmp #$20     ; C9 20
    " 90 0C    " // bcc [+$0C]   ; 90 0C
    " C9 80    " // cmp #$80     ; C9 80
    " 90 2B    " // bcc [+$2B]   ; 90 2B
    " C9 A0    " // cmp #$A0     ; C9 A0
    " 90 04    " // bcc [+$04]   ; 90 04
    " C9 E0    " // cmp #$E0     ; C9 E0
    " 90 02    " // bcc [+$02]   ; 90 02
    " 38       " // sec          ; 38
    " 60       " // rts          ; 60
    " 69 60    " // adc #$60     ; 69 60
    " 0A       " // asl          ; 0A
    " A8       " // tay          ; A8
    " BE *  *  " // ldx $6326,Y  ; BE 26 63
    " B9 *  *  " // lda $6327,Y  ; B9 27 63
    " E0 82    " // cpx #$82     ; E0 82
    " D0 0E    " // bne [+$0E]   ; D0 0E
    " C9 9F    " // cmp #$9F     ; C9 9F
    " 90 0A    " // bcc [+$0A]   ; 90 0A
    " 3F *  07 " // bbr3 $80,$07 ; 3F 80 07
    " C9 DE    " // cmp #$DE     ; C9 DE
    " 69 A1    " // adc #$A1     ; 69 A1
    " E8       " // inx          ; E8
    " 80 00    " // bra [+$00]   ; 80 00
    " 86 *     " // stx $F9      ; 86 F9
    " 85 *     " // sta $F8      ; 85 F8
    " 60       " // rts          ; 60
    " 69 E0    " // adc #$E0     ; 69 E0
    " 0A       " // asl          ; 0A
    " A8       " // tay          ; A8
    " BE *  *  " // ldx $63A6,Y  ; BE A6 63
    " B9 *  *  " // lda $63A7,Y  ; B9 A7 63
    " 4C *  *  " // jmp $6302    ; 4C 02 63
    );
  output2bDefine(oss, defMap, definePrefix,
    "raw1bCodepointTo2b_conversionTables",
    defMap.at("raw1bCodepointTo2b").intVal + (0x6326 - 0x62E4));
  output2bDefine(oss, defMap, definePrefix,
    "raw1bCodepointTo2b_conversionTables_end",
    defMap.at("raw1bCodepointTo2b").intVal + (0x6466 - 0x62E4));
  
  //===================================
  // scripting
  //===================================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_setPrintMode",
    " AD *  *  " // lda $2B5B    ; AD 5B 2B
    " 8D *  *  " // sta $6122    ; 8D 22 61
    " 8A       " // txa          ; 8A
    " 29 06    " // and #$06     ; 29 06
    " 0E *  *  " // asl $2B5B    ; 0E 5B 2B
    " 6A       " // ror          ; 6A
    " 8D *  *  " // sta $2B5B    ; 8D 5B 2B
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_numN",
    " A9 06    " // lda #$06     ; A9 06
    " 8D *  *  " // sta $61EC    ; 8D EC 61
    " 20 *  *  " // jsr $5156    ; 20 56 51
    " 3A       " // dec          ; 3A
    " A8       " // tay          ; A8
    " 80 12    " // bra [+$12]   ; 80 12
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_num8x8",
    " A9 05    " // lda #$05     ; A9 05
    " 8D *  *  " // sta $61EC    ; 8D EC 61
    " 80 05    " // bra [+$05]   ; 80 05
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_num",
    " A9 06    " // lda #$06     ; A9 06
    " 8D *  *  " // sta $61EC    ; 8D EC 61
    " AC *  *  " // ldy $2B80    ; AC 80 2B
    " EE *  *  " // inc $2B80    ; EE 80 2B
    " 44 07    " // bsr [+$07]   ; 44 07
    " A9 06    " // lda #$06     ; A9 06
    " 8D *  *  " // sta $E78E    ; 8D 8E E7
    " 80 43    " // bra [+$43]   ; 80 43
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_strN",
    " 20 *  *  " // jsr $5156    ; 20 56 51
    " 3A       " // dec          ; 3A
    " A8       " // tay          ; A8
    " 80 06    " // bra [+$06]   ; 80 06
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_str",
    " AC *  *  " // ldy $2B7F    ; AC 7F 2B
    " EE *  *  " // inc $2B7F    ; EE 7F 2B
    " B9 *  *  " // lda $EDDE,Y  ; B9 DE ED
    " 85 *     " // sta $7E      ; 85 7E
    " B9 *  *  " // lda $EDE4,Y  ; B9 E4 ED
    " 85 *     " // sta $7F      ; 85 7F
    " 20 *  *  " // jsr $5122    ; 20 22 51
    " A5 *     " // lda $7E      ; A5 7E
    " 85 *     " // sta $7C      ; 85 7C
    " A5 *     " // lda $7F      ; A5 7F
    " 85 *     " // sta $7D      ; 85 7D
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_name",
    " 20 *  *  " // jsr $5156    ; 20 56 51
    " 48       " // pha          ; 48
    " 20 *  *  " // jsr $5122    ; 20 22 51
    " A9 *     " // lda #$8E     ; A9 8E
    " 85 *     " // sta $7E      ; 85 7E
    " A9 *     " // lda #$E7     ; A9 E7
    " 85 *     " // sta $7F      ; 85 7F
    " 68       " // pla          ; 68
    " 29 7F    " // and #$7F     ; 29 7F
    " 44 09    " // bsr [+$09]   ; 44 09
    " A9 *     " // lda #$8E     ; A9 8E
    " 85 *     " // sta $7C      ; 85 7C
    " A9 *     " // lda #$E7     ; A9 E7
    " 85 *     " // sta $7D      ; 85 7D
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_wait",
    " 7F *  03 " // bbr7 $81,$03 ; 7F 81 03
    " 8F *  03 " // bbs0 $88,$03 ; 8F 88 03
    " EE *  *  " // inc $2B5C    ; EE 5C 2B
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_speed",
    " 20 *  *  " // jsr $5156    ; 20 56 51
    " 7F *  03 " // bbr7 $81,$03 ; 7F 81 03
    " 0F *  03 " // bbr0 $88,$03 ; 0F 88 03
    " 8D *  *  " // sta $2B57    ; 8D 57 2B
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "textPrintOp_delay",
    " 20 *  *  " // jsr $5156    ; 20 56 51
    " 7F *  03 " // bbr7 $81,$03 ; 7F 81 03
    " 0F *  08 " // bbr0 $88,$08 ; 0F 88 08
    " A6 *     " // ldx $2C      ; A6 2C
    " 9D *  *  " // sta $2706,X  ; 9D 06 27
    " 68       " // pla          ; 68
    " 68       " // pla          ; 68
    " 18       " // clc          ; 18
    " 60       " // rts          ; 60
    );

  
  output2bDefineReadFromStream(ifs,
    defMap.at("textPrintOp_setPrintMode").intVal - loadAddr + (0x6111 - 0x6110),
    oss, defMap, definePrefix, "printMode");
  output2bDefineReadFromStream(ifs,
    defMap.at("textPrintOp_num").intVal - loadAddr + (0x61E4 - 0x61DE),
    oss, defMap, definePrefix, "currentNumberQueuePos");
  output2bDefineReadFromStream(ifs,
    defMap.at("textPrintOp_num").intVal - loadAddr + (0x61EE - 0x61DE),
    oss, defMap, definePrefix, "substringPrintBuf");
  output2bDefineReadFromStream(ifs,
    defMap.at("textPrintOp_str").intVal - loadAddr + (0x6226 - 0x6225),
    oss, defMap, definePrefix, "currentStringQueuePos");
  output2bDefineReadFromStream(ifs,
    defMap.at("textPrintOp_wait").intVal - loadAddr + (0x617F - 0x6178),
    oss, defMap, definePrefix, "textStopFlag");
  output2bDefineReadFromStream(ifs,
    defMap.at("textPrintOp_speed").intVal - loadAddr + (0x6163 - 0x6159),
    oss, defMap, definePrefix, "currentlyPrintingTextSpeed");
  output2bDefineReadFromStream(ifs,
    defMap.at("textPrintOp_delay").intVal - loadAddr + (0x6172 - 0x6166),
    oss, defMap, definePrefix, "threadExecDelayArray");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "rawstringOpHandler",
    " 0A       " // asl          ; 0A
    " AA       " // tax          ; AA
    " 7C *  *  " // jmp ($607E,X) ; 7C 7E 60
    );
  output2bDefineReadFromStream(ifs,
    defMap.at("rawstringOpHandler").intVal - loadAddr + (0x607C - 0x6079),
    oss, defMap, definePrefix, "rawstringOpHandlerTable");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "rawstring12x12PrintHandler",
    " 20 *  *  " // jsr $62E4    ; 20 E4 62
    " BF *  07 " // bbs3 $84,$07 ; BF 84 07
    " 20 *  *  " // jsr $4869    ; 20 69 48
    " 2C *  *  " // bit $6000    ; 2C 00 60
    " 60       " // rts          ; 60
    " 20 *  *  " // jsr $4869    ; 20 69 48
    " 2C *  *  " // bit $6014    ; 2C 14 60
    " 60       " // rts          ; 60
    );
  output1bDefineReadFromStream(ifs,
    defMap.at("rawstring12x12PrintHandler").intVal - loadAddr + (0x60CB - 0x60C7),
    oss, defMap, definePrefix, "zp_printFlags84");
  
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "rawstringOp02Handler",
    " 20 *  *  " // jsr $5156    ; 20 56 51
    " 89 40    " // bit #$40     ; 89 40
    " D0 02    " // bne [+$02]   ; D0 02
    " 29 7F    " // and #$7F     ; 29 7F
    " BF *  03 " // bbs3 $84,$03 ; BF 84 03
    " 85 *     " // sta $73      ; 85 73
    " 60       " // rts          ; 60
    " 85 *     " // sta $71      ; 85 71
    " 60       " // rts          ; 60
    );
  output1bDefineReadFromStream(ifs,
    defMap.at("rawstringOp02Handler").intVal - loadAddr + (0x613F - 0x6135),
    oss, defMap, definePrefix, "printFlags84");*/
  
  //=====
  // unbackgrounds
  //=====
  
  // raw1bCodepointTo2b and associated conversion tables
  outputUnbackground(oss, bankName, definePrefix,
    "raw1bCodepointTo2b",
    "raw1bCodepointTo2b_end");
  outputUnbackground(oss, bankName, definePrefix,
    "raw1bCodepointTo2b_conversionTables",
    "raw1bCodepointTo2b_conversionTables_end");
  
  //===================================
  // done: output generated file
  //===================================
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  std::string outFileName = outPrefix + "rawstring.inc";
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}

void generateGamelikeRawstringMainIncludes(std::string basefile,
    std::string moduleName, std::string bankName, std::string definePrefix,
    int loadAddr,
    std::string outPrefix) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  std::ostringstream oss;
  
  outputSymbolDefine(oss, defMap, definePrefix, "rawstringMainBank",
    std::string("metabank_") + bankName);
  outputStringDefine(oss, defMap, definePrefix, "rawstringMainBankName",
    bankName);
  
  //===================================
  // 
  //===================================

  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "pushToPrintingStack",
    " DA       " // phx          ; DA
    " A6 *     " // ldx $8C      ; A6 8C
    " E6 *     " // inc $8C      ; E6 8C
    " 9D *  *  " // sta $EB94,X  ; 9D 94 EB
    " FA       " // plx          ; FA
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "popFromPrintingStack",
    " DA       " // phx          ; DA
    " A6 *     " // ldx $8C      ; A6 8C
    " CA       " // dex          ; CA
    " BD *  *  " // lda $EB94,X  ; BD 94 EB
    " C6 *     " // dec $8C      ; C6 8C
    " FA       " // plx          ; FA
    " 60       " // rts          ; 60
    );
  output1bDefineReadFromStream(ifs,
    defMap.at("pushToPrintingStack").intVal - loadAddr + (0x456F - 0x456D),
    oss, defMap, definePrefix, "zp_printingStackPos");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "pushCurrentTextState",
    " A5 *     " // lda $7D      ; A5 7D
    " 20 *  *  " // jsr $456D    ; 20 6D 45
    " A5 *     " // lda $7C      ; A5 7C
    " 20 *  *  " // jsr $456D    ; 20 6D 45
    " AD *  *  " // lda $2B5B    ; AD 5B 2B
    " 20 *  *  " // jsr $456D    ; 20 6D 45
    " AD *  *  " // lda $2B57    ; AD 57 2B
    " 20 *  *  " // jsr $456D    ; 20 6D 45
    " EE *  *  " // inc $2B56    ; EE 56 2B
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "popPrevTextState",
    " 20 *  *  " // jsr $4577    ; 20 77 45
    " 8D *  *  " // sta $2B57    ; 8D 57 2B
    " 20 *  *  " // jsr $4577    ; 20 77 45
    " 8D *  *  " // sta $2B5B    ; 8D 5B 2B
    " 20 *  *  " // jsr $4577    ; 20 77 45
    " 85 *     " // sta $7C      ; 85 7C
    " 20 *  *  " // jsr $4577    ; 20 77 45
    " 85 *     " // sta $7D      ; 85 7D
    " CE *  *  " // dec $2B56    ; CE 56 2B
    " 60       " // rts          ; 60
    );
  output2bDefineReadFromStream(ifs,
    defMap.at("pushCurrentTextState").intVal - loadAddr + (0x5139 - 0x5122),
    oss, defMap, definePrefix, "numPushedTextStates");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "outputLeadingDigitsAsSpace",
    " A9 20    " // lda #$20     ; A9 20
    " 8D *  *  " // sta $51E7    ; 8D E7 51
    " C2       " // cly          ; C2
    " C8       " // iny          ; C8
    " B1 *     " // lda ($7E),Y  ; B1 7E
    " C9 30    " // cmp #$30     ; C9 30
    " 90 EE    " // bcc [+$EE]   ; 90 EE
    " C9 3A    " // cmp #$3A     ; C9 3A
    " B0 EA    " // bcs [+$EA]   ; B0 EA
    " 88       " // dey          ; 88
    " B1 *     " // lda ($7E),Y  ; B1 7E
    " C9 30    " // cmp #$30     ; C9 30
    " D0 E3    " // bne [+$E3]   ; D0 E3
    " A9 20    " // lda #$20     ; A9 20
    " 91 *     " // sta ($7E),Y  ; 91 7E
    " C8       " // iny          ; C8
    " 80 E7    " // bra [+$E7]   ; 80 E7
    " E6 *     " // inc $7E      ; E6 7E
    " D0 02    " // bne [+$02]   ; D0 02
    " E6 *     " // inc $7F      ; E6 7F
    " B2 *     " // lda $7E,X    ; B2 7E
    " D0 F6    " // bne [+$F6]   ; D0 F6
    " 60       " // rts          ; 60
    );
  
  //===================================
  // done: output generated file
  //===================================
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  std::string outFileName = outPrefix + "rawstring_main.inc";
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}

void generateSceneMainIncludes(std::string basefile,
    std::string moduleName, std::string bankName, std::string definePrefix,
    int loadAddr,
    std::string outPrefix) {
  std::cerr << "target: " << basefile << std::endl;
  
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  std::ostringstream oss;
  
  outputSymbolDefine(oss, defMap, definePrefix, "sceneMainBank",
    std::string("metabank_") + bankName);
  outputStringDefine(oss, defMap, definePrefix, "sceneMainBankName",
    bankName);
  
  //===================================
  // 
  //===================================

/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "pushToPrintingStack",
    " DA       " // phx          ; DA
    " A6 *     " // ldx $8C      ; A6 8C
    " E6 *     " // inc $8C      ; E6 8C
    " 9D *  *  " // sta $EB94,X  ; 9D 94 EB
    " FA       " // plx          ; FA
    " 60       " // rts          ; 60
    );
  output1bDefineReadFromStream(ifs,
    defMap.at("pushToPrintingStack").intVal - loadAddr + (0x456F - 0x456D),
    oss, defMap, definePrefix, "zp_printingStackPos");*/
  
  ifs.seek(ifs.size() - 1);
  while ((ifs.tell() > 0) && ((int)(unsigned char)ifs.get() == 0xFF))
    ifs.seekoff(-2);
  int endAreaStart = ifs.tell();
  int endAreaSize = ifs.size() - endAreaStart;
  if (endAreaSize >= 2) {
    endAreaStart += 2;
    endAreaSize -= 2;
  }
  
//  std::cerr << std::hex << endAreaStart << " " << endAreaSize << std::endl;
  
  if (endAreaSize > 0) {
    output2bDefine(oss, defMap, definePrefix,
      "main_endAreaStart", loadAddr + endAreaStart);
    output2bDefine(oss, defMap, definePrefix,
      "main_endAreaSize", endAreaSize);
  }

  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "sceneMainLoop",
    " A9 00    " // lda #$00     ; A9 00
    " D0 03    " // bne [+$03]   ; D0 03
    " 20 *  *  " // jsr $43DB    ; 20 DB 43
    " 20 *  *  " // jsr $4190    ; 20 90 41
    " 20 *  *  " // jsr $4E5D    ; 20 5D 4E
    " A9 00    " // lda #$00     ; A9 00
    " D0 06    " // bne [+$06]   ; D0 06
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E09F    ; 2C 9F E0
    " 20 *  *  " // jsr $5044    ; 20 44 50
    " 20 *  *  " // jsr $4155    ; 20 55 41
    " AD *  *  " // lda $FFD0    ; AD D0 FF
    " 89 80    " // bit #$80     ; 89 80
    " D0 18    " // bne [+$18]   ; D0 18
    " 89 42    " // bit #$42     ; 89 42
    " F0 07    " // beq [+$07]   ; F0 07
    " AD *  *  " // lda $2228    ; AD 28 22
    " 89 08    " // bit #$08     ; 89 08
    " D0 1D    " // bne [+$1D]   ; D0 1D
    " 93 04 *  *  " // tst #$04,$FFD0 ; 93 04 D0 FF
    " F0 07    " // beq [+$07]   ; F0 07
    " AD *  *  " // lda $2228    ; AD 28 22
    " 29 01    " // and #$01     ; 29 01
    " D0 DE    " // bne [+$DE]   ; D0 DE
    " 20 *  *  " // jsr $4E80    ; 20 80 4E
    " AD *  *  " // lda $E66D    ; AD 6D E6
    " C9 04    " // cmp #$04     ; C9 04
    " D0 BA    " // bne [+$BA]   ; D0 BA
    " AD *  *  " // lda $E671    ; AD 71 E6
    " 44 1C    " // bsr [+$1C]   ; 44 1C
    " 60       " // rts          ; 60
    );
  output2bDefineReadFromStream(ifs,
    defMap.at("sceneMainLoop").intVal - loadAddr + (0x4069 - 0x4061),
    oss, defMap, definePrefix, "updateObjSlots");
  output2bDefineReadFromStream(ifs,
    defMap.at("sceneMainLoop").intVal - loadAddr + (0x4066 - 0x4061),
    oss, defMap, definePrefix, "clearSat");

  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "irqHandler",
    " 48       " // pha          ; 48
    " DA       " // phx          ; DA
    " 5A       " // phy          ; 5A
    " AD *  *  " // lda $0000    ; AD 00 00
    " 85 *     " // sta $F6      ; 85 F6
    " DF *  03 " // bbs5 $F6,$03 ; DF F6 03
    " 4C *  *  " // jmp $458C    ; 4C 8C 45
    " 03 07    " // st0 #$07     ; 03 07
    " AD *  *  " // lda $220C    ; AD 0C 22
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " AD *  *  " // lda $220D    ; AD 0D 22
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " 03 08    " // st0 #$08     ; 03 08
    " AD *  *  " // lda $2210    ; AD 10 22
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " AD *  *  " // lda $2211    ; AD 11 22
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " 20 *  *  " // jsr $E0E4    ; 20 E4 E0
    " 20 *  *  " // jsr $4590    ; 20 90 45
    " 20 *  *  " // jsr $E063    ; 20 63 E0
    " 20 *  *  " // jsr $414B    ; 20 4B 41
    " EE *  *  " // inc $2241    ; EE 41 22
    " EE *  *  " // inc $2249    ; EE 49 22
    " 03 05    " // st0 #$05     ; 03 05
    " A5 *     " // lda $F3      ; A5 F3
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " A5 *     " // lda $F4      ; A5 F4
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " A5 *     " // lda $F7      ; A5 F7
    " 8D *  *  " // sta $0000    ; 8D 00 00
    " 7A       " // ply          ; 7A
    " FA       " // plx          ; FA
    " 68       " // pla          ; 68
    " 40       " // rti          ; 40
    );
  output2bDefine(oss, defMap, definePrefix,
    "lineInterruptHandlerPtr",
    defMap.at("irqHandler").intVal + (0x40FE - 0x40F2));
  output2bDefineReadFromStream(ifs,
    defMap.at("irqHandler").intVal - loadAddr + (0x40FE - 0x40F2),
    oss, defMap, definePrefix, "lineInterruptHandler");
  output2bDefineReadFromStream(ifs,
    defMap.at("irqHandler").intVal - loadAddr + (0x4120 - 0x40F2),
    oss, defMap, definePrefix, "setUpLineInterruptsForFrame");
//  output2bDefineReadFromStream(ifs,
//    defMap.at("lineInterruptHandler").intVal - loadAddr + (0x459E - 0x458C),
//    oss, defMap, definePrefix, "rollingLineIntHandler");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "rollingLineIntHandler",
    " A9 1A    " // lda #$1A     ; A9 1A
    " 48       " // pha          ; 48
    " 68       " // pla          ; 68
    " 3A       " // dec          ; 3A
    " D0 FB    " // bne [+$FB]   ; D0 FB
    " A5 *     " // lda $8F      ; A5 8F
    " 85 *     " // sta $90      ; 85 90
    " 0A       " // asl          ; 0A
    " 18       " // clc          ; 18
    " 65 *     " // adc $90      ; 65 90
    " AA       " // tax          ; AA
    " BD *  *  " // lda $2CDD,X  ; BD DD 2C
    " BC *  *  " // ldy $2CDE,X  ; BC DE 2C
    " 9C *  *  " // stz $0402    ; 9C 02 04
    " 9C *  *  " // stz $0403    ; 9C 03 04
    " 8D *  *  " // sta $0404    ; 8D 04 04
    " 8C *  *  " // sty $0405    ; 8C 05 04
    " BD *  *  " // lda $2CDF,X  ; BD DF 2C
    " C9 FF    " // cmp #$FF     ; C9 FF
    // branch distance differs per module
    " F0 * " // beq [+$CC]   ; F0 CC
    " A8       " // tay          ; A8
    // branch distance differs per module
    " 80 * " // bra [+$1A]   ; 80 1A
    , true);
  if (defMap.find("rollingLineIntHandler") != defMap.end()) {
    output1bDefine(oss, defMap, definePrefix,
      "hasStdRollingLineIntHandler",
      1);
    
//    output2bDefine(oss, defMap, definePrefix,
//      "lineIntHandler",
//      defMap.at("rollingLineIntHandler").intVal
//        + 0);
    
    int rollingLineIntHandler_base = defMap.at("rollingLineIntHandler").intVal
      - loadAddr;
    
    ifs.seek(rollingLineIntHandler_base + (0x45D5 - 0x45AD));
    {
      int branchDist = ifs.reads8();
      output2bDefine(oss, defMap, definePrefix,
        "rollingLineIntHandler_terminatorBranchTarget",
        loadAddr + ifs.tell() + branchDist);
    }
    
    ifs.seek(rollingLineIntHandler_base + (0x45D8 - 0x45AD));
    {
      int branchDist = ifs.reads8();
      output2bDefine(oss, defMap, definePrefix,
        "rollingLineIntHandler_stdBranchTarget",
        loadAddr + ifs.tell() + branchDist);
    }
  }
  
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "wavyLineIntHandler",
    " 03 08    " // st0 #$08     ; 03 08
    " B9 *  *  " // lda $2CDD,Y  ; B9 DD 2C
    " C9 00    " // cmp #$00     ; C9 00
    " D0 02    " // bne [+$02]   ; D0 02
    " A9 FF    " // lda #$FF     ; A9 FF
    " 18       " // clc          ; 18
    " 6D *  *  " // adc $2210    ; 6D 10 22
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " 62       " // cla          ; 62
    " 6D *  *  " // adc $2211    ; 6D 11 22
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " C8       " // iny          ; C8
    " 84 *     " // sty $8E      ; 84 8E
    " 03 06    " // st0 #$06     ; 03 06
    " 98       " // tya          ; 98
    " 18       " // clc          ; 18
    " 69 40    " // adc #$40     ; 69 40
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " 62       " // cla          ; 62
    " 69 00    " // adc #$00     ; 69 00
    " 8D *  *  " // sta $0003    ; 8D 03 00
    // branch distance differs per module
    " 80 * " // bra [+$9C]   ; 80 9C
    , true);
  if (defMap.find("wavyLineIntHandler") != defMap.end()) {
    output1bDefine(oss, defMap, definePrefix,
      "hasStdWavyLineIntHandler",
      1);
    
    int wavyLineIntHandler_base = defMap.at("wavyLineIntHandler").intVal
      - loadAddr;
    
    ifs.seek(wavyLineIntHandler_base + (0x4605 - 0x45D9));
    {
      int branchDist = ifs.reads8();
      output2bDefine(oss, defMap, definePrefix,
        "wavyLineIntHandler_terminatorBranchTarget",
        loadAddr + ifs.tell() + branchDist);
    }
  }*/
    
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "writeVramPatternData",
    " A6 *     " // ldx $27      ; A6 27
    " BD *  *  " // lda $2816,X  ; BD 16 28
    " D0 17    " // bne [+$17]   ; D0 17
    " 20 *  *  " // jsr $47A6    ; 20 A6 47
    " 20 *  *  " // jsr $46DA    ; 20 DA 46
    " A5 *     " // lda $10      ; A5 10
    " D0 02    " // bne [+$02]   ; D0 02
    " C6 *     " // dec $11      ; C6 11
    " C6 *     " // dec $10      ; C6 10
    " A5 *     " // lda $11      ; A5 11
    " 05 *     " // ora $10      ; 05 10
    " D0 EC    " // bne [+$EC]   ; D0 EC
    " 4C *  *  " // jmp $46D4    ; 4C D4 46
    " 20 *  *  " // jsr $47A6    ; 20 A6 47
    " 20 *  *  " // jsr $473D    ; 20 3D 47
    " A5 *     " // lda $10      ; A5 10
    " D0 02    " // bne [+$02]   ; D0 02
    " C6 *     " // dec $11      ; C6 11
    " C6 *     " // dec $10      ; C6 10
    " A5 *     " // lda $11      ; A5 11
    " 05 *     " // ora $10      ; 05 10
    " D0 EC    " // bne [+$EC]   ; D0 EC
    " 4C *  *  " // jmp $46D4    ; 4C D4 46
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "tilemap_vramWrite1",
    " DA       " // phx          ; DA
    " 20 *  *  " // jsr $441F    ; 20 1F 44
    " 86 *     " // stx $12      ; 86 12
    " 85 *     " // sta $13      ; 85 13
    " A5 *     " // lda $30      ; A5 30
    " FA       " // plx          ; FA
    " 20 *  *  " // jsr $442A    ; 20 2A 44
    " 20 *  *  " // jsr $432B    ; 20 2B 43
    " 20 *  *  " // jsr $4341    ; 20 41 43
    " 18       " // clc          ; 18
    " 65 *     " // adc $12      ; 65 12
    " 85 *     " // sta $12      ; 85 12
    " 08       " // php          ; 08
    " 20 *  *  " // jsr $4341    ; 20 41 43
    " 28       " // plp          ; 28
    " 65 *     " // adc $13      ; 65 13
    " 85 *     " // sta $13      ; 85 13
    " 20 *  *  " // jsr $4915    ; 20 15 49
    " A5 *     " // lda $00      ; A5 00
    " 85 *     " // sta $14      ; 85 14
    " A5 *     " // lda $01      ; A5 01
    " 85 *     " // sta $15      ; 85 15
    " A6 *     " // ldx $11      ; A6 11
    " A5 *     " // lda $10      ; A5 10
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " A5 *     " // lda $12      ; A5 12
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " A5 *     " // lda $13      ; A5 13
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " C6 *     " // dec $15      ; C6 15
    " 80 0A    " // bra [+$0A]   ; 80 0A
    " A6 *     " // ldx $11      ; A6 11
    " A5 *     " // lda $10      ; A5 10
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " 20 *  *  " // jsr $4341    ; 20 41 43
    " 18       " // clc          ; 18
    " 65 *     " // adc $12      ; 65 12
    " 85 *     " // sta $12      ; 85 12
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " 08       " // php          ; 08
    " 20 *  *  " // jsr $4341    ; 20 41 43
    " 28       " // plp          ; 28
    " 65 *     " // adc $13      ; 65 13
    " 85 *     " // sta $13      ; 85 13
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " C6 *     " // dec $15      ; C6 15
    " D0 E2    " // bne [+$E2]   ; D0 E2
    " A9 40    " // lda #$40     ; A9 40
    " 18       " // clc          ; 18
    " 65 *     " // adc $10      ; 65 10
    " 85 *     " // sta $10      ; 85 10
    " 62       " // cla          ; 62
    " 65 *     " // adc $11      ; 65 11
    " 85 *     " // sta $11      ; 85 11
    " A5 *     " // lda $01      ; A5 01
    " 85 *     " // sta $15      ; 85 15
    " C6 *     " // dec $14      ; C6 14
    " D0 C4    " // bne [+$C4]   ; D0 C4
    " 60       " // rts          ; 60
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "tilemap_vramWrite2",
    " DA       " // phx          ; DA
    " 20 *  *  " // jsr $441F    ; 20 1F 44
    " 86 *     " // stx $12      ; 86 12
    " 85 *     " // sta $13      ; 85 13
    " FA       " // plx          ; FA
    " 20 *  *  " // jsr $444E    ; 20 4E 44
    " 20 *  *  " // jsr $44F9    ; 20 F9 44
    " 20 *  *  " // jsr $450F    ; 20 0F 45
    " 18       " // clc          ; 18
    " 65 *     " // adc $12      ; 65 12
    " 85 *     " // sta $12      ; 85 12
    " 08       " // php          ; 08
    " 20 *  *  " // jsr $450F    ; 20 0F 45
    " 28       " // plp          ; 28
    " 65 *     " // adc $13      ; 65 13
    " 85 *     " // sta $13      ; 85 13
    " 20 *  *  " // jsr $49A0    ; 20 A0 49
    " A5 *     " // lda $00      ; A5 00
    " 85 *     " // sta $14      ; 85 14
    " A5 *     " // lda $01      ; A5 01
    " 85 *     " // sta $15      ; 85 15
    " A6 *     " // ldx $11      ; A6 11
    " A5 *     " // lda $10      ; A5 10
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " A5 *     " // lda $12      ; A5 12
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " A5 *     " // lda $13      ; A5 13
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " C6 *     " // dec $15      ; C6 15
    " 80 0A    " // bra [+$0A]   ; 80 0A
    " A6 *     " // ldx $11      ; A6 11
    " A5 *     " // lda $10      ; A5 10
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " 20 *  *  " // jsr $450F    ; 20 0F 45
    " 18       " // clc          ; 18
    " 65 *     " // adc $12      ; 65 12
    " 85 *     " // sta $12      ; 85 12
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " 08       " // php          ; 08
    " 20 *  *  " // jsr $450F    ; 20 0F 45
    " 28       " // plp          ; 28
    " 65 *     " // adc $13      ; 65 13
    " 85 *     " // sta $13      ; 85 13
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " C6 *     " // dec $15      ; C6 15
    " D0 E2    " // bne [+$E2]   ; D0 E2
    " A9 40    " // lda #$40     ; A9 40
    " 18       " // clc          ; 18
    " 65 *     " // adc $10      ; 65 10
    " 85 *     " // sta $10      ; 85 10
    " 62       " // cla          ; 62
    " 65 *     " // adc $11      ; 65 11
    " 85 *     " // sta $11      ; 85 11
    " A5 *     " // lda $01      ; A5 01
    " 85 *     " // sta $15      ; 85 15
    " C6 *     " // dec $14      ; C6 14
    " D0 C4    " // bne [+$C4]   ; D0 C4
    " 60       " // rts          ; 60
    );
  output2bDefineReadFromStream(ifs,
    defMap.at("tilemap_vramWrite2").intVal - loadAddr + (0x48E3 - 0x4892),
    oss, defMap, definePrefix, "tilemap_vramWrite2_getNextByteRoutine");
  
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "enableLineInterrupts",
    " E7 2E    " // smb6 $2E     ; E7 2E
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "disableLineInterrupts",
    " 67 2E    " // rmb6 $2E     ; 67 2E
    " 60       " // rts          ; 60
    );*/
  
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setUpLineInterruptsForFrame",
    " 64 *     " // stz $8E      ; 64 8E
    " 64 *     " // stz $8F      ; 64 8F
    " 7F *  09 " // bbr7 $2E,$09 ; 7F 2E 09
    " 73 *  *  *  *  00 01 " // tii $2DDD,$2CDD,$0100 ; 73 DD 2D DD 2C 00 01
    " 77 *     " // rmb7 $2E     ; 77 2E
    " 03 06    " // st0 #$06     ; 03 06
    " 13 40    " // st1 #$40     ; 13 40
    " 23 00    " // st2 #$00     ; 23 00
    " 60       " // rts          ; 60
    , true);
  if (defMap.find("setUpLineInterruptsForFrame") != defMap.end()) {
    output2bDefine(oss, defMap, definePrefix,
      "turnLineInterruptsOn",
      defMap.at("setUpLineInterruptsForFrame").intVal + (0x461D - 0x4606));
    output2bDefine(oss, defMap, definePrefix,
      "turnLineInterruptsOff",
      defMap.at("setUpLineInterruptsForFrame").intVal + (0x4620 - 0x4606));
  }*/
  // check if setUpLineInterruptsForFrame is not dummy
  // (doesn't begin with RTS)
  ifs.seek(defMap.at("setUpLineInterruptsForFrame").intVal - loadAddr);
  if (ifs.readu8() != 0x60) {
    output1bDefine(oss, defMap, definePrefix,
      "sceneHasLineInterrupts",
      1);
    
    outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
      "turnLineInterruptsOn_and_turnLineInterruptsOff",
      " E7 2E    " // smb6 $2E     ; E7 2E
      " 60       " // rts          ; 60
      " 67 2E    " // rmb6 $2E     ; 67 2E
      " 60       " // rts          ; 60
      );
    output2bDefine(oss, defMap, definePrefix,
      "turnLineInterruptsOn",
      defMap.at("turnLineInterruptsOn_and_turnLineInterruptsOff").intVal
        + 0);
    output2bDefine(oss, defMap, definePrefix,
      "turnLineInterruptsOff",
      defMap.at("turnLineInterruptsOn_and_turnLineInterruptsOff").intVal
        + 3);
  }
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "setUpColorCmdIfPalUpdateNeeded",
    " AD *  *  " // lda $E262    ; AD 62 E2
    " F0 08    " // beq [+$08]   ; F0 08
    " A9 02    " // lda #$02     ; A9 02
    " 8D *  *  " // sta $221F    ; 8D 1F 22
    " 9C *  *  " // stz $E262    ; 9C 62 E2
    " 60       " // rts          ; 60
    );
  output2bDefineReadFromStream(ifs,
    defMap.at("setUpColorCmdIfPalUpdateNeeded").intVal - loadAddr + (0x4E5E - 0x4E5D),
    oss, defMap, definePrefix, "paletteUpdatedFlag");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "unk_vramWriteEnd1",
    " A6 *     " // ldx $27      ; A6 27
    " 8F *  08 " // bbs0 $27,$08 ; 8F 27 08
    " 9D *  *  " // sta $2677,X  ; 9D 77 26
    " 98       " // tya          ; 98
    " 9D *  *  " // sta $2676,X  ; 9D 76 26
    " 60       " // rts          ; 60
    " 9D *  *  " // sta $2696,X  ; 9D 96 26
    " 98       " // tya          ; 98
    " 9D *  *  " // sta $2695,X  ; 9D 95 26
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "unk_vramWriteEnd2",
    " A6 *     " // ldx $27      ; A6 27
    " 86 *     " // stx $28      ; 86 28
    " A0 20    " // ldy #$20     ; A0 20
    " B9 *  *  " // lda $2632,Y  ; B9 32 26
    " C5 *     " // cmp $28      ; C5 28
    " F0 06    " // beq [+$06]   ; F0 06
    " A8       " // tay          ; A8
    " C0 20    " // cpy #$20     ; C0 20
    " 90 F4    " // bcc [+$F4]   ; 90 F4
    " 00       " // brk          ; 00
    " AA       " // tax          ; AA
    " BD *  *  " // lda $2632,X  ; BD 32 26
    " 99 *  *  " // sta $2632,Y  ; 99 32 26
    " 9E *  *  " // stz $2654,X  ; 9E 54 26
    " 18       " // clc          ; 18
    " 60       " // rts          ; 60
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "writeVramPatternsStd",
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " A5 *     " // lda $12      ; A5 12
    " D0 03    " // bne [+$03]   ; D0 03
    " 4C *  *  " // jmp $4771    ; 4C 71 47
    " A6 *     " // ldx $27      ; A6 27
    " BD *  *  " // lda $2816,X  ; BD 16 28
    " D0 1A    " // bne [+$1A]   ; D0 1A
    " 20 *  *  " // jsr $47A6    ; 20 A6 47
    " 20 *  *  " // jsr $46DA    ; 20 DA 46
    " A5 *     " // lda $10      ; A5 10
    " D0 02    " // bne [+$02]   ; D0 02
    " C6 *     " // dec $11      ; C6 11
    " C6 *     " // dec $10      ; C6 10
    " A5 *     " // lda $11      ; A5 11
    " 05 *     " // ora $10      ; 05 10
    " F0 6B    " // beq [+$6B]   ; F0 6B
    " C6 *     " // dec $12      ; C6 12
    " D0 E8    " // bne [+$E8]   ; D0 E8
    " 80 18    " // bra [+$18]   ; 80 18
    " 20 *  *  " // jsr $47A6    ; 20 A6 47
    " 20 *  *  " // jsr $473D    ; 20 3D 47
    " A5 *     " // lda $10      ; A5 10
    " D0 02    " // bne [+$02]   ; D0 02
    " C6 *     " // dec $11      ; C6 11
    " C6 *     " // dec $10      ; C6 10
    " A5 *     " // lda $11      ; A5 11
    " 05 *     " // ora $10      ; 05 10
    " F0 51    " // beq [+$51]   ; F0 51
    " C6 *     " // dec $12      ; C6 12
    " D0 E8    " // bne [+$E8]   ; D0 E8
    " A6 *     " // ldx $27      ; A6 27
    " BD *  *  " // lda $2716,X  ; BD 16 27
    " 64 *     " // stz $13      ; 64 13
    " B3 FF *  *  " // tst #$FF,$2816,X ; B3 FF 16 28
    " F0 06    " // beq [+$06]   ; F0 06
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 7D *  *  " // adc $2776,X  ; 7D 76 27
    " 9D *  *  " // sta $2776,X  ; 9D 76 27
    " A5 *     " // lda $13      ; A5 13
    " 7D *  *  " // adc $2796,X  ; 7D 96 27
    " 9D *  *  " // sta $2796,X  ; 9D 96 27
    " A5 *     " // lda $10      ; A5 10
    " 9D *  *  " // sta $2736,X  ; 9D 36 27
    " A5 *     " // lda $11      ; A5 11
    " 9D *  *  " // sta $2756,X  ; 9D 56 27
    " 43 10    " // tma #$10     ; 43 10
    " 9D *  *  " // sta $2896,X  ; 9D 96 28
    " 43 20    " // tma #$20     ; 43 20
    " 9D *  *  " // sta $28B6,X  ; 9D B6 28
    " 43 40    " // tma #$40     ; 43 40
    " 9D *  *  " // sta $28D6,X  ; 9D D6 28
    " A9 46    " // lda #$46     ; A9 46
    
    // NOT SAME IN ALL SCENES
    " A0 * " // ldy #$16     ; A0 16
    
    " 4C *  *  " // jmp $4216    ; 4C 16 42
    " CE *  *  " // dec $E23A    ; CE 3A E2
    " 4C *  *  " // jmp $422B    ; 4C 2B 42
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "sceneOp_callRoutineWithXYA",
    " 8D *  *  " // sta $5872    ; 8D 72 58
    " B1 *     " // lda ($8A),Y  ; B1 8A
    " C8       " // iny          ; C8
    " 8D *  *  " // sta $5873    ; 8D 73 58
    " B1 *     " // lda ($8A),Y  ; B1 8A
    " C8       " // iny          ; C8
    " AA       " // tax          ; AA
    " B1 *     " // lda ($8A),Y  ; B1 8A
    " C8       " // iny          ; C8
    " 48       " // pha          ; 48
    " B1 *     " // lda ($8A),Y  ; B1 8A
    " 7A       " // ply          ; 7A
    " 20 *  *  " // jsr $584F    ; 20 4F 58
    " A9 05    " // lda #$05     ; A9 05
    " 60       " // rts          ; 60
    );
  output1bDefineReadFromStream(ifs,
    defMap.at("sceneOp_callRoutineWithXYA").intVal - loadAddr + (0x5861 - 0x585D),
    oss, defMap, definePrefix, "zp_sceneScriptSrc");
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "sceneOp_callBiosNoParams",
    " 8D *  *  " // sta $5883    ; 8D 83 58
    " B1 *     " // lda ($8A),Y  ; B1 8A
    " 8D *  *  " // sta $5884    ; 8D 84 58
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $5883    ; 2C 83 58
    " A9 02    " // lda #$02     ; A9 02
    " 60       " // rts          ; 60
    );
    
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "loadDataBlock",
    " 20 *  *  " // jsr $3B09    ; 20 09 3B
    " A9 04    " // lda #$04     ; A9 04
    " 85 *     " // sta $FF      ; 85 FF
//    " A9 02    " // lda #$02     ; A9 02
    // this is 02 or 03 depending on whether scene allocates starting from
    // bank 6A or 6B
    " A9 * " // lda #$02     ; A9 02
    " 18       " // clc          ; 18
    " 65 *     " // adc $21      ; 65 21
    " 85 *     " // sta $FA      ; 85 FA
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E009    ; 2C 09 E0
    " 60       " // rts          ; 60
    , true);
  if (defMap.find("loadDataBlock") != defMap.end()) {
    output1bDefine(oss, defMap, definePrefix,
      "sceneHasDataBlockLoading",
      1);
    
    output1bDefineReadFromStream(ifs,
      defMap.at("loadDataBlock").intVal - loadAddr + (0x64B3 - 0x64AB),
      oss, defMap, definePrefix, "baseDataBlockOffset");
  }
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "doFullVramClear",
    " A9 00    " // lda #$00     ; A9 00
    " 85 *     " // sta $10      ; 85 10
    " A9 80    " // lda #$80     ; A9 80
    " 85 *     " // sta $11      ; 85 11
    " 62       " // cla          ; 62
    " 82       " // clx          ; 82
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " 13 00    " // st1 #$00     ; 13 00
    " 23 00    " // st2 #$00     ; 23 00
    " A5 *     " // lda $10      ; A5 10
    " D0 02    " // bne [+$02]   ; D0 02
    " C6 *     " // dec $11      ; C6 11
    " C6 *     " // dec $10      ; C6 10
    " A5 *     " // lda $11      ; A5 11
    " 05 *     " // ora $10      ; 05 10
    " D0 F0    " // bne [+$F0]   ; D0 F0
    " 60       " // rts          ; 60
    );
    
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "miscVramWrite2",
    " DA       " // phx          ; DA
    " 20 *  *  " // jsr $441F    ; 20 1F 44
    " 86 *     " // stx $12      ; 86 12
    " 85 *     " // sta $13      ; 85 13
    " FA       " // plx          ; FA
    " 20 *  *  " // jsr $444E    ; 20 4E 44
    " 20 *  *  " // jsr $44F9    ; 20 F9 44
    " 20 *  *  " // jsr $450F    ; 20 0F 45
    " 18       " // clc          ; 18
    " 65 *     " // adc $12      ; 65 12
    " 85 *     " // sta $12      ; 85 12
    " 08       " // php          ; 08
    " 20 *  *  " // jsr $450F    ; 20 0F 45
    " 28       " // plp          ; 28
    " 65 *     " // adc $13      ; 65 13
    " 85 *     " // sta $13      ; 85 13
    " 20 *  *  " // jsr $4915    ; 20 15 49
    " A5 *     " // lda $00      ; A5 00
    " 85 *     " // sta $14      ; 85 14
    " A5 *     " // lda $01      ; A5 01
    " 85 *     " // sta $15      ; 85 15
    " A6 *     " // ldx $11      ; A6 11
    " A5 *     " // lda $10      ; A5 10
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " A5 *     " // lda $12      ; A5 12
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " A5 *     " // lda $13      ; A5 13
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " C6 *     " // dec $15      ; C6 15
    " 80 0A    " // bra [+$0A]   ; 80 0A
    " A6 *     " // ldx $11      ; A6 11
    " A5 *     " // lda $10      ; A5 10
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " 20 *  *  " // jsr $450F    ; 20 0F 45
    " 18       " // clc          ; 18
    " 65 *     " // adc $12      ; 65 12
    " 85 *     " // sta $12      ; 85 12
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " 08       " // php          ; 08
    " 20 *  *  " // jsr $450F    ; 20 0F 45
    " 28       " // plp          ; 28
    " 65 *     " // adc $13      ; 65 13
    " 85 *     " // sta $13      ; 85 13
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " 8D *  *  " // sta $0003    ; 8D 03 00
    " C6 *     " // dec $15      ; C6 15
    " D0 E2    " // bne [+$E2]   ; D0 E2
    " A9 40    " // lda #$40     ; A9 40
    " 18       " // clc          ; 18
    " 65 *     " // adc $10      ; 65 10
    " 85 *     " // sta $10      ; 85 10
    " 62       " // cla          ; 62
    " 65 *     " // adc $11      ; 65 11
    " 85 *     " // sta $11      ; 85 11
    " A5 *     " // lda $01      ; A5 01
    " 85 *     " // sta $15      ; 85 15
    " C6 *     " // dec $14      ; C6 14
    " D0 C4    " // bne [+$C4]   ; D0 C4
    " 60       " // rts          ; 60
    );*/
    
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "miscVramWrite3",
    " 0A       " // asl          ; 0A
    " 0A       " // asl          ; 0A
    " 85 *     " // sta $00      ; 85 00
    " 64 *     " // stz $11      ; 64 11
    " 98       " // tya          ; 98
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $11      ; 26 11
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $11      ; 26 11
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $11      ; 26 11
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $11      ; 26 11
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $11      ; 26 11
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $11      ; 26 11
    " 85 *     " // sta $10      ; 85 10
    " 8A       " // txa          ; 8A
    " 18       " // clc          ; 18
    " 65 *     " // adc $10      ; 65 10
    " 85 *     " // sta $10      ; 85 10
    " 62       " // cla          ; 62
    " 65 *     " // adc $11      ; 65 11
    " 85 *     " // sta $11      ; 85 11
    " A5 *     " // lda $00      ; A5 00
    " A8       " // tay          ; A8
    " B1 *     " // lda ($1E),Y  ; B1 1E
    " 8D *  *  " // sta $6656    ; 8D 56 66
    " C8       " // iny          ; C8
    " B1 *     " // lda ($1E),Y  ; B1 1E
    " C8       " // iny          ; C8
    " 64 *     " // stz $13      ; 64 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 0A       " // asl          ; 0A
    " 26 *     " // rol $13      ; 26 13
    " 18       " // clc          ; 18
    " 69 00    " // adc #$00     ; 69 00
    " 85 *     " // sta $12      ; 85 12
    " 62       " // cla          ; 62
    " 65 *     " // adc $13      ; 65 13
    " 85 *     " // sta $13      ; 85 13
    " B1 *     " // lda ($1E),Y  ; B1 1E
    " 8D *  *  " // sta $6694    ; 8D 94 66
    " C8       " // iny          ; C8
    " B1 *     " // lda ($1E),Y  ; B1 1E
    " 8D *  *  " // sta $66B4    ; 8D B4 66
    " 64 *     " // stz $00      ; 64 00
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E078    ; 2C 78 E0
    " A6 *     " // ldx $11      ; A6 11
    " A5 *     " // lda $10      ; A5 10
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AE    ; 2C AE E0
    " A6 *     " // ldx $13      ; A6 13
    " A5 *     " // lda $12      ; A5 12
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E0AB    ; 2C AB E0
    " C2       " // cly          ; C2
    " AD *  *  " // lda $0002    ; AD 02 00
    " AE *  *  " // ldx $0003    ; AE 03 00
    " 8D *  *  " // sta $0002    ; 8D 02 00
    " 8E *  *  " // stx $0003    ; 8E 03 00
    " C8       " // iny          ; C8
    " C0 00    " // cpy #$00     ; C0 00
    " D0 EF    " // bne [+$EF]   ; D0 EF
    " A9 40    " // lda #$40     ; A9 40
    " 18       " // clc          ; 18
    " 65 *     " // adc $10      ; 65 10
    " 85 *     " // sta $10      ; 85 10
    " 62       " // cla          ; 62
    " 65 *     " // adc $11      ; 65 11
    " 85 *     " // sta $11      ; 85 11
    " A9 40    " // lda #$40     ; A9 40
    " 18       " // clc          ; 18
    " 65 *     " // adc $12      ; 65 12
    " 85 *     " // sta $12      ; 85 12
    " 62       " // cla          ; 62
    " 65 *     " // adc $13      ; 65 13
    " 85 *     " // sta $13      ; 85 13
    " E6 *     " // inc $00      ; E6 00
    " A5 *     " // lda $00      ; A5 00
    " C9 00    " // cmp #$00     ; C9 00
    " D0 B4    " // bne [+$B4]   ; D0 B4
    " 60       " // rts          ; 60
    );*/
  
  // why write a unified adpcm playback routine when you can roll a unique
  // one for every cutscene that needs it!?
  // seriously, why? (probably because only two cutscenes use adpcm)
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "playAdpcm",
    " 48       " // pha          ; 48
    " DA       " // phx          ; DA
    " 5A       " // phy          ; 5A
    " 20 *  *  " // jsr $3B0F    ; 20 0F 3B
    " 7A       " // ply          ; 7A
    " FA       " // plx          ; FA
    " 68       " // pla          ; 68
    " 0A       " // asl          ; 0A
    " AA       " // tax          ; AA
    " DA       " // phx          ; DA
    " BD *  *  " // lda $6409,X  ; BD 09 64
    " 85 *     " // sta $FE      ; 85 FE
    " BD *  *  " // lda $640A,X  ; BD 0A 64
    " 85 *     " // sta $FD      ; 85 FD
    " 64 *     " // stz $FA      ; 64 FA
    " BD *  *  " // lda $6443,X  ; BD 43 64
    " 85 *     " // sta $F8      ; 85 F8
    " BD *  *  " // lda $6444,X  ; BD 44 64
    " 85 *     " // sta $F9      ; 85 F9
    " C9 00    " // cmp #$00     ; C9 00
    " D0 39    " // bne [+$39]   ; D0 39
    " A5 *     " // lda $F8      ; A5 F8
    " C9 20    " // cmp #$20     ; C9 20
    " B0 33    " // bcs [+$33]   ; B0 33
    " 20 *  *  " // jsr $3B12    ; 20 12 3B
    " 64 *     " // stz $FF      ; 64 FF
    " A9 00    " // lda #$00     ; A9 00
    " 85 *     " // sta $FA      ; 85 FA
    " A9 00    " // lda #$00     ; A9 00
    " 85 *     " // sta $FB      ; 85 FB
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E033    ; 2C 33 E0
    " A9 00    " // lda #$00     ; A9 00
    " 85 *     " // sta $FA      ; 85 FA
    " A9 00    " // lda #$00     ; A9 00
    " 85 *     " // sta $FB      ; 85 FB
    " FA       " // plx          ; FA
    " 64 *     " // stz $F8      ; 64 F8
    " BD *  *  " // lda $6443,X  ; BD 43 64
    " 0A       " // asl          ; 0A
    " 0A       " // asl          ; 0A
    " 0A       " // asl          ; 0A
    " 85 *     " // sta $F9      ; 85 F9
    " 64 *     " // stz $FE      ; 64 FE
    " A9 0E    " // lda #$0E     ; A9 0E
    " 85 *     " // sta $FF      ; 85 FF
    " 20 *  *  " // jsr $3B1E    ; 20 1E 3B
    " 2C *  *  " // bit $E03C    ; 2C 3C E0
    " 60       " // rts          ; 60
    " FA       " // plx          ; FA
    " 4C *  *  " // jmp $3B0C    ; 4C 0C 3B
    , true); */
  
  //===================================
  // done: output generated file
  //===================================
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  std::string outFileName = outPrefix + "scene_main.inc";
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}

void generateSceneInitIncludes(std::string basefile,
    std::string moduleName, std::string bankName, std::string definePrefix,
    int loadAddr,
    std::string outPrefix) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  std::ostringstream oss;
  
  outputSymbolDefine(oss, defMap, definePrefix, "sceneInitBank",
    std::string("metabank_") + bankName);
  outputStringDefine(oss, defMap, definePrefix, "sceneInitBankName",
    bankName);
  
  //===================================
  // 
  //===================================

  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "sceneInitRoutine1",
    " A9 00    " // lda #$00     ; A9 00
    " 8D *  *  " // sta $2214    ; 8D 14 22
    " A9 7F    " // lda #$7F     ; A9 7F
    " 8D *  *  " // sta $2215    ; 8D 15 22
    " A9 00    " // lda #$00     ; A9 00
    " 8D *  *  " // sta $2220    ; 8D 20 22
    " A9 34    " // lda #$34     ; A9 34
    " 8D *  *  " // sta $2221    ; 8D 21 22
    " A9 00    " // lda #$00     ; A9 00
    " 8D *  *  " // sta $2223    ; 8D 23 22
    " A9 36    " // lda #$36     ; A9 36
    " 8D *  *  " // sta $2224    ; 8D 24 22
    " A9 10    " // lda #$10     ; A9 10
    " 8D *  *  " // sta $2222    ; 8D 22 22
    " 8D *  *  " // sta $2225    ; 8D 25 22
    " A9 01    " // lda #$01     ; A9 01
    " 8D *  *  " // sta $2227    ; 8D 27 22
    " 60       " // rts          ; 60
    );

/*  output1bDefineReadFromStream(ifs,
    defMap.at("pushToPrintingStack").intVal - loadAddr + (0x456F - 0x456D),
    oss, defMap, definePrefix, "zp_printingStackPos");*/
  
  //===================================
  // done: output generated file
  //===================================
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  std::string outFileName = outPrefix + "scene_init.inc";
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}

void generateSceneExtraIncludes(
    std::string moduleName, std::string bankName, std::string definePrefix,
    int loadAddr, int maxSize,
    std::string outPrefix) {
  DefinitionMap defMap;
  
  std::ostringstream oss;
  
  outputSymbolDefine(oss, defMap, definePrefix, "sceneExtraBank",
    std::string("metabank_") + bankName);
  outputStringDefine(oss, defMap, definePrefix, "sceneExtraBankName",
    bankName);
  output2bDefine(oss, defMap, definePrefix, "sceneExtraLoadAddr",
    loadAddr);
  output2bDefine(oss, defMap, definePrefix, "sceneExtraLoadMaxSize",
    maxSize);
  
  //===================================
  // 
  //===================================

/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "pushToPrintingStack",
    " DA       " // phx          ; DA
    " A6 *     " // ldx $8C      ; A6 8C
    " E6 *     " // inc $8C      ; E6 8C
    " 9D *  *  " // sta $EB94,X  ; 9D 94 EB
    " FA       " // plx          ; FA
    " 60       " // rts          ; 60
    );
  output1bDefineReadFromStream(ifs,
    defMap.at("pushToPrintingStack").intVal - loadAddr + (0x456F - 0x456D),
    oss, defMap, definePrefix, "zp_printingStackPos");*/
  
  //===================================
  // done: output generated file
  //===================================
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  std::string outFileName = outPrefix + "scene_extra.inc";
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}

int main(int argc, char* argv[]) {
  if (argc < 1) {
    cout << "Emerald Dragon (PCE) assembly include generator" << endl;
    cout << "Usage: " << argv[0] << ""
      << endl;
    return 0;
  }
  
//  std::string outPrefix(argv[1]);
  
  generateGamelikePrintIncludes("base/game_82_bank6C.bin",
    "game", "game_bank6C", "auto_", 0x6000,
    "asm/gen/game/");
  generateGamelikePrintIncludes("base/mbman_F02_bank69.bin",
    "mbman", "mbman_bank69", "auto_", 0x6000,
    "asm/gen/mbman/");
  generateGamelikePrintIncludes("base/error_F82_bank69.bin",
    "error", "error_bank69", "auto_", 0x6000,
    "asm/gen/error/");
  
  generateGamelikeRawstringIncludes("base/game_82_bank71.bin",
    "game", "game_bank71", "auto_", 0x6000,
    "asm/gen/game/");
  generateGamelikeRawstringIncludes("base/mbman_F02_bank69.bin",
    "mbman", "mbman_bank69", "auto_", 0x6000,
    "asm/gen/mbman/");
  generateGamelikeRawstringIncludes("base/error_F82_bank69.bin",
    "error", "error_bank69", "auto_", 0x6000,
    "asm/gen/error/");
  
  generateGamelikeRawstringMainIncludes("base/game_82_main.bin",
    "game", "game_main", "auto_", 0x4000,
    "asm/gen/game/");
  generateGamelikeRawstringMainIncludes("base/mbman_F02_main.bin",
    "mbman", "mbman_main", "auto_", 0x4000,
    "asm/gen/mbman/");
  generateGamelikeRawstringMainIncludes("base/error_F82_main.bin",
    "error", "error_main", "auto_", 0x4000,
    "asm/gen/error/");
  
  auto sceneBlockIds = EmdrMsgConsts::getSceneBlockIds();
  for (auto id: sceneBlockIds) {
    int sectorNum = (id * 0x80) + 2;
    std::string sectorNumStr = asHex(sectorNum);
    std::string sceneIdStr = std::string("scene_") + sectorNumStr;
    
    {
      std::string inFile = std::string("base/")
        + sceneIdStr
        + "_main.bin";
      generateSceneMainIncludes(inFile,
        sceneIdStr, sceneIdStr + "_main", "auto_", 0x4000,
        std::string("asm/gen/") + sceneIdStr + "/");
    }
    
    {
      std::string inFile = std::string("base/")
        + sceneIdStr
        + "_bank7E.bin";
      generateSceneInitIncludes(inFile,
        sceneIdStr, sceneIdStr + "_bank7E", "auto_", 0x8000,
        std::string("asm/gen/") + sceneIdStr + "/");
    }
    
    {
/*      generateSceneExtraIncludes(
        sceneIdStr, sceneIdStr + "_extra", "auto_", 0xE800, 0x17F0,
        std::string("asm/gen/") + sceneIdStr + "/");*/
      
      // it turns out that ACTUALLY, the game writes the save data to 0xFE00+
      // during cutscenes and restores it from there afterward, so we can't
      // overwrite that area.
      // sure wish i'd known that before i programmed the entire system and
      // wrote the scripts for all the cutscenes!
      // at least this doesn't matter for the ending scenes, since the game
      // never returns to normal gameplay afterward.
      if ((sectorNum == 0x2202) || (sectorNum == 0x2382)) {
        generateSceneExtraIncludes(
          sceneIdStr, sceneIdStr + "_extra", "auto_", 0xE800, 0x17F0,
          std::string("asm/gen/") + sceneIdStr + "/");
      }
      else {
        generateSceneExtraIncludes(
          sceneIdStr, sceneIdStr + "_extra", "auto_", 0xE800, 0x1600,
          std::string("asm/gen/") + sceneIdStr + "/");
      }
    }
  }
  
  return 0;
}


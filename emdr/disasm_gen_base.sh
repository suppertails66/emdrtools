set -o errexit

# point this to your local cmpdism executable
# (no, I don't have the disassembler I personally wrote installed)
CMPDISM=~/prog/cmpdism/cmpdism

function genDismStd() {
  FILENAME=$1
  LOADADDR=$2
  STARTPOS=$3
  ENDPOS=$4
  
  OUTPUTFILENAME="disasm/base/${FILENAME}_${STARTPOS}.txt"
  
  if [ $5 != "" ]; then
    OUTPUTFILENAME="disasm/base/${5}.txt"
  fi
  
  if [ -e $OUTPUTFILENAME ]; then
    echo "Not disassembling ${FILENAME} at pos ${STARTPOS}: output file exists"
    return
  fi
  
  STARTCMD="-s1"
  ENDCMD="-f1"
  
  if [ $STARTPOS == "" ]; then
    STARTCMD=""
  fi
  
  if [ $ENDPOS == "" ]; then
    ENDCMD=""
  fi
  
  "$CMPDISM" huc6280 -i1 "base/${FILENAME}.bin" --middle-width 22 -o ${LOADADDR} ${STARTCMD} ${STARTPOS} ${ENDCMD} ${ENDPOS} > "${OUTPUTFILENAME}"
}

# genDismStd "boot_2" 0x3000 0x0 0x1800 "boot_2"
# genDismStd "game_82" 0x4000 0x0 0x2000 "game_82_main"
# genDismStd "game_82" 0x6000 0x2000 0x4000 "game_82_bank69"
# genDismStd "game_82" 0x6000 0x4000 0x6000 "game_82_bank6A"
# genDismStd "game_82" 0x6000 0x6000 0x8000 "game_82_bank6B"
# genDismStd "game_82" 0x6000 0x8000 0xA000 "game_82_bank6C"
# genDismStd "game_82" 0x6000 0xA000 0xC000 "game_82_bank6D"
# genDismStd "game_82" 0x6000 0xC000 0xE000 "game_82_bank6E"
# genDismStd "game_82" 0x6000 0xE000 0x10000 "game_82_bank6F"
# genDismStd "game_82" 0x6000 0x10000 0x12000 "game_82_bank70"
# genDismStd "game_82" 0x6000 0x12000 0x14000 "game_82_bank71"
# # genDismStd "game_82" 0x6000 0x14000 0x16000 "game_82_bank72"
# genDismStd "game_82" 0x6000 0x16000 0x18000 "game_82_bank73"

genDismStd "boot_2" 0x3000 0x0 0x1800 "boot_2"

genDismStd "game_82_main" 0x4000 0x0 0x2000 "game_82_main"
genDismStd "game_82_bank69" 0x6000 0x0 0x2000 "game_82_bank69"
genDismStd "game_82_bank6A" 0x6000 0x0 0x2000 "game_82_bank6A"
genDismStd "game_82_bank6B" 0x6000 0x0 0x2000 "game_82_bank6B"
genDismStd "game_82_bank6C" 0x6000 0x0 0x2000 "game_82_bank6C"
genDismStd "game_82_bank6D" 0x6000 0x0 0x2000 "game_82_bank6D"
genDismStd "game_82_bank6E" 0x6000 0x0 0x2000 "game_82_bank6E"
genDismStd "game_82_bank6F" 0x6000 0x0 0x2000 "game_82_bank6F"
genDismStd "game_82_bank70" 0x6000 0x0 0x2000 "game_82_bank70"
genDismStd "game_82_bank71" 0x6000 0x0 0x2000 "game_82_bank71"
# empty bank
# genDismStd "game_82_bank72" 0x6000 0x0 0x2000 "game_82_bank72"
genDismStd "game_82_bank73" 0x6000 0x0 0x2000 "game_82_bank73"

genDismStd "mbman_F02_main" 0x4000 0x0 0x2000 "mbman_F02_main"
genDismStd "mbman_F02_bank69" 0x6000 0x0 0x2000 "mbman_F02_bank69"
genDismStd "mbman_F02_bank6A" 0x6000 0x0 0x2000 "mbman_F02_bank6A"
genDismStd "mbman_F02_bank6B" 0x6000 0x0 0x2000 "mbman_F02_bank6B"
#genDismStd "mbman_F02_bank6C" 0x6000 0x0 0x2000 "mbman_F02_bank6C"
#genDismStd "mbman_F02_bank6D" 0x6000 0x0 0x2000 "mbman_F02_bank6D"
#genDismStd "mbman_F02_bank6E" 0x6000 0x0 0x2000 "mbman_F02_bank6E"

genDismStd "error_F82_main" 0x4000 0x0 0x2000 "error_F82_main"
genDismStd "error_F82_bank69" 0x6000 0x0 0x2000 "error_F82_bank69"
genDismStd "error_F82_bank6B" 0x6000 0x0 0x2000 "error_F82_bank6B"

genDismStd "shoot_2582_main" 0x4000 0x0 0x2000 "shoot_2582_main"
genDismStd "shoot_2582_bank69" 0x6000 0x0 0x2000 "shoot_2582_bank69"
genDismStd "shoot_2582_bank7E" 0x8000 0x0 0x2000 "shoot_2582_bank7E"

genDismStd "slot_2602_main" 0x4000 0x0 0x2000 "slot_2602_main"
genDismStd "slot_2602_bank69" 0x6000 0x0 0x2000 "slot_2602_bank69"
genDismStd "slot_2602_bank7E" 0x8000 0x0 0x2000 "slot_2602_bank7E"

# "01"
genDismStd "scene_1002_main" 0x4000 0x0 0x4000 "scene_1002_main"
  genDismStd "scene_1002_bank7E" 0x8000 0x0 0x2000 "scene_1002_bank7E"
# genDismStd "scene_1002_bank69" 0x8000 0x0 0x2000 "scene_1002_bank69"
# "FLUSH BACK"
genDismStd "scene_1182_main" 0x4000 0x0 0x4000 "scene_1182_main"
  genDismStd "scene_1182_bank7E" 0x8000 0x0 0x2000 "scene_1182_bank7E"
# "PROLOGUE"
genDismStd "scene_1282_main" 0x4000 0x0 0x4000 "scene_1282_main"
  genDismStd "scene_1282_bank7E" 0x8000 0x0 0x2000 "scene_1282_bank7E"
# startup logos
genDismStd "scene_1382_main" 0x4000 0x0 0x4000 "scene_1382_main"
  genDismStd "scene_1382_bank7E" 0x8000 0x0 0x2000 "scene_1382_bank7E"
# "03"
genDismStd "scene_1402_main" 0x4000 0x0 0x4000 "scene_1402_main"
  genDismStd "scene_1402_bank7E" 0x8000 0x0 0x2000 "scene_1402_bank7E"
# "02"
genDismStd "scene_1502_main" 0x4000 0x0 0x4000 "scene_1502_main"
# genDismStd "scene_1502_bank69" 0x8000 0x0 0x2000 "scene_1502_bank69"
  genDismStd "scene_1502_bank7E" 0x8000 0x0 0x2000 "scene_1502_bank7E"
# "04"
genDismStd "scene_1702_main" 0x4000 0x0 0x4000 "scene_1702_main"
  genDismStd "scene_1702_bank7E" 0x8000 0x0 0x2000 "scene_1702_bank7E"
# "05"
genDismStd "scene_1882_main" 0x4000 0x0 0x4000 "scene_1882_main"
  genDismStd "scene_1882_bank7E" 0x8000 0x0 0x2000 "scene_1882_bank7E"
# "06"
genDismStd "scene_1A02_main" 0x4000 0x0 0x4000 "scene_1A02_main"
  genDismStd "scene_1A02_bank7E" 0x8000 0x0 0x2000 "scene_1A02_bank7E"
# "07"
genDismStd "scene_1B82_main" 0x4000 0x0 0x4000 "scene_1B82_main"
  genDismStd "scene_1B82_bank7E" 0x8000 0x0 0x2000 "scene_1B82_bank7E"
# "08"
genDismStd "scene_1D02_main" 0x4000 0x0 0x4000 "scene_1D02_main"
  genDismStd "scene_1D02_bank7E" 0x8000 0x0 0x2000 "scene_1D02_bank7E"
# "GAR_VISUAL"
genDismStd "scene_1F82_main" 0x4000 0x0 0x4000 "scene_1F82_main"
  genDismStd "scene_1F82_bank7E" 0x8000 0x0 0x2000 "scene_1F82_bank7E"
# "TIL_VISUAL"
genDismStd "scene_2002_main" 0x4000 0x0 0x4000 "scene_2002_main"
  genDismStd "scene_2002_bank7E" 0x8000 0x0 0x2000 "scene_2002_bank7E"
# "09"
genDismStd "scene_2082_main" 0x4000 0x0 0x4000 "scene_2082_main"
  genDismStd "scene_2082_bank7E" 0x8000 0x0 0x2000 "scene_2082_bank7E"
# "ENDING"
genDismStd "scene_2202_main" 0x4000 0x0 0x4000 "scene_2202_main"
  genDismStd "scene_2202_bank7E" 0x8000 0x0 0x2000 "scene_2202_bank7E"
# "ENDING2"
genDismStd "scene_2382_main" 0x4000 0x0 0x4000 "scene_2382_main"
  genDismStd "scene_2382_bank7E" 0x8000 0x0 0x2000 "scene_2382_bank7E"
# "OS_01"
genDismStd "scene_2482_main" 0x4000 0x0 0x4000 "scene_2482_main"
  genDismStd "scene_2482_bank7E" 0x8000 0x0 0x2000 "scene_2482_bank7E"
# "OS_02"
genDismStd "scene_2502_main" 0x4000 0x0 0x4000 "scene_2502_main"
  genDismStd "scene_2502_bank7E" 0x8000 0x0 0x2000 "scene_2502_bank7E"

set -o errexit

mkdir -p disasm_backups

# back up current disassembly
7z a disasm_backup.7z disasm
# to try to reduce the chance of completely destroying data when this inevitably
# screws something up, use -i and -b flags to prompt for overwrite and back up
# the file before overwriting it
mv -ib disasm_backup.7z disasm_backups

make dism_symrepl_pce

function dismStd() {
  name=$1
#   nameshort=$(basename $name .txt)
  dismfile="disasm/$name.txt"
  basefile="disasm/base/$name.txt"
  inccmd="--sym"
  incfile="disasm/$name.inc"
  
  if [ ! -e "$incfile" ]; then
    inccmd=""
    incfile=""
  fi
  
#   echo $dismfile
#   echo $basefile
#   echo $inccmd
#   echo $incfile
  
  ./dism_symrepl_pce "$dismfile" "$dismfile" --base "$basefile" --sym "asm/include/pce_cdbios.inc" --sym "disasm/boot_2.inc" "$inccmd" "$incfile"
}

# ./dism_symrepl "disasm/boot_2.txt" "disasm/boot_2.txt" --base "disasm/base/boot_2.txt" --sym "asm/include/pce_cdbios.inc"
dismStd "boot_2"

dismStd "game_82_main"
dismStd "game_82_bank69"
dismStd "game_82_bank6A"
dismStd "game_82_bank6B"
dismStd "game_82_bank6C"
dismStd "game_82_bank6D"
dismStd "game_82_bank6E"
dismStd "game_82_bank6F"
dismStd "game_82_bank70"
dismStd "game_82_bank71"
# dismStd "game_82_bank72"
dismStd "game_82_bank73"

dismStd "mbman_F02_main"
dismStd "mbman_F02_bank69"
dismStd "mbman_F02_bank6A"
dismStd "mbman_F02_bank6B"
# no code in any of these banks?
#dismStd "mbman_F02_bank6C"
#dismStd "mbman_F02_bank6D"
#dismStd "mbman_F02_bank6E"

dismStd "shoot_2582_main"
dismStd "shoot_2582_bank69"
dismStd "shoot_2582_bank7E"

dismStd "slot_2602_main"
dismStd "slot_2602_bank69"
dismStd "slot_2602_bank7E"

dismStd "error_F82_main"
dismStd "error_F82_bank69"
dismStd "error_F82_bank6B"

dismStd "scene_1002_main"
  dismStd "scene_1002_bank7E"
# dismStd "scene_1002_bank69"
dismStd "scene_1182_main"
  dismStd "scene_1182_bank7E"
dismStd "scene_1282_main"
  dismStd "scene_1282_bank7E"
dismStd "scene_1382_main"
  dismStd "scene_1382_bank7E"
dismStd "scene_1402_main"
  dismStd "scene_1402_bank7E"
dismStd "scene_1502_main"
# dismStd "scene_1502_bank69"
  dismStd "scene_1502_bank7E"
dismStd "scene_1702_main"
  dismStd "scene_1702_bank7E"
dismStd "scene_1882_main"
  dismStd "scene_1882_bank7E"
dismStd "scene_1A02_main"
  dismStd "scene_1A02_bank7E"
dismStd "scene_1B82_main"
  dismStd "scene_1B82_bank7E"
dismStd "scene_1D02_main"
  dismStd "scene_1D02_bank7E"
dismStd "scene_1F82_main"
  dismStd "scene_1F82_bank7E"
dismStd "scene_2002_main"
  dismStd "scene_2002_bank7E"
dismStd "scene_2082_main"
  dismStd "scene_2082_bank7E"
dismStd "scene_2202_main"
  dismStd "scene_2202_bank7E"
dismStd "scene_2382_main"
  dismStd "scene_2382_bank7E"
dismStd "scene_2482_main"
  dismStd "scene_2482_bank7E"
dismStd "scene_2502_main"
  dismStd "scene_2502_bank7E"

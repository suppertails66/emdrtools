set -o errexit

mkdir -p out
mkdir -p rsrc/jp
mkdir -p base

make

# "dummy" run of the metabanker to set up contents of "base" directory
./metabanker_pce merge "rsrc_raw/rom_metabanks.txt" "out/metabanks.bin" --ignoremissingfiles

./fntdmp_1bpp "base/game_82_bank6C.bin" "rsrc/jp/font_12x16_customsyms.png" -s 0x7E7 -n 8 -w 12 -h 12
./fntdmp_1bpp "base/game_82_bank6C.bin" "rsrc/jp/font_8x8_customsyms.png" -s 0x8B1 -n 10 -w 8 -h 8
./fntdmp_1bpp "base/game_82_bank6C.bin" "rsrc/jp/font_8x16_customsyms.png" -s 0x9D4 -n 0x7C -w 8 -h 12

./emdr_mapdump "emdr_02.iso" "maps/"

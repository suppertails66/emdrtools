
echo "*******************************************************************************"
echo "Updating build information..."
echo "*******************************************************************************"

buildStartTime=$(date)

# build counter for tracking just how many builds this goes through
if [ ! -e "build_counter.txt" ]; then
  printf "0" > "build_counter.txt"
fi

lastBuildNum=$(cat "build_counter.txt")
currentBuildNum=$((lastBuildNum + 1))
printf "$currentBuildNum" > "build_counter.txt"


if [ ! -e "build_log.txt" ]; then
  > "build_log.txt"
else
  printf "\\n\\n" >> "build_log.txt"
fi
printf "Build $currentBuildNum\\n  Started:   $buildStartTime" >> "build_log.txt"

echo "*******************************************************************************"
echo "Setting up environment..."
echo "*******************************************************************************"

LOCALEID=$1

if [ "$1" = "" ]; then
#   echo "Usage: build.sh <region>"
#   echo "Regions: en"
# #   echo "Platforms: native"
#   exit 0;
  LOCALEID="en"
fi

# LOCALEID=$1
# platformName=$2

# if [ "$platformName" = "" ]; then
#   platformName="native"
# fi

set -o errexit

BASE_PWD=$PWD
PATH=".:$PATH"
INROM="emdr_02.iso"
OUTROM="emdr_02_build.iso"
WLADX="./wla-dx/build/binaries/wla-huc6280"
WLALINK="./wla-dx/build/binaries/wlalink"
DISCASTER="../discaster/discaster"

function remapPalette() {
  oldFile=$1
  palFile=$2
  newFile=$3
  
  convert "$oldFile" -dither None -remap "$palFile" PNG32:$newFile
}

function remapPaletteOverwrite() {
  newFile=$1
  palFile=$2
  
  remapPalette $newFile $palFile $newFile
}

mkdir -p out

echo "********************************************************************************"
echo "Building project tools..."
echo "********************************************************************************"

make blackt
make libpce
make

if [ ! -f $WLADX ]; then
  
  echo "********************************************************************************"
  echo "Building WLA-DX..."
  echo "********************************************************************************"
  
  cd wla-dx
#    cmake -G "Unix Makefiles" .
    mkdir build && cd build && cmake ..
    make
  cd $BASE_PWD
  
fi

echo "*******************************************************************************"
echo "Copying base ROM..."
echo "*******************************************************************************"

cp "$INROM" "$OUTROM"

echo "*******************************************************************************"
echo "Copying game files..."
echo "*******************************************************************************"

rm -rf "out/rsrc"
cp -r "rsrc/${LOCALEID}" "out/rsrc"
cp -r "rsrc_raw" "out"

rm -rf "out/maps"
cp -r "maps" "out"

echo "*******************************************************************************"
echo "Building font..."
echo "*******************************************************************************"

mkdir -p "out/font"

# HACK
rm -rf "font/${LOCALEID}/bold_prep"
cp -r "font/${LOCALEID}/bold_raw" "font/${LOCALEID}/bold_prep"
rm -rf "font/${LOCALEID}/narrow_prep"
cp -r "font/${LOCALEID}/narrow_raw" "font/${LOCALEID}/narrow_prep"
rm -rf "font/${LOCALEID}/std_prep"
cp -r "font/${LOCALEID}/std_raw" "font/${LOCALEID}/std_prep"

emdr_fontbuild "out/font/" "${LOCALEID}"

echo "*******************************************************************************"
echo "Building script..."
echo "*******************************************************************************"

mkdir -p out/scripttxt
mkdir -p out/scriptwrap
mkdir -p out/script

emdr_scriptimport "$LOCALEID"

emdr_scriptwrap "out/scripttxt/spec.txt" "out/scriptwrap/spec.txt" "$LOCALEID"

emdr_scriptbuild "out/scriptwrap/" "out/script/" "$LOCALEID"

echo "*******************************************************************************"
echo "Building graphics..."
echo "*******************************************************************************"

mkdir -p "out/grp"
mkdir -p "out/maps"

subrender "font/$LOCALEID/scene/" "font/$LOCALEID/scene/table.tbl" "out/script/scene_uncompressed/scene_2382_0.bin" "table/$LOCALEID/emdr_scene.tbl" "out/rsrc/scene_2382_0.png"
subrender "font/$LOCALEID/scene/" "font/$LOCALEID/scene/table.tbl" "out/script/scene_uncompressed/scene_2382_1.bin" "table/$LOCALEID/emdr_scene.tbl" "out/rsrc/scene_2382_1.png"
subrender "font/$LOCALEID/scene/" "font/$LOCALEID/scene/table.tbl" "out/script/scene_uncompressed/scene_2382_7.bin" "table/$LOCALEID/emdr_scene.tbl" "out/rsrc/scene_2382_7.png"
subrender "font/$LOCALEID/scene/" "font/$LOCALEID/scene/table.tbl" "out/script/scene_uncompressed/scene_2382_99.bin" "table/$LOCALEID/emdr_scene.tbl" "out/rsrc/scene_2382_99.png"

spritebuild_pce "out/rsrc/shoot_boxes.png" "out/rsrc/shoot_boxes.txt" "rsrc_raw/pal/shoot_sprite.pal" "out/rsrc/shoot_boxes.bin"
datpatch "out/rsrc_raw/grp/shoot_boxes.bin" "out/rsrc_raw/grp/shoot_boxes.bin" "out/rsrc/shoot_boxes.bin" 0

spritebuild_pce "out/rsrc/title_intro.png" "out/rsrc/title_intro.txt" "rsrc_raw/pal/intro_endcard_sprites.pal" "out/rsrc/title_intro.bin"
emdr_textcmp "out/rsrc/title_intro.bin" "out/rsrc/title_intro_cmp.bin"

spritebuild_pce "out/rsrc/title_intro_small.png" "out/rsrc/title_intro_small.txt" "rsrc_raw/pal/intro_smallcard_sprites.pal" "out/rsrc/title_intro_small.bin"
emdr_textcmp "out/rsrc/title_intro_small.bin" "out/rsrc/title_intro_small_cmp.bin"

remapPaletteOverwrite "out/rsrc/title.png" "rsrc/jp/title.png"

spriteundmp_pce "out/rsrc/prologue_title.png" "out/rsrc/prologue_title.bin"
emdr_textcmp "out/rsrc/prologue_title.bin" "out/rsrc/prologue_title_cmp.bin"

#=====
# tilemappers
#=====

for file in tilemappers/*.txt; do
  echo $file
  tilemapper_pce "$file"
done

emdr_textcmp "out/grp/title.bin" "out/grp/title_cmp.bin"
emdr_textcmp "out/maps/title.bin" "out/maps/title_cmp.bin"

emdr_textcmp "out/grp/scene1002_patch1.bin" "out/grp/scene1002_patch1_cmp.bin"
emdr_textcmp "out/maps/scene1002_patch1.bin" "out/maps/scene1002_patch1_cmp.bin"
emdr_textcmp "out/grp/scene1002_patch3.bin" "out/grp/scene1002_patch3_cmp.bin"
emdr_textcmp "out/maps/scene1002_patch3.bin" "out/maps/scene1002_patch3_cmp.bin"
to_named_word_defs "out/rsrc_raw/pal/scene1002_patch1_generated.pal" "patch1_pal" > "asm/gen/scene_1002/patch1_pal.inc"
to_named_word_defs "out/rsrc_raw/pal/scene1002_patch3_generated.pal" "patch3_pal" > "asm/gen/scene_1002/patch3_pal.inc"

to_named_word_defs "out/rsrc_raw/pal/scene1282_patch1_generated.pal" "patch1_pal" > "asm/gen/scene_1282/patch1_pal.inc"

echo "*******************************************************************************"
echo "Generating includes..."
echo "*******************************************************************************"

emdr_asmincgen

echo "********************************************************************************"
echo "Applying ASM patches..."
echo "********************************************************************************"

function applyAsmPatch() {
  infile=$1
  asmname=$2
  prelinked=$3
  
  if [ "$prelinked" = "" ]; then
    prelinked=0
  fi
  
  infile_base=$(basename $infile)
  infile_base_noext=$(basename $infile .bin)
  
  linkfile=${asmname}_link
  
  echo "******************************"
  echo "patching: $asmname"
  echo "******************************"
  
  # generate linkfile
  printf "[objects]\n${asmname}.o" >"asm/$linkfile"
  
  cp "$infile" "asm/$infile_base"
  
  cd asm
    # apply hacks
    ../$WLADX -k -I ".." -D ROMNAME_BASE="${infile_base_noext}" -D ROMNAME="${infile_base}" -D LOCALEID="${LOCALEID}" -D ROMNAME_GEN_INC="gen/${infile_base_noext}.inc" -D PRELINKED=${prelinked} -o "$asmname.o" "$asmname.s"
    ../$WLALINK -v -S "$linkfile" "${infile_base}_build"
  cd $BASE_PWD
  
#  mv -f "asm/${infile_base}_build" "out/base/${infile_base}"
  mv -f "asm/${infile_base}_build" "$infile"
  rm "asm/${infile_base}"
  
  rm asm/*.o
  
  # delete linkfile
  rm "asm/$linkfile"
}

metabanker_pce merge "rsrc_raw/rom_metabanks.txt" "out/metabanks.bin"

# #applyAsmPatch $OUTROM "main"
applyAsmPatch "out/metabanks.bin" "main"

echo "********************************************************************************"
echo "Doing ASM postprocessing..."
echo "********************************************************************************"

emdr_asmpostprocess

# HACK
mkdir -p "out/metabanks"
# file size must be nonzero or the program thinks it doesn't exist because i'm a moron
echo "x" > "out/metabanks/game_bank6D_subarea.bin"

metabanker_pce split "rsrc_raw/rom_metabanks.txt" "out/metabanks.bin"

echo "********************************************************************************"
echo "Applying final disc updates..."
echo "********************************************************************************"

emdr_patch "$OUTROM" "$OUTROM"

echo "*******************************************************************************"
echo "Success!"
echo "Output file:" $OUTROM
echo "*******************************************************************************"

buildEndTime=$(date)
printf "\\n  Completed: $buildEndTime" >> "build_log.txt"


# convert "rsrc/grp/$1" -dither None -remap "rsrc/orig/grp/$1" "PNG32:rsrc/grp/$1"

convert "$1" -dither None -remap "$2" PNG32:"test.png"


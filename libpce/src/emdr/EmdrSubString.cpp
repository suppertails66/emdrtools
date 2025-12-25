#include "emdr/EmdrSubString.h"
#include "emdr/EmdrMsgConsts.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include "util/TSjis.h"
#include "exception/TGenericException.h"
#include <iostream>

using namespace BlackT;

namespace Pce {


EmdrSubString::EmdrSubString()
  : visible(false),
    portrait(-1) { }


}

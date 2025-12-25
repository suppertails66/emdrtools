#pragma once


#include "util/TStream.h"
#include "util/TThingyTable.h"
#include <string>
#include <vector>
#include <map>

namespace Pce {


class EmdrSubString {
public:
  EmdrSubString();
  
  std::string content;
  std::string prefix;
  std::string suffix;
  std::string translationPlaceholder;
  std::map<std::string,std::string> properties;
  bool visible;
  int portrait;
  
protected:
  
};

typedef std::vector<EmdrSubString> EmdrSubStringCollection;


}

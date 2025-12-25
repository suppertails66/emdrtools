#include "emdr/EmdrMsgDismException.h"

using namespace BlackT;

namespace Pce {


EmdrMsgDismException::EmdrMsgDismException()
  : TException() { };

EmdrMsgDismException::EmdrMsgDismException(
    const char* nameOfSourceFile__,
    int lineNum__,
    const std::string& source__)
  : TException(nameOfSourceFile__,
               lineNum__,
               source__) { };

EmdrMsgDismException::EmdrMsgDismException(
    const char* nameOfSourceFile__,
    int lineNum__,
    const std::string& source__,
    const std::string& problem__)
  : TException(nameOfSourceFile__,
               lineNum__,
               source__),
    problem_(problem__) { };

std::string EmdrMsgDismException::problem() const {
  return problem_;
}


} 

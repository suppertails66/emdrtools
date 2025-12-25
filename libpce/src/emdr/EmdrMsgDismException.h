#ifndef EMDRMSGDISMEXCEPTION_H
#define EMDRMSGDISMEXCEPTION_H


#include "exception/TException.h"
#include <exception>
#include <string>

namespace Pce {


class EmdrMsgDismException : public BlackT::TException {
public:
  
  EmdrMsgDismException();
  
  EmdrMsgDismException(const char* nameOfSourceFile__,
                              int lineNum__,
                              const std::string& source__);
  
  EmdrMsgDismException(const char* nameOfSourceFile__,
                              int lineNum__,
                              const std::string& source__,
                              const std::string& problem__);
  
  std::string problem() const;
  
protected:
  
  std::string problem_;
  
};


}


#endif

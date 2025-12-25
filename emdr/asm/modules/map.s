;==============================================================================
; 
;==============================================================================

setCurrentModuleName {"map{mapIdString}"}

; .redefine mapNamespaceName {"map{mapIdString}_script"}
; .redefine mapModuleName {"map{mapIdString}_script"}
; 
; setCurrentModuleName mapModuleName
pushNamespace "script"
  .include "modules/map_script.s" NAMESPACE currentNamespace
popNamespace

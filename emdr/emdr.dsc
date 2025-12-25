
CdImage cd
  cd.addTrackStart(1, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_01.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(2, "MODE1")
//    cd.addPregapMsf(0, 3, 6)
    // redump makes no note of it, but the pregap does in fact follow this
    // irregular format: 75 sectors of "audio silence", then 156 sectors of
    // empty mode 1 sectors
    cd.addTrackIndex(0)
    cd.addNullSectors(75)
    cd.addEmptySectors(156)
    
    cd.addTrackIndex(1)
//    cd.addRawData("emdr_02.iso")
    cd.addRawData("emdr_02_build.iso")
  cd.addTrackEnd()
  
  cd.addTrackStart(3, "AUDIO")
    cd.addPregapMsf(0, 2, 0)
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_03.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(4, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_04.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(5, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_05.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(6, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_06.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(7, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_07.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(8, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_08.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(9, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_09.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(10, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_10.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(11, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_11.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(12, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_12.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(13, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_13.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(14, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_14.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(15, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_15.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(16, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_16.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(17, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_17.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(18, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_18.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(19, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_19.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(20, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_20.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(21, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_21.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(22, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_22.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(23, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_23.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(24, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_24.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(25, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_25.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(26, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_26.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(27, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_27.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(28, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_28.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(29, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_29.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(30, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_30.wav")
  cd.addTrackEnd()
  
  cd.addTrackStart(31, "AUDIO")
    cd.addTrackIndex(1)
    cd.addWavAudio("emdr_31.wav")
  cd.addTrackEnd()

// DEBUG
//cd.disableEdcCalculation = 1
//cd.disableEccCalculation = 1
  
cd.exportBinCue("emdr_build")

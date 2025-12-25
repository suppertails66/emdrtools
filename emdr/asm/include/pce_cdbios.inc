
;===============================
; registers
;===============================

; shadow of vdp control register
.define CRL_M $F3
.define CRH_M $F4

; value to restore vdp select register if changed during interrupt
.define REG_BOX $F7
.define _AL $F8
.define _AH $F9
.define _BL $FA
.define _BH $FB
.define _CL $FC
.define _CH $FD
.define _DL $FE
.define _DH $FF

;===============================
; function jump table
;===============================

.define CD_BOOT $E000
.define CD_RESET $E003
.define CD_BASE $E006
.define CD_READ $E009
.define CD_SEEK $E00C
.define CD_EXEC $E00F
.define CD_PLAY $E012
.define CD_SEARCH $E015
.define CD_PAUSE $E018
.define CD_STAT $E01B
.define CD_SUBQ $E01E
.define CD_DINFO $E021
.define CD_CONTNTS $E024
.define CD_SUBRD $E027
.define CD_PCMRD $E02A
.define CD_FADE $E02D

.define AD_RESET $E030
.define AD_TRANS $E033
.define AD_READ $E036
.define AD_WRITE $E039
.define AD_PLAY $E03C
.define AD_CPLAY $E03F
.define AD_STOP $E042
.define AD_STAT $E045

.define BM_FORMAT $E048
.define BM_FREE $E04B
.define BM_READ $E04E
.define BM_WRITE $E051
.define BM_DELETE $E054
.define BM_FILES $E057

.define EX_GETVER $E05A
.define EX_SETVEC $E05D
.define EX_GETFNT $E060
.define EX_JOYSNS $E063
.define EX_SCRSIZ $E069
.define EX_DOTMOD $E06C
.define EX_SCRMOD $E06F
.define EX_IMODE $E072
.define EX_VMODE $E075
.define EX_HMODE $E078
.define EX_VSYNC $E07B
.define EX_RCRON $E07E
.define EX_RCROFF $E081
.define EX_IRQON $E084
.define EX_IRQOFF $E087
.define EX_BGON $E08A
.define EX_BGOFF $E08D
.define EX_SPRON $E090
.define EX_SPROFF $E093
.define EX_DSPON $E096
.define EX_DSPOFF $E099
.define EX_DMAMOD $E09C
.define EX_SPRDMA $E09F
.define EX_SATCLR $E0A2
.define EX_SPRPUT $E0A5
.define EX_SETRCR $E0A8
.define EX_SETRED $E0AB
.define EX_SETWRT $E0AE
.define EX_SETDMA $E0B1
.define EX_COLORCMD $E0E4
.define EX_BINBCD $E0B4
.define EX_BCDBIN $E0B7
.define EX_RND $E0BA

.define MA_MUL8U $E0BD
.define MA_MUL8S $E0C0
.define MA_MUL16U $E0C3
.define MA_DIV16U $E0C6
.define MA_DIV16S $E0C9
.define MA_SQRT $E0CC
.define MA_SIN $E0CF
.define MA_COS $E0D2
.define MA_ATNI $E0D5

.define PSG_BIOS $E0D8
.define GRP_BIOS $E0DB

; allegedly "replacing KEY_BIOS in earlier BIOS revisions"
.define EX_MEMOPEN $E0DE

.define PSG_DRIVE $E0E1

;===============================
; misc locations
;===============================

.define MAX_MAPPING $FFF5

;===============================
; work ram
;===============================

.define USRVEC $2200
  .define IRQ2_JMP $2200
  .define IRQ_JMP $2202
  .define TIM_JMP $2204
  .define NMI_JMP $2206
  .define SYNC_JMP $2208
  .define RCR_JMP $220A
.define BGX1 $220C
.define BGX2 $220E
.define BGY1 $2210
.define BGY2 $2212

.define SAT_ADR $2214
.define SPRPTR $2216
.define SPRYL $2217
.define SPRYH $2218
.define SPRXL $2219
.define SPRXH $221A
.define SPRNL $221B
.define SPRNH $221C
.define SPRAL $221D
.define SPRAH $221E

.define COLOR_CMD $221F
.define BGC_PTR $2220
.define BGC_LEN $2222
.define SPRC_PTR $2223
.define SPRC_LEN $2225

.define JOYENA $2227
.define JOY $2228
.define JOYTRG $222D
.define JOYOLD $2232
.define IRQ_CNT $2241

;.define RNDSEED $2249
;  .define RNDL $2249
;  .define RNDH $224A
;  .define RNDM $224B

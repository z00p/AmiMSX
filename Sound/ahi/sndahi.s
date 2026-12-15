; sndahi.s: stereo output through AHI for a frozen emulator, one block a frame. MIT, see ../LICENSE.
;
; One AHI channel plays one dynamic AHIST_S16S sound that holds a ring of SA_SLOTS slots in fast
; RAM. AHI's SoundFunc hook queues the next slot when one starts. This is the shape Arnold ships,
; run frozen by the ahithaw spike (SPIKE.md). The OS must be thawed while it plays: sndthaw.s.
;
; It does the jobs of sndout.s (Paula) with the same register use, under Sa* names, so that an
; emulator keeps both and picks one at run time: SaOpen ~ SndOpen, SaStart ~ SndStart,
; SaFrame ~ SndFrame, SaPut ~ SndPut, SaStop ~ SndStop, SaStats ~ SndStats. sndout.s stays
; byte-identical to the emulators' copies.
;
; What goes in: signed 16-bit stereo, big-endian, interleaved (L, R, L, R), as sndout.s, at the
; mix rate SaOpen returns. AHI plays it 1:1 (no SetFreq trims), so the emulator mixes at that
; rate. SaFrame asks for 2 samples more when no block waits and 2 fewer when 2 or more wait, so
; the frame rate and the output clock agree on average. Pitch never moves.
;
; What the driver takes is measured, never steered by (7 Dec 2026, results/pce-2a/RESULTS.md):
; the hook adds up the samples of every block that starts (a repeat counts again), and on each
; frame a hook came in, SA_CMIN or more frames after a base taken SA_CSKIP frames into the stream,
; SaLearn sets SaCorr (16.16 samples a frame) = samples taken / frames - the nominal, within +-1/64
; of it. Both ends are frames a hook came in, so a driver that mixes in bursts (emu68hdmi: 4032
; samples, ~5 frames) is measured from the same point of its burst. SaCorr is a statistic only
; (SAS_CORR): on the A1200 it read -7 a frame (-0.9%), and that was not a clock. emu68hdmi lost
; whole 768-sample segments when its worker was held off (a ring lap: the HDMI replays a stale
; segment), while its clock ran at 48 kHz. Steering the fill to it squeezed every frame into fewer
; samples: 13-19 cents sharp. So a SaCorr well away from 0 means the stream loses audio: find what
; holds the driver off. SaCorr starts at 0 in SaOpen and when the frame changes (SaSetFrame), and
; is kept across SaStart; the base is taken again at every start.
;
; The OS: only SaLib, SaUnlib, SaOpen, SaPoll, SaStop and SaClose call it, and only where it may
; be called: with the OS alive, or in play from the main loop (T-pre) or from the yield (T-yield,
; StPoll = SaPoll). SaStart, SaFrame, SaPut and SaStats are plain code: frozen, any stack.
;
; Start watchdog (SPIKE.md: with Toccata in WinUAE about 1 start in 6 never streams). SaPoll
; starts the sound (AHI_SetSound IMM) once 2 blocks wait. When no hook comes within SaWdog
; frames, or a stream that ran goes SaWdog frames without one, it stops the sound (AHI_NOSOUND),
; waits SA_HUSH frames and starts it again, at most SA_RETRY times in a row: SA_GOOD frames of
; good streaming (no gap of SaWdog) clear the count again. Then it gives up:
; the sound off, and SaFrame returns D1 = -1, meaning "fall back to Paula" (StFreeze, then
; sndout.s's SndStart). Only hooks that come while the stream is live (SaRun) count: the driver
; calls the hook for the AHI_NOSOUND too, up to one mix buffer later (emu68hdmi: 4032 samples,
; 84 ms), and that one must not pass for a start. Only AHI_SetSound is called in play:
; AHI_ControlAudioA (AHIC_Play) waits on the driver, and on the A1200 that never returned while
; thawed.
;
; Bursty drivers (API 2, 12 Dec 2026, from AmiMSX's A1200 logs): Emu68 HDMI's plain modes mix about
; 4608 samples at a time, so the hook comes in bursts of 5-6 every 5-6 frames
; (AHIDB_MaxPlaySamples 14784). SaStart sizes the watchdog from that: SaWdog = the frames
; MaxPlaySamples lasts, rounded up, + 4, at least SA_WDOG (low latency keeps 10), at most
; SA_WDOGMAX. The ring has SA_SLOTS 16 (14 can wait), so a burst finds blocks waiting, and the
; retry count clears after SA_GOOD good frames, so trips far apart don't add up to a fall.
; SA_SLOTS, SA_WDOG, SA_WDOGMAX, SA_HUSH, SA_RETRY and SA_GOOD can be set before the INCLUDE.
;
; Calls. D0-D1/A0-A1 scratch, the rest kept.
;   SaLib      OS alive: open ahi.device alone (for sndmode.s before SaOpen) -> D0 = its base, 0 = none.
;   SaUnlib    OS alive: close it again. Not while SaOpen's audio is allocated.
;   SaOpen     A0 = SaCfg, OS alive -> D0.l = the mix rate in Hz (0 = failed), D1.l = 0 or SA_E_*.
;              Opens ahi.device (unless SaLib did), the mode, the ring and the sound, and sets AHI
;              playing (silence). A failure frees everything it got.
;   SaStart    Play start: the ring empty, the counters cleared. No OS call.
;   SaFrame    Once a frame -> D0.w = samples wanted (even), D1.l = blocks waiting, -1 = AHI gave up.
;   SaPut      A0 = samples, D0.w = count (SaFrame's). Main loop only. No OS call.
;   SaPoll     Once a frame where the OS may be called (above): starts, watches, restarts.
;   SaStop     Where the OS may be called: the sound off (AHI_NOSOUND, IMM). Before SaClose, and
;              when leaving play.
;   SaClose    OS alive: everything SaOpen got (and ahi.device, if SaOpen opened it).
;   SaSetFrame D0.l = the frame's new length, in SA_EFREQ ticks (speed modes).
;   SaStats    A0 = SAS_SIZE bytes out.
; The hook runs in AHI's context (an interrupt or the driver's task): it writes only SaRd and
; counters. SA_TEST = 1 (test builds) adds SaLose: that many starts are "lost" (no SetSound),
; to try the watchdog.
; Labels: Sa*, SA_*, SAS_*. Assemble with -devpac -nocase -m68020.

	IFND	SA_TEST
SA_TEST		= 0
	ENDC
	IFND	SA_STEER
SA_STEER	= 0		; 0: +-2 samples on every frame's fill; N: +-2 once every N frames, on the
			; window's lowest fill (bursty drivers: no per-frame flutter)
	ENDC
	IFND	SA_VOL
SA_VOL		= $10000	; the stream's AHI volume (Fixed): below 1 leaves headroom on HDMI
	ENDC

SA_API		= 2
	IFND	SA_SLOTS
SA_SLOTS	= 16		; ring slots, a power of two, at most 128 (API 1: 8)
	ENDC
SA_MAXN		= 1024		; sample frames a slot (4 bytes each); SaPoll's offset uses 2^10
	IFND	SA_WDOG
SA_WDOG		= 10		; frames to wait for a hook (the first, or the next while streaming), at least
	ENDC
	IFND	SA_WDOGMAX
SA_WDOGMAX	= 60		; SaWdog's ceiling for very long driver buffers
	ENDC
	IFND	SA_HUSH
SA_HUSH		= 8		; frames from the sound off to the restart (one mix buffer drains)
	ENDC
	IFND	SA_RETRY
SA_RETRY	= 2		; restarts in a row before giving up
	ENDC
	IFND	SA_GOOD
SA_GOOD		= 300		; frames of good streaming that clear the restart count (API 1: never)
	ENDC
SA_CSKIP	= 32		; frames into a stream before the rate's base is taken (the start's fill-up)
SA_CMIN		= 512		; frames from the base before the correction is set (then every hook frame)

SA_MODE		= 0		; .l AHI audio mode ID, 0 = AHI Prefs' default mode
SA_RATE		= 4		; .l mix rate to ask for, 0 = 48000
SA_EFREQ	= 8		; .l the frame clock: ticks a second (the E clock, or 1000000 for us)
SA_FRAMET	= 12		; .l the frame's length in those ticks, as measured
SA_SIZE		= 16

SA_E_DEVICE	= 1		; ahi.device would not open
SA_E_MODE	= 2		; AHI_AllocAudioA failed: no such mode, or the driver is busy
SA_E_RATE	= 3		; the mix rate needs more than SA_MAXN samples a frame
SA_E_MEMORY	= 4		; no memory for the ring
SA_E_SOUND	= 5		; AHI_LoadSound or AHIC_Play failed

SA_ST_IDLE	= 0		; SaState: not playing
SA_ST_WAIT	= 1		; blocks building up
SA_ST_PEND	= 2		; 2 blocks wait: SaPoll starts the sound
SA_ST_RUN	= 3		; started, no hook yet (the watchdog runs)
SA_ST_PLAY	= 4		; streaming
SA_ST_RETRY	= 5		; stopped by the watchdog: SaPoll starts it again after SA_HUSH frames
SA_ST_FAIL	= 6		; gave up: fall back to Paula

SAS_UNDER	= 0		; .l slots repeated (the first one at the start is expected)
SAS_OVER	= 4		; .l blocks dropped (ring full)
SAS_HOOKS	= 8		; .l SoundFunc calls
SAS_RESTARTS	= 12		; .l watchdog restarts
SAS_GAPMAX	= 16		; .l most frames in a row without a hook while streaming
SAS_RATE	= 20		; .l mix rate
SAS_NOMINAL	= 24		; .l samples a frame, 16.16
SAS_MODE	= 28		; .l the audio mode ID AHI used
SAS_MAXPLAY	= 32		; .l AHIDB_MaxPlaySamples
SAS_STATE	= 36		; .l SA_ST_*
SAS_NAME	= 40		; .l the mode's name (SaName, 64 bytes)
SAS_FRAMES	= 44		; .l SaFrame calls since SaStart
SAS_FILL	= 48		; .l x SA_SLOTS: frames by blocks waiting at SaFrame
SAS_CORR	= 48+4*SA_SLOTS	; .l the learned correction, 16.16 samples a frame (signed)
SAS_SIZE	= SAS_CORR+4

; exec, AHI (checked against the SDK's inline/ahi.h and devices/ahi.h)
SaLVOAllocMem	= -198
SaLVOFreeMem	= -210
SaLVOOpenDevice	= -444
SaLVOCloseDevice = -450
SaLVOCreateIORequest = -654
SaLVODeleteIORequest = -660
SaLVOCreateMsgPort = -666
SaLVODeleteMsgPort = -672
SaLVOAllocAudioA = -42
SaLVOFreeAudio	= -48
SaLVOControlAudioA = -60
SaLVOSetVol	= -66
SaLVOSetFreq	= -72
SaLVOSetSound	= -78
SaLVOLoadSound	= -90
SaLVOGetAudioAttrsA = -108
SA_AHIA_AudioID	= $80000001
SA_AHIA_MixFreq	= $80000002
SA_AHIA_Channels = $80000003
SA_AHIA_Sounds	= $80000004
SA_AHIA_SoundFunc = $80000005
SA_AHIC_Play	= $80000050
SA_AHIC_MixFreq_Query = $80000054
SA_AHIDB_AudioID = $80000064
SA_AHIDB_Name	= $8000806D
SA_AHIDB_BufferLen = $8000007A
SA_AHIDB_MaxPlaySamples = $8000007E

	SECTION	SaCode,CODE

; SaLib: ahi.device with no unit, for its library calls. Uses D0-D1/A0-A1.
SaLib:
	MOVE.L	SaAhi,D0
	BNE.S	.x
	MOVE.L	A6,-(SP)
	MOVE.L	4.W,A6
	JSR	SaLVOCreateMsgPort(A6)
	MOVE.L	D0,SaPort
	BEQ.S	.f
	MOVE.L	D0,A0
	MOVEQ	#80,D0			; sizeof(struct AHIRequest)
	JSR	SaLVOCreateIORequest(A6)
	MOVE.L	D0,SaReq
	BEQ.S	.f
	MOVE.L	D0,A1
	MOVE.W	#4,48(A1)		; ahir_Version
	LEA	SaDevName(PC),A0
	MOVE.L	#255,D0			; AHI_NO_UNIT
	MOVEQ	#0,D1
	JSR	SaLVOOpenDevice(A6)
	TST.L	D0
	BNE.S	.f
	MOVE.L	SaReq,A0
	MOVE.L	20(A0),SaAhi		; io_Device
	MOVE.L	(SP)+,A6
	MOVE.L	SaAhi,D0
.x:	RTS
.f:	BSR.S	SaUnlib0
	MOVE.L	(SP)+,A6
	MOVEQ	#0,D0
	RTS

SaUnlib:
	MOVE.L	A6,-(SP)
	MOVE.L	4.W,A6
	BSR.S	SaUnlib0
	MOVE.L	(SP)+,A6
	RTS
; A6 = exec. Whatever SaLib got.
SaUnlib0:
	TST.L	SaAhi
	BEQ.S	.r
	MOVE.L	SaReq,A1
	JSR	SaLVOCloseDevice(A6)
	CLR.L	SaAhi
.r:	MOVE.L	SaReq,D0
	BEQ.S	.p
	MOVE.L	D0,A0
	JSR	SaLVODeleteIORequest(A6)
	CLR.L	SaReq
.p:	MOVE.L	SaPort,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	JSR	SaLVODeleteMsgPort(A6)
	CLR.L	SaPort
.x:	RTS

SaOpen:
	MOVEM.L	D2-D4/A2-A3/A6,-(SP)
	MOVE.L	A0,A3
	SF	SaOwnLib
	MOVEQ	#SA_E_DEVICE,D4
	TST.L	SaAhi
	BNE.S	.lib
	BSR	SaLib
	TST.L	D0
	BEQ	.fail
	ST	SaOwnLib
.lib:	MOVEQ	#SA_E_MEMORY,D4		; the ring: fast RAM if there is any
	MOVE.L	4.W,A6
	MOVE.L	#SA_SLOTS*SA_MAXN*4,D0
	MOVE.L	#$10005,D1		; MEMF_PUBLIC|MEMF_FAST|MEMF_CLEAR
	JSR	SaLVOAllocMem(A6)
	TST.L	D0
	BNE.S	.rg
	MOVE.L	#SA_SLOTS*SA_MAXN*4,D0
	MOVE.L	#$10001,D1		; MEMF_PUBLIC|MEMF_CLEAR
	JSR	SaLVOAllocMem(A6)
.rg:	MOVE.L	D0,SaRing
	BEQ	.fail
	MOVE.L	D0,SaSInfo+4
	MOVEQ	#SA_E_MODE,D4
	MOVE.L	SA_MODE(A3),SaAllocTags+4
	MOVE.L	SA_RATE(A3),D0
	BNE.S	.r
	MOVE.L	#48000,D0
.r:	MOVE.L	D0,SaAllocTags+12
	LEA	SaAllocTags,A1
	MOVE.L	SaAhi,A6
	JSR	SaLVOAllocAudioA(A6)
	MOVE.L	D0,SaCtrl
	BEQ	.fail
	MOVE.L	D0,A2
	LEA	SaQueryTags,A1
	JSR	SaLVOControlAudioA(A6)
	MOVEQ	#-1,D0			; AHI_INVALID_ID: the ctrl's own mode
	MOVE.L	SaCtrl,A2
	LEA	SaAttrTags,A1
	JSR	SaLVOGetAudioAttrsA(A6)
	MOVEQ	#SA_E_RATE,D4
	MOVE.L	SA_EFREQ(A3),SaEFreq
	MOVE.L	SA_FRAMET(A3),D0
	BSR	SaNom
	MOVE.L	SaNfix,D0
	SWAP	D0
	CMP.W	#SA_MAXN-4,D0
	BHI	.fail
	MOVEQ	#SA_E_SOUND,D4
	MOVEQ	#0,D0
	MOVEQ	#1,D1			; AHIST_DYNAMICSAMPLE
	LEA	SaSInfo,A0
	MOVE.L	SaCtrl,A2
	JSR	SaLVOLoadSound(A6)
	TST.L	D0
	BNE	.fail
	BSR	SaPlayOn
	TST.L	D0
	BNE	.fail
	MOVEQ	#0,D0
	MOVE.L	#SA_VOL,D1
	MOVE.L	#$8000,D2
	MOVE.L	SaCtrl,A2
	MOVEQ	#1,D3			; AHISF_IMM
	JSR	SaLVOSetVol(A6)
	MOVEQ	#0,D0
	MOVE.L	SaRate,D1
	MOVE.L	SaCtrl,A2
	MOVEQ	#1,D2
	JSR	SaLVOSetFreq(A6)	; 1:1, no resampling in AHI
	MOVE.B	#SA_ST_IDLE,SaState
	MOVE.L	SaRate,D0
	MOVEQ	#0,D1
	BRA.S	.x
.fail:	BSR	SaFree
	MOVEQ	#0,D0
	MOVE.L	D4,D1
.x:	MOVEM.L	(SP)+,D2-D4/A2-A3/A6
	RTS

; SaPlayOn / SaPlayOff: AHIC_Play on or off -> D0 = 0 OK. Uses D0-D1/A0-A2, A6 = SaAhi after.
SaPlayOn:
	LEA	SaPlayTags,A1
	BRA.S	SaPlay
SaPlayOff:
	LEA	SaStopTags,A1
SaPlay:	MOVE.L	SaAhi,A6
	MOVE.L	SaCtrl,A2
	JMP	SaLVOControlAudioA(A6)

; SaFree: the audio and the ring (and the device, if SaOpen opened it). Uses D0-D1/A0-A2/A6.
SaFree:
	SF	SaRun
	MOVE.L	SaCtrl,D0
	BEQ.S	.c
	BSR.S	SaPlayOff
	MOVE.L	SaCtrl,A2
	JSR	SaLVOFreeAudio(A6)
	CLR.L	SaCtrl
.c:	MOVE.L	4.W,A6
	MOVE.L	SaRing,D0
	BEQ.S	.r
	MOVE.L	D0,A1
	MOVE.L	#SA_SLOTS*SA_MAXN*4,D0
	JSR	SaLVOFreeMem(A6)
	CLR.L	SaRing
.r:	TST.B	SaOwnLib
	BEQ.S	.x
	SF	SaOwnLib
	BSR	SaUnlib0
.x:	MOVE.B	#SA_ST_IDLE,SaState
	RTS

SaClose:
	MOVEM.L	D2-D4/A2/A6,-(SP)
	BSR	SaHush
	BSR.S	SaFree
	MOVEM.L	(SP)+,D2-D4/A2/A6
	RTS

; SaNom: D0 = the frame in SaEFreq ticks -> SaNfix = SaRate * D0 / SaEFreq, 16.16. Uses D0-D1.
SaNom:
	MOVEM.L	D2-D3,-(SP)
	MOVE.L	SaRate,D1
	MULU.L	D0,D2:D1
	DIVU.L	SaEFreq,D2:D1		; D1 = whole samples, D2 = remainder
	MOVE.L	D2,D3			; (remainder << 16) / SaEFreq
	SWAP	D3
	CLR.W	D3
	CLR.W	D2
	SWAP	D2
	DIVU.L	SaEFreq,D2:D3
	SWAP	D1
	CLR.W	D1
	OR.W	D3,D1
	MOVE.L	D1,SaNfix
	ASR.L	#6,D1			; the correction's bounds: +-1/64 of the nominal
	MOVE.L	D1,SaCMax
	NEG.L	D1
	MOVE.L	D1,SaCMin
	CLR.L	SaCorr
	MOVEM.L	(SP)+,D2-D3
	RTS

SaSetFrame:
	BRA.S	SaNom

SaStart:
	SF	SaRun
	CLR.B	SaWr
	CLR.B	SaRd
	CLR.B	SaTries
	CLR.L	SaGood
	BSR	SaWdogSet
	CLR.L	SaNAcc
	CLR.L	SaCBaseF
	CLR.L	SaUnder
	CLR.L	SaOver
	CLR.L	SaHooks
	CLR.L	SaLive
	CLR.L	SaHookSeen
	CLR.L	SaNoHook
	CLR.L	SaGapMax
	CLR.L	SaRestarts
	CLR.L	SaFrames
	LEA	SaFill,A0
	MOVEQ	#SA_SLOTS-1,D0
.f:	CLR.L	(A0)+
	DBF	D0,.f
	IFNE	SA_STEER
	ST	SaFMin
	MOVE.B	#SA_STEER,SaSteerN
	ENDC
	MOVE.B	#SA_ST_WAIT,SaState
	RTS

; SaWdogSet (SaStart): SaWdog = the frames AHIDB_MaxPlaySamples lasts, rounded up, + 4, within
; SA_WDOG and SA_WDOGMAX. Uses D0-D1.
SaWdogSet:
	MOVE.L	#SA_WDOG,SaWdog
	MOVE.L	SaNfix,D1		; samples a frame, 16.16
	BEQ.S	.x
	MOVE.L	SaMaxPlay,D0
	BEQ.S	.x
	CMP.L	#$FFFF,D0
	BHI.S	.big
	SWAP	D0
	CLR.W	D0			; << 16
	ADD.L	D1,D0
	SUBQ.L	#1,D0			; rounded up
	BCS.S	.big
	DIVU.L	D1,D0
	ADDQ.L	#4,D0
	CMP.L	#SA_WDOG,D0
	BLS.S	.x
	CMP.L	#SA_WDOGMAX,D0
	BHI.S	.big
	MOVE.L	D0,SaWdog
.x:	RTS
.big:	MOVE.L	#SA_WDOGMAX,SaWdog
	RTS

	CNOP	0,4
SaFrame:
	ADDQ.L	#1,SaFrames
	MOVE.L	SaLive,D0		; frames without a live hook while streaming
	CMP.L	SaHookSeen,D0
	BEQ.S	.nh
	MOVE.L	D0,SaHookSeen
	CLR.L	SaNoHook
	BSR	SaLearn			; a hook came this frame: the driver's rate
	BRA.S	.g
.nh:	CMP.B	#SA_ST_PLAY,SaState
	BNE.S	.g
	ADDQ.L	#1,SaNoHook
	MOVE.L	SaNoHook,D0
	CMP.L	SaGapMax,D0
	BLS.S	.g
	MOVE.L	D0,SaGapMax
.g:	MOVEQ	#0,D1			; blocks waiting
	MOVE.B	SaWr,D1
	SUB.B	SaRd,D1
	MOVE.L	D1,D0
	CMP.W	#SA_SLOTS-1,D0
	BLS.S	.fl
	MOVEQ	#SA_SLOTS-1,D0
.fl:	ADDQ.L	#1,(SaFill.L,D0.W*4)
	MOVE.L	SaNAcc,D0		; nominal, fraction carried, whole samples even
	ADD.L	SaNfix,D0
	MOVE.L	D0,A0
	AND.L	#$FFFE0000,D0
	SUB.L	D0,A0
	MOVE.L	A0,SaNAcc
	SWAP	D0
	TST.B	SaRun			; +-2 on the fill once the sound runs
	BEQ.S	.n
	IFEQ	SA_STEER
	TST.W	D1
	BNE.S	.hi
	ADDQ.W	#2,D0
	BRA.S	.n
.hi:	CMP.W	#2,D1
	BCS.S	.n
	SUBQ.W	#2,D0
	ELSE
	CMP.B	SaFMin,D1		; the window's lowest fill
	BCC.S	.s1
	MOVE.B	D1,SaFMin
.s1:	SUBQ.B	#1,SaSteerN
	BNE.S	.n
	MOVE.B	#SA_STEER,SaSteerN
	TST.B	SaFMin
	BNE.S	.s2
	ADDQ.W	#2,D0			; the trough reached empty: 2 more
	BRA.S	.s3
.s2:	CMP.B	#2,SaFMin
	BCS.S	.s3
	SUBQ.W	#2,D0			; 2 or more left at the trough: 2 fewer
.s3:	ST	SaFMin
	ENDC
.n:	CMP.W	#SA_MAXN,D0
	BLS.S	.m
	MOVE.W	#SA_MAXN,D0
.m:	CMP.B	#SA_ST_FAIL,SaState
	BNE.S	.x
	MOVEQ	#-1,D1
.x:	RTS

	CNOP	0,4
; SaLearn (SaFrame, a frame a hook came in): the driver's rate since the base -> SaCorr.
; Uses D0-D1.
SaLearn:
	CMP.B	#SA_ST_PLAY,SaState
	BNE	.x
	MOVE.L	SaFrames,D0
	TST.L	SaCBaseF
	BNE.S	.ba
	MOVE.L	D0,D1
	SUB.L	SaStartFr,D1
	CMP.L	#SA_CSKIP,D1
	BCS	.x
	MOVE.L	D0,SaCBaseF		; the base: this frame and the samples taken so far
	MOVE.L	SaCons,SaCBaseC
	RTS
.ba:	SUB.L	SaCBaseF,D0		; frames since the base
	CMP.L	#SA_CMIN,D0
	BCS	.x
	MOVE.L	D2,-(SP)
	MOVE.L	SaCons,D1
	SUB.L	SaCBaseC,D1		; samples taken since
	MOVE.L	D1,D2
	CLR.W	D2
	SWAP	D2
	SWAP	D1
	CLR.W	D1			; D2:D1 = samples << 16
	DIVU.L	D0,D2:D1		; 16.16 samples a frame
	BVS.S	.p
	SUB.L	SaNfix,D1
	CMP.L	SaCMax,D1
	BLE.S	.lw
	MOVE.L	SaCMax,D1
.lw:	CMP.L	SaCMin,D1
	BGE.S	.st
	MOVE.L	SaCMin,D1
.st:	MOVE.L	D1,SaCorr
.p:	MOVE.L	(SP)+,D2
.x:	RTS

SaPut:
	CMP.B	#SA_ST_FAIL,SaState
	BEQ.S	.x
	MOVE.B	SaWr,D1
	SUB.B	SaRd,D1
	CMP.B	#SA_SLOTS-2,D1		; the 2 slots AHI holds (playing, queued) stay untouched
	BCS.S	.room
	ADDQ.L	#1,SaOver		; full: this frame's block is dropped
.x:	RTS
.room:	MOVEQ	#0,D1
	MOVE.B	SaWr,D1
	AND.W	#SA_SLOTS-1,D1
	AND.L	#$FFFF,D0
	CMP.W	#SA_MAXN,D0
	BLS.S	.c
	MOVE.W	#SA_MAXN,D0
.c:	MOVE.L	D0,(SaLen.L,D1.W*4)
	MOVE.L	SaRing,A1
	MULU.W	#SA_MAXN*4,D1
	ADD.L	D1,A1
	SUBQ.W	#1,D0
	BMI.S	.e
.l:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.l
.e:	ADDQ.B	#1,SaWr			; publish after the block is written
	CMP.B	#SA_ST_WAIT,SaState
	BNE.S	.x
	MOVE.B	SaWr,D1
	SUB.B	SaRd,D1
	CMP.B	#2,D1
	BCS.S	.x
	MOVE.B	#SA_ST_PEND,SaState
	RTS

SaPoll:
	MOVEM.L	D2-D4/A2/A6,-(SP)
	MOVE.B	SaState,D2
	CMP.B	#SA_ST_RUN,D2
	BEQ	.watch
	CMP.B	#SA_ST_PLAY,D2
	BEQ	.play
	CMP.B	#SA_ST_PEND,D2
	BEQ.S	.start
	CMP.B	#SA_ST_RETRY,D2
	BNE	.x
	MOVE.L	SaFrames,D0		; the hush's own hook drains first
	SUB.L	SaStartFr,D0
	CMP.L	#SA_HUSH,D0
	BCS	.x
.start:	MOVE.B	SaWr,D0			; 2 blocks wait: start from the newest two
	SUB.B	SaRd,D0
	CMP.B	#2,D0
	BCS	.x
	BEQ.S	.s2
	MOVE.B	SaWr,D0
	SUBQ.B	#2,D0
	MOVE.B	D0,SaRd
.s2:	MOVE.L	SaFrames,SaStartFr
	MOVE.L	SaLive,SaHooks0
	MOVE.L	SaLive,SaHookSeen
	CLR.L	SaNoHook
	MOVE.B	#SA_ST_RUN,SaState
	IFNE	SA_TEST
	TST.B	SaLose
	BEQ.S	.real
	SUBQ.B	#1,SaLose		; a lost start: nothing reaches AHI
	BRA	.x
.real:
	ENDC
	MOVEQ	#0,D1			; the oldest slot now (IMM), the hook queues the rest
	MOVE.B	SaRd,D1
	AND.W	#SA_SLOTS-1,D1
	MOVE.L	(SaLen.L,D1.W*4),D3
	MOVE.L	D3,SaNextLen		; (the hook counts it when it starts)
	CLR.L	SaCurLen
	CLR.L	SaCBaseF		; the rate's base again
	MOVE.L	D1,D2
	MOVEQ	#10,D0
	LSL.L	D0,D2			; offset in sample frames (SA_MAXN = 2^10)
	ADDQ.B	#1,SaRd
	ST	SaRun
	MOVEQ	#0,D0
	MOVEQ	#0,D1
	MOVE.L	SaCtrl,A2
	MOVEQ	#1,D4			; AHISF_IMM
	MOVE.L	SaAhi,A6
	JSR	SaLVOSetSound(A6)
	BRA	.x
.watch:	MOVE.L	SaLive,D0
	CMP.L	SaHooks0,D0
	BEQ.S	.w1
	MOVE.B	#SA_ST_PLAY,SaState	; streaming: from now on the stall check
	BRA.S	.x
.play:	MOVE.L	SaNoHook,D0		; SaFrame counts the frames since the last live hook
	CMP.L	SaWdog,D0
	BCC.S	.w2
	ADDQ.L	#1,SaGood		; streaming well: SA_GOOD frames clear the restart count
	CMP.L	#SA_GOOD,SaGood
	BCS.S	.x
	CLR.B	SaTries
	BRA.S	.x
.w1:	MOVE.L	SaFrames,D0
	SUB.L	SaStartFr,D0
	CMP.L	SaWdog,D0
	BCS.S	.x
.w2:	BSR.S	SaHush			; no hook in time: the sound off (AHI_SetSound only: AHIC_Play
					; off/on hung emu68hdmi while thawed, its stop waits)
	CLR.L	SaGood
	MOVE.L	SaFrames,SaStartFr	; the restart waits SA_HUSH frames from here
	CMP.B	#SA_RETRY,SaTries
	BCC.S	.fail
	ADDQ.B	#1,SaTries
	ADDQ.L	#1,SaRestarts
	MOVE.B	#SA_ST_RETRY,SaState
	BRA.S	.x
.fail:	MOVE.B	#SA_ST_FAIL,SaState
.x:	MOVEM.L	(SP)+,D2-D4/A2/A6
	RTS

SaStop:
	MOVEM.L	D2-D4/A2/A6,-(SP)
	BSR.S	SaHush
	CMP.B	#SA_ST_FAIL,SaState
	BEQ.S	.x
	MOVE.B	#SA_ST_IDLE,SaState
.x:	MOVEM.L	(SP)+,D2-D4/A2/A6
	RTS

; SaHush: the hook queues nothing more, the channel off. Uses D0-D4/A0-A2/A6.
SaHush:
	SF	SaRun
	MOVE.L	SaCtrl,D0
	BEQ.S	.x
	MOVE.L	D0,A2
	MOVEQ	#0,D0
	MOVEQ	#-1,D1			; AHI_NOSOUND
	MOVEQ	#0,D2
	MOVEQ	#0,D3
	MOVEQ	#1,D4			; AHISF_IMM
	MOVE.L	SaAhi,A6
	JSR	SaLVOSetSound(A6)
.x:	RTS

SaStats:
	MOVE.L	SaUnder,SAS_UNDER(A0)
	MOVE.L	SaOver,SAS_OVER(A0)
	MOVE.L	SaHooks,SAS_HOOKS(A0)
	MOVE.L	SaRestarts,SAS_RESTARTS(A0)
	MOVE.L	SaGapMax,SAS_GAPMAX(A0)
	MOVE.L	SaRate,SAS_RATE(A0)
	MOVE.L	SaNfix,SAS_NOMINAL(A0)
	MOVE.L	SaCorr,SAS_CORR(A0)
	MOVE.L	SaModeGot,SAS_MODE(A0)
	MOVE.L	SaMaxPlay,SAS_MAXPLAY(A0)
	MOVEQ	#0,D0
	MOVE.B	SaState,D0
	MOVE.L	D0,SAS_STATE(A0)
	MOVE.L	#SaName,SAS_NAME(A0)
	MOVE.L	SaFrames,SAS_FRAMES(A0)
	LEA	SAS_FILL(A0),A0
	LEA	SaFill,A1
	MOVEQ	#SA_SLOTS-1,D0
.f:	MOVE.L	(A1)+,(A0)+
	DBF	D0,.f
	RTS

; SaHook: AHI's SoundFunc (A0 hook, A2 ctrl, A1 message). A slot has started: queue the next
; waiting one; none waiting = an underrun (the playing slot repeats). Writes only SaRd and counters.
	CNOP	0,4
SaHook:
	MOVEM.L	D2-D4/A6,-(SP)
	ADDQ.L	#1,SaHooks
	TST.B	SaRun
	BEQ.S	.x
	ADDQ.L	#1,SaLive		; a hook of the live stream (not the hush's)
	MOVE.L	SaNextLen,D0		; the block starting now: the one queued last, or the playing one again
	BEQ.S	.rp
	MOVE.L	D0,SaCurLen
	CLR.L	SaNextLen
.rp:	MOVE.L	SaCurLen,D0
	ADD.L	D0,SaCons		; the driver's samples (SaLearn)
	MOVE.B	SaWr,D0
	CMP.B	SaRd,D0
	BEQ.S	.u
	MOVEQ	#0,D1
	MOVE.B	SaRd,D1
	AND.W	#SA_SLOTS-1,D1
	MOVE.L	(SaLen.L,D1.W*4),D3
	MOVE.L	D3,SaNextLen
	MOVE.L	D1,D2
	MOVEQ	#10,D0
	LSL.L	D0,D2
	ADDQ.B	#1,SaRd
	MOVEQ	#0,D0
	MOVEQ	#0,D1
	MOVEQ	#0,D4			; AHISF_NONE: after the playing one
	MOVE.L	SaAhi,A6
	JSR	SaLVOSetSound(A6)
	BRA.S	.x
.u:	ADDQ.L	#1,SaUnder
.x:	MOVEM.L	(SP)+,D2-D4/A6
	MOVEQ	#0,D0
	RTS

SaDevName:	DC.B	"ahi.device",0
		EVEN

	SECTION	SaData,DATA	; tags written at run time (not in code: Emu68's JIT)
	CNOP	0,4
SaAhi:		DC.L	0		; ahi.device base, for sndmode.s too
SaHookStr:	DC.L	0,0,SaHook,0,0	; struct Hook: h_MinNode, h_Entry, h_SubEntry, h_Data
SaAllocTags:	DC.L	SA_AHIA_AudioID,0
		DC.L	SA_AHIA_MixFreq,48000
		DC.L	SA_AHIA_Channels,1
		DC.L	SA_AHIA_Sounds,1
		DC.L	SA_AHIA_SoundFunc,SaHookStr
		DC.L	0
SaQueryTags:	DC.L	SA_AHIC_MixFreq_Query,SaRate,0
SaAttrTags:	DC.L	SA_AHIDB_MaxPlaySamples,SaMaxPlay
		DC.L	SA_AHIDB_AudioID,SaModeGot
		DC.L	SA_AHIDB_BufferLen,64
		DC.L	SA_AHIDB_Name,SaName
		DC.L	0
SaPlayTags:	DC.L	SA_AHIC_Play,1,0
SaStopTags:	DC.L	SA_AHIC_Play,0,0
SaSInfo:	DC.L	3,0,SA_SLOTS*SA_MAXN	; AHIST_S16S, the ring, its length in sample frames

	SECTION	SaBss,BSS
	CNOP	0,4
SaPort:		DS.L	1
SaReq:		DS.L	1
SaCtrl:		DS.L	1
SaRing:		DS.L	1
SaRate:		DS.L	1
SaEFreq:	DS.L	1
SaNfix:		DS.L	1
SaNAcc:		DS.L	1
SaCorr:		DS.L	1		; the learned correction, 16.16 samples a frame
SaCons:		DS.L	1		; samples the driver has taken since the start (the hook)
SaCurLen:	DS.L	1		; the block playing, samples (the hook)
SaNextLen:	DS.L	1		; the block queued after it, 0 = none (the hook, SaPoll)
SaCBaseF:	DS.L	1		; the rate's base: SaFrames then, 0 = not yet
SaCBaseC:	DS.L	1		; and SaCons then
SaCMax:		DS.L	1
SaCMin:		DS.L	1
SaMaxPlay:	DS.L	1
SaModeGot:	DS.L	1
SaUnder:	DS.L	1
SaOver:		DS.L	1
SaHooks:	DS.L	1
SaHooks0:	DS.L	1
SaLive:		DS.L	1		; hooks while SaRun was set (the watchdog's evidence)
SaHookSeen:	DS.L	1
SaNoHook:	DS.L	1
SaGapMax:	DS.L	1
SaRestarts:	DS.L	1
SaWdog:		DS.L	1		; this stream's watchdog, frames (SaWdogSet)
SaGood:		DS.L	1		; frames streamed well since the last trip
SaFrames:	DS.L	1
SaStartFr:	DS.L	1
SaLen:		DS.L	SA_SLOTS	; each slot's length, sample frames
SaFill:		DS.L	SA_SLOTS
SaName:		DS.B	64
SaWr:		DS.B	1		; the next slot to write (main loop)
SaRd:		DS.B	1		; the next slot to hand to AHI (hook, SaPoll)
SaRun:		DS.B	1		; the hook queues slots
SaState:	DS.B	1
SaTries:	DS.B	1
	IFNE	SA_STEER
SaFMin:		DS.B	1		; SA_STEER: the lowest fill this window
SaSteerN:	DS.B	1		; SA_STEER: frames left in the window
	ENDC
SaOwnLib:	DS.B	1
SaLose:		DS.B	1		; SA_TEST: starts to lose

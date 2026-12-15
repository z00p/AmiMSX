; OpllTime: how long the Accurate FM engine (Sound/opll.s, the emu2413
; 1.6.4 port) takes a frame. A test tool for AmiMSX's FM work, not part of
; the emulator. Runs with the OS alive: no takeover, no hardware access;
; Forbid only around each timed frame; exits by itself when done (Ctrl-C
; stops it between frames).
;
;   OpllTime LOGS/M, SECS/K/N, WARM/K/N, HASH/S, CAL/S
;
; Each log (tools/opll_log.py's binary write log) is played from its start
; into a fresh engine, a PAL Amiga frame at a time: 995.9 chip samples a
; frame (49,716 Hz x 71,051 / 3,546,895 s, the fraction carried), each write
; at its own sample, as AmiMSX will. WARM seconds (default 1) untimed, then
; SECS seconds (default 20) timed with timer.device's E-clock per frame.
; Prints the average and the slowest frame for each log; with two logs (the
; 9-channel one first, the 1-channel one second) also what a sounding channel
; costs over a silent one (the engine runs all 18 slots every sample).
;
; HASH: plays each whole log, untimed, and prints the FNV-1a hash of the
; mix words, which must equal tools/opll/opllref's for the same log (the
; bit-exact check on a real 68k).
;
; CAL: before the logs (or alone), times short loops of one kind of
; instruction (register ALU, loads, stores, indexed table loads, multiply,
; taken and untaken branches, BSR/RTS, JSR (An)/RTS) and prints the time an
; instruction for each: what the machine (or a JIT such as Emu68's) charges
; for each kind. 16 million instructions a kind: a fraction of a second on a
; PiStorm, seconds on a real 68030.
;
; Build (from the repository's root), one binary per engine variant:
;   vasmm68k_mot -devpac -nocase -m68020 -Fhunkexe -nosym -o OpllTime tools/opll/OpllTime.s
;   ... -DOPLLSKIP=1 -o OpllTime_Exact   (silent channels skipped, bit-exact)
;   ... -DOPLLSKIP=2 -o OpllTime_Fast    (silent channels frozen)
; Each with the MSX's FM output filter (the default, as AmiMSX); add
; -DOPLLRAW for the chip's own mix (opllref -r's hash).

_LVOOpenLibrary	= -552
_LVOCloseLibrary = -414
_LVOOpenDevice	= -444
_LVOCloseDevice	= -450
_LVORawDoFmt	= -522
_LVOForbid	= -132
_LVOFindTask	= -294
_LVOPermit	= -138
_LVOAllocVec	= -684
_LVOFreeVec	= -690
_LVOSetSignal	= -306
_LVOOpen	= -30
_LVOClose	= -36
_LVORead	= -42
_LVOWrite	= -48
_LVOOutput	= -60
_LVOSeek	= -66
_LVOReadArgs	= -798
_LVOFreeArgs	= -858
_LVOPutStr	= -948
_LVOReadEClock	= -60

MFIX	= $03E3E742		; chip samples a PAL frame, 16.16 (995.9033)
FRAMEUS	= 20032			; a PAL frame: 71,051 colour clocks, in us
MAXLOGS	= 4
CALN	= 1000000		; CAL: loop iterations (16 instructions each)

	SECTION	oplltime,CODE

Start:	move.l	4.w,a6
	move.l	a6,ExecB
	btst	#1,297(a6)		; AttnFlags: a 68020 or better
	beq	Exit20
	lea	DosName(pc),a1
	moveq	#37,d0
	jsr	_LVOOpenLibrary(a6)
	move.l	d0,DosB
	beq	Exit20
	move.l	ExecB,a6		; no DOS requesters (a wrong name must
	sub.l	a1,a1			; fail, not wait for a disk)
	jsr	_LVOFindTask(a6)
	move.l	d0,a0
	move.l	184(a0),OldWin		; pr_WindowPtr
	moveq	#-1,d1
	move.l	d1,184(a0)
	move.l	DosB,a6
	move.l	#20,Secs		; defaults: 20 s timed, 1 s warm-up
	move.l	#1,Warm
	lea	Template(pc),a0
	move.l	a0,d1
	move.l	#ArgArr,d2
	moveq	#0,d3
	jsr	_LVOReadArgs(a6)
	move.l	d0,RdArgs
	beq	BadArgs
	tst.l	ArgArr+16		; CAL
	bne.s	.s0
	tst.l	ArgArr			; no CAL: logs needed
	beq	BadArgs
.s0:	move.l	ArgArr+4,d0		; SECS
	beq.s	.s1
	move.l	d0,a0
	move.l	(a0),Secs
.s1:	move.l	ArgArr+8,d0		; WARM
	beq.s	.s2
	move.l	d0,a0
	move.l	(a0),Warm
.s2:
	move.l	ExecB,a6		; the engine's block
	move.l	#OP_SIZE+16,d0
	move.l	#$10000,d1		; MEMF_CLEAR (fast RAM if any)
	jsr	_LVOAllocVec(a6)
	move.l	d0,State
	beq	NoMem
	lea	TimerName(pc),a0
	moveq	#0,d0
	lea	TimerIO,a1
	moveq	#0,d1
	jsr	_LVOOpenDevice(a6)
	tst.l	d0
	bne	NoTimer
	move.l	TimerIO+20,TimerB
	move.l	TimerB,a6
	lea	EVal,a0
	jsr	_LVOReadEClock(a6)
	move.l	d0,EFreq
	divu.l	#1000,d0
	move.l	d0,EFreqK
	lea	Args,a1			; the header
	move.l	EFreq,(a1)
	move.l	ExecB,a0
	moveq	#0,d0
	move.w	296(a0),d0
	move.l	d0,4(a1)
	move.l	Secs,8(a1)
	move.l	Warm,12(a1)
	lea	HdrFmt(pc),a0
	bsr	Print
	tst.l	ArgArr+16
	beq.s	.nc
	bsr	Calib
.nc:	move.l	ArgArr,d0		; the logs
	beq	Done
	move.l	d0,a2
	moveq	#0,d7
LogLp:	move.l	(a2)+,d0
	beq	LogsDone
	cmp.w	#MAXLOGS,d7
	bcc	LogsDone
	move.l	a2,-(sp)
	move.l	d7,-(sp)
	move.l	d0,LogName
	bsr	LoadLog
	tst.l	LogBuf
	beq.s	LogNx
	tst.l	ArgArr+12		; HASH
	bne.s	LogH
	bsr	TimeLog
	move.l	(sp),d7
	lea	Res,a0
	move.l	AvgX100,(a0,d7.w*8)
	move.l	MAvgX100,4(a0,d7.w*8)
	bra.s	LogF
LogH:	bsr	HashLog
LogF:	move.l	ExecB,a6
	move.l	LogBuf,a1
	jsr	_LVOFreeVec(a6)
	clr.l	LogBuf
	addq.l	#1,NLogs
LogNx:	move.l	(sp)+,d7
	move.l	(sp)+,a2
	addq.w	#1,d7
	tst.l	Broken
	beq	LogLp
LogsDone:
	tst.l	ArgArr+12		; two timed logs: the cost a channel
	bne	Done
	cmp.l	#2,NLogs
	bcs	Done
	tst.l	Broken
	bne	Done
	lea	Res,a0
	move.l	(a0),d0			; 9-channel average (us x 100)
	sub.l	8(a0),d0		; - the 1-channel one = 8 channels
	bpl.s	.d1
	moveq	#0,d0
.d1:	lsr.l	#3,d0			; one channel (us x 100)
	move.l	d0,PerCh
	lea	Args,a1
	move.l	d0,d2
	divul.l	#100,d3:d2
	move.l	d2,(a1)
	move.l	d3,4(a1)
	move.l	d0,d1			; ns x 10 a channel-sample:
	mulu.l	#100,d1			; us x 100 x 100 / M
	move.l	4(a0),d2		; (M x 100)
	divu.l	#100,d2
	tst.l	d2
	beq	Done
	divu.l	d2,d1
	move.l	d1,d2
	divul.l	#10,d3:d2
	move.l	d2,8(a1)
	move.l	d3,12(a1)
	move.l	8(a0),d1		; the rest: the 1-channel log less one
	sub.l	PerCh,d1		; channel (us)
	bpl.s	.d2
	moveq	#0,d1
.d2:	divu.l	#100,d1
	move.l	d1,16(a1)
	lea	ChanFmt(pc),a0
	bsr	Print

Done:	lea	TimerIO,a1
	move.l	ExecB,a6
	jsr	_LVOCloseDevice(a6)
NoTimer: move.l	ExecB,a6
	move.l	State,a1
	jsr	_LVOFreeVec(a6)
NoMem:	move.l	DosB,a6
	move.l	RdArgs,d1
	jsr	_LVOFreeArgs(a6)
	moveq	#0,d0
	tst.l	Broken
	beq.s	CloseDos
	moveq	#5,d0
	bra.s	CloseDos
BadArgs: lea	UsageTxt(pc),a0
	move.l	a0,d1
	jsr	_LVOPutStr(a6)
	moveq	#20,d0
CloseDos:
	move.l	d0,-(sp)
	move.l	ExecB,a6
	sub.l	a1,a1
	jsr	_LVOFindTask(a6)
	move.l	d0,a0
	move.l	OldWin,184(a0)
	move.l	DosB,a1
	jsr	_LVOCloseLibrary(a6)
	move.l	(sp)+,d0
	rts
Exit20:	moveq	#20,d0
	rts

; -------------------------------------> LoadLog: LogName -> LogBuf (or 0).
LoadLog:
	clr.l	LogBuf
	move.l	DosB,a6
	move.l	LogName,d1
	move.l	#1005,d2		; MODE_OLDFILE
	jsr	_LVOOpen(a6)
	move.l	d0,FH
	beq	LdBad
	move.l	d0,d1
	moveq	#0,d2
	moveq	#1,d3			; OFFSET_END
	jsr	_LVOSeek(a6)
	move.l	FH,d1
	moveq	#0,d2
	moveq	#-1,d3			; OFFSET_BEGINNING: returns the size
	jsr	_LVOSeek(a6)
	move.l	d0,LogSize
	ble	LdClose
	move.l	ExecB,a6
	addq.l	#8,d0
	moveq	#0,d1
	jsr	_LVOAllocVec(a6)
	move.l	d0,LogBuf
	beq	LdClose
	move.l	DosB,a6
	move.l	FH,d1
	move.l	LogBuf,d2
	move.l	LogSize,d3
	jsr	_LVORead(a6)
	cmp.l	LogSize,d0
	bne.s	LdFree
	move.l	LogBuf,a0
	cmp.l	#'OPLG',(a0)
	bne.s	LdFree
	move.l	4(a0),d0		; writes x 8 + 12 must fit
	lsl.l	#3,d0
	add.l	#12,d0
	cmp.l	LogSize,d0
	bhi.s	LdFree
LdClose: move.l	DosB,a6
	move.l	FH,d1
	jsr	_LVOClose(a6)
	tst.l	LogBuf
	bne.s	LdOk
LdBad:	lea	Args,a1
	move.l	LogName,(a1)
	lea	BadLogFmt(pc),a0
	bsr	Print
LdOk:	rts
LdFree:	move.l	ExecB,a6
	move.l	LogBuf,a1
	jsr	_LVOFreeVec(a6)
	clr.l	LogBuf
	bra.s	LdClose

; -------------------------------------> Play: a fresh engine on LogBuf.
PlayInit:
	move.l	State,a6
	bsr	OpllInit
	move.l	LogBuf,a0
	move.l	4(a0),WLeft
	move.l	8(a0),LogEnd
	lea	12(a0),a0
	move.l	a0,WPtr
	clr.l	KPos
	clr.l	MAcc
	rts

; One PAL frame: the writes at their samples, the engine between them.
; Out: FrameM = the frame's samples (0: the log has ended).
PlayFrame:
	move.l	MAcc,d0
	add.l	#MFIX,d0
	move.l	d0,d1
	clr.w	d1
	swap	d1			; M
	and.l	#$FFFF,d0
	move.l	d0,MAcc
	move.l	KPos,d0
	add.l	d1,d0
	cmp.l	LogEnd,d0
	bls.s	.pf0
	move.l	LogEnd,d0
.pf0:	move.l	d0,FEnd
	sub.l	KPos,d0
	move.l	d0,FrameM
	beq	.pfx
	lea	OutBuf,a4
	move.l	a4,OutPtr
.pf1:	move.l	WLeft,d0		; writes due (at or before this sample)
	beq.s	.pf3
	move.l	WPtr,a0
	move.l	(a0),d0
	cmp.l	KPos,d0
	bhi.s	.pf2
	moveq	#0,d0
	moveq	#0,d1
	move.b	4(a0),d0
	move.b	5(a0),d1
	addq.l	#8,WPtr
	subq.l	#1,WLeft
	move.l	State,a6
	bsr	OpllWrite
	bra.s	.pf1
.pf2:	cmp.l	FEnd,d0			; the engine to the next write or the
	bcs.s	.pf4			; frame's end
.pf3:	move.l	FEnd,d0
.pf4:	move.l	d0,d7
	sub.l	KPos,d7
	beq.s	.pf5
	move.l	d0,KPos
	move.l	State,a6
	move.l	OutPtr,a4
	bsr	OpllRender
	move.l	a4,OutPtr
.pf5:	move.l	KPos,d0
	cmp.l	FEnd,d0
	bcs.s	.pf1
.pfx:	rts

; -------------------------------------> TimeLog: WARM s untimed, SECS s
; timed. Out: AvgX100 (us x 100 a frame), MAvgX100 (samples x 100 a frame).
TimeLog:
	bsr	PlayInit
	move.l	Warm,d0
	mulu.l	#50,d0
	move.l	d0,FLeft
	beq.s	.tw2
.tw1:	bsr	PlayFrame
	tst.l	FrameM
	beq.s	.tw2
	subq.l	#1,FLeft
	bne.s	.tw1
.tw2:	move.l	Secs,d0
	mulu.l	#50,d0
	move.l	d0,FLeft
	clr.l	TFrames
	clr.l	TTicks
	clr.l	TMax
	clr.l	TSamp
TmLp:	tst.l	FLeft
	beq	TmEnd
	move.l	ExecB,a6
	moveq	#0,d0
	moveq	#0,d1
	jsr	_LVOSetSignal(a6)
	btst	#12,d0			; Ctrl-C: stop
	beq.s	.tm0
	move.l	#$1000,d1
	moveq	#0,d0
	jsr	_LVOSetSignal(a6)
	st	Broken+3
	bra	TmEnd
.tm0:	jsr	_LVOForbid(a6)
	move.l	TimerB,a6
	lea	EVal,a0
	jsr	_LVOReadEClock(a6)
	move.l	EVal+4,TStart
	bsr	PlayFrame
	move.l	TimerB,a6
	lea	EVal,a0
	jsr	_LVOReadEClock(a6)
	move.l	ExecB,a6
	jsr	_LVOPermit(a6)
	move.l	FrameM,d1
	beq.s	TmEnd
	add.l	d1,TSamp
	move.l	EVal+4,d0
	sub.l	TStart,d0
	add.l	d0,TTicks
	cmp.l	TMax,d0
	bls.s	.tm1
	move.l	d0,TMax
.tm1:	addq.l	#1,TFrames
	subq.l	#1,FLeft
	bra	TmLp
TmEnd:	move.l	TFrames,d0
	beq	TmNone
	lea	Args,a1
	move.l	LogName,(a1)
	move.l	TFrames,4(a1)
	move.l	TTicks,d0		; total us
	bsr	TicksUs
	move.l	TFrames,d2		; avg us x 100 = total / frames x 100
	divul.l	d2,d3:d0		; + the rest x 100 / frames (no overflow)
	mulu.l	#100,d0
	mulu.l	#100,d3
	divu.l	d2,d3
	add.l	d3,d0
	move.l	d0,d1
	move.l	d1,AvgX100
	move.l	d1,d2
	divu.l	#100,d2
	move.l	d2,8(a1)		; average us
	mulu.l	#100,d1			; % x 100 of a PAL frame
	divu.l	#FRAMEUS,d1
	move.l	d1,d2
	divul.l	#100,d3:d2
	move.l	d2,12(a1)
	move.l	d3,16(a1)
	move.l	TMax,d0
	bsr	TicksUs
	move.l	d0,20(a1)
	move.l	TSamp,d0		; samples a frame x 100
	mulu.l	#100,d0
	divu.l	TFrames,d0
	move.l	d0,MAvgX100
	move.l	AvgX100,d1		; ns a chip sample (whole engine):
	mulu.l	#100,d1			; us x 100 x 100 / (M x 100 / 10)
	divu.l	#10,d0
	divu.l	d0,d1
	move.l	d1,24(a1)
	lea	TimeFmt(pc),a0
	bra	Print
TmNone:	lea	Args,a1
	move.l	LogName,(a1)
	lea	NoneFmt(pc),a0
	bra	Print

; D0 = E-clock ticks -> D0 = us. Uses D1-D2.
TicksUs:
	move.l	EFreqK,d1
	move.l	d0,d2
	divul.l	d1,d0:d2		; d2 = ticks / (freq / 1000), d0 = rest
	mulu.l	#1000,d2
	mulu.l	#1000,d0
	divu.l	d1,d0
	add.l	d2,d0
	rts

; -------------------------------------> HashLog: the whole log, FNV-1a of
; the mix words (high byte, low byte).
HashLog:
	bsr	PlayInit
	move.l	#$811C9DC5,Hash
	clr.l	TSamp
	clr.l	HFrames
	move.l	TimerB,a6
	lea	EVal,a0
	jsr	_LVOReadEClock(a6)
	move.l	EVal+4,TStart
HsLp:	bsr	PlayFrame
	move.l	FrameM,d7
	beq	HsEnd
	add.l	d7,TSamp
	lea	OutBuf,a0
	move.l	Hash,d0
	move.l	#16777619,d2
	subq.l	#1,d7
.hs1:	move.w	(a0)+,d1
	ror.w	#8,d1
	eor.b	d1,d0
	mulu.l	d2,d0
	rol.w	#8,d1
	eor.b	d1,d0
	mulu.l	d2,d0
	dbf	d7,.hs1
	move.l	d0,Hash
	addq.l	#1,HFrames
	move.l	HFrames,d0
	divul.l	#500,d1:d0
	tst.l	d1
	bne.s	.hs2
	lea	Args,a1
	move.l	HFrames,(a1)
	move.l	TSamp,4(a1)
	lea	ProgFmt(pc),a0
	bsr	Print
.hs2:	move.l	ExecB,a6
	moveq	#0,d0
	moveq	#0,d1
	jsr	_LVOSetSignal(a6)
	btst	#12,d0
	beq	HsLp
	move.l	#$1000,d1
	moveq	#0,d0
	jsr	_LVOSetSignal(a6)
	st	Broken+3
HsEnd:	move.l	TimerB,a6
	lea	EVal,a0
	jsr	_LVOReadEClock(a6)
	move.l	EVal+4,d0
	sub.l	TStart,d0
	bsr	TicksUs
	divu.l	#1000,d0
	lea	Args,a1
	move.l	LogName,(a1)
	move.l	TSamp,4(a1)
	move.l	Hash,8(a1)
	move.l	d0,12(a1)
	lea	HashFmt(pc),a0
	bra	Print

; -------------------------------------> Calib: each kind's loop timed
; (Forbid around each), less the empty loop, / 16 x CALN instructions.
Calib:	lea	CalEmpty(pc),a0
	bsr	CalOne
	move.l	d0,CalBase
	lea	CalTab(pc),a2
.cl1:	move.w	(a2)+,d0
	beq.s	.clx
	lea	-2(a2,d0.w),a0		; the loop
	move.w	(a2)+,d0
	lea	-2(a2,d0.w),a3		; its name
	move.l	a2,-(sp)
	move.l	a3,-(sp)
	bsr	CalOne
	move.l	(sp)+,a3
	move.l	(sp)+,a2
	sub.l	CalBase,d0		; us less the empty loop
	bpl.s	.cl2
	moveq	#0,d0
.cl2:	lea	Args,a1			; ns x 100 an instruction = us x 100,000
	move.l	a3,(a1)			; / (16 x CALN) = us / 160 (CALN 10^6)
	divu.l	#160,d0
	move.l	d0,d1
	divul.l	#100,d2:d1
	move.l	d1,4(a1)
	move.l	d2,8(a1)
	lea	CalFmt(pc),a0
	bsr	Print
	bra.s	.cl1
.clx:	rts

; A0 = a loop (D7 = iterations) -> D0 = us. Uses everything but A2/A3 kept.
CalOne:	movem.l	a2-a3,-(sp)
	move.l	a0,CalLoop
	move.l	ExecB,a6
	jsr	_LVOForbid(a6)
	move.l	TimerB,a6
	lea	EVal,a0
	jsr	_LVOReadEClock(a6)
	move.l	EVal+4,TStart
	move.l	State,a0		; the registers the loops use
	lea	OP_LIN(a0),a5
	lea	CalRts(pc),a3
	moveq	#1,d0
	moveq	#3,d1
	move.l	#$1234,d2
	move.l	#$0F0F,d3
	move.l	#2100,d4
	move.l	#4200,d5
	move.l	#6300,d6
	move.l	#CALN,d7
	move.l	CalLoop,a1
	jsr	(a1)
	move.l	TimerB,a6
	lea	EVal,a0
	jsr	_LVOReadEClock(a6)
	move.l	ExecB,a6
	jsr	_LVOPermit(a6)
	move.l	EVal+4,d0
	sub.l	TStart,d0
	bsr	TicksUs
	movem.l	(sp)+,a2-a3
	rts

; The loops: 16 instructions of a kind, then SUBQ / BNE (the empty loop's).
	CNOP	0,16
CalEmpty:
.l:	subq.l	#1,d7
	bne.s	.l
CalRts:	rts
	CNOP	0,16
CalAlu:
.l:	REPT	8
	add.l	d1,d2
	eor.l	d3,d4
	ENDR
	subq.l	#1,d7
	bne.s	.l
	rts
	CNOP	0,16
CalLoad:
.l:	REPT	4
	move.w	(a0),d1
	move.w	2(a0),d2
	move.l	4(a0),d3
	move.w	8(a0),d4
	ENDR
	subq.l	#1,d7
	bne.s	.l
	rts
	CNOP	0,16
CalStore:
.l:	REPT	4
	move.w	d1,64(a0)
	move.w	d2,66(a0)
	move.l	d3,68(a0)
	move.w	d4,72(a0)
	ENDR
	subq.l	#1,d7
	bne.s	.l
	rts
	CNOP	0,16
CalIdx:
.l:	REPT	4
	move.w	(a5,d2.w*2),d0
	move.w	(a5,d4.w*2),d1
	move.w	(a5,d5.w*2),d0
	move.w	(a5,d6.w*2),d1
	ENDR
	subq.l	#1,d7
	bne.s	.l
	rts
	CNOP	0,16
CalMul:
.l:	REPT	8
	mulu.w	d3,d2
	mulu.w	d3,d4
	ENDR
	subq.l	#1,d7
	bne.s	.l
	rts
	CNOP	0,16
CalBra:
.l:	REPT	16
	bra.s	*+4
	nop
	ENDR
	subq.l	#1,d7
	bne.s	.l
	rts
	CNOP	0,16
CalBcc:
.l:	REPT	16
	beq.s	.n			; (Z clear: never taken)
	ENDR
	subq.l	#1,d7
	bne.s	.l
.n:	rts
	CNOP	0,16
CalBsr:
.l:	REPT	8
	bsr	CalRts
	ENDR
	subq.l	#1,d7
	bne.s	.l
	rts
	CNOP	0,16
CalJsr:
.l:	REPT	8
	jsr	(a3)
	ENDR
	subq.l	#1,d7
	bne.s	.l
	rts

CalTab:	DC.W	CalAlu-*,CalNAlu-*
	DC.W	CalLoad-*,CalNLoad-*
	DC.W	CalStore-*,CalNStore-*
	DC.W	CalIdx-*,CalNIdx-*
	DC.W	CalMul-*,CalNMul-*
	DC.W	CalBra-*,CalNBra-*
	DC.W	CalBcc-*,CalNBcc-*
	DC.W	CalBsr-*,CalNBsr-*
	DC.W	CalJsr-*,CalNJsr-*
	DC.W	0
CalNAlu:	DC.B	"register ADD/EOR",0
CalNLoad:	DC.B	"loads (d16,An)",0
CalNStore:	DC.B	"stores (d16,An)",0
CalNIdx:	DC.B	"table loads (An,Dn.W*2)",0
CalNMul:	DC.B	"MULU.W",0
CalNBra:	DC.B	"taken BRA.S",0
CalNBcc:	DC.B	"untaken Bcc.S",0
CalNBsr:	DC.B	"BSR + RTS (each)",0
CalNJsr:	DC.B	"JSR (An) + RTS (each)",0
	EVEN

; -------------------------------------> Print: A0 = format, Args.
Print:	movem.l	d0-d7/a0-a6,-(sp)
	lea	Args,a1
	lea	PutCh(pc),a2
	lea	OutTxt,a3
	move.l	ExecB,a6
	jsr	_LVORawDoFmt(a6)
	move.l	DosB,a6			; Write, not PutStr: unbuffered, so a
	jsr	_LVOOutput(a6)		; stopped run still shows how far it got
	move.l	d0,d1
	beq.s	.pr1
	move.l	#OutTxt,d2
	move.l	d2,a0
.pr0:	tst.b	(a0)+
	bne.s	.pr0
	move.l	a0,d3
	sub.l	d2,d3
	subq.l	#1,d3
	jsr	_LVOWrite(a6)
.pr1:	movem.l	(sp)+,d0-d7/a0-a6
	rts
PutCh:	move.b	d0,(a3)+
	rts

DosName:	DC.B	"dos.library",0
TimerName:	DC.B	"timer.device",0
Template:	DC.B	"LOGS/M,SECS/K/N,WARM/K/N,HASH/S,CAL/S",0
UsageTxt:	DC.B	"OpllTime LOGS/M,SECS/K/N,WARM/K/N,HASH/S,CAL/S (needs a 68020+ and OS 2.04+)",10,0
HdrFmt:		DC.B	"OpllTime 1.2: Accurate FM (emu2413 1.6.4 port) cost, PAL frames of 995.9 chip samples",10
	IFND	OPLLSKIP
		DC.B	"Engine: full (every slot every sample)",10
	ELSE
	IFEQ	OPLLSKIP-1
		DC.B	"Engine: exact skip (silent channels skipped, bit-exact)",10
	ELSE
		DC.B	"Engine: fast skip (silent channels frozen, not bit-exact)",10
	ENDC
	ENDC
	IFND	OPLLRAW
		DC.B	"Output: the MSX's FM output filter",10
	ELSE
		DC.B	"Output: the chip's own mix (no output filter)",10
	ENDC
		DC.B	"E-clock %ld Hz, AttnFlags $%04lx, %ld s timed after %ld s warm-up",10,0
TimeFmt:	DC.B	"%s: %ld frames, average %ld us a frame (%ld.%02ld%% of PAL), slowest %ld us; %ld ns a chip sample",10,0
NoneFmt:	DC.B	"%s: no frames timed",10,0
ChanFmt:	DC.B	"A sounding channel over a silent one: %ld.%02ld us a frame, %ld.%ld ns a channel-sample",10
		DC.B	"The rest (8 silent + 1 silent-cost channel, LFOs, noise, mix): %ld us a frame",10,0
ProgFmt:	DC.B	"  %ld frames, %ld samples",10,0
HashFmt:	DC.B	"%s: %ld samples, mix hash %08lx (%ld ms)",10,0
BadLogFmt:	DC.B	"%s: can't read it as an OPLG log",10,0
CalFmt:		DC.B	"CAL %s: %ld.%02ld ns an instruction",10,0
	EVEN

	INCLUDE	"Sound/opll.s"

	SECTION	oplltbss,BSS
ExecB:	DS.L	1
DosB:	DS.L	1
TimerB:	DS.L	1
RdArgs:	DS.L	1
OldWin:	DS.L	1
ArgArr:	DS.L	5
CalBase: DS.L	1
CalLoop: DS.L	1
Secs:	DS.L	1
Warm:	DS.L	1
State:	DS.L	1
EFreq:	DS.L	1
EFreqK:	DS.L	1
EVal:	DS.L	2
TStart:	DS.L	1
TimerIO: DS.B	48
Args:	DS.L	12
OutTxt:	DS.B	512
LogName: DS.L	1
LogBuf:	DS.L	1
LogSize: DS.L	1
FH:	DS.L	1
NLogs:	DS.L	1
Broken:	DS.L	1
WPtr:	DS.L	1
WLeft:	DS.L	1
LogEnd:	DS.L	1
KPos:	DS.L	1
MAcc:	DS.L	1
FEnd:	DS.L	1
FrameM:	DS.L	1
OutPtr:	DS.L	1
FLeft:	DS.L	1
TFrames: DS.L	1
TTicks:	DS.L	1
TMax:	DS.L	1
TSamp:	DS.L	1
AvgX100: DS.L	1
MAvgX100: DS.L	1
PerCh:	DS.L	1
Hash:	DS.L	1
HFrames: DS.L	1
Res:	DS.L	2*MAXLOGS
OutBuf:	DS.W	1100

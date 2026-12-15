;	 ------------------------------------------------------------------
;	- Accurate FM (-DFMACC): the YM2413 per sample in FMX's place, v6 -
;	 ------------------------------------------------------------------
;
; Sound/opll.s (the 68k port of emu2413 1.6.4, bit-exact) makes MSX-Music
; at the chip's own rate, 3579545 / 72 = 49,716 Hz, and a polyphase FIR
; (Sound/fma_fir.i) takes it to FMX's rate into FMXMix, where FMX's nine
; voices would have gone. Everything after that (the PSG mix, PCM, the
; Classic 8-bit path, MIX48 and AHI) is FMX's, unchanged. Design notes:
; amimsx-plan fm-accurate-design.md.
;
;  - OUT7D logs each write: register, value, CurLine and the line's cycle
;    count (FmaLog, as PsgLog). FmaFrame gives each its chip sample as
;    PsxFrame does (the frame runs from line 192 to line 192), renders to
;    it, writes, and renders on to the frame's M samples.
;  - Output j is at P + j * S (16.16 chip samples; S = 49,716 / the output
;    rate). M is what the frame's N outputs need, so the chip runs
;    continuously and the fraction carries from frame to frame.
;  - Unity gain: emu2413's mix (the 14 channel outputs) is FMX's voice scale
;    (a voice at full volume is about +-2032 in both).
;  - Emulation > FM Engine: Tables (FMX, the default) or Accurate (PrefFma,
;    saved with the settings; greyed below a 68040). Accurate plays when
;    Sound chip is FM on a 68040 or 68060. No fallback: on a slow CPU the
;    game slows down (the menu says so when Accurate is picked).
;  - The engine is the chip: at Power ON / Reset (FmaReset) its registers
;    are 0, as a YM2413's after reset, and it hears every write after that.
;    Tabla7C is no help there: AmiMSX fills it with FFh, never written by
;    the game (FFh in 0Fh is the test register, in 20h-28h keys held on).
;    OUT7D marks each register written (FmaWrF). Started later (Accurate
;    picked, Continue), the engine is reset and given the registers written
;    since the reset (Tabla7C's values). Running, it keeps its state across
;    Continue: writes logged before the menu go at the first sample.
;  - FMX's key events are cleared every frame while Accurate plays, so
;    Tables starts clean when picked again.
;  - -DFMAREC (with PERF): every frame's writes (at their samples), the
;    chip's samples and the output words, for tools/fmacc_check.py, which
;    proves them against emu2413 (tools/opll/opllref) and the FIR's model.
;
; FmaFrame is called from FMXFrame (all registers saved there); it saves and
; restores them all itself (FmaSave) and uses no stack beyond BSR. OUT7D's
; part uses A4 only.

FMALOGMAX=512		; writes a frame (8 bytes each; past it they are caught
			; up at the frame's end from Tabla7C)
FMAMAXM=1280		; chip samples a frame, at most (995.9 on PAL)
FMAHIST=24		; history kept: the longest table's T
	IFND	FMARECSZ
FMARECSZ=16777216	; (FMAREC) the recording, bytes
	ENDC

; -------------------------------------> Power ON / Reset (all registers
; kept): the chip's reset. Nothing written yet; the engine starts again
; (FmaSync) with all its registers 0.
FmaReset:
	MOVEM.L	D0/A0,-(SP)
	LEA	FmaWrF,A0
	MOVEQ	#64/4-1,D0
FmaRs1:	CLR.L	(A0)+
	DBF	D0,FmaRs1
	SF	FmaOn
	MOVEM.L	(SP)+,D0/A0
	RTS

; -------------------------------------> FMXFrame's first frame after a
; start (Power ON, Reset, Continue, a resync: FMXFrSt; keeps every
; register): Accurate on if it is wanted and can play here. Not running:
; started. Running: its state kept, the writes logged so far go at the next
; frame's first sample.
	CNOP	0,4
FmaSync:
	MOVEM.L	D0-D7/A0-A6,FmaSave
	CLR.L	FmaTab			; (the resampler starts again)
	TST.B	PrefFma			; FM Engine Accurate,
	BEQ.S	FmaSyOf
	TST.B	FMXOn			; Sound chip FM,
	BEQ.S	FmaSyOf
	MOVE.L	$4.W,A0			; a 68040 or 68060 (Emu68 says 68040).
	MOVE.W	$128(A0),D0
	AND.W	#$88,D0
	BEQ.S	FmaSyOf
	TST.B	FmaOn
	BEQ.S	FmaStart
	LEA	FmaLog,A0
	MOVE.W	FmaLogN,D0
	LSR.W	#3,D0
	BRA.S	FmaSy2
FmaSy1:	MOVE.W	#-1,2(A0)		; (CurLine -1: the frame's first sample)
	ADDQ.W	#8,A0
FmaSy2:	DBF	D0,FmaSy1
	BRA.S	FmaSyX
FmaSyOf:SF	FmaOn
FmaSyX:	MOVEM.L	FmaSave,D0-D7/A0-A6
	RTS

; The engine reset and given the registers written since the chip's reset,
; in FmaInOrd's order (the instrument, F-numbers, instruments and volumes,
; then the keys, rhythm and test).
FmaStart:
	LEA	FmaState,A6
	TST.B	FmaTabOK
	BNE.S	FmaSt0
	ST	FmaTabOK
	BSR	OpllInit		; (the tables once, then the reset)
	BRA.S	FmaSt1
FmaSt0:	BSR	OpllReset
FmaSt1:	LEA	FmaInOrd(PC),A3
FmaStL:	MOVEQ	#0,D0
	MOVE.B	(A3)+,D0
	BMI.S	FmaStE
	LEA	FmaWrF,A0
	TST.B	(A0,D0.W)
	BEQ.S	FmaStL
	LEA	Tabla7C,A0
	MOVEQ	#0,D1
	MOVE.B	(A0,D0.W),D1
	BSR	OpllWrite
	BRA.S	FmaStL
FmaStE:	CLR.W	FmaLogN
	ST	FmaOn
	IFD	FMAREC
	MOVE.L	FmaRecP,A0		; (check build) tag 1, the 8 bytes of
	TST.L	A0			; FmaWrF and the 64 registers.
	BNE.S	FmaStR1
	LEA	FmaRecB,A0
FmaStR1:LEA	2+64+64(A0),A1
	CMP.L	#FmaRecBEnd,A1
	BHI.S	FmaStR3
	MOVE.W	#1,(A0)+
	LEA	FmaWrF,A1
	MOVEQ	#64/4-1,D0
FmaStR0:MOVE.L	(A1)+,(A0)+
	DBF	D0,FmaStR0
	LEA	Tabla7C,A1
	MOVEQ	#64/4-1,D0
FmaStR2:MOVE.L	(A1)+,(A0)+
	DBF	D0,FmaStR2
FmaStR3:MOVE.L	A0,FmaRecP
	ENDC
	BRA	FmaSyX
FmaInOrd:
	DC.B	$00,$01,$02,$03,$04,$05,$06,$07
	DC.B	$10,$11,$12,$13,$14,$15,$16,$17,$18
	DC.B	$30,$31,$32,$33,$34,$35,$36,$37,$38
	DC.B	$20,$21,$22,$23,$24,$25,$26,$27,$28
	DC.B	$0E,$0F,$FF
	EVEN

	IFD	FMAREC
; -------------------------------------> (check build) D0.L = now in lines
; (Amiga frames x FmaLn + the beam line), for the record's cost. Uses D1.
FmaClock:
	MOVE.W	FMXVbl,D1
	MOVE.L	$DFF004,D0		; (two reads agree, as FMXVLin: a long
	LSR.L	#8,D0			; read across line 255 -> 256 can give 0)
	AND.L	#$1FF,D0
	MOVE.L	D0,FmaClk
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.L	#$1FF,D0
	CMP.L	FmaClk,D0
	BNE.S	FmaClock
	CMP.W	FMXVbl,D1
	BNE.S	FmaClock
	MULU.W	FmaLn,D1
	ADD.L	D1,D0
	RTS
	ENDC

; -------------------------------------> Once a frame, from FMXFrame.
	CNOP	0,4
FmaFrame:
	MOVEM.L	D0-D7/A0-A6,FmaSave
	MOVE.W	FMXLines,D0		; (lines a frame for the clock)
	BNE.S	FmaFr0
	MOVE.W	#313,D0
FmaFr0:	MOVE.W	D0,FmaLn
	IFD	FMAREC
	BSR	FmaClock
	MOVE.L	D0,FmaT0
	ENDC
	CLR.W	FmaFlags

; The output rate: S and the table.
	IFD	MIX48
	IFD	AHI
	TST.B	FMX48On
	BEQ.S	FmaRPa
	ENDC
	MOVE.L	FMXRate,D1		; S = (FMA_SKC + R / 2) / R
	MOVE.L	D1,D2
	LSR.L	#1,D2
	MOVE.L	#FMA_SKC,D0
	ADD.L	D2,D0
	DIVU.L	D1,D0
	LEA	FmaFir48(PC),A0
	MOVEQ	#FMAFIR48T,D1
	IFNE	MXPA
	BRA.S	FmaRSet
	ENDC
	IFD	AHI
FmaRPa:
	ENDC
	ENDC
	IFNE	MXPA
	MOVE.L	#FMA_S227,D0		; Paula: period 227 (15.6 kHz) or 313
	LEA	FmaFir15(PC),A0		; (11.3 kHz).
	MOVEQ	#FMAFIR15T,D1
	CMP.W	#227,FMXPer
	BEQ.S	FmaRSet
	MOVE.L	#FMA_S313,D0
	LEA	FmaFir11(PC),A0
	MOVEQ	#FMAFIR11T,D1
	ENDC
FmaRSet:MOVE.L	D0,FmaS
	CMP.L	FmaTab,A0
	BEQ.S	FmaRSm
	MOVE.L	A0,FmaTab		; A new table (the first frame, a rate
	MOVE.W	D1,FmaT			; change): the history silent, P = T/2.
	MOVEQ	#0,D2
	MOVE.W	D1,D2
	LSR.W	#1,D2
	SWAP	D2
	MOVE.L	D2,FmaP
	LEA	FmaBuf,A0
	MOVEQ	#FMAHIST-1,D0
FmaRCl:	CLR.W	(A0)+
	DBF	D0,FmaRCl
	MOVE.W	#1,FmaFlags
FmaRSm:

; M = what the N outputs need: ((P + (N-1) S) >> 16) - T/2 + 1.
	MOVEQ	#0,D7
	MOVE.W	FMXN,D7
	MOVEQ	#0,D0
	TST.W	D7
	BEQ.S	FmaMSet			; (no outputs: no samples)
	MOVE.L	D7,D0
	SUBQ.L	#1,D0
	MULU.L	FmaS,D0
	ADD.L	FmaP,D0
	CLR.W	D0
	SWAP	D0
	MOVE.W	FmaT,D1
	LSR.W	#1,D1
	SUB.W	D1,D0
	ADDQ.W	#1,D0
	CMP.W	#FMAMAXM,D0
	BLS.S	FmaMSet
	MOVE.W	#FMAMAXM,D0
FmaMSet:MOVE.L	D0,FmaM

; Each write's sample: its cycle in the frame (from line 192) * M / the
; frame's cycles, as PsxFrame (line 255 is the rest of the frame).
	MOVE.W	#313,D0
	BTST	#1,REGS+DVDP9
	BNE.S	FmaVP1
	MOVE.W	#262,D0
FmaVP1:	MOVE.W	D0,FmaVP
	MULU.W	#HPeriod,D0
	MOVE.L	D0,D5			; D5 = the frame's cycles
	LEA	FmaLog,A0
	MOVE.W	FmaLogN,D6
	LSR.W	#3,D6
	BEQ.S	FmaWpE
	SUBQ.W	#1,D6
FmaWp:	MOVEQ	#0,D0
	CMP.W	#-1,2(A0)		; (FmaSync's: the first sample)
	BEQ.S	FmaWp5
	MOVE.B	3(A0),D0		; (CurLine: its low byte)
	CMP.W	#255,D0
	BNE.S	FmaWp1
	MOVE.W	FmaVP,D0
	SUBQ.W	#1,D0
FmaWp1:	ADDQ.W	#1,D0
	MULU.W	#HPeriod,D0		; end of the line
	SUB.L	#192*HPeriod,D0
	BGT.S	FmaWp2
	ADD.L	D5,D0
FmaWp2:	MOVE.W	4(A0),D1
	EXT.L	D1
	BPL.S	FmaWp3			; (overdrawn: at the line's end)
	MOVEQ	#0,D1
FmaWp3:	SUB.L	D1,D0
	BPL.S	FmaWp4
	MOVEQ	#0,D0
FmaWp4:	CMP.L	D5,D0
	BCS.S	FmaWp5
	MOVE.L	D5,D0
	SUBQ.L	#1,D0
FmaWp5:	MULU.L	FmaM,D0
	DIVU.L	D5,D0
	MOVE.W	D0,6(A0)
	ADDQ.W	#8,A0
	DBF	D6,FmaWp
FmaWpE:

; The chip: render to each write's sample, write, on to M.
	LEA	FmaState,A6
	LEA	FmaBuf,A4
	MOVE.W	FmaT,D0
	LEA	(A4,D0.W*2),A4
	MOVE.L	A4,FmaOut
	CLR.L	FmaK
	MOVE.L	#FmaWr,FmaWrP
	MOVE.L	#FmaLog,FmaLp
	MOVE.W	FmaLogN,D0
	LSR.W	#3,D0
	MOVE.W	D0,FmaLc
FmaPl:	TST.W	FmaLc
	BEQ.S	FmaPlE
	SUBQ.W	#1,FmaLc
	MOVE.L	FmaLp,A0
	ADDQ.L	#8,FmaLp
	MOVEQ	#0,D7
	MOVE.W	6(A0),D7		; the write's sample (never before the
	SUB.L	FmaK,D7			; last one's)
	BLS.S	FmaPl1
	ADD.L	D7,FmaK
	MOVE.L	FmaOut,A4
	BSR	OpllRender
	MOVE.L	A4,FmaOut
	MOVE.L	FmaLp,A0
	SUBQ.L	#8,A0
FmaPl1:	MOVEQ	#$3F,D0
	AND.B	(A0),D0
	MOVEQ	#0,D1
	MOVE.B	1(A0),D1
	BSR	FmaWrite
	BRA.S	FmaPl
FmaPlE:	MOVE.L	FmaM,D7
	SUB.L	FmaK,D7
	BLS.S	FmaPl2
	MOVE.L	FmaOut,A4
	BSR	OpllRender
FmaPl2:	MOVE.L	FmaM,FmaK		; (catch-up writes: at the frame's end)
	CMP.W	#FMALOGMAX*8,FmaLogN	; Log full: some writes were dropped;
	BCS.S	FmaPl4			; the registers as Tabla7C has them.
	LEA	FmaInOrd(PC),A3
FmaPl3:	MOVEQ	#0,D0
	MOVE.B	(A3)+,D0
	BMI.S	FmaPl4
	LEA	FmaWrF,A0
	TST.B	(A0,D0.W)
	BEQ.S	FmaPl3
	LEA	Tabla7C,A0
	MOVEQ	#0,D1
	MOVE.B	(A0,D0.W),D1
	CMP.B	OP_REG(A6,D0.W),D1
	BEQ.S	FmaPl3
	BSR	FmaWrite
	BRA.S	FmaPl3
FmaPl4:	CLR.W	FmaLogN

; The resampler: N outputs into FMXMix.
	MOVE.L	FmaTab,A3
	LEA	FmaBuf,A2
	MOVE.L	FmaP,D4
	MOVE.L	FmaS,D5
	LEA	FMXMix,A4
	MOVE.W	FmaT,D3
	MOVE.W	D3,D2
	ADD.W	D2,D2			; D2 = a phase's row, bytes
	LSR.W	#1,D3
	SUBQ.W	#1,D3			; D3 = T/2 - 1
	MOVE.W	FMXN,D7
	BEQ	FmaRsE
	SUBQ.W	#1,D7
	CMP.W	#FMAFIR48T,FmaT
	BEQ	FmaRs16
FMARS	MACRO				; (\1 taps)
FmaRs\1:MOVE.L	D4,D0
	SWAP	D0
	SUB.W	D3,D0
	LEA	(A2,D0.W*2),A0		; x[i - T/2 + 1]
	MOVE.W	D4,D1
	LSR.W	#8,D1
	LSR.W	#2,D1			; phase (p >> 10) & 63
	MULU.W	D2,D1
	LEA	(A3,D1.L),A1
	MOVEQ	#0,D1
	REPT	\1
	MOVE.W	(A0)+,D0
	MULS.W	(A1)+,D0
	ADD.L	D0,D1
	ENDR
	MOVEQ	#14,D0
	ASR.L	D0,D1
	CMP.L	#32767,D1
	BLE.S	.a\@
	MOVE.W	#32767,D1
.a\@:	CMP.L	#-32767,D1
	BGE.S	.b\@
	MOVE.W	#-32767,D1
.b\@:	MOVE.W	D1,(A4)+
	ADD.L	D5,D4
	DBF	D7,FmaRs\1
	BRA	FmaRsE
	ENDM
	FMARS	24
	FMARS	16
FmaRsE:	MOVE.L	FmaP,FmaP0		; (the record keeps this frame's P)
	MOVE.L	FmaM,D0			; P on by N S, back by M samples.
	SWAP	D0
	CLR.W	D0
	SUB.L	D0,D4
	MOVE.L	D4,FmaP

	IFD	FMAREC
	BSR	FmaClock		; (check build) the lines it took, and
	SUB.L	FmaT0,D0		; the frame's record
	BPL.S	FmaTm1
	MOVEQ	#0,D0
FmaTm1:	MOVE.L	D0,FmaLines
	BSR	FmaRecFr
	ENDC

; History: the last T samples to the front.
	LEA	FmaBuf,A0
	MOVE.L	FmaM,D0
	LEA	(A0,D0.L*2),A1
	MOVE.W	FmaT,D0
	SUBQ.W	#1,D0
FmaHi:	MOVE.W	(A1)+,(A0)+
	DBF	D0,FmaHi

	LEA	FMXKeyEv,A0		; FMX's key events: none pending, so
	MOVEQ	#9+1-1,D0		; Tables starts clean when picked again.
FmaKe:	SF	(A0)+
	DBF	D0,FmaKe
	MOVEM.L	FmaSave,D0-D7/A0-A6
	RTS

; D0.W = register (0-3Fh), D1.W = value: the chip, and the write noted
; (FmaWr: sample.W, register, value) for the record. A6 = the block.
FmaWrite:
	MOVE.L	FmaWrP,A0
	CMP.L	#FmaWrEnd,A0
	BCC.S	FmaWr1
	MOVE.W	FmaK+2,(A0)+
	MOVE.B	D0,(A0)+
	MOVE.B	D1,(A0)+
	MOVE.L	A0,FmaWrP
FmaWr1:	BRA	OpllWrite

	IFD	FMAREC
; (check build) Tag 2: flags (1 resampler reset), N, M,
; writes, lines, S.L, P.L, T, 0; the writes (sample.W, register, value);
; M chip samples; N output words. Stops when the buffer is full.
FmaRecFr:
	MOVE.L	FmaRecP,A0
	TST.L	A0
	BEQ	FmaRcX			; (none before the first FmaStart)
	MOVE.L	FmaWrP,D0
	SUB.L	#FmaWr,D0
	MOVE.L	D0,D1
	ADD.L	FmaM,D1
	ADD.L	FmaM,D1
	MOVEQ	#0,D2
	MOVE.W	FMXN,D2
	ADD.L	D2,D1
	ADD.L	D2,D1
	ADD.L	#24,D1
	LEA	(A0,D1.L),A1
	CMP.L	#FmaRecBEnd,A1
	BHI	FmaRcX
	MOVE.W	#2,(A0)+
	MOVE.W	FmaFlags,(A0)+
	MOVE.W	D2,(A0)+
	MOVE.W	FmaM+2,(A0)+
	LSR.L	#2,D0
	MOVE.W	D0,(A0)+
	MOVE.W	FmaLines+2,(A0)+
	MOVE.L	FmaS,(A0)+
	MOVE.L	FmaP0,(A0)+
	MOVE.W	FmaT,(A0)+
	CLR.W	(A0)+
	LEA	FmaWr,A1
	SUBQ.W	#1,D0
	BMI.S	FmaRc2
FmaRc1:	MOVE.L	(A1)+,(A0)+
	DBF	D0,FmaRc1
FmaRc2:	LEA	FmaBuf,A1
	MOVE.W	FmaT,D0
	LEA	(A1,D0.W*2),A1
	MOVE.L	FmaM,D0
	SUBQ.W	#1,D0
	BMI.S	FmaRc4
FmaRc3:	MOVE.W	(A1)+,(A0)+
	DBF	D0,FmaRc3
FmaRc4:	LEA	FMXMix,A1
	MOVE.W	D2,D0
	SUBQ.W	#1,D0
	BMI.S	FmaRc6
FmaRc5:	MOVE.W	(A1)+,(A0)+
	DBF	D0,FmaRc5
FmaRc6:	MOVE.L	A0,FmaRecP
FmaRcX:	RTS
	ENDC

; -------------------------------------> OUT7D (core context: no stack, only
; A4 free, D1 = the value, D2 kept whole): the register marked written
; (FmaWrF); with the engine on, register, value, line and its cycle count
; logged (FmaLog): FmaFrame plays them at their sample. Back to OUT7D.
FmaO7D:
	MOVE.L	D2,FmaD2
	MOVEQ	#$3F,D2
	AND.B	D7C(A3),D2
	LEA	FmaWrF,A4
	ST	(A4,D2.W)
	MOVE.L	FmaD2,D2
	TST.B	FmaOn
	BEQ.S	FmaO7X
	CMP.W	#FMALOGMAX*8,FmaLogN
	BCC.S	FmaO7X
	LEA	FmaLog,A4
	ADDA.W	FmaLogN,A4
	MOVE.B	D7C(A3),(A4)+
	MOVE.B	D1,(A4)+
	MOVE.W	CurLine(A3),(A4)+
	MOVE.W	(A3),(A4)
	ADDQ.W	#8,FmaLogN
FmaO7X:	JMP	O7DFa

; -------------------------------------> The menu. PROGRAMA, before the menus
; are made: FM Engine greyed below a 68040 (NM_ITEMDISABLED). Keeps every
; register.
FmaMenuInit:
	MOVEM.L	D0/A0,-(SP)
	MOVE.L	$4.W,A0
	MOVE.W	$128(A0),D0		; AttnFlags: AFF_68040 | AFF_68060
	AND.W	#$88,D0
	BNE.S	FmaMI1
	OR.W	#$0010,MSX2NewMenuFE+10
FmaMI1:	MOVEM.L	(SP)+,D0/A0
	RTS

; FM Engine > Accurate picked: what it needs, said once each time (nothing
; timed). Keeps every register.
FmaWarn:
	MOVEM.L	D0-D1/A0-A3/A6,-(SP)
	MOVE.L	#MN_FmaAcc,D0
	JSR	COGECHECK
	BEQ.S	FmaWnX			; (picked off)
	MOVE.L	MSX2Wnd,A0
	LEA	FmaWarnES(PC),A1
	SUB.L	A2,A2
	SUB.L	A3,A3
	MOVE.L	_IntuitionBase,A6
	JSR	-$24C(A6)		; EasyRequestArgs
FmaWnX:	MOVEM.L	(SP)+,D0-D1/A0-A3/A6
	RTS
FmaWarnES:	DC.L	20,0,FmaWarnT,FmaWarnTx,FmaWarnG
FmaWarnT:	DC.B	"AmiMSX",0
FmaWarnTx:	DC.B	"Accurate FM needs a very fast CPU, such as a PiStorm.",10
		DC.B	"On a real 68040 or 68060 games will slow down.",0
FmaWarnG:	DC.B	"OK",0
	EVEN

; The menu after a play (after AhiTitle, OS alive): the window's title ends
; "- FM: Accurate" when the engine played, and loses it again when not.
; Keeps every register.
FmaTitle:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	MOVE.L	MSX2Wnd,D0
	BEQ.S	FmaTiX
	LEA	MSX2WTitle,A0		; the title without it (AHI's, or ours)
	IFD	AHI
	TST.B	AhiTitled
	BEQ.S	FmaTi0
	LEA	AhiTitleBuf,A0
FmaTi0:
	ENDC
	TST.B	FmaOn
	BEQ.S	FmaTiO
	LEA	FmaTitleBuf,A1
FmaTi1:	MOVE.B	(A0)+,(A1)+
	BNE.S	FmaTi1
	SUBQ.L	#1,A1
	LEA	FmaTxSuf(PC),A0
FmaTi2:	MOVE.B	(A0)+,(A1)+
	BNE.S	FmaTi2
	ST	FmaTitled
	LEA	FmaTitleBuf,A1
	BRA.S	FmaTiS
FmaTiO:	TST.B	FmaTitled
	BEQ.S	FmaTiX
	SF	FmaTitled
	MOVE.L	A0,A1
FmaTiS:	MOVE.L	MSX2Wnd,A0
	SUB.L	A2,A2
	SUBQ.L	#1,A2			; (-1: the screen's title as it is)
	MOVE.L	_IntuitionBase,A6
	JSR	-276(A6)		; SetWindowTitles
FmaTiX:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS
FmaTxSuf:	DC.B	" - FM: Accurate",0
	EVEN

	INCLUDE	"Sound/fma_fir.i"
	EVEN
	INCLUDE	"Sound/opll.s"
	EVEN

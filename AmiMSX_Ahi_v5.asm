; AmiMSX_Ahi_v5.asm: AHI sound (the AHI work, steps 2-4; in the release programs from 6.0, off
; with -DNO_AHI). The Sound mix (FMX + PSX, PSG and FM, the SCC with SCCMIX, turbo R PCM) runs at
; 48 kHz (MIX48) and goes to AHI instead of Paula.
; The module is ahi-framework's (Sound/ahi: sndahi.s, sndmode.s, sndthaw.s, SOURCE.txt), included
; here; AmiMSX keeps its own Paula output (FMX/PSX) as the fallback, so sndout.s isn't used.
; Plan and results: C:\AMD\amimsx-plan\ahi-plan-2026-12-09.md, ahi-step2.md, ahi-step3.md.
;
; The choice (step 4, as the RTG screen mode's: sndmode.s is rtgmode.s's AHI twin):
;   Emulation > Sound Output > Paula (the default) | AHI, saved with Save Settings (PrefAhi).
;   Emulation > AHI Mode > "AHI: <mode name>" (the mode, a disabled line) | Pick AHI Mode... (AHI's
;   own mode requester, SmPick; picking a mode also sets Sound Output to AHI) | Automatic (AHI
;   Prefs' default mode); the mode is saved with Save Settings (PrefAhiMode, 0 = Automatic).
;   AHIMODE=OFF|AUTO|<mode ID in hex, $ or 0x> (Shell, Lupa or a ToolType) wins over the settings
;   for this run: OFF = Paula, AUTO or an ID = AHI with that mode (a mode that is gone: the
;   settings' mode, then the default, SmResolve). A choice in the menu drops the word.
;   Both items are greyed (and Paula plays) unless the RTG screen is in use and the CPU is a
;   68040 or 68060 (AhiMenuInit). AHI plays the Sound mix only (Mono or Stereo); with Classic,
;   or when AHI won't open or gives up, Paula plays and the window's title says why (AhiTitle).
;
; T-yield (ahi-framework DESIGN.md section 3): the Z80 core keeps A7 as the Restas table, so play
; runs under Forbid (StYieldInit at EXCON, on PILA) and the OS only gets the CPU in the frame-end
; wait (Wait60fps), which runs through StYield on the task's own stack with SaPoll as StPoll. A
; frame with no wait (late, Turbo) still yields once, with no wait. Nothing here runs on the Z80
; path.
;
; When AHI is used: Sound Output is AHI (or AHIMODE= AUTO / an ID), the RTG screen is open
; (RtgOn), the CPU is a 68040 or 68060, the Sound mix is on (Mono or Stereo, so the FMX engine
; runs: Sound PSG or PSG+FM, and with SCCMIX SCC/SCC+ too), ahi.device opens the mode and gives
; 48000 Hz (the rhythm rows are for 48 kHz). Without SCCMIX, SCC and SCC+ games keep the SCC on
; Paula's voices as before (FMXMixOn stays 0 for them); Classic and the AGA screen do in any
; case. Otherwise the program is the Paula program, sound and all: the hooks below cost a test
; of AhiPlay / FMX48On each (Wait60fps, Inter's exits, FMXFrame) while Paula plays.
; (SCCMIX, AHI step 3) The SCC's five voices are in the mix (SccMixFrame, its K from the rate),
; so an SCC game with the Sound mix plays through AHI like a PSG or FM one.
;
; Order (ahi-framework asm/README.md, "Wiring it into an emulator"):
;   AhiRunOpen   EXCON's start, OS alive, every play start: SaLib, SmResolve, SaOpen (the frame a
;                PAL one until FMXSetN measures it); FMX48On and FMXInit again at 48 kHz; the
;                takeover's masks (AhiIEClr $1FFF, AhiIRClr, AhiIEOff 0). Then EXCON: StYieldInit.
;   AhiStart     before Z80A (task stack): SaStart, StPoll = SaPoll. Z80A's INTENA write is then
;                AhiIEPlay = $E034 (StThaw's mask: the play's $C030 + INTEN, EXTER, SOFTINT).
;   AhiW60       Wait60fps while AHI plays: StYield with the spin on fps60Dat (AhiWaitBody).
;   Inter        VERTB and copper exits: SOFTINT ($8004) while AHI plays (DESIGN.md 2.3).
;   AhiSetFr     FMXSetN (a resync, MIX48): the measured frame to SaSetFrame.
;   AhiFrN       FMXFrame: SaFrame's N (0: a dropped frame, -1: AHI gave up -> AhiFall).
;   AhiPut       FMXFrame after PsxFrame: PsxBufL/R's output words (the gain applied, 14 bits)
;                x 4 as S16S, SaPut.
;   AhiFall      SaFrame gave up: Paula's rates (FMXRatePa), FMXFrame restarts Paula; at the frame's
;                end the quiet fall (AhiW60, AhiQuietBody): WBON, SaClose, SaUnlib, WBOFF, StFreeze.
;   AhiDiskOn/Off  WBON / WBOFF (real floppies, RAD): a silent block after the queued ones, so the
;                ring plays out and then repeats silence while the OS has the machine.
;   AhiLeave     SALIR (task stack, still thawed): SaStop, StFreeze.
;   AhiRunClose  SALIR after DESCONGELA, OS alive: SaStats, SaClose, SaUnlib, Permit.
;   AhiTitle     the menu, after RtgPlayClose: the window's title says what the play sounded on
;                (Sound Output AHI only).
; The menu: AhiMenuInit (PROGRAMA, greying, the AHI Mode line), AhiShowTicks (PONPREFS),
; AhiFromGUI (ACTUPREFS), AhiModePick / AhiModeAuto (AHI Mode's items), AhiModeWord (AHIMODE=).
;
; Test switches (none in the release programs): AHIID=<id, decimal for vasm> AHI always, with
; that mode (0: AHI Prefs' default), over the menu, the settings and the word; AHISTATS a line a
; play appended to AmiMSX:ahistats.txt (AHIPROGDIR: PROGDIR:ahistats.txt); AHIREC=bytes the
; blocks handed to SaPut (N.W, then N x L.W, R.W) to AmiMSX:ahirec.bin at each close.

	IFND	MIX48
	FAIL	AHI needs MIX48 (set by the AHI switch in AmiMSX_Main_v3.1.asm)
	ENDC

	INCLUDE	"Sound/ahi/sndahi.s"
	INCLUDE	"Sound/ahi/sndmode.s"
	INCLUDE	"Sound/ahi/sndthaw.s"

AHI_RATE	= 48000
AHI_EFREQ	= 3546895		; PAL colour clocks a second (FMXSN48's frame clock)
AHI_PALFR	= 313*227		; a PAL frame in them, until FMXSetN measures it
AHI_KEEPRQ	= $2004			; INTREQ: EXTER and SOFTINT kept at the takeover's clears

AHI_N_AHI	= 0			; AhiNote: what the play sounded on
AHI_N_AGA	= 1
AHI_N_MIX	= 2
AHI_N_NODEV	= 3
AHI_N_FAIL	= 4
AHI_N_RATE	= 5
AHI_N_GONE	= 6
AHI_N_OFF	= 7			; Sound Output Paula (the settings, or AHIMODE=OFF)
AHI_N_CPU	= 8			; not a 68040 or 68060
AHI_N_SLOW	= 9			; AHI gave up, a bursty mode (hooks on under 1/4 of the frames)
AHI_N_PAULA	= 10			; (6.1) the mode is on AHI's Paula driver: Paula direct

AHI_W_OFF	= 3			; AhiWordK: AHIMODE=OFF (after sndmode.s's SM_ kinds)
AHIMLBL		= 50			; the AHI Mode line's width (as laid out; 6.1: 50, the longest
				; Emu68 HDMI name "... 48 kHz (low latency)" whole, was 32)

	SECTION	AhiCode,CODE

; ---- EXCON's start (OS alive, the RTG screen open or not), every play start (Power ON, Continue):
; AHI when Sound Output says so (AhiWanted) and the play can have it. Keeps every register.
AhiRunOpen:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	AhiOn
	SF	AhiPlay
	SF	AhiGone
	SF	AhiQuiet
	SF	FMX48On
	MOVE.W	#$7FFF,AhiIEClr		; the program's own masks unless AHI opens
	MOVE.W	#$7FFF,AhiIRClr
	MOVE.W	#$4000,AhiIEOff
	MOVE.W	#$C030,AhiIEPlay
	LEA	AhiCnt,A0		; this play's counters
	MOVEQ	#AHI_CNTN-1,D0
.cl:	CLR.L	(A0)+
	DBF	D0,.cl
	LEA	AhiSt,A0		; (no stats from an earlier play)
	MOVE.W	#(SAS_SIZE+STS_SIZE)/2-1,D0
.cs:	CLR.W	(A0)+
	DBF	D0,.cs
	CLR.L	AhiErr
	IFD	AHIREPRO
	CLR.L	AhiRpFell
	CLR.L	AhiRpHk0
	CLR.L	AhiRpQt
	CLR.L	AhiRpLeft
	TST.L	AhiPlays
	BNE.S	.rp1
	BSR	AhiRpFirst		; (repro) the run's first play: old logs gone, the word's mode
.rp1:
	ENDC
	ADDQ.L	#1,AhiPlays
	IFD	AHISTATS
	BSR	AhiClock		; (the host's time: WinUAE's RTC)
	MOVE.L	D0,AhiSec0
	ENDC
	MOVE.B	#AHI_N_OFF,AhiNote
	BSR	AhiWanted
	BEQ	.x			; Sound Output Paula
	MOVE.B	#AHI_N_CPU,AhiNote
	TST.B	AhiCpu
	BEQ	.x			; below a 68040: Paula (the item is greyed)
	MOVE.B	#AHI_N_MIX,AhiNote
	TST.B	FMXMixOn
	BEQ	.x			; Classic, SCC/SCC+ without SCCMIX (no FMX): Paula
	MOVE.B	#AHI_N_NODEV,AhiNote
	JSR	SaLib
	TST.L	D0
	BEQ	.x			; no ahi.device
	IFD	AHIID
	MOVEQ	#SM_BAD,D0		; (test) no word; the ID as the prefs'
	MOVEQ	#0,D1
	MOVE.L	#AHIID,D2
	ELSE
	MOVE.L	AhiWordK,D0		; AHIMODE= (AUTO or an ID: AHI is on), then
	MOVE.L	AhiWordId,D1		; the settings' mode (0 = AHI Prefs' default)
	MOVE.L	PrefAhiMode,D2
	ENDC
	JSR	SmResolve
	LEA	AhiCfg,A0
	MOVE.L	D0,SA_MODE(A0)
	MOVE.L	#AHI_RATE,SA_RATE(A0)
	MOVE.L	#AHI_EFREQ,SA_EFREQ(A0)
	MOVE.L	#AHI_PALFR,SA_FRAMET(A0)
	JSR	SaOpen
	MOVE.L	D1,AhiErr
	MOVE.B	#AHI_N_FAIL,AhiNote
	TST.L	D0
	BEQ	.no
	CMP.L	#AHI_RATE,D0		; the 48 kHz tables (Sound/fmx48k.dat)
	BEQ.S	.rok
	JSR	SaClose
	MOVE.B	#AHI_N_RATE,AhiNote
	BRA	.no
.rok:	BSR	AhiPaulaDrv		; (6.1) a mode on AHI's Paula driver (paula.audio) needs the AUD
	BEQ.S	.drv			; interrupts the play holds off (only clicks): Paula direct
	JSR	SaClose			; instead, as AmiMasterGear 2.3.1
	MOVE.B	#AHI_N_PAULA,AhiNote
	BRA.S	.no
.drv:	ST	AhiOn
	TST.B	RtgOn			; (6.1) the AGA screen: the blitter ours for the play
	BNE.S	.rbo
	BSR	AhiBlitOwn
.rbo:
	MOVE.B	#AHI_N_AHI,AhiNote
	MOVE.W	#$1FFF,AhiIEClr		; INTEN and EXTER stay on (the driver's level 6)
	MOVE.W	#$7FFF-AHI_KEEPRQ,AhiIRClr
	CLR.W	AhiIEOff
	MOVE.W	#$8000|$0030|ST_OS,AhiIEPlay	; StThaw's mask: $E034
	LEA	AhiSt,A0		; the mode AHI really opened, for the title
	JSR	SaStats
	MOVE.L	AhiSt+SAS_MODE,D0
	LEA	AhiLabel,A0
	JSR	SmLabel
	ST	FMX48On			; the mix again, at 48 kHz (FMXInit ran at Paula's
	JSR	FMXInit			; rate earlier in this start)
	IFD	AHIREC
	BSR	AhiRecAlloc
	ENDC
	BRA.S	.x
.no:	JSR	SaUnlib			; the mode won't open (or a single-client driver is busy)
.x:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; ---- before Z80A (task stack, frozen, A7 a stack still), every play start. Keeps every register.
AhiStart:
	TST.B	AhiOn
	BEQ.S	.x
	MOVEM.L	D0-D1/A0-A1,-(SP)
	JSR	SaStart
	MOVE.L	#SaPoll,StPoll
	MOVE.W	FMXVbl,D0		; the first FMXFrame is a real frame
	SUBQ.W	#1,D0
	MOVE.W	D0,AhiVbl0
	SF	AhiPutF
	ST	AhiPlay			; (Z80A's INTENA write thaws: AhiIEPlay)
	MOVEM.L	(SP)+,D0-D1/A0-A1
.x:	RTS

; ---- Wait60fps while AHI plays (JMP from it, BufBasura, A3 = Regs): the wait through StYield on
; the task's stack with the OS let in; a frame with no wait (late, Turbo) yields once, no wait.
; Keeps every register but A3 (Regs, as Wait60fps).
AhiW60:
	MOVEM.L	D0-D1/A0-A1,AhiWSv
	ADDQ.L	#1,AhiFrames
	TST.B	AhiQuiet
	BNE	.q			; AHI gave up this frame: the quiet fall
	CMP.B	#2,DirPrefs+$7E		; Turbo: no wait
	BEQ.S	.nw
	IFD	DPACE
	TST.B	RtgDrew			; (DPACE) this frame drawn on the hidden page:
	BEQ.S	.dpc			; shown at the display's next refresh, whose
	MOVE.B	RtgDrawPg,D0		; return paces the frame (RtgFlip), not the
	CMP.B	RtgShown,D0		; chipset's tick
	BEQ.S	.dpc
	LEA	AhiFlipBody(PC),A0
	JSR	StYield
	BRA.S	.x
.dpc:	TST.B	RtgDb2			; (a frame on two pages the chipset paces)
	BEQ.S	.dpd
	ADDQ.L	#1,RtgDpChip
.dpd:
	ENDC
	TST.B	fps60Dat(A3)
	BEQ.S	.late			; the tick has passed already
	MOVE.B	#2,fps60Dat(A3)
	IFD	W60LOG
	JSR	W60YIn			; (debug) the frame-end log
	ENDC
	LEA	AhiWaitBody(PC),A0
	JSR	StYield
	IFD	W60LOG
	MOVEQ	#0,D0
	JSR	W60YOut
	ENDC
	BRA.S	.x
.late:	ADDQ.L	#1,AhiLate
.nw:
	IFD	W60LOG
	JSR	W60YIn
	ENDC
	LEA	AhiNoWait(PC),A0
	JSR	StYield
	IFD	W60LOG
	MOVEQ	#1,D0
	JSR	W60YOut
	ENDC
.x:	LEA	Regs,A3
	MOVE.B	#1,fps60Dat(A3)
	IFD	DPACE
	JSR	RtgDpNext		; (DPACE) the next frame's page
	ENDC
	MOVEM.L	AhiWSv,D0-D1/A0-A1
	RTS
.q:	LEA	AhiQuietBody(PC),A0	; (no frame wait: the hand-back takes a few frames)
	JSR	StYield
	JSR	StFreeze		; EXTER, SOFTINT off: Paula only from here
	BRA.S	.x

; ---- the quiet fall (6.0 RC3; StYield's body: task stack, Permit, A3 = Regs). AHI gave up
; (AhiFall). Left as it is, the driver's mixing task gets no more time (no more yields, the
; play's Forbid held), and the HDMI repeats its last segment (a tapping) until the menu. So the
; machine goes back to the OS for a moment, as for a real floppy's access (WBON, WBOFF), where
; the driver can stop properly, and everything SaOpen and SaLib got is freed there (SaClose: the sound off, AHIC_Play off, AHI_FreeAudio, the ring; SaUnlib:
; ahi.device, its IORequest and port); then the play goes on with Paula. A later play opens
; AHI afresh (AhiRunOpen). AhiRunClose (AhiOn off) only ends the play's Forbid.
AhiQuietBody:
	SF	AhiQuiet
	SF	AhiPlay			; (WBON/WBOFF: no AHI silent block; Inter: no SOFTINT)
	JSR	WBON			; the OS has the machine (A3 = Regs)
	JSR	SaClose
	JSR	SaUnlib
	SF	AhiOn
	LEA	AhiSt,A0		; the stats (the hooks while the OS had it too)
	JSR	SaStats
	LEA	AhiStT,A0
	JSR	StStats
	IFD	AHIREPRO
	MOVE.L	AhiRpN,AhiRpQt		; (repro) when, and whether all was freed
	MOVE.L	SaAhi,D0
	OR.L	SaCtrl,D0
	OR.L	SaPort,D0
	OR.L	SaReq,D0
	SNE	D0
	AND.L	#1,D0
	MOVE.L	D0,AhiRpLeft
	ENDC
	MOVE.W	#$7FFF,AhiIEClr		; the program's own masks again (as a Paula play)
	MOVE.W	#$7FFF,AhiIRClr
	MOVE.W	#$C030,AhiIEPlay
	LEA	Regs,A3
	JSR	WBOFF			; the machine back (as the disk calls' exit)
	MOVE.W	#$86E0,$DFF096
	MOVE.W	INTENA2,$DFF09A
	RTS

; the wait itself (task stack, Permit, A3 = Regs as on StYield's entry): until Inter's copper
; exit counts the tick (fps60Dat 2 -> 1)
AhiWaitBody:
	IFD	W60LOG
	JSR	W60BdIn			; (debug) the body's start and end
AhiWaitBuc:
	CMP.B	#2,fps60Dat(A3)
	BEQ.S	AhiWaitBuc
	JMP	W60BdOut
	ENDC
	CMP.B	#2,fps60Dat(A3)
	BEQ.S	AhiWaitBody
AhiNoWait:
	RTS
	IFD	DPACE
AhiFlipBody:				; (DPACE) StYield's body: the flip
	JMP	RtgFlip
	ENDC

; ---- FMXSetN at a resync (MIX48, FMX48On): the measured frame in colour clocks (FMXFrCC), as
; FMXSN48 counts it, to SaSetFrame. Uses D0-D1/A0-A1.
AhiSetFr:
	TST.B	AhiOn
	BEQ.S	.x
	MOVE.W	FMXLines,D0
	JSR	FMXFrCC			; (NTSC: 227.5 colour clocks a line)
	MOVE.L	D0,AhiFrT
	JSR	SaSetFrame
.x:	RTS

; ---- FMXFrame (FMX48On, AhiPlay): this frame's N -> D1.w. Uses D0-D1/A0-A1.
;   N > 0  SaFrame's (even, up to 1024): the block goes to SaPut (AhiPutF)
;   0      no Amiga frame since the last block (Turbo): the nominal N, the block dropped
;   -1     AHI gave up (no stream after the watchdog's restarts): Paula from now on (AhiFall)
AhiFrN:
	MOVE.W	FMXVbl,D0
	IFD	DPACE
	TST.B	RtgDpLive		; (DPACE) the display paces: a frame with no
	BNE.S	.real			; chipset VBlank in it is a real one
	ENDC
	CMP.W	AhiVbl0,D0
	BNE.S	.real
	ADDQ.L	#1,AhiDrops
	SF	AhiPutF
	MOVEQ	#0,D1
	RTS
.real:	MOVE.W	D0,AhiVbl0
	MOVE.L	SaLive,D0		; a new hook since the last frame: the mode's cadence
	CMP.L	AhiLv0,D0		; (AhiFall's note)
	BEQ.S	.nh
	MOVE.L	D0,AhiLv0
	ADDQ.L	#1,AhiHkFr
.nh:	JSR	SaFrame
	IFD	AHIFORCEFALL		; (test) the run's first AHI play gives up after
	TST.B	AhiFFDone		; AHIFORCEFALL frames, as SaFrame's -1
	BNE.S	.ff
	CMP.L	#AHIFORCEFALL,AhiFrames
	BCS.S	.ff
	ST	AhiFFDone
	MOVEQ	#-1,D1
.ff:
	ENDC
	TST.L	D1
	BMI.S	.gone
	ST	AhiPutF
	MOVE.W	D0,D1
	RTS
.gone:	SF	AhiPutF
	MOVEQ	#-1,D1
	RTS

; ---- FMXFrame after PsxFrame (FMX48On): PsxBufL/R hold the frame's output words (FM + PSG + PCM,
; PsxOut's gain applied, 14 bits); x 4 to S16S (L, R; Mono: the left word on both), SaPut.
; Uses D0-D2/A0-A2.
	CNOP	0,4
AhiPut:
	TST.B	AhiPutF
	BEQ	.x
	SF	AhiPutF
	LEA	PsxBufL,A0
	MOVE.L	A0,A1
	TST.B	PsxStereo
	BEQ.S	.m
	LEA	PsxBufR,A1
.m:	LEA	AhiBuf,A2
	MOVE.W	FMXN,D2
	SUBQ.W	#1,D2
	BMI.S	.p
.c:	MOVE.W	(A0)+,D0
	LSL.W	#2,D0
	MOVE.W	D0,(A2)+
	MOVE.W	(A1)+,D1
	LSL.W	#2,D1
	MOVE.W	D1,(A2)+
	DBF	D2,.c
.p:
	IFD	AHISTATS
	BSR	AhiPeak
	ENDC
	IFD	AHIREC
	BSR	AhiRecPut
	ENDC
	LEA	AhiBuf,A0
	MOVE.W	FMXN,D0
	ADDQ.L	#1,AhiPuts
	JSR	SaPut
.x:	RTS

; ---- FMXFrame, SaFrame gave up (D1 = -1): Paula from now on: Paula's rates, then FMXFrame
; restarts Paula (FMXFrRs); at this frame's end AhiW60 hands the machine back to the OS for a
; moment and frees the AHI audio (AhiQuietBody), then StFreeze. The note: a new hook came in on
; under a quarter of the play's frames = the mode mixes in large bursts (emu68hdmi's plain
; modes: 5-6 hooks every 5-6 frames, about 1 frame in 6), which the watchdog can't tell from a
; stall: AHI_N_SLOW; else AHI_N_GONE (A1200 low latency: about 4 frames in 5; uae.audio: about
; 2 in 5). Uses D0-D1/A0, A5 = FMXDat after.
AhiFall:
	IFD	AHIREPRO
	MOVE.L	AhiRpN,AhiRpFell	; (repro) frames into the play
	MOVE.L	SaHooks,AhiRpHk0	; and the driver's hooks so far
	ENDC
	ST	AhiQuiet
	SF	FMX48On
	ST	AhiGone
	MOVE.B	#AHI_N_GONE,AhiNote
	MOVE.L	AhiHkFr,D0		; frames a new hook came in, x 4
	LSL.L	#2,D0
	CMP.L	SaFrames,D0		; (SaFrame's count: the real frames)
	BCC.S	.n
	MOVE.B	#AHI_N_SLOW,AhiNote	; under a quarter: the mode mixes in bursts
.n:	ADDQ.L	#1,AhiFalls
	LEA	FMXDat,A5
	JSR	FMXRatePa
	MOVE.L	FMXPm,D0		; the vibrato's phase: x 2^24 -> x 65536
	LSR.L	#8,D0
	MOVE.L	D0,FMXPm
	MOVE.W	#PSX_HPSHIFT,PsxHpSh
	CLR.L	PsxTN
	SF	FMXSync
	RTS

; ---- WBON's start (task stack, PILA; the OS gets the machine for a disk access): a block of
; silence after the queued ones. The driver plays out what waits, then repeats the silent block
; (an underrun each time: counted apart, AhiDkUnd). No OS or AHI call. Keeps every register.
AhiDiskOn:
	TST.B	AhiPlay
	BEQ.S	.x
	MOVEM.L	D0-D1/A0-A1,-(SP)
	ADDQ.L	#1,AhiDisk
	LEA	AhiSt,A0
	JSR	SaStats
	MOVE.L	AhiSt+SAS_UNDER,AhiDkU0
	LEA	AhiBuf,A0
	MOVE.W	FMXN,D0
	SUBQ.W	#1,D0
.z:	CLR.L	(A0)+
	DBF	D0,.z
	LEA	AhiBuf,A0
	MOVE.W	FMXN,D0
	JSR	SaPut
	MOVEM.L	(SP)+,D0-D1/A0-A1
.x:	RTS

; ---- WBOFF's end: the underruns while the OS had the machine. Keeps every register.
AhiDiskOff:
	TST.B	AhiPlay
	BEQ.S	.x
	MOVEM.L	D0-D1/A0-A1,-(SP)
	LEA	AhiSt,A0
	JSR	SaStats
	MOVE.L	AhiSt+SAS_UNDER,D0
	SUB.L	AhiDkU0,D0
	ADD.L	D0,AhiDkUnd
	MOVEM.L	(SP)+,D0-D1/A0-A1
.x:	RTS

; ---- SALIR (task stack, PILA; still thawed, under Forbid): the sound off. Keeps every register.
AhiLeave:
	TST.B	AhiPlay
	BEQ.S	.x
	MOVEM.L	D0-D1/A0-A1,-(SP)
	JSR	SaStop
	JSR	StFreeze
	SF	AhiPlay
	MOVEM.L	(SP)+,D0-D1/A0-A1
.x:	RTS

; ---- SALIR after DESCONGELA (the machine given back, OS alive). Keeps every register.
AhiRunClose:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	TST.B	AhiOn
	BEQ.S	.nf
	LEA	AhiSt,A0
	JSR	SaStats
	LEA	AhiStT,A0
	JSR	StStats
	JSR	SaClose
	JSR	SaUnlib
	SF	AhiOn
	SF	AhiPlay
.nf:	BSR	AhiBlitFree		; (6.1, AGA) the blitter back to the OS
	IFD	AHIREPRO
	BSR	AhiRpRecord		; (repro) this play's record (AhiSt: SaStats above)
	ENDC
	SF	FMX48On			; (the next start's FMXInit: Paula's rate first)
	TST.B	AhiFbd
	BEQ.S	.np
	SF	AhiFbd
	JSR	StYieldDone		; Permit: the play's Forbid ends
.np:
	IFD	AHISTATS
	BSR	AhiClock
	SUB.L	AhiSec0,D0
	MOVE.L	D0,AhiSecs
	BSR	AhiReport
	ENDC
	IFD	AHIREC
	BSR	AhiRecWrite
	ENDC
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; ---- the menu, after RtgPlayClose (OS alive): with Sound Output AHI the window's title says
; what the last play sounded on; with Paula (or AHI greyed) the program's own title, put back if
; an earlier play changed it. Keeps every register.
AhiTitle:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	MOVE.L	MSX2Wnd,D0
	BEQ.S	.x
	TST.B	AhiAvail
	BEQ.S	.own
	CMP.B	#AHI_N_OFF,AhiNote
	BNE.S	.note
.own:	TST.B	AhiTitled
	BEQ.S	.x
	SF	AhiTitled
	LEA	MSX2WTitle,A1
	BRA.S	.set
.note:	ST	AhiTitled
	LEA	AhiTitleBuf,A1
	LEA	AhiTxPre(PC),A0
.p:	MOVE.B	(A0)+,(A1)+
	BNE.S	.p
	SUBQ.L	#1,A1
	MOVEQ	#0,D0
	MOVE.B	AhiNote,D0
	LEA	AhiLabel,A0		; "AHI: <mode name>"
	TST.B	D0
	BEQ.S	.c
	MOVE.L	(AhiNoteT,PC,D0.W*4),A0
.c:	MOVE.B	(A0)+,(A1)+
	BNE.S	.c
	LEA	AhiTitleBuf,A1
.set:	MOVE.L	MSX2Wnd,A0
	SUB.L	A2,A2
	SUBQ.L	#1,A2			; (-1: the screen's title as it is)
	MOVE.L	_INTUITIONBASE,A6
	JSR	-276(A6)		; SetWindowTitles
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS

AhiNoteT:	DC.L	0,AhiNt1,AhiNt2,AhiNt3,AhiNt4,AhiNt5,AhiNt6,AhiNt7,AhiNt8,AhiNt9,AhiNt10
AhiTxPre:	DC.B	"AmiMSX Emulator - Sound: ",0
AhiNt1:		DC.B	"Paula (AHI needs the RTG screen)",0
	IFD	SCCMIX
AhiNt2:		DC.B	"Paula (AHI needs Sound Mix Mono or Stereo)",0
	ELSE
AhiNt2:		DC.B	"Paula (AHI needs Sound Mix Mono or Stereo, not SCC)",0
	ENDC
AhiNt3:		DC.B	"Paula (no ahi.device)",0
AhiNt4:		DC.B	"Paula (the AHI mode didn't open)",0
AhiNt5:		DC.B	"Paula (AHI's rate is not 48 kHz)",0
AhiNt6:		DC.B	"Paula (AHI stopped, Paula took over)",0
AhiNt7:		DC.B	"Paula",0
AhiNt8:		DC.B	"Paula (AHI needs a 68040 or 68060)",0
AhiNt9:		DC.B	"Paula (AHI mode too slow: pick a low latency mode)",0
AhiNt10:	DC.B	"Paula (the AHI mode is AHI's own Paula driver)",0
	CNOP	0,4

; ---- Sound Output now -> D0.b = FFh AHI, 0 Paula, Z set for Paula: AHIMODE= (OFF: Paula, AUTO
; or an ID: AHI) over the settings (PrefAhi); AHIID test builds: AHI. Uses D0.
AhiWanted:
	IFD	AHIID
	ST	D0
	TST.B	D0
	RTS
	ELSE
	MOVE.L	AhiWordK,D0
	BEQ.S	.p			; no word (SM_BAD): the settings
	CMP.L	#AHI_W_OFF,D0
	SNE	D0
	TST.B	D0
	RTS
.p:	TST.B	PrefAhi
	SNE	D0
	TST.B	D0
	RTS
	ENDC

; ---- AHIMODE=<value> (Lupa's Shell words, WBToolTypes; A0 = the value): OFF, or SmParse's AUTO /
; $ID / 0xID; anything else is no word. Keeps every register.
AhiModeWord:
	MOVEM.L	D0-D1/A0,-(SP)
	CMP.B	#'"',(A0)
	BNE.S	.o
	ADDQ.L	#1,A0
.o:	MOVE.B	(A0),D0
	AND.B	#$DF,D0
	CMP.B	#"O",D0
	BNE.S	.p
	MOVE.B	1(A0),D0
	AND.B	#$DF,D0
	CMP.B	#"F",D0
	BNE.S	.p
	MOVE.L	#AHI_W_OFF,AhiWordK
	BRA.S	.x
.p:	JSR	SmParse			; D0 = SM_BAD (no word) / SM_AUTO / SM_ID, D1 = the ID
	MOVE.L	D0,AhiWordK
	MOVE.L	D1,AhiWordId
.x:	MOVEM.L	(SP)+,D0-D1/A0
	RTS

; ---- the word dropped (a choice in the menu): its Sound Output into the settings first, so the
; menu's ticks still say what plays. Uses D0.
AhiDropWord:
	BSR.S	AhiWanted
	AND.B	#1,D0
	MOVE.B	D0,PrefAhi
	CLR.L	AhiWordK		; SM_BAD
	RTS

; ---- PROGRAMA after RtgInit (OS alive, before the menus are made): AHI can be had here when the
; CPU is a 68040 or 68060 (6.1: on the AGA screen too, where it is untested and a requester says
; Emu68's HDMI sound is only heard with the AGA picture on that HDMI: AhiAgaWarn); if not, Sound
; Output and AHI Mode are greyed (NM_ITEMDISABLED). Then the AHI Mode line. Keeps every register.
AhiMenuInit:
	MOVEM.L	D0/A6,-(SP)
	MOVE.L	4.W,A6
	MOVE.W	$128(A6),D0		; AttnFlags: AFF_68040 | AFF_68060
	AND.W	#$88,D0
	SNE	AhiCpu
	SF	AhiAvail
	TST.B	AhiCpu			; (6.1: the AGA screen too, 13 Dec 2026)
	BEQ.S	.g
	ST	AhiAvail
	BSR.S	AhiModeUse
	BRA.S	.x
.g:	OR.W	#$0010,MSX2NewMenuAO+10
	OR.W	#$0010,MSX2NewMenuAM+10
.x:	MOVEM.L	(SP)+,D0/A6
	RTS

; ---- the AHI Mode line from the word and the settings (as AhiRunOpen will resolve them; ahi.device
; opened for it and closed again). Keeps every register.
AhiModeUse:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	SF	AhiNoDev
	JSR	SaLib
	TST.L	D0
	BNE.S	.d
	ST	AhiNoDev
	BRA.S	.l
.d:	MOVE.L	AhiWordK,D0
	CMP.L	#AHI_W_OFF,D0
	BNE.S	.r
	MOVEQ	#SM_BAD,D0		; (OFF: no word for the mode)
.r:	MOVE.L	AhiWordId,D1
	MOVE.L	PrefAhiMode,D2
	JSR	SmResolve
	MOVE.L	D0,AhiModeID
	BSR	AhiModeLbl
	JSR	SaUnlib
	BRA.S	.x
.l:	BSR	AhiModeLbl
.x:	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS

; ---- Emulation > AHI Mode > Pick AHI Mode...: AHI's mode requester over the menu window. Picked:
; the mode from the next Power ON or Continue, Sound Output AHI, the settings' (Save Settings
; keeps them). (6.0, sndmode API 2) The requester is centred on the menu window at a third of the
; screen by half, in the menu's font (the big menu's Pixel font, the tall font or topaz 8: the
; GadToolsBox TextAttr topaz8, whatever it points at), with the mode in use picked (Automatic:
; AHI's default mode entry, its rate from AHI Prefs); afterwards the big menu's borders are
; painted again (AhiPickEnd). Keeps every register.
AhiModePick:
	MOVEM.L	D0-D1/A0-A2,-(SP)
	TST.B	AhiAvail
	BEQ	.x
	SF	AhiNoDev
	JSR	SaLib
	TST.L	D0
	BNE.S	.d
	ST	AhiNoDev		; no ahi.device: the line says so
	BSR	AhiModeLbl
	BRA.S	.x
.d:	BSR	AhiPickFont		; A2 = the menu's TextAttr (its font open), or 0
	MOVE.L	MSX2Wnd,A0
	LEA	AhiPickT(PC),A1
	MOVE.L	AhiModeID,D0
	MOVE.L	#AHI_RATE,D1
	JSR	SmPick			; D0 = the mode (0: the default), -1 = cancelled
	BSR	AhiPickEnd		; the font closed, the big menu's borders painted again
	CMP.L	#-1,D0
	BEQ.S	.u
	MOVE.L	D0,PrefAhiMode
	MOVE.L	D0,AhiModeID
	MOVE.L	D0,-(SP)
	BSR	AhiDropWord
	MOVE.B	#1,PrefAhi
	MOVE.L	(SP)+,D0
	BSR	AhiModeLbl
	BSR	AhiTickLive
	ST	AhiWarnPend
.u:	JSR	SaUnlib
	TST.B	AhiWarnPend		; (6.1) a mode picked: on AGA, the HDMI note
	BEQ.S	.x
	SF	AhiWarnPend
	BSR	AhiAgaWarn
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2
	RTS
AhiPickT:	DC.B	"AmiMSX: AHI mode",0
	EVEN

; ---- (6.1) Sound > Sound Output, Paula or AHI picked (the menu's handler; the tick itself is read
; at ACTUPREFS as before): a switch to AHI on the AGA screen gets the HDMI note (AhiAgaWarn), once
; a switch. Keeps every register.
AhiOutPick:
	MOVEM.L	D0/A0/A6,-(SP)
	MOVE.L	#MN_AhiOn,D0
	JSR	COGECHECK
	SNE	D0
	MOVE.B	AhiOutWas,-(SP)
	MOVE.B	D0,AhiOutWas
	TST.B	(SP)+
	BNE.S	.x			; AHI already: not a switch
	TST.B	D0
	BEQ.S	.x
	BSR	AhiAgaWarn
.x:	MOVEM.L	(SP)+,D0/A0/A6
	RTS

; ---- (6.1) AHI Mode > Automatic: the HDMI note when AHI is the output. Keeps every register.
AhiAgaWarnOn:
	MOVEM.L	D0/A0/A6,-(SP)
	MOVE.L	#MN_AhiOn,D0
	JSR	COGECHECK
	BEQ.S	.x
	BSR	AhiAgaWarn
.x:	MOVEM.L	(SP)+,D0/A0/A6
	RTS

; ---- (6.1) AhiAgaWarn (OS alive, ahi.device not open, the menu window up): on the AGA screen, when
; the mode the next game asks for is Emu68 HDMI's, a requester says AHI is only heard there when
; the AGA picture also goes out through the PiStorm's HDMI, and is untested (the same words as
; AmiPCEngine, AmiMasterGear, AmiGameBoy and Arnold). Other drivers (WinUAE's uae.audio, sound
; cards, BigMig) play on AGA as normal: no requester. Keeps every register.
AhiAgaWarn:
	TST.B	RtgWant
	BNE.S	.x
	MOVEM.L	D0-D3/A0-A3/A6,-(SP)
	BSR	AhiEmuHdmi
	BEQ.S	.n
	MOVE.L	MSX2Wnd,A0
	LEA	AhiWarnES,A1
	SUB.L	A2,A2
	SUB.L	A3,A3
	MOVE.L	_INTUITIONBASE,A6
	JSR	-588(A6)		; EasyRequestArgs
.n:	MOVEM.L	(SP)+,D0-D3/A0-A3/A6
.x:	RTS

; ---- (6.1) AhiEmuHdmi (OS alive, ahi.device not open): is the mode the next game asks for Emu68
; HDMI's? The word AHIMODE= (AUTO or an ID) wins, then the settings' mode; 0 (AHI's default) is
; the Music unit's mode in ENV:Sys/ahi.prefs (AHI_DEFAULT_ID is only for AHI_AllocAudioA).
; AHIDB_Driver is compared with "emu68hdmi" (as AmiPCEngine c1e5106). -> NE = yes.
; Uses D0-D3/A0-A2/A6.
AhiEmuHdmi:
	MOVE.L	PrefAhiMode,D2
	MOVE.L	AhiWordK,D0
	CMP.L	#SM_AUTO,D0
	BNE.S	.w
	MOVEQ	#0,D2
.w:	CMP.L	#SM_ID,D0
	BNE.S	.p
	MOVE.L	AhiWordId,D2
.p:	TST.L	D2
	BNE.S	.q
	BSR	AhiPrefsMode
	TST.L	D2
	BEQ.S	.no
.q:	JSR	SaLib
	TST.L	D0
	BEQ.S	.no
	MOVE.L	D0,A6
	CLR.B	AhiDrvBuf
	MOVE.L	D2,D0
	SUB.L	A2,A2
	LEA	AhiDrvTags,A1
	JSR	-108(A6)		; AHI_GetAudioAttrsA
	JSR	SaUnlib
	LEA	AhiDrvBuf,A0
	LEA	AhiEmuNom(PC),A1
.c:	MOVE.B	(A1)+,D1
	BEQ.S	.yes
	MOVE.B	(A0)+,D0
	OR.B	#$20,D0			; lower case (letters and digits)
	CMP.B	D1,D0
	BEQ.S	.c
.no:	MOVE	#4,CCR			; Z
	RTS
.yes:	MOVE	#0,CCR
	RTS
AhiEmuNom:	DC.B	"emu68hdmi",0
	EVEN

; ---- (6.1) AhiPaulaDrv (OS alive, after SaOpen): is the mode AHI opened (SaModeGot) on AHI's own
; Paula driver (AHIDB_Driver "paula", exactly)? It needs the AUD interrupts the play holds off
; (AhiIEClr/AhiIEPlay): only clicks. As AmiMasterGear 2.3.1. -> NE = yes. Keeps the rest.
AhiPaulaDrv:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	CLR.B	AhiDrvBuf
	MOVE.L	SaAhi,A6
	MOVE.L	SaModeGot,D0
	SUB.L	A2,A2
	LEA	AhiDrvTags,A1
	JSR	-108(A6)		; AHI_GetAudioAttrsA
	LEA	AhiDrvBuf,A0
	LEA	AhiPaulaNom(PC),A1
.c:	MOVE.B	(A1)+,D1
	BEQ.S	.end
	MOVE.B	(A0)+,D0
	OR.B	#$20,D0			; lower case
	CMP.B	D1,D0
	BEQ.S	.c
	BRA.S	.no
.end:	TST.B	(A0)			; "paula" and no more
	BNE.S	.no
	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	MOVE	#0,CCR
	RTS
.no:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	MOVE	#4,CCR			; Z
	RTS
AhiPaulaNom:	DC.B	"paula",0
	EVEN

; ---- (6.1) AhiPrefsMode: D2 = the Music unit's (255) audio mode in ENV:Sys/ahi.prefs (IFF PREF,
; AHIU chunks: unit byte, pad, channels word, mode long), 0 when there's none. Uses D0-D3/A0-A1/A6.
AhiPrefsMode:
	MOVE.L	_DOSBASE,A6
	MOVE.L	#AhiPrefsNom,D1
	MOVE.L	#1005,D2		; MODE_OLDFILE
	JSR	-30(A6)			; Open
	MOVEQ	#0,D2
	MOVE.L	D0,D3
	BEQ	.x
	MOVE.L	D3,D1
	MOVE.L	#AhiPrefsBuf,D2
	MOVE.L	#AHI_PREFSZ,D3
	MOVE.L	D1,-(SP)
	JSR	-42(A6)			; Read
	MOVE.L	(SP)+,D1
	MOVE.L	D0,-(SP)
	JSR	-36(A6)			; Close
	MOVE.L	(SP)+,D3		; D3 = the bytes read
	MOVEQ	#0,D2
	LEA	AhiPrefsBuf,A0
	CMP.L	#12,D3
	BLT.S	.x
	CMP.L	#"FORM",(A0)
	BNE.S	.x
	CMP.L	#"PREF",8(A0)
	BNE.S	.x
	LEA	12(A0),A1
	ADD.L	D3,A0			; A0 = the end
.ck:	LEA	8(A1),A1
	CMP.L	A0,A1
	BHI.S	.x
	MOVE.L	-4(A1),D0		; the chunk's size
	CMP.L	#"AHIU",-8(A1)
	BNE.S	.nx
	CMP.L	#8,D0
	BLT.S	.nx
	LEA	8(A1),A6
	CMP.L	A0,A6
	BHI.S	.x
	CMP.B	#255,(A1)		; ahiup_Unit: the Music unit
	BNE.S	.nx
	MOVE.L	4(A1),D2		; ahiup_AudioMode
	BRA.S	.x
.nx:	ADDQ.L	#1,D0
	BCLR	#0,D0
	ADD.L	D0,A1
	BRA.S	.ck
.x:	RTS

; ---- (6.1) AHI on the AGA screen: AmiMSX's AGA drawing programs the blitter itself, and while AHI
; plays OS tasks run in the frame's yield (StYield). OwnBlitter for the play (OS alive, AhiRunOpen)
; makes any task that wants the blitter wait for it instead (graphics.library's queued blits have
; no level 3 to run from anyway); AhiBlitFree gives it back (AhiRunClose, OS alive). Keep every
; register.
AhiBlitOwn:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	TST.L	AhiGfx
	BNE.S	.x
	MOVE.L	4.W,A6
	LEA	AhiGfxNom(PC),A1
	MOVEQ	#39,D0
	JSR	-552(A6)		; OpenLibrary
	MOVE.L	D0,AhiGfx
	BEQ.S	.x
	MOVE.L	D0,A6
	JSR	-456(A6)		; OwnBlitter
	JSR	-228(A6)		; WaitBlit
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS
AhiBlitFree:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	MOVE.L	AhiGfx,D0
	BEQ.S	.x
	MOVE.L	D0,A6
	JSR	-228(A6)		; WaitBlit
	JSR	-462(A6)		; DisownBlitter
	MOVE.L	A6,A1
	MOVE.L	4.W,A6
	JSR	-414(A6)		; CloseLibrary
	CLR.L	AhiGfx
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS
AhiGfxNom:	DC.B	"graphics.library",0
AhiPrefsNom:	DC.B	"ENV:Sys/ahi.prefs",0
AhiWarnT:	DC.B	"AHI on the AGA screen",0
AhiWarnB:	DC.B	"AHI's sound comes out of the PiStorm's HDMI.",10
		DC.B	"On the AGA screen you only hear it if the AGA",10
		DC.B	"picture also goes out through that HDMI",10
		DC.B	"(e.g. a Flamethrower). Not tested yet.",0
AhiWarnG:	DC.B	"OK",0
	CNOP	0,4
AhiWarnES:	DC.L	20,0,AhiWarnT,AhiWarnB,AhiWarnG	; EasyStruct
AhiDrvTags:	DC.L	$80008065,AhiDrvBuf	; AHIDB_Driver
		DC.L	$8000007A,32		; AHIDB_BufferLen
		DC.L	0

; ---- the requester's font: the menu's TextAttr (topaz8) if graphics.library opens its font (kept
; open over the requester, AhiPickTF), else 0 (the screen's font). -> A2. Keeps the rest.
AhiPickFont:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	SUBA.L	A2,A2
	CLR.L	AhiPickTF
	MOVE.L	RtgGfx,D0		; (AHI is RTG only: graphics.library open)
	BEQ.S	.x
	MOVE.L	D0,A6
	LEA	topaz8,A0
	JSR	-72(A6)			; OpenFont
	MOVE.L	D0,AhiPickTF
	BEQ.S	.x
	LEA	topaz8,A2
.x:	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS

; ---- after the requester: its font closed; on the big RTG menu its dark side borders painted again
; (RmnBorders: they are drawn straight into the screen's RastPort, so where the requester's window
; was over them the screen showed its own grey). The menu window itself is a smart-refresh window:
; Intuition puts back what was under the requester. Keeps every register.
AhiPickEnd:
	MOVEM.L	D0-D1/A0-A1/A6,-(SP)
	MOVE.L	AhiPickTF,D0
	BEQ.S	.r
	CLR.L	AhiPickTF
	MOVE.L	D0,A1
	MOVE.L	RtgGfx,A6
	JSR	-78(A6)			; CloseFont
.r:
	IFND	NO_BIGMENU
	TST.B	bm_on
	BEQ.S	.x
	MOVE.L	Scr,D0
	BEQ.S	.x
	MOVE.L	D0,A0
	JSR	RmnBorders
.x:
	ENDC
	MOVEM.L	(SP)+,D0-D1/A0-A1/A6
	RTS

; ---- Emulation > AHI Mode > Automatic: AHI Prefs' default mode, and none in the settings.
; Keeps every register.
AhiModeAuto:
	TST.B	AhiAvail
	BEQ.S	.x
	MOVE.L	D0,-(SP)
	BSR	AhiDropWord
	MOVE.L	(SP)+,D0
	CLR.L	PrefAhiMode
	CLR.L	AhiModeID
	BSR	AhiModeLbl
	BSR	AhiAgaWarnOn		; (6.1) AHI the output: on AGA, the HDMI note
.x:	RTS

; ---- the AHI Mode line (AhiMLabel, the menu's first sub-item): SmLabel's "AHI: <mode name>" or
; "AHI default" (ahi.device open for a mode's name), or "No ahi.device", cut or padded with
; blanks to AHIMLBL characters (the width the menu was laid out with). When the menus are there
; the item is pointed at it again. Keeps every register.
AhiModeLbl:
	MOVEM.L	D0-D2/A0-A1/A6,-(SP)
	LEA	AhiMLabel,A0
	TST.B	AhiNoDev
	BEQ.S	.m
	LEA	AhiNoDevT(PC),A1
.c:	MOVE.B	(A1)+,(A0)+
	BNE.S	.c
	BRA.S	.e0
.m:	MOVE.L	AhiModeID,D0
	JSR	SmLabel
.e0:	LEA	AhiMLabel,A0
.e:	TST.B	(A0)+
	BNE.S	.e
	SUBQ.L	#1,A0
	LEA	AhiMLabel+AHIMLBL,A1
	CMP.L	A1,A0
	BLS.S	.pad
	MOVE.L	A1,A0			; (longer: cut)
.pad:	CMP.L	A1,A0
	BCC.S	.z
	MOVE.B	#" ",(A0)+
	BRA.S	.pad
.z:	CLR.B	(A0)
	MOVE.L	MSX2Menus,D0		; the menus made: their line shows this text
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.L	#MN_AhiNow,D0
	MOVE.L	_INTUITIONBASE,A6
	JSR	-$90(A6)		; ItemAddress
	TST.L	D0
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.L	18(A0),D0		; mi_ItemFill: GadTools' IntuiText
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.L	#AhiMLabel,12(A0)	; it_IText
.x:	MOVEM.L	(SP)+,D0-D2/A0-A1/A6
	RTS
AhiNoDevT:	DC.B	"No ahi.device",0
	EVEN

; ---- PONPREFS (before the menus are made): Sound Output's ticks from AhiWanted. Uses D0.
AhiShowTicks:
	BSR	AhiWanted
	MOVE.B	D0,AhiShown
	MOVE.B	D0,AhiOutWas		; (6.1) not a switch: no AGA requester at start
	BFINS	D0,MSX2NewMenuAO1+10{7:1}	; AHI
	NOT.B	D0
	BFINS	D0,MSX2NewMenuAO0+10{7:1}	; Paula
	RTS

; ---- the menus made (Pick AHI Mode...): Sound Output's ticks from AhiWanted. Keeps every
; register.
AhiTickLive:
	MOVEM.L	D0-D2/A0-A1/A6,-(SP)
	BSR	AhiWanted
	MOVE.B	D0,AhiShown
	MOVE.B	D0,AhiOutWas
	MOVE.B	D0,D2
	MOVE.L	#MN_AhiOn,D0
	JSR	COGECHECK		; A0 = the MenuItem
	BCLR	#0,$C(A0)		; CHECKED
	TST.B	D2
	BEQ.S	.p
	BSET	#0,$C(A0)
.p:	MOVE.L	#MN_AhiPaula,D0
	JSR	COGECHECK
	BCLR	#0,$C(A0)
	TST.B	D2
	BNE.S	.x
	BSET	#0,$C(A0)
.x:	MOVEM.L	(SP)+,D0-D2/A0-A1/A6
	RTS

; ---- ACTUPREFS (Power ON, Continue, Save Settings): Sound Output from the ticks. A tick moved in
; the menu drops the word; with the word still in force the settings stay as they were.
; Uses D0/A0/A6 (as COGECHECK).
AhiFromGUI:
	MOVE.L	#MN_AhiOn,D0
	JSR	COGECHECK
	SNE	D0
	CMP.B	AhiShown,D0
	BEQ.S	.s
	MOVE.B	D0,AhiShown		; moved: the menu's choice over the word from now on
	CLR.L	AhiWordK
.s:	TST.L	AhiWordK
	BNE.S	.x
	AND.B	#1,D0
	MOVE.B	D0,PrefAhi
.x:	RTS

	IFD	AHISTATS
; ---- OS alive: the battery clock's seconds (in WinUAE the host's clock: the play's real time
; against its frames). D0 = seconds, 0 = none. Uses D0-D1/A0-A1/A6.
AhiClock:
	MOVE.L	4.W,A6
	LEA	AhiBcName(PC),A1
	JSR	-498(A6)		; OpenResource
	TST.L	D0
	BEQ.S	.x
	MOVE.L	D0,A6
	JSR	-12(A6)			; ReadBattClock
.x:	RTS
AhiBcName:	DC.B	"battclock.resource",0
	CNOP	0,4

; ---- AhiPut (AhiBuf, D2 = -1): the play's highest |sample|. Uses D0-D2/A0.
AhiPeak:
	LEA	AhiBuf,A0
	MOVE.W	FMXN,D2
	ADD.W	D2,D2
	SUBQ.W	#1,D2
	BMI.S	.x
	MOVE.L	AhiPeakV,D1
.l:	MOVE.W	(A0)+,D0
	EXT.L	D0
	BPL.S	.a
	NEG.L	D0
.a:	CMP.L	D0,D1
	BCC.S	.n
	MOVE.L	D0,D1
.n:	DBF	D2,.l
	MOVE.L	D1,AhiPeakV
.x:	RTS

; ---- OS alive (AhiRunClose): this play's line, appended to AmiMSX:ahistats.txt. Uses D0-D7/A0-A6.
AhiReport:
	LEA	AhiArgv,A1
	MOVE.L	AhiPlays,(A1)+
	MOVEQ	#0,D0
	MOVE.B	AhiNote,D0
	MOVE.L	D0,(A1)+
	MOVE.L	AhiErr,(A1)+
	LEA	AhiSt,A0
	MOVE.L	SAS_RATE(A0),(A1)+
	MOVE.L	SAS_MODE(A0),(A1)+
	MOVE.L	AhiFrames,(A1)+
	MOVE.L	SAS_FRAMES(A0),(A1)+
	LEA	AhiStT,A2
	MOVE.L	STS_YIELDS(A2),(A1)+
	MOVE.L	STS_SAR(A2),(A1)+
	MOVE.L	SAS_HOOKS(A0),(A1)+
	MOVE.L	SAS_UNDER(A0),(A1)+
	MOVE.L	AhiDkUnd,(A1)+
	MOVE.L	SAS_OVER(A0),(A1)+
	MOVE.L	SAS_RESTARTS(A0),(A1)+
	MOVE.L	AhiFalls,(A1)+
	MOVE.L	SAS_GAPMAX(A0),(A1)+
	MOVE.L	SAS_STATE(A0),(A1)+
	MOVE.L	SAS_CORR(A0),(A1)+
	MOVE.L	SAS_NOMINAL(A0),(A1)+
	MOVE.L	AhiFrT,(A1)+
	MOVE.L	AhiLate,(A1)+
	MOVE.L	AhiDrops,(A1)+
	MOVE.L	AhiPuts,(A1)+
	MOVE.L	AhiDisk,(A1)+
	MOVE.L	AhiPeakV,(A1)+
	MOVE.L	AhiSecs,(A1)+
	LEA	SAS_FILL(A0),A0
	MOVEQ	#SA_SLOTS-1,D0
.f:	MOVE.L	(A0)+,(A1)+
	DBF	D0,.f
	LEA	AhiFmt(PC),A0
	LEA	AhiArgv,A1
	LEA	AhiPutCh(PC),A2
	LEA	AhiTxt,A3
	MOVE.L	4.W,A6
	JSR	-522(A6)		; RawDoFmt
	MOVE.L	_DOSBASE,A6
	MOVE.L	#AhiStName,D1
	MOVE.L	#1004,D2		; MODE_READWRITE: kept, or made
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	D4,D1
	MOVEQ	#0,D2
	MOVEQ	#1,D3			; OFFSET_END
	JSR	-66(A6)			; Seek
	LEA	AhiTxt,A0
	MOVE.L	A0,D3
.e2:	TST.B	(A0)+
	BNE.S	.e2
	SUBQ.L	#1,A0
	SUB.L	A0,D3
	NEG.L	D3			; the line's length
	MOVE.L	D4,D1
	MOVE.L	#AhiTxt,D2
	JSR	-48(A6)			; Write
	IFD	DPACE			; (test) the display pacing's line
	JSR	RtgDpRep		; (A0 = format, A1 = its counts)
	LEA	AhiPutCh(PC),A2
	LEA	AhiTxt,A3
	MOVE.L	A6,-(SP)
	MOVE.L	4.W,A6
	JSR	-522(A6)		; RawDoFmt
	MOVE.L	(SP)+,A6
	LEA	AhiTxt,A0
	MOVE.L	A0,D3
.e3:	TST.B	(A0)+
	BNE.S	.e3
	SUBQ.L	#1,A0
	SUB.L	A0,D3
	NEG.L	D3
	MOVE.L	D4,D1
	MOVE.L	#AhiTxt,D2
	JSR	-48(A6)			; Write
	ENDC
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.x:	RTS

AhiPutCh:
	MOVE.B	D0,(A3)+
	RTS

AhiFmt:	DC.B	"play %ld note %ld err %ld rate %ld mode %lx frames %ld saframes %ld "
	DC.B	"yields %ld sar %ld hooks %ld under %ld diskunder %ld over %ld restarts %ld "
	DC.B	"fallbacks %ld gapmax %ld state %ld corr %ld nominal %ld frameCC %ld "
	DC.B	"late %ld dropped %ld puts %ld wbon %ld peak %ld secs %ld fill %ld %ld %ld %ld %ld %ld "
	DC.B	"%ld %ld %ld %ld %ld %ld %ld %ld %ld %ld",10,0
	IFNE	SA_SLOTS-16
	FAIL	AhiFmt prints 16 fill counts: match SA_SLOTS
	ENDC
	IFD	AHIRAM			; (repro builds on the A1200: RAM:)
AhiStName:	DC.B	"RAM:ahistats.txt",0
	ELSE
	IFD	AHIPROGDIR		; (a real A1200 has no AmiMSX: assign)
AhiStName:	DC.B	"PROGDIR:ahistats.txt",0
	ELSE
AhiStName:	DC.B	"AmiMSX:ahistats.txt",0
	ENDC
	ENDC
	CNOP	0,4
	ENDC

	IFD	AHIREC
; ---- OS alive (AhiRunOpen): the record's buffer, once: "AHR1", the rate, bytes used, blocks,
; then the blocks. Uses D0-D1/A0-A1/A6.
AhiRecAlloc:
	TST.L	AhiRecBuf
	BNE.S	.x
	MOVE.L	4.W,A6
	MOVE.L	#AHIREC+16,D0
	MOVEQ	#1,D1			; MEMF_PUBLIC
	JSR	-198(A6)		; AllocMem
	MOVE.L	D0,AhiRecBuf
	BEQ.S	.x
	MOVE.L	D0,A0
	MOVE.L	#"AHR1",(A0)+
	MOVE.L	#AHI_RATE,(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
.x:	RTS

; ---- AhiPut: this block (N.W, then AhiBuf's N x L, R) while there is room. Uses D0-D2/A0-A1.
AhiRecPut:
	MOVE.L	AhiRecBuf,D0
	BEQ.S	.x
	MOVE.L	D0,A1
	MOVEQ	#0,D1
	MOVE.W	FMXN,D1
	LSL.L	#2,D1
	ADDQ.L	#2,D1			; this block's bytes
	MOVE.L	8(A1),D0
	ADD.L	D1,D0
	CMP.L	#AHIREC,D0
	BHI.S	.x
	MOVE.L	D0,8(A1)
	ADDQ.L	#1,12(A1)
	SUB.L	D1,D0
	LEA	16(A1,D0.L),A1
	MOVE.W	FMXN,D2
	MOVE.W	D2,(A1)+
	LEA	AhiBuf,A0
	SUBQ.W	#1,D2
	BMI.S	.x
.c:	MOVE.L	(A0)+,(A1)+
	DBF	D2,.c
.x:	RTS

; ---- OS alive (AhiRunClose): the record so far to AmiMSX:ahirec.bin. Uses D0-D4/A0-A1/A6.
AhiRecWrite:
	MOVE.L	AhiRecBuf,D0
	BEQ.S	.x
	MOVE.L	_DOSBASE,A6
	MOVE.L	#AhiRecName,D1
	MOVE.L	#1006,D2		; MODE_NEWFILE
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	D4,D1
	MOVE.L	AhiRecBuf,D2
	MOVE.L	D2,A0
	MOVE.L	8(A0),D3
	ADD.L	#16,D3
	JSR	-48(A6)			; Write
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.x:	RTS
AhiRecName:	DC.B	"AmiMSX:ahirec.bin",0
	CNOP	0,4
	ENDC

	IFD	AHIREPRO
	IFND	AHISTATS
	FAIL	AHIREPRO needs AHISTATS
	ENDC
; ---- (test, -DAHIREPRO) "AmiMSX AHI Repro": RC2 test 2a without the menu or the keyboard, for a
; remote run (amimcp). A game named on the CLI powers on (AutoGo) and plays AHIRP_F1 MSX frames;
; then Help is pressed for it (AhiRpFrame: the key matrix's Help bit, as a key script's HELP),
; and in the menu (AhiRpRun, from AutoGoNow) Sound Output's ticks are moved as Intuition's mutual
; exclude would move them, Paula, and Continue (MSX_CONT: ACTUPREFS, AhiFromGUI, the play) for
; AHIRP_F2 frames; then AHI and Continue for AHIRP_F3 frames; then the program quits (LupaQuit).
; AHIMODE=AUTO|$<id> sets the settings' mode for the whole run (a moved tick drops the word).
; Out: ahirepro.txt (the verdict line first, then a line a play), ahistats.txt, w60log.bin
; (RAM: with AHIRAM). LOAD=<n>: every MSX frame busy-waits n beam lines (the play's Forbid held),
; as a heavier game would: less of the frame is left for the yield, where AHI's driver tasks run.
	IFND	AHIRP_F1
AHIRP_F1	= 300			; MSX frames on AHI (5 s at 60 Hz)
	ENDC
	IFND	AHIRP_F2
AHIRP_F2	= 300			; on Paula
	ENDC
	IFND	AHIRP_F3
AHIRP_F3	= 600			; on AHI again
	ENDC
AHIRP_WAIT	= 100			; ticks (2 s) in the menu before each Continue
AHIRP_RS	= 56			; a play's record

; Emula1Frame, every MSX frame (A3 = Regs): Help down once this play's frames are done. Keeps
; every register.
AhiRpFrame:
	MOVE.L	D0,-(SP)
	MOVE.L	AhiRpLoad,D0		; LOAD=: n beam lines (VHPOSR's line byte changes)
	BEQ.S	.nl
	MOVE.L	D1,-(SP)
	MOVE.L	D2,-(SP)
	MOVE.B	$DFF006,D1
.bl:	MOVE.B	$DFF006,D2
	CMP.B	D1,D2
	BEQ.S	.bl
	MOVE.B	D2,D1
	SUBQ.L	#1,D0
	BNE.S	.bl
	MOVE.L	(SP)+,D2
	MOVE.L	(SP)+,D1
.nl:	ADDQ.L	#1,AhiRpN
	MOVE.L	AhiRpN,D0
	CMP.L	AhiRpLim,D0
	BCS.S	.x
	BCLR	#2,KEY+14(A3)		; Help (0 = down)
.x:	MOVE.L	(SP)+,D0
	RTS

; LupaArgs: A0 = LOAD='s value, decimal -> AhiRpLoad (0-1000). Uses D0-D1/A0.
AhiRpLoadWord:
	MOVEQ	#0,D0
.d:	MOVEQ	#0,D1
	MOVE.B	(A0)+,D1
	SUB.B	#'0',D1
	CMP.B	#9,D1
	BHI.S	.e
	MULU.W	#10,D0
	ADD.L	D1,D0
	CMP.L	#1000,D0
	BLS.S	.d
	MOVE.L	#1000,D0
.e:	MOVE.L	D0,AhiRpLoad
	RTS

; AutoGoNow, play 1 over (Help), the menu (OS alive): plays 2 and 3, the report. Uses everything.
AhiRpRun:
	MOVEQ	#0,D0			; Sound Output > Paula, Continue
	MOVE.L	#AHIRP_F2,D1
	BSR.S	AhiRpPlay
	MOVEQ	#-1,D0			; Sound Output > AHI, Continue
	MOVE.L	#AHIRP_F3,D1
	BSR.S	AhiRpPlay
	BSET	#2,REGS+KEY+14
	BRA	AhiRpWrite

; D0.b = FFh AHI / 0 Paula, D1 = the play's MSX frames: Help let go, 2 s, the ticks, Continue.
AhiRpPlay:
	MOVEM.L	D0-D1,-(SP)
	BSET	#2,REGS+KEY+14		; Help up
	MOVE.L	_DOSBASE,A6
	MOVEQ	#AHIRP_WAIT,D1
	JSR	-198(A6)		; Delay
	MOVEM.L	(SP)+,D0-D1
	CLR.L	AhiRpN
	MOVE.L	D1,AhiRpLim
	MOVE.B	D0,D2
	MOVE.L	#MN_AhiOn,D0
	JSR	COGECHECK		; A0 = the MenuItem
	BCLR	#0,$C(A0)		; CHECKED
	TST.B	D2
	BEQ.S	.p
	BSET	#0,$C(A0)
.p:	MOVE.L	#MN_AhiPaula,D0
	JSR	COGECHECK
	BCLR	#0,$C(A0)
	TST.B	D2
	BNE.S	.c
	BSET	#0,$C(A0)
.c:	JMP	MSX_CONT

; AhiRunOpen, the run's first play (OS alive): the old logs deleted; AHIMODE= into the settings.
; Uses D0-D1/A0-A1/A6.
AhiRpFirst:
	MOVE.L	_DOSBASE,A6
	MOVE.L	#AhiStName,D1
	JSR	-72(A6)			; DeleteFile
	MOVE.L	#AhiRpName,D1
	JSR	-72(A6)
	IFD	W60LOG
	MOVE.L	#W60Name,D1
	JSR	-72(A6)
	ENDC
	MOVE.L	AhiWordK,D0
	CMP.L	#SM_ID,D0
	BNE.S	.a
	MOVE.L	AhiWordId,PrefAhiMode
	RTS
.a:	CMP.L	#SM_AUTO,D0
	BNE.S	.x
	CLR.L	PrefAhiMode
.x:	RTS

; AhiRunClose, every play (AhiSt: SaStats if AHI was open): the play's record. Uses D0-D1/A0.
AhiRpRecord:
	MOVE.L	AhiPlays,D0
	SUBQ.L	#1,D0
	CMP.L	#3,D0
	BHI.S	.x
	MULU.W	#AHIRP_RS,D0
	LEA	AhiRpRec,A0
	ADD.L	D0,A0
	MOVEQ	#0,D0
	MOVE.B	AhiNote,D0
	MOVE.L	D0,(A0)+		; 0 note
	MOVE.L	AhiRpN,(A0)+		; 4 MSX frames
	MOVE.L	AhiRpFell,(A0)+		; 8 the fall's frame, 0 = none
	LEA	AhiSt,A1
	MOVE.L	SAS_MODE(A1),(A0)+	; 12
	MOVE.L	SAS_MAXPLAY(A1),(A0)+	; 16
	MOVE.L	SAS_RESTARTS(A1),(A0)+	; 20
	MOVE.L	SAS_HOOKS(A1),D0
	MOVE.L	D0,(A0)+		; 24
	TST.L	AhiRpFell
	BEQ.S	.h
	SUB.L	AhiRpHk0,D0		; hooks after the fall (the driver still running)
	BRA.S	.h2
.h:	MOVEQ	#0,D0
.h2:	MOVE.L	D0,(A0)+		; 28
	MOVE.L	SAS_GAPMAX(A1),(A0)+	; 32
	MOVE.L	SAS_UNDER(A1),(A0)+	; 36
	MOVE.L	AhiFrames,(A0)+		; 40 Wait60fps calls through the yield
	MOVE.L	AhiLate,(A0)+		; 44
	MOVE.L	AhiRpQt,(A0)+		; 48 the quiet fall's frame, 0 = none
	MOVE.L	AhiRpLeft,(A0)+		; 52 AHI still open after it (1)
.x:	RTS

; AhiRpRun's end (OS alive): ahirepro.txt. Uses everything.
AhiRpWrite:
	MOVE.L	#AhiTxt,AhiRpPos
	LEA	AhiRpRec,A4		; the verdict: the first AHI play (1, 3) that didn't hold
	MOVEQ	#1,D5
	LEA	AhiRpOk(PC),A0
	SUB.L	A1,A1
.v:	CMP.L	#2,D5
	BEQ.S	.vn
	MOVE.L	(A4),D0
	BEQ.S	.vn
	LEA	AhiArgv,A1
	CMP.L	#AHI_N_GONE,D0
	BEQ.S	.vg
	CMP.L	#AHI_N_SLOW,D0
	BNE.S	.vd
.vg:	MOVE.L	8(A4),(A1)
	MOVE.L	D5,4(A1)
	LEA	AhiRpFellT(PC),A0
	BRA.S	.vf
.vd:	MOVE.L	D5,(A1)
	MOVE.L	D0,4(A1)
	LEA	AhiRpNoT(PC),A0
	BRA.S	.vf
.vn:	LEA	AHIRP_RS(A4),A4
	ADDQ.L	#1,D5
	CMP.L	#3,D5
	BLS.S	.v
	LEA	AhiRpOk(PC),A0
	LEA	AhiArgv,A1
.vf:	BSR	AhiRpFmt
	LEA	AhiRpRec,A4
	MOVEQ	#1,D5
.l:	LEA	AhiArgv,A1
	MOVE.L	D5,(A1)+
	LEA	AhiRpAhiT(PC),A0
	CMP.L	#2,D5
	BNE.S	.w
	LEA	AhiRpPaT(PC),A0
.w:	MOVE.L	A0,(A1)+
	MOVE.L	(A4),D0
	LEA	AhiRpAhiT(PC),A0
	TST.L	D0
	BEQ.S	.s
	LEA	AhiRpGoneT(PC),A0
	CMP.L	#AHI_N_GONE,D0
	BEQ.S	.s
	CMP.L	#AHI_N_SLOW,D0
	BEQ.S	.s
	LEA	AhiRpPaT(PC),A0
.s:	MOVE.L	A0,(A1)+
	MOVE.L	D0,(A1)+		; note
	MOVEQ	#13-1,D1
	LEA	4(A4),A0
.c:	MOVE.L	(A0)+,(A1)+		; frames .. late
	DBF	D1,.c
	LEA	AhiRpLineT(PC),A0
	LEA	AhiArgv,A1
	BSR	AhiRpFmt
	LEA	AHIRP_RS(A4),A4
	ADDQ.L	#1,D5
	CMP.L	#3,D5
	BLS	.l
	LEA	AhiArgv,A1
	MOVE.L	AhiRpLoad,(A1)
	LEA	AhiRpLoadT(PC),A0
	BSR	AhiRpFmt
	MOVE.L	_DOSBASE,A6
	MOVE.L	#AhiRpName,D1
	MOVE.L	#1006,D2		; MODE_NEWFILE
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	#AhiTxt,D2
	MOVE.L	AhiRpPos,D3
	SUB.L	D2,D3
	MOVE.L	D4,D1
	JSR	-48(A6)			; Write
	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.x:	RTS

; A0 = the format, A1 = its arguments: appended at AhiRpPos (moved to the text's NUL).
; Uses D0-D1/A0-A1/A6.
AhiRpFmt:
	MOVEM.L	A2-A3,-(SP)
	MOVE.L	AhiRpPos,A3
	LEA	AhiPutCh(PC),A2
	MOVE.L	4.W,A6
	JSR	-522(A6)		; RawDoFmt
	MOVE.L	AhiRpPos,A0
.e:	TST.B	(A0)+
	BNE.S	.e
	SUBQ.L	#1,A0
	MOVE.L	A0,AhiRpPos
	MOVEM.L	(SP)+,A2-A3
	RTS

AhiRpOk:	DC.B	"AHI held",10,0
AhiRpFellT:	DC.B	"AHI fell after %ld frames (play %ld)",10,0
AhiRpNoT:	DC.B	"AHI did not start (play %ld, note %ld)",10,0
AhiRpLineT:	DC.B	"play %ld wants %s: %s (note %ld), frames %ld, fell at %ld, mode %lx, "
		DC.B	"maxplay %ld, restarts %ld, hooks %ld (after the fall %ld), gapmax %ld, "
		DC.B	"under %ld, yields %ld, late %ld, quiet fall at %ld (AHI left open %ld)",10,0
AhiRpLoadT:	DC.B	"load %ld lines a frame",10,0
AhiRpAhiT:	DC.B	"AHI",0
AhiRpPaT:	DC.B	"Paula",0
AhiRpGoneT:	DC.B	"AHI, then Paula",0
	IFD	AHIRAM
AhiRpName:	DC.B	"RAM:ahirepro.txt",0
	ELSE
	IFD	AHIPROGDIR
AhiRpName:	DC.B	"PROGDIR:ahirepro.txt",0
	ELSE
AhiRpName:	DC.B	"AmiMSX:ahirepro.txt",0
	ENDC
	ENDC
	CNOP	0,4
AhiRpLim:	DC.L	AHIRP_F1
AhiRpPos:	DC.L	0
AhiRpLoad:	DC.L	0		; LOAD=: busy beam lines an MSX frame
	ENDC

	SECTION	AhiData,DATA
	CNOP	0,4
AhiIEClr:	DC.W	$7FFF		; EXCON, WBON, WBOFF: INTENA's clear ($1FFF with AHI)
AhiIRClr:	DC.W	$7FFF		; EXCON, Z80A, WBON, WBOFF: INTREQ's ($5FFB with AHI)
AhiIEOff:	DC.W	$4000		; EXCON's INTEN off (0 with AHI: nothing)
AhiIEPlay:	DC.W	$C030		; Z80A's play mask ($E034 with AHI: StThaw's)
FMX48On:	DC.B	0		; FMX/PSX at 48 kHz this play (AHI open)
AhiOn:		DC.B	0		; SaOpen succeeded this play
AhiPlay:	DC.B	0		; playing through AHI (thawed)
AhiGone:	DC.B	0		; AHI gave up this play: Paula
AhiQuiet:	DC.B	0		; AhiFall asked AhiW60 for the quiet fall (AhiQuietBody)
	IFD	AHIFORCEFALL
AhiFFDone:	DC.B	0		; (test) the forced fall has been
	ENDC
AhiFbd:		DC.B	0		; the play's Forbid is on (StYieldInit)
AhiPutF:	DC.B	0		; this frame's block goes to SaPut
AhiNote:	DC.B	AHI_N_OFF	; what the last play sounded on (AHI_N_*)
AhiCpu:		DC.B	0		; a 68040 or 68060 (AhiMenuInit)
AhiAvail:	DC.B	0		; AHI can be had: AhiCpu (not greyed; 6.1: AGA too)
AhiShown:	DC.B	0		; Sound Output's AHI tick as last set (FFh: ticked)
AhiOutWas:	DC.B	0		; (6.1) the AHI tick before the last Sound Output pick
AhiWarnPend:	DC.B	0		; (6.1) Pick AHI Mode...: a mode picked, the AGA note next
		EVEN
AhiGfx:		DC.L	0		; (6.1, AGA) graphics.library while the blitter is ours
AhiTitled:	DC.B	0		; AhiTitle changed the window's title
AhiNoDev:	DC.B	0		; no ahi.device (the AHI Mode line says so)
	CNOP	0,4
AhiWordK:	DC.L	0		; AHIMODE=: SM_BAD (0) none, SM_AUTO, SM_ID, AHI_W_OFF
AhiWordId:	DC.L	0		; its ID (SM_ID)
AhiModeID:	DC.L	0		; the AHI mode the menu shows (0: AHI Prefs' default)
AhiPickTF:	DC.L	0		; the requester's font, open while it is up (AhiPickFont)
AhiMLabel:	DC.B	"AHI not in use"	; the AHI Mode line (as long as the widest it shows:
		DCB.B	AHIMLBL-14," "	; the menu is laid out with this text)
		DC.B	0
		DCB.B	SM_LABEL+8-AHIMLBL-1,0	; (SmLabel writes up to SM_LABEL bytes)
	CNOP	0,4

	SECTION	AhiBss,BSS
	CNOP	0,4
AhiCnt:					; this play's counters (cleared at AhiRunOpen)
AhiFrames:	DS.L	1		; Wait60fps calls (emulated frames)
AhiLate:	DS.L	1		; of them with the tick already passed (no wait)
AhiDrops:	DS.L	1		; FMXFrame blocks dropped (no Amiga frame since the last: Turbo)
AhiPuts:	DS.L	1		; blocks handed to SaPut
AhiFalls:	DS.L	1		; fallbacks to Paula (SaFrame -1)
AhiDisk:	DS.L	1		; WBON calls
AhiDkU0:	DS.L	1
AhiDkUnd:	DS.L	1		; underruns between WBON and WBOFF
AhiFrT:		DS.L	1		; the frame SaSetFrame got, colour clocks
AhiPeakV:	DS.L	1		; (AHISTATS) the highest |sample|
AhiLv0:		DS.L	1		; SaLive at the last real frame
AhiHkFr:	DS.L	1		; real frames a new hook came in
AHI_CNTN	= (*-AhiCnt)/4
AhiSec0:	DS.L	1		; (AHISTATS) the battery clock at the open,
AhiSecs:	DS.L	1		; seconds to the close
AhiErr:		DS.L	1		; SaOpen's SA_E_*
AhiPlays:	DS.L	1		; play starts
AhiRecBuf:		DS.L	1		; (AHIREC) the record's buffer
AhiWSv:		DS.L	4		; AhiW60's D0-D1/A0-A1
AhiVbl0:	DS.W	1		; FMXVbl at the last real frame
		DS.W	1
AhiCfg:		DS.B	SA_SIZE
AhiSt:		DS.B	SAS_SIZE
AhiStT:		DS.B	STS_SIZE
AhiLabel:	DS.B	SM_LABEL
AhiTitleBuf:	DS.B	128
AHI_PREFSZ	= 1024
AhiPrefsBuf:	DS.B	AHI_PREFSZ	; (6.1) ENV:Sys/ahi.prefs (AhiPrefsMode)
AhiDrvBuf:	DS.B	32		; (6.1) the mode's AHIDB_Driver (AhiEmuHdmi)
	IFD	AHISTATS
AhiArgv:	DS.L	26+SA_SLOTS	; AhiReport: 26 counts, then the fill counts
AhiTxt:		DS.B	2048
	ENDC
	IFD	AHIREPRO
AhiRpN:		DS.L	1		; MSX frames this play
AhiRpFell:	DS.L	1		; AhiRpN at the fall, 0 = none
AhiRpQt:	DS.L	1		; AhiRpN when the quiet fall was done
AhiRpLeft:	DS.L	1		; 1: ahi.device or the audio still open after it
AhiRpHk0:	DS.L	1		; SaHooks at the fall
AhiRpRec:	DS.B	4*AHIRP_RS
	ENDC
AhiBuf:		DS.L	SA_MAXN		; one block, S16S (L, R)
AhiDummy:	DS.B	2*FMXMAXN	; PsxOutSide's Paula bytes at 48 kHz (unused)

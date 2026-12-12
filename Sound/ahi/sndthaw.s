; sndthaw.s: the OS window for a frozen emulator in AHI mode. MIT, see ../LICENSE.
;
; An emulator that has taken the machine over (vectors, INTENA and DMACON its own) lets the OS
; run just enough for an AHI driver: INTEN, EXTER and SOFTINT on top of its play mask, the
; "selective thaw" (DESIGN.md section 3, measured in SPIKE.md). Exec keeps its level 1 and 6
; vectors ($64, $78). The emulator keeps $6C, the copper, DMACON, Paula and the hand-read
; keyboard. PORTS stays off: the OS's level 2 handler would steal key bytes, and timer.device
; requests never complete while thawed (SPIKE.md finding 3).
;
; Two forms:
;   T-pre    cores with a real stack in A7 (AmiPCEngine, AmiGameBoy). The task may be preempted
;            at any time. StThaw after the takeover, StFreeze before giving the machine back.
;            The main loop may call the OS (SaPoll) once a frame.
;   T-yield  cores that use A7 as a table (the Z80 cores). Play runs under Forbid, and the
;            frame-end wait goes through StYield: it moves to the task's own stack, calls StPoll,
;            Permits, runs the wait, Forbids and comes back. No OS or AHI call anywhere else in
;            play, and none on a scratch stack (SPIKE.md finding 4).
;
; Calls. D0-D1/A0-A1 scratch, the rest kept.
;   StThaw       D0.w = the emulator's play INTENA. Sets INTEN, EXTER and SOFTINT on top. After
;                the takeover (any mode, any stack).
;   StFreeze     EXTER and SOFTINT off again (INTEN stays for the emulator's own levels). Before
;                giving the machine back, or when falling back to Paula in play.
;   StYieldInit  T-yield, on the task's stack with the OS alive, before the takeover: Forbid,
;                and the caller's stack pointer noted as the yield stack. Nothing the caller keeps
;                may lie below that stack pointer while it plays.
;   StYield      T-yield, the frame-end wait, under Forbid, on any stack (it pushes only the
;                return address). A0 = the wait routine: it runs on the task stack with the OS
;                allowed to run, gets D2-D7/A2-A6 as they were on entry, may change any register
;                and must return with SP as it found it. StYield returns D2-D7/A2-A6 as on entry.
;   StYieldDone  T-yield, back on the task's stack after play: Permit.
;   StPoll       .l, set by the caller: a routine StYield calls on the task stack before the
;                Permit, 0 = none (SaPoll). It must keep D2-D7/A2-A6.
;   StStats      A0 = STS_SIZE bytes out.
; Labels: St*, ST_*, STS_*. Assemble with -devpac -nocase -m68020.

ST_API		= 1
ST_OS		= $6004		; INTEN, EXTER, SOFTINT
StLVOForbid	= -132
StLVOPermit	= -138

STS_YIELDS	= 0		; .l yields since StYieldInit
STS_SAR		= 4		; .l of them with a task switch waiting at the Permit (SysFlags SF_SAR)
STS_SIZE	= 8

	SECTION	StCode,CODE

	CNOP	0,4
StThaw:
	OR.W	#$8000|ST_OS,D0
	MOVE.W	D0,$DFF09A
	RTS

StFreeze:
	MOVE.W	#ST_OS&$3FFF,$DFF09A
	RTS

StYieldInit:
	MOVE.L	A6,-(SP)
	MOVE.L	4.W,A6
	JSR	StLVOForbid(A6)
	MOVE.L	(SP)+,A6
	LEA	4(SP),A0		; the caller's SP once this returns
	MOVE.L	A0,StTaskSP
	CLR.L	StYields
	CLR.L	StSar
	RTS

	CNOP	0,4
StYield:
	MOVE.L	SP,StSaveSP
	MOVE.L	StTaskSP,SP
	MOVEM.L	D2-D7/A2-A6,-(SP)
	MOVE.L	A0,-(SP)
	ADDQ.L	#1,StYields
	MOVE.L	StPoll,D0
	BEQ.S	.np
	MOVE.L	D0,A1
	JSR	(A1)
.np:	MOVE.L	4.W,A6
	TST.W	$124(A6)		; SysFlags: SF_SAR, a switch waits for the Permit
	BPL.S	.ns
	ADDQ.L	#1,StSar
.ns:	JSR	StLVOPermit(A6)
	MOVE.L	(SP)+,A0
	MOVEM.L	(SP),D2-D7/A2-A6
	JSR	(A0)
	MOVE.L	4.W,A6
	JSR	StLVOForbid(A6)
	MOVEM.L	(SP)+,D2-D7/A2-A6
	MOVE.L	StSaveSP,SP
	RTS

StYieldDone:
	MOVE.L	A6,-(SP)
	MOVE.L	4.W,A6
	JSR	StLVOPermit(A6)
	MOVE.L	(SP)+,A6
	RTS

StStats:
	MOVE.L	StYields,STS_YIELDS(A0)
	MOVE.L	StSar,STS_SAR(A0)
	RTS

	SECTION	StBss,BSS
	CNOP	0,4
StPoll:		DS.L	1
StTaskSP:	DS.L	1
StSaveSP:	DS.L	1
StYields:	DS.L	1
StSar:		DS.L	1

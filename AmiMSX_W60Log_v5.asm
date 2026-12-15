; AmiMSX_W60Log_v5.asm: (debug, -DW60LOG) the frame-end log, for the late frames of the AHI
; work (C:\AMD\amimsx-plan\ahi-late.md). Any build: Paula, MIX48, AHI, turbo R; no PERF needed.
;
; One 32-byte record a frame, from the call of Wait60fps in Emula1Frame (W60Pre, W60Post), the
; AHI yield (AhiW60: W60YIn, W60YOut; its wait body: W60BdIn, W60BdOut) and the copper tick in
; Inter (VDP_Emul: W60Tick). Times are FMXVbl.w:line.w (Amiga frames since the start, beam line).
;   0  L  Wait60fps called (the MSX frame's work done)
;   4  L  (AHI) the wait body started (after SaPoll and the Permit), 0 = no body
;   8  L  (AHI) the wait body saw the tick
;   12 L  Wait60fps returned (the next MSX frame starts)
;   16 L  the last copper tick (fps60Dat counted down) before the return
;   20 B  fps60Dat at the call (0: the tick had passed, a late frame)
;   21 B  flags: 1 a task switch waited at the Permit (SF_SAR), 2 FMXSetN ran (a resync),
;         4 AHI played, 8 AhiW60 took its late (no-wait) path, 16 AmiMSX wrote BEAMCON0
;         (From VDP: R#9's 50/60 Hz), 32 that write was PAL, 64 FMXLines is 313 (PAL)
;   22 W  (AHI) exec DispCount's change across StYield (task switches)
;   24 W  FMXN (this frame's samples); -DW60HOOK: sndahi.s's SaLive.w, the live hooks so far
;   26 W  copper ticks so far (low word)
;   28 L  (AHI) the first 4 bytes of the name of the task at the head of TaskReady at the call
;
; W60Dump (the menu, OS alive, every return): a block appended to w60log.bin ("W60M", play,
; records, frames, late, kind, lines, then the records); the records then start again.
; PROGDIR: with AHIPROGDIR (A1200), else AmiMSX:.

W60MAX		= 16384			; records a play (512 KB)

	SECTION	W60Code,CODE
	CNOP	0,4
; D0.l = FMXVbl.w:line.w, the two read as one. Uses D0-D1.
W60Now:
	MOVE.W	FMXVbl,D1
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.L	#$1FF,D0
	CMP.W	FMXVbl,D1
	BNE.S	W60Now
	SWAP	D1
	CLR.W	D1
	OR.L	D1,D0
	RTS

; Emula1Frame, before Wait60fps (BufBasura). Keeps every register.
W60Pre:
	MOVEM.L	D0-D1/A0,W60Sv
	CLR.L	W60BIn
	CLR.L	W60BOut
	CLR.W	W60Dd
	CLR.L	W60Rdy
	CLR.B	W60Flg
	BSR	W60Now
	MOVE.L	D0,W60In
	LEA	Regs,A0
	MOVE.B	fps60Dat(A0),W60F60
	MOVEM.L	W60Sv,D0-D1/A0
	RTS

; Emula1Frame, after Wait60fps (BufBasura). Keeps every register.
W60Post:
	MOVEM.L	D0-D1/A0,W60Sv
	BSR	W60Now
	MOVE.L	D0,W60Ret
	ADDQ.L	#1,W60Frames
	TST.B	W60F60
	BNE.S	.ok
	ADDQ.L	#1,W60Late
.ok:	TST.B	W60Rs
	BEQ.S	.nr
	SF	W60Rs
	OR.B	#2,W60Flg
.nr:	TST.B	W60Bc
	BEQ.S	.nb
	SF	W60Bc
	OR.B	#16,W60Flg
	TST.B	W60BcV
	BEQ.S	.nb
	OR.B	#32,W60Flg
.nb:	CMP.W	#313,FMXLines
	BNE.S	.np
	OR.B	#64,W60Flg
.np:
	IFD	AHI
	TST.B	AhiPlay
	BEQ.S	.na
	OR.B	#4,W60Flg
.na:
	ENDC
	IFD	EDGELOG
	MOVE.L	EdA,W60BIn
	MOVE.L	EdS,W60BOut
	MOVE.L	EdL,W60Rdy
	MOVE.L	EdT0,D0			; (jitter) the tile pass's start, packed
	BSR	EdPack
	MOVE.W	D0,W60Dd
	CLR.L	EdA
	CLR.L	EdS
	CLR.L	EdL
	CLR.L	EdT0
	ENDC
	MOVE.L	W60N,D0
	CMP.L	#W60MAX,D0
	BCC.S	.x
	ADDQ.L	#1,W60N
	LSL.L	#5,D0
	LEA	W60Rec,A0
	ADD.L	D0,A0
	MOVE.L	W60In,(A0)+
	MOVE.L	W60BIn,(A0)+
	MOVE.L	W60BOut,(A0)+
	MOVE.L	W60Ret,(A0)+
	MOVE.L	W60Tk,(A0)+
	MOVE.B	W60F60,(A0)+
	MOVE.B	W60Flg,(A0)+
	MOVE.W	W60Dd,(A0)+
	IFD	EDGELOG
	MOVE.L	EdT1,D0			; (jitter) 24: the render's end, packed;
	BSR	EdPack			; 26: the frame's line 0 R#18, its flags
	MOVE.W	D0,(A0)+
	MOVE.B	EdF,(A0)+
	MOVE.B	EdV,(A0)+
	CLR.L	EdT1
	CLR.B	EdF
	ELSE
	IFD	W60HOOK
	MOVE.W	SaLive+2,(A0)+		; (-DW60HOOK) the AHI hooks so far (low word)
	ELSE
	MOVE.W	FMXN,(A0)+
	ENDC
	MOVE.W	W60TkN+2,(A0)+
	ENDC
	MOVE.L	W60Rdy,(A0)+
.x:	MOVEM.L	W60Sv,D0-D1/A0
	IFD	R9LOG
	BSR	R9Frame
	ENDC
	RTS

; Inter's copper exit (supervisor stack, IPL 7), after the fps60Dat count. Keeps every register.
W60Tick:
	MOVEM.L	D0-D1,-(SP)
	BSR	W60Now
	MOVE.L	D0,W60Tk
	ADDQ.L	#1,W60TkN
	MOVEM.L	(SP)+,D0-D1
	RTS

	IFD	AHI
; AhiW60, before StYield (BufBasura, Forbid). Keeps every register.
W60YIn:
	MOVEM.L	D0/A0-A1,W60YSv
	MOVE.L	4.W,A0
	MOVE.L	$11C(A0),W60Dc0		; DispCount
	MOVE.L	StSar,W60Sar0
	MOVE.L	$196(A0),A1		; TaskReady.lh_Head
	TST.L	(A1)			; (the list's tail node: empty)
	BEQ.S	.x
	MOVE.L	10(A1),D0		; ln_Name
	BEQ.S	.x
	MOVE.L	D0,A1
	MOVE.L	(A1),W60Rdy
.x:	MOVEM.L	W60YSv,D0/A0-A1
	RTS

; AhiW60, after StYield (BufBasura, Forbid). D0 = 1: the late path. Keeps every register.
W60YOut:
	MOVEM.L	D0/A0,W60YSv
	TST.W	D0
	BEQ.S	.nl
	OR.B	#8,W60Flg
.nl:	MOVE.L	4.W,A0
	MOVE.L	$11C(A0),D0
	SUB.L	W60Dc0,D0
	MOVE.W	D0,W60Dd
	MOVE.L	StSar,D0
	CMP.L	W60Sar0,D0
	BEQ.S	.x
	OR.B	#1,W60Flg
.x:	MOVEM.L	W60YSv,D0/A0
	RTS

; AhiWaitBody's start and end (task stack, Permit). Use D0-D1.
W60BdIn:
	BSR	W60Now
	MOVE.L	D0,W60BIn
	RTS
W60BdOut:
	BSR	W60Now
	MOVE.L	D0,W60BOut
	RTS
	ENDC

	IFD	EDGELOG
; (debug, -DEDGELOG with -DW60LOG) Lilly's Saga edges: when the playfield's R#18 goes into the
; master copper (Act_Adjust, EdA), when the sprite overlay buffer is switched (CREASPRITES in
; SPR1DBL, EdS), when the line list is built (ActCopperLine, EdL), and the first line and count of
; the R#18 line events (AcCoRutAdjust, EdJ). Stored in the record's AHI fields (4, 8, 28, 22).
EdgeA:	MOVEM.L	D0-D1,-(SP)
	BSR	W60Now
	MOVE.L	D0,EdA
	MOVEM.L	(SP)+,D0-D1
	RTS
EdgeS:	MOVEM.L	D0-D1,-(SP)
	BSR	W60Now
	MOVE.L	D0,EdS
	MOVEM.L	(SP)+,D0-D1
	RTS
EdgeL:	MOVEM.L	D0-D1,-(SP)
	BSR	W60Now
	MOVE.L	D0,EdL
	CLR.W	EdJ
	MOVEM.L	(SP)+,D0-D1
	RTS
EdgeJ:	TST.B	EdJ+1
	BNE.S	.n
	MOVE.B	D7,EdJ
.n:	ADDQ.B	#1,EdJ+1
	RTS
; (jitter) The tile pass starts (PRINT4, after the sprites): its time and the frame's line 0
; R#18 (TabRasDATA+3); it ends (E1FTail, the renderer's return). Keep every register.
EdgeT0:	MOVEM.L	D0-D1,-(SP)
	BSR	W60Now
	MOVE.L	D0,EdT0
	MOVE.B	TabRasDATA+3,EdV
	MOVEM.L	(SP)+,D0-D1
	RTS
EdgeT1:	MOVEM.L	D0-D1,-(SP)
	BSR	W60Now
	MOVE.L	D0,EdT1
	MOVEM.L	(SP)+,D0-D1
	RTS
; D0.l FMXVbl:line -> D0.w (frame & $7F) << 9 | line, 0 for none.
EdPack:	TST.L	D0
	BEQ.S	.z
	MOVE.L	D0,D1
	SWAP	D1
	AND.W	#$7F,D1
	LSL.W	#8,D1
	ADD.W	D1,D1
	AND.W	#$1FF,D0
	OR.W	D1,D0
.z:	RTS
	ENDC

; The menu, OS alive, every return from play: the play's block appended to w60log.bin, then
; the records start again. Keeps every register.
W60Dump:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	ADDQ.L	#1,W60Play
	MOVEQ	#0,D0			; the build and what the play sounded on
	IFD	AHI
	MOVE.B	AhiNote,D0
	LSL.W	#8,D0
	OR.B	#1,D0
	ELSE
	MOVE.W	#$FF00,D0
	ENDC
	IFD	TURBOR
	OR.B	#2,D0
	ENDC
	IFD	MIX48
	OR.B	#4,D0
	ENDC
	MOVE.L	D0,W60Kind
	MOVEQ	#0,D0
	MOVE.W	FMXLines,D0
	MOVE.L	D0,W60Lns
	MOVE.L	_DOSBASE,A6
	MOVE.L	#W60Name,D1
	MOVE.L	#1004,D2		; MODE_READWRITE: kept, or made
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	D4,D1
	MOVEQ	#0,D2
	MOVEQ	#1,D3			; OFFSET_END
	JSR	-66(A6)			; Seek
	MOVE.L	D4,D1
	MOVE.L	#W60Hdr,D2
	MOVEQ	#W60HdrEnd-W60Hdr,D3
	JSR	-48(A6)			; Write
	MOVE.L	D4,D1
	MOVE.L	#W60Rec,D2
	MOVE.L	W60N,D3
	LSL.L	#5,D3
	BEQ.S	.c
	JSR	-48(A6)
.c:	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.x:	CLR.L	W60N
	CLR.L	W60Frames
	CLR.L	W60Late
	IFD	R9LOG
	BSR	R9Dump
	ENDC
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

	IFD	R9LOG
; (debug, -DR9LOG with -DW60LOG) Who writes VDP R#9 (the NT bit: 50/60 Hz) and what RG9SAV
; (Z80 FFE8h) holds over time. One 16-byte record per R#9 write (VDP9's entry, port 99h or
; 9Bh) and one per frame where RG9SAV changed (W60Post), the first R9MAX of a play:
;   0  W  KeyFrN (MSX frames since power on)
;   2  W  CurLine
;   4  B  the value written (RG9SAV for a frame record)
;   5  B  port A8h (primary slots); $FF marks a frame record
;   6  W  Z80 PC = A5 - (A7).w         (A7 as TraceStub/VwlSub take it)
;   8  W  Z80 PC = A5 - 4(A7).w        (the Restas entry under the port handler's return)
;   10 B  RG9SAV (Z80 FFE8h through page 7's read pointer)
;   11 B  DirROM+$2B (the main BIOS byte the Japanese ID patch writes)
;   12 L  A5 - DirROM (the PC's host address in the ROM sets: bank = /$4100)
; R9Dump appends "R9LG", play, records, DirROM, then the records to w60log's folder r9log.bin.
R9MAX		= 2048

; VDP9's entry: D1 = 9, D2.b = the value, A3 = REGS, A5 the Z80 PC (host). A0 = where to go
; back to (R9A0 holds A0). No stack: D0/A1 kept in memory.
	CNOP	0,4
R9Sub:	MOVE.L	A0,R9Ret
	MOVE.L	D0,R9D0
	MOVE.L	A1,R9A1
	MOVE.L	R9N,D0
	CMP.L	#R9MAX,D0
	BCC.S	.x
	ADDQ.L	#1,R9N
	LSL.L	#4,D0
	LEA	R9Rec,A0
	ADD.L	D0,A0
	MOVE.W	KeyFrN+2,(A0)+
	MOVE.W	CurLine(A3),(A0)+
	MOVE.B	D2,(A0)+
	MOVE.B	DA8(A3),(A0)+
	MOVE.W	A5,D0
	SUB.W	(A7),D0
	MOVE.W	D0,(A0)+
	MOVE.W	A5,D0
	SUB.W	4(A7),D0
	MOVE.W	D0,(A0)+
	MOVE.L	PagRead+28(A3),A1
	MOVE.L	#$FFE8,D0
	MOVE.B	(A1,D0.L),(A0)+
	MOVE.B	DirROM+$2B,(A0)+
	MOVE.L	A5,D0
	SUB.L	#DirROM,D0
	MOVE.L	D0,(A0)+
.x:	MOVE.L	R9A1,A1
	MOVE.L	R9D0,D0
	MOVE.L	R9A0,A0
	JMP	([R9Ret])

; W60Post: a record when RG9SAV changed since the last frame. Keeps every register.
R9Frame:
	MOVEM.L	D0/A0-A1,R9FSv
	LEA	Regs,A1
	MOVE.L	PagRead+28(A1),A0
	MOVE.L	#$FFE8,D0
	MOVE.B	(A0,D0.L),D0
	AND.W	#$FF,D0
	CMP.W	R9Last,D0
	BEQ.S	.x
	MOVE.W	D0,R9Last
	MOVE.L	R9N,D0
	CMP.L	#R9MAX,D0
	BCC.S	.x
	ADDQ.L	#1,R9N
	LSL.L	#4,D0
	LEA	R9Rec,A0
	ADD.L	D0,A0
	MOVE.W	KeyFrN+2,(A0)+
	MOVE.W	CurLine(A1),(A0)+
	MOVE.B	R9Last+1,(A0)+
	MOVE.B	#$FF,(A0)+
	MOVE.L	#-1,(A0)+
	MOVE.B	R9Last+1,(A0)+
	MOVE.B	DirROM+$2B,(A0)+
	CLR.L	(A0)+
.x:	MOVEM.L	R9FSv,D0/A0-A1
	RTS

; W60Dump (OS alive): append the play's records to r9log.bin, then start again.
R9Dump:
	ADDQ.L	#1,R9Play
	MOVE.L	#DirROM,R9Dir
	MOVE.L	_DOSBASE,A6
	MOVE.L	#R9Name,D1
	MOVE.L	#1004,D2		; MODE_READWRITE
	JSR	-30(A6)			; Open
	MOVE.L	D0,D4
	BEQ.S	.x
	MOVE.L	D4,D1
	MOVEQ	#0,D2
	MOVEQ	#1,D3			; OFFSET_END
	JSR	-66(A6)			; Seek
	MOVE.L	D4,D1
	MOVE.L	#R9Hdr,D2
	MOVEQ	#R9HdrEnd-R9Hdr,D3
	JSR	-48(A6)			; Write
	MOVE.L	D4,D1
	MOVE.L	#R9Rec,D2
	MOVE.L	R9N,D3
	LSL.L	#4,D3
	BEQ.S	.c
	JSR	-48(A6)
.c:	MOVE.L	D4,D1
	JSR	-36(A6)			; Close
.x:	CLR.L	R9N
	MOVE.W	#$100,R9Last
	RTS

	IFD	AHIRAM
R9Name:		DC.B	"RAM:r9log.bin",0
	ELSE
	IFD	AHIPROGDIR
R9Name:		DC.B	"PROGDIR:r9log.bin",0
	ELSE
R9Name:		DC.B	"AmiMSX:r9log.bin",0
	ENDC
	ENDC
	CNOP	0,4
	ENDC

	IFD	AHIRAM
W60Name:	DC.B	"RAM:w60log.bin",0
	ELSE
	IFD	AHIPROGDIR
W60Name:	DC.B	"PROGDIR:w60log.bin",0
	ELSE
W60Name:	DC.B	"AmiMSX:w60log.bin",0
	ENDC
	ENDC
	CNOP	0,4

	SECTION	W60Data,DATA
	CNOP	0,4
W60Hdr:		DC.B	"W60M"
W60Play:	DC.L	0		; plays so far
W60N:		DC.L	0		; records
W60Frames:	DC.L	0		; Wait60fps calls
W60Late:	DC.L	0		; of them with the tick passed (fps60Dat 0)
W60Kind:	DC.L	0		; 1 AHI build, 2 TURBOR, 4 MIX48; bits 8-15 AhiNote ($FF none)
W60Lns:		DC.L	0		; FMXLines (the last resync's 313/262; 0: no FMX)
W60HdrEnd:
	IFD	R9LOG
R9Hdr:		DC.B	"R9LG"
R9Play:		DC.L	0
R9N:		DC.L	0
R9Dir:		DC.L	0		; DirROM's address
R9HdrEnd:
R9Last:		DC.W	$100		; RG9SAV at the last frame ($100: none yet)
	ENDC

	SECTION	W60Bss,BSS
	CNOP	0,4
W60Sv:		DS.L	3
W60YSv:		DS.L	3
W60In:		DS.L	1
W60BIn:		DS.L	1
W60BOut:	DS.L	1
W60Ret:		DS.L	1
W60Tk:		DS.L	1
W60TkN:		DS.L	1
W60Dc0:		DS.L	1
W60Sar0:	DS.L	1
W60Rdy:		DS.L	1
W60Dd:		DS.W	1
W60F60:		DS.B	1
W60Flg:		DS.B	1
W60Rs:		DS.B	1		; FMXSetN ran since the last record
W60Bc:		DS.B	1		; R#9 (or DATOSINIT) wrote BEAMCON0 since the last record,
W60BcV:		DS.B	1		; the last value's low byte ($20 PAL, 0 NTSC)
		DS.B	1
W60Rec:		DS.B	32*W60MAX
	IFD	EDGELOG
EdA:		DS.L	1
EdS:		DS.L	1
EdL:		DS.L	1
EdJ:		DS.W	1
EdT0:		DS.L	1
EdT1:		DS.L	1
EdV:		DS.B	1
EdF:		DS.B	1		; (jitter) path flags, set by the build under test
	ENDC
	IFD	R9LOG
	CNOP	0,4
R9Ret:		DS.L	1
R9A0:		DS.L	1
R9A1:		DS.L	1
R9D0:		DS.L	1
R9FSv:		DS.L	3
R9Rec:		DS.B	16*R9MAX
	ENDC

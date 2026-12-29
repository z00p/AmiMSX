	IFND	HALIGN
HALIGN	EQU	4
	ENDC
P8INV:	MACRO
	IFND	NO_P8SKIP		; (4.8) the SCREEN 8 conversion's copies: void
	ADDQ.B	#1,P8G
	BNE.S	\@g
	ST	P8GWrap
\@g:
	ENDC
	ENDM

	IFND	NO_AHI			; (6.0) AHI in the release programs: Emulation >
	IFND	AHI			; Sound Output Paula (the default) or AHI, at run
	IFND	MIX48			; time (AmiMSX_Ahi_v5.asm). -DNO_AHI: without it,
	IFND	HANGCHK			; as before. Not in the MIX48 check builds, nor
	IFND	PERFTICKS		; with the debug escapes AHI can't go with (they
	IFND	EXCCHK			; take the CPU from an interrupt).
AHI=1
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	ENDC
	IFD	AHI			; (6.1) RTG display pacing while AHI plays: the
	IFND	NO_DPACE		; frame shown at the HDMI's refresh (RtgFlip,
	IFND	DPACE			; AmiMSX_Rtg_v4.asm). -DNO_DPACE: the chipset
DPACE=1				; paces, as in 6.0.
	ENDC
	ENDC
	ENDC


;	 -----------------------------------------------
;	/  AmiMSX Emulator v3.1  (For AMIGA Computers)  \
;	|  1994/00 (c) RED Soft.  (10-4/94 => 25-9/00)  |
;	|  Sistemas de emulaci�n y programaci�n por:    |
;	\  Juan Antonio G�mez G�lvez.   (Alias 007!)    /
;	 -----------------------------------------------

;  **  Escrito con Devpac III  **  C�digo para MC68020 o superiores. **

Usuario=0		; N�mero de usuario registrado.
MENU=0
TOTAL=0			; 1=No prepara datos fundamentales AmigaDos.

Key_ON=1		; 1=Off.

FM_Pak_ROM=1
FFFF_ON=1

	IFND	NO_SCCMIX		; (6.0) On by default: the SCC's five voices
	IFND	SCCMIX			; in the Sound mix (SCCMIX) and the MSX2 at
SCCMIX=1				; 60 Hz with Use Japanese ID (R9FIX).
	ENDC				; -DNO_SCCMIX, -DNO_R9FIX: as 5.9.
	ENDC
	IFND	NO_R9FIX
	IFND	R9FIX
R9FIX=1
	ENDC
	ENDC

	IFD	AHI			; (AHI step 2) The RTG AHI check program: the Sound
	IFND	MIX48			; mix (FMX, PSX) at 48 kHz to AHI, through the
MIX48=1				; T-yield (AmiMSX_Ahi_v5.asm); Paula as before
	ENDC				; when AHI isn't used (AGA, Classic, SCC, no
	IFD	HANGCHK			; device). Not with the debug escapes that
	FAIL	AHI with HANGCHK	; take the CPU from an interrupt (the play's
	ENDC				; Forbid and the yield's stack stay behind).
	IFD	PERFTICKS
	FAIL	AHI with PERFTICKS
	ENDC
	IFD	EXCCHK
	FAIL	AHI with EXCCHK
	ENDC
	ENDC
	IFND	MIX48			; MXPA: Paula's rate code assembled. Every
MXPA=1				; build but MIX48's; AHI has both, chosen by
	ELSE				; FMX48On at run time.
	IFD	AHI
MXPA=1
	ELSE
MXPA=0
	ENDC
	ENDC

	IFD	TURBOR			; (turbo R) The line counter in 7.16 MHz
	IFND	R8GEN			; ticks: an R800 cycle each, a Z80 cycle
R8SITE=1			; two (ZCYC). Every cost site reads its cost
ZCYC=2				; from R8CostO/R8CostH, set for the running
R8NO	SET	0		; CPU by R8CostSet (Otra's sites: R8NO, the
R8NH	SET	0		; others: R8NH). R8GEN: the plain counter,
	ENDC				; for tools/r8map.py's listing.
	ENDC
	IFND	ZCYC
ZCYC=1
	ENDC
ZVDP=6/ZCYC		; VDP cycles (21.48 MHz) a counter unit
	IFD	TURBOR			; (turbo R) PCM: DAC writes kept a frame,
PCMLOGMAX=1024			; and the level a step of the DAC's byte
PCMGAIN=48			; gives in FMXMix (+-6144 full scale).
	ENDC
HPeriod=228*ZCYC	; Z80 cycles per line (3.58 MHz / 15.7 kHz). The MSX adds a
			; wait state to every M1 fetch: Otra charges T-states + 1,
			; CB/DD/ED/FD prefixes 1 more. (Was 202 with plain T-states,
			; ~1.13 on average: io measured 'not 50 Hz'.)
	IFD	R8SITE
; (turbo R) An Otra site: its Z80 cost (\1 cycles) in R8OZ; its R800 cost
; comes from r800cost.i (tools/r8map.py), in the same order.
R8OREC:	MACRO
	SECTION	R8OZ,DATA
	DC.W	(\1)*ZCYC
	SECTION	MSX2,CODE
R8NO	SET	R8NO+1
	ENDM
; Another site: \1 Z80 cycles, \2 R800 cycles (R8CostH+2*R8NH, then R8NH
; moves on).
R8H:	MACRO
	SECTION	R8HZ,DATA
	DC.W	(\1)*ZCYC
	SECTION	R8HR,DATA
	DC.W	\2
	SECTION	MSX2,CODE
R8NH	SET	R8NH+1
	ENDM
; The counter less such a site's cost, through register \3 (flags as SUB).
R8SUB:	MACRO
	MOVE.W	R8CostH+2*R8NH,\3
	SUB.W	\3,(A3)
	R8H	\1,\2
	ENDM
	ENDC

VPeriodPAL=313
VPeriodNTSC=262

	IFD	NO_EARLYDRAW		; (4.7) The late input read (LrRead) needs
NO_LATEREAD=1			; the 4.7 frame order.
	ENDC
ColorDebug=1
	IFND	MSX2PLUS		; (4.0) MSX2+ machine: V9958 R#25/R#27 (fine
MSX2PLUS=1			; scroll, mask). The symbol only has to exist
	ENDC			; (CLAMPM, the menu's machine labels).

; Linear 48/64Kb cartridges (common in modern homebrew): no mapper, the ROM
; maps straight from &H0000, so the "AB" header is at file offset &H4000.
; \1 = DirCart (An, 8Kb pages already spaced at $2080), \2 = BucCart (ea),
; \3 = Dn out: 16Kb pages to map (3 or 4), or 0 with Z set if not linear.
; Inline on purpose: A7 is not a stack while the Z80 core is set up.
MiraLin:	MACRO
	MOVEQ	#3,\3
	CMP.L	#(6*$2080)+$80,\2	; 48Kb?
	BEQ.S	\@T
	MOVEQ	#4,\3
	CMP.L	#(8*$2080)+$80,\2	; 64Kb?
	BNE.S	\@N
\@T:	CMP.W	#"AB",$80(\1)		; "AB" at &H0000: normal ROM.
	BEQ.S	\@N
	CMP.W	#"AB",$80+(2*$2080)(\1)	; "AB" at &H4000: linear ROM.
	BEQ.S	\@F
\@N:	MOVEQ	#0,\3
\@F:	TST.L	\3
	ENDM

; Bank number written by the Z80, as openMSX RomBlocks::setRom does: used as
; is below the number of banks, else wrapped with the mask. The mask alone
; broke ROMs whose size is not a power of two (1088Kb Barbarian: 68 banks).
; \1 = MaskROMx (A3 offset), \2 = NumROMx (bank count).  Out: D1.W
; Sprite snapshot (MiraInterSnap/T): copy the sprite attribute table and
; the 512 bytes before it (the mode 2 colour table) to \1 and R#6's table
; to \3, then set \2. IMPSPR/IMPSPR2 draw from the snapshots instead of
; VRAM at the end of the frame, so mid-frame changes show as on screen:
; Chikubi Ninja ends its list (Y=216 in #0) under its HUD and in VBlank,
; Uridium switches sprite tables (R#5/R#6) under its HUD at line 63.
; Scanline handlers may only change D1: the rest is the Z80 core's.
; TRACE builds: log a sprite-table event (8 bytes: frame.w, CurLine.w, tag.b,
; value.b, SprSplit.w). Only uses memory: safe in I/O and line handlers.
	IFD	BANDCHK
; BANDCHK (PERF builds, debug): log VDP commands and plane conversions
; (BcRing, 256 x 16 bytes); \1 = type, \2 = byte, \3/\4/\5 = words.
BCLOG:	MACRO
	IFD	BCSTOP			; (freeze the log at MSX frame BCSTOP)
	CMP.L	#BCSTOP,DispN
	BCS.S	\@g
	ST	BcFrz
\@g:
	ENDC
	TST.B	BcFrz
	BNE.S	\@x
	MOVEM.L	D0/A0,BcSv
	MOVE.L	BcPtr,D0
	AND.W	#255,D0
	LSL.W	#4,D0
	LEA	BcRing,A0
	ADDA.W	D0,A0
	MOVE.W	DispN+2,(A0)+
	MOVE.W	REGS+CurLine,(A0)+
	MOVE.B	#\1,(A0)+
	MOVE.B	\2,(A0)+
	MOVE.W	\3,(A0)+
	MOVE.W	\4,(A0)+
	MOVE.W	\5,(A0)+
	MOVE.L	MSXVideoMode+REGS,(A0)+
	ADDQ.L	#1,BcPtr
	MOVEM.L	BcSv,D0/A0
\@x:
	ENDM
	ENDC

	IFD	BANDCHK
BCSUM:	MACRO
	MOVEM.L	D0-D1/A0,BcSv2
	MOVE.L	BcA4,A0
	MOVEQ	#0,D0
	MOVE.W	#511,D1
\@l:	ADD.L	(A0)+,D0
	ROL.L	#1,D0
	DBF	D1,\@l
	MOVE.L	D0,BcSum
	MOVEM.L	BcSv2,D0-D1/A0
	ENDM
	ENDC

; (4.0) The power LED bit is also the audio filter (low-pass). AmiMSX used
; it as a disk light and turned the filter off; with the Audio filter option
; (PrefFilter) it stays on while a game runs (less hiss from the 8-bit FM
; and PSG output). FILTOFF: LED/filter off unless the option is on.
; COPIATXT4/ACTUALIZA4: mark the tile row a blit at A4 writes to.
DBROW:	MACRO
	TST.B	DbOn
	BEQ.S	\@x
	MOVE.L	A4,D1
	SUB.L	ScreenPtr,D1
	LSR.L	#8,D1
	LSR.L	#2,D1
	AND.W	#31,D1
	BFSET	DbRowsCur{D1:1}
\@x:
	ENDM

FILTOFF:	MACRO
	TST.B	PrefFilter
	BNE.S	\@k
	BSET	#1,$BFE001
\@k:
	ENDM

	IFD	U2TRVADDR
; (U2TRV) Freeze at a port-98 write to VRAM offset U2TRVADDR from MSX frame
; U2TRVFR on (default 0: any frame), whatever the mode's handler (A2 is the
; write pointer). Needs TRACE (TraceFreeze) and U2TRV (TrvFrame).
	IFND	U2TRVFR
U2TRVFR	EQU	0
	ENDC
	IFND	TRACE
	FAIL	U2TRVADDR needs -DTRACE (TraceFreeze)
	ENDC
	IFND	U2TRV
	FAIL	U2TRVADDR needs -DU2TRV (TrvFrame)
	ENDC
U2TRAP:	MACRO
	CMPA.L	#DIRVRAM+U2TRVADDR,A2
	BNE.S	\@n
	CMP.W	#U2TRVFR,TrvFrame
	BCS.S	\@n
	JMP	TraceFreeze
\@n:
	ENDM
	ENDC
	IFD	VWLOG
; (debug) VWLX reg,Dn: a pseudo entry in the VWLOG ring (register = reg,
; value = Dn.b, PC = 0): renderer events next to the VDP writes.
VWLX:	MACRO
	MOVE.L	A0,VwlA0
	MOVE.L	VwlPtr,A0
	CMP.L	#0,A0
	BNE.S	\@p
	LEA	VwlBuf,A0
\@p:	MOVE.W	KeyFrN+2,(A0)+
	MOVE.W	REGS+CurLine,(A0)+
	MOVE.B	#\1,(A0)+
	MOVE.B	\2,(A0)+
	CLR.W	(A0)+
	CMP.L	#VwlEnd,A0
	BCS.S	\@w
	LEA	VwlBuf,A0
\@w:	MOVE.L	A0,VwlPtr
	ADDQ.L	#1,VwlN
	MOVE.L	VwlA0,A0
	ENDM
VWLA:	MACRO
	MOVE.L	A0,VwlA0
	MOVE.L	VwlPtr,A0
	CMP.L	#0,A0
	BNE.S	\@p
	LEA	VwlBuf,A0
\@p:	MOVE.W	KeyFrN+2,(A0)+
	MOVE.W	REGS+CurLine,(A0)+
	MOVE.B	#\1,(A0)+
	MOVE.B	\2,(A0)+
	MOVE.W	\3,(A0)+
	CMP.L	#VwlEnd,A0
	BCS.S	\@w
	LEA	VwlBuf,A0
\@w:	MOVE.L	A0,VwlPtr
	ADDQ.L	#1,VwlN
	MOVE.L	VwlA0,A0
	ENDM
	ENDC
	IFD	VWLOG
; (5.2, debug) VWLOG: each VDP register write (port 99h or 9Bh) except the
; command and status ones (R#14-17, R#32 up) goes into a 16K-entry ring:
; KeyFrN.w, CurLine.w, register.b, value.b, Z80 PC.w. PerfDump appends it to
; perf.bin ("VWLG", count.L, ring). D1 = register, D2.b = value; no stack.
VWLOGM:	MACRO
	CMP.B	#14,D1
	BCS.S	\@l
	CMP.B	#18,D1
	BCS.S	\@x
	CMP.B	#32,D1
	BCC.S	\@x
\@l:	MOVE.L	A0,VwlA0		; (out of line: the turbo R build's
	LEA	\@x(PC),A0		; OUTS table stays in reach)
	JMP	VwlSub
\@x:
	ENDM
	ENDC
	IFD	U2TRV
; (U2TRV) Two ring entries with the Z80 PC (A5 - Restas base, as TraceStub):
; tag $EA = high byte, $EB = low byte. Uses D1 (scratch in port handlers).
U2TRVPC:	MACRO
	MOVE.L	D1,TrvD1
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	MOVE.W	D1,TrvPC
	TRVLOG	$EA,TrvPC
	TRVLOG	$EB,TrvPC+1
	MOVE.L	TrvD1,D1
	ENDM
	ENDC
	IFD	TRACE
TRVLOG:	MACRO
	MOVE.L	A0,TrvA0
	MOVE.L	TrvPtr,A0
	MOVE.W	TrvFrame,(A0)+
	MOVE.W	REGS+CurLine,(A0)+
	MOVE.B	#\1,(A0)+
	MOVE.B	\2,(A0)+
	MOVE.W	SprSplit,(A0)+
	CMP.L	#TrvRegs,A0		; (Not TrvEnd: TraceFreeze fills TrvRegs.)
	BCS.S	\@ok
	LEA	TrvBuf,A0
\@ok:	MOVE.L	A0,TrvPtr
	MOVE.L	TrvA0,A0
	ENDM
	ENDC

; CORRCHK (TRACE builds, vasm -DTRACE=1 -DCORRCHK=1): every line, look for a
; code address in the page tables below REGS (Desbor -160..-97, Restas longs
; -92+8p). The Z80 core keeps A7 in that table, and a port or line handler's
; first-level JSR leaves its return address in the page's scratch long
; (-96+8p); anything pushed deeper (a nested BSR/JSR, MOVEM -(SP)) lands on
; another page's Restas or Desbor entry. On the first hit: CorrVal (the
; value: a return address names the call), CorrAt (where + 4), CorrLine,
; CorrFrame, then TraceFreeze (trace.bin).
	IFD	CORRCHK
CORRCHECK:	MACRO
	MOVEM.L	D0-D1/A0,CorrSv
	LEA	REGS-160,A0
	MOVEQ	#16-1,D0
\@D:	MOVE.L	(A0)+,D1
	CMP.L	#CodeLo,D1
	BCS.S	\@Dn
	CMP.L	#CodeHi,D1
	BCS	\@Hit
\@Dn:	DBF	D0,\@D
	LEA	REGS-92+4,A0
	MOVEQ	#8-1,D0
\@R:	MOVE.L	-4(A0),D1
	CMP.L	#CodeLo,D1
	BCS.S	\@Rn
	CMP.L	#CodeHi,D1
	BCS	\@Hit
\@Rn:	ADDQ.L	#8,A0
	DBF	D0,\@R
	BRA	\@X
\@Hit:	SUB.L	#CodeLo,D1		; Offset in the code section,
	MOVE.L	D1,CorrVal
	SUB.L	#REGS,A0		; the slot's offset from REGS (+4),
	MOVE.L	A0,CorrAt
	MOVE.W	REGS+CurLine,CorrLine
	MOVE.W	TrvFrame,CorrFrame
	TRVLOG	$C0,CorrVal		; into the event ring (read_trv.py).
	TRVLOG	$C1,CorrVal+1
	TRVLOG	$C2,CorrVal+2
	TRVLOG	$C3,CorrVal+3
	TRVLOG	$C4,CorrAt+2
	TRVLOG	$C5,CorrAt+3
	MOVEM.L	CorrSv,D0-D1/A0
	JMP	TraceFreeze
\@X:	MOVEM.L	CorrSv,D0-D1/A0
	ENDM
	ENDC

; PERF builds: sub-timers (see PerfStamp). PERFSUB0 marks, PERFSUB n adds the
; time since the last mark to sub-timer n (0-7) and marks again.
; Sub-timers are opt-in (vasm -DPERF=1 -DPERFSUBS=1). The boot hangs they
; seemed to cause (2 Oct 2026) were a layout bug elsewhere: BNE.S *+10 over a
; MOVE.L to DREGOUT98(A3), which grows from 8 to 12 bytes once OUTS is more
; than 32 KB from REGS (fixed 3 Oct 2026; build.sh now rejects *+n branches).
; No stack: these run inside the Z80 core's render paths, where A7 is the
; Restas table; pushes there overwrite the Desbor entries below it with
; return addresses (layout-dependent boot hangs in PERF builds, 2 Oct 2026).
PERFSTAMPI:	MACRO			; PerfNow = now (as PerfStamp), no stack.
	MOVEM.L	D0-D1,PerfSv
\@B:	MOVE.L	PerfTick,D1
	MOVE.L	$DFF004,D0
	CMP.L	PerfTick,D1
	BNE.S	\@B
	MOVE.L	D0,PerfSv+8
	LSR.L	#8,D0
	AND.L	#$1FF,D0
	CMP.W	PerfVMax,D0
	BLS.S	\@P
	MOVE.W	D0,PerfVMax
\@P:	MULU.L	#313,D1
	ADD.L	D1,D0
	MULU.L	#227,D0
	MOVE.L	PerfSv+8,D1
	AND.L	#$FF,D1
	ADD.L	D1,D0
	MOVE.L	D0,PerfNow
	MOVEM.L	PerfSv,D0-D1
	ENDM
PERFMARK:	MACRO
	IFD	PERFSUBS
	PERFSTAMPI
	MOVE.L	PerfNow,PerfSubT
	ENDC
	ENDM
PERFSUB:	MACRO
	IFD	PERFSUBS
	PERFSTAMPI
	MOVE.L	D0,PerfSv+12
	MOVE.L	PerfNow,D0
	SUB.L	PerfSubT,D0
	ADD.L	D0,PerfRec+32+(\1*4)
	MOVE.L	PerfNow,PerfSubT
	MOVE.L	PerfSv+12,D0
	ENDC
	ENDM

; (4.4) Hardware-test log, PERF builds: when the sprite pass of this MSX
; frame ended, as the Amiga frame (PerfTick, low byte) and beam line / 2, by
; MSX frame (DispN); DispTick has the same for the end of the frame. No stack.
SPRLOG:	MACRO
	IFD	PERF
	MOVEM.L	D0-D1/A0,PerfSv
	MOVE.L	DispN,D1
	AND.W	#4095,D1
	LEA	SprTick,A0
	MOVE.B	PerfTick+3,(A0,D1.W)
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	LSR.W	#1,D0
	LEA	SprLine,A0
	MOVE.B	D0,(A0,D1.W)
	MOVEM.L	PerfSv,D0-D1/A0
	ENDC
	ENDM

; Table split (SCREEN 4, see PRINT4S): the first change of R#2, R#3, R#10 or
; R#4 during the display. \1 = the register's byte in REGS, D2.B = the new
; value. Saves the tables in use until then (the playfield) and asks the
; copper (AcCoRutGBY4) to switch to SCREENB from the next line.
TSPLITCHK:	MACRO
	CMP.B	\1(A3),D2
	BEQ	\@n
	TST.W	TSplit
	BNE	\@n
	MOVE.W	CurLine(A3),D1
	BEQ	\@n
	CMP.W	#191,D1
	BCC	\@n
	ADDQ.W	#1,D1
	MOVE.W	MSplitL,TsMsNx		; (4.0) Right after a mode split (the
	ADDQ.W	#1,TsMsNx		; game's writes straddled a line): the
	CMP.W	TsMsNx,D1		; same line, or the line between showed
	BNE.S	\@t			; the tile screen with the HUD's tables
	MOVE.W	MSplitL,D1		; (Space Manbow: a garbage line).
\@t:	MOVE.W	D1,TSplit
	SEGEND				; (The playfield may be below it.)
	OR.B	#$01,(TabRasCMDS.L,D1.W)
	IFND	TURBOR			; (turbo R: AGA too, AcCoRutGBY5 reads them
	TST.B	RtgOn			; for a SCREEN 5 band; F-Nano 2's R#4 at
	BEQ.S	\@r			; line 31.) (4.5) RTG reads the line's
	ENDC				; R#2/R#23 from TabRasDATA, not stale ones.
	MOVE.B	DVDP2(A3),(TabRasDATA+1.L,D1.W*8)
	IFC	'\1','DVDP2'		; (R#2's own split: D2, the new value;
	MOVE.B	D2,(TabRasDATA+1.L,D1.W*8)	; DVDP2 is written after)
	ENDC
	MOVE.B	VDPLinY(A3),(TabRasDATA+4.L,D1.W*8)
\@r:
	IFD	TRACE
	TRVLOG	$FA,D2
	ENDC
	MOVE.B	DVDP2(A3),TA_DVDP2
	MOVE.B	MidLinY,TA_LinY		; R#23 before the split (MIDSAMPLE).
	MOVE.W	DVDP3(A3),TA_DVDP3
	MOVE.W	DVDP4(A3),TA_DVDP4
	MOVE.L	PVDP2(A3),TA_PVDP2
	MOVE.L	PVDP3(A3),TA_PVDP3
	MOVE.L	PVDP3B(A3),TA_PVDP3B
	MOVE.L	PVDP4(A3),TA_PVDP4
	MOVE.L	PVDP4B(A3),TA_PVDP4B
\@n:
	ENDM

; End the current segment at this line (register or table split): if it is
; the longest so far, keep its MIDSAMPLE values. Registers kept.
SEGEND:	MACRO
	MOVE.L	D1,SegSv
	MOVE.W	CurLine(A3),D1
	SUB.W	SegStart,D1		; Length of the segment it ends.
	CMP.W	SegBest,D1
	BLS.S	\@k
	MOVE.W	D1,SegBest		; Longest so far: keep its samples.
	MOVE.B	TopR8,SegR8
	MOVE.B	MidAdj,SegAdj
	MOVE.B	MidR25,SegR25
	MOVE.B	MidLinY,SegLinY
\@k:	MOVE.W	CurLine(A3),SegStart
	ST	SegSeen
	MOVE.L	SegSv,D1
	ENDM

; Register splits: a change of R#8, R#18 or R#23 during the display (lines
; 16-191; earlier ones are the frame's own setup) ends a segment, and so does
; a table split (TSPLITCHK). The playfield is the longest segment: SEGCLOSE (line
; 192, before the render) puts that segment's MIDSAMPLE values (TopR8, MidAdj,
; MidLinY) in place. Uridium 2: sprites off and R#2 unchanged for its HUD at
; line 167 (playfield above); Bun-Ga-Rua: sprites off above line 79 (playfield
; below); Space Manbow: status bar above a table split at line 30, sprites
; on below it (playfield below); Lilly's Saga: HUD below a table split at
; line ~173 (playfield above). One sample a frame took the wrong region.
; \1 = the register's byte in REGS, D2.B = the new value. Registers kept.
RSPLITCHK:	MACRO
	CMP.B	\1(A3),D2
	BEQ.W	\@n
	BANDPEND
	CMP.W	#16,CurLine(A3)
	BCS.W	\@n
	CMP.W	#192,CurLine(A3)
	BCC.W	\@n
	SEGEND
	IFD	TRACE
	TRVLOG	$F6,D2
	ENDC
\@n:
	ENDM

; Line 192: if the last segment (to line 192) isn't the
; longest, the longest one's samples replace MIDSAMPLE's. Uses D1.W.
SEGCLOSE:	MACRO
	TST.B	SegSeen
	BEQ.S	\@x
	MOVE.W	#192,D1
	SUB.W	SegStart,D1
	CMP.W	SegBest,D1
	BHI.S	\@x
	MOVE.B	SegR8,TopR8
	MOVE.B	SegAdj,MidAdj
	MOVE.B	SegR25,MidR25
	MOVE.B	SegLinY,MidLinY
\@x:
	ENDM

; Sprite mode 2 band snapshot (see IMPSPR2B): colour table (512 bytes) and
; attributes (128) into BandBuf[BandN], when BandOn (set per frame).
; Playfield R#8/R#18/R#23 (and R#25) for the frame: sampled every 16 lines;
; with splits, the longest segment's samples win (SEGEND, SEGCLOSE).
MIDSAMPLE:	MACRO
	MOVE.B	DVDP8(A3),TopR8
	MOVE.B	VDPAdjust(A3),MidAdj
	MOVE.B	V9R25,MidR25		; (5.8.2) YJK: R#18's +4 (Act_Adjust)
	MOVE.B	VDPLinY(A3),MidLinY
\@x:
	ENDM

BANDSHOT:	MACRO
	TST.B	BandOn
	BEQ.W	\@x
	CMP.W	#BANDMAX,BandN
	BCC.W	\@x
	MOVE.L	A7,BCSySP		; (5.2) The tables from the planes first,
	LEA	BCSyStkE,A7		; on a stack of its own: here A7 is the
	JSR	BandColSync		; Z80 core's Restas table (pushes there
	MOVE.L	BCSySP,A7		; overwrite the Desbor entries).
	MOVEM.L	D0/A0-A1,SnapSave
	MOVEQ	#0,D0
	MOVE.W	BandN,D0
	MULU	#640,D0
	LEA	BandBuf,A1
	ADD.L	D0,A1
	MOVEQ	#0,D0
	MOVE.W	DVDP5(A3),D0
	AND.W	#$03FC,D0
	LSL.L	#7,D0
	MOVE.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	LEA	-512(A0),A0
	ADD.L	D0,A0
	MOVE.W	#(640/4)-1,D0
\@c:	MOVE.L	(A0)+,(A1)+
	DBF	D0,\@c
	MOVE.W	BandN,D0
	LEA	BandLine,A1		; First line of the band (a 16-line
	MOVE.W	REGS+CurLine,(A1,D0.W*2) ; step or a split: BANDPEND).
	SF	BandSplitP
	MOVE.W	BandN,D0		; R#23 of the band: sprites move with
	LEA	BandLinY,A1		; the vertical scroll in effect on
	MOVE.B	VDPLinY(A3),(A1,D0.W)	; each line (Space Manbow: C0h over its
	LEA	BandR8,A1		; status bar, 24h below), and R#8: SPD
	MOVE.B	DVDP8(A3),(A1,D0.W)	; (sprites off) over that status bar.
	LEA	BandPat,A1		; (5.2) And R#6, the patterns (F-1 Spirit
	MOVE.L	PVDP6(A3),(A1,D0.W*4)	; 3D: the car's table, then the dashboard's).
	BTST	#1,DVDP8(A3)		; (4.0) A band with sprites on: the
	BNE.S	\@so			; overlay is drawn whatever the longest
	ST	BandSprOn		; segment's R#8 says (SPRMODE5/6).
\@so:
	ADDQ.W	#1,BandN
	MOVEM.L	SnapSave,D0/A0-A1
\@x:
	ENDM

; A sprite-relevant register changed during the display (R#5/R#6 sprite
; tables, R#8 SPD, R#23 scroll): start a new band at the next line, so the
; band holds that line's state (Zanac EX: sprites vanished just below its
; status bar, whose sprites-off band ran on into the playfield). No registers.
BANDPEND:	MACRO
	TST.B	BandOn
	BEQ.S	\@x
	CMP.W	#192,CurLine(A3)
	BCC.S	\@x
	ST	BandSplitP
\@x:
	ENDM

; (4.3) VMAP Dn: a logical VRAM address in G6/G7 (SCREEN 7/8) to its offset
; in DIRVRAM. DIRVRAM holds VRAM physically: in G6/G7 the V9938 keeps the
; even logical bytes in bank 0 and the odd ones in bank 1, logical A at
; (A >> 1) | (A & 1) << 16; in the other modes logical = physical
; (Docs/screen78_vram_mapping.md). SPRSH is the logical view in G6/G7, for
; the sprite code (SprVB).
VMAP:	MACRO
	AND.L	#$1FFFF,\1
	LSR.L	#1,\1
	BCC.S	\@e
	BSET	#16,\1
\@e:
	ENDM

; Scanline handlers: D1's high word must stay as the core left it (zero):
; it indexes with D1.L. Long arithmetic here goes in the saved D0 (a
; SCREEN 5 table above 64 KB in D1 sent Barbarian's Z80 into a NOP sled).
; The snapshot is sprite mode 1 only: IMPSPR2 doesn't read it.
SNAPSPR:	MACRO
	MOVE.B	DVDP0(A3),D1
	AND.B	#$0C,D1
	BNE.S	\@Fin
	MOVEM.L	D0/A0-A1,SnapSave
	LEA	DIRVRAM-512,A0
	ADD.L	PVDP5(A3),A0
	LEA	\1,A1
	MOVE.W	#((512+128)/4)-1,D0
\@Buc:	MOVE.L	(A0)+,(A1)+
	DBF	D0,\@Buc
	MOVE.L	PVDP6(A3),\3
	ST	\2
	MOVEM.L	SnapSave,D0/A0-A1
\@Fin:
	ENDM

; Screen mode change (VDP0/VDP1, D1.W = new mode). During the display it is
; a mode split (MSplitL = first line in the new mode); while splits keep
; coming (MSplitSeen), SCREEN 4 <-> SCREEN 5 flips keep the SCREEN 4 screen
; and caches (no full redraw) unless VDP commands drew in SCREEN 5.
MODESW:	MACRO
	MOVE.W	D1,MsNewW
	MOVE.B	ScrModo(A3),MsOld
	MOVE.B	D1,ScrModo(A3)
	MOVE.L	#DIRVRAM,SprVB		; (4.3) The sprite tables: VRAM (ModoGfx7/8: SPRSH).
	SF	V9Scr5			; (4.0) Set again by ModoGfx5.
	SF	V9Fm32			; (4.1.2) And its 32-bit fetch state: the
	SF	V9Fm32Ok		; copper events test V9Fm32 in any mode.
	MOVE.W	CurLine(A3),D1
	BEQ	\@ns
	CMP.W	#191,D1
	BCC	\@ns
	TST.W	MSplitL
	IFD	TURBOR
	BNE	\@s2			; (turbo R) A second one: \@s2.
	ELSE
	BNE	\@ns
	ENDC
	ADDQ.W	#1,D1
	MOVE.W	D1,MSplitL
	OR.B	#$01,(TabRasCMDS.L,D1.W)
	TST.B	RtgOn			; (4.5) The line's R#2/R#23 for RTG.
	BEQ.S	\@r
	MOVE.B	DVDP2(A3),(TabRasDATA+1.L,D1.W*8)
	MOVE.B	VDPLinY(A3),(TabRasDATA+4.L,D1.W*8)
	MOVE.B	MsNewW+1,RtgMsBot	; (4.6) The mode below the split.
\@r:
	MOVE.B	MsOld,MSplitTop
	MOVE.B	DVDP2(A3),MS_DVDP2
	MOVE.B	VDPLinY(A3),MS_LinY
	MOVE.B	MsOld,D1		; (4.0) SCREEN 5 <-> 8: a bitmap pair, the
	AND.B	#$0B,D1			; top page keeps its own planes (BMSPrep,
	CMP.B	#3,D1			; Docs/bitmap_mode_split.md).
	BNE.S	\@np
	MOVE.B	MsOld,D1
	EOR.B	#4,D1
	CMP.B	MsNewW+1,D1
	BNE.S	\@np
	CMP.W	#$01FC,MCAGA		; AGA only: BMSPrep bails on ECS (review R2).
	BNE.S	\@np
	ST	BMSPair
	BRA.S	\@pd
\@np:	SF	BMSPair
\@pd:	MOVE.B	#3,MSplitSeen
	IFD	TURBOR
	BRA.S	\@ns
\@s2:	ADDQ.W	#1,D1			; (turbo R) Another change in the split's
	CMP.W	MSplitL,D1		; own line: the VDP shows the line in the
	BNE.S	\@s2b			; mode set by then, so it is the mode
	MOVE.B	MsNewW+1,RtgMsBot	; below (PapaZeroR: SCREEN 3 to SCREEN 5
	BRA.S	\@ns			; via SCREEN 1, R#1 then R#0, one line).
\@s2b:	TST.W	MSplitL2		; The frame's second mode split
	BNE.S	\@ns			; (F-Nano 2's race: SCREEN 4, 5, then 3;
	CMP.W	MSplitL,D1		; MCBSet): its line, the mode above it,
	BLS.S	\@ns			; and the line's R#2/R#23 for the pointer
					; event there (AGA and RTG).
	MOVE.W	D1,MSplitL2
	MOVE.B	MsOld,MS2Top
	MOVE.B	DVDP1(A3),MS2R1		; (R#1 above it, if R#0 switched)
	OR.B	#$01,(TabRasCMDS.L,D1.W)
	MOVE.B	DVDP2(A3),(TabRasDATA+1.L,D1.W*8)
	MOVE.B	VDPLinY(A3),(TabRasDATA+4.L,D1.W*8)
	MOVE.B	#3,MSplitSeen
	ENDC
\@ns:
	TST.B	MSplitSeen
	BEQ.S	\@full
	MOVE.B	MsNewW+1,D1
	CMP.B	#3,D1			; 4 -> 5: SCREEN 5 isn't rendered.
	BNE.S	\@n5
	CMP.B	#2,MsOld
	BEQ.S	\@keep
	BRA.S	\@full
\@n5:	CMP.B	#2,D1			; 5 -> 4: keep unless commands drew.
	BNE.S	\@full
	CMP.B	#3,MsOld
	BNE.S	\@full
	TST.B	M5Tracked		; Only if SCREEN 5 marked the SCREEN 4
	BEQ.S	\@full			; cache all along (OUT98AT).
	TST.B	CmdAny			; (4.0: any VDP command, as Pl5Dirty was)
	BEQ.S	\@keep
	BRA.S	\@full
\@keep:
	BRA.S	\@end
\@full:	ST	ACTODO(A3)
	ST	ACTODOB(A3)
\@end:
	MOVE.W	MsNewW,D1
	ENDM

BankNum:	MACRO
	MOVEQ	#0,D1
	MOVE.B	(A4),D1
	CMP.W	\2,D1
	BCS.S	\@B
	AND.W	\1(A3),D1
\@B:
	ENDM

; --------------------------------
	SECTION	MSX2,CODE
	IFD	R8SITE			; (turbo R) The cost sites' columns, in
	SECTION	R8OZ,DATA		; site order: Otra's Z80 costs (the
R8OZTab:				; R800's: r800cost.i), the other sites'
	SECTION	R8HZ,DATA		; Z80 and R800 costs.
R8HZTab:
	SECTION	R8HR,DATA
R8HRTab:
	SECTION	MSX2,CODE
	ENDC
CodeLo:
; --------------------------------

	IFEQ	Usuario
	IFNE	Key_ON
	LEA	REGS,A3
	BRA.S	VAMOS
	LEA	DEBUG,A0
	MOVEM.L	(A0),D0-D7/A0-A7
	MOVE.B	(A5)+,D2
	JMP	([A3,D2.W*8])
	ENDC
	ENDC
VAMOS:
	JMP	ANEM
	IFD	TURBOR			; (5.1) the turbo R build ships as "AmiMSX Turbo R"
	DC.B	"$VER:AmiMSX Turbo R Emulator v6.3 ("
	ELSE
	DC.B	"$VER:AmiMSX Emulator v6.3 ("
	ENDC
	INCLUDE	"buildid.i"		; (4.0) build date and commit (build.sh)
	DC.B	")",0,0
	DC.B	" By Juan Antonio G�mez.",0,0



; -----------------------------------------------------------------
; =================================================================
; *****************************************************************
; ***								***
; ***            Rutinas Inicializadoras de Tablas		***
; ***								***
; *****************************************************************
; =================================================================
; -----------------------------------------------------------------


; -------------------------------=> Inicializa Sistema (Precalcula Tablas)
	CNOP	0,8
InitSistema:
	JSR	CreaCoorSprits
	JSR	CREATABSC5
	JSR	CREATABCORX
	JSR	CREATABB4P

	BSR	CreaCoppLine		; *Z0*

	BSR	ArreglaScr8Pal

	BSR	CreaTabPun8	; Crea Tabla conversion PUN8 => BPL8

	RTS
; -------------------------------<=

; -------------------------------=> Inicializa datos en CopperLine.
CoppLineSize=$10
; (4.0) Bitmap-pair mode split (Docs/bitmap_mode_split.md): the page
; shown above the split, converted on its own into SCREENP: 8 planes
; (4 for SCREEN 5) of 256 lines of 32 bytes.
BMSPAGE=8192
	CNOP	0,8
CreaCoppLine:
	MOVE.L	#$2AC1FFFE,D1		; Wait Y and X lines.
	LEA	CopperLine0,A0
	LEA	CopperLine1,A1
	MOVE.L	#CopperRet,D3
	MOVE.W	#(212)-1,D0
CrCoLiBuc:
	MOVE.L	D1,(A0)+		; $00 - Wait
	MOVE.L	D1,(A1)+		; $00 - Wait

	MOVE.W	#$0084,(A0)+		; $04 - DirCoppJump
	MOVE.W	#$0084,(A1)+		; $04 - DirCoppJump
	SWAP	D3
	MOVE.W	D3,(A0)+
	MOVE.W	D3,(A1)+
	MOVE.W	#$0086,(A0)+
	MOVE.W	#$0086,(A1)+
	SWAP	D3
	MOVE.W	D3,(A0)+
	MOVE.W	D3,(A1)+

	MOVE.L	#$009C0000,(A0)+	; $0C - ExeCoppJump
	MOVE.L	#$009C0000,(A1)+	; $0C - ExeCoppJump

	ADD.L	#$01000000,D1
	DBF	D0,CrCoLiBuc
	RTS

;	Ejemplo:

;	DC.W	$xxC1,$FFFE	$00 Wait
;	DC.W	$84,x,$86,x	$04 DirCoppJump
;	DC.W	$xxxx,$0000	$0C ExeCoppJump

; -------------------------------<=


; -------------------------------=> Arregla Paleta Screen 8 para Sprites.
	CNOP	0,8
ArreglaScr8Pal:

	LEA	PasScr8Out,A0
	LEA	PasScr8In,A1
	MOVEQ	#0,D1
	MOVE.W	#(256)-1,D0
ArrScr8PalBuc2:
	MOVE.B	D1,(A0)+
	MOVE.B	D1,(A1)+
	ADDQ.B	#1,D1
	DBF	D0,ArrScr8PalBuc2


	LEA	Scr8PalSwap(PC),A0
	LEA	PasScr8Out,A1
	MOVE.W	#(15)-1,D3
ArrScr8PalBuc1:
	MOVE.W	(A0)+,D0
	MOVE.W	(A0)+,D1
	MOVE.B	(A1,D0.W),D2
	MOVE.B	(A1,D1.W),(A1,D0.W)
	MOVE.B	D2,(A1,D1.W)
	DBF	D3,ArrScr8PalBuc1


	LEA	Scr8Pal,A0
	LEA	PasScr8Out,A1
	LEA	PaletaG7,A2
	MOVE.W	#(256)-1,D0
	MOVEQ	#0,D1
ArrScr8PalBuc:
	MOVE.B	(A1)+,D1
	LEA	(A0,D1.W*4),A3
	LSR.W	#5,D1
	LSL.W	#2,D1
	ADD.W	D1,A3
	MOVE.W	(A2)+,2(A3)
	DBF	D0,ArrScr8PalBuc


	LEA	Scr8PalSwap(PC),A0
	LEA	ILBM8+$30,A1
	MOVE.W	#(15)-1,D3
ArrScr8PalBuc3:
	MOVE.W	(A0)+,D0
	MULU	#3,D0
	MOVE.W	(A0)+,D1
	MULU	#3,D1
	MOVE.L	(A1,D0.W),D2
	MOVE.W	(A1,D1.W),(A1,D0.W)
	MOVE.B	2(A1,D1.W),2(A1,D0.W)
	LSR.W	#8,D2
	MOVE.B	D2,2(A1,D1.W)
	SWAP	D2
	MOVE.W	D2,(A1,D1.W)
	DBF	D3,ArrScr8PalBuc3

	LEA	Scr8Pal,A0		; (4.0) The same palette in COPPER8P (the
	LEA	Scr8PalP,A1		; SCREEN 5 over SCREEN 8 pair split).
	MOVE.W	#(8*33)-1,D0
ArrScr8PalP:
	MOVE.L	(A0)+,(A1)+
	DBF	D0,ArrScr8PalP

	RTS

	CNOP	0,8
Scr8PalSwap:
	DC.W	$21,$01,$22,$0C,$23,$0D,$24,$60,$25,$61,$26,$6C,$27,$6D
	DC.W	$28,$9D,$29,$03,$2A,$1C,$2B,$1F,$2C,$E0,$2D,$E3,$2E,$FC,$2F,$FF
; -------------------------------<=


; -------------------------------=> Crea Tabla conversion PUN8 => BPL8
	CNOP	0,4
CreaTabPun8:
	LEA	TablaPun8Bpl,A0
	MOVEQ	#0,D1
	MOVE.W	#(256*8),D5
	MOVE.W	#(256)-1,D0
CrTaPu8Buc:
	MOVE.W	D1,D2
	MOVEQ	#0,D3
	MOVEQ	#0,D4

	MOVE.B	(PasScr8Out,D2.W),D2
; -=-=-
	LSL.B	#1,D2
	ROXL.L	#8,D4
	LSL.B	#1,D2
	ROXL.L	#8,D4
	LSL.B	#1,D2
	ROXL.L	#8,D4
	LSL.B	#1,D2
	ROXL.L	#8,D4	; 8
; -=-=-
	LSL.B	#1,D2
	ROXL.L	#8,D3
	LSL.B	#1,D2
	ROXL.L	#8,D3
	LSL.B	#1,D2
	ROXL.L	#8,D3
	LSL.B	#1,D2
	ROXL.L	#8,D3	; 8
; -=-=-
	MOVE.L	D3,(A0)+
	MOVE.L	D4,(A0)+
	LEA	-8(A0,D5.W),A1
	REPT	7
	LSR.L	#1,D3
	LSR.L	#1,D4
	MOVE.L	D3,(A1)
	MOVE.L	D4,4(A1)
	ADD.W	D5,A1
	ENDR

	ADDQ.B	#1,D1
	DBF	D0,CrTaPu8Buc
	RTS

	CNOP	0,8
TablaPun8Bpl:	DS.B	$100*8*8
; -------------------------------<=

; -------------------------------=> CALLcc MACRO
CALLEQ:	MACRO
	BNE.S	\@Salto
	BSR	\1
\@Salto:
	ENDM

CALLNE:	MACRO
	BEQ.S	\@Salto
	BSR	\1
\@Salto:
	ENDM

CALLCS:	MACRO
	BCC.S	\@Salto
	BSR	\1
\@Salto:
	ENDM

; (4.0) PLROWOFF Dn: Dn.L = VRAM line (0-1023) -> the byte offset of its
; first copy in a SCREEN 5 plane, by PlMode (AmiMSX_V9958_v4.asm): 0: 32-byte
; rows; 1: 64; 2: 128-byte page-pair rows ((page>>1)*256 + line, +32 for an
; odd page). No stack and no other register: it runs in the VDP command
; engine and the plane conversions, where A7 is the Z80 core's Restas table.
PLROWOFF:	MACRO
	CMP.B	#1,PlMode
	BEQ.S	\@w
	BCS.S	\@n
	BCLR	#8,\1
	BEQ.S	\@e
	BCLR	#9,\1
	BEQ.S	\@o0
	BSET	#8,\1
\@o0:	LSL.L	#7,\1
	ADD.W	#32,\1
	BRA.S	\@x
\@e:	BCLR	#9,\1
	BEQ.S	\@e0
	BSET	#8,\1
\@e0:	LSL.L	#7,\1
	BRA.S	\@x
\@w:	LSL.L	#6,\1
	BRA.S	\@x
\@n:	LSL.L	#5,\1
\@x:
	ENDM

CALLCC:	MACRO
	BCS.S	\@Salto
	BSR	\1
\@Salto:
	ENDM

; (4.0) Virtual disks: drive A uses DIRVD0, drive B DIRVD1 (D7 bit 0 = the
; drive, as the disk BIOS calls get it in register A).
; (4.0) MSX2+ machine setting off for now (A5 = DirPrefs): see CLAMPM uses.
CLAMPM:	MACRO
	IFND	MSX2PLUS		; (4.0) MSX2+ off until the V9958 is
	CMP.B	#2,$10(A5)		; emulated (R#25-27, YJK): MSX2+ runs
	BCS.S	\@NoP			; as MSX2. Build with -DMSX2PLUS=1 to
	MOVE.B	#1,$10(A5)		; get it back.
\@NoP:
	ENDC
	ENDM

; (4.0) Flash: mark the 64 KB sector of bank \1 (Dn) as changed (FlSect,
; FlDirty; saved by the menu, AmiMSX_Saves_v4.asm). Uses D3.
FLMARK:	MACRO
	MOVE.L	\1,D3
	LSR.L	#3,D3
	BFSET	FlSect{D3:1}
	ST	FlDirty
	ENDM

VDPTR:	MACRO			; \1 = the drive's image (An)
	MOVE.L	DIRVD0,\1
	BTST	#0,D7
	BEQ.S	\@A
	MOVE.L	DIRVD1,\1
\@A:
	ENDM
VDTST:	MACRO			; Z = no image in the drive
	BTST	#0,D7
	BNE.S	\@B
	TST.L	DIRVD0
	BRA.S	\@E
\@B:	TST.L	DIRVD1
\@E:
	ENDM
; (6.2) DSKIO's sectors against the image's end: \1 = the image (An), D2 = the
; first sector (.L), D3 = sectors - 1 (.W). D3 = the ones inside it - 1,
; DskShort = the ones past it; N if there are none inside. The bytes of an
; image: DskBSize for drive B's, BUCFILE - 1024 for drive A's (Left Amiga swaps
; DIRVD0/1, so by address). D0, D1. No stack: A7 is the core's here.
DSKLIM:	MACRO
	MOVE.L	DskBSize,D0
	CMPA.L	DIRFILEB,\1
	BEQ.S	\@B
	MOVE.L	BUCFILE,D0
	SUB.L	#1024,D0
\@B:	LSR.L	#8,D0
	LSR.L	#1,D0			; sectors in the image
	SUB.L	D2,D0
	BPL.S	\@P
	MOVEQ	#0,D0
\@P:	MOVE.W	D3,D1			; asked for - 1 - inside
	SUB.W	D0,D1
	ADDQ.W	#1,D1
	BGT.S	\@S
	MOVEQ	#0,D1
	MOVE.W	D3,D0			; (all of them)
	ADDQ.W	#1,D0
\@S:	MOVE.W	D1,DskShort
	MOVE.W	D0,D3
	SUBQ.W	#1,D3
	ENDM
; (5.6) FDCHOOK (end of OUTA8): FdcA8 (AmiMSX_Fdc_v5.asm) swaps the WD2793
; read hooks in INSTR while the controller is on and slot 2 shows in page 1,
; and puts the plain handlers back otherwise. Keeps D0-D2/A4 (the callers
; use D1).
FDCHOOK:	MACRO
	TST.B	FdcOn
	BNE.S	\@a
	TST.B	FdcHook			; off: put back hooks still in place
	BEQ.S	FdcA8R
\@a:	JMP	FdcA8
FdcA8R:
	ENDM

; -------------------------------<=














	CNOP	0,8
ANEM:
; ------------------------------------> Test hook: "AmiMSX <cartridge>" from
;	the CLI inserts it in Slot 1 and powers on (no splash, no requester);
;	"AmiMSX <image>.dsk" loads it into drive A instead. An optional second
;	argument names a key script (KeyScr: scripted keyboard input).
	IFND	NO_LUPA
	JSR	LupaArgs		; The game argument and its words, the old
	ELSE				; forms kept (AmiMSX_Lupa_v4.asm).
	MOVEM.L	D0/A0,-(SP)
	SUB.L	A1,A1
	MOVE.L	4.W,A6
	JSR	-294(A6)		; FindTask(0)
	MOVE.L	D0,A1
	MOVEM.L	(SP)+,D0/A0
	TST.L	$AC(A1)			; pr_CLI = 0: started from Workbench.
	BEQ	NoAutoCart
	LEA	FILENOM,A1
AutoCartSp:
	SUBQ.L	#1,D0
	BMI.S	AutoCartFin
	MOVE.B	(A0)+,D1
	CMP.B	#' ',D1
	BEQ.S	AutoCartSp
	MOVEQ	#' ',D2			; Name ends at a space...
	CMP.B	#'"',D1
	BNE.S	AutoCartCon
	MOVEQ	#'"',D2			; ...or at the closing quote.
AutoCartBuc:
	SUBQ.L	#1,D0
	BMI.S	AutoCartFin
	MOVE.B	(A0)+,D1
AutoCartCon:
	CMP.B	D2,D1
	BEQ.S	AutoCartFin
	CMP.B	#' ',D1			; Newline or control char.
	BCS.S	AutoCartFin
	MOVE.B	D1,(A1)+
	BRA.S	AutoCartBuc
AutoCartFin:
	CLR.B	(A1)
	MOVE.L	A1,-(SP)		; Optional second argument: a key script
	LEA	KEYNOM,A1		; (test input, see KeyScrRun).
AutoKeySp:
	SUBQ.L	#1,D0
	BMI.S	AutoKeyFin
	MOVE.B	(A0)+,D1
	CMP.B	#' ',D1
	BEQ.S	AutoKeySp
	MOVEQ	#' ',D2
	CMP.B	#'"',D1
	BNE.S	AutoKeyCon
	MOVEQ	#'"',D2
AutoKeyBuc:
	SUBQ.L	#1,D0
	BMI.S	AutoKeyFin
	MOVE.B	(A0)+,D1
AutoKeyCon:
	CMP.B	D2,D1
	BEQ.S	AutoKeyFin
	CMP.B	#' ',D1
	BCS.S	AutoKeyFin
	MOVE.B	D1,(A1)+
	BRA.S	AutoKeyBuc
AutoKeyFin:
	CLR.B	(A1)
	LEA	DISKBNOM,A1		; (4.0) A third argument: B=<image>.
AutoDkbSp:
	SUBQ.L	#1,D0
	BMI.S	AutoDkbFin
	MOVE.B	(A0)+,D1
	CMP.B	#' ',D1
	BEQ.S	AutoDkbSp
	MOVEQ	#' ',D2
	CMP.B	#'"',D1
	BNE.S	AutoDkbCon
	MOVEQ	#'"',D2
AutoDkbBuc:
	SUBQ.L	#1,D0
	BMI.S	AutoDkbFin
	MOVE.B	(A0)+,D1
AutoDkbCon:
	CMP.B	D2,D1
	BEQ.S	AutoDkbFin
	CMP.B	#' ',D1
	BCS.S	AutoDkbFin
	MOVE.B	D1,(A1)+
	BRA.S	AutoDkbBuc
AutoDkbFin:
	CLR.B	(A1)
	CMP.W	#"B=",KEYNOM		; 'B=' as the second argument (no key
	BNE.S	AutoDkbK		; script): it names drive B.
	LEA	KEYNOM+2,A0
	LEA	DISKBNOM,A1
AutoDkbCp:
	MOVE.B	(A0)+,(A1)+
	BNE.S	AutoDkbCp
	CLR.B	KEYNOM
	BRA.S	AutoDkbX
AutoDkbK:
	CMP.W	#"B=",DISKBNOM		; (strip the 'B=')
	BNE.S	AutoDkbX
	LEA	DISKBNOM+2,A0
	LEA	DISKBNOM,A1
AutoDkbC2:
	MOVE.B	(A0)+,(A1)+
	BNE.S	AutoDkbC2
AutoDkbX:
	CMP.W	#"R2",DISKBNOM		; (4.5) 'R2=<cartridge>' as the third
	BNE.S	AutoR2X			; argument: after the first run (key script
	CMP.B	#"=",DISKBNOM+2		; HELP), this cartridge goes in Slot 1
	BNE.S	AutoR2X			; and powers on with the same script (test
	LEA	DISKBNOM+3,A0		; of a second run, Rom2Next).
	LEA	ROM2NOM,A1
AutoR2C:
	MOVE.B	(A0)+,(A1)+
	BNE.S	AutoR2C
	CLR.B	DISKBNOM
AutoR2X:
	CMP.W	#"S2",DISKBNOM		; (4.5) 'S2=<cartridge>' as the third
	BNE.S	AutoS2X			; argument: after the Slot 1 cartridge,
	CMP.B	#"=",DISKBNOM+2		; this one goes in Slot 2, with the Disk
	BNE.S	AutoS2X			; ROM set to None (test of a two-cartridge
	LEA	DISKBNOM+3,A0		; set-up: the R-Type FM loader in Slot 1,
	LEA	ROMS2NOM,A1		; R-Type in Slot 2; AutoSlot2).
AutoS2C:
	MOVE.B	(A0)+,(A1)+
	BNE.S	AutoS2C
	CLR.B	DISKBNOM
AutoS2X:
	LEA	DISKBNOM,A0		; (4.0) 'P=<prefs file>' as the second or
	CMP.W	#"P=",(A0)		; third argument: load (and save) that
	BEQ.S	AutoPrfC		; file, as the icons' PREFS ToolType.
	LEA	KEYNOM,A0
	CMP.W	#"P=",(A0)
	BNE.S	AutoPrfX
AutoPrfC:
	CLR.B	(A0)+			; (the argument is used up)
	ADDQ.L	#1,A0
	LEA	NomPrefs,A1
	MOVE.W	#NOMPREFSLEN-2,D1
AutoPrfB:
	MOVE.B	(A0)+,(A1)+
	DBEQ	D1,AutoPrfB
	CLR.B	(A1)
AutoPrfX:
	MOVE.L	(SP)+,A1
	TST.B	FILENOM
	SNE	AutoCart
	BEQ.S	NoAutoCart
	MOVE.L	A1,D1			; "*.dsk": a disk image for drive A.
	SUB.L	#FILENOM,D1
	CMP.W	#5,D1
	BCS.S	NoAutoCart
	CMP.B	#'.',-4(A1)
	BNE.S	NoAutoCart
	MOVE.B	-3(A1),D1
	OR.B	#$20,D1
	CMP.B	#'d',D1
	BNE.S	NoAutoCart
	MOVE.B	-2(A1),D1
	OR.B	#$20,D1
	CMP.B	#'s',D1
	BNE.S	NoAutoCart
	MOVE.B	-1(A1),D1
	OR.B	#$20,D1
	CMP.B	#'k',D1
	BNE.S	NoAutoCart
	SF	AutoCart
	ST	AutoDisk
	ENDC
NoAutoCart:
; ------------------------------------<

; ------------------------------------> Arregla Tabla de Instrucciones Z-80A.
	LEA	INSTR,A0
	MOVE.W	#256-1,D0
INSTBUC:
	MOVE.L	(A0,D0.W*4),(A0,D0.W*8)
	MOVE.L	(A0,D0.W*4),4(A0,D0.W*8)
	DBF	D0,INSTBUC
; ------------------------------------<

; ------------------------------------> Pone A $FF p�gina ROM.
	LEA	NOMEM,A0
	MOVEQ	#-1,D1
	MOVE.W	#((16*1024)/8)-1,D0
SetFFBuc:
	MOVE.L	D1,(A0)+
	MOVE.L	D1,(A0)+
	DBF	D0,SetFFBuc
; ------------------------------------<


	BSR	InitSistema


; ------------------------------------> Pone bufer completo para Sprites.
	MOVE.L	#NOSPRIT,D0
	MOVE.L	#NOSPRIT2,D1
	MOVE.L	#NOSPRIT8,D2
	MOVE.L	#NOSPRIT28,D3
	SWAP	D0
	SWAP	D1
	CMP.W	D0,D1
	BEQ.S	SPRBUFBIEN
	EXG.L	D1,D0
	EXG.L	D3,D2
SPRBUFBIEN:
	SWAP	D1
	MOVE.L	D1,DirCaset
	MOVE.L	D1,LoadCaset
	MOVE.L	D1,SaveCaset
	SWAP	D0
	MOVE.L	D0,A0
	MOVE.W	#(INIPANT-22)*$100,(A0)+
	MOVE.W	#(INIPANT-21)*$100,(A0)
	MOVE.L	D0,GFXSPR
	MOVE.L	D2,GFXSPR8
	ADD.L	#(24*4),GFXSPR
	MOVE.L	D0,DIRSPRITES+04
	MOVE.L	D0,DIRSPRITES+16
	MOVE.L	D0,DIRSPRITES+28
	MOVE.L	D0,DIRSPRITES+40
	MOVE.L	D0,DIRSPRITES+52
	MOVE.L	D0,DIRSPRITES+64
	MOVE.L	D0,DIRSPRITES+76
	MOVE.L	D0,DIRSPRITES+88
; (4.1.2) Magnified sprites (SPRMAG): a chip bank of their own that does
; not cross a 64 KB boundary (the copper only sets the sprite pointers' low
; words), cut from twice its size. Without it MAG is ignored, as before.
	MOVEM.L	D2-D3/A1,-(SP)
	MOVE.L	#MAGSIZE*2,D0
	MOVE.L	#$10002,D1		; MEMF_CHIP|MEMF_CLEAR
	MOVE.L	4.W,A6
	JSR	-$C6(A6)		; AllocMem
	MOVE.L	D0,MagAlloc
	BEQ.S	MagNone
	MOVE.L	D0,D1
	AND.L	#$FFFF,D1
	ADD.L	#MAGSIZE,D1
	CMP.L	#$10000,D1
	BLS.S	MagFits
	ADD.L	#$FFFF,D0		; The next 64 KB boundary.
	CLR.W	D0
MagFits:
	MOVE.L	D0,MagBank
	MOVE.L	D0,A0
	MOVE.W	#(INIPANT-22)*$100,(A0)+	; The arming sprite, as NOSPRIT's.
	MOVE.W	#(INIPANT-21)*$100,(A0)
MagNone:
	LEA	SCDbl,A0		; SCDbl[b] = b with each bit doubled
	MOVEQ	#0,D0			; (TRANSSPR16M/8M; SCCalc built it lazily).
MagDblB:MOVEQ	#0,D1
	MOVEQ	#7,D2
MagDblC:LSL.W	#2,D1
	BTST	D2,D0
	BEQ.S	MagDblD
	OR.W	#3,D1
MagDblD:DBF	D2,MagDblC
	MOVE.W	D1,(A0)+
	ADDQ.W	#1,D0
	CMP.W	#256,D0
	BNE.S	MagDblB
	ST	SCDblOK
	MOVE.W	#-1,BUFERSPR2-2		; (4.6) Nothing to clear yet (in BSS).
	MOVE.W	#-1,BUFERSPR2b-2
	MOVEM.L	(SP)+,D2-D3/A1
; ------------------------------------<

; ------------------------------------> Chequea y prepara datos para NO AGA.
	LEA	$DFF000,A6
	MOVE.W	$7C(A6),D1
	MOVE.W	#30-1,D3
BucAGA:
	MOVE.W	$7C(A6),D2
	CMP.B	D2,D1
	BNE.S	NoAGA
	DBF	D3,BucAGA
	ORI.B	#$F0,D1
	CMPI.B	#$F8,D1
;;;;	BRA.s	NoAGA				; *=* TRUCO para ECS ON *=*
	BEQ	SiAGA
NoAGA:
; =--------------------------------=> Base NO AGA.
	MOVE.W	#$01A0,MCAGA
	MOVE.W	#$01A0,MCAGA+4
	MOVE.W	#$01A0,MCAGA+8

;;;;	MOVE.L	#$01FC0000,MCAGA+4		; *=* TRUCO para ECS ON *=*

	CLR.L	DIRSPRITES2
	CLR.L	DIRSPRITES2b
; =--------------------------------=> Copper N
	ADDQ.W	#8,COPPERN+2
	ADDQ.W	#8,COPPERN+6
	MOVE.L	#$01A00000,CNXOR
; =--------------------------------=> Copper 0
	MOVE.W	#$0038,COPPER0+2
	MOVE.W	#$00D0,COPPER0+6
	ADDQ.W	#8,COPPER0+14
	ADDQ.W	#8,COPPER0+18
	LEA	ModSC0+6,A0
	MOVE.W	#(24*2)-1,D0
ModSC0Buc:
	ADDQ.W	#8,(A0)+
	ADDQ	#6,A0
	DBF	D0,ModSC0Buc
	MOVE.L	#$01A00000,C0XOR
; =--------------------------------=> Copper 9
	MOVE.W	#$003C,COPPER9+2
	MOVE.W	#$00D4,COPPER9+6
	ADDQ.W	#8,COPPER9+14
	ADDQ.W	#8,COPPER9+18
	LEA	ModSC9+6,A0
	MOVE.W	#(27*2)-2,D0
ModSC9Buc:
	ADDQ.W	#8,(A0)
	ADDQ.W	#8,4(A0)
	ADD.W	#12,A0
	DBF	D0,ModSC9Buc
	ADDQ.W	#8,4(A0)
	ADDQ.W	#8,4+4(A0)
	MOVE.L	#$01A00000,C9XOR
; =--------------------------------=> Copper 2
	ADDQ.W	#8,C2AGA+2
	ADDQ.W	#8,C2AGA+6
	ADDQ.W	#8,C2BAGA+2
	ADDQ.W	#8,C2BAGA+6
; =--------------------------------=> Copper 5,6,7,8
	MOVE.W	#$0048,AdjustX+2
	MOVE.W	#$00C0,AdjustX+6
	CLR.W	AdjustX+10
	MOVE.L	#$92004C,COPPER6
	MOVE.L	#$9400C4,COPPER6+4
	MOVE.L	#$92004C,COPPER7
	MOVE.L	#$9400C4,COPPER7+4
; =--------------------------------=> Copper 5
;	ADDQ.W	#8,COPPER5+14
;	ADDQ.W	#8,COPPER5+18
	LEA	TabCop5+6,A0
	MOVE.W	#(212+1)-1,D0
ModSC5Buc:
	ADDQ.W	#8,(A0)
	ADDQ.W	#8,4(A0)
	ADD.W	#TabCop5Add,A0
	DBF	D0,ModSC5Buc
; =--------------------------------=> Copper 6
	MOVE.L	#PRINT6ecs,TabScr+($04*8)
; =--------------------------------=> Copper 7
; =--------------------------------=> Copper 8
	MOVE.L	#PRINT8ecs,TabScr+($07*8)
	MOVE.L	#VDP17,M8Chap+2
; =--------------------------------=> VDPs ECS
	MOVE.L	#VDP7ecs,VDPPunt+($07*4)
	MOVE.L	#VDP12mT,M5Cap+2
	MOVE.L	#VDP12mT,M6Cap+2
	MOVE.L	#VDP12mT,M7Cap+2
	MOVE.L	#VDP12mT,M8Cap+2
	MOVE.W	#$4E75,Act_Adjust
; =--------------------------------<=
SiAGA:
; --------------------------------------------------------------------<

; --------------------------------------------
	LEA	DIRPLANOS,A0
	JSR	CREAPLANOS
	LEA	DIRCOLORES,A0
	JSR	CREACOLORES
	LEA	DIRSPRITES,A0
	JSR	CREASPRITES
	LEA	DIRSALTOS,A0
	JSR	CREASALTOS
; --------------------------------------------

; ---------------------------------------

	CLR.W	DIRCONTI
	MOVE.L	#BUCLE,DIRCONTI+2
	MOVE.L	#COPPERN,NEXTCOPP

	IFEQ	MENU
	INCLUDE	"AmiMSX_Menu_v3.1.asm"

	LEA	KeyBase(PC),A6
	ADDQ.L	#8,A4
	MOVE.L	A4,(A6)

	MOVE.L	A0,DIRVD0
	MOVE.B	$61(A5),MVDPROT
	MOVE.B	$6A(A5),SwapJoyD
	MOVE.B	D2,LEEJOY2D
	LSR.L	#8,D2
	MOVE.B	D2,MULTIKEY
	LSR.L	#8,D2
	MOVE.B	D2,SCRFRECD
	MOVE.W	D5,UNIDADA
	MOVE.W	D6,UNIDADB
	MOVE.W	D7,VELOCID
	SWAP	D7

; ---------------------------------------=> PSG Outs On/Off
	MOVE.L	#OUTA1S,OUTS+($A1*4)
	IFND	NO_PACSRAM
	JSR	PacFind			; (5.3) An FM-PAC cartridge (Slot 1 or 2)
	TST.B	PacCart			; has the OPLL: Sound PSG plays as PSG+FM.
	BEQ.S	PacSndX			; (6.3) SCC and SCC+ as SCC+FM, SCC+ and FM.
	CMP.B	#2,D7
	BHI.S	PacSndX
	ADDQ.B	#4,D7
	CMP.B	#4,D7
	BNE.S	PacSndX
	MOVE.B	#3,D7
PacSndX:
	ENDC
	SF	FMXMixOn		; (4.7) Sound mix off until FMXInit.
	SF	FMXOn			; (4.0) Sound chip 3: the PSG, plus
	MOVE.W	#9,FMXMaxV		; MSX-Music by FMX on channel 3; 4: the
	CMP.B	#3,D7			; same with the 4 loudest FM voices only
	BEQ.S	SiFMX0			; ('PSG+FM lite', for A1200 / 68030).
	CMP.B	#4,D7
	BNE.S	NoFMX0
	MOVE.W	#4,FMXMaxV
SiFMX0:	ST	FMXOn
	SF	D7
NoFMX0:
	IFD	SCCMIX
	CMP.B	#5,D7			; (6.3) 5: SCC+FM, both in the Sound mix (6:
	BCS.S	NoFMXSc			; SCC+ and FM, with an FM-PAC cartridge).
	ST	FMXOn			; Without the mix it is SCC or SCC+, and the
	SUBQ.B	#4,D7			; game finds no FM (SccMxI0 below).
NoFMXSc:
	ENDC
	SF	FMXPsg			; (5.4) Sound PSG: the FMX engine runs for
	TST.B	FMXOn			; the Sound mix, without FM (FMXInit
	BNE.S	NoFMXPs			; drops it for Classic). A tone-off
	TST.B	D7			; channel's volume is then heard as a
	BNE.S	NoFMXPs			; level, as on the PSG: digitised sound
	ST	FMXPsg			; (Puzzle Mania XXXL).
NoFMXPs:
	MOVE.B	D7,SFXCHIP
	BNE.S	ESSCC0
	MOVE.L	#OUTA1,OUTS+($A1*4)
ESSCC0:
; ---------------------------------------<=

; ---------------------------------------=> Kanji Outs On/Off
	MOVE.L	#OutXX,Outs+($D8*4)
	MOVE.L	#OutXX,Outs+($D9*4)
	MOVE.L	#InXX,Ins+($D9*4)
	TST.B	DirPrefs+$7B		; �Usar Kanji ROM?
	BEQ.S	NoUsaKanji
	TST.B	KanjiDat		; �Est� ya residente?
	BEQ.S	NoUsaKanji
	MOVE.L	#OutD8,Outs+($D8*4)
	MOVE.L	#OutD9,Outs+($D9*4)
	MOVE.L	#InD9,Ins+($D9*4)
NoUsaKanji:
; ---------------------------------------<=

; ---------------------------------------=> And de Paginaci�n segun RAM
	LSR.W	#8,D7
	MOVE.B	D7,PAGIND
; ---------------------------------------<=

; ---------------------------------------=> Modo Pause On/Off
	MOVE.W	#$0308,TECLADO+($46*2)
	TST.B	D4
	BEQ.S	ESMPAUSA
	MOVE.W	#$030E,TECLADO+($46*2)
ESMPAUSA:
; ---------------------------------------<=

; ---------------------------------------=> Emulaci�n de Shifs como Space
	MOVE.W	#$0006,TECLADO+($60*2)
	TST.B	$62(A5)
	BEQ.S	NOLSPACE
	MOVE.W	#$0008,TECLADO+($60*2)
NOLSPACE:
	MOVE.W	#$0006,TECLADO+($61*2)
	TST.B	$63(A5)
	BEQ.S	NORSPACE
	MOVE.W	#$0008,TECLADO+($61*2)
NORSPACE:
; ---------------------------------------<=

; ---------------------------------------=> Parche para MC68060.
	TST.B	EsUn060
	BPL.S	NoMC060
	MOVE.L	#NOP060,Regs+$800
	MOVE.L	#NOP060,Regs+$804
NoMC060:
; ---------------------------------------<=

; ---------------------------------------=> Modo IN VDP (2)
	LEA	IVDP2,A0
	TST.B	EsUn060			; �Es un 060?
	BPL.S	NoMC060b
	LEA	IVDP2060,A0
NoMC060b:
	MOVE.L	A0,IVDPPUNT+(2*4)	; (5.3) DirPrefs+$6E, the old 'TR bit
					; always ready' option, is ignored: S#2
					; TR is modelled (IVDP2).
; ---------------------------------------<=

; ---------------------------------------=> Modo Sprites Collision ON (IN VDP 0)
	MOVE.L	#IVDP0,IVDPPUNT+(0*4)	; (4.0: DirPrefs+$6C, the old 'collisions
					; always' option, is ignored: IVDP0Spr
					; is no longer installed.)
; ---------------------------------------<=

; ---------------------------------------=> Actualiza Punteros de Memory Mapper
	LEA	PUNTSRAM,A0
	LEA	MEMORYMAPPER,A1
	MOVEQ	#6-1,D0
ACTPAG0:
	MOVE.L	(A0)+,A2
	MOVE.L	(A0)+,D1
ACTPAG1:
	MOVE.L	(A2)+,A3
	ADD.W	#$100,A3
	MOVE.L	A3,(A1)+
	MOVE.L	A3,(A1)+
	REPT	7
	ADD.W	#$4100,A3
	MOVE.L	A3,(A1)+
	MOVE.L	A3,(A1)+
	ENDR
	DBF	D1,ACTPAG1
	DBF	D0,ACTPAG0
; ---------------------------------------<=

; -----------------------------------<= Parche de MSX2 para mostrar Kb RAM y Rat�n
	CMP.B	#"C",DirBaseROM+13	; C-BIOS data file ("data CB1"): its
	BEQ	NoROMPatSub		; SUB-ROM differs, no patches there.
	LEA	ROM33+$1AE,A1		; Parche para Rat�n. (MSX2+)
	CMP.B	#1,DirPrefs+$10
	BNE.S	NoROM_MSX2
	LEA	ROM22+$1AE,A1		; Parche para Rat�n. (MSX2)
; 	--------------------
	LEA	ROM22,A0
	MOVE.W	#$4B00,$1C67(A0)
	MOVE.B	#$6D,$1BA7(A0)
	MOVE.L	#$218C3ECD,$3E6C(A0)
	MOVEQ	#0,D0
	MOVE.B	DirPrefs+$1C,D0
	MOVE.L	(DatosRAM.W,PC,D0.W*4),D0
	MOVE.L	D0,$3E8C(A0)
NoROM_MSX2:
; (4.6) The MSX2+ SUB-ROM's boot logo calls 7A00h of its own slot (a stub it
; copies to F55Eh, run through H.NMI). On the real machine a Kanji driver sits
; there; here that is page 1 of Slot 2, so a cartridge or Disk ROM with code
; at 7A00h ran it at boot (R-Type: black). The stub's jump becomes RET.
	CMP.B	#2,DirPrefs+$10
	BNE.S	NoROM_P2
	CMP.B	#$C3,ROM33+$2CC1
	BNE.S	NoROM_P2
	MOVE.B	#$C9,ROM33+$2CC1
NoROM_P2:
; 	--------------------
	MOVE.W	#$ED16,(A1)+
	MOVE.B	#$C9,(A1)+
NoROMPatSub:
; -----------------------------------<=

; -------------------------------------------
	LEA	DirROM+$E1,A0		; Parche para Caset.
	MOVE.L	#$ED18C9ED,(A0)+
	MOVE.W	#$19C9,(A0)+
	ADDQ	#3,A0	
	MOVE.L	#$ED1AC9ED,(A0)+
	MOVE.W	#$1BC9,(A0)+
; -------------------------------------------

; -------------------------------------------
; (4.0) All three BIOSes (MSX1, MSX2, MSX2+) get the same patch. 'Use
; Japanese ID': Japanese ID bytes and 60 Hz, the machines most games were
; written for (v3.1 kept 50 Hz); otherwise international ID and 50 Hz, a
; European machine.
	LEA	DirROM+$2B,A0		; Parche Japanese ID.
	MOVE.W	#$1000,(A0)		; ($2B bit 7 clear: 60 Hz)
	TST.B	DirPrefs+$7A		; Use Japanese ID.
	BNE.S	SiJapanId
	MOVE.W	#$9111,(A0)	; MSX1
	TST.B	DirPrefs+$10		; �MSX1 ROM?
	BEQ.S	SiJapanID
	MOVE.W	#$9116,(A0)	; MSX2
SiJapanId:
	IFD	R9FIX
; (6.0, R9FIX; -DNO_R9FIX: off) R#9's NT bit (50/60 Hz) is set by the firmware, not from
; 002Bh. This MSX2 set is European: the main BIOS's boot writes R#9 = 02h (PAL,
; 7BD6h), the SUB-ROM's logo table has R#9 = 02h (2B55h) and its INIT table (29F6h,
; copied to RG0SAV-RG23SAV) RG9SAV = 02h. MSX2 only: the MSX2+ set is Japanese
; (INIT table R#9 = 00h) and is left as it is. Japanese ID: NTSC, as a Japanese
; MSX2; else PAL (the bytes as they are), as a European one. Each byte only
; where the code around it is the expected one.
	CMP.B	#"C",DirBaseROM+13	; C-BIOS data file: not these SUB-ROMs.
	BEQ	R9FixX
	MOVEQ	#0,D0
	TST.B	DirPrefs+$7A
	BNE.S	R9FixJ
	MOVEQ	#2,D0
R9FixJ:	CMP.B	#1,DirPrefs+$10		; MSX2 only.
	BNE.S	R9FixX
	CMP.L	#$D3993E89,ROM21+$3BD8	; main BIOS: LD A,02h / OUT (99h),A /
	BNE.S	R9FixL			; LD A,89h / OUT (99h),A
	CMP.W	#$3E02,ROM21+$3BD6
	BEQ.S	R9FixM
	CMP.W	#$3E00,ROM21+$3BD6
	BNE.S	R9FixL
R9FixM:	MOVE.B	D0,ROM21+$3BD7
R9FixL:	CMP.L	#$C9000801,ROM22+$2B4E	; SUB-ROM logo: RET, then the pairs
	BNE.S	R9FixT			; (0,08h)(1,20h)(8,2Ah)(9,..)
	CMP.L	#$20082A09,ROM22+$2B52
	BNE.S	R9FixT
	MOVE.B	D0,ROM22+$2B56
R9FixT:	CMP.L	#$21F62911,ROM22+$336	; SUB-ROM INIT: LD HL,29F6h / LD DE,F3DFh
	BNE.S	R9FixX
	MOVE.B	D0,ROM22+$29F6+9
R9FixX:
	ENDC
; -------------------------------------------


; ---------------------------------------=> �Es Continuar?
 	TST.B	D3
	BEQ	ESCONTINUAR
; ---------------------------------------<=

; ---------------------------------------=> Pone ROM en Slots.
	ST	FMXMixNew		; (4.7) Power ON / Reset: FMXInit picks the
					; sound mix again (not on Continue).
	IFD	FMACC
	JSR	FmaReset		; (Accurate FM) the chip's reset
	ENDC
	CLR.W	DIRCONTI
	MOVE.L	#BUCLE,DIRCONTI+2
	MOVE.L	#COPPERN,NEXTCOPP

	LSR.L	#8,D2		; Actualiza ROMs.
	MOVE.L	#ROM10-$0000,SLOT0+(0*8)
	MOVE.L	#ROM11-$4000,SLOT0+(1*8)
	MOVE.L	#NOMEM-$8000,SLOT0+(2*8)
	MOVE.L	#NOMEM-$0000,SLOT2+(0*8)
	MOVE.W	#$0102,TECLADO
	MOVE.W	#$0701,TECLADO+($29*2)
	TST.B	D2
	BEQ	EsContinuar
	MOVE.L	#ROM20-$0000,SLOT0+(0*8)
	MOVE.L	#ROM21-$4000,SLOT0+(1*8)
	MOVE.L	#NOMEM-$8000,SLOT0+(2*8)
	MOVE.L	#ROM22-$0000,SLOT2+(0*8)
	MOVE.W	#$0701,TECLADO
	MOVE.W	#$0102,TECLADO+($29*2)
	SUBQ.B	#1,D2
	BEQ.S	EsContinuar
	MOVE.L	#ROM30-$0000,SLOT0+(0*8)
	MOVE.L	#ROM31-$4000,SLOT0+(1*8)
	MOVE.L	#ROM32-$8000,SLOT0+(2*8)
	MOVE.L	#ROM33-$0000,SLOT2+(0*8)
	SUBQ.B	#1,D2
	BEQ.S	EsContinuar
	MOVE.L	#ROM20-$0000,SLOT0+(0*8)
	MOVE.L	#ROM21-$4000,SLOT0+(1*8)
	MOVE.L	#NOMEM-$8000,SLOT0+(2*8)
	MOVE.L	#ROM22-$0000,SLOT2+(0*8)
EsContinuar:
	ENDC
; ---------------------------------------<=

; ---------------------------------------=> Pone FM Pak en Slots.
	IFEQ	FM_Pak_ROM
	MOVE.L	#NOMEM-$0000,SLOT1
	MOVE.L	#NOMEM-$4000,SLOT1+8
	MOVE.L	#NOMEM-$8000,SLOT1+16
	MOVE.L	#NOMEM-$C000,SLOT1+24
	CMP.B	#3,SFXCHIP
	BNE.S	NoEsFMPak
	MOVE.L	#FMPak0-$0000,SLOT1
	MOVE.L	#FMPak1-$4000,SLOT1+8
	MOVE.L	#FMPak2-$8000,SLOT1+16
	MOVE.L	#FMPak3-$C000,SLOT1+24
;;	MOVE.L	#"APRL",FMPak1+$18
;;	MOVE.L	#"OPLL",FMPak1+$1C
NoEsFMPak:
	ENDC
	IFNE	FM_Pak_ROM
	SF	FlashOn			; (4.0) flash cartridges: writes off.
	SF	FlState
	IFD	SCCMIX
	TST.B	SFXCHIP			; (SCCMIX) SCC, SCC+: the FMX engine too;
	BEQ.S	SccMxI0			; with the Sound mix on (Mono, Stereo) it
	CMP.B	#3,SFXCHIP		; plays the SCC and the PSG in software
	BCC.S	SccMxI0			; (SccMixFrame), and the PSG's writes are
	JSR	FMXInit			; logged as with FM.
	TST.B	FMXMixOn
	BNE.S	SccMxI1
	SF	FMXOn			; (6.3) Classic: Paula has the SCC, no FM.
	BRA.S	NoEsFMX
SccMxI1:
	MOVE.L	#OUTA1,OUTS+($A1*4)
	BRA.S	NoEsFMX
SccMxI0:
	ENDC
	TST.B	FMXOn			; (4.0) Sound chip FM: the FMX engine reset.
	BNE.S	SiEsFMX
	TST.B	FMXPsg			; (5.4) or Sound PSG through the mix.
	BEQ.S	NoEsFMX
SiEsFMX:JSR	FMXInit
NoEsFMX:
	ENDC
; ---------------------------------------<=

; ---------------------------------------=> Pone Frecuencia de Pantalla.
	CMP.L	#BUCLE,DIRCONTI+2
	BEQ.S	VD9CON1B
	TST.B	SCRFRECD
	BEQ.S	VD9CON1B
	MOVEQ	#0,D1
	LEA	REGS,A3
	MOVE.B	DVDP9(A3),D2
	BTST	#1,D2
	BEQ.S	VD9CON0B
	MOVE.W	#$20,D1
VD9CON0B:MOVE.W	D1,$DFF1DC
	IFD	W60LOG
	ST	W60Bc			; (debug) BEAMCON0 written, for the frame-end log
	MOVE.B	D1,W60BcV
	ENDC
	MOVE.W	D1,FMXBeam		; (4.0) (DATOSINIT resyncs FMX)
VD9CON1B:
; ---------------------------------------<=

; ------------------------------------=> Pone modo de Paginaci�n.

	IFND	NO_PACSRAM
	JSR	PacChk			; (5.3) the FM-PAC in Slot 1 (AmiMSX_Pac_v5.asm)
	ENDC
	MOVE.L	DirCartS1,A0		; Linear 48/64Kb carts: no mapper.
	MiraLin	A0,BucCartS1,D0
	BNE.S	MiraMapperS2

	CMP.L	#($2080*5),BucCartS1	; �Es mayor de 40Kb?
	BCC.S	ConMapperS
MiraMapperS2:
	MOVE.L	DirCartS2,A0
	MiraLin	A0,BucCartS2,D0
	BNE.S	SinMapper

	CMP.L	#($2080*5),BucCartS2	; �Es menor de 40Kb?
	BCS.S	SinMapper

	CMP.B	#2,DIRPREFS+$65		; �Disk ROM = None?
	BEQ.S	ConMapperS
SinMapper:
	IFND	NO_PACSRAM
	TST.B	PacOn			; (5.3) The FM-PAC's registers: the hooked
	BEQ.S	PacNoExp		; writes, charging their cycles (MapExp).
	LEA	MapExp,A0
	BRA.S	ConMapper
PacNoExp:
	ENDC
	LEA	MapNorm(PC),A0
	BRA.S	ConMapper
ConMapperS:				; (6.3) The hooked writes, charging their
	LEA	MapExp,A0		; cycles (up to 6.2 they cost none, so the Z80
					; ran fast with a mapped cartridge).
ConMapper:
	LEA	Instr+4,A1

	MOVE.L	(A0)+,($32*8)(A1)
	MOVE.L	(A0)+,($77*8)(A1)
	MOVE.L	(A0)+,($70*8)(A1)
	MOVE.L	(A0)+,($71*8)(A1)
	MOVE.L	(A0)+,($72*8)(A1)
	MOVE.L	(A0)+,($73*8)(A1)
	MOVE.L	(A0)+,($74*8)(A1)
	MOVE.L	(A0)+,($75*8)(A1)
	MOVE.L	(A0)+,($02*8)(A1)
	MOVE.L	(A0)+,($12*8)(A1)
	MOVE.L	(A0)+,($36*8)(A1)
	IFD	TURBOR
; (turbo R) The write hooks always: they catch FFFFh, the secondary slot
; register of the expanded slots 0 and 3 (ExpFFFF), and charge the cycles.
; (5.0) Only with the turbo R hardware (TRHw): with the firmware loaded,
; MSX, MSX2 and MSX2+ keep the normal build's hooks above.
	JSR	TRMachSet
	TST.B	TRHw
	BEQ	MapExpNo
	LEA	MapExp,A0
	LEA	Instr+4,A1
	MOVE.L	(A0)+,($32*8)(A1)
	MOVE.L	(A0)+,($77*8)(A1)
	MOVE.L	(A0)+,($70*8)(A1)
	MOVE.L	(A0)+,($71*8)(A1)
	MOVE.L	(A0)+,($72*8)(A1)
	MOVE.L	(A0)+,($73*8)(A1)
	MOVE.L	(A0)+,($74*8)(A1)
	MOVE.L	(A0)+,($75*8)(A1)
	MOVE.L	(A0)+,($02*8)(A1)
	MOVE.L	(A0)+,($12*8)(A1)
	MOVE.L	(A0)+,($36*8)(A1)
MapExpNo:
; (5.0) The turbo R machine (TRMach) has its own kanji ROM, the FS-A1GT's
; font (TRKFont, menu TRKLoad): level 1 on D8h/D9h and level 2 on DAh/DBh,
; whatever the Kanji ROM option says (that is the 4.x font, set above for
; MSX2/MSX2+). Without the font file the four ports read FFh. Other
; machines: DAh/DBh back to nothing (after a turbo R run).
	MOVE.L	#OutXX,Outs+($DA*4)
	MOVE.L	#OutXX,Outs+($DB*4)
	MOVE.L	#InXX,Ins+($DB*4)
	TST.B	TRMach
	BEQ.S	TRKNoTR
	MOVE.L	#OutXX,Outs+($D8*4)
	MOVE.L	#OutXX,Outs+($D9*4)
	MOVE.L	#InXX,Ins+($D9*4)
	TST.L	TRKFont
	BEQ.S	TRKNoTR
	MOVE.L	#TROutD8,Outs+($D8*4)
	MOVE.L	#TROutD9,Outs+($D9*4)
	MOVE.L	#TRInD9,Ins+($D9*4)
	MOVE.L	#TROutDA,Outs+($DA*4)
	MOVE.L	#TROutDB,Outs+($DB*4)
	MOVE.L	#TRInDB,Ins+($DB*4)
TRKNoTR:
	ENDC
	IFND	NO_PACSRAM
	MOVE.L	#LDMHL,Instr+4+($22*8)	; (5.3) LD (nn),HL: hooked with the
	TST.B	PacOn			; FM-PAC (a word to 5FFEh, LDMHLd).
	BEQ.S	PacNoHk
	MOVE.L	#LDMHLd,Instr+4+($22*8)
PacNoHk:
	ENDC

; ------------------------------------<=

	IFD	TRACE
	IFND	TRACELITE		; TRACELITE: only the sprite-table event
	BSR	TraceInstala		; ring (TRVLOG), at full speed.
	ENDC
	ENDC

; ---------------------------------------=> Actualiza Relentizador.
	LEA	REGS,A3
	LEA	KeyBase-$538(PC),A0
	JSR	RutRelen
; ---------------------------------------<=


; ---------------------------------------<= Pone Disk ROM en Slots.
	MOVE.L	SLOT2+8,ActDosROM

	CMP.L	#BUCLE,DIRCONTI+2
	BNE	SETDRIVESC

	CMP.B	#2,DIRPREFS+$65			; �Disk ROM?
	BEQ	NoDrives

	TST.B	DIRPREFS+$65			; Tipo de DOS version.
	BNE	SETDOS2

	MOVE.L	#DISK1-$4000,ActDosROM		; DOS

	MOVE.W	#$ED10,DISK1+$1850
	SF	DISK1+$1852

	LEA	DISK1+$10,A0
	MOVE.L	#$ED11C9ED,(A0)+
	MOVE.L	#$12C9ED13,(A0)+
	MOVE.L	#$C9ED14C9,(A0)+
	MOVE.W	#$ED15,(A0)+
	MOVE.B	#$C9,(A0)+

	MOVE.L	#NADA,INSED+($17*4)

	BRA	SETDRIVESC
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
SetDOS2:
	MOVE.L	#DISK2-$4000,ActDosROM		; DOS2
; ---
	MOVE.L	#$ED17C900,DISK2+($4000*0)+$92
	MOVE.L	#$ED17C900,DISK2+($4000*1)+$92
	MOVE.L	#$ED17C900,DISK2+($4000*2)+$92
	MOVE.L	#$ED17C900,DISK2+($4000*3)+$92
; ---
	MOVE.W	#$ED10,DISK2+$08B8
	SF	DISK2+$08BA
; ---
	LEA	DISK2+($4000*0)+$10,A0
	MOVE.L	#$ED11C9ED,(A0)+
	MOVE.L	#$12C9ED13,(A0)+
	MOVE.L	#$C9ED14C9,(A0)+
	MOVE.W	#$ED15,(A0)+
	MOVE.B	#$C9,(A0)+
	LEA	DISK2+($4000*1)+$10,A0
	MOVE.L	#$ED11C9ED,(A0)+
	MOVE.L	#$12C9ED13,(A0)+
	MOVE.L	#$C9ED14C9,(A0)+
	MOVE.W	#$ED15,(A0)+
	MOVE.B	#$C9,(A0)+
	LEA	DISK2+($4000*2)+$10,A0
	MOVE.L	#$ED11C9ED,(A0)+
	MOVE.L	#$12C9ED13,(A0)+
	MOVE.L	#$C9ED14C9,(A0)+
	MOVE.W	#$ED15,(A0)+
	MOVE.B	#$C9,(A0)+
	LEA	DISK2+($4000*3)+$10,A0
	MOVE.L	#$ED11C9ED,(A0)+
	MOVE.L	#$12C9ED13,(A0)+
	MOVE.L	#$C9ED14C9,(A0)+
	MOVE.W	#$ED15,(A0)+
	MOVE.B	#$C9,(A0)+
; ---
	MOVE.L	#DOS2MAP,INSED+($17*4)
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

SETDRIVESC:
	MOVE.L	#NOMEM-$4000,SLOT2+8
	CLR.W	UNIDADES

	CMP.W	#4,UNIDADA
	BEQ	NODRIVEA
	MOVE.L	ActDosROM,SLOT2+8
	CMP.W	#7,UNIDADA
	BEQ	NODRIVEA
	CMP.W	#5,UNIDADA
	BEQ	NODRIVEA
	MOVE.L	$4,A6
	SUB.L	A1,A1
	JSR	-$126(A6)
	LEA	DISKPORT0,A0
	MOVE.L	D0,16(A0)
	MOVEQ	#0,D0		; Unidad de disco.
	MOVE.W	UNIDADA,D0
	MOVEQ	#0,D1
	LEA	DISKIOREQ0,A1
	MOVE.L	#DISKPORT0,14(A1)
	LEA	MFMDISK,A0
	CMP.W	#6,UNIDADA
	BNE.S	NoRADDriveA
	LEA	RADDISK,A0
	MOVEQ	#2,D0		; Unidad de disco.
NoRADDriveA:
	MOVE.L	$4,A6
	JSR	-$1BC(A6)	; Abre device.
	TST.L	D0
	SEQ	UNIDADES
NODRIVEA:
	CMP.W	#4,UNIDADB
	BEQ	NODRIVES
	MOVE.L	ActDosROM,SLOT2+8
	CMP.W	#7,UNIDADB
	BEQ	NODRIVES
	CMP.W	#5,UNIDADB
	BEQ	NODRIVES
	MOVE.L	$4,A6
	SUB.L	A1,A1
	JSR	-$126(A6)
	LEA	DISKPORT1,A0
	MOVE.L	D0,16(A0)
	MOVEQ	#0,D0		; Unidad de disco.
	MOVE.W	UNIDADB,D0
	MOVEQ	#0,D1
	LEA	DISKIOREQ1,A1
	MOVE.L	#DISKPORT1,14(A1)
	LEA	MFMDISK,A0
	CMP.W	#6,UNIDADB
	BNE.S	NoRADDriveB
	LEA	RADDISK,A0
	MOVEQ	#2,D0		; Unidad de disco.
NoRADDriveB:
	MOVE.L	$4,A6
	JSR	-$1BC(A6)	; Abre device.
	TST.L	D0
	SEQ	UNIDADES+1
NODRIVES:
; ---------------------------------------<=

; ---------------------------------------=> Calcula Checksum de ROMs
	JSR	CALCHECK
	MOVE.L	D0,CHECKSUM
; ---------------------------------------<=

; ---------------------------------------=> Clear Caches.
	MOVE.L	$4.W,A6
	JSR	-$27C(A6)	; ClearCacheU
	IFD	STKPROBE
	JSR	StkPrbGo		; (debug) the task's stack bounds
	ENDC
; ---------------------------------------<=

; ---------------------------------------=> Prepara Amiga Hardware para MSX2.
	JSR	RtgPlayOpen		; (4.5) RTG: the play screen, OS still alive.
	LEA	DAMEVBR,A5
	MOVE.L	$4.W,A6
	JSR	-$1E(A6)
	BRA.S	EXCON
	CNOP	0,8
DAMEVBR:
	MOVEC	VBR,A0
	MOVE.L	A0,VBRPun
	NOP
	RTE
	CNOP	0,8
EXCON:
	IFEQ	TOTAL

	JSR	CONGELA
	IFD	AHI			; (AHI) The mode, OS alive (FMX at 48 kHz if it
	JSR	AhiRunOpen		; opens), then the play's Forbid: this SP is
	TST.B	AhiOn			; PILA, the yield's stack (MSX keeps it).
	BEQ.S	ExcAhi0
	JSR	StYieldInit
	ST	AhiFbd
ExcAhi0:
	ENDC

	LEA	$BFE001,A6
	BFEXTU	(A6){6:1},D7		; Filtro.
	MOVE.B	D7,FILTRO

	LEA	$DFF000,A6
	MOVE.W	#$7FFF,D7
	MOVE.W	$1C(A6),INTENA
	IFD	AHI
	MOVE.W	AhiIEClr,$9A(A6)	; (AHI: $1FFF, INTEN and EXTER kept)
	ELSE
	MOVE.W	D7,$9A(A6)
	ENDC
	MOVE.W	$1E(A6),INTREQ
	IFD	AHI
	MOVE.W	AhiIRClr,$9C(A6)	; (AHI: EXTER and SOFTINT kept)
	ELSE
	MOVE.W	D7,$9C(A6)
	ENDC
	MOVE.W	$02(A6),DMACON
	MOVE.W	#$8400,$96(A6)
ESPBLI:	BTST	#$06,$02(A6)
	BNE.S	ESPBLI
	MOVE.L	D0,-(SP)		; (4.0) An OS blit that ended during the
	MOVE.W	$1E(A6),D0		; wait raised BLIT after the INTREQ copy:
	OR.W	D0,INTREQ		; keep it, or the OS waits for it
	MOVE.L	(SP)+,D0		; forever after the exit.
	MOVE.W	D7,$96(A6)
	MOVE.L	VBRPun,A0
	MOVE.L	$6C(A0),vBlank
	MOVE.L	$70(A0),vAudio		; (4.0) level 4: FMXAud while FM plays
	MOVE.L	$4.W,A5
	MOVE.L	$9C(A5),A5
	MOVE.L	$26(A5),WBCOPP
	ENDC

	LEA	$DFF000,A6
	MOVE.W	#$75F0,$096(A6)
	MOVE.L	#COPPERN,$084(A6)
	MOVE.L	#MASTERCOPPER,$080(A6)
	MOVE.W	#0,$088(A6)

	IFD	AHI
	MOVE.W	AhiIEOff,$09A(A6)	; (AHI: 0, INTEN stays)
	ELSE
	MOVE.W	#$4000,$09A(A6)
	ENDC
	MOVE.W	#$0028,$09C(A6)
ESPERA:
	BTST	#$05,$01F(A6)
	BEQ.S	ESPERA

	CLR.B	$BFEC01
	MOVE.L	VBRPun,A0
	MOVE.L	#Inter,$6C(A0)
	IFD	EXCCHK
	MOVEQ	#10-1,D0		; Vectors 2-11: bus and address error,
	LEA	8(A0),A1		; illegal, zero divide, CHK, TRAPV,
	LEA	ExcOrig,A2		; privilege, trace, line A, line F.
ExcInst:MOVE.L	(A1),(A2)+
	MOVE.L	#ExcCatch,(A1)+
	DBF	D0,ExcInst
	ENDC
	MOVE.W	#$86E0,$096(A6)		; BPL Off
	P8INV
;;;	MOVE.W	#$C028,$09A(A6)
	JMP	MSX			; (BRA: out of range with TRACE code.)
; ---------------------------------------<=

; ---------------------------------------=> Punteros para Paginaci�n.
	CNOP	0,8
MapNorm:DC.L	LDMA,LDHLA,LDHLB,LDHLC,LDHLD,LDHLE
	DC.L	LDHLH,LDHLL,LDBCA,LDDEA,LDHLMN

; ---------------------------------------<=

; ---------------------------------------=> Texto para Kb de RAM.
	CNOP	0,8
DatosRAM:	DC.L	"128K","256K","512K","1.0M","2.0M","4.0M",0
; ---------------------------------------<=

; ---------------------------------------=>
KeyBase:	DC.L	0
NumROM:		DC.W	0		; Banks in the Slot 1 cartridge: 8Kb,
NumROM2:	DC.W	0		; 16Kb,
NumROM3:	DC.W	0		; and Slot 2: 8Kb,
NumROM4:	DC.W	0		; 16Kb.
SNAPLIN=96				; Sprite snapshot lines (MiraInterSnap/T).
SNAPTOP=8
SnapOK:		DC.B	0
SnapTOK:	DC.B	0
SplitOK:	DC.B	0
SprPass2:	DC.B	0
		EVEN
SnapSave:	DS.L	3
SnapM6:		DC.L	0
SnapT6:		DC.L	0
SprSatM:	DC.L	0
SprSplit:	DC.W	0		; Line where R#5/R#6 changed, 0: none.
SprWinLo:	DC.W	0
SprWinHi:	DC.W	0
SlotMark:	DS.B	64
SlotFromT:	DS.B	64
SlotRemap:	DS.B	64		; Top slot -> remapped slot + 1 (SprSlotsT).
SlotSrc:	DS.B	64		; Remapped slot -> top slot.
SlotTDone:	DS.B	64		; Slots converted into GFXSPRT this frame.
SprTInit:	DC.B	0		; GFXSPRT checked.
		EVEN
GFXSPRT:	DC.L	0		; Top table's pattern slots, 0: none (remap).
; (4.1.2) Magnified sprites (R#1 MAG, sprite mode 1): see SPRMAG.
MagAlloc:	DC.L	0		; AllocMem base (2*MAGSIZE, freed at exit), 0: none.
MagBank:	DC.L	0		; The bank in it within one 64 KB: 0, no MAG.
MagOn:		DC.B	0		; This frame's sprites are magnified (IMPSPR),
MagLast:	DC.B	0		; and the last frame's (SpMPtrs).
SpMH:		DC.W	0		; Height on screen (16 or 32),
SpMN:		DC.W	0		; Amiga sprites per MSX sprite (1 or 2),
SpMCnt:		DC.W	0		; sprites left,
SpMPos:		DC.W	0		; SPRxPOS, SPRxCTL, colour and pattern
SpMCtl:		DC.W	0		; data of the sprite being placed,
SpMCol:		DC.W	0
SpMPtr:		DC.L	0
SpMSlot:	DS.B	2		; the Amiga sprites found for it.
		DC.L	0		; Y=241 (line 0) reads and marks from -1.
TABLASPRM:	DS.B	MAGTAB*8	; Lines used, per Amiga sprite (SPRMAG).
MagCopy:	DS.B	256		; Per 16x16 slot (pattern/4*4) or 8x8 pattern:
					; the copy written last (TRANSSPR16M/8M).
SprSnap:	DS.B	512+128		; 512 bytes before the table, then the table.
SprSnapT:	DS.B	512+128
S5Valid:	DC.B	0		; 5th sprite flag (see IVDP0).
; (4.3) VDP command busy time (S#2 CE), see CETime. Commands still draw at
; once; CE reads as busy until the time a V9938 would take (openMSX's
; per-access costs, slower in the display window).
	CNOP	0,4
CmdFrN:		DC.W	0		; MSX frames (MiraInter0), low word.
CEEndFr:	DC.W	0		; Frame of the end,
CEEndL:		DC.W	0		; its CurLine (0-255),
CEEndLeft:	DC.W	0		; and the cycles left in that line then.
CESave:		DS.L	8
CEPend:		DC.B	0		; A command's busy time is running.
; (5.0) Capped-mode extra Z80 lines still available this frame.
FastLineLeft:	DC.B	0
		EVEN
RFrame:		DC.B	0		; MSX frames, low byte (LD A,R).
S0LastV:	DC.B	0		; Idle poll (S0Nada): last S#0 value,
S0IdleN:	DC.B	0		; repeats,
		EVEN
S0LastA5:	DC.L	0		; and where it was read,
S0LastLn:	DC.W	0		; and the line of the last S#0 read.
		EVEN
S5Next:		DC.W	0
S5D2:		DC.L	0
S5Save:		DS.L	9
S5Cnt:		DS.B	256
S5Tab:		DS.B	192
		EVEN
SCOnLo:		DC.W	0		; (4.1.2) Display lines with sprites on, this
SCOnHi:		DC.W	$7FFF		; frame (VDP8): first, one past ($7FFF: open).
SCBandF:	DC.W	0,$7FFF		; The last frame's, for SCCalc.
; Sprite collision (S#0 bit 5, see SCCalc).
	IFD	PERF
SCCalls:	DC.L	0
	ENDC
SCPend:		DC.B	0		; Frame ended: check at the next S#0 read.
SCHit:		DC.B	0
SCDblOK:	DC.B	0		; SCDbl built.
SCSI:		DC.B	0		; 16x16,
SCMag:		DC.B	0		; magnified,
SCM2:		DC.B	0		; sprite mode 2.
		EVEN
SCH:		DC.W	0		; Sprite height = width (8, 16, 32).
SCNL:		DC.W	0		; Display lines.
SCLim:		DC.W	0		; Sprites per line (4, 8).
SCStop:		DC.W	0		; Y that ends the list (208, 216).

; ---------------------------------------=> Debug trap (vasm -DTRACE=1).
; Every INSTR entry points at a stub that logs the Z80 PC, opcode and port
; A8 into a ring buffer, then jumps to the saved real handler. A reset (an
; opcode at &H0000 from the BIOS slot) after boot freezes the log, exits,
; which writes AmiMSX:trace.bin (see TraceDump in the menu).
; Uses only D1/A4 (scratch at every handler entry) and no stack: A7 points
; at the Restas table while the Z80 core runs.
	IFD	TRACE
TraceStub:	MACRO
	MOVE.W	A5,D1
	SUB.W	(A7),D1			; Z80 address after the opcode byte.
	MOVE.L	TracePtr,A4
	MOVE.W	D1,(A4)+
	IFD	CYCLOG
	MOVE.W	(A3),(A4)+		; (4.3) CYCLOG: the cycles left in the line.
	ELSEIF
	MOVE.B	D2,(A4)+
	MOVE.B	DA8(A3),(A4)+
	ENDC
	CMP.L	#TraceBufEnd,A4
	BCS.S	\@W
	LEA	TraceBuf,A4
\@W:	MOVE.L	A4,TracePtr
	ADDQ.L	#1,TraceCount
	IFD	TRACEAT
	CMP.L	#TRACEAT,TraceCount	; Optional trigger: N instructions.
	BEQ	TraceFreeze
	ENDC
	IFD	TRACEPC
	CMP.W	#TRACEPC,D1		; Optional trigger: this PC (+1)...
	IFND	TRACEFR
	BEQ	TraceFreeze
	ELSEIF
	BNE.S	\@P			; ...from MSX frame TRACEFR on, at its
	CMP.L	#TRACEFR,KeyFrN		; TRACEPCN-th pass (default 1).
	BCS.S	\@P
	ADDQ.W	#1,TrPcPass
	IFND	TRACEPCN
	BRA	TraceFreeze
	ELSEIF
	CMP.W	#TRACEPCN,TrPcPass
	BEQ	TraceFreeze
	ENDC
\@P:
	ENDC
	ENDC
	IFD	TRACENOPS
	TST.B	D2			; Optional trigger: TRACENOPS NOPs in a
	BNE.S	\@N0			; row (the Z80 running through empty
	ADDQ.W	#1,TraceNopN		; memory).
	CMP.W	#TRACENOPS,TraceNopN
	BEQ	TraceFreeze
	BRA.S	\@N1
\@N0:	CLR.W	TraceNopN
\@N1:
	ENDC
	CMP.W	#1,D1			; Opcode at &H0000...
	BNE.S	\@J
	MOVE.B	DA8(A3),D1		; ...with page 0 on the BIOS slot (games
	AND.B	#3,D1			; may CALSLT their own page 0 there)...
	BNE.S	\@J
	CMP.L	#200000,TraceCount	; ...and not the power-on one.
	BCC	TraceFreeze
\@J:	JMP	([TraceTab-$800+\1,D2.W*8])
	ENDM

	CNOP	0,4
TraceStubA:
	TraceStub	0
	CNOP	0,4
TraceStubB:
	TraceStub	4

	CNOP	0,4
	IFD	TRACEFR
TrPcPass:	DC.W	0
	ENDC
	IFD	EXCCHK
; EXCCHK (TRACE builds, -DEXCCHK=1 -DHANGCHK=1): a CPU exception during
; emulation (vectors 2-11). Note the PC, SR and format/vector word, drop
; the exception frame, and RTE into HangGo in user mode (trace.bin with the
; PC in the event ring: $C8-$CB PC, $CC-$CD SR, $CE-$CF format/vector).
ExcCatch:
	MOVE.L	D0,-(SP)		; Only exceptions in AmiMSX's code:
	MOVE.L	4+2(SP),D0		; the rest (the OS's own uses) go to
	IFD	EXCALL			; (5.0, debug) EXCALL: any PC but the
	CMP.L	#$F80000,D0		; Kickstart's (a jump into data lands
	BCS.S	ExcTake			; anywhere)
	CMP.L	#$1000000,D0
	BCS.S	ExcChain
	ELSEIF
	CMP.L	#CodeLo,D0		; the original handler.
	BCS.S	ExcChain
	CMP.L	#CodeHi,D0
	BCC.S	ExcChain
	ENDC
ExcTake:
	MOVE.L	(SP)+,D0
	IFD	EXCALL
	TST.B	ExcHit			; (5.0, debug) the first one: the
	BNE.S	ExcTk1			; registers, USP, the frame's first 32
	ST	ExcHit			; bytes and the longs at USP, -4(USP)
	MOVEM.L	D0-D7/A0-A6,ExcRegs
	MOVE.L	USP,A0
	MOVE.L	A0,ExcRegs+60
	MOVE.L	(A0),ExcUspW
	MOVE.L	-4(A0),ExcUspW+4
	MOVEM.L	(SP),D0-D7
	MOVEM.L	D0-D7,ExcFrame
	MOVEM.L	ExcRegs,D0-D7/A0
ExcTk1:
	ENDC
	MOVE.L	2(SP),HangPC
	MOVE.W	(SP),HangSR
	MOVE.W	6(SP),ExcFmt
	MOVEQ	#0,D0
	MOVE.B	6(SP),D0
	LSR.B	#4,D0
	MOVE.B	(ExcSize.L,D0.W),D0	; Frame size by format.
	ADD.L	D0,SP
	CLR.W	-(SP)			; Format 0.
	PEA	HangGo
	CLR.W	-(SP)			; User mode, IPL 0.
	RTE
ExcChain:
	MOVE.W	4+6(SP),D0
	AND.W	#$0FFF,D0		; Vector offset.
	MOVE.L	(ExcOrig-8.L,D0.W),D0
	MOVE.L	D0,-(SP)		; Target, saved D0, frame.
	MOVE.L	4(SP),D0
	MOVE.L	(SP)+,(SP)		; Target over the saved D0...
	RTS				; ...and go there, frame intact.
ExcRestore:				; Put the original vectors back.
	MOVEM.L	D0/A0-A1,-(SP)
	MOVE.L	VBRPun,A0
	ADDQ.L	#8,A0
	LEA	ExcOrig,A1
	MOVEQ	#10-1,D0
ExcRBuc:MOVE.L	(A1)+,(A0)+
	DBF	D0,ExcRBuc
	MOVEM.L	(SP)+,D0/A0-A1
	RTS
ExcOrig:	DS.L	10
ExcSize:	DC.B	8,8,12,12,16,8,8,60,58,20,32,92,24,8,8,8
ExcFmt:		DC.W	0
		DS.L	32
HangStk:
		EVEN
	ENDC
	IFD	EXCALL
; (5.0, debug: -DEXCALL=1 with EXCCHK, HANGCHK and TRACE) A caught exception
; (any PC but the Kickstart's) or hang, back in the menu: ExcReport writes
; crash.txt (PROGDIR: with TRACEPROG, else AmiMSX:) and puts its first line
; in the main window's title, for a photo. First line: CRASH (or HANG), the
; format/vector word, the PC (absolute, then + its offset from CodeLo), the
; Z80 PC (A5 - (A7): after the opcode), SR. Then the build, D0-D7, A0-A6 and
; USP, the frame's first 16 words, U: (USP), -4(USP), CodeLo, CodeHi, REGS,
; MSX frame, line; R: the last 128 line ends (Z80 PC:line), oldest first.
ExcRegs:	DS.L	16		; D0-D7, A0-A6, USP
ExcFrame:	DS.L	8
ExcUspW:	DS.L	2
ExcHit:		DC.B	0
HangHit:	DC.B	0
		EVEN
ExcPcPtr:	DC.L	ExcPcRing
ExcPcSv:	DC.L	0
ExcPcRing:	DS.L	1024
ExcPcEnd:
ExcText:	DS.B	4096
ExcTitle:	DS.B	128
; Menu side (real stack, OS up), after TraceDump.
ExcReport:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVE.B	ExcHit,D0
	OR.B	HangHit,D0
	BEQ	ExcRpX
	LEA	ExcText,A0
	LEA	ExcTxC(PC),A1
	TST.B	ExcHit
	BNE.S	ExcRp1
	LEA	ExcTxH(PC),A1
ExcRp1:	BSR	ExcStr
	MOVE.W	ExcFmt,D0
	MOVEQ	#4,D1
	BSR	ExcHex
	LEA	ExcTxP(PC),A1
	BSR	ExcStr
	MOVE.L	HangPC,D0		; (HangGo made it the offset)
	ADD.L	#CodeLo,D0
	MOVEQ	#8,D1
	BSR	ExcHex
	LEA	ExcTxO(PC),A1
	BSR	ExcStr
	MOVE.L	HangPC,D0
	MOVEQ	#6,D1
	BSR	ExcHex
	LEA	ExcTxZ(PC),A1
	BSR	ExcStr
	MOVE.L	ExcRegs+13*4,D0		; A5 - (A7).W
	SUB.W	ExcUspW,D0
	MOVEQ	#4,D1
	BSR	ExcHex
	LEA	ExcTxS(PC),A1
	BSR	ExcStr
	MOVE.W	HangSR,D0
	MOVEQ	#4,D1
	BSR	ExcHex
	LEA	ExcText,A1		; the title: this first line
	LEA	ExcTitle,A2
ExcRpT:	MOVE.B	(A1)+,(A2)+
	CMP.L	A0,A1
	BNE.S	ExcRpT
	CLR.B	(A2)
	MOVE.B	#10,(A0)+
	LEA	MSX2WTitle,A1		; the build
	BSR	ExcStr
	MOVE.B	#10,(A0)+
	MOVE.B	#'D',(A0)+
	LEA	ExcRegs,A2
	MOVEQ	#8-1,D2
ExcRpD:	MOVE.L	(A2)+,D0
	BSR	ExcSpL
	DBF	D2,ExcRpD
	MOVE.B	#10,(A0)+
	MOVE.B	#'A',(A0)+
	MOVEQ	#8-1,D2
ExcRpA:	MOVE.L	(A2)+,D0
	BSR	ExcSpL
	DBF	D2,ExcRpA
	MOVE.B	#10,(A0)+
	MOVE.B	#'F',(A0)+
	LEA	ExcFrame,A2
	MOVEQ	#16-1,D2
ExcRpF:	MOVE.B	#' ',(A0)+
	MOVE.W	(A2)+,D0
	MOVEQ	#4,D1
	BSR	ExcHex
	DBF	D2,ExcRpF
	MOVE.B	#10,(A0)+
	MOVE.B	#'U',(A0)+
	MOVE.L	ExcUspW,D0
	BSR	ExcSpL
	MOVE.L	ExcUspW+4,D0
	BSR	ExcSpL
	MOVE.L	#CodeLo,D0
	BSR	ExcSpL
	MOVE.L	#CodeHi,D0
	BSR	ExcSpL
	MOVE.L	#REGS,D0
	BSR	ExcSpL
	MOVEQ	#0,D0
	MOVE.W	TrvFrame,D0
	BSR	ExcSpL
	MOVE.W	REGS+CurLine,D0
	BSR	ExcSpL
	MOVE.L	ExcPcPtr,A2		; the last 128 line ends
	SUB.L	#128*4,A2
	CMP.L	#ExcPcRing,A2
	BCC.S	ExcRpR0
	ADD.L	#1024*4,A2
ExcRpR0:MOVEQ	#16-1,D3
ExcRpR:	MOVE.B	#10,(A0)+
	MOVE.B	#'R',(A0)+
	MOVEQ	#8-1,D2
ExcRpRr:MOVE.B	#' ',(A0)+
	MOVE.W	(A2)+,D0
	MOVEQ	#4,D1
	BSR	ExcHex
	MOVE.B	#':',(A0)+
	MOVE.W	(A2)+,D0
	MOVEQ	#3,D1
	BSR	ExcHex
	CMP.L	#ExcPcEnd,A2
	BCS.S	ExcRpR1
	LEA	ExcPcRing,A2
ExcRpR1:DBF	D2,ExcRpRr
	DBF	D3,ExcRpR
	MOVE.B	#10,(A0)+
	MOVE.L	A0,D4
	SUB.L	#ExcText,D4
	MOVE.L	#ExcName,D1
	MOVE.L	#$3EE,D2
	JSR	OPENFILE
	TST.L	D0
	BEQ.S	ExcRpW
	MOVE.L	#ExcText,D2
	MOVE.L	D4,D3
	JSR	WRITEFILE
	JSR	CLOSEFILE
ExcRpW:	MOVE.L	MSX2Wnd,D0		; SetWindowTitles(window, ExcTitle, -1)
	BEQ.S	ExcRpN
	MOVE.L	D0,A0
	LEA	ExcTitle,A1
	SUBA.L	A2,A2
	SUBQ.L	#1,A2
	MOVE.L	_IntuitionBase,A6
	JSR	-276(A6)
ExcRpN:	SF	ExcHit
	SF	HangHit
ExcRpX:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
; " " and D0 in 8 hex digits to A0.
ExcSpL:	MOVE.B	#' ',(A0)+
	MOVEQ	#8,D1
; D0 in D1 (1-8) hex digits to A0. D0-D2 kept.
ExcHex:	MOVEM.L	D0-D2,-(SP)
	MOVE.W	D1,D2
	LSL.W	#2,D2
	ROR.L	D2,D0			; (32: no change)
	SUBQ.W	#1,D1
ExcHxL:	ROL.L	#4,D0
	MOVEQ	#15,D2
	AND.W	D0,D2
	MOVE.B	ExcHxT(PC,D2.W),(A0)+
	DBF	D1,ExcHxL
	MOVEM.L	(SP)+,D0-D2
	RTS
; The string at A1 to A0, without its 0.
ExcStr:	MOVE.B	(A1)+,(A0)+
	BNE.S	ExcStr
	SUBQ.L	#1,A0
	RTS
ExcHxT:	DC.B	"0123456789ABCDEF"
ExcTxC:	DC.B	"CRASH ",0
ExcTxH:	DC.B	"HANG ",0
ExcTxP:	DC.B	" PC ",0
ExcTxO:	DC.B	" +",0
ExcTxZ:	DC.B	" Z80 ",0
ExcTxS:	DC.B	" SR ",0
	IFD	TRACEPROG
ExcName:	DC.B	"PROGDIR:crash.txt",0
	ELSE
ExcName:	DC.B	"AmiMSX:crash.txt",0
	ENDC
	EVEN
	ENDC
	IFD	HANGCHK
; HANGCHK (TRACE builds, -DHANGCHK=1): the VBlank interrupt saw no MSX frame
; for 3 s. Log the interrupted PC (offset in the code section) and its SR
; into the event ring ($C8-$CB, $CC-$CD), then freeze (trace.bin).
HangGo:
	IFD	EXCCHK
	LEA	HangStk,SP		; (A7 was the Z80 core's table.)
	BSR	ExcRestore
	ENDC
	LEA	REGS,A3
	MOVE.L	HangPC,D1
	SUB.L	#CodeLo,D1
	MOVE.L	D1,HangPC
	TRVLOG	$C8,HangPC
	TRVLOG	$C9,HangPC+1
	TRVLOG	$CA,HangPC+2
	TRVLOG	$CB,HangPC+3
	TRVLOG	$CC,HangSR
	TRVLOG	$CD,HangSR+1
	IFD	EXCCHK
	TRVLOG	$CE,ExcFmt
	TRVLOG	$CF,ExcFmt+1
	ENDC
	JMP	TraceFreeze
	ENDC
	IFD	CORRCHK
CorrTest:
	CORRCHECK
	JMP	CorrRet
	ENDC
TraceFreeze:
	LEA	TraceHdr+16,A4
	MOVEQ	#8-1,D1
TrFrzBuc:
	MOVE.L	PagRead(A3,D1.W*4),(A4,D1.W*4)	; PagRead (+16).
	DBF	D1,TrFrzBuc
	MOVE.B	DA8(A3),TraceHdr+15
	ST	TraceFrozen
	LEA	-$400(A3),A4		; Emulator state block (REGS-$400..+$800).
	MOVE.L	A5,TrvRegs
	LEA	TrvRegs+4,A5
	MOVE.W	#($C00/4)-1,D1
TrFrzReg:
	MOVE.L	(A4)+,(A5)+
	DBF	D1,TrFrzReg
	MOVE.L	TrvRegs,A5
	JMP	ZALI			; Back to the menu, no Continue.

TraceInstala:
	TST.B	TraceOn
	BNE.S	TrInsFin
	ST	TraceOn
	LEA	INSTR,A0
	LEA	TraceTab,A1
	MOVE.W	#(256*2)-1,D0
TrInsCop:
	MOVE.L	(A0)+,(A1)+
	DBF	D0,TrInsCop
	LEA	INSTR,A0
	MOVE.W	#256-1,D0
TrInsBuc:
	MOVE.L	#TraceStubA,(A0)+
	MOVE.L	#TraceStubB,(A0)+
	DBF	D0,TrInsBuc
	MOVE.L	#TraceBuf,TracePtr
TrInsFin:
	RTS

TraceNopN:	DC.W	0
TraceOn:	DC.B	0
TraceFrozen:	DC.B	0
		CNOP	0,4
TracePtr:	DC.L	0
TraceCount:	DC.L	0
TraceTab:	DS.L	256*2
TraceHdr:	DC.L	"ATRC",0,0,0		; +4 ring offset, +8 count, +15 A8
		DS.L	16			; +16 PagRead[8], +48 PRINT2 count, +52 ACTUTODO2
	IFD	CYCLOG
TraceBuf:	DS.L	16384			; (4.3) PC.w, cycles left.w (Z80 timing audit)
	ELSEIF
TraceBuf:	DS.L	4096			; PC.w, opcode.b, A8.b
	ENDC
TraceBufEnd:
	IFD	HANGCHK
HangPC:		DC.L	0
HangLastF:	DC.W	0
HangCnt:	DC.W	0
HangSR:		DC.W	0
	ENDC
	IFD	CORRCHK
CorrSv:		DS.L	3
CorrVal:	DC.L	0		; (CORRCHECK)
CorrAt:		DC.L	0
CorrLine:	DC.W	0
CorrFrame:	DC.W	0
	ENDC
TrvA0:		DC.L	0
TrvLmmcDone:	DC.B	0
		EVEN
	IFD	U2TRV
TrvD1:		DC.L	0
TrvPC:		DC.W	0
	ENDC
TrvPtr:		DC.L	TrvBuf
TrvFrame:	DC.W	0
		DC.W	0
TrvBuf:		DS.B	8*1024
TrvRegs:	DS.B	4+$C00		; (A5, then the state block.)
TrvEnd:
	ENDC
; ---------------------------------------<=
; ---------------------------------------<=

; ---------------------------------------=> Retorna Amiga Hardware para Amiga.
	CNOP	0,8
SALIR:
	IFD	EXCCHK			; (4.0) Debug builds: the exception
	JSR	ExcRestore		; vectors back on every exit.
	ENDC
	MOVEM.L	D0-D7/A0-A7,DEBUG
	MOVE.L	PILA,SP
	IFD	AHI
	JSR	AhiLeave		; (AHI) SaStop, StFreeze
	ENDC
	IFEQ	TOTAL

	MOVE.B	FILTRO,D7
	LEA	$BFE001,A6
	BFINS	D7,(A6){6:1}		; Filtro.

	LEA	$DFF000,A6
	MOVE.W	#$7FFF,D7
	MOVE.W	#$8000,D6
	MOVE.W	D7,$09A(A6)
	MOVE.W	D7,$096(A6)
	MOVE.W	D7,$09C(A6)
	OR.W	D6,DMACON
	OR.W	D6,INTENA
	OR.W	D6,INTREQ
	MOVE.L	VBRPun,A0
	MOVE.L	vBlank,$6C(A0)
	MOVE.L	vAudio,$70(A0)
	CLR.W	$180(A6)
	CLR.W	$100(A6)
	MOVE.L	WBCOPP,$080(A6)
	MOVE.L	WBCOPP,$084(A6)
	CLR.W	$088(A6)
	MOVE.W	#$8280,$096(A6)
	MOVE.W	#$0020,$09C(A6)
ESPERA1:
	BTST	#$05,$01F(A6)
	BEQ.S	ESPERA1
	MOVE.W	#$0020,$09C(A6)
ESPERA2:
	BTST	#$05,$01F(A6)
	BEQ.S	ESPERA2
	MOVE.W	D7,$09C(A6)
	MOVE.W	DMACON,$096(A6)
	MOVE.W	INTREQ,$09C(A6)
	MOVE.W	INTENA,$09A(A6)

	LEA	KeyBase-$738(PC),A0
	JSR	DESCONGELA
	IFD	AHI
	JSR	AhiRunClose		; (AHI) SaClose with the OS alive, Permit
	ENDC


	CMP.B	#2,DIRPREFS+$65			; �Disk ROM?
	BEQ	NoDrives2

	TST.B	UNIDADES
	BEQ.S	NODRIVES1
	LEA	DISKIOREQ0,A1
	MOVE.W	#$9,28(A1)
	MOVE.L	#$0,36(A1)
	MOVE.L	$4,A6
	JSR	-$1C8(A6)
	LEA	DISKIOREQ0,A1
	MOVE.L	$4,A6
	JSR	-$1C2(A6)	
NODRIVES1:
	TST.B	UNIDADES+1
	BEQ.S	NODRIVES2
	LEA	DISKIOREQ1,A1
	MOVE.W	#$9,28(A1)
	MOVE.L	#$0,36(A1)
	MOVE.L	$4,A6
	JSR	-$1C8(A6)
	LEA	DISKIOREQ1,A1
	MOVE.L	$4,A6
	JSR	-$1C2(A6)	
NODRIVES2:

	ENDC

	MOVEQ	#0,D0
	JSR	CALCHECK
	CMP.L	CHECKSUM,D0
	SNE	D7
	LSL.W	#8,D7

	MOVE.B	DERSTACK,D7

	RTS
; ---------------------------------------<=

; ---------------------------------------=> Retornos con RTS!!!
	CNOP	0,8
RET:
PrtRET:
ModoChgRET:
	RTS
	RTS
	CNOP	0,8
; ---------------------------------------<=



;   --------------------------------------------------------------------------
;   *=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=
;   --------------------------------------------------------------------------
;   *=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=
;   --------------------------------------------------------------------------
;   *=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=*-*=
;   --------------------------------------------------------------------------



;	/------------------------\
;	|  MM   MM  SSSSS X   X  |
;	|  M M M M SS      X X   |  	-*  Emulador  Z-80A  *-
;	|  M  M  M  SSSS    X    |
;	|  M     M     SS  X X   |  Por  Juan Antonio G�mez G�lvez.
;	|  M     M SSSSS  X   X  |
;	\------------------------/

;		-*(  Ejecutar bajo MC68020 o superior. )*-

;	Datos de etiquetas:

;	D0 = Pila y uso en PUN=>BPL.	A0 = IX.
;	D1 = Uso libre en .l		A1 = IY.
;	D2 = $01xx.w (Usar en .b)	A2 = VPC (VRAM)
;	D3 = CCF de Amiga. (F y F')	A3 = Datos y Punteros.
;	D4 = HL	(.w)			A4 = Uso libre.
;	D5 = BC	(.w)			A5 = PC (Actual)
;	D6 = DE	(.w)			A6 = SP (Actual)
;	D7 = A y A' (Swap) (.b)		A7 = Punteros paginaci�n.


DVDP4=$6F6
RVDP=-$134
RSPR=$50
DVDP0=$36
DVDP1=$37
PVDP2=-304
PVDP3=-300
PVDP4=-296
PVDP5=-292
PVDP6=-288
PVDP3B=-284
PVDP4B=-280
DatDAA=$6F4
DatKind=$6F5			; DAA after INC A (FFh) / DEC A (01h)
PEXX=2
I=$A
IFF=$B
DA8=$F
D99=$C
DA0=$D
DFC=-164
DFD=-163
DFE=-162
DFF=-161
PSG=$60
ESTADO=$E
PAA=$34
KEY=$40
BUFER=-276
VRAM=$38
RESTA0=-96+4
RESTA1=-80+4
RESTA2=-64+4
RESTA3=-48+4
SLOTS=$520
SLOTSR=$500
SUBSLOTS=$5C0
SUBSLOTSR=$5A0
RESAB=-166
ACTODO=$35
ACTODOB=$7B
ACTSPR=$3F
DATOJOY1=$3C
DATOJOY2=$3D
RUNINT=9
CONTPILA=$70
Ant_PC=-170
MULTEC=$6E7
INTERDAT=$78
LEEJOY2=$3E
Int_EI_V=$72
Int_EI_H=$73
SCRMODO=$7A
ModoInt=$6E6
VDPREGE=-175
VDPREGP=-176
VDPREGL=-177
DATPAL=-180
VDPLINY=-181
DVDP2=-182
DVDP8=-184
DVDP9=-183
DVDPSX=-196
DVDPSY=-194
DVDPDX=-192
DVDPDY=-190
DVDPNX=-188
DVDPNY=-186
VDPINTY=-197
DVDPARG=-198
DB4=-199
DB5=-200
DVDP3=-204
DVDP5=-202
FLASH=-206
DInsBuc=-207
SCRFREC=$6E8
DFFFF=-208
R=-209
DIRPILA=$6C0
DVDP7=$6C4
DVDPC=$6C5
DVDPCL=$6C6
DVDPS1=$6CB
DVDPS2=$6C7
MMOR=$6CA
MMAND=$6C8
DVDPSX2=$6D0
DVDPSY2=$6D2
DVDPDX2=$6D4
DVDPDY2=$6D6
DVDPNX2=$6D8
DVDPNY2=$6DA
CONTA2C=$6CC
CONTA2CX=$6CE
CONTA3CX=$6EA
DVDPREG=$6E0
PetInt38=$6E2
COLREAD=$6E1
PAUSA=8
COSPR2=$6E4
PRINTER=-210
D7C=$6EC
Tipo_Int=$6E5
VDPAdjust=-178
Modo_EI=$6ED
ScanningY=$6EE
TAB_Flags=$7C
Flags_Par=$7C
Flags_Push=$7D
Flags_Pop=$7E
Flags_DAA=$7F
Relen=$74
IntDesbor=$76
CapsLock=$79
MSXVideoMode=$6DC
CPUCopyBufer=$6F0
DirModoChg=-174

MapROMBase1=$54
MapROMBase2=$58
MaskROM=$5C
MaskROM2=$5E
MaskROM3=$30
MaskROM4=$32

KanjiD9=-$137
KanjiD8=-$136
KanjiCnt=-$135

Contador1=-212
Contador2=-$138

Modo060=$6EF

	IFD	STKPROBE
	IFND	PERF
	FAIL	STKPROBE needs -DPERF=1 (the record goes to perf.bin)
	ENDC
; (debug, AHI step 1) Stack probe: at play start, with the OS alive,
; FindTask(0)'s stack bounds; at MSX: the PILA this play uses. PerfDump
; writes StkRec last in perf.bin: "STKP", PILA, tc_SPLower, tc_SPUpper,
; the task, pr_CLI (0: a Workbench start), SP at the probe, play starts.
; The T-yield gate: tc_SPLower + 1024 <= PILA <= tc_SPUpper.
; The probe also writes StkRec (PILA still 0; SP at the probe is the PILA:
; MSX: is reached at the same depth) to AmiMSX:stkprobe.bin at once, for
; starts that never get back to the menu (a Workbench start in the rig).
	CNOP	0,4
StkPrbGo:
	MOVEM.L	D0-D3/A0-A1/A6,-(SP)
	MOVE.L	$4.W,A6
	SUB.L	A1,A1
	JSR	-294(A6)		; FindTask(0)
	MOVE.L	D0,A0
	LEA	StkRec,A1
	MOVE.L	#"STKP",(A1)
	MOVE.L	$3A(A0),8(A1)		; tc_SPLower
	MOVE.L	$3E(A0),12(A1)		; tc_SPUpper
	MOVE.L	A0,16(A1)
	MOVE.L	$AC(A0),20(A1)		; pr_CLI
	LEA	32(SP),A0		; (the caller's SP)
	MOVE.L	A0,24(A1)
	MOVE.L	_DOSBASE,A6
	MOVE.L	#StkName,D1
	MOVE.L	#$3EE,D2		; MODE_NEWFILE
	JSR	-30(A6)			; Open
	MOVE.L	D0,D1
	BEQ.S	StkPrbNf
	MOVE.L	D0,-(SP)
	MOVE.L	#StkRec,D2
	MOVEQ	#32,D3
	JSR	-48(A6)			; Write
	MOVE.L	(SP)+,D1
	JSR	-36(A6)			; Close
StkPrbNf:
	MOVEM.L	(SP)+,D0-D3/A0-A1/A6
	RTS
StkRec:		DS.L	8
StkName:	DC.B	"AmiMSX:stkprobe.bin",0
	EVEN
	ENDC

; ---------------------------------------=> Actualiza Datos MSX2.
	CNOP	0,8
MSX:
	MOVE.L	SP,PILA
	IFD	STKPROBE
	MOVE.L	SP,StkRec+4		; (debug) this play's PILA
	ADDQ.L	#1,StkRec+28
	ENDC
; ------------------------------
	JSR	PRINT
	JSR	CREATAB7E
; ------------------------------
; ---------------------------------------=> Go / Hard Reset.
HARDRESET:
	MOVE.L	PILA,SP
	MOVE.L	#COPPERN,NEXTCOPP
	MOVE.L	#COPPERN,$DFF084
	JSR	DbReset			; (4.0) No smooth-display state left.
	SF	FmUsed			; (4.0) MSX-Music not used yet.
	LEA	REGS,A3

	LEA	AMITECLAS,A0
	MOVEQ	#-1,D0
	MOVE.L	D0,(A0)+
	MOVE.L	D0,(A0)+
	MOVE.L	D0,(A0)+
	MOVE.L	D0,(A0)+

; ------------------------------	; �Es continuar?
	CMP.L	#BUCLE,DIRCONTI+2
	BNE	CONTINUAR
; ------------------------------

	JSR	ClrSprOv		; (4.0) No sprites left from before.
; ------------------------------	; Mira si Reset o HardReset.
	TST.B	EsReset
	BEQ	NoReset
; ------------------------------

; ---------------------------------------=> Borrado de la MSX RAM.
	LEA	PUNTSRAM,A1
	MOVEQ	#(6-1),D1
BUCCR1:
	MOVE.L	(A1)+,A2
	MOVE.L	(A1)+,D2
BUCCR2:
	MOVE.L	(A2)+,D0
	BEQ.S	BUCCR3
	MOVE.L	D0,A0
	MOVE.W	#((($4100*8)+$100)/16)-1,D0
BUCCR:
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	CLR.L	(A0)+
	DBF	D0,BUCCR
BUCCR3:
	DBF	D2,BUCCR2
	DBF	D1,BUCCR1
; ---------------------------------------<=
; (4.6) Sound chip FM: MSX-Music for the games that scan for it, in the RAM
; at 4000h of slot 3, the last slot they scan: AmiMSX has no sub-slots and
; slots 1 and 2 can both be taken. With the user's MSXMUSIC.ROM (MMusLoad) that
; is the ROM's image; with Slot 1 empty the ROM goes there instead, as a game
; that uses page 1 RAM would write over the image (Gradius III Legends, see
; NoSlot1Cart). Without the file,
; the ID and stubs at 4110h (MMusStub): OPLL writes work, the ROM's music driver
; is not there. R-Type plays its music with that driver, so then it gets no ID
; and stays on PSG.
	TST.B	FMXOn
	BEQ.S	NoEsMMus
	IFND	NO_PACSRAM
	TST.B	PacCart			; (5.3) an FM-PAC cartridge: the real thing,
	BNE.S	NoEsMMus		; no stand-in.
	ENDC
	TST.B	MMusOK
	BEQ.S	MMusNoRom
	TST.L	BucCartS1
	BEQ.S	NoEsMMus
	LEA	MMusic,A0
	LEA	RAM02,A1
	MOVE.W	#(16*1024/4)-1,D0
BucMMusR:
	MOVE.L	(A0)+,(A1)+
	DBF	D0,BucMMusR
	BRA.S	NoEsMMus
MMusNoRom:
	CMP.B	#7,DirPrefs+$76
	BEQ.S	NoEsMMus
	CMP.B	#7,DirPrefs+$77
	BEQ.S	NoEsMMus
	MOVE.L	#"APRL",RAM02+$18
	MOVE.L	#"OPLL",RAM02+$1C
	LEA	MMusStub,A0
	LEA	RAM02+$110,A1
	MOVEQ	#MMusStubE-MMusStub-1,D0
BucMMus:
	MOVE.B	(A0)+,(A1)+
	DBF	D0,BucMMus
NoEsMMus:

; ---------------------------------------=> Borrado de la VRAM.
	LEA	DIRVRAM,A0
	MOVE.W	#($20000/4)-1,D0
BUCAR:	CLR.L	(A0)+
	DBF	D0,BUCAR

	LEA	SCR0,A0
	MOVE.W	#($40000/8)-1,D0
BUCARG:	CLR.L	(A0)+
	CLR.L	(A0)+
	DBF	D0,BUCARG
; ---------------------------------------<=

	BRA.S	NORESET


; ---------------------------------------=> Reset.
	CNOP	0,8
MSXRESET:
	MOVE.L	PILA,SP
	MOVE.L	#COPPERN,NEXTCOPP
	MOVE.L	#COPPERN,$DFF084
	JSR	DbReset			; (4.0) No smooth-display state left.
	SF	FmUsed			; (4.0) MSX-Music not used yet.
	LEA	REGS,A3

	LEA	AMITECLAS,A0
	MOVE.L	KEY+0(A3),(A0)+
	MOVE.L	KEY+4(A3),(A0)+
	MOVE.L	KEY+8(A3),(A0)+
	MOVE.L	KEY+12(A3),(A0)+


NORESET:
; -----------------------------------------------------------------------
	LEA	DIRSPRITES,A0		; Restaura MSX1 Sprites.
	JSR	CREASPRITES
; -----------------------------------------------------------------------
	LEA	REGS-212,A0
	MOVE.W	#(($80+212)/4)-1,D0
BUCLR:	CLR.L	(A0)+
	DBF	D0,BUCLR

	LEA	REGS+$6C0,A0
	MOVE.W	#(($800-$6C0)/4)-1,D0
BUCLR2:	CLR.L	(A0)+
	DBF	D0,BUCLR2
; -----------------------------------------------------------------------
	SF	MCAGA+10
	LEA	DIRCOLORES,A0		; Restaura colores para MSX1 ROM.
	JSR	CREACOLORES
	LEA	MSX1PAL,A0
	LEA	MSX2Pal,A1
	REPT	16/2
	MOVE.L	(A0)+,(A1)+
	ENDR
; -----------------------------------------------------------------------
	LEA	TABLA7C,A0		; Borra bufers FM-Pak
	MOVEQ	#-1,D0
	TST.B	FMXOn			; (4.0) FMX: registers 0 after reset, as
	BEQ.S	BorFMX			; on the chip (a first key-on must be
	MOVEQ	#0,D0			; an off -> on change).
BorFMX:
	REPT	$40/4
	MOVE.L	D0,(A0)+
	ENDR
; -----------------------------------------------------------------------
	CLR.L	SCCKO+$188A		; Borra bufers SCC
	CLR.W	SCCKO+$188A+4
	CLR.L	SCCKO+$38AA
	CLR.W	SCCKO+$38AA+4
; -----------------------------------------------------------------------
; -----------------------------------------------------------------------
	MOVE.B	#$C0,$BFD200		; Inicializa impresora.
	MOVE.B	#$FF,$BFE301		; Inicializa impresora.
;   ---------------------------------------------------------------------
; -----------------------------------------------------------------------
	MOVE.L	#RET,RVDP(A3)
	MOVE.L	#SPRMODE5,RSPR(A3)
	MOVE.L	#$03020100,DFC(A3)
	IFD	TURBOR
	JSR	R8Reset			; (turbo R) S1990 registers, Z80 mode.
	ENDC
	MOVE.B	#$5,COSPR2(A3)

	MOVE.L	#IN98,DREGIN98(A3)
	MOVE.L	#OUT98,DREGOUT98(A3)
	MOVE.L	#OUT99a,DREGOUT99(A3)
	MOVE.L	#OUT9Aa,DREGOUT9A(A3)

	MOVE.L	#VDP2Enada,VDPPUNT+($2E*4)
	MOVE.L	#ModoChgRET,DirModoChg(A3)

	MOVE.B	EsUn060,Modo060(A3)

	MOVE.L	#DIRVRAM,VRAM(A3)

	LEA	SLOT3,A0
	MOVE.L	#RAM03-$0000,(A0)+
	MOVE.L	#RAM03-$0000,(A0)+
	MOVE.L	#RAM02-$4000,(A0)+
	MOVE.L	#RAM02-$4000,(A0)+
	MOVE.L	#RAM01-$8000,(A0)+
	MOVE.L	#RAM01-$8000,(A0)+
	MOVE.L	#RAM00-$C000,(A0)+
	MOVE.L	#RAM00-$C000,(A0)+
	IFD	TURBOR
	JSR	ExpInit			; (turbo R) slots 0 and 3 expanded
	ENDC

; ------------------------------------> Prepara punteros Paginaci�n.
	MOVE.L	SLOT0,D0
	LEA	RESTA0(A3),A7
	MOVE.W	D0,RESAB(A3)
	MOVE.W	D0,(A7)

	LEA	SLOTS(A3),A0
	MOVE.L	A3,A1
	MOVE.W	#(4)-1,D0
BUCST:	MOVE.L	(A0),PagRead(A1)
	MOVE.L	(A0)+,PagRead+4(A1)
	MOVE.L	(A0),PagWrite(A1)
	MOVE.L	(A0)+,PagWrite+4(A1)
	ADDQ.W	#8,A1
	DBF	D0,BUCST

	LEA	SlotsR(A3),A0
	LEA	SubSlotsR(A3),A1
	MOVE.W	#((SubSlots-Slots)/4)-1,D0
BucSS:	MOVE.L	(A0)+,(A1)+
	DBF	D0,BucSS

; ------------------------------------<

CONTINUAR:


; ------------------------------------> Crea Tablas para Flags.
	IFEQ	Key_ON
	MOVE.L	([KeyBase.W,PC],$10.w),A0
	JSR	(A0)				; Salto a Key
	ELSEIF

PONP:	MACRO
	MOVEQ	#8-1,D1
	MOVE.B	#9,D2
\@:
	ROR.B	#1,D7
	DBCS	D2,\@2
\@2:	DBF	D1,\@
	BFINS	D2,D3{30:1}
	ENDM


	LEA	TAB_Flags(A3),A0
	MOVE.W	#256-1,D6
	MOVEQ	#0,D0
FLAGSBUC:
	MOVEQ	#0,D7
	OR.B	D0,D7
	MOVE.W	CCR,D3
	PONP
	MOVE.B	D3,(A0)+
;	----
	MOVE.B	D0,D1
	MOVEQ	#0,D2
	BFINS	D1,D2{31:1}	; C	(Ami-b0 => MSX-b0)
	LSR.B	#1,D1
	BFINS	D1,D2{29:1}	; P/V	(Ami-b1 => MSX-b2)
	LSR.B	#1,D1
	BFINS	D1,D2{25:1}	; Z	(Ami-b2 => MSX-b6)
	LSR.B	#1,D1
	BFINS	D1,D2{24:1}	; S	(Ami-b3 => MSX-b7)
;	---
	LSR.B	#1,D1
	BFINS	D1,D2{30:1}	; 	(Ami-b4 => MSX-b1)
	LSR.B	#1,D1
	BFINS	D1,D2{28:1}	; 	(Ami-b5 => MSX-b3)
	LSR.B	#1,D1
	BFINS	D1,D2{27:1}	; 	(Ami-b6 => MSX-b4)
	LSR.B	#1,D1
	BFINS	D1,D2{26:1}	; 	(Ami-b7 => MSX-b5)
;	---
	MOVE.B	D2,(A0)+
;	----
	MOVE.B	D0,D1
	MOVEQ	#0,D2
	BFEXTU	D1{24:1},D3	; S	(MSX-b7 => Ami-b3)
	BFINS	D3,D2{28:1}
	BFEXTU	D1{25:1},D3	; Z	(MSX-b6 => Ami-b2)
	BFINS	D3,D2{29:1}
	BFEXTU	D1{29:1},D3	; P/V	(MSX-b2 => Ami-b1)
	BFINS	D3,D2{30:1}
	BFINS	D1,D2{31:1}	; C	(MSX-b0 => Ami-b0)
;	---
	BFEXTU	D1{26:1},D3	; 	(MSX-b5 => Ami-b7)
	BFINS	D3,D2{24:1}
	BFEXTU	D1{27:1},D3	; 	(MSX-b4 => Ami-b6)
	BFINS	D3,D2{25:1}
	BFEXTU	D1{28:1},D3	; 	(MSX-b3 => Ami-b5)
	BFINS	D3,D2{26:1}
	BFEXTU	D1{30:1},D3	; 	(MSX-b1 => Ami-b4)
	BFINS	D3,D2{27:1}
;	---
	MOVE.B	D2,(A0)+
;	----
	MOVE.B	D0,(A0)+
;	----
	ADDQ.B	#1,D0
	DBF	D6,FLAGSBUC

	ENDC
; ------------------------------------<

	MOVE.B	PAGIND,MMOR(A3)
	MOVE.B	MMOR(A3),MMAND+1(A3)
	NOT.B	MMAND+1(A3)

; -----------------------------------------------------------------------
	LEA	AMITECLAS,A0
	MOVE.L	(A0)+,KEY+0(A3)
	MOVE.L	(A0)+,KEY+4(A3)
	MOVE.L	(A0)+,KEY+8(A3)
	MOVE.L	(A0)+,KEY+12(A3)

	SF	PauseDat(A3)		; Variables para MSX PAUSE
	MOVE.B	KEY+$E(A3),PauseKey(A3)
; -----------------------------------------------------------------------

	MOVE.B	LEEJOY2D,LEEJOY2(A3)
	MOVE.B	MULTIKEY,MULTEC(A3)
	MOVE.B	SCRFRECD,SCRFREC(A3)
	MOVE.W	VELOCID,Relen(A3)


; ------------------------------------=>
	SF	V9958On			; (4.0) V9958 registers (MSX2+)
	CMP.L	#BUCLE,DIRCONTI+2	; (5.2) Continue (back from the menu):
	BNE.S	V9KeepCon		; the VDP keeps R#25-27 and SCREEN 5 its
	CLR.B	V9R25			; layout state, as a real MSX does. Only
	CLR.B	V9R26			; power on and reset clear them (F-1 Spirit
	CLR.B	V9R27			; 3D Special sets R#25 once: after a menu
	SF	V9Scr5			; visit its text came up garbled and the
	SF	V9R26Used			; (4.1.2) race showed page 1, a flat green
	SF	V9Fm32Ok		; band).
	SF	V9Fm32
V9KeepCon:
	BCLR	#2,DVDPS1(A3)			; Desactivaci�n modo MSX2+
	CMP.B	#2,DirPrefs+$10
	BLT.S	NOES2Plus
	ST	V9958On
	BSET	#2,DVDPS1(A3)			; Activaci�n modo MSX2+
NOES2Plus:
; ------------------------------------<=

; ------------------------------------> Actualiza Paleta de colores SPR2
;	CLR.W	$DFF104
;	LEA	CEROS,A0
;	BTST	#1,DVDP8(A3)
;	BNE.S	ActSprCol
;	MOVE.W	#$003F,$DFF104
;	LEA	MSX2Pal+2,A0
;ActSprCol:
;	LEA	$DFF1A0+2,A4
;	MOVE.W	(A0)+,(A4)+
;	REPT	7
;	MOVE.L	(A0)+,(A4)+
;	ENDR
; ------------------------------------<

	BSR	DATOSINIT

; ----------------------------------


; ---------------------------------------=> Actualiza Slots de Cartuchos.

	LEA	REGS,A3

	CMP.L	#Bucle,DirConti+2		; �Power ON?
	BEQ.S	Slt1EsPowerOn

	TST.B	Slot1Cart			; �Insertado un cartucho?
	BNE.S	Slt1EsPowerOn

	MOVE.L	CheckIdS1Old,D0			; �El mismo Cartucho?
	CMP.L	CheckIdS1,D0
	BEQ	NoSlot1Cart

Slt1EsPowerOn:
	MOVE.L	CheckIdS1,CheckIdS1Old		; (6.2) At power on too: the first
						; Continue put every bank back to
						; its power-on one.
	SF	Slot1Cart
	JSR	SccPon				; (6.3) The SCC's page and waves.
	CLR.L	SramR				; (4.4) The SRAM banks: ROM again.
	MOVE.L	#SCCKO-$8000,SLOT1+20		; (6.2) (SramWP2, SramWP3)
	MOVE.L	#SCCKO-$8000,SubSLOT1+20
	BTST	#5,DA8(A3)			; and the page itself, if it shows Slot 1
	BNE.S	Slt1WPNo			; (another cartridge, then Continue).
	BTST	#4,DA8(A3)
	BEQ.S	Slt1WPNo
	MOVE.L	#SCCKO-$8000,PagWrite+16(A3)
	MOVE.L	#SCCKO-$8000,PagWrite+20(A3)
Slt1WPNo:

;-;	MOVE.L	#NOMEM-$0000,SLOT1		; Para P�gina 0
;-;	MOVE.L	#NOMEM-$0000,SubSLOT1		; Para P�gina 0

	MOVE.L	#NOMEM-$4000,SLOT1+8
	MOVE.L	#NOMEM-$8000,SLOT1+16
	MOVE.L	#NOMEM-$4000,SubSLOT1+8
	MOVE.L	#NOMEM-$8000,SubSLOT1+16
	MOVE.L	#NOMEM-$0000,SLOT1+0		; Pages 0 and 3: linear carts.
	MOVE.L	#NOMEM-$C000,SLOT1+24
	MOVE.L	#NOMEM-$0000,SubSLOT1+0
	MOVE.L	#NOMEM-$C000,SubSLOT1+24

	TST.L	BucCartS1			; �Hay cartucho en Slot 1?
	BEQ	NoSlot1Cart

	MOVE.L	DirCartS1,A0			; Linear 48/64Kb cart from &H0000:
	MiraLin	A0,BucCartS1,D0		; 8Kb page k is at base+k*$2080,
	BEQ.S	NoLinealS1			; so page p (16Kb) is base+p*$100.
	ADD.W	#$0080,A0
	MOVE.L	A0,MapROMBase1(A3)
	MOVE.L	A0,SLOT1+0
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT1+0
	ADD.W	#$80,A0
	MOVE.L	A0,SLOT1+8
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT1+8
	ADD.W	#$80,A0
	MOVE.L	A0,SLOT1+16
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT1+16
	CMP.W	#4,D0				; 64Kb: page 3 too.
	BNE	NoSlot1Cart
	ADD.W	#$80,A0
	MOVE.L	A0,SLOT1+24
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT1+24
	BRA	NoSlot1Cart
NoLinealS1:

	CMP.L	#($2080*3+$80),BucCartS1	; �Es de 16Kb? (menor de 24Kb)
	BCC	EsMegaROMS1

	MOVE.L	DirCartS1,A0			; Pone Cartucho de 16Kb
	ADD.W	#$0080,A0
	MOVE.L	A0,MapROMBase1(A3)

;-;	LEA	SLOT1,A1		; Para P�gina 0
;-;	LEA	SubSLOT1,A2		; Para P�gina 0
;-;	BFTST	(A0){24:2}		; Para P�gina 0
;-;	BEQ.S	PonCarConS1		; Para P�gina 0

	LEA	SLOT1+8,A1
	LEA	SubSLOT1+8,A2
	SUB.W	#$4000,A0
	TST.B	$4003(A0)			; �En p�gina 1 o 2?
	BPL.S	PonCarConS1
	LEA	SLOT1+16,A1
	LEA	SubSLOT1+16,A2
	SUB.W	#$4000,A0
PonCarConS1:
	MOVE.L	A0,(A1)
	ADD.W	#$0080,A0
	MOVE.L	A0,(A2)

	BRA	NoSlot1Cart			; (4.5: .S out of range)

EsMegaROMS1:
	MOVE.L	DirCartS1,A0			; Pone Cartucho de 32Kb o m�s.
	ADD.W	#$0080,A0
	MOVE.L	A0,MapROMBase1(A3)
	SUB.W	#$4000,A0
	MOVE.L	A0,SLOT1+8
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT1+8
	ADD.W	#$80,A0
	MOVE.L	A0,SLOT1+16
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT1+16
	CMP.B	#7,DirPrefs+$76			; (4.5) R-Type mapper: 4000h-7FFFh is
	BNE.S	NoRTypeS1			; bank 17h (or the last bank of a
	MOVE.L	DirCartS1,A0			; smaller ROM), 8000h-BFFFh bank 0, as
	ADD.W	#$0080,A0			; openMSX's RomRType at reset.
	LEA	-$8000(A0),A1
	MOVE.L	A1,SLOT1+16
	LEA	-$8000+$80(A0),A1
	MOVE.L	A1,SubSLOT1+16
	MOVEQ	#$17,D0
	CMP.W	PagCartS1,D0
	BCS.S	RTypS1a
	MOVE.W	PagCartS1,D0
	SUBQ.W	#1,D0
RTypS1a:
	MULU	#$4100,D0
	ADD.L	D0,A0
	SUB.W	#$4000,A0
	MOVE.L	A0,SLOT1+8
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT1+8
NoRTypeS1:
	CMP.B	#8,DirPrefs+$76		; (5.2) ASCII16-X: the first bank also
	BNE.S	NoAsxS1			; at C000h-FFFFh, the second (bank 1 at
	MOVE.L	MapROMBase1(A3),A0	; reset) at 0000h-3FFFh, as the
	MOVE.L	A0,A1			; cartridge decodes all four pages.
	SUB.L	#$C000,A1
	MOVE.L	A1,SLOT1+24
	ADD.W	#$80,A1
	MOVE.L	A1,SubSLOT1+24
	LEA	$4100(A0),A1
	MOVE.L	A1,SLOT1+0
	ADD.W	#$80,A1
	MOVE.L	A1,SubSLOT1+0
	MOVE.L	A0,AxB1			; (5.3) The flash chip at reset: banks 0
	LEA	$4100(A0),A1		; and 1, reading the array
	MOVE.L	A1,AxB2			; (AmiMSX_Asx_v5.asm).
	MOVE.L	#1,AxN1			; (AxN1 0, AxN2 1)
	CLR.L	AxMode			; (AxCmd, AxMore, AxOdd too)
NoAsxS1:
	CMP.B	#9,DirPrefs+$76		; (5.4) NEO-16: segment 0 in pages 0-2
	BNE.S	NoNeoS1			; at reset (page 1 is already); page 3
	MOVE.L	MapROMBase1(A3),A0	; stays empty (FFh).
	MOVE.L	A0,SLOT1+0
	LEA	$80(A0),A1
	MOVE.L	A1,SubSLOT1+0
	LEA	-$8000(A0),A1
	MOVE.L	A1,SLOT1+16
	LEA	-$8000+$80(A0),A1
	MOVE.L	A1,SubSLOT1+16
	CLR.L	NeoSg1
	CLR.W	NeoSg1+4
NoNeoS1:

NoSlot1Cart:
; (4.6) Slot 1 empty: the user's MSX-Music ROM (MMusLoad), page 1, with Sound
; chip FM. Read only there, as on the real machine: the driver stays whole
; whatever the game does with its RAM.
	TST.L	BucCartS1
	BNE.S	NoMMusS1
	MOVE.L	#NOMEM-$4000,D0
	IFND	NO_PACSRAM
	TST.B	PacCart			; (5.3) not with an FM-PAC cartridge.
	BNE.S	MMusS1Put
	ENDC
	TST.B	FMXOn
	BEQ.S	MMusS1Put
	TST.B	MMusOK
	BEQ.S	MMusS1Put
	MOVE.L	#MMusic-$4000,D0
MMusS1Put:
	MOVE.L	D0,SLOT1+8
	MOVE.L	D0,SubSLOT1+8
NoMMusS1:
; ===

	CMP.B	#2,DIRPREFS+$65			; �Disk ROM?
	BNE	NoSlot2Cart


	CMP.L	#Bucle,DirConti+2		; �Power ON?
	BEQ.S	Slt2EsPowerOn

	TST.B	Slot2Cart			; �Insertado un cartucho?
	BNE.S	Slt2EsPowerOn

	MOVE.L	CheckIdS2Old,D0			; �El mismo Cartucho?
	CMP.L	CheckIdS2,D0
	BEQ	NoSlot2Cart

Slt2EsPowerOn:
	MOVE.L	CheckIdS2,CheckIdS2Old		; (6.2) (as Slot 1)
	SF	Slot2Cart
	CLR.L	SccSrc				; (6.3)

	MOVE.L	#NOMEM-$4000,SLOT2+8
	MOVE.L	#NOMEM-$8000,SLOT2+16
	MOVE.L	#NOMEM-$4000,SubSLOT2+8
	MOVE.L	#NOMEM-$8000,SubSLOT2+16
	MOVE.L	#NOMEM-$C000,SLOT2+24		; Page 3: linear carts.
	MOVE.L	#NOMEM-$C000,SubSLOT2+24

	TST.L	BucCartS2			; �Hay Cartucho en Slot 2?
	BEQ	NoSlot2Cart

	MOVE.L	DirCartS2,A0			; Linear 48/64Kb cart from &H0000,
	MiraLin	A0,BucCartS2,D0		; pages 1-3 only: page 0 of Slot 2
	BEQ.S	NoLinealS2			; is the MSX2 SUB-ROM. (See Slot 1)
	ADD.W	#$0080,A0
	MOVE.L	A0,MapROMBase2(A3)
	ADD.W	#$100,A0
	MOVE.L	A0,SLOT2+8
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT2+8
	ADD.W	#$80,A0
	MOVE.L	A0,SLOT2+16
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT2+16
	CMP.W	#4,D0				; 64Kb: page 3 too.
	BNE	NoSlot2Cart
	ADD.W	#$80,A0
	MOVE.L	A0,SLOT2+24
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT2+24
	BRA	NoSlot2Cart
NoLinealS2:

	CMP.L	#($2080*3+$80),BucCartS2	; �Es de 16Kb? (menor de 24Kb)
	BCC	EsMegaROMS2

	MOVE.L	DirCartS2,A0			; Pone Cartucho de 16Kb
	ADD.W	#$0080,A0
	MOVE.L	A0,MapROMBase2(A3)

	LEA	SLOT2+8,A1
	LEA	SubSLOT2+8,A2
	SUB.W	#$4000,A0
	TST.B	$4003(A0)			; �En p�gina 1 o 2?
	BPL.S	PonCarConS2
	LEA	SLOT2+16,A1
	LEA	SubSLOT2+16,A2
	SUB.W	#$4000,A0
PonCarConS2:
	MOVE.L	A0,(A1)
	ADD.W	#$0080,A0
	MOVE.L	A0,(A2)

	BRA	NoSlot2Cart			; (4.5: .S out of range)

EsMegaROMS2:
	MOVE.L	DirCartS2,A0
	ADD.W	#$0080,A0
	MOVE.L	A0,MapROMBase2(A3)
	SUB.W	#$4000,A0
	MOVE.L	A0,SLOT2+8
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT2+8
	ADD.W	#$80,A0
	MOVE.L	A0,SLOT2+16
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT2+16
	CMP.B	#7,DirPrefs+$77			; (4.5) R-Type mapper: 4000h-7FFFh is
	BNE.S	NoRTypeS2			; bank 17h (or the last bank of a
	MOVE.L	DirCartS2,A0			; smaller ROM), 8000h-BFFFh bank 0, as
	ADD.W	#$0080,A0			; openMSX's RomRType at reset.
	LEA	-$8000(A0),A1
	MOVE.L	A1,SLOT2+16
	LEA	-$8000+$80(A0),A1
	MOVE.L	A1,SubSLOT2+16
	MOVEQ	#$17,D0
	CMP.W	PagCartS2,D0
	BCS.S	RTypS2a
	MOVE.W	PagCartS2,D0
	SUBQ.W	#1,D0
RTypS2a:
	MULU	#$4100,D0
	ADD.L	D0,A0
	SUB.W	#$4000,A0
	MOVE.L	A0,SLOT2+8
	ADD.W	#$80,A0
	MOVE.L	A0,SubSLOT2+8
NoRTypeS2:
	CMP.B	#8,DirPrefs+$77		; (5.2) ASCII16-X: the first bank also
	BNE.S	NoAsxS2			; at C000h-FFFFh, the second (bank 1 at
	MOVE.L	MapROMBase2(A3),A0	; reset) at 0000h-3FFFh, as the
	MOVE.L	A0,A1			; cartridge decodes all four pages.
	SUB.L	#$C000,A1
	MOVE.L	A1,SLOT2+24
	ADD.W	#$80,A1
	MOVE.L	A1,SubSLOT2+24
	LEA	$4100(A0),A1
	MOVE.L	A1,SLOT2+0
	ADD.W	#$80,A1
	MOVE.L	A1,SubSLOT2+0
NoAsxS2:
	CMP.B	#9,DirPrefs+$77		; (5.4) NEO-16 (see Slot 1)
	BNE.S	NoNeoS2
	MOVE.L	MapROMBase2(A3),A0
	MOVE.L	A0,SLOT2+0
	LEA	$80(A0),A1
	MOVE.L	A1,SubSLOT2+0
	LEA	-$8000(A0),A1
	MOVE.L	A1,SLOT2+16
	LEA	-$8000+$80(A0),A1
	MOVE.L	A1,SubSLOT2+16
	CLR.L	NeoSg2
	CLR.W	NeoSg2+4
NoNeoS2:

NoSlot2Cart:

; ---------------------------------------<=

; ---------------------------------------=> Pone Mappers de Slot 1 y 2.

	MOVEQ	#0,D0
	MOVE.B	DirPrefs+$76,D0		; Tipo de Mapper Para Slot 1
	LSL.W	#5,D0
	LEA	(Mapper0,D0.W),A0

	CMP.L	#($2080*5),BucCartS1	; �Es mayor de 40Kb?
	BCS.S	StdMappS1
	MOVE.L	A0,A1
	MOVE.L	DirCartS1,A0
	MiraLin	A0,BucCartS1,D0
	MOVE.L	A1,A0
	BEQ.S	NoStdMappS1
StdMappS1:
	LEA	Mapper0,A0
NoStdMappS1:

	MOVE.W	PagCartS1,D0		; Pone N� de P�ginas en Slot 1

	IFEQ	Key_ON
	MOVE.L	([KeyBase.W,PC],$14.w),A1
	JSR	(A1)				; Salto a Key
	ELSEIF

	MOVE.W	D0,NumROM2		; 16Kb banks (see BankNum)
	MOVE.W	D0,D1
	ADD.W	D1,D1
	MOVE.W	D1,NumROM		; 8Kb banks
	MOVE.W	D0,D1
	SUBQ.W	#$1,D1
	MOVE.W	D1,MaskROM2(A3)
	LSL.W	#1,D0
	SUBQ.W	#$1,D0
	CMP.W	#$FF,D0			; 8Kb banks reach 2Mb at most, and the
	BLS.S	MaskOkS1			; bank byte is read with MOVE.B.
	MOVE.W	#$FF,D0
MaskOkS1:
	MOVE.W	D0,MaskROM(A3)

	TST.B	SramKind		; (4.4) Cartridge SRAM (SramLoad): the
	BEQ.S	MapS1Go			; SRAM tables, if the mapper is the
	BTST	#2,SramKind		; cartridge's type.
	BNE.S	MapS1S6
	CMP.L	#Mapper3,A0
	BNE.S	MapS1Go
	LEA	Mapper3S,A0
	BTST	#1,SramKind		; (6.2) 8 KB: no mirrors to keep.
	BEQ.S	MapS1Go
	LEA	Mapper3T,A0
	BRA.S	MapS1Go
MapS1S6:CMP.L	#Mapper4,A0
	BNE.S	MapS1Go
	LEA	Mapper4S,A0
	BTST	#1,SramKind
	BEQ.S	MapS1Go
	LEA	Mapper4T,A0
MapS1Go:
	LEA	$660(A3),A1		; Mapper en Slot 1
	REPT	8
	MOVE.L	(A0)+,(A1)+
	ENDR

	ENDC
; -=-=-

	MOVEQ	#0,D0
	MOVE.B	DirPrefs+$77,D0		; Tipo de Mapper Para Slot 2
	LSL.W	#5,D0
	LEA	(Mapper0b,D0.W),A0

	CMP.B	#2,DIRPREFS+$65		; �Disk ROM = None?
	BEQ.S	PonMapper

	LEA	Mapper0b,A0
PonMapper:
	CMP.L	#($2080*5),BucCartS2	; �Es mayor de 40Kb?
	BCS.S	StdMappS2
	MOVE.L	A0,A1
	MOVE.L	DirCartS2,A0
	MiraLin	A0,BucCartS2,D0
	MOVE.L	A1,A0
	BEQ.S	NoStdMappS2
StdMappS2:
	LEA	Mapper0b,A0
NoStdMappS2:

	MOVE.W	PagCartS2,D0		; Pone N� de P�ginas en Slot 2

	IFEQ	Key_ON
	MOVE.L	([KeyBase.W,PC],$18.w),A1
	JSR	(A1)				; Salto a Key
	ELSEIF

	MOVE.W	D0,NumROM4		; 16Kb banks (see BankNum)
	MOVE.W	D0,D1
	ADD.W	D1,D1
	MOVE.W	D1,NumROM3		; 8Kb banks
	MOVE.W	D0,D1
	SUBQ.W	#$1,D1
	MOVE.W	D1,MaskROM4(A3)
	LSL.W	#1,D0
	SUBQ.W	#$1,D0
	CMP.W	#$FF,D0			; 8Kb banks reach 2Mb at most, and the
	BLS.S	MaskOkS2			; bank byte is read with MOVE.B.
	MOVE.W	#$FF,D0
MaskOkS2:
	MOVE.W	D0,MaskROM3(A3)


	LEA	$680(A3),A1		; Mapper en Slot 2
	REPT	8
	MOVE.L	(A0)+,(A1)+
	ENDR

	ENDC
	JSR	SrBlkOn			; (6.3) LDIR... for an SCC cartridge.
	IFND	NO_PACSRAM
	JSR	PacSlot			; (5.3) the FM-PAC slot's page 1 and writes.
	ENDC
	IFND	NOFDC
	JSR	FdcSetup			; (5.6) the WD2793 in slot 2
	ENDC
; ---------------------------------------<=

; ---------------------------------------=> Refresca 'Restas' para Mapeaci�n.
	IFEQ	Key_ON
	MOVE.L	KeyBase(PC),A0
	JSR	([A0,$1C.w])			; Salto a Key
	ELSEIF

	LEA	SLOTS(A3),A0
	LEA	SLOTSR(A3),A1
	MOVE.W	#(4*4)-1,D0
BUCSL:
	MOVE.W	2(A0),(A1)+
	ADDQ	#8,A0
	DBF	D0,BUCSL


	LEA	SUBSLOTS(A3),A0
	LEA	SUBSLOTSR(A3),A1
	MOVE.W	#(4*4)-1,D0
BUCSLS:
	MOVE.W	2(A0),(A1)+
	ADDQ	#8,A0
	DBF	D0,BUCSLS

	ENDC
; ---------------------------------------<=


; ---------------------------------------=> Power ON  Zilog Z-80A Processor.
	IFD	AHI
	JSR	AhiStart		; (AHI) SaStart (task stack: A7 is still one)
	ENDC
Z80A:
	LEA	DEBUG,A0
	MOVEM.L	(A0),D0-D7/A0-A7
	LEA	REGS,A3 	;  Tabla de datos y Punteros instrucciones Z-80A. 

	CMP.L	#BUCLE,DIRCONTI+2
	BNE	CONTINUAR2

	LEA	RESTA0(A3),A7
	LEA	DIRVRAM,A2	;  VPC=0000 (VRAM)
	MOVE.L	SLOT0,A5	;  PC=0000 (Slot 0)
	LEA	NORAM,A6	;  SP=0000
	MOVEQ	#0,D0		;  SP Pila
	MOVEQ	#0,D1		;  (Usar solo en .w)
	MOVEQ	#0,D2		;  (Usar solo en .b)
	MOVE.L	#$0100,D2	;  (Truco para DEC/DJNZ)
	MOVEQ	#0,D3		;  F=00   (Flags/CCR)
	MOVEQ	#0,D4		;  HL=0000
	MOVEQ	#0,D5		;  BC=0000
	MOVEQ	#0,D6		;  DE=0000
	MOVEQ	#0,D7		;  A=00   (Acumulador)
	SUB.L	A0,A0		;  IX=0000
	SUB.L	A1,A1		;  IY=0000
	SUB.L	A4,A4		;  (Uso libre)
CONTINUAR2:
; ----------------------------------

; ----------------------------------
	IFD	AHI
	MOVE.W	AhiIRClr,$DFF09C
	ELSE
	MOVE.W	#$7FFF,$DFF09C
	ENDC
	NOP
EsperaInt0:
	BTST	#$05,$DFF01F
	BEQ.S	EsperaInt0
	NOP
	IFD	AHI
	MOVE.W	AhiIRClr,$DFF09C
	ELSE
	MOVE.W	#$7FFF,$DFF09C
	ENDC
	NOP
EsperaInt1:
	BTST	#$05,$DFF01F
	BEQ.S	EsperaInt1
	NOP
	IFD	AHI
	MOVE.W	AhiIRClr,$DFF09C
	ELSE
	MOVE.W	#$7FFF,$DFF09C
	ENDC
	NOP
EsperaInt2:
	BTST	#$05,$DFF01F
	BEQ.S	EsperaInt2
	NOP
	NOP
	IFD	AHI
	MOVE.W	AhiIRClr,$DFF09C
	ELSE
	MOVE.W	#$7FFF,$DFF09C
	ENDC
	NOP
	NOP
; ----------------------------------
	NOP
;	NOP
;	MOVE.W	#$0FFF,$DFF098		; Colisi�n de sprites.
;	NOP
;	MOVE.W	#$0000,$DFF10C
;	NOP
	NOP
; ----------------------------------
	MOVEM.L	D1/D2,ClrKeyBuf

	MOVE.W	#4,D1
	OR.B	#$40,$BFEE01		; CIAA Libre
TRETARDO0:
	MOVE.B	$DFF006,D2
TRETARDOB0:
	CMP.B	$DFF006,D2
	BEQ.S	TRETARDOB0
	DBF	D1,TRETARDO0
	AND.B	#$BF,$BFEE01		; CIAA Libre

	MOVEM.L	ClrKeyBuf(PC),D1/D2

	NOP
	NOP
	SF	$BFEC01
	NOP
	NOP
; ----------------------------------

	IFD	AHI
	MOVE.W	AhiIEPlay,$DFF09A	; (AHI: $E034, StThaw's mask for $C030)
	ELSE
	MOVE.W	#$C030,$DFF09A
	ENDC

	MOVE.B	(A5)+,D2
	JMP	MiraInter

; ----------------------------------
	CNOP	0,8
ClrKeyBuf:
	DS.L	3
; ----------------------------------


	CNOP	0,8
	DC.B	"RAFY"
BUCLE:
	MOVE.B	(A5)+,D2
	IFD	CENSUS
	IFD	ZPCHIST
	MOVE.L	D1,ZPHSave
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	SUBQ.W	#1,D1
	LSR.W	#2,D1
	ADDQ.L	#1,(PerfPCBuf,D1.W*4)
	MOVE.L	ZPHSave,D1
	ELSE
	ADDQ.L	#1,(PerfPCBuf-$400,D2.W*4)
	ENDC
	ENDC
	JMP	([A3,D2.W*8])

	CNOP	0,8
	DC.B	"RAFY"
NOCO:
	IFD	R8SITE
	R8SUB	4,1,D1			; (turbo R) the R800: 1
	ELSEIF
	SUBQ.W	#4,(A3)			; (4.0) the prefix is a 4-cycle NOP (was 0)
	ENDC
	MOVE.B	-1(A5),D2
	JMP	([A3,D2.W*8])

	CNOP	0,8
	DC.B	"RAFY"
NADA:
;	JMP	SALIR
;	MOVE.W	#$0F0,$DFF180
	MOVE.B	(A5)+,D2
	IFD	CENSUS
	IFD	ZPCHIST
	MOVE.L	D1,ZPHSave
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	SUBQ.W	#1,D1
	LSR.W	#2,D1
	ADDQ.L	#1,(PerfPCBuf,D1.W*4)
	MOVE.L	ZPHSave,D1
	ELSE
	ADDQ.L	#1,(PerfPCBuf-$400,D2.W*4)
	ENDC
	ENDC
	JMP	([A3,D2.W*8])

; -----------------------------------------

; -----------------------------------------
	CNOP	0,8
DATOSINIT:
	MOVE.L	A6,-(SP)
	LEA	$DFF000,A6

	FILTOFF			; Datos Musica.
	TST.B	PrefFilter		; (4.0) Audio filter on.
	BEQ.S	DatFiltX
	BCLR	#1,$BFE001
DatFiltX:

	TST.B	SFXCHIP
	BNE.S	ESSCC1

	MOVE.L	#ONDA,$A0(A6)
	MOVE.L	#ONDA,$B0(A6)
	MOVE.L	#ONDA,$C0(A6)
	MOVE.L	#ONDA,$D0(A6)

	MOVE.W	#1,$A4(A6)
	MOVE.W	#1,$B4(A6)
	MOVE.W	#1,$C4(A6)
	MOVE.W	#1,$D4(A6)

	MOVE.W	#1,$D6(A6)

	MOVE.W	#0,$A8(A6)
	MOVE.W	#0,$B8(A6)
	MOVE.W	#0,$C8(A6)
	MOVE.W	#0,$D8(A6)

	MOVE.W	#$800F,$DFF096

	TST.B	FMXOn			; (4.0) FMX restarts channel 3 next frame.
	BNE.S	DatIniFX
	TST.B	FMXPsg			; (5.4) (and the mix of Sound PSG)
	BEQ.S	DatIniNF
DatIniFX:
	SF	FMXSync
DatIniNF:
	MOVE.L	(SP)+,A6
	RTS
; ------------------------------
	CNOP	0,8
ESSCC1:
	MOVE.L	#SCCKO+$1800,$A0(A6)	; Datos SCC.
	MOVE.L	#SCCKO+$1820,$B0(A6)
	MOVE.L	#SCCKO+$1840,$C0(A6)
	MOVE.L	#SCCKO+$1860,$D0(A6)

	MOVE.W	#16,$A4(A6)
	MOVE.W	#16,$B4(A6)
	MOVE.W	#16,$C4(A6)
	MOVE.W	#16,$D4(A6)

	MOVE.W	#1,$A6(A6)
	MOVE.W	#1,$B6(A6)
	MOVE.W	#1,$C6(A6)
	MOVE.W	#1,$D6(A6)

	MOVE.W	#0,$A8(A6)
	MOVE.W	#0,$B8(A6)
	MOVE.W	#0,$C8(A6)
	MOVE.W	#0,$D8(A6)

	MOVE.W	#$800F,$DFF096
	IFD	SCCMIX
	TST.B	FMXMixOn		; (SCCMIX) SCC with the Sound mix: FMXFrame
	BEQ.S	DatIniSc		; restarts the four channels next frame.
	SF	FMXSync
DatIniSc:
	ENDC

	MOVE.L	(SP)+,A6
	RTS
; ------------------------------



; ------------------------------------------------ ;


;	/------------------------------------------------------\
;	|  Z-80A & R-800  Macros v4.0  Por Juan Antonio G�mez  |
;	\------------------------------------------------------/

;	D0 = Pila y Gfx.		A0 = IX.
;	D1 = Uso libre en .w		A1 = IY.
;	D2 = $01xx.w (Usar en .b)	A2 = VPC (VRAM)
;	D3 = CCF de Amiga. (F y F')	A3 = Datos y Punteros.
;	D4 = HL	(.w)			A4 = Uso libre.
;	D5 = BC	(.w)			A5 = PC (Actual)
;	D6 = DE	(.w)			A6 = SP (Actual)
;	D7 = A y A' (Swap) (.b)		A7 = Punteros paginaci�n.

;	ANA:  en (A3)
	
NOINT:	MACRO
;	MOVE.W	#$0030,$DFF09A
	ENDM

SIINT:	MACRO
;	TST.B	ModoTraza(A3)
;	BNE.S	\@
;	MOVE.W	#$8030,$DFF09A
;\@:
	ENDM


NOINT2:	MACRO
;	MOVE.W	#$0034,$DFF09A
	ENDM

SIINT2:	MACRO
;	TST.B	ModoTraza(A3)
;	BNE.S	\@
;	MOVE.W	#$8034,$DFF09A
;\@:
	ENDM


CogePag:MACRO
	MOVE.L	\1,\2
	IFC	"D1","\1"
	LSR.W	#8,D1
	LSR.B	#5,D1
	ELSEIF
	BFEXTU	\1{16:3},D1
	ENDC
	ADD.L	PagRead(A3,D1.W*4),\2
	ENDM

CogePag2:MACRO
	IFC	"D1","\1"
	LSR.W	#8,D1
	LSR.B	#5,D1
	ELSEIF
	BFEXTU	\1{16:3},D1
	ENDC
	ADD.L	PagRead(A3,D1.W*4),\2
	ENDM

CogePagI:MACRO
	ADD.W	\1,D1
	MOVE.L	D1,\2
	LSR.W	#8,D1
	LSR.B	#5,D1
	ADD.L	PagRead(A3,D1.W*4),\2
	ENDM

CogePagE:MACRO
	MOVE.L	\1,\2
	IFC	"D1","\1"
	LSR.W	#8,D1
	LSR.B	#5,D1
	ELSEIF
	BFEXTU	\1{16:3},D1
	ENDC
	ADD.L	PagWrite(A3,D1.W*4),\2
	ENDM

; Stack pointer (A6) for Z80 address \1 (like CogePagE): the page's write
; pointer, except for ROM, where it is the read pointer so POP/RET can read
; tables in ROM ("LD SP,table / RET" dispatch: Godzilla Balls reset there, as
; the write side of ROM is the NORAM dummy). Unmapped pages keep the write
; pointer so a push can never corrupt NOMEM. Trashes D1/A4, no stack.
CogePagS:	MACRO
	MOVE.L	\1,\2
	IFC	"D1","\1"
	LSR.W	#8,D1
	LSR.B	#5,D1
	ELSEIF
	BFEXTU	\1{16:3},D1
	ENDC
	MOVE.L	PagRead(A3,D1.W*4),A4
	CMP.L	PagWrite(A3,D1.W*4),A4
	BEQ.S	\@W			; RAM: read = write.
	AND.L	#6,D1
	LSL.L	#8,D1
	LSL.L	#5,D1			; Base of the 16Kb page.
	ADD.L	D1,A4
	CMP.L	#NOMEM,A4
	BEQ.S	\@U			; Unmapped.
	SUB.L	D1,A4
	ADD.L	A4,\2			; ROM: read pointer.
	BRA.S	\@F
\@U:	MOVE.W	\2,D1
	LSR.W	#8,D1
	LSR.B	#5,D1
\@W:	ADD.L	PagWrite(A3,D1.W*4),\2
\@F:
	ENDM

CogePagE2:MACRO
	IFC	"D1","\1"
	LSR.W	#8,D1
	LSR.B	#5,D1
	ELSEIF
	BFEXTU	\1{16:3},D1
	ENDC
	ADD.L	PagWrite(A3,D1.W*4),\2
	ENDM

CogePagIE:MACRO
	ADD.W	\1,D1
	MOVE.L	D1,\2
	LSR.W	#8,D1
	LSR.B	#5,D1
	ADD.L	PagWrite(A3,D1.W*4),\2
	ENDM


PARDAAS:MACRO
	MOVE.B	D7,DatDAA(A3)
	ENDM

PARDAAR:MACRO
	MOVE.B	D7,DatDAA(A3)
	ENDM

IInsBuc:MACRO
;	ST	DInsBuc(A3)
;	TST.B	ModoTraza(A3)
;	BEQ.S	\@
;	TRAP	#1
;\@:
	ENDM

FInsBuc:MACRO
;	SF	DInsBuc(A3)
;	TST.B	ModoTraza(A3)
;	BEQ.S	\@
;	TRAP	#2
;\@:
	ENDM

Otra:	MACRO				; (T-states + the M1 wait, see HPeriod)
	MOVE.B	(A5)+,D2
	IFD	CENSUS			; (opcode census, PERF: PerfPCBuf[0-255])
	IFD	ZPCHIST
	MOVE.L	D1,ZPHSave
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	SUBQ.W	#1,D1
	LSR.W	#2,D1
	ADDQ.L	#1,(PerfPCBuf,D1.W*4)
	MOVE.L	ZPHSave,D1
	ELSE
	ADDQ.L	#1,(PerfPCBuf-$400,D2.W*4)
	ENDC
	ENDC
	IFD	R8SITE			; (turbo R) the cost for the running CPU:
	IFC	"\2",""			; the R800's from r800cost.i, or \2
	MOVE.W	R8CostO+2*R8NO,D1	; * Resta Cycles * R8O
	SUB.W	D1,(A3)
	R8OREC	\1+1
	ELSEIF
	R8SUB	\1+1,\2,D1		; * Resta Cycles * R8H
	ENDC
	ELSEIF
	IFNE	(\1+1)>(8)
	IFC	"\2",""
	SUB.W	#(\1+1),(A3)			; * Resta Cycles * R8O
	ELSEIF
	SUB.W	#(\1+1),(A3)			; * Resta Cycles * R8H
	ENDC
	ELSEIF
	IFC	"\2",""
	SUBQ.W	#(\1+1),(A3)			; * Resta Cycles * R8O
	ELSEIF
	SUBQ.W	#(\1+1),(A3)			; * Resta Cycles * R8H
	ENDC
	ENDC
	ENDC
	BMI.S	\@Buc
	JMP	([A3,D2.W*8])
\@Buc:	JMP	(MiraInter-Regs.W,A3)
	CNOP	0,HALIGN
	ENDM

Otra2:	MACRO
	MOVE.B	(A5)+,D2
	IFD	CENSUS			; (opcode census, PERF: PerfPCBuf[0-255])
	IFD	ZPCHIST
	MOVE.L	D1,ZPHSave
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	SUBQ.W	#1,D1
	LSR.W	#2,D1
	ADDQ.L	#1,(PerfPCBuf,D1.W*4)
	MOVE.L	ZPHSave,D1
	ELSE
	ADDQ.L	#1,(PerfPCBuf-$400,D2.W*4)
	ENDC
	ENDC
	JMP	([A3,D2.W*8])
	CNOP	0,HALIGN
	ENDM

OtraEI:	MACRO
	MOVE.B	(A5)+,D2
	IFD	CENSUS			; (opcode census, PERF: PerfPCBuf[0-255])
	IFD	ZPCHIST
	MOVE.L	D1,ZPHSave
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	SUBQ.W	#1,D1
	LSR.W	#2,D1
	ADDQ.L	#1,(PerfPCBuf,D1.W*4)
	MOVE.L	ZPHSave,D1
	ELSE
	ADDQ.L	#1,(PerfPCBuf-$400,D2.W*4)
	ENDC
	ENDC
	IFD	R8SITE
	MOVE.W	R8CostO+2*R8NO,D1	; * Resta Cycles * R8O
	SUB.W	D1,(A3)
	R8OREC	\1+1
	ELSEIF
	SUBQ.W	#(\1+1),(A3)			; * Resta Cycles * R8O
	ENDC
	JMP	([A3,D2.W*8])
	CNOP	0,HALIGN
	ENDM


OtraT:	MACRO
	MOVE.W	CCR,D3
	Otra	\1,\2
	ENDM

OtraC:	MACRO
	ROXL.B	#1,D3
	Otra	\1,\2
	ENDM

OtraC2:	MACRO
	BCC.S	\@
	OR.B	#$01,D3
	Otra	\1,\2
\@:
	AND.B	#$FE,D3
	Otra	\1,\2
	ENDM

OtraP:	MACRO
	MOVE.B	Flags_PAR(A3,D7.W*4),D3
	Otra	\1,\2
	ENDM

OtraDAA:MACRO				; (4.0) DAA: C from ABCD/SBCD, S Z and
	MOVE.W	CCR,D3			; P/V (parity) from the result. ABCD
	AND.B	#$01,D3			; leaves N and V undefined on a 68020+.
	OR.B	Flags_PAR(A3,D7.W*4),D3
	Otra	\1,\2
	ENDM

; (4.0) BIT n,r: Z and P/V from the bit (P/V = Z on a Z80), S clear; BIT 7:
; S = the bit. Only Z was set. H (set) and N (clear) are not modelled.
OtraB:	MACRO
	BEQ.S	\@
	AND.B	#$F1,D3			; bit set: S Z P/V clear
	Otra	\1,\2
\@:	AND.B	#$F1,D3
	OR.B	#$06,D3			; bit clear: Z and P/V set
	Otra	\1,\2
	ENDM

OtraB7:	MACRO
	BEQ.S	\@
	AND.B	#$F1,D3
	OR.B	#$08,D3			; bit 7 set: S set, Z P/V clear
	Otra	\1,\2
\@:	AND.B	#$F1,D3
	OR.B	#$06,D3
	Otra	\1,\2
	ENDM

OtraV:	MACRO
	BNE.S	\@
	AND.B	#$FD,D3
	Otra	\1,\2
\@:
	OR.B	#$02,D3
	Otra	\1,\2
	ENDM

OtraZ:	MACRO
	BEQ.S	\@
	AND.B	#$FB,D3
	Otra	\1,\2
\@:
	OR.B	#$04,D3
	Otra	\1,\2
	ENDM

PONF:	MACRO
	IFC	"S","\1"
	MOVE.B	D3,D1
	ELSEIF
	IFC	"X","\2"
	LSR.B	#1,D3
	OR.B	#$04,CCR
	ELSEIF
	IFC	"C","\1"
	LSR.B	#1,D3
	ENDC
	ENDC
	ENDC
	ENDM

PONS:	MACRO
	MOVE.W	CCR,D3
	BFINS	D1,D3{31:1}
	ENDM

OtraS:	MACRO
	PONS
	Otra	\1,\2
	ENDM

SUBBZ:	MACRO
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	\@
	AND.B	#$FB,D3
	BRA.S	\@2
	CNOP	0,4
\@:	OR.B	#$04,D3
\@2:
	MOVE.B	D2,D5
	ENDM

PonCCR:	MACRO
	IFC	"N","\1"
	Otra	\2		; NO guarda flags.
	ENDC
	IFC	"T","\1"
	OtraT	\2		; Guarda todos los flags.
	ENDC
	IFC	"S","\1"
	OtraS	\2		; Guarda flags SZV.
	ENDC
	IFC	"C","\1"
	OtraC	\2		; Guarda flag C.
	ENDC
	IFC	"Z","\1"
	OtraZ	\2		; Guarda flag Z.
	ENDC
	IFC	"P","\1"
	OtraP	\2		; Guarda flag P y dem�s.
	ENDC
	IFC	"B","\1"
	OtraB	\2		; BIT n, n < 7.
	ENDC
	IFC	"B7","\1"
	OtraB7	\2		; BIT 7.
	ENDC
	ENDM


CheckB:	MACRO
	CMP.L	Desbor+4(A7),A5
	BLE.S	\@NO
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,\1
\@NO:
	ENDM


CheckW:	MACRO
	CMP.L	Desbor+4(A7),A5
	BLE.S	\@NO
	ROR.W	#8,\1
	MOVE.B	\1,D2
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	TST.B	D1
	BEQ.S	\@M2
	SUBQ.W	#1,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.W	(A5)+,\1
	BRA.S	\@NO
	CNOP	0,4
\@M2:
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	D2,\1
	LSL.W	#8,\1
	MOVE.B	(A5)+,\1
\@NO:
	ENDM



; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------

;;		  \1    \2      \3    \4   \5     \6
;;	MIns	Instr,Destino,Origen,Modo,Flags,Ini.Flags

MIns:	MACRO

	IFC	"0","\4"		; Todo con registro bajos.
	PONF	\5,\6
	\1	\3,\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"0B","\4"		; Todo con registro bajos.
	PONF	\5,\6
	\1	\3,\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"1","\4"		; Registro alto con registro bajo.
	MOVE.W	\3,D1
	LSR.W	#8,D1
	PONF	\5,\6
	\1	D1,\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"2","\4"		; Todo con registros (HL,DE,BC)
	PONF	\5,\6
	\1	\3,\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"2I","\4"		; Todo con registros (IX,IY) 
	MOVE.W	\2,D1
	PONF	\5,\6			; * No modificar D1 *
	\1	\3,D1
	MOVE.L	D1,\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"3","\4"		; Registro (HL) con registro A.
	CogePag	\3,A4
	\1	(A4),\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"4","\4"		; Registros (IX,IY) con registro A.
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagI \3,A4
	\1	(A4),\2
	PonCCR	\5,\7			; Recoge Flags.
\@M:	CheckB	D1
	EXT.W	D1
	CogePagI \3,A4
	\1	(A4),\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"7","\4"		; Ins. DEC. registros Altos.
	MOVE.B	D3,D1
	MOVE.B	\2,D2
	\1	D2,\2
	MOVE.W	CCR,D3
	BFINS	D1,D3{31:1}
	MOVE.B	D2,\2
	Otra	\7
 	ENDC

	IFC	"7B","\4"		; Ins. INC registros Altos.
	MOVE.B	D3,D1
	\1	#$100,\2
	MOVE.W	CCR,D3
	BFINS	D3,D3{29:1}
	BFINS	D1,D3{31:1}
	Otra	\7
 	ENDC

	IFC	"8","\4"		; Para Ins. destino (HL)
	CogePagE \2,A4
	PONF	\5,\6
	\1	\3,(A4)
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"8I","\4"		; Para Ins. destino (HL)
	CogePagE \2,A4
	PONF	\5,\6
	\1	\3,(A4)
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"8Y","\4"		; Para Ins. destino (HL) Leer
	CogePag \2,A4
	PONF	\5,\6
	\1	\3,(A4)
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"9","\4"		; Para Ins. destino (IX,IY)
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagIE \2,A4
	PONF	\5,\6
	\1	\3,(A4)
	PonCCR	\5,\7			; Recoge Flags.
\@M:	CheckB	D1
	EXT.W	D1
	CogePagIE \2,A4
	PONF	\5,\6
	\1	\3,(A4)
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"9I","\4"		; Para Ins.de bits con destino (IX,IY)
	CogePagIE \2,A4
	PONF	\5,\6
	\1	\3,(A4)
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"9Y","\4"		; Para Ins.de bits con destino (IX,IY) Leer
	CogePagI \2,A4
	PONF	\5,\6
	\1	\3,(A4)
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"10","\4"		; Operaci�n de (N) en registro A.
	MOVE.B	(A5)+,D2
	BEQ.S	\@M
	PONF	\5,\6
	\1	D2,\2
	PonCCR	\5,\7			; Recoge Flags.
\@M:	CheckB	D2
	PONF	\5,\6
	\1	D2,\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"11","\4"		; (Modo no soportado de "3")
	CogePag	\3,A4			; Registro (HL) con registro A.
	MOVE.B	(A4),D2
	PONF	\5,\6
	\1	D2,\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	IFC	"12","\4"		; (Modo no soportado de "4")
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagI \3,A4
	MOVE.B	(A4),D2
	PONF	\5,\6
	\1	D2,\2
	PonCCR	\5,\7			; Recoge Flags.
\@M:	CheckB	D1
	EXT.W	D1
	CogePagI \3,A4
	MOVE.B	(A4),D2
	PONF	\5,\6
	\1	D2,\2
	PonCCR	\5,\7			; Recoge Flags.
	ENDC

	ENDM


; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------


MROT:	MACRO
	IFC	"2","\4"		; Rotaci�n con (HL)
	CogePagE \2,A4
	MOVE.B	(A4),D2
	IFC	"S","\3"
	OR.B	#$10,CCR
	ENDC
	IFC	"X","\3"
	LSR.B	#1,D3
	ENDC
	\1	#1,D2
	MOVE.W	CCR,D3
	MOVE.B	D2,(A4)
	ENDC

	IFC	"2I","\4"		; Rotaci�n con (IX,IY)
	CogePagIE \2,A4
	MOVE.B	(A4),D2
	IFC	"S","\3"
	OR.B	#$10,CCR
	ENDC
	IFC	"X","\3"
	LSR.B	#1,D3
	ENDC
	\1	#1,D2
	MOVE.W	CCR,D3
	MOVE.B	D2,(A4)
	ENDC

	IFC	"0","\4"		; Rotaci�n en registros bajos.
	IFC	"S","\3"
	OR.B	#$10,CCR
	ENDC
	IFC	"X","\3"
	LSR.B	#1,D3
	ENDC
	\1	#1,\2
	MOVE.W	CCR,D3
	ENDC

	IFC	"1","\4"		; Rotaci�n en registros altos.
	ROR.W	#8,\2
	IFC	"S","\3"
	OR.B	#$10,CCR
	ENDC
	IFC	"X","\3"
	LSR.B	#1,D3
	ENDC
	\1	#1,\2
	MOVE.W	CCR,D3
	ROR.W	#8,\2
	ENDC
; ---------------------------
	Otra	\5			; Recoge Flags.
; ---------------------------
	ENDM


; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------


MLDRR:	MACRO

	IFC	"0","\3"	; Mover registros bajos.
	MOVE.B	\2,\1
	Otra	\4
	ENDC


	IFC	"0A","\3"	; Mover de (N) a registro bajo.
	CogePag	\2,A4
	MOVE.B	(A4),\1
	Otra	\4
	ENDC


	IFC	"0B","\3"	; Mover de (N) a registro alto.
	MOVE.B	\1,D2
	CogePag	\2,A4
	MOVE.W	(A4),\1
	MOVE.B	D2,\1
	Otra	\4
	ENDC


	IFC	"1","\3"	; Mover registros altos.
	MOVE.W	\2,D1
	MOVE.B	\1,D1
	MOVE.W	D1,\1
	Otra	\4
	ENDC


	IFC	"2","\3"	; Mover registro bajo a alto de reg. de 16bits.
	MOVE.B	\1,D1
	LSL.W	#8,\2
	MOVE.B	D1,\1
	Otra	\4
	ENDC


	IFC	"3","\3"	; Mover registro alto a bajo de reg. de 16bits.
	MOVE.W	\2,D1
	LSR.W	#8,D1
	MOVE.B	D1,\1
	Otra	\4
	ENDC


	IFC	"4","\3"	; Mover registro bajo a alto.
	BFINS	\2,\1{16:8}
	Otra	\4
	ENDC


	IFC	"5","\3"	; Mover registro alto a bajo.
	MOVE.W	\2,D1
	LSR.W	#8,D1
	MOVE.B	D1,\1
	Otra	\4
	ENDC


	IFC	"6","\3"	; Mover de (IX,IY) a registro bajo.
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagI \2,A4
	MOVE.B	(A4),\1
	Otra	\4
\@M:	CheckB	D1
	EXT.W	D1
	CogePagI \2,A4
	MOVE.B	(A4),\1
	Otra	\4
	ENDC


	IFC	"6B","\3"	; Mover de (IX,IY) a registro alto.
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagI \2,A4
	MOVE.B	\1,D2
	MOVE.W	(A4),\1
	MOVE.B	D2,\1
	Otra	\4
\@M:	CheckB	D1
	EXT.W	D1
	CogePagI \2,A4
	MOVE.B	\1,D2
	MOVE.W	(A4),\1
	MOVE.B	D2,\1
	Otra	\4
	ENDC


	IFC	"7","\3"	; Mover registro alto a registro A.
	MOVE.W	\2,\1
	LSR.W	#8,\1
	Otra	\4
	ENDC


	IFC	"8","\3"	; Mover de (NN) a registros HL,BC,DE.
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	\@M
	ROR.W	#8,D1
	MOVE.L	D1,A4
	ADDQ.B	#1,D1
	BEQ.W	\@D
	CogePag2 D1,A4
	MOVE.W	(A4),\1
	ROR.W	#8,\1
	Otra	\4
\@M:	CheckW	D1
	ROR.W	#8,D1
	MOVE.L	D1,A4
	ADDQ.B	#1,D1
	BEQ.S	\@D
	CogePag2 D1,A4
	MOVE.W	(A4),\1
	ROR.W	#8,\1
	Otra	\4
\@D:
	SWAP	D0
	MOVE.W	A4,D1
	MOVE.W	D1,D0
	ADDQ.W	#1,D1
	CogePag D1,A4
	MOVE.W	(A4),\1
	MOVE.W	D0,D1
	CogePag	D1,A4
	MOVE.B	(A4),\1
	SWAP	D0
	Otra	\4
	ENDC


	IFC	"8I","\3"	; Mover de (NN) a registros IX,IY.
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	\@M
	ROR.W	#8,D1
	MOVE.L	D1,A4
	ADDQ.B	#1,D1
	BEQ.S	\@D
	CogePag2 D1,A4
	MOVE.W	(A4),D1
	ROR.W	#8,D1
	MOVE.L	D1,\1
	Otra	\4
\@D:
	SWAP	D0
	MOVE.W	A4,D0
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePag D1,A4
	MOVE.W	D0,D1
	MOVE.W	(A4),D0
	CogePag	D1,A4
	MOVE.W	D0,D1
	MOVE.B	(A4),D1
	MOVE.L	D1,\1
	SWAP	D0
	Otra	\4
\@M:	CheckW	D1
	ROR.W	#8,D1
	MOVE.L	D1,A4
	ADDQ.B	#1,D1
	BEQ.W	\@D
	CogePag2 D1,A4
	MOVE.W	(A4),D1
	ROR.W	#8,D1
	MOVE.L	D1,\1
	Otra	\4
	ENDC


	IFC	"8S","\3"	; Mover de (NN) a registro SP.
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ	\@M
	ROR.W	#8,D1
	MOVE.L	D1,A4
	ADDQ.B	#1,D1
	BEQ.S	\@D
	CogePag2 D1,A4
	MOVE.W	(A4),D0
	ROR.W	#8,D0
	MOVE.W	D0,D1
	CogePagS D1,\1
	Otra	\4
\@D:
	MOVE.W	A4,D0
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePag D1,A4
	MOVE.W	D0,D1
	MOVE.W	(A4),D0
	CogePag	D1,A4
	MOVE.B	(A4),D0
	MOVE.W	D0,D1
	CogePagS D1,\1
	Otra	\4
\@M:
	CheckW	D1
	ROR.W	#8,D1
	MOVE.L	D1,A4
	ADDQ.B	#1,D1
	BEQ	\@D
	CogePag2 D1,A4
	MOVE.W	(A4),D0
	ROR.W	#8,D0
	MOVE.W	D0,D1
	CogePagS D1,\1
	Otra	\4
	ENDC


	IFC	"9","\3"	; Mover de HL,BC,DE,IX,IY a (NN)
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	\@M
	ROR.W	#8,D1
	MOVE.L	D1,A4
	ADDQ.B	#1,D1
	BEQ.S	\@D
	CogePagE2 D1,A4
	MOVE.W	\1,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A4)
	Otra	\4
\@D:
	IFNC	"D0","\1"
	SWAP	D0
	MOVE.W	A4,D0
	MOVE.W	D0,D1
	CogePagE2 D1,A4
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	MOVE.W	\1,D0
	MOVE.B	D0,(A4)
	CogePagE D1,A4
	LSR.W	#8,D0
	MOVE.B	D0,(A4)
	SWAP	D0
	Otra	\4
	ELSEIF
	SWAP	D0
	MOVE.W	A4,D1
	MOVE.W	D1,D0
	CogePagE2 D1,A4
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	SWAP	D0
	MOVE.B	D0,(A4)
	CogePagE D1,A4
	ROR.W	#8,D0
	MOVE.B	D0,(A4)
	ROR.W	#8,D0
	Otra	\4
	ENDC
\@M:	CheckW	D1
	ROR.W	#8,D1
	MOVE.L	D1,A4
	ADDQ.B	#1,D1
	BEQ.W	\@D
	CogePagE2 D1,A4
	MOVE.W	\1,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A4)
	Otra	\4
	ENDC


	IFC	"10","\3"	; Mover registros bajos a (HL,DE,BC)
	CogePagE \1,A4
	MOVE.B	\2,(A4)
	Otra	\4
	ENDC


	IFC	"11","\3"	; Mover registros altos a (HL,DE,BC)
	CogePagE \1,A4
	MOVE.W	\2,D1
	LSR.W	#8,D1
	MOVE.B	D1,(A4)
	Otra	\4
	ENDC


	IFC	"10F","\3"	; Mover registros bajos a (HL,DE,BC) con (FFFF)
	CogePagE \1,A4
	MOVE.B	\2,(A4)
	ADDQ.W	#1,\1
	BEQ.S	\@LD10F
	SUBQ.W	#1,\1
	Otra	\4
\@LD10F:SUBQ.W	#1,\1
	JMP	FFFF
	CNOP	0,4
	ENDC


	IFC	"11F","\3"	; Mover registros bajos a (HL,DE,BC) con (FFFF)
	CogePagE \1,A4
	MOVE.W	\2,D1
	LSR.W	#8,D1
	MOVE.B	D1,(A4)
	ADDQ.W	#1,\1
	BEQ.S	\@LD11F
	SUBQ.W	#1,\1
	Otra	\4
\@LD11F:SUBQ.W	#1,\1
	JMP	FFFF
	CNOP	0,4
	ENDC


	IFC	"12","\3"	; Mover registros bajos a (IX.IY)
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.B	\2,(A4)
	Otra	\4
\@M:	CheckB	D1
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.B	\2,(A4)
	Otra	\4
	ENDC


	IFC	"13","\3"	; Mover registros altos a (IX.IY)
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.W	\2,D1
	LSR.W	#8,D1
	MOVE.B	D1,(A4)
	Otra	\4
\@M:	CheckB	D1
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.W	\2,D1
	LSR.W	#8,D1
	MOVE.B	D1,(A4)
	Otra	\4
	ENDC


	IFC	"12N","\3"	; Mover (N) a (IX.IY)
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.B	(A5)+,(A4)
	BEQ.S	\@M2
	Otra	\4
\@M:	CheckB	D1
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.B	(A5)+,(A4)
	BEQ.S	\@M2
	Otra	\4
\@M2:	CheckB	(A4)
	Otra	\4
	ENDC


	IFC	"14","\3"		; LD.b \1,N  Altos
	MOVE.B	\1,D2
	MOVE.B	(A5)+,\1
	BEQ.S	\@M
	LSL.W	#8,\1
	MOVE.B	D2,\1
	Otra	\4
\@M:	CheckB	\1
	LSL.W	#8,\1
	MOVE.B	D2,\1
	Otra	\4
	ENDC


	IFC	"15","\3"		; LD.b \1,N  Bajos
	MOVE.B	(A5)+,\1
	BEQ.S	\@M
	Otra	\4
\@M:	CheckB	\1
	Otra	\4
	ENDC


	IFC	"16","\3"		; LD.w \1,NN
	MOVE.W	(A5)+,\1
	TST.B	\1
	BEQ.S	\@M
	ROR.W	#8,\1
	Otra	\4
\@M:	CheckW	\1
	ROR.W	#8,\1
	Otra	\4
	ENDC


	IFC	"17I","\3"		; LD.w \1,NN  Indexados
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	\@M
	ROR.W	#8,D1
	MOVE.L	D1,\1
	Otra	\4
\@M:	CheckW	D1
	ROR.W	#8,D1
	MOVE.L	D1,\1
	Otra	\4
	ENDC


	IFC	"17S","\3"		; LD.w \1,NN  SP
	MOVE.W	(A5)+,D0
	TST.B	D0
	BEQ.S	\@M
	ROR.W	#8,D0
	MOVE.W	D0,D1
	CogePagS D1,\1
	Otra	\4
\@M:	CheckW	D0
	ROR.W	#8,D0
	MOVE.W	D0,D1
	CogePag	D1,\1
	Otra	\4
	ENDC


	IFC	"12d","\3"	; Mover registros bajos a (IX.IY)
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.B	\2,(A4)
	JMP	([PagRuts.W,PC,D1.W*4])
	CNOP	0,4
\@M:	CheckB	D1
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.B	\2,(A4)
	JMP	([PagRuts.W,PC,D1.W*4])
	ENDC


	IFC	"13d","\3"	; Mover registros altos a (IX.IY)
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagIE \1,A4
	ROR.W	#8,\2
	MOVE.B	\2,(A4)
	ROR.W	#8,\2
	JMP	([PagRuts.W,PC,D1.W*4])
	CNOP	0,4
\@M:	CheckB	D1
	EXT.W	D1
	CogePagIE \1,A4
	ROR.W	#8,\2
	MOVE.B	\2,(A4)
	ROR.W	#8,\2
	JMP	([PagRuts.W,PC,D1.W*4])
	ENDC


	IFC	"12Nd","\3"	; Mover (N) a (IX.IY)
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.B	(A5)+,(A4)
	BEQ.S	\@M2
	JMP	([PagRuts.W,PC,D1.W*4])
	CNOP	0,4
\@M:	CheckB	D1
	EXT.W	D1
	CogePagIE \1,A4
	MOVE.B	(A5)+,(A4)
	BEQ.S	\@M2
	Otra2
\@M2:	MOVE.B	D1,D2
	CheckB	(A4)
	JMP	([PagRuts-$400.W,PC,D2.W*4])
	ENDC


	ENDM


; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------


MJR:	MACRO
	MOVE.B	(A5)+,D1
	BEQ.S	\@M
	EXT.W	D1
	ADD.W	D1,A5
	Otra	\1
\@M:	CheckB	D1
	EXT.W	D1
	ADD.W	D1,A5
	Otra	\1
	ENDM

MJRC:	MACRO
	MOVE.W	D3,CCR
	B\1.S	\@
	ADDQ.W	#1,A5
	Otra	\3
\@:	MJR	\2
	ENDM

; (4.8) MJRC for JR Z/NZ: a jump of -6 back to 'LD A,(nn) / OR A' is a
; wait for a flag only an interrupt can change (IdleJR).
MJRCI:	MACRO
	MOVE.W	D3,CCR
	B\1.S	\@
	ADDQ.W	#1,A5
	Otra	\3
\@:
	IFND	NO_IDLESKIP
	CMP.B	#$FA,(A5)
	BEQ	IdleJR
	ENDC
	MJR	\2
	ENDM

; (4.8) MJRC for JR NC: a jump of -4 back to 'INC BC / CP (HL)' is a
; wait that counts its passes (CountNC).
MJRCN:	MACRO
	MOVE.W	D3,CCR
	B\1.S	\@
	ADDQ.W	#1,A5
	Otra	\3
\@:
	IFND	NO_IDLESKIP
	CMP.B	#$FC,(A5)
	BEQ	CountNC
	ENDC
	MJR	\2
	ENDM

; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------

MJP:	MACRO
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	\@M
	ROR.W	#8,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	\1
\@M:	CheckW	D1
	ROR.W	#8,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	\1
	ENDM

MJPC:	MACRO
	MOVE.W	D3,CCR
	B\1.S	\@
	ADDQ.W	#2,A5
	Otra	\2,3			; (turbo R: R800 3, not taken)
\@:	MJP	\2
	ENDM

; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------

MCALL:	MACRO
	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	\@M
	ROR.W	#8,D1
	MOVE.L	A5,A4
	SUB.W	(A7),A4
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	SUBQ.B	#2,D0
	BCS.S	\@D
	MOVE.W	A4,D1
	ROR.W	#8,D1
	MOVE.W	D1,-(A6)
	Otra	\1
\@D:
	SUB.W	#$100,D0		; Esta Parte esta dos veces.
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePagE D1,A6
	MOVE.W	A4,D1
	MOVE.B	D1,D2
	LSR.W	#8,D1
	MOVE.B	D1,(A6)
	MOVE.W	D0,D1
	CogePagE D1,A6
	MOVE.B	D2,(A6)
	Otra	\1
\@M:
	CheckW	D1
	ROR.W	#8,D1
	MOVE.L	A5,A4
	SUB.W	(A7),A4
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	SUBQ.B	#2,D0
	BCS.S	\@D2
	MOVE.W	A4,D1
	ROR.W	#8,D1
	MOVE.W	D1,-(A6)
	Otra	\1
\@D2:
	SUB.W	#$100,D0
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePagE D1,A6
	MOVE.W	A4,D1
	MOVE.B	D1,D2
	LSR.W	#8,D1
	MOVE.B	D1,(A6)
	MOVE.W	D0,D1
	CogePagE D1,A6
	MOVE.B	D2,(A6)
	Otra	\1
	ENDM

MCALLC:	MACRO
	MOVE.W	D3,CCR
	B\1.S	\@
	ADDQ.W	#2,A5
	Otra	\3
\@:	MCALL	\2
	ENDM

; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------

MRST:	MACRO
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	LEA	Restas(A3),A7
	MOVE.L	PagRead(A3),A4
	LEA	\1(A4),A5
	SUBQ.B	#2,D0
	BCS.S	\@D
	ROR.W	#8,D1
	MOVE.W	D1,-(A6)
	Otra	\2
\@D:
	MOVE.W	D1,A4
	SUB.W	#$100,D0
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePagE D1,A6
	MOVE.W	A4,D1
	MOVE.B	D1,D2
	LSR.W	#8,D1
	MOVE.B	D1,(A6)
	MOVE.W	D0,D1
	CogePagE D1,A6
	MOVE.B	D2,(A6)
	Otra	\2
	ENDM

; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------

MPUSH:	MACRO
	IFC	"AF","\1"
	BFEXTU	D0{23:8},D1
	MOVE.B	DatDAA(A3),Flags_DAA(A3,D1.W*4)
	ENDC

	SUBQ.B	#2,D0
	BCS.S	\@D
	IFNC	"AF","\1"
	MOVE.W	\1,D1
	ROR.W	#8,D1
	MOVE.W	D1,-(A6)
	Otra	\2
\@D:
	SUB.W	#$100,D0
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePagE D1,A6
	MOVE.W	\1,D1
	MOVE.B	D1,D2
	LSR.W	#8,D1
	MOVE.B	D1,(A6)
	MOVE.W	D0,D1
	CogePagE D1,A6
	MOVE.B	D2,(A6)
	Otra	\2

	ELSEIF
	MOVE.B	D7,-(A6)
	MOVE.B	Flags_Push(A3,D3.W*4),-(A6)
	Otra	\2
\@D:
	SUB.W	#$100,D0
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePagE D1,A6
	MOVE.B	D7,(A6)
	MOVE.W	D0,D1
	CogePagE D1,A6
	MOVE.B	Flags_Push(A3,D3.W*4),(A6)
	Otra	\2
	ENDC
	ENDM


; POP/RET crossing a 256-byte boundary: read the next byte through the read
; pointer and rebuild A6 with CogePagS (ROM: read pointer). It used the write
; pointer, so a POP sequence through ROM (Barbarian's fighters: LD SP,source
; and POP into OUT (98h)) turned to NORAM/BIOS bytes after 256 bytes.
MPOP:	MACRO
	ADDQ.B	#2,D0
	BCS.S	\@D
	IFC	"0","\2"
	MOVE.W	(A6)+,\1
	ROR.W	#8,\1
	Otra	\3
\@D:	ADD.W	#$100,D0
	MOVE.W	D0,D1
	SUBQ.W	#1,D1
	CogePag	D1,A4
	MOVE.W	(A4),\1
	MOVE.B	(A6),\1
	MOVE.W	D0,D1
	CogePagS D1,A6
	Otra	\3

	ELSEIF
	IFNC	"AF","\1"
	MOVE.W	(A6)+,D1
	ROR.W	#8,D1
	MOVE.L	D1,\1
	Otra	\3
\@D:
	ADD.W	#$100,D0
	MOVE.W	D0,D1
	SUBQ.W	#1,D1
	CogePag	D1,A4
	MOVE.W	(A4),D1
	MOVE.B	(A6),D1
	MOVE.L	D1,\1
	MOVE.W	D0,D1
	CogePagS D1,A6
	Otra	\3

	ELSEIF
	MOVE.B	(A6)+,D3
	MOVE.B	(A6)+,D7
	MOVE.B	Flags_Pop(A3,D3.W*4),D3
	BFEXTU	D0{23:8},D1
	MOVE.B	Flags_DAA(A3,D1.W*4),DatDAA(A3)
	Otra	\3
\@D:	ADD.W	#$100,D0
	MOVE.W	D0,D1
	SUBQ.W	#1,D1
	MOVE.B	(A6),D3
	CogePagS D1,A6
	MOVE.B	(A6),D7
	MOVE.B	Flags_Pop(A3,D3.W*4),D3
	MOVE.W	D0,D1
	CogePagS D1,A6
	BFEXTU	D0{23:8},D1
	MOVE.B	Flags_DAA(A3,D1.W*4),DatDAA(A3)
	Otra	\3
	ENDC
	ENDC
	ENDM

; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------

MRET:	MACRO
	ADDQ.B	#2,D0
	BCS.S	\@D
	MOVE.W	(A6)+,D1
\@2:	ROR.W	#8,D1
\@3:	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	\1
\@D:
	ADD.W	#$100,D0
	MOVE.W	D0,D1
	SUBQ.W	#1,D1
	CogePag	D1,A4
	MOVE.W	(A4),D1
	MOVE.B	(A6),D1
	MOVE.W	D1,A5			; (Not A4: CogePagS uses it.)
	MOVE.W	D0,D1
	CogePagS D1,A6
	MOVE.W	A5,D1
	BRA.S	\@3
	CNOP	0,4
	ENDM

MRETC:	MACRO
	MOVE.W	D3,CCR
	B\1.S	\@
	Otra	\3
\@:	MRET	\2
	ENDM

; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------

MINC:	MACRO
	MOVE.B	D5,D2
	JSR	([Ins-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	MOVE.B	D3,D2
	AND.W	#$FF,D1			; (4.0) S Z from the byte and P/V = its
	MOVE.B	Flags_PAR(A3,D1.W*4),D3	; parity (was V = 0); C unchanged.
	IFC	"1","\2"
	LSL.W	#8,D1
	MOVE.B	\1,D1
	MOVE.W	D1,\1
	ELSEIF
	MOVE.B	D1,\1
	ENDC
	BFINS	D2,D3{31:1}
	Otra	\3
	ENDM


	IFD	VWLOG		; (debug) MOUTC's jump to OUTS needs .L in
FAROUTS	SET	1		; the turbo R VWLOG and PERF builds
	ENDC
	IFD	TURBOR
	IFD	PERF
FAROUTS	SET	1
	ENDC
	ENDC
MOUTC:	MACRO
	MOVE.B	D5,D2
	IFC	"1","\2"
	MOVE.W	\1,D1
	ASR.W	#8,D1
	ELSEIF
	MOVE.B	\1,D1
	ENDC
	IFD	FAROUTS			; (debug: the turbo R VWLOG and PERF builds are
	JSR	([OUTS-$400.L,PC,D2.W*4])	; too far from OUTS for .W)
	ELSE
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	ENDC
	Otra	\3
	CNOP	0,4
	ENDM


; ---------------------------------------------------------------------
; *********************************************************************
; ---------------------------------------------------------------------

; -----------------------  ADD / SUB  ---------------
ADCAA:	PARDAAS
	MIns	ADDX.B,D7,D7,0,T,X,4
ADDAA:	PARDAAS
	MIns	ADD.B,D7,D7,0,T,N,4
ADCAB:	PARDAAS
	MIns	ADDX.B,D7,D5,1,T,X,4
ADDAB:	PARDAAS
	MIns	ADD.B,D7,D5,1,T,N,4
ADCAC:	PARDAAS
	MIns	ADDX.B,D7,D5,0,T,X,4
ADDAC:	PARDAAS
	MIns	ADD.B,D7,D5,0,T,N,4
ADCAD:	PARDAAS
	MIns	ADDX.B,D7,D6,1,T,X,4
ADDAD:	PARDAAS
	MIns	ADD.B,D7,D6,1,T,N,4
ADCAE:	PARDAAS
	MIns	ADDX.B,D7,D6,0,T,X,4
ADDAE:	PARDAAS
	MIns	ADD.B,D7,D6,0,T,N,4
ADCAH:	PARDAAS
	MIns	ADDX.B,D7,D4,1,T,X,4
ADDAH:	PARDAAS
	MIns	ADD.B,D7,D4,1,T,N,4
ADCAL:	PARDAAS
	MIns	ADDX.B,D7,D4,0,T,X,4
ADDAL:	PARDAAS
	MIns	ADD.B,D7,D4,0,T,N,4
ADCAN:	PARDAAS
	MIns	ADDX.B,D7,N,10,T,X,7
ADDAN:	PARDAAS
	MIns	ADD.B,D7,N,10,T,N,7
ADCAHL:	PARDAAS
	MIns	ADDX.B,D7,D4,11,T,X,7
ADDAHL:	PARDAAS
	MIns	ADD.B,D7,D4,3,T,N,7

ADCAIX:	PARDAAS
	MIns	ADDX.B,D7,A0,12,T,X,19
ADDAIX:	PARDAAS
	MIns	ADD.B,D7,A0,4,T,N,19
ADCAIY:	PARDAAS
	MIns	ADDX.B,D7,A1,12,T,X,19
ADDAIY:	PARDAAS
	MIns	ADD.B,D7,A1,4,T,N,19

ADCHLHL:MIns	ADDX.W,D4,D4,2,T,X,15
ADDHLHL:MIns	ADD.W,D4,D4,2,C,N,11
ADCHLBC:MIns	ADDX.W,D4,D5,2,T,X,15
ADDHLBC:MIns	ADD.W,D4,D5,2,C,N,11
ADCHLDE:MIns	ADDX.W,D4,D6,2,T,X,15
ADDHLDE:MIns	ADD.W,D4,D6,2,C,N,11
ADCHLSP:MIns	ADDX.W,D4,D0,2,T,X,15
ADDHLSP:MIns	ADD.W,D4,D0,2,C,N,11

ADDIXIX:MIns	ADD.W,A0,A0,2I,C,N,15
ADDIXBC:MIns	ADD.W,A0,D5,2I,C,N,15
ADDIXDE:MIns	ADD.W,A0,D6,2I,C,N,15
ADDIXSP:MIns	ADD.W,A0,D0,2I,C,N,15

ADDIYIY:MIns	ADD.W,A1,A1,2I,C,N,15
ADDIYBC:MIns	ADD.W,A1,D5,2I,C,N,15
ADDIYDE:MIns	ADD.W,A1,D6,2I,C,N,15
ADDIYSP:MIns	ADD.W,A1,D0,2I,C,N,15

SBCA:	PARDAAR
	MIns	SUBX.B,D7,D7,0,T,X,4
SUBA:	PARDAAR
	MIns	SUB.B,D7,D7,0,T,N,4
SBCB:	PARDAAR
	MIns	SUBX.B,D7,D5,1,T,X,4
SUBB:	PARDAAR
	MIns	SUB.B,D7,D5,1,T,N,4
SBCC:	PARDAAR
	MIns	SUBX.B,D7,D5,0,T,X,4
SUBC:	PARDAAR
	MIns	SUB.B,D7,D5,0,T,N,4
SBCD:	PARDAAR
	MIns	SUBX.B,D7,D6,1,T,X,4
SUBD:	PARDAAR
	MIns	SUB.B,D7,D6,1,T,N,4
SBCE:	PARDAAR
	MIns	SUBX.B,D7,D6,0,T,X,4
SUBE:	PARDAAR
	MIns	SUB.B,D7,D6,0,T,N,4
SBCH:	PARDAAR
	MIns	SUBX.B,D7,D4,1,T,X,4
SUBH:	PARDAAR
	MIns	SUB.B,D7,D4,1,T,N,4
SBCL:	PARDAAR
	MIns	SUBX.B,D7,D4,0,T,X,4
SUBL:	PARDAAR
	MIns	SUB.B,D7,D4,0,T,N,4
SBCN:	PARDAAR
	MIns	SUBX.B,D7,N,10,T,X,7
SUBN:	PARDAAR
	MIns	SUB.B,D7,N,10,T,N,7
SBCHL:	PARDAAR
	MIns	SUBX.B,D7,D4,11,T,X,7
SUBHL:	PARDAAR
	MIns	SUB.B,D7,D4,3,T,N,7

SBCIX:	PARDAAR
	MIns	SUBX.B,D7,A0,12,T,X,19
SUBIX:	PARDAAR
	MIns	SUB.B,D7,A0,4,T,N,19
SBCIY:	PARDAAR
	MIns	SUBX.B,D7,A1,12,T,X,19
SUBIY:	PARDAAR
	MIns	SUB.B,D7,A1,4,T,N,19

SBCHLHL:MIns	SUBX.W,D4,D4,2,T,X,15
SBCHLBC:MIns	SUBX.W,D4,D5,2,T,X,15
SBCHLDE:MIns	SUBX.W,D4,D6,2,T,X,15
SBCHLSP:MIns	SUBX.W,D4,D0,2,T,X,15

; -------------------  INC / DEC  ---------------

INCA:	PARDAAS
	ST	DatKind(A3)		; (4.9) for DAA: A was incremented
	MIns	ADDQ.B,D7,#1,0,S,N,4
INCH:	MIns	ADDI.W,D4,#0,7B,S,N,4
INCL:	MIns	ADDQ.B,D4,#1,0,S,N,4
INCB:	MIns	ADDI.W,D5,#0,7B,S,N,4
INCC:	MIns	ADDQ.B,D5,#1,0,S,N,4
INCD:	MIns	ADDI.W,D6,#0,7B,S,N,4
INCE:	MIns	ADDQ.B,D6,#1,0,S,N,4

INCHLM:	MIns	ADDQ.B,D4,#1,8,S,N,11
INCIXM:	MIns	ADDQ.B,A0,#1,9,S,N,23
INCIYM:	MIns	ADDQ.B,A1,#1,9,S,N,23

INCHL:	MIns	ADDQ.W,D4,#1,2,N,N,6
INCBC:	MIns	ADDQ.W,D5,#1,2,N,N,6
INCDE:	MIns	ADDQ.W,D6,#1,2,N,N,6
INCIX:	MIns	ADDQ.W,A0,#1,2,N,N,10
INCIY:	MIns	ADDQ.W,A1,#1,2,N,N,10
INCSP:
	ADDQ.W	#1,D0
	MOVE.W	D0,D1
	CogePagE D1,A6
	Otra	6


DECA:	PARDAAR
	MOVE.B	#1,DatKind(A3)	; (4.9) for DAA: A was decremented
	MIns	SUBQ.B,D7,#1,0,S,N,4
DECH:	MIns	SUB.W,D4,#0,7,S,N,4
DECL:	MIns	SUBQ.B,D4,#1,0,S,N,4
DECB:	MIns	SUB.W,D5,#0,7,S,N,4
DECC:	MIns	SUBQ.B,D5,#1,0,S,N,4
DECD:	MIns	SUB.W,D6,#0,7,S,N,4
DECE:	MIns	SUBQ.B,D6,#1,0,S,N,4

DECHLM:	MIns	SUBQ.B,D4,#1,8,S,N,11
DECIXM:	MIns	SUBQ.B,A0,#1,9,S,N,23
DECIYM:	MIns	SUBQ.B,A1,#1,9,S,N,23

DECHL:	MIns	SUBQ.W,D4,#1,2,N,N,6
DECBC:	MIns	SUBQ.W,D5,#1,2,N,N,6
DECDE:	MIns	SUBQ.W,D6,#1,2,N,N,6
DECIX:	MIns	SUBQ.W,A0,#1,2,N,N,10
DECIY:	MIns	SUBQ.W,A1,#1,2,N,N,10
DECSP:
	SUBQ.W	#1,D0
	MOVE.W	D0,D1
	CogePagE D1,A6
	Otra	6

; -----------------------  AND  ---------------

ANDA:	MIns	AND.B,D7,D7,0,P,N,4
ANDH:	MIns	AND.B,D7,D4,1,P,N,4
ANDL:	MIns	AND.B,D7,D4,0,P,N,4
ANDB:	MIns	AND.B,D7,D5,1,P,N,4
ANDC:	MIns	AND.B,D7,D5,0,P,N,4
ANDD:	MIns	AND.B,D7,D6,1,P,N,4
ANDE:	MIns	AND.B,D7,D6,0,P,N,4
ANDN:	MIns	AND.B,D7,N,10,P,N,7

ANDHL:	MIns	AND.B,D7,D4,3,P,N,7
ANDIX:	MIns	AND.B,D7,A0,4,P,N,19
ANDIY:	MIns	AND.B,D7,A1,4,P,N,19

; -----------------------  OR  ---------------

ORA:	MIns	OR.B,D7,D7,0,P,N,4
ORH:	MIns	OR.B,D7,D4,1,P,N,4
ORL:	MIns	OR.B,D7,D4,0,P,N,4
ORB:	MIns	OR.B,D7,D5,1,P,N,4
ORC:	MIns	OR.B,D7,D5,0,P,N,4
ORD:	MIns	OR.B,D7,D6,1,P,N,4
ORE:	MIns	OR.B,D7,D6,0,P,N,4
ORN:	MIns	OR.B,D7,N,10,P,N,7

ORHL:	MIns	OR.B,D7,D4,3,P,N,7
ORIX:	MIns	OR.B,D7,A0,4,P,N,19
ORIY:	MIns	OR.B,D7,A1,4,P,N,19

; -----------------------  CP  ---------------

CPA:	MIns	CMP.B,D7,D7,0,T,N,4
CPH:	MIns	CMP.B,D7,D4,1,T,N,4
CPL:	MIns	CMP.B,D7,D4,0,T,N,4
CPB:	MIns	CMP.B,D7,D5,1,T,N,4
CPC:	MIns	CMP.B,D7,D5,0,T,N,4
CPD:	MIns	CMP.B,D7,D6,1,T,N,4
CPE:	MIns	CMP.B,D7,D6,0,T,N,4
CPN:	MIns	CMP.B,D7,N,10,T,N,7

CPHL:	MIns	CMP.B,D7,D4,3,T,N,7
CPIX:	MIns	CMP.B,D7,A0,4,T,N,19
CPIY:	MIns	CMP.B,D7,A1,4,T,N,19

; -----------------------  XOR  ---------------

XORA:	MIns	EOR.B,D7,D7,0,P,N,4
XORH:	MIns	EOR.B,D7,D4,1,P,N,4
XORL:	MIns	EOR.B,D7,D4,0,P,N,4
XORB:	MIns	EOR.B,D7,D5,1,P,N,4
XORC:	MIns	EOR.B,D7,D5,0,P,N,4
XORD:	MIns	EOR.B,D7,D6,1,P,N,4
XORE:	MIns	EOR.B,D7,D6,0,P,N,4
XORN:	MIns	EOR.B,D7,N,10,P,N,7

XORHL:	MIns	EOR.B,D7,D4,11,P,N,7
XORIX:	MIns	EOR.B,D7,A0,12,P,N,19
XORIY:	MIns	EOR.B,D7,A1,12,P,N,19

; ---------------------  LD  ---------------------

LDBB:	Otra	4
LDBC:	MLDRR	D5,D5,2,4
LDBD:	MLDRR	D5,D6,1,4
LDBE:	MLDRR	D5,D6,4,4
LDBH:	MLDRR	D5,D4,1,4
LDBL:	MLDRR	D5,D4,4,4
LDBHL:	MLDRR	D5,D4,0B,7
LDBIX:	MLDRR	D5,A0,6B,19
LDBIY:	MLDRR	D5,A1,6B,19
LDBA:	MLDRR	D5,D7,4,4
; ---------------------	; $48 ; ---------------- ;
LDCB:	MLDRR	D5,D5,3,4
LDCC:	Otra	4
LDCD:	MLDRR	D5,D6,5,4
LDCE:	MLDRR	D5,D6,0,4
LDCH:	MLDRR	D5,D4,5,4
LDCL:	MLDRR	D5,D4,0,4
LDCHL:	MLDRR	D5,D4,0A,7
LDCIX:	MLDRR	D5,A0,6,19
LDCIY:	MLDRR	D5,A1,6,19
LDCA:	MLDRR	D5,D7,0,4
; ---------------------	; $50 ; ---------------- ;
LDDB:	MLDRR	D6,D5,1,4
LDDC:	MLDRR	D6,D5,4,4
LDDD:	Otra	4
LDDE:	MLDRR	D6,D6,2,4
LDDH:	MLDRR	D6,D4,1,4
LDDL:	MLDRR	D6,D4,4,4
LDDHL:	MLDRR	D6,D4,0B,7
LDDIX:	MLDRR	D6,A0,6B,19
LDDIY:	MLDRR	D6,A1,6B,19
LDDA:	MLDRR	D6,D7,4,4
; ---------------------	; $58 ; ---------------- ;
LDEB:	MLDRR	D6,D5,5,4
LDEC:	MLDRR	D6,D5,0,4
LDED:	MLDRR	D6,D6,3,4
LDEE:	Otra	4
LDEH:	MLDRR	D6,D4,5,4
LDEL:	MLDRR	D6,D4,0,4
LDEHL:	MLDRR	D6,D4,0A,7
LDEIX:	MLDRR	D6,A0,6,19
LDEIY:	MLDRR	D6,A1,6,19
LDEA:	MLDRR	D6,D7,0,4
; ---------------------	; $60 ; ---------------- ;
LDHB:	MLDRR	D4,D5,1,4
LDHC:	MLDRR	D4,D5,4,4
LDHD:	MLDRR	D4,D6,1,4
LDHE:	MLDRR	D4,D6,4,4
LDHH:	Otra	4
LDHL:	MLDRR	D4,D4,2,4
LDHHL:	MLDRR	D4,D4,0B,7
LDHIX:	MLDRR	D4,A0,6B,19
LDHIY:	MLDRR	D4,A1,6B,19
LDHA:	MLDRR	D4,D7,4,4
; ---------------------	; $68 ; ---------------- ;
LDLB:	MLDRR	D4,D5,5,4
LDLC:	MLDRR	D4,D5,0,4
LDLD:	MLDRR	D4,D6,5,4
LDLE:	MLDRR	D4,D6,0,4
LDLH:	MLDRR	D4,D4,3,4
LDLL:	Otra	4
LDLHL:	MLDRR	D4,D4,0A,7
LDLIX:	MLDRR	D4,A0,6,19
LDLIY:	MLDRR	D4,A1,6,19
LDLA:	MLDRR	D4,D7,0,4
; ---------------------	; $70 ; ---------------- ;

	IFNE	FFFF_ON
LDHLB:	MLDRR	D4,D5,11,7
LDHLC:	MLDRR	D4,D5,10,7
LDHLD:	MLDRR	D4,D6,11,7
LDHLE:	MLDRR	D4,D6,10,7
LDHLH:	MLDRR	D4,D4,11,7
LDHLL:	MLDRR	D4,D4,10,7
	ELSEIF
LDHLB:	MLDRR	D4,D5,11F,7
LDHLC:	MLDRR	D4,D5,10F,7
LDHLD:	MLDRR	D4,D6,11F,7
LDHLE:	MLDRR	D4,D6,10F,7
LDHLH:	MLDRR	D4,D4,11F,7
LDHLL:	MLDRR	D4,D4,10F,7
	ENDC


Halt:
	ST	HaltDat(A3)
	CLR.W	(A3)			; * Resta Cycles *
	JMP	MiraInter
	CNOP	0,4


	IFNE	FFFF_ON

LDHLMN:	CogePagE D4,A4
	MOVE.B	(A5)+,(A4)
	BEQ.S	LDHLMN0
	Otra	10
LDHLMN0:CheckB	(A4)
	Otra	10

LDHLA:	MLDRR	D4,D7,10,7
LDBCA:	MLDRR	D5,D7,10,7
LDDEA:	MLDRR	D6,D7,10,7

	ELSEIF

LDHLMN:	CogePagE D4,A4
	MOVE.B	(A5)+,(A4)
	BEQ.S	LDHLMN0
	ADDQ.W	#4,D4
	BCS.S	LDHLMNF
	SUBQ.W	#4,D4
	Otra	10
LDHLMNF:SUBQ.W	#4,D4
	JMP	Mapper
LDHLMN0:CheckB	(A4)
	ADDQ.W	#4,D4
	BCS.S	LDHLMNF
	SUBQ.W	#4,D4
	Otra	10

LDHLA:	MLDRR	D4,D7,10F,7
LDBCA:	MLDRR	D5,D7,10F,7
LDDEA:	MLDRR	D6,D7,10F,7

	ENDC

; ---------------------	; $70 ; ---------------- ;
LDIXB:	MLDRR	A0,D5,13,19
LDIXC:	MLDRR	A0,D5,12,19
LDIXD:	MLDRR	A0,D6,13,19
LDIXE:	MLDRR	A0,D6,12,19
LDIXH:	MLDRR	A0,D4,13,19
LDIXL:	MLDRR	A0,D4,12,19
LDIXA:	MLDRR	A0,D7,12,19
LDIXMN:	MLDRR	A0,MN,12N,19
; ---------------------	; $70 ; ---------------- ;
LDIYB:	MLDRR	A1,D5,13,19
LDIYC:	MLDRR	A1,D5,12,19
LDIYD:	MLDRR	A1,D6,13,19
LDIYE:	MLDRR	A1,D6,12,19
LDIYH:	MLDRR	A1,D4,13,19
LDIYL:	MLDRR	A1,D4,12,19
LDIYA:	MLDRR	A1,D7,12,19
LDIYMN:	MLDRR	A1,MN,12N,19
; ---------------------	; $78 ; ---------------- ;
LDSPHL:	MOVE.L	D4,D0
	CogePagS D0,A6
	Otra	6
LDSPIX:
	MOVE.W	A0,D0
	MOVE.W	D0,D1
	CogePagS D1,A6
	Otra	10
LDSPIY:
	MOVE.W	A1,D0
	MOVE.W	D0,D1
	CogePagS D1,A6
	Otra	10
; ---------------------	; $78 ; ---------------- ;
LDAB:	MLDRR	D7,D5,7,4
LDAC:	MLDRR	D7,D5,0,4
LDAD:	MLDRR	D7,D6,7,4
LDAE:	MLDRR	D7,D6,0,4
LDAH:	MLDRR	D7,D4,7,4
LDAL:	MLDRR	D7,D4,0,4
LDAHL:	MLDRR	D7,D4,0A,7
LDABC:	MLDRR	D7,D5,0A,7
LDADE:	MLDRR	D7,D6,0A,7
LDAIX:	MLDRR	D7,A0,6,19
LDAIY:	MLDRR	D7,A1,6,19
LDAA:	Otra	4

LDAM:	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	LDAMM
	ROR.W	#8,D1
	CogePag	D1,A4
	MOVE.B	(A4),D7
	Otra	13
LDAMM:	CheckW	D1
	ROR.W	#8,D1
	CogePag	D1,A4
	MOVE.B	(A4),D7
	Otra	13

LDAI:
	MOVE.B	D3,D1
	MOVE.B	I(A3),D7
	MOVE.W	CCR,D3
	BFINS	D1,D3{31:1}
	MOVE.B	IFF(A3),D1
	BFINS	D1,D3{30:1}
	Otra	9
; LD A,R: R from the emulated time (line, cycles left in it, frame), so it
; varies like the real refresh counter but is the same on every run. It
; read the Amiga beam ($DFF007): games that seed randomness from R (Zanac)
; ran differently every time.
LDAR:
	MOVE.W	CurLine(A3),D1
	MULU	#57*ZCYC,D1		; ~M1 cycles per line (228 / 4)
	SUB.W	(A3),D1			; cycles left in the line count down
	IFNE	ZCYC-1
	LSR.W	#1,D1			; (turbo R) Z80 cycles
	ENDC
	ADD.B	RFrame,D1
	AND.W	#$007F,D1
	MOVE.B	D1,D7
	MOVE.B	D3,D1
	OR.B	R(A3),D7
	MOVE.W	CCR,D3
	BFINS	D1,D3{31:1}
	MOVE.B	IFF(A3),D1
	BFINS	D1,D3{30:1}
	Otra	9
; ---------------------------------------------- ;
LDIA:	MOVE.B	D7,I(A3)
	Otra	9
LDRA:
	MOVE.B	D7,R(A3)
	AND.B	#$80,R(A3)
	Otra	9
; ---------------------	; $78 ; ---------------- ;
LDHLM:	MLDRR	D4,M,8,16
LDBCM:	MLDRR	D5,M,8,20
LDDEM:	MLDRR	D6,M,8,20
LDIXM:	MLDRR	A0,M,8I,20
LDIYM:	MLDRR	A1,M,8I,20
LDSPM:	MLDRR	A6,M,8S,20


	IFNE	FFFF_ON
LDMA:	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	LDMAM
	ROR.W	#8,D1
	CogePagE D1,A4
	MOVE.B	D7,(A4)
	Otra	13
LDMAM:	CheckW	D1
	ROR.W	#8,D1
	CogePagE D1,A4
	MOVE.B	D7,(A4)
	Otra	13

	ELSEIF

LDMA:	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	LDMAM
	ROR.W	#8,D1
	ADDQ.W	#4,D1
	BCS.S	LDMAF
	SUBQ.W	#4,D1
	CogePagE D1,A4
	MOVE.B	D7,(A4)
	Otra	13
LDMAF:
	SUBQ.W	#4,D1
	CogePagE D1,A4
	MOVE.B	D7,(A4)
	JMP	Mapper
	CNOP	0,4
LDMAM:	CheckW	D1
	ROR.W	#8,D1
	ADDQ.W	#4,D1
	BCS.S	LDMAF
	SUBQ.W	#4,D1
	CogePagE D1,A4
	MOVE.B	D7,(A4)
	Otra	13
	ENDC


LDMHL:	MLDRR	D4,M,9,16
LDMBC:	MLDRR	D5,M,9,20
LDMDE:	MLDRR	D6,M,9,20
LDMIX:	MLDRR	A0,M,9,20
LDMIY:	MLDRR	A1,M,9,20
LDMSP:	MLDRR	D0,M,9,20

LDAN:	MLDRR	D7,N,15,7
LDHN:	MLDRR	D4,N,14,7
LDLN:	MLDRR	D4,N,15,7
LDBN:	MLDRR	D5,N,14,7
LDCN:	MLDRR	D5,N,15,7
LDDN:	MLDRR	D6,N,14,7
LDEN:	MLDRR	D6,N,15,7

LDHLN:	MLDRR	D4,N,16,10
LDBCN:	MLDRR	D5,N,16,10
LDDEN:	MLDRR	D6,N,16,10
LDIXN:	MLDRR	A0,N,17I,14
LDIYN:	MLDRR	A1,N,17I,14
LDSPN:	MLDRR	A6,N,17S,10



; -----------------------   InsCB   ---------------

	CNOP	0,4
RLCB0:
	CMP.L	Desbor+4(A7),A5
	BLE.S	RLCB
	MOVE.B	D1,D2
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,D2
	JMP	([InsCB-$400,D2.W*4])	; Salta a puntero de emulaci�n.
	CNOP	0,4

MInsCB2:MACRO
\1B:	MROT	\2.B,D5,\3,1,8
\1C:	MROT	\2.B,D5,\3,0,8
\1D:	MROT	\2.B,D6,\3,1,8
\1E:	MROT	\2.B,D6,\3,0,8
\1H:	MROT	\2.B,D4,\3,1,8
\1L:	MROT	\2.B,D4,\3,0,8
\1HL:	MROT	\2.B,D4,\3,2,15
\1A:	MROT	\2.B,D7,\3,0,8
\1IX:	MROT	\2.B,A0,\3,2I,23
\1IY:	MROT	\2.B,A1,\3,2I,23
	ENDM

	MInsCB2	RLC,ROL,N	; CB  0 0xxx
	MInsCB2	RRC,ROR,N	; CB  0 1xxx
	MInsCB2	RL,ROXL,X	; CB  1 0xxx
	MInsCB2	RR,ROXR,X	; CB  1 1xxx
	MInsCB2	SLA,ASL,N	; CB  2 0xxx
	MInsCB2	SRA,ASR,N	; CB  2 1xxx
	MInsCB2	SRR,ROXL,S	; CB  3 0xxx
	MInsCB2	SRL,LSR,N	; CB  3 1xxx

MInsCB:	MACRO
\5\2A:	MIns	\1,D7,#\2,0B,\3,N,8
\5\2H:	MIns	\1,D4,#\2+8,0B,\3,N,8
\5\2L:	MIns	\1,D4,#\2,0B,\3,N,8
\5\2B:	MIns	\1,D5,#\2+8,0B,\3,N,8
\5\2C:	MIns	\1,D5,#\2,0B,\3,N,8
\5\2D:	MIns	\1,D6,#\2+8,0B,\3,N,8
\5\2E:	MIns	\1,D6,#\2,0B,\3,N,8
\5\2HL:	MIns	\1,D4,#\2,8\4,\3,N,12+\6
\5\2IX:	MIns	\1,A0,#\2,9\4,\3,N,20+\6
\5\2IY:	MIns	\1,A1,#\2,9\4,\3,N,20+\6
	ENDM

	MInsCB	BTST,0,B,Y,BIT,0	; CB  4 0xxx
	MInsCB	BTST,1,B,Y,BIT,0	; CB  4 1xxx
	MInsCB	BTST,2,B,Y,BIT,0	; CB  5 0xxx
	MInsCB	BTST,3,B,Y,BIT,0	; CB  5 1xxx
	MInsCB	BTST,4,B,Y,BIT,0	; CB  6 0xxx
	MInsCB	BTST,5,B,Y,BIT,0	; CB  6 1xxx
	MInsCB	BTST,6,B,Y,BIT,0	; CB  7 0xxx
	MInsCB	BTST,7,B7,Y,BIT,0	; CB  7 1xxx

	MInsCB	BCLR,0,N,I,RES,3	; CB  8 0xxx
	MInsCB	BCLR,1,N,I,RES,3	; CB  8 1xxx
	MInsCB	BCLR,2,N,I,RES,3	; CB  9 0xxx
	MInsCB	BCLR,3,N,I,RES,3	; CB  9 1xxx
	MInsCB	BCLR,4,N,I,RES,3	; CB  A 0xxx
	MInsCB	BCLR,5,N,I,RES,3	; CB  A 1xxx
	MInsCB	BCLR,6,N,I,RES,3	; CB  B 0xxx
	MInsCB	BCLR,7,N,I,RES,3	; CB  B 1xxx

	MInsCB	BSET,0,N,I,SET,3	; CB  C 0xxx
	MInsCB	BSET,1,N,I,SET,3	; CB  C 1xxx
	MInsCB	BSET,2,N,I,SET,3	; CB  D 0xxx
	MInsCB	BSET,3,N,I,SET,3	; CB  D 1xxx
	MInsCB	BSET,4,N,I,SET,3	; CB  E 0xxx
	MInsCB	BSET,5,N,I,SET,3	; CB  E 1xxx
	MInsCB	BSET,6,N,I,SET,3	; CB  F 0xxx
	MInsCB	BSET,7,N,I,SET,3	; CB  F 1xxx

; -----------------------  FIN InsCB ---------------

NOP:
	CMP2.L	Desbor(A7),A5
	BCS.S	DESNOP
	Otra	4
DESNOP:
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	4
NOP060:
	CMP.L	Desbor+4(A7),A5
	BGT.S	DESNOP
	CMP.L	Desbor(A7),A5
	BLT.S	DESNOP
	Otra	4


DAA:
	MOVE.B	DatKind(A3),D1
	BNE	DAAINC
DAAOLD:
	MOVE.B	DatDAA(A3),D2
	BEQ	MIRAC
	SF	DatDAA(A3)
CONTD:
	SUB.B	D2,D7
	BCS.S	RESTA
	MOVE.W	D3,CCR
	BCS.S	RESTAB
SUMA:
	MOVE.W	#04,CCR
	ABCD.B	D2,D7
	OtraDAA	4			; (4.3) DAA is 4 T-states (was 0 + M1)
RESTA:
	MOVE.W	D3,CCR
	BCS.S	SUMA
RESTAB:
	NEG.B	D7
	MOVE.B	D2,D1
	MOVE.B	D7,D2
	MOVE.B	D1,D7
	MOVE.W	#04,CCR
	SBCD.B	D2,D7
	OtraDAA	4			; (4.3) DAA is 4 T-states (was 0 + M1)
MIRAC:
	MOVE.W	D3,CCR
	BCC	CONTD
	MOVE.B	D7,D2
	NEG.B	D2
	SF	D7
	MOVE.W	#04,CCR
	SBCD.B	D2,D7
	OtraDAA	4			; (4.3) DAA is 4 T-states (was 0 + M1)

; (4.9) DAA after INC A / DEC A, as the Z80: the correction from H, C and A,
; added after INC and subtracted after DEC (N). The path above rebuilds the
; operation from A before it and the carry, which INC/DEC leave alone: DEC A
; from 0 gave 65h instead of 99h (Invasion of the Zombie Monsters, lives).
; Used only while A is still A before -/+ 1 (else something else changed A).
DAAINC:
	SF	DatKind(A3)
	MOVE.B	DatDAA(A3),D2
	SUB.B	D7,D2			; 01h after DEC A, FFh after INC A
	CMP.B	D1,D2
	BNE	DAAOLD
	SF	DatDAA(A3)
	MOVE.B	D7,D2
	AND.B	#$0F,D2			; the low digit
	CMP.B	#9,D2
	BHI.S	DAAI06
	TST.B	D1
	BPL.S	DAAI00			; DEC: H means a low digit of Fh, done above
	TST.B	D2
	BNE.S	DAAI00			; INC: H when the low digit became 0
DAAI06:	MOVE.B	#$06,D2		; (byte only: D2's high word is Z80 state)
	BRA.S	DAAIHI
DAAI00:	CLR.B	D2
DAAIHI:	BTST	#0,D3			; C (INC/DEC leave it as it was)
	BNE.S	DAAI60
	CMP.B	#$99,D7
	BLS.S	DAAIGO
DAAI60:	OR.B	#$61,D2			; 60h, and bit 0: C out
DAAIGO:	MOVE.B	D2,D3
	AND.B	#$66,D2
	TST.B	D1
	BMI.S	DAAIAD
	SUB.B	D2,D7			; after DEC: subtract
	BRA.S	DAAIFL
DAAIAD:	ADD.B	D2,D7			; after INC: add
DAAIFL:	AND.W	#$0001,D3		; C, then S Z P/V from the result
	OR.B	Flags_PAR(A3,D7.W*4),D3
	Otra	4

SCF:	BSET	#0,D3
	Otra	4
CCF:	BCHG	#0,D3
	Otra	4

ICPL:	NOT.B	D7
	OR.B	#$50,D3			; H and N set (D3 b6 = H, b4 = N)
	Otra	4

; NEG: the 68k NEG flags are the Z80 ones (C and X = A was not 0, so N via
; X; V = A was 80h); only N needs forcing, for A = 0.
NEG:	NEG.B	D7
	MOVE.W	CCR,D3
	OR.B	#$10,D3
	Otra	8

IRLA:	LSR.B	#1,D3
	ROXL.B	#1,D7
	ROXL.B	#1,D3
	Otra	4
IRRA:	LSR.B	#1,D3
	ROXR.B	#1,D7
	ROXL.B	#1,D3
	Otra	4
IRLCA:	ROL.B	#1,D7
	OtraC2	4
IRRCA:	ROR.B	#1,D7
	OtraC2	4


DI:	SF	IFF(A3)
	Otra	4

EI:
	ST	IFF(A3)
; (4.1.2) An interrupt already pending (PetInt38: VBlank or line): a Z80
; takes it right after the next instruction (EI / RET, EI / HALT), AmiMSX
; only looked at the next line end, up to a line later. Uridium 2 polls
; S#2 for VR, then writes its registers in port-99 pairs with interrupts
; on: the VBlank interrupt landed between the two bytes of a pair, its
; handler's S#0 read reset the latch, and the title picture went to C08Eh
; instead of 0000h. Force the check after the next instruction: the line's
; remaining cycles go to EISave and the counter to 0, so that instruction's
; Otra ends in MiraInter, which restores the cycles (MiraInterEI).
	TST.W	PetInt38(A3)
	BEQ.S	EIPlain
	TST.B	EIForce			; (EI; EI: keep the first save.)
	BNE.S	EIPlain
	ST	EIForce
	MOVE.W	(A3),EISave
	CLR.W	(A3)
EIPlain:
	OtraEI	4


EXAF:	SWAP	D7
	SWAP	D3
	Otra	4
EXX:	MOVE.W	PEXX(A3),D1
	MOVE.W	D4,PEXX(A3)
	MOVE.W	D1,D4
	MOVE.W	PEXX+2(A3),D1
	MOVE.W	D5,PEXX+2(A3)
	MOVE.W	D1,D5
	MOVE.W	PEXX+4(A3),D1
	MOVE.W	D6,PEXX+4(A3)
	MOVE.W	D1,D6
	Otra	4
EXSPHL:	MOVE.W	(A6),D1
	ROR.W	#8,D1
	EXG.L	D4,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A6)
	Otra	19			; (4.0) was 4
EXDEHL:	EXG.L	D6,D4
	Otra	4
EXSPMIX:MOVE.W	(A6),D1
	ROR.W	#8,D1
	EXG.L	A0,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A6)
	MOVEQ	#0,D1
	Otra	23
EXSPMIY:MOVE.W	(A6),D1
	ROR.W	#8,D1
	EXG.L	A1,D1
	ROR.W	#8,D1
	MOVE.W	D1,(A6)
	MOVEQ	#0,D1
	Otra	23

DJNZ:	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	NODJNZ
	MOVE.B	D2,D5
	MJR	13
NODJNZ:	MOVE.B	D2,D5
	ADDQ.W	#1,A5
	Otra	8

JR:	MJR	12
JRNZ:	MJRCI	NE,12,7
JRZ:	MJRCI	EQ,12,7
JRNC:	MJRCN	CC,12,7
JRC:	MJRC	CS,12,7

	IFND	NO_IDLESKIP
; (4.8) JR Z/NZ,-6 taken, closing 'LD A,(nn) / OR A / JR cc,-6' (or AND A,
; DEC A, INC A): a wait for a flag in memory. Nothing but an interrupt
; changes it, and those come at the line's event. Whole passes (LD 14 +
; OR 5 + JR 13 = 32 cycles) are taken off the line's count in one go, never
; past the event: the state after is the same as running them (A, flags,
; PC; R comes from the time). Only while (nn) still holds the value the LD
; loaded: an interrupt taken after the LD (at the event, or forced by EI)
; may have set the flag, and then this JR loops on the old A once and the
; next pass leaves (Caos Begins: its frame started up to a line late). The
; loop must sit in this 8 KB segment (the host bytes are the Z80's).
; Uridium 2 and Lilly's Saga: about 40% of their Z80 instructions.
	CNOP	0,4
IdleJR:	MOVE.W	A5,D1
	SUB.W	(A7),D1			; Z80 address of the displacement
	AND.W	#$1FFF,D1
	CMP.W	#5,D1
	BCS.S	IdleNo
	MOVE.B	-2(A5),D1		; OR A, AND A, DEC A or INC A
	CMP.B	#$B7,D1
	BEQ.S	IdlMid
	CMP.B	#$A7,D1
	BEQ.S	IdlMid
	CMP.B	#$3D,D1			; (Lilly's Saga: LD A,(nn) / DEC A)
	BEQ.S	IdlMid
	CMP.B	#$3C,D1
	BNE.S	IdleNo
IdlMid:
	CMP.B	#$3A,-5(A5)		; LD A,(nn)
	BNE.S	IdleNo
	MOVEQ	#0,D1
	MOVE.B	-3(A5),D1		; nn: page 0's first 256 bytes go through
	BEQ.S	IdleNo			; LDAM's CheckW, not here.
	LSL.W	#8,D1
	MOVE.B	-4(A5),D1
	CogePag	D1,A4
	MOVE.B	(A4),D1			; (nn) now, as the next LD reads it,
	CMP.B	#$3D,-2(A5)		; against the value the last LD loaded
	BNE.S	IdlNDec			; (A, A+1 after DEC A, A-1 after INC A).
	SUBQ.B	#1,D1
IdlNDec:	CMP.B	#$3C,-2(A5)
	BNE.S	IdlNInc
	ADDQ.B	#1,D1
IdlNInc:	CMP.B	D7,D1
	BNE.S	IdleNo			; Changed since: the next pass leaves.
	IFD	R8SITE
	TST.B	R800Mode		; (turbo R) Z80 passes only
	BNE.S	IdleNo
	ENDC
	MOVE.W	(A3),D1
	SUB.W	#13*ZCYC,D1		; (this JR)
	BLE.S	IdleNo
	AND.W	#-32*ZCYC,D1		; whole passes
	SUB.W	D1,(A3)
IdleNo:	MOVE.B	(A5)+,D1
	EXT.W	D1
	ADD.W	D1,A5
	Otra	12
; (4.8) JR NC,-4 taken, closing 'INC BC / CP (HL) / JR NC,-4': a wait for
; an interrupt to move (HL) past A that counts its passes in BC (Space Manbow:
; about 13% of its Z80 instructions). As IdleJR: whole passes (INC BC 7 +
; CP (HL) 8 + JR 13 = 28 cycles) come off the line's count, never past the
; event, BC goes up by the passes and the flags are the last CP's, as if the
; passes ran. Only while (HL) still keeps the loop going (an interrupt after
; the CP may have moved it: then the next pass leaves), and HL in page 3
; (RAM: no register that changes as it is read).
	CNOP	0,4
CountNC:	MOVE.W	A5,D1
	SUB.W	(A7),D1			; Z80 address of the displacement
	AND.W	#$1FFF,D1
	CMP.W	#3,D1
	BCS.S	IdleNo
	CMP.B	#$BE,-2(A5)		; CP (HL)
	BNE.S	IdleNo
	CMP.B	#$03,-3(A5)		; INC BC
	BNE.S	IdleNo
	CMP.W	#$C000,D4
	BCS.S	IdleNo
	CogePag	D4,A4
	CMP.B	(A4),D7
	BCS.S	IdleNo			; A < (HL) now: the next pass leaves.
	IFD	R8SITE
	TST.B	R800Mode		; (turbo R) Z80 passes only
	BNE.S	IdleNo
	ENDC
	MOVE.W	(A3),D1
	SUB.W	#13*ZCYC,D1		; (this JR)
	BLE.S	IdleNo
	EXT.L	D1
	DIVU.W	#28*ZCYC,D1		; whole passes
	TST.W	D1
	BEQ.S	IdleNo
	ADD.W	D1,D5			; BC
	MULU.W	#28*ZCYC,D1
	SUB.W	D1,(A3)
	CMP.B	(A4),D7			; the last pass's CP (HL)
	MOVE.W	CCR,D3
	BRA.S	IdleNo
	ENDC

JP:	MJP	10
JPNZ:	MJPC	NE,10
JPZ:	MJPC	EQ,10
JPNC:	MJPC	CC,10
JPC:	MJPC	CS,10
JPP:	MJPC	PL,10
JPM:	MJPC	MI,10
JPPO:	MJPC	VC,10
JPPE:	MJPC	VS,10

JPHL:
	MOVE.W	D4,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	4
JPIX:
	MOVE.W	A0,D1
	CogePag D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	8
JPIY:
	MOVE.W	A1,D1
	CogePag D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra	8

CALL:	MCALL	17
CALLNZ:	MCALLC	NE,17,10
CALLZ:	MCALLC	EQ,17,10
CALLNC:	MCALLC	CC,17,10
CALLC:	MCALLC	CS,17,10
CALLP:	MCALLC	PL,17,10
CALLM:	MCALLC	MI,17,10
CALLPO:	MCALLC	VC,17,10
CALLPE:	MCALLC	VS,17,10

IRET:	MRET	10
RETNZ:	MRETC	NE,11,5
RETZ:	MRETC	EQ,11,5
RETNC:	MRETC	CC,11,5
RETC:	MRETC	CS,11,5
RETP:	MRETC	PL,11,5
RETM:	MRETC	MI,11,5
RETPO:	MRETC	VC,11,5
RETPE:	MRETC	VS,11,5

RETN:	;MOVE.B	IFF0(A3),IFF(A3)
	MRET	14

RETI:	MRET	14			; (4.0) a Z80's RETI leaves IFF alone
					; (it set IFF: interrupts came back on).


RST0:	MRST	$00,11
RST8:	MRST	$08,11
RST10:	MRST	$10,11
RST18:	MRST	$18,11
RST20:	MRST	$20,11
RST28:	MRST	$28,11
RST30:	MRST	$30,11
RST38:	MRST	$38,11

PUSHAF:	MPUSH	AF,11
PUSHHL:	MPUSH	D4,11
PUSHBC:	MPUSH	D5,11
PUSHDE:	MPUSH	D6,11
PUSHIX:	MPUSH	A0,15
PUSHIY:	MPUSH	A1,15

POPAF:	MPOP	AF,1,10
POPHL:	MPOP	D4,0,10
POPBC:	MPOP	D5,0,10
POPDE:	MPOP	D6,0,10
POPIX:	MPOP	A0,1,14
POPIY:	MPOP	A1,1,14


INBC:	MINC	D5,1,12
IINCC:	MINC	D5,0,12
INDC:	MINC	D6,1,12
INEC:	MINC	D6,0,12
INHC:	MINC	D4,1,12
INLC:	MINC	D4,0,12
INAC:	MINC	D7,0,12
INAN:	MOVE.B	(A5)+,D2
	JSR	([Ins-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	MOVE.B	D1,D7
	Otra	11

OUTCB:	MOUTC	D5,1,12
OUTCC:	MOUTC	D5,0,12
OUTCD:	MOUTC	D6,1,12
OUTCE:	MOUTC	D6,0,12
OUTCH:	MOUTC	D4,1,12
OUTCL:	MOUTC	D4,0,12
OUTCA:	MOUTC	D7,0,12
OUTNA:	MOVE.B	(A5)+,D2
	MOVE.B	D7,D1
	IFD	VWLOG			; (debug: the turbo R VWLOG build is
	JSR	([OUTS-$400.L,PC,D2.W*4])	; too far from OUTS for .W)
	ELSE
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	ENDC
	Otra	11


IM0:	MOVE.B	#$7F,ModoInt(A3)
	Otra	8
; (4.0) OUT (C),0 (ED 71, undocumented): a Z80 outputs 0.
OUTC0:	MOVE.B	D5,D2
	MOVEQ	#0,D1
	IFD	VWLOG			; (debug: the turbo R VWLOG build is
	JSR	([OUTS-$400.L,PC,D2.W*4])	; too far from OUTS for .W)
	ELSE
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	ENDC
	Otra	12
	CNOP	0,4
; (4.0) The undefined ED opcodes are 8-cycle NOPs (NADA cost nothing).
EDNOP:	Otra	8
IM1:	SF	ModoInt(A3)
	Otra	8
IM2:	ST	ModoInt(A3)
	Otra	8


;	-----------------------
;	Instrucciones Secretas.
;	-----------------------
INCHX:
	MOVE.W	A0,D1
	ROR.W	#8,D1
	MOVE.B	D3,D2
	ADDQ.B	#1,D1
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}
	ROR.W	#8,D1
	MOVE.L	D1,A0
	Otra	8
INCLX:
	MOVE.W	A0,D1
	MOVE.B	D3,D2
	ADDQ.B	#1,D1
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}
	MOVE.L	D1,A0
	Otra	8
DECHX:
	MOVE.W	A0,D1
	ROR.W	#8,D1
	MOVE.B	D3,D2
	SUBQ.B	#1,D1
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}
	ROR.W	#8,D1
	MOVE.L	D1,A0
	Otra	8
DECLX:
	MOVE.W	A0,D1
	MOVE.B	D3,D2
	SUBQ.B	#1,D1
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}
	MOVE.L	D1,A0
	Otra	8
LDHXN:
	MOVE.W	A0,D1
	LSL.W	#8,D1
	MOVE.B	(A5)+,D1
	ROR.W	#8,D1
	MOVE.L	D1,A0
	Otra	11
LDLXN:
	MOVE.W	A0,D1
	MOVE.B	(A5)+,D1
	MOVE.L	D1,A0
	Otra	11
LDAHX:
	MOVE.W	A0,D7
	LSR.W	#8,D7
	Otra	8
LDALX:
	MOVE.W	A0,D1
	MOVE.B	D1,D7
	Otra	8
LDLHX:
	MOVE.W	A0,D1
	LSR.W	#8,D1
	MOVE.B	D1,D4
	Otra	8
LDLLX:
	MOVE.W	A0,D1
	MOVE.B	D1,D4
	Otra	8
LDCHX:
	MOVE.W	A0,D1
	LSR.W	#8,D1
	MOVE.B	D1,D5
	Otra	8
LDCLX:
	MOVE.W	A0,D1
	MOVE.B	D1,D5
	Otra	8
LDEHX:
	MOVE.W	A0,D1
	LSR.W	#8,D1
	MOVE.B	D1,D6
	Otra	8
LDELX:
	MOVE.W	A0,D1
	MOVE.B	D1,D6
	Otra	8
LDHHX:
	MOVE.W	A0,D1
	MOVE.B	D4,D1
	MOVE.W	D1,D4
	Otra	8
LDHLX:
	MOVE.W	A0,D1
	LSL.W	#8,D1
	MOVE.B	D4,D1
	MOVE.W	D1,D4
	Otra	8
LDBHX:
	MOVE.W	A0,D1
	MOVE.B	D5,D1
	MOVE.W	D1,D5
	Otra	8
LDBLX:
	MOVE.W	A0,D1
	LSL.W	#8,D1
	MOVE.B	D5,D1
	MOVE.W	D1,D5
	Otra	8
LDDHX:
	MOVE.W	A0,D1
	MOVE.B	D6,D1
	MOVE.W	D1,D6
	Otra	8
LDDLX:
	MOVE.W	A0,D1
	LSL.W	#8,D1
	MOVE.B	D6,D1
	MOVE.W	D1,D6
	Otra	8
LDLXA:
	MOVE.W	A0,D1
	MOVE.B	D7,D1
	MOVE.L	D1,A0
	Otra	8
LDLXC:
	MOVE.W	A0,D1
	MOVE.B	D5,D1
	MOVE.L	D1,A0
	Otra	8
LDLXE:
	MOVE.W	A0,D1
	MOVE.B	D6,D1
	MOVE.L	D1,A0
	Otra	8
LDLXL:
	MOVE.W	A0,D1
	MOVE.B	D4,D1
	MOVE.L	D1,A0
	Otra	8
LDLXB:
	MOVE.W	A0,D1
	ROR.W	#8,D5
	MOVE.B	D5,D1
	ROR.W	#8,D5
	MOVE.L	D1,A0
	Otra	8
LDLXD:
	MOVE.W	A0,D1
	ROR.W	#8,D6
	MOVE.B	D6,D1
	ROR.W	#8,D6
	MOVE.L	D1,A0
	Otra	8
LDLXH:
	MOVE.W	A0,D1
	LSR.W	#8,D1
	MOVE.B	D1,D2
	LSL.W	#8,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A0
	Otra	8
LDHXL:
	MOVE.W	A0,D1
	MOVE.B	D1,D2
	LSL.W	#8,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A0
	Otra	8
LDHXA:
	MOVE.W	A0,D1
	ROR.W	#8,D1
	MOVE.B	D7,D1
	ROR.W	#8,D1
	MOVE.L	D1,A0
	Otra	8
LDHXC:
	MOVE.W	A0,D1
	ROR.W	#8,D1
	MOVE.B	D5,D1
	ROR.W	#8,D1
	MOVE.L	D1,A0
	Otra	8
LDHXE:
	MOVE.W	A0,D1
	ROR.W	#8,D1
	MOVE.B	D6,D1
	ROR.W	#8,D1
	MOVE.L	D1,A0
	Otra	8
LDHXB:
	MOVE.W	A0,D1
	MOVE.B	D1,D2
	MOVE.W	D5,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A0
	Otra	8
LDHXD:
	MOVE.W	A0,D1
	MOVE.B	D1,D2
	MOVE.W	D6,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A0
	Otra	8
LDHXH:
	MOVE.W	A0,D1
	MOVE.B	D1,D2
	MOVE.W	D4,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A0
	Otra	8

ADCAHX:	PARDAAS
	MIns	ADDX.B,D7,A0,1,T,X,8
ADDAHX:	PARDAAS
	MIns	ADD.B,D7,A0,1,T,N,8
SBCHX:	PARDAAR
	MIns	SUBX.B,D7,A0,1,T,X,8
SUBHX:	PARDAAR
	MIns	SUB.B,D7,A0,1,T,N,8
ADCALX:	PARDAAS
	MOVE.W	A0,D1
	MIns	ADDX.B,D7,D1,0,T,X,8
ADDALX:	PARDAAS
	MOVE.W	A0,D1
	MIns	ADD.B,D7,D1,0,T,N,8
SBCLX:	PARDAAR
	MOVE.W	A0,D1
	MIns	SUBX.B,D7,D1,0,T,X,8
SUBLX:	PARDAAR
	MOVE.W	A0,D1
	MIns	SUB.B,D7,D1,0,T,N,8
ANDHX:	MIns	AND.B,D7,A0,1,P,N,8
ANDLX:	MOVE.W	A0,D1
	MIns	AND.B,D7,D1,0,P,N,8
ORHX:	MIns	OR.B,D7,A0,1,P,N,8
ORLX:	MOVE.W	A0,D1
	MIns	OR.B,D7,D1,0,P,N,8
XORHX:	MIns	EOR.B,D7,A0,1,P,N,8
XORLX:	MOVE.W	A0,D1
	MIns	EOR.B,D7,D1,0,P,N,8
CPHX:	MIns	CMP.B,D7,A0,1,T,N,8
CPLX:	MOVE.W	A0,D1
	MIns	CMP.B,D7,D1,0,T,N,8


INCHY:
	MOVE.W	A1,D1
	ROR.W	#8,D1
	MOVE.B	D3,D2
	ADDQ.B	#1,D1
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}
	ROR.W	#8,D1
	MOVE.L	D1,A1
	Otra	8
INCLY:
	MOVE.W	A1,D1
	MOVE.B	D3,D2
	ADDQ.B	#1,D1
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}
	MOVE.L	D1,A1
	Otra	8
DECHY:
	MOVE.W	A1,D1
	ROR.W	#8,D1
	MOVE.B	D3,D2
	SUBQ.B	#1,D1
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}
	ROR.W	#8,D1
	MOVE.L	D1,A1
	Otra	8
DECLY:
	MOVE.W	A1,D1
	MOVE.B	D3,D2
	SUBQ.B	#1,D1
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}
	MOVE.L	D1,A1
	Otra	8
LDHYN:
	MOVE.W	A1,D1
	LSL.W	#8,D1
	MOVE.B	(A5)+,D1
	ROR.W	#8,D1
	MOVE.L	D1,A1
	Otra	11
LDLYN:
	MOVE.W	A1,D1
	MOVE.B	(A5)+,D1
	MOVE.L	D1,A1
	Otra	11
LDAHY:
	MOVE.W	A1,D7
	LSR.W	#8,D7
	Otra	8
LDALY:
	MOVE.W	A1,D1
	MOVE.B	D1,D7
	Otra	8
LDLHY:
	MOVE.W	A1,D1
	LSR.W	#8,D1
	MOVE.B	D1,D4
	Otra	8
LDLLY:
	MOVE.W	A1,D1
	MOVE.B	D1,D4
	Otra	8
LDCHY:
	MOVE.W	A1,D1
	LSR.W	#8,D1
	MOVE.B	D1,D5
	Otra	8
LDCLY:
	MOVE.W	A1,D1
	MOVE.B	D1,D5
	Otra	8
LDEHY:
	MOVE.W	A1,D1
	LSR.W	#8,D1
	MOVE.B	D1,D6
	Otra	8
LDELY:
	MOVE.W	A1,D1
	MOVE.B	D1,D6
	Otra	8
LDHHY:
	MOVE.W	A1,D1
	MOVE.B	D4,D1
	MOVE.W	D1,D4
	Otra	8
LDHLY:
	MOVE.W	A1,D1
	LSL.W	#8,D1
	MOVE.B	D4,D1
	MOVE.W	D1,D4
	Otra	8
LDBHY:
	MOVE.W	A1,D1
	MOVE.B	D5,D1
	MOVE.W	D1,D5
	Otra	8
LDBLY:
	MOVE.W	A1,D1
	LSL.W	#8,D1
	MOVE.B	D5,D1
	MOVE.W	D1,D5
	Otra	8
LDDHY:
	MOVE.W	A1,D1
	MOVE.B	D6,D1
	MOVE.W	D1,D6
	Otra	8
LDDLY:
	MOVE.W	A1,D1
	LSL.W	#8,D1
	MOVE.B	D6,D1
	MOVE.W	D1,D6
	Otra	8
LDLYA:
	MOVE.W	A1,D1
	MOVE.B	D7,D1
	MOVE.L	D1,A1
	Otra	8
LDLYC:
	MOVE.W	A1,D1
	MOVE.B	D5,D1
	MOVE.L	D1,A1
	Otra	8
LDLYE:
	MOVE.W	A1,D1
	MOVE.B	D6,D1
	MOVE.L	D1,A1
	Otra	8
LDLYL:
	MOVE.W	A1,D1
	MOVE.B	D4,D1
	MOVE.L	D1,A1
	Otra	8
LDLYB:
	MOVE.W	A1,D1
	ROR.W	#8,D5
	MOVE.B	D5,D1
	ROR.W	#8,D5
	MOVE.L	D1,A1
	Otra	8
LDLYD:
	MOVE.W	A1,D1
	ROR.W	#8,D6
	MOVE.B	D6,D1
	ROR.W	#8,D6
	MOVE.L	D1,A1
	Otra	8
LDLYH:
	MOVE.W	A1,D1
	LSR.W	#8,D1
	MOVE.B	D1,D2
	LSL.W	#8,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A1
	Otra	8
LDHYL:
	MOVE.W	A1,D1
	MOVE.B	D1,D2
	LSL.W	#8,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A1
	Otra	8
LDHYA:
	MOVE.W	A1,D1
	ROR.W	#8,D1
	MOVE.B	D7,D1
	ROR.W	#8,D1
	MOVE.L	D1,A1
	Otra	8
LDHYC:
	MOVE.W	A1,D1
	ROR.W	#8,D1
	MOVE.B	D5,D1
	ROR.W	#8,D1
	MOVE.L	D1,A1
	Otra	8
LDHYE:
	MOVE.W	A1,D1
	ROR.W	#8,D1
	MOVE.B	D6,D1
	ROR.W	#8,D1
	MOVE.L	D1,A1
	Otra	8
LDHYB:
	MOVE.W	A1,D1
	MOVE.B	D1,D2
	MOVE.W	D5,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A1
	Otra	8
LDHYD:
	MOVE.W	A1,D1
	MOVE.B	D1,D2
	MOVE.W	D6,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A1
	Otra	8
LDHYH:
	MOVE.W	A1,D1
	MOVE.B	D1,D2
	MOVE.W	D4,D1
	MOVE.B	D2,D1
	MOVE.L	D1,A1
	Otra	8

ADCAHY:	PARDAAS
	MIns	ADDX.B,D7,A1,1,T,X,8
ADDAHY:	PARDAAS
	MIns	ADD.B,D7,A1,1,T,N,8
SBCHY:	PARDAAR
	MIns	SUBX.B,D7,A1,1,T,X,8
SUBHY:	PARDAAR
	MIns	SUB.B,D7,A1,1,T,N,8
ADCALY:	PARDAAS
	MOVE.W	A1,D1
	MIns	ADDX.B,D7,D1,0,T,X,8
ADDALY:	PARDAAS
	MOVE.W	A1,D1
	MIns	ADD.B,D7,D1,0,T,N,8
SBCLY:	PARDAAR
	MOVE.W	A1,D1
	MIns	SUBX.B,D7,D1,0,T,X,8
SUBLY:	PARDAAR
	MOVE.W	A1,D1
	MIns	SUB.B,D7,D1,0,T,N,8
ANDHY:	MIns	AND.B,D7,A1,1,P,N,8
ANDLY:	MOVE.W	A1,D1
	MIns	AND.B,D7,D1,0,P,N,8
ORHY:	MIns	OR.B,D7,A1,1,P,N,8
ORLY:	MOVE.W	A1,D1
	MIns	OR.B,D7,D1,0,P,N,8
XORHY:	MIns	EOR.B,D7,A1,1,P,N,8
XORLY:	MOVE.W	A1,D1
	MIns	EOR.B,D7,D1,0,P,N,8
CPHY:	MIns	CMP.B,D7,A1,1,T,N,8
CPLY:	MOVE.W	A1,D1
	MIns	CMP.B,D7,D1,0,T,N,8

; --------------------------------------------------------------
LDMHL2:	MLDRR	D4,M,9,20
LDHLM2:	MLDRR	D4,M,8,20
; --------------------------------------------------------------

;	-------------------
;	Instrucciones R-800
;	-------------------

MULUBAB:
	MOVE.W	D5,D4
	LSR.W	#8,D4
	MULU	D7,D4
	OtraT	8

MULUBAC:
	MOVEQ	#0,D4
	MOVE.B	D5,D4
	MULU	D7,D4
	OtraT	8

MULUBAD:
	MOVE.W	D6,D4
	LSR.W	#8,D4
	MULU	D7,D4
	OtraT	8

MULUBAE:
	MOVEQ	#0,D4
	MOVE.B	D6,D4
	MULU	D7,D4
	OtraT	8

MULUWHLBC:
	MULU	D5,D4
	MOVE.W	CCR,D3
	SWAP	D4
	MOVE.W	D4,D6
	CLR.W	D4
	SWAP	D4
	Otra	8

MULUWHLSP:
	MULU	D0,D4
	MOVE.W	CCR,D3
	SWAP	D4
	MOVE.W	D4,D6
	CLR.W	D4
	SWAP	D4
	Otra	8

	IFD	TURBOR
; ---------------------------------------------------------------------
; (turbo R prototype, 10 Nov 2026) R800 multiplies, as openMSX's R800
; (120 cases, Docs/agent_notes/turbor_spike.md): only ED C1/C9/D1/D9
; (MULUB A,B/C/D/E: HL = A*r) and ED C3/F3 (MULUW HL,BC/SP: DE:HL = HL*rr)
; multiply, and only in R800 mode (R8SetCpu writes them into the ED table;
; in Z80 mode they stay ED NOPs). Flags: N X H Y (D3 bits 4-7) kept, S and
; P/V cleared, Z = the whole result is 0, C = it does not fit (MULUB: H not
; 0; MULUW: DE not 0). Cost: 14 and 36 R800 cycles = 7 and 18 T at 3.58 MHz
; with the ED prefix's 1 (the counter is in Z80 units until R800 timing).
R8MULB:	MOVE.W	D5,D1
	LSR.W	#8,D1
	BRA.S	R8MbGo
R8MULC:	MOVEQ	#0,D1
	MOVE.B	D5,D1
	BRA.S	R8MbGo
R8MULD:	MOVE.W	D6,D1
	LSR.W	#8,D1
	BRA.S	R8MbGo
R8MULE:	MOVEQ	#0,D1
	MOVE.B	D6,D1
R8MbGo:	MOVEQ	#0,D4
	MOVE.B	D7,D4
	MULU.W	D1,D4			; HL = A * r
	AND.B	#$F0,D3			; S P/V Z C clear
	TST.W	D4
	BEQ.S	R8MbZ
	CMP.W	#$FF,D4
	BLS.S	R8MbE
	ADDQ.B	#1,D3			; C: more than 8 bits
R8MbE:	Otra	5,14
R8MbZ:	ADDQ.B	#4,D3			; Z
	Otra	5,14

R8MULWBC:
	MOVE.W	D5,D1
	BRA.S	R8MwGo
R8MULWSP:
	MOVE.W	D0,D1			; (D0.W = SP)
R8MwGo:	MULU.W	D1,D4			; DE:HL = HL * rr
	MOVE.L	D4,D1
	CLR.W	D1			; (D1 high word 0 after a handler:
	SWAP	D1			; LD rr,(nn) and CogePag add all of D1)
	MOVE.W	D1,D6			; DE = high word
	AND.L	#$FFFF,D4		; HL = low word
	AND.B	#$F0,D3			; S P/V Z C clear
	TST.W	D1
	BNE.S	R8MwC
	TST.W	D4
	BNE.S	R8MwE
	ADDQ.B	#4,D3			; Z
R8MwE:	Otra	16,36
R8MwC:	ADDQ.B	#1,D3			; C: more than 16 bits
	Otra	16,36

; The S1990 (turbo R): register index on E4h, data on E5h. Register 6
; picks the CPU (openMSX, FS-A1GT boot): bit 5 set = Z80, clear = R800; bit
; 6 set = ROM mode, clear = DRAM mode (60h Z80, 40h R800 ROM, 00h R800
; DRAM). Initial values as openMSX's FS-A1GT at power on.
	CNOP	0,4
S1990Idx:	DC.W	0
S1990Reg:	DC.B	$FF,$FF,$FF,$FF,$FF,$00,$60,$FF
		DC.B	$FF,$FF,$FF,$FF,$FF,$03,$2F,$8B
R800Mode:	DC.B	0		; 0 = Z80, $FF = R800.
		EVEN
OUTE4:	AND.W	#$000F,D1
	MOVE.W	D1,S1990Idx
	RTS
INE4:	MOVE.B	S1990Idx+1,D1
	RTS
OUTE5:	LEA	S1990Reg,A4
	ADD.W	S1990Idx,A4
	MOVE.B	D1,(A4)
	CMP.W	#6,S1990Idx
	BEQ	R8SetCpu
	RTS
INE5:	LEA	S1990Reg,A4
	ADD.W	S1990Idx,A4
	MOVE.B	(A4),D1
	RTS

; The E6h/E7h system timer (S1990): a 16-bit counter at 3.58 MHz / 14
; (openMSX MSXE6Timer). A write to E6h resets it; E6h reads its low byte,
; E7h its high byte. Kept in counter units: TRE6Acc (mod 14 x 65536) moves on a
; frame at each frame start (MiraInter0), plus the cycles into the frame as
; CETime counts them. No BSR here: a port handler runs on the Restas stack.
TRE6Fr:	MACRO				; D1.L = counter units into the frame (A4)
	MOVE.W	CurLine(A3),D1
	CMP.W	#255,D1
	BNE.S	\@L
	MOVE.L	#VPeriodPAL*HPeriod,D1	; line 255 runs to the frame end
	BTST	#1,DVDP9(A3)
	BNE.S	\@F
	MOVE.L	#VPeriodNTSC*HPeriod,D1
	BRA.S	\@F
\@L:	ADDQ.W	#1,D1
	MULU.W	#HPeriod,D1
\@F:	MOVE.W	(A3),A4			; cycles left (sign extended)
	SUB.L	A4,D1
	ENDM
TRE6Rd:	MACRO				; D1.L = the counter (A4)
	TRE6Fr
	ADD.L	TRE6Acc,D1
\@M:	CMP.L	#14*ZCYC*65536,D1
	BCS.S	\@X
	SUB.L	#14*ZCYC*65536,D1
	BRA.S	\@M
\@X:	DIVU.L	#14*ZCYC,D1
	ENDM
INE6:	TRE6Rd
	RTS
INE7:	TRE6Rd
	LSR.W	#8,D1
	RTS
OUTE6:	TRE6Fr
	NEG.L	D1
	ADD.L	#14*ZCYC*65536,D1
	MOVE.L	D1,TRE6Acc		; counter = 0 now
	MOVEQ	#0,D1			; (5.0) D1's high word back to zero
	RTS
	CNOP	0,4
TRE6Acc:	DC.L	0

; (turbo R) The PCM (openMSX TurboRPCM). A4h written: the DAC's byte, heard
; while A5h bit 1 is set (logged with the line and its cycle count as
; PsgLog; PcmFrame plays the log), and the 15.7 kHz count starts again: a
; read of A4h gives the lines (228 Z80 cycles) since the last write, 2 bits.
; A5h: control bits 0-4 (bit 1 = play; a write that clears it silences the
; DAC), bit 7 the comparator (0: no recording input). Not modelled: the
; mute of all sound with bit 1 clear, sample/hold (bit 4), recording.
OUTA4:	MOVE.B	D1,PcmVal
	TRE6Fr
	DIVU.W	#HPeriod,D1
	AND.L	#$FFFF,D1
	ADD.L	PcmFrLn,D1
	MOVE.L	D1,PcmLnW
	MOVEQ	#0,D1			; (5.0) D1's high word back to zero (the core's rule)
	BTST	#1,PcmSt
	BEQ.S	OUTA4X
	MOVE.B	PcmVal,D2
OUTA4L:	CMP.W	#PCMLOGMAX*8,PcmLogN
	BCC.S	OUTA4X
	LEA	PcmLog,A4
	ADDA.W	PcmLogN,A4
	CLR.B	(A4)+
	MOVE.B	D2,(A4)+
	MOVE.W	CurLine(A3),(A4)+
	MOVE.W	(A3),(A4)
	ADDQ.W	#8,PcmLogN
OUTA4X:	RTS
INA4:	TRE6Fr
	DIVU.W	#HPeriod,D1
	AND.L	#$FFFF,D1
	ADD.L	PcmFrLn,D1
	SUB.L	PcmLnW,D1
	AND.L	#3,D1			; (5.0) .L: D1's high word zero
	RTS
OUTA5:	MOVE.B	PcmSt,D2
	AND.B	#$1F,D1
	MOVE.B	D1,PcmSt
	EOR.B	D1,D2
	BTST	#1,D2
	BEQ.S	OUTA4X
	MOVE.B	PcmVal,D2		; bit 1 set: the byte held plays,
	BTST	#1,D1
	BNE	OUTA4L
	MOVE.B	#$80,D2			; cleared: silence.
	BRA	OUTA4L
INA5:	MOVE.B	PcmSt,D1
	RTS
	CNOP	0,4
PcmFrLn:	DC.L	0		; lines before this frame (MiraInter0)
PcmLnW:		DC.L	0		; the line of the last A4h write
PcmLogN:	DC.W	0		; bytes in PcmLog
PcmLev:		DC.W	0		; the DAC's level (FMXMix units)
PcmSt:		DC.B	0		; A5h
PcmVal:		DC.B	$80		; A4h's last byte
	EVEN

; D1.B = S1990 register 6. A change of bit 5 (0 = R800) hands over to the
; other CPU at the end of the instruction, as openMSX: the FS-A1GT switches
; with OTIR (1288h: E5h = 40h, then 60h), whose step must end on the Z80
; (B, HL, the PC back to the OTIR) before the R800 runs; the Z80 later
; takes the OTIR up again. Here the line's remaining cycles go to R8SvCnt
; and the counter to 0, so the instruction's Otra (or the block's yield)
; ends in MiraInter, which gives them back and swaps (R8PendDo), as EI
; does with EIForce. Called from an OUT handler: D2 untouched; trashes D1.
R8SetCpu:
	BTST	#5,D1
	SEQ	D1			; FFh: the R800 wanted
	MOVE.B	D1,R8Want
	CMP.B	R800Mode,D1
	BEQ.S	R8SetEnd
	TST.B	R8Pend
	BNE.S	R8SetEnd
	ST	R8Pend
	MOVE.W	(A3),R8SvCnt
	CLR.W	(A3)
R8SetEnd:
	RTS

	IFD	PERF
; (debug, PERF builds) MiraInter's PC log, every 32nd of the first 4096*32
; line ends after
; power on / reset: the PC of the opcode fetched (D2), the CPU and A8.
; Trashes D1.
TRPcLog:
	ADDQ.B	#1,TRPcDiv		; every 32nd line end
	MOVE.B	TRPcDiv,D1
	AND.B	#31,D1
	BNE.S	MiraTRPd
	MOVE.L	A4,TRPcSv
	MOVE.L	TRPcPtr,A4
	CMP.L	#TRPcEnd,A4
	BCC.S	MiraTRPc
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	SUBQ.W	#1,D1
	MOVE.W	D1,(A4)+
	MOVE.B	R800Mode,(A4)+
	MOVE.B	DA8(A3),(A4)+
	MOVE.L	A4,TRPcPtr
MiraTRPc:
	MOVE.L	TRPcSv,A4
MiraTRPd:
	JMP	MiraInterL
	ENDC

; MiraInter, a CPU switch pending: the cycles back; the opcode fetched (D2)
; not run yet: A5 back to it, the R800-only ED opcodes and the register
; context switched (R8Swap, by JSR: A7 is the page's Restas entry here, the
; one return address its stack), the new CPU's opcode fetched; then the
; line end if the counter is still negative (MiraInter's own checks), else
; on with the new CPU.
R8PendDo:
	SF	R8Pend
	MOVE.W	R8SvCnt,D1
	ADD.W	D1,(A3)
	MOVE.B	R8Want,D1
	CMP.B	R800Mode,D1
	BEQ.S	R8PdGo
	SUBQ.W	#1,A5
	LEA	INSED,A4
	TST.B	D1
	BEQ.S	R8PdZ
	MOVE.L	#R8MULB,$C1*4(A4)
	MOVE.L	#R8MULC,$C9*4(A4)
	MOVE.L	#R8MULD,$D1*4(A4)
	MOVE.L	#R8MULE,$D9*4(A4)
	MOVE.L	#R8MULWBC,$C3*4(A4)
	MOVE.L	#R8MULWSP,$F3*4(A4)
	BRA.S	R8PdS
R8PdZ:	MOVE.L	#EDNOP,$C1*4(A4)
	MOVE.L	#EDNOP,$C9*4(A4)
	MOVE.L	#EDNOP,$D1*4(A4)
	MOVE.L	#EDNOP,$D9*4(A4)
	MOVE.L	#EDNOP,$C3*4(A4)
	MOVE.L	#EDNOP,$F3*4(A4)
R8PdS:	JSR	R8Swap
	IFD	R8SITE
	JSR	R8CostSet		; the new CPU's costs
	ENDC
	MOVE.B	(A5)+,D2
R8PdGo:	TST.W	(A3)
	BMI.L	MiraInterN
	JMP	([A3,D2.W*8])

; Save the running CPU's context, load the other's (JSR'd: A7 = the page's
; Restas entry under the return address).
R8Swap:	MOVE.L	(A7)+,R8Ret
	LEA	R8CtxZ,A4
	TST.B	R800Mode
	BEQ.S	R8SwS
	LEA	R8CtxR,A4
R8SwS:	MOVEM.L	D0/D3-D7/A0/A1,(A4)
	MOVE.W	A5,D1
	SUB.W	(A7),D1			; PC (the next instruction)
	MOVE.W	D1,32(A4)
	MOVE.L	PEXX(A3),34(A4)
	MOVE.W	PEXX+4(A3),38(A4)
	MOVE.B	I(A3),40(A4)
	MOVE.B	IFF(A3),41(A4)
	MOVE.B	R(A3),42(A4)
	MOVE.B	ModoInt(A3),43(A4)
	MOVE.B	HaltDat(A3),44(A4)
	MOVE.B	DatDAA(A3),45(A4)
	LEA	R8CtxR,A4
	TST.B	R800Mode
	BEQ.S	R8SwL
	LEA	R8CtxZ,A4
R8SwL:	NOT.B	R800Mode
	MOVEM.L	(A4),D0/D3-D7/A0/A1
	MOVE.L	34(A4),PEXX(A3)
	MOVE.W	38(A4),PEXX+4(A3)
	MOVE.B	40(A4),I(A3)
	MOVE.B	41(A4),IFF(A3)
	MOVE.B	42(A4),R(A3)
	MOVE.B	43(A4),ModoInt(A3)
	MOVE.B	44(A4),HaltDat(A3)
	MOVE.B	45(A4),DatDAA(A3)
	TST.B	R8Fresh
	BEQ.S	R8SwF
	SF	R8Fresh			; R800 power on: F and F' FFh
	MOVEQ	#0,D3			; (Flags_Pop is built by now)
	MOVE.B	Flags_Pop+$FF*4(A3),D3
	SWAP	D3
	MOVE.B	Flags_Pop+$FF*4(A3),D3
R8SwF:	MOVEQ	#0,D1
	MOVE.W	32(A4),D1
	CogePag	D1,A5			; PC with today's paging
	LEA	Restas(A3,D1.W*8),A7
	MOVE.L	R8Ret,-(A7)
	MOVE.W	D0,D1
	CogePagS D1,A6			; SP likewise
	RTS
	IFD	R8SITE
; The cost sites' values for the running CPU (R800Mode): the Z80 column
; (its cycles x 2, 7.16 MHz ticks) or the R800's (openMSX's, measured in
; Docs/agent_notes/r800time.tsv) into R8CostO/R8CostH. No self-modifying
; code, so no cache flush. JSR'd from R8PendDo (no further calls: A7 is the
; Restas table there) and R8Reset. Trashes D1 and A4.
R8CostSet:
	MOVEM.L	D2/A0/A1,R8CsSv
	LEA	R8OZTab,A0
	LEA	R8HZTab,A1
	TST.B	R800Mode
	BEQ.S	R8CsGo
	LEA	R8ORTab,A0
	LEA	R8HRTab,A1
R8CsGo:	LEA	R8CostO,A4
	MOVE.W	#R8NOT-1,D1
R8CsO:	MOVE.W	(A0)+,(A4)+
	DBF	D1,R8CsO
	LEA	R8CostH,A4
	MOVE.W	#R8NHT-1,D1
R8CsH:	MOVE.W	(A1)+,(A4)+
	DBF	D1,R8CsH
	MOVEM.L	R8CsSv,D2/A0/A1
	RTS
R8CsSv:	DC.L	0,0,0
R8LnSv:	DC.L	0
	ENDC

; ED table back to the Z80's NOPs (trashes A4).
R8EdZ80:
	LEA	INSED,A4
	MOVE.L	#EDNOP,$C1*4(A4)
	MOVE.L	#EDNOP,$C9*4(A4)
	MOVE.L	#EDNOP,$D1*4(A4)
	MOVE.L	#EDNOP,$D9*4(A4)
	MOVE.L	#EDNOP,$C3*4(A4)
	MOVE.L	#EDNOP,$F3*4(A4)
	RTS

; Power ON / reset: S1990 index 0, register 6 = Z80; the Z80 runs (its
; registers are the live ones the reset sets) and the R800's context is its
; power-on state as openMSX (tools/make_r800swap.py, buffer R0): every
; register pair and SP FFFFh, PC 0000h, I 00h, IM 0, DI; the BIOS parks it
; in CHGCPU at boot. Not from an OUT: the 68k stack is the real one here.
R8Reset:
	MOVEM.L	D1/A4,-(SP)
	CLR.W	S1990Idx
	MOVE.B	#$60,S1990Reg+6
	SF	R800Mode
	SF	R8Pend
	IFD	R8SITE
	JSR	R8CostSet
	ENDC
	CLR.W	TRSCNx
	SF	TRSCVb
	IFD	PERF
	MOVE.L	#TRPcRing,TRPcPtr	; (debug) the PC log from here
	MOVE.L	#TRDkBuf,TRDkPtr	; (debug) the disk trap log too
	ENDC
	CLR.B	T8F4
	CLR.L	PcmFrLn			; (turbo R) PCM: stopped, level centre.
	CLR.L	PcmLnW
	CLR.W	PcmLogN
	CLR.W	PcmLev
	SF	PcmSt
	MOVE.B	#$80,PcmVal
	BSR	R8EdZ80			; (5.0: BSR.S out of range on R8GEN)
	LEA	R8CtxR,A4
	MOVEQ	#R8CtxLen/4-1,D1
R8RsC:	CLR.L	(A4)+
	DBRA	D1,R8RsC
	MOVEQ	#-1,D1
	MOVE.W	D1,R8CtxR+2		; SP
	MOVE.W	D1,R8CtxR+10		; HL
	MOVE.W	D1,R8CtxR+14		; BC
	MOVE.W	D1,R8CtxR+18		; DE
	MOVE.L	#$00FF00FF,R8CtxR+20	; A, A'
	MOVE.W	D1,R8CtxR+26		; IX
	MOVE.W	D1,R8CtxR+30		; IY
	MOVE.L	D1,R8CtxR+34		; HL' BC' DE'
	MOVE.W	D1,R8CtxR+38
	MOVE.B	#$7F,R8CtxR+43		; IM 0 (as IM0)
	ST	R8Fresh			; F, F' at the first load
	MOVEM.L	(SP)+,D1/A4
	RTS

; Register context of each CPU: D0 (SP), D3 (F, F'), D4-D7 (HL BC DE, A
; and A'), A0/A1 (IX IY) at 0; PC 32; EXX set 34; I 40; IFF 41; R 42;
; ModoInt 43; HaltDat 44; DatDAA 45. The running CPU's is in the registers.
R8CtxLen=48
	CNOP	0,4
R8CtxZ:	DS.B	R8CtxLen
R8CtxR:	DS.B	R8CtxLen
R8Ret:	DC.L	0
R8Fresh:	DC.B	0
R8Pend:		DC.B	0		; a CPU switch at the instruction's end
R8Want:		DC.B	0		; the CPU it is for (as R800Mode)
	EVEN
R8SvCnt:	DC.W	0		; the line's cycles meanwhile
	IFD	PERF
	CNOP	0,4
TRPcDiv:	DC.B	0
	EVEN
TRPcSv:		DC.L	0		; (debug) PC ring (MiraInter):
TRPcPtr:	DC.L	TRPcRing	; next entry, then 4096 entries of
	ENDC
	IFD	PERF
; (debug, PERF builds) the disk trap log: ED10-ED15 log a record at the
; trap ('E') and one at the next opcode fetched after it ('R', the return:
; that opcode's handler is swapped for TRDkRet once). 16 bytes: kind, ED
; opcode, A, F (68k form, bit 0 = C), BC, DE, HL, Z80 PC (after the
; opcode), A8, ExpReg+1, R800Mode, 0. The first 1024 after a reset.
TRDkLog:	MACRO
	MOVE.L	TRDkPtr,A4
	CMP.L	#TRDkEnd,A4
	BCC.S	\@
	MOVE.B	#\1,(A4)+
	MOVE.B	TRDkOp,(A4)+
	MOVE.B	D7,(A4)+
	MOVE.B	D3,(A4)+
	MOVE.W	D5,(A4)+
	MOVE.W	D6,(A4)+
	MOVE.W	D4,(A4)+
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	MOVE.W	D1,(A4)+
	MOVE.B	DA8(A3),(A4)+
	MOVE.B	ExpReg+1,(A4)+
	MOVE.B	R800Mode,(A4)+
	CLR.B	(A4)+
	MOVE.L	A4,TRDkPtr
\@:
	ENDM
TRDkEnt:
	MOVE.L	A4,TRDkSv
	MOVE.L	D1,TRDkSv+4
	MOVE.B	D2,TRDkOp
	TRDkLog	'E'
	MOVE.W	D2,D1			; the next opcode (same high byte)
	MOVE.B	(A5),D1
	MOVE.W	D1,TRDkNx
	MOVE.L	(A3,D1.W*8),TRDkNxP
	MOVE.L	#TRDkRet,(A3,D1.W*8)
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	SUB.B	#$10,D1
	MOVE.L	(TRDkOrig.L,D1.W*4),TRDkJmp
	MOVE.L	TRDkSv+4,D1
	MOVE.L	TRDkSv,A4
	JMP	([TRDkJmp.L])
TRDkRet:
	MOVE.L	A4,TRDkSv
	MOVE.L	D1,TRDkSv+4
	TRDkLog	'R'
	MOVE.W	TRDkNx,D1
	MOVE.L	TRDkNxP,(A3,D1.W*8)
	MOVE.L	TRDkSv+4,D1
	MOVE.L	TRDkSv,A4
	JMP	([TRDkNxP.L])
	CNOP	0,4
TRDkSv:		DC.L	0,0
TRDkPtr:	DC.L	TRDkBuf
TRDkNxP:	DC.L	0
TRDkJmp:	DC.L	0
TRDkOrig:	DC.L	0,0,0,0,0,0
TRDkNx:		DC.W	0
TRDkOp:		DC.B	0
	EVEN
	ENDC
	EVEN

; ---------------------------------------------------------------------
; Expanded slots (turbo R: slots 0 and 3, e = 0 and 1). AmiMSX's primary
; slot rows (SLOTS: first 8 KB half of each page, SUBSLOTS: second half,
; restas words in SLOTSR / SUBSLOTSR) hold the selected sub-slot of each
; page; ExpA / ExpB hold all four sub-slots' rows, [e][sub][page] {read,
; write}. A write to FFFFh in slot 0 or 3 (hooked writes, ExpFFFF in the
; slot's routine for E000h-FFFFh) sets the register, copies the selected
; rows in (ExpSel) and rebuilds the pages (OUTA8). Reads of FFFFh return
; the register inverted: ExpSel puts it at FFFFh of page 3's sub-slot and
; puts back the byte it covered when it moves. Empty sub-slots read FFh
; (ExpEmpty, one FFFFh byte per expanded slot) and write to NORAM.
; Not hooked (as megaROM mappers): PUSH, LDIR, LD (nn),HL, (IX+d) writes.
; Not yet: the mapper segment in page 3 also seen through pages 0-2 shows
; the register at offset 3FFFh.

; \1 = e: the ~register at FFFFh of page 3's selected sub-slot (its read
; row in ExpB). Trashes D1/A4. No stack.
EXPIMG:	MACRO
	MOVE.L	ExpImgP+(\1*4),A4
	MOVE.B	ExpImgB+\1,(A4)		; the covered byte back
	MOVEQ	#0,D1
	MOVE.B	ExpReg+\1,D1
	LSR.B	#6,D1
	LSL.W	#5,D1			; sub-slot of page 3 * 32
	MOVE.L	(ExpB+(\1*128)+24,D1.W),A4
	ADD.L	#$FFFF,A4
	MOVE.L	A4,ExpImgP+(\1*4)
	MOVE.B	(A4),ExpImgB+\1
	MOVE.B	ExpReg+\1,D1
	NOT.B	D1
	MOVE.B	D1,(A4)
	ENDM

	CNOP	0,4
ExpA:	DS.B	2*128
ExpB:	DS.B	2*128
ExpImgP:	DC.L	ExpDummy,ExpDummy
ExpSave:	DS.L	6
ExpTmpW:	DC.W	0
ExpReg:		DC.B	0,0		; secondary slot registers, slots 0 and 3
ExpImgB:	DC.B	0,0
ExpDummy:	DC.B	0
TRFirmOK:	DC.B	0		; the FS-A1GT firmware is in TRRom (TRLoad)
TRMach:		DC.B	0		; (5.0) this run is the turbo R (TRMachSet)
TRHw:		DC.B	0		; (5.0) turbo R hardware on (TRMachSet)
T8F4:		DC.B	0		; reset status register (F4h)
ExpSlot0:	DC.B	0		; slot 0 expanded too (the turbo R machine;
					; C-BIOS does not boot with it, openMSX)
	EVEN
RtcTabP:	DC.L	TABLAB4		; The clock chip's RAM (INB5, OUTB5): the
TRRtc:		DS.B	64		; prefs' block, or the GT's (TRRtcInit).

; Power ON / reset (machine set-up, after slot 3's RAM rows): sub-slot 0
; of slots 0 and 3 = what the set-up put in the primary slot, sub-slots
; 1-3 empty, registers 0. Slot 3 always, slot 0 when ExpSlot0 is set.
; (5.0) Without the turbo R hardware (TRHw, TRMachSet) slot 3 is not
; expanded, as in the normal build. Real stack here.
ExpInit:
	MOVEM.L	D0-D3/A0-A2,-(SP)
	SF	ExpSlot0
	BSR	TRMachSet
	MOVE.L	#TABLAB4,RtcTabP
	TST.B	TRMach
	BEQ.S	ExpIMach
	MOVE.L	#TRRtc,RtcTabP
ExpIMach:
	BSR	TRPorts
	BSR	TRKReset		; (5.0) the kanji ROM's latches
	LEA	ExpEmpty,A0
	MOVE.W	#$4002-1,D0
ExpIF:	ST	(A0)+
	DBF	D0,ExpIF
	CLR.W	ExpReg
	MOVE.L	#ExpDummy,ExpImgP
	MOVE.L	#ExpDummy,ExpImgP+4
	LEA	ExpA,A0
	MOVEQ	#0,D2			; e
ExpIE:	MOVEQ	#4-1,D1			; sub-slots
ExpIS:	MOVE.L	#NOMEM-$0000,(A0)+
	MOVE.L	#NORAM-$0000,(A0)+
	MOVE.L	#NOMEM-$4000,(A0)+
	MOVE.L	#NORAM-$4000,(A0)+
	MOVE.L	#NOMEM-$8000,(A0)+
	MOVE.L	#NORAM-$8000,(A0)+
	MOVE.L	#ExpEmpty+1-$C000,D0
	ADD.L	D2,D0
	MOVE.L	D0,(A0)+
	MOVE.L	#NORAM-$C000,(A0)+
	DBF	D1,ExpIS
	ADDQ.W	#1,D2
	CMP.W	#2,D2
	BNE.S	ExpIE
	LEA	ExpA,A0
	LEA	ExpB,A1
	MOVE.W	#(2*128/4)-1,D0
ExpIB:	MOVE.L	(A0)+,(A1)+
	DBF	D0,ExpIB
	LEA	SLOTS(A3),A0		; sub-slot 0 = the primary slot's rows
	LEA	ExpA,A1
	LEA	ExpB,A2
	BSR	ExpICp
	LEA	SLOTS+96(A3),A0
	LEA	ExpA+128,A1
	LEA	ExpB+128,A2
	BSR	ExpICp
	TST.B	TRHw			; (5.0) no turbo R hardware: slots 0
	BNE.S	ExpIHw			; and 3 not expanded (the E000h-FFFFh
	MOVE.L	#OtraInstr,$6BC(A3)	; write routines back to the plain
	MOVE.L	#OtraInstr,$65C(A3)	; ones, from a turbo R run before)
	BRA	ExpIRet
ExpIHw:
	TST.B	TRMach			; the turbo R machine (FS-A1GT)
	BEQ.S	ExpINoTR
	BSR	TRSlots
ExpINoTR:
	MOVE.L	#ExpFFFF,$6BC(A3)	; slot 3, E000h-FFFFh
	MOVEQ	#1,D1
	BSR	ExpSel
	TST.B	ExpSlot0
	BEQ.S	ExpINo0
	MOVE.L	#ExpFFFF,$65C(A3)	; slot 0
	MOVE.L	#ExpFFFF,PagRuts+$1C	; page 3 in slot 0 at reset
	MOVEQ	#0,D1
	BSR	ExpSel
ExpINo0:
; The page bounds (Desbor: host address of each 8 KB half's start + 1 and
; end, as OUTA8 sets them) for A8 = 00h. The NOP at a page's edge (DESNOP)
; re-reads the page from them: left from before the reset they did not
; cover the GT's BIOS, whose reset jumps to a NOP (126Bh) before any OUT
; (A8h), and DESNOP found the same NOP again for ever.
	LEA	SLOTS(A3),A0
	LEA	SUBSLOTS(A3),A1
	LEA	RESTA0+Desbor(A3),A2
	MOVEQ	#1,D1			; Z80 start of the page + 1
	MOVEQ	#4-1,D0
ExpIDb:	MOVE.L	(A0),D2			; first half
	ADD.L	D1,D2
	MOVE.L	D2,(A2)+
	ADD.L	#$2000-1,D2
	MOVE.L	D2,(A2)+
	MOVE.L	(A1),D2			; second half
	ADD.L	D1,D2
	ADD.L	#$2000,D2
	MOVE.L	D2,(A2)+
	ADD.L	#$2000-1,D2
	MOVE.L	D2,(A2)+
	ADD.L	#$4000,D1
	ADDQ.W	#8,A0
	ADDQ.W	#8,A1
	DBF	D0,ExpIDb
ExpIRet:
	MOVEM.L	(SP)+,D0-D3/A0-A2
	RTS
; (5.0) TRMach: this run is the turbo R machine, machine 3 (DirPrefs+$10)
; with the firmware loaded. TRHw: the turbo R hardware (expanded slots 0
; and 3 with their write hooks, the turbo R ports, sprite collisions per
; line): on the turbo R machine, and on every machine when the firmware
; is not there (as before 5.0's machine entry: the R800 and sub-slot test
; cartridges run on C-BIOS). With the firmware loaded, MSX, MSX2 and
; MSX2+ are the normal build's machines. Power ON / reset, real stack.
TRMachSet:
	SF	TRMach
	ST	TRHw
	TST.B	TRFirmOK
	BEQ.S	TRMsX
	SF	TRHw
	CMP.B	#3,DirPrefs+$10
	BNE.S	TRMsX
	ST	TRMach
	ST	TRHw
TRMsX:	RTS
; A0 primary slot rows to sub-slot 0 at A1 (ExpA) and A2 (ExpB); a page 3
; read from the shared NOMEM goes to this slot's ExpEmpty (the page 3 read
; the loop above put in the row).
ExpICp:	MOVE.L	24(A1),D3		; ExpEmpty read of this slot
	MOVEQ	#8-1,D0
ExpICL:	MOVE.L	(A0),(A1)+
	MOVE.L	(A0)+,(A2)+
	DBF	D0,ExpICL
	CMP.L	#NOMEM-$C000,-8(A1)
	BNE.S	ExpICX
	MOVE.L	D3,-8(A1)
	MOVE.L	D3,-8(A2)
ExpICX:	RTS

; D1.W = e (0 slot 0, 1 slot 3): the selected sub-slot of each page into
; the primary slot's rows and restas words, then the register image.
; Trashes D1/A4. No stack (it runs with A7 = the page's Restas entry).
ExpSel:
	MOVEM.L	D2-D4/A0-A2,ExpSave
	LEA	ExpReg,A4
	MOVEQ	#0,D2
	MOVE.B	(A4,D1.W),D2
	MOVE.W	D1,D3
	LSL.W	#7,D3			; e*128
	LEA	ExpA,A0
	ADD.W	D3,A0
	LEA	ExpB,A1
	ADD.W	D3,A1
	LEA	SLOTS(A3),A2
	LEA	SLOTSR(A3),A4
	TST.W	D1
	BEQ.S	ExpS0
	LEA	96(A2),A2		; slot 3
	LEA	24(A4),A4
ExpS0:	MOVEQ	#0,D3			; page*8
ExpSL:	MOVE.W	D2,D4
	AND.W	#3,D4
	LSL.W	#5,D4
	ADD.W	D3,D4
	MOVE.L	(A0,D4.W),(A2)
	MOVE.L	4(A0,D4.W),4(A2)
	MOVE.L	(A1,D4.W),SUBSLOTS-SLOTS(A2)
	MOVE.L	4(A1,D4.W),SUBSLOTS-SLOTS+4(A2)
	MOVE.W	2(A2),(A4)
	MOVE.W	SUBSLOTS-SLOTS+2(A2),SUBSLOTSR-SLOTSR(A4)
	ADDQ.W	#8,A2
	ADDQ.W	#2,A4
	LSR.B	#2,D2
	ADDQ.W	#8,D3
	CMP.W	#32,D3
	BNE.S	ExpSL
	TST.W	D1
	BNE.S	ExpSI1
	EXPIMG	0
	BRA.S	ExpSX
ExpSI1:	EXPIMG	1
ExpSX:	MOVEM.L	ExpSave,D2-D4/A0-A2
	RTS

; PagRuts entry for E000h-FFFFh of slots 0 and 3 (reached by JMP from a
; hooked write: A4 = the byte written, D1 = 7).
ExpFFFF:
	MOVE.L	A4,D1
	SUB.L	PagWrite+28(A3),D1
	CMP.W	#$FFFF,D1
	BEQ.S	ExpFW
	Otra2
ExpFW:	MOVE.B	(A4),D1
	TST.B	DA8(A3)			; page 3 in slot 3 (else slot 0)?
	BMI.S	ExpF3
	MOVE.B	D1,ExpReg
	MOVEQ	#0,D1
	BRA.S	ExpFS
ExpF3:	MOVE.B	D1,ExpReg+1
	MOVEQ	#1,D1
ExpFS:	BSR	ExpSel
	MOVE.B	DA8(A3),D1
	JSR	OUTA8			; pages rebuilt (same frame as an OUT)
	Otra2

; The FS-A1GT's slot map (openMSX's Panasonic_FS-A1GT.xml), the banks
; TRLoad put in TRRom: 0-0 BIOS and BASIC (0000h-7FFFh), 0-2 MSX-MUSIC
; (4000h), 0-3 the opening ROM (4000h); 3-0 the RAM mapper (as set up), 3-1
; the Sub ROM (0000h) and the kanji driver (4000h-BFFFh). Empty for now:
; 3-2 the disk ROM (bank 0 at reset; TRDskBk, TRDskPatch). Empty for now:
; 3-3 (the firmware's software) and slot 2 (external; the 4.x set-up's
; Sub ROM and Disk ROM out of it). The
; ROM pages write to NORAM. No R800 DRAM mode: the ROMs read from ROM, not
; from the copy the BIOS makes in RAM. Real stack (ExpInit).
TRSlots:
	LEA	TRMap(PC),A0
TRSlL:	MOVE.W	(A0)+,D0		; row: e*128 + sub*32 + page*8
	BMI.S	TRSlX
	MOVE.W	D0,D1
	LSR.W	#3,D1
	AND.L	#3,D1
	MOVEQ	#14,D2
	LSL.L	D2,D1			; page*4000h
	MOVE.W	(A0)+,D2		; bank (-1: empty)
	BMI.S	TRSlE
	MULU	#$4100,D2
	ADD.L	#TRRom,D2
	BRA.S	TRSlP
TRSlE:	MOVE.L	#NOMEM,D2
TRSlP:	SUB.L	D1,D2
	LEA	ExpA,A1
	MOVE.L	D2,(A1,D0.W)
	LEA	ExpB,A1
	MOVE.L	D2,(A1,D0.W)
	BRA.S	TRSlL
TRSlX:	MOVE.L	#NOMEM-$0000,SLOT2
	MOVE.L	#NOMEM-$0000,SUBSLOT2
	MOVE.L	#NOMEM-$4000,SLOT2+8
	MOVE.L	#NOMEM-$4000,SUBSLOT2+8
	ST	ExpSlot0
	MOVE.L	#TRDskBk,INSED+($17*4)	; the disk ROM's bank routine (7FD0h)
	IFD	PERF
	CMP.L	#TRDkEnt,INSED+($10*4)	; (debug) the disk trap log
	BEQ.S	TRSlD
	LEA	INSED+($10*4),A1
	LEA	TRDkOrig,A0
	MOVEQ	#6-1,D0
TRSlI:	MOVE.L	(A1),(A0)+
	MOVE.L	#TRDkEnt,(A1)+
	DBF	D0,TRSlI
TRSlD:
	ENDC
	RTS
; (5.0) The turbo R ports (S1990, E6h timer, PCM, A7h, E9h, F4h, and the
; mapper ports through sub-slot 3-0) with the turbo R hardware (TRHw);
; otherwise the normal build's.
; Real stack (ExpInit).
TRPorts:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	MOVEQ	#8,D0			; column: 4 normal, 8 turbo R
	TST.B	TRHw
	BNE.S	TRPt0
	MOVEQ	#4,D0
TRPt0:	LEA	TRPTab(PC),A0
TRPtL:	MOVE.L	(A0),D1			; the table entry (0: end)
	BEQ.S	TRPtX
	MOVE.L	D1,A1
	MOVE.L	(A0,D0.W),(A1)
	LEA	12(A0),A0
	BRA.S	TRPtL
TRPtX:	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS
TRPTab:	DC.L	INS+($A4*4),InXX,INA4
	DC.L	INS+($A5*4),InXX,INA5
	DC.L	INS+($A7*4),InXX,T8INA7
	DC.L	INS+($E4*4),InXX,INE4
	DC.L	INS+($E5*4),InXX,INE5
	DC.L	INS+($E6*4),InXX,INE6
	DC.L	INS+($E7*4),InXX,INE7
	DC.L	INS+($E9*4),InXX,T8INE9
	DC.L	INS+($F4*4),InXX,T8INF4
	DC.L	OUTS+($A4*4),OutXX,OUTA4
	DC.L	OUTS+($A5*4),OutXX,OUTA5
	DC.L	OUTS+($E4*4),OutXX,OUTE4
	DC.L	OUTS+($E5*4),OutXX,OUTE5
	DC.L	OUTS+($E6*4),OutXX,OUTE6
	DC.L	OUTS+($F4*4),OutXX,T8OUTF4
	DC.L	OUTS+($FC*4),OUTFC,T8OUTFC	; the mapper through sub-slot 3-0
	DC.L	OUTS+($FD*4),OUTFD,T8OUTFD
	DC.L	OUTS+($FE*4),OUTFE,T8OUTFE
	DC.L	OUTS+($FF*4),OUTFF,T8OUTFF
	DC.L	0
TRMap:	DC.W	0+0*32+0*8,0		; 0-0 page 0: BIOS
	DC.W	0+0*32+1*8,1		; 0-0 page 1: BASIC
	DC.W	0+0*32+2*8,-1		; 0-0 page 2: empty
	DC.W	0+2*32+1*8,2		; 0-2 page 1: MSX-MUSIC
	DC.W	0+3*32+1*8,3		; 0-3 page 1: opening ROM
	DC.W	128+1*32+0*8,4		; 3-1 page 0: Sub ROM
	DC.W	128+1*32+1*8,5		; 3-1 page 1: kanji driver
	DC.W	128+1*32+2*8,6		; 3-1 page 2: kanji driver
	DC.W	128+2*32+1*8,7		; 3-2 page 1: disk ROM, bank 0
	DC.W	-1

; (5.0) The turbo R's kanji ROM, as openMSX's MSXKanji (checked with
; tools/make_kanjitest.py on its FS-A1GT). Level 1 is the font's first
; 128 KB: address = D9h (6 bits) x 800h + D8h (6 bits) x 20h + a 5-bit
; counter; level 2 the second 128 KB, DBh and DAh the same way. A write to
; either port of a pair sets its 6 bits (bits 6-7 ignored) and the counter
; to 0; a read of D9h/DBh gives the byte and counts on, wrapping at 32 (one
; 16x16 character); D8h/DAh read FFh. The pairs are independent. Power on
; and reset: both addresses 0. TRKB1/TRKB2: the host address of the
; character; TRKC1/TRKC2: the counter (counts as a byte, masked on read).
; OUT: D1 the byte, high word zero (zero again on return). IN: D1, A4.
TROutD8:
	AND.W	#$3F,D1
	AND.W	#$0FC0,TRKL1
	OR.W	D1,TRKL1
	BRA.S	TRKS1
TROutD9:
	AND.W	#$3F,D1
	LSL.W	#6,D1
	AND.W	#$003F,TRKL1
	OR.W	D1,TRKL1
TRKS1:	MOVE.W	TRKL1,D1
	LSL.L	#5,D1
	ADD.L	TRKFont,D1
	MOVE.L	D1,TRKB1
	SF	TRKC1
	MOVEQ	#0,D1
	RTS
TROutDA:
	AND.W	#$3F,D1
	AND.W	#$0FC0,TRKL2
	OR.W	D1,TRKL2
	BRA.S	TRKS2
TROutDB:
	AND.W	#$3F,D1
	LSL.W	#6,D1
	AND.W	#$003F,TRKL2
	OR.W	D1,TRKL2
TRKS2:	MOVE.W	TRKL2,D1
	LSL.L	#5,D1
	ADD.L	TRKFont,D1
	ADD.L	#$20000,D1
	MOVE.L	D1,TRKB2
	SF	TRKC2
	MOVEQ	#0,D1
	RTS
TRInD9:	MOVEQ	#$1F,D1
	AND.B	TRKC1,D1
	ADDQ.B	#1,TRKC1
	MOVE.L	TRKB1,A4
	MOVE.B	(A4,D1.W),D1
	RTS
TRInDB:	MOVEQ	#$1F,D1
	AND.B	TRKC2,D1
	ADDQ.B	#1,TRKC2
	MOVE.L	TRKB2,A4
	MOVE.B	(A4,D1.W),D1
	RTS
; Power on / reset (ExpInit), and once the font is loaded (TRKLoad).
TRKReset:
	CLR.L	TRKL1			; TRKL1, TRKL2
	CLR.W	TRKC1			; TRKC1, TRKC2
	MOVE.L	TRKFont,TRKB1
	MOVE.L	TRKFont,TRKB2
	ADD.L	#$20000,TRKB2
	RTS
	CNOP	0,4
TRKFont:	DC.L	0		; the font, 256 KB (TRKLoad; 0: no file)
TRKB1:		DC.L	0
TRKB2:		DC.L	0
TRKL1:		DC.W	0		; D9h:D8h, 6 bits each
TRKL2:		DC.W	0		; DBh:DAh
TRKC1:		DC.B	0
TRKC2:		DC.B	0

; turbo R ports (values as openMSX's FS-A1GT): A7h reads the pause switch
; (bit 0, off) and the LEDs are not shown; E9h is the MIDI 8251's status
; (05h, nothing received); F4h the reset status register, 00h at power on
; and reset, bits 7 and 5 written (bit 5 kept once set).
T8INA7:	MOVEQ	#0,D1
	RTS

; ED17 at 7FD0h of the disk ROM (TRDskPatch: was LD (7FF0h),A, then RET):
; bank A & 3 into 3-2 page 1's rows; the page's rows and the PC rebuilt
; (ExpSel, OUTA8) when 3-2 is page 1's sub-slot. The RET after it runs in
; the new bank (the same bytes in all four).
TRDskBk:
	MOVEQ	#3,D1
	AND.B	D7,D1
	ADDQ.W	#7,D1
	MULU	#$4100,D1
	ADD.L	#TRRom-$4000,D1
	MOVE.L	D1,ExpA+128+2*32+1*8
	MOVE.L	D1,ExpB+128+2*32+1*8
	MOVE.B	ExpReg+1,D1
	AND.B	#$0C,D1
	CMP.B	#$08,D1
	BNE.S	TRDskX
	MOVEQ	#1,D1
	BSR	ExpSel
	MOVE.B	DA8(A3),D1
	JSR	OUTA8
TRDskX:	Otra2
T8INE9:	MOVEQ	#5,D1
	RTS
T8INF4:	MOVE.B	T8F4,D1
	RTS
T8OUTF4:
	AND.B	#$A0,D1
	AND.B	#$20,T8F4
	OR.B	D1,T8F4
	RTS

; The mapper ports (FCh-FFh): RAM is sub-slot 3-0. The segment's rows go
; into ExpA/ExpB; the primary slot's rows (and the pages) only while 3-0 is
; the page's selected sub-slot, through the 4.x handler. JSR'd as an OUT.
T8OF:	MACRO			; \1 page, \2 the 4.x handler
	MOVE.W	D1,ExpTmpW
	AND.W	MMAND(A3),D1
	LEA	MEMORYMAPPER,A4
	MOVE.L	0(A4,D1.W*8),ExpA+128+(\1*8)
	MOVE.L	4(A4,D1.W*8),ExpA+128+(\1*8)+4
	MOVE.L	0(A4,D1.W*8),ExpB+128+(\1*8)
	MOVE.L	4(A4,D1.W*8),ExpB+128+(\1*8)+4
	IFNE	\1
	SUB.L	#\1*$4000,ExpA+128+(\1*8)
	SUB.L	#\1*$4000,ExpA+128+(\1*8)+4
	SUB.L	#\1*$4000,ExpB+128+(\1*8)
	SUB.L	#\1*$4000,ExpB+128+(\1*8)+4
	ENDC
	MOVE.B	ExpReg+1,D1
	IFNE	\1
	LSR.B	#\1*2,D1
	ENDC
	AND.B	#3,D1
	BEQ.S	\@S
	MOVE.W	ExpTmpW,D1
	AND.W	MMAND(A3),D1
	MOVE.B	D1,DFC+\1(A3)
	RTS
\@S:
	IFEQ	\1-3
	EXPIMG	1
	ENDC
	MOVE.W	ExpTmpW,D1
	JMP	\2
	ENDM
T8OUTFC:	T8OF	0,OUTFC
T8OUTFD:	T8OF	1,OUTFD
T8OUTFE:	T8OF	2,OUTFE
T8OUTFF:	T8OF	3,OUTFF
; ---------------------------------------------------------------------
	ENDC

IINFC:	MINC	D1,0,12

; --------------------------------------------------------------

; --------------------------------------------------------------

RInsCB:	MOVE.B	(A5)+,D2
	IFD	R8SITE
	R8SUB	1,0,D1			; Prefix: its own M1 wait (no R800 one).
	ELSEIF
	SUBQ.W	#1,(A3)			; Prefix: its own M1 wait.
	ENDC
	JMP	([InsCB-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	CNOP	0,4
CB00:
	CMP.L	Desbor+4(A7),A5
	BGT.S	CB00C
	Otra	4
CB00C:	IFD	R8SITE
	R8SUB	1,0,D1			; Prefix: its own M1 wait (no R800 one).
	ELSEIF
	SUBQ.W	#1,(A3)			; Prefix: its own M1 wait.
	ENDC
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,D2
	JMP	([InsCB-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.


	CNOP	0,4
RInsDD:	MOVE.B	(A5)+,D2
	IFD	R8SITE
	R8SUB	1,0,D1			; Prefix: its own M1 wait (no R800 one).
	ELSEIF
	SUBQ.W	#1,(A3)			; Prefix: its own M1 wait.
	ENDC
	JMP	([InsDD-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	CNOP	0,4
DD00:
	CMP.L	Desbor+4(A7),A5
	BGT.S	DD00C
	Otra	4
DD00C:	IFD	R8SITE
	R8SUB	1,0,D1			; Prefix: its own M1 wait (no R800 one).
	ELSEIF
	SUBQ.W	#1,(A3)			; Prefix: its own M1 wait.
	ENDC
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,D2
	JMP	([InsDD-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.


	CNOP	0,4
RInsED:	MOVE.B	(A5)+,D2
	IFD	R8SITE
	R8SUB	1,0,D1			; Prefix: its own M1 wait (no R800 one).
	ELSEIF
	SUBQ.W	#1,(A3)			; Prefix: its own M1 wait.
	ENDC
	JMP	([InsED-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	CNOP	0,4
ED00:
	CMP.L	Desbor+4(A7),A5
	BGT.S	ED00C
	Otra	4
ED00C:	IFD	R8SITE
	R8SUB	1,0,D1			; Prefix: its own M1 wait (no R800 one).
	ELSEIF
	SUBQ.W	#1,(A3)			; Prefix: its own M1 wait.
	ENDC
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,D2
	JMP	([InsED-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.


	CNOP	0,4
RInsFD:	MOVE.B	(A5)+,D2
	IFD	R8SITE
	R8SUB	1,0,D1			; Prefix: its own M1 wait (no R800 one).
	ELSEIF
	SUBQ.W	#1,(A3)			; Prefix: its own M1 wait.
	ENDC
	JMP	([InsFD-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	CNOP	0,4
FD00:
	CMP.L	Desbor+4(A7),A5
	BGT.S	FD00C
	Otra	4
FD00C:	IFD	R8SITE
	R8SUB	1,0,D1			; Prefix: its own M1 wait (no R800 one).
	ELSEIF
	SUBQ.W	#1,(A3)			; Prefix: its own M1 wait.
	ENDC
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	(A7),D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,D2
	JMP	([InsFD-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.


	CNOP	0,4
RInsCBIX:
	MOVE.B	(A5)+,D1
	EXT.W	D1
	MOVE.B	(A5)+,D2
	JMP	([InsCBIX-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	CNOP	0,4
CBX0:
	CMP.L	Desbor+4(A7),A5
	BGT.S	CBX0C
	Otra	4
CBX0C:
	LSL.W	#8,D1
	MOVE.B	D2,D1
	CheckW	D1
	MOVE.B	D1,D2
	LSR.W	#8,D1
	EXT.W	D1
	JMP	([InsCBIX-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.


	CNOP	0,4
RInsCBIY:
	MOVE.B	(A5)+,D1
	EXT.W	D1
	MOVE.B	(A5)+,D2
	JMP	([InsCBIY-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	CNOP	0,4
CBY0:
	CMP.L	Desbor+4(A7),A5
	BGT.S	CBY0C
	Otra	4
CBY0C:
	LSL.W	#8,D1
	MOVE.B	D2,D1
	CheckW	D1
	MOVE.B	D1,D2
	LSR.W	#8,D1
	EXT.W	D1
	JMP	([InsCBIY-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.


	CNOP	0,4
; RRD/RLD read (HL) through the page's read pointer and write the result
; through its write pointer: on ROM the write goes to the NORAM dummy, as a
; real Z80's write is ignored. Both through the write pointer, ROM read as
; zero: Ianna rotates its hero graphics straight out of ROM, and every second
; pixel came out 0 (transparent), the hero in stripes.
IRRD:
	CogePag	D4,A4
	MOVE.B	D7,D1
	LSL.W	#8,D1
	MOVE.B	D3,D2		; Flag S
	MOVE.B	(A4),D1
	AND.W	#$0FFF,D1
	ROR.W	#4,D1
	MOVE.B	D1,RxDNew	; New (HL).
	SF	D1
	ROL.W	#4,D1
	AND.B	#$F0,D7
	OR.B	D1,D7
	MOVE.B	Flags_PAR(A3,D7.W*4),D3	; (4.0) S Z, P/V = parity of A (was V = 0)
	BFINS	D2,D3{31:1}		; C unchanged
	CogePagE D4,A4
	MOVE.B	RxDNew,(A4)
	Otra	18			; (4.0) was 12

IRLD:
	CogePag	D4,A4
	MOVEQ	#0,D1
	MOVE.B	(A4),D1
	MOVE.B	D3,D2		; Flag S
	MOVE.B	D7,RxDNew
	AND.B	#$0F,RxDNew
	LSL.W	#4,D1
	OR.B	D1,RxDNew	; New (HL).
	LSR.W	#8,D1
	AND.B	#$F0,D7
	OR.B	D1,D7
	MOVE.B	Flags_PAR(A3,D7.W*4),D3	; (4.0) S Z, P/V = parity of A (was V = 0)
	BFINS	D2,D3{31:1}		; C unchanged
	CogePagE D4,A4
	MOVE.B	RxDNew,(A4)
	Otra	18			; (4.0) was 12

RxDNew:	DC.B	0
	EVEN


INI:
	MOVE.B	D5,D2
	JSR	([Ins-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	MOVE.B	D1,D2
	CogePagE D4,A4
	MOVE.B	D2,(A4)
	ADDQ.W	#1,D4
	SUBBZ	2
	Otra	16

IND:
	MOVE.B	D5,D2
	JSR	([Ins-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	MOVE.B	D1,D2
	CogePagE D4,A4
	MOVE.B	D2,(A4)
	SUBQ.W	#1,D4
	SUBBZ	2
	Otra	16

	IFD	TURBOR
OUTI:
	CogePag	D4,A4
	MOVE.B	D5,D2
	MOVE.B	(A4),D1
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	ADDQ.W	#1,D4
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	OUTIfZ
	AND.B	#$FB,D3
	MOVE.B	D2,D5
	Otra	16
OUTIfZ:
	OR.B	#$04,D3
	MOVE.B	D2,D5
	Otra	16
	ELSE
OUTI:
	CogePag	D4,A4
	ADDQ.W	#1,D4
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	OUTIfZ
	AND.B	#$FB,D3
	MOVE.B	D2,D5
	MOVE.B	(A4),D1
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	Otra	16
OUTIfZ:
	OR.B	#$04,D3
	MOVE.B	D2,D5
	MOVE.B	(A4),D1
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	Otra	16
	ENDC

	IFD	TURBOR
OUTD:
	CogePag	D4,A4
	MOVE.B	D5,D2
	MOVE.B	(A4),D1
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	SUBQ.W	#1,D4
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	OUTDfZ
	AND.B	#$FB,D3
	MOVE.B	D2,D5
	Otra	16
OUTDfZ:
	OR.B	#$04,D3
	MOVE.B	D2,D5
	Otra	16
	ELSE
OUTD:
	CogePag	D4,A4
	SUBQ.W	#1,D4
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	OUTDfZ
	AND.B	#$FB,D3
	MOVE.B	D2,D5
	MOVE.B	(A4),D1
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	Otra	16
OUTDfZ:
	OR.B	#$04,D3
	MOVE.B	D2,D5
	MOVE.B	(A4),D1
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	Otra	16
	ENDC

; (4.7) Block instructions, interruptible. A Z80 runs LDIR, CPIR, INIR,
; OTIR (and the D forms) a step at a time: after each step that leaves the
; count non-zero the PC goes back 2 and the instruction runs again, so an
; interrupt can come between steps. AmiMSX ran the whole loop in one go and
; charged its cycles together (LDIR capped at 7000h): a long one ran across
; many line ends, and the next line interrupt came up to 16 lines late
; (Space Manbow 2's title split under the logo, now and then). Now each one
; runs the steps that fit in the line's cycles (23 a step: 21 + the ED's and
; the opcode's M1 waits; the last 18) and, when the line's cycles run out
; with the count not done, puts the PC back on the ED and takes the line end
; as after any other instruction (BLKYLD): an interrupt lands within a step
; of where it would on the MSX. The registers between steps are the Z80's:
; HL, DE, BC or B moved on; P/V = 1 (BC != 0) for LDIR/LDDR/CPIR/CPDR, Z = 0
; (B != 0) for the I/O ones (the other I/O flags are not modelled, as INI).
; LDIR/LDDR keep their bulk copy loop: the steps that fit are counted first
; (LDRCNT: one MULU, and a DIVU only when they don't all fit). The I/O and
; compare ones charge each step as it runs (BLKSTEP), so a port handler sees
; the time of its own step, not of the end of the whole run.

; PC back to the ED (it may be on the page before), the opcode fetched again
; as Otra does, then the line end: the line's counter is already negative.
; D1 only.
BLKYLD:	MACRO
	MOVE.W	A5,D1
	SUB.W	(A7),D1			; Z80 address after the opcode
	SUBQ.W	#2,D1			; back to the ED
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,D2
	JMP	(MiraInter-Regs.W,A3)
	CNOP	0,4
	ENDM

; A step that leaves the count non-zero: 22 cycles, + 1 for the next step's
; prefix wait, then the next step (\1); \2 when the line's cycles have run
; out (the counter negative after this step's 22, as Otra's BMI).
BLKSTEP:	MACRO			; (turbo R: \3 = the R800's step)
	IFD	R8SITE
	R8SUB	23,\3,D1
	BPL.S	\1
	MOVE.W	R8CostH+2*R8NH,D1	; the prefix wait (none on the R800)
	R8H	1,0
	ADD.W	D1,(A3)
	BMI.S	\2
	SUB.W	D1,(A3)
	BRA.S	\1
	ELSEIF
	SUB.W	#23,(A3)
	BPL.S	\1
	ADDQ.W	#1,(A3)
	BMI.S	\2
	SUBQ.W	#1,(A3)
	BRA.S	\1
	ENDC
	ENDM

; (5.2) BLKREF: as BLKYLD, for a run cut short at its own opcode (LDCAP):
; PC back on the ED and the opcode fetched again, and the line end only
; when the line's cycles have run out (as Otra's BMI).
BLKREF:	MACRO
	MOVE.W	A5,D1
	SUB.W	(A7),D1			; Z80 address after the opcode
	SUBQ.W	#2,D1			; back to the ED
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,D2
	TST.W	(A3)
	BMI.S	\@l
	JMP	([A3,D2.W*8])
\@l:	JMP	(MiraInter-Regs.W,A3)
	CNOP	0,4
	ENDM

; (5.2) LDCAP I/D (LDIR/LDDR, before LDRCNT): a run that writes its own ED
; or B0/B8 byte. The Z80 repeats a block instruction by putting the PC back
; on the ED and fetching it again after each step, so a step that writes
; over the opcode ends the repeat there when the new byte is another
; instruction. Illusion City clears 7D7Dh-B600h with LD (HL),0 / LDIR from
; 801Bh: the zero lands on the ED, the next fetch is a NOP, and the code
; goes on at 801Dh (CALL 8105h, its file loads); AmiMSX's bulk copy cleared
; on to 8050h and the game skipped its loads (black screen after the
; title). The run's steps are cut at the first write to the ED or the
; second byte (LdCapBC = the BC past it); the yield then fetches the
; opcode again (BLKREF), so an unchanged opcode just runs on. D1, A4
; (not D2: the opcode fetch is a MOVE.B, its bits 8-15 stay zero).
LDCAP:	MACRO
	MOVE.W	A5,D1
	SUB.W	(A7),D1			; Z80 address after the opcode
	SUBQ.W	#2,D1			; the ED
	IFC	"\1","I"
	ADDQ.W	#1,D1			; LDIR: the steps up to the ED's write
	SUB.W	D6,D1			; (ED + 1 - DE)
	ELSEIF
	NEG.W	D1			; LDDR: up to the B0/B8's (DE - ED)
	ADD.W	D6,D1
	ENDC
	BNE.S	\@n
	MOVEQ	#1,D1			; 0: the other byte, at the first step
\@n:	MOVE.W	D5,A4
	SUBQ.W	#1,A4			; BC - 1 (BC = 0: 65535)
	CMP.W	A4,D1
	BHI.S	\@x			; not before the last step: no cut
	SUB.W	D1,D5
	MOVE.W	D5,LdCapBC		; the BC past the cut
	MOVE.W	D1,D5			; this run's steps
\@x:
	ENDM

; LDIR/LDDR: the steps to run now. All of BC when its first BC-1 steps leave
; the counter >= 0 (the last may end the line, as any instruction): BlkBC =
; 0. Otherwise q+1 steps, q = (cycles left + 1) / 23 (the step that takes
; the counter negative is the last one), and BlkBC = the BC left after them.
; D5 = the loop count (steps - 1). Charges steps*23 - 12: with the final
; Otra 5 a whole run costs (BC-1)*23 + 18 as on the MSX (the prefix's wait
; included); a yield adds 11 (steps*23 - 1, the next prefix's wait being the
; ED's own). D1, A4; D1's high word stays zero.
LDRCNT:	MACRO
	IFD	R8SITE			; (turbo R) the step and the end charge
R8LS	SET	R8NH		; for the running CPU: the R800's 7 and
	R8H	23,7			; 6 (+ Otra's 1: 7 * steps)
R8LF	SET	R8NH
	R8H	11,6
R8LW	SET	R8NH		; (5.0) the + 1: the prefix's wait, in
	R8H	1,0			; ticks (Z80 2: it was 1 tick), none on the R800
	ENDC
	MOVE.W	(A3),A4
	IFD	R8SITE
	ADD.W	R8CostH+2*R8LW,A4	; cycles left + 1, sign-extended
	ELSEIF
	ADDQ.L	#1,A4			; cycles left + 1, sign-extended
	ENDC
	MOVE.W	D5,D1
	SUBQ.W	#1,D1			; BC - 1 (BC = 0: 65535)
	IFD	R8SITE
	MULU.W	R8CostH+2*R8LS,D1
	ELSEIF
	MULU.W	#23,D1
	ENDC
	CMP.L	A4,D1
	BLE.S	\@A			; all the steps fit
	MOVE.L	A4,D1
	BGT.S	\@Q
	MOVEQ	#0,D1			; no cycles left: one step
	BRA.S	\@S
\@Q:
	IFD	R8SITE
	DIVU.W	R8CostH+2*R8LS,D1
	ELSEIF
	DIVU.W	#23,D1
	ENDC
	AND.L	#$FFFF,D1		; q
\@S:	SUBQ.W	#1,D5
	SUB.W	D1,D5
	MOVE.W	D5,BlkBC		; BC left after q+1 steps (>= 1)
	MOVE.W	D1,D5
	IFD	R8SITE
	MULU.W	R8CostH+2*R8LS,D1
	ELSEIF
	MULU.W	#23,D1
	ENDC
	BRA.S	\@C
\@A:	CLR.W	BlkBC
	SUBQ.W	#1,D5
\@C:
	IFD	R8SITE
	ADD.W	R8CostH+2*R8LF,D1
	ELSEIF
	ADD.W	#11,D1
	ENDC
	SUB.W	D1,(A3)			; * Resta Cycles *
	ENDM


INIR:
	MOVE.B	D5,D2
INIRB:
	JSR	([Ins-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	MOVE.B	D1,D2
	CogePagE D4,A4
	MOVE.B	D2,(A4)
	ADDQ.W	#1,D4
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	INIRF
	MOVE.B	D2,D5
	BLKSTEP	INIRB,INIRY,12
INIRF:	MOVE.B	D2,D5
	OR.B	#$04,D3		; Flag Z a 'ON'
	Otra	16,12
INIRY:	AND.B	#$FB,D3		; Z off: B != 0
	BLKYLD

INDR:
	MOVE.B	D5,D2
INDRB:
	JSR	([Ins-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	MOVE.B	D1,D2
	CogePagE D4,A4
	MOVE.B	D2,(A4)
	SUBQ.W	#1,D4
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	INDRF
	MOVE.B	D2,D5
	BLKSTEP	INDRB,INDRY,12
INDRF:	MOVE.B	D2,D5
	OR.B	#$04,D3		; Flag Z a 'ON'
	Otra	16,13
INDRY:	AND.B	#$FB,D3		; Z off: B != 0
	BLKYLD


OTIR:
OTIRCon:
	CogePag	D4,A4
	MOVE.B	D5,D2
	MOVE.B	(A4),D1
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	ADDQ.W	#1,D4
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	OTIRF
	MOVE.B	D2,D5
	BLKSTEP	OTIRCon,OTIRY,12
OTIRF:	MOVE.B	D2,D5
	OR.B	#$04,D3		; Flag Z a 'ON'
	Otra	16,13
OTIRY:	AND.B	#$FB,D3		; Z off: B != 0
	BLKYLD

OTDR:
OTDRCon:
	CogePag	D4,A4
	MOVE.B	D5,D2
	MOVE.B	(A4),D1
	JSR	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	SUBQ.W	#1,D4
	MOVE.B	D5,D2
	SUB.W	D2,D5
	BEQ.S	OTDRF
	MOVE.B	D2,D5
	BLKSTEP	OTDRCon,OTDRY,12
OTDRF:	MOVE.B	D2,D5
	OR.B	#$04,D3		; Flag Z a 'ON'
	Otra	16,13
OTDRY:	AND.B	#$FB,D3		; Z off: B != 0
	BLKYLD


LDI:
	CogePag	D4,A4
	MOVE.B	(A4),D2
	CogePagE D6,A4
	MOVE.B	D2,(A4)
	ADDQ.W	#1,D4
	ADDQ.W	#1,D6
	SUBQ.W	#1,D5
	OtraV	16

LDD:
	CogePag	D4,A4
	MOVE.B	(A4),D2
	CogePagE D6,A4
	MOVE.B	D2,(A4)
	SUBQ.W	#1,D4
	SUBQ.W	#1,D6
	SUBQ.W	#1,D5
	OtraV	16


LDIR:
	LDCAP	I			; (5.2) Not past its own opcode.
	LDRCNT
	MOVE.L	A0,-(SP)
	CogePag	D4,A0
	CogePagE D6,A4
LDIRBUC:MOVE.B	(A0)+,(A4)+
	ADDQ.B	#1,D4
	BCS.S	LDIRD0
LDIRC0:	ADDQ.B	#1,D6
	DBCS	D5,LDIRBUC
	CMPI.W	#-1,D5
	BEQ.S	LDIRC1
	ADDI.W	#$100,D6
	CogePagE D6,A4
	DBF	D5,LDIRBUC
LDIRC1:	MOVE.L	(SP)+,A0
	TST.W	LdCapBC			; (5.2) Cut at its own opcode.
	BNE	LDIRK
	MOVE.W	BlkBC,D5
	BNE.S	LDIRY
	AND.B	#$FD,D3		; Flag V a 'OFF'
	Otra	5,1
LDIRD0:	ADDI.W	#$100,D4
	CogePag	D4,A0
	BRA.S	LDIRC0
	CNOP	0,4
LDIRY:	OR.B	#$02,D3			; P/V: BC != 0
	IFD	R8SITE
	R8SUB	11,1,D1
	ELSEIF
	SUB.W	#11,(A3)
	ENDC
	BLKYLD
LDIRK:	MOVE.W	BlkBC,D5		; (5.2) The BC left: the steps not run
	ADD.W	LdCapBC,D5		; here and the ones past the cut.
	CLR.W	LdCapBC
	OR.B	#$02,D3			; P/V: BC != 0
	IFD	R8SITE
	R8SUB	11,1,D1
	ELSEIF
	SUB.W	#11,(A3)
	ENDC
	BLKREF


LDDR:
	LDCAP	D			; (5.2) Not past its own opcode.
	LDRCNT
	MOVE.L	A0,-(SP)
	CogePag	D4,A0
	ADDQ.W	#1,A0
	CogePagE D6,A4
	ADDQ.W	#1,A4
LDDRBUC:MOVE.B	-(A0),-(A4)
	SUBQ.B	#1,D4
	BCS.S	LDDRD0
LDDRC0:	SUBQ.B	#1,D6
	DBCS	D5,LDDRBUC
	CMPI.W	#-1,D5
	BEQ.S	LDDRC1
	SUBI.W	#$100,D6
	CogePagE D6,A4
	ADDQ.W	#1,A4
	DBF	D5,LDDRBUC
LDDRC1:	MOVE.L	(SP)+,A0
	TST.W	LdCapBC			; (5.2) Cut at its own opcode.
	BNE	LDDRK
	MOVE.W	BlkBC,D5
	BNE.S	LDDRY
	AND.B	#$FD,D3		; Flag V a 'OFF'
	Otra	5,1
LDDRD0:	SUBI.W	#$100,D4
	CogePag	D4,A0
	ADDQ.W	#1,A0
	BRA.S	LDDRC0
	CNOP	0,4
LDDRY:	OR.B	#$02,D3			; P/V: BC != 0
	IFD	R8SITE
	R8SUB	11,1,D1
	ELSEIF
	SUB.W	#11,(A3)
	ENDC
	BLKYLD
LDDRK:	MOVE.W	BlkBC,D5		; (5.2) As LDIRK.
	ADD.W	LdCapBC,D5
	CLR.W	LdCapBC
	OR.B	#$02,D3			; P/V: BC != 0
	IFD	R8SITE
	R8SUB	11,1,D1
	ELSEIF
	SUB.W	#11,(A3)
	ENDC
	BLKREF



; (4.0) CPIR/CPDR: S and Z from the last compare (Z set on a match), P/V =
; BC != 0, C unchanged; H and N are not modelled. BC = 0 searches 65536
; bytes. (4.7) A step at a time as the Z80 (BLKSTEP): 23 cycles a step, the
; last 18 (it was a flat 18 for the whole search: a per-step charge in one
; block drove the line counter deep negative in the DOS directory search;
; now a search that runs out of the line's cycles yields to the line end).
; Between steps: the flags of the last compare (no match), P/V = 1.
CPIR:
CPIRB:
	CogePag	D4,A4
	ADDQ.W	#1,D4
	CMP.B	(A4),D7
	BEQ.S	CPIRM
	SUBQ.W	#1,D5
	BEQ.S	CPIRF
	BLKSTEP	CPIRB,CPIRY,7
CPIRM:	SUBQ.W	#1,D5
CPIRF:	MOVE.B	D3,D1			; old flags (C) before the compare:
	CMP.B	(A4),D7			; flags of the last compare
	BRA.S	BlkCmpF
CPIRY:	MOVE.B	D3,D1
	CMP.B	(A4),D7
	BRA.S	BlkCmpY
	CNOP	0,4

CPDR:
CPDRB:
	CogePag	D4,A4
	SUBQ.W	#1,D4
	CMP.B	(A4),D7
	BEQ.S	CPDRM
	SUBQ.W	#1,D5
	BEQ.S	CPDRF
	BLKSTEP	CPDRB,CPDRY,7
CPDRM:	SUBQ.W	#1,D5
CPDRF:	MOVE.B	D3,D1			; old flags (C) before the compare:
	CMP.B	(A4),D7			; flags of the last compare
	BRA.S	BlkCmpF
CPDRY:	MOVE.B	D3,D1
	CMP.B	(A4),D7
	BRA.S	BlkCmpY
	CNOP	0,4
BlkCmpF:				; (a MOVE.B here set the CCR and lost the
	MOVE.W	CCR,D3			; compare's Z: DOS's CPIR searches failed)
	BFINS	D1,D3{31:1}		; C unchanged
	AND.B	#$FD,D3
	TST.W	D5
	BEQ.S	BlkCmpV
	OR.B	#$02,D3			; P/V = BC != 0
BlkCmpV:
	Otra	16,6			; the last step: 18 with the two waits
BlkCmpY:
	MOVE.W	CCR,D3
	BFINS	D1,D3{31:1}		; C unchanged
	OR.B	#$02,D3			; P/V: BC != 0
	BLKYLD

BlkBC:	DC.W	0			; LDIR/LDDR: BC left after this run
LdCapBC:	DC.W	0			; (5.2) LDCAP: the BC past a cut run
	CNOP	0,4

; (4.0) CPI/CPD: S and Z from A - (HL) (only Z was set), P/V = BC != 0, C
; unchanged; H and N not modelled.
CPI:
	CogePag	D4,A4
	MOVE.B	D3,D2
	CMP.B	(A4),D7
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}		; C unchanged
	ADDQ.W	#1,D4
	SUBQ.W	#1,D5
	OtraV	16

ICPD:
	CogePag	D4,A4
	MOVE.B	D3,D2
	CMP.B	(A4),D7
	MOVE.W	CCR,D3
	BFINS	D2,D3{31:1}		; C unchanged
	SUBQ.W	#1,D4
	SUBQ.W	#1,D5
	OtraV	16

; ------------------------------------------------------------------


; -========================================================-

; The hooked writes: the byte is stored, the cycles are charged (Otra n:
; n+1), then the slot's routine runs (PagRuts; it ends in Otra2, which
; charges nothing). The line end is then seen at the next instruction.
; Used by the turbo R machine, the FM-PAC (5.3), the disk controller and
; (6.3) the mapped cartridges.
T8WR:	MACRO			; \1 address, \2 source, \3 H = high byte
	CogePagE \1,A4
	IFC	"H","\3"
	ROR.W	#8,\2
	MOVE.B	\2,(A4)
	ROR.W	#8,\2
	ELSEIF
	MOVE.B	\2,(A4)
	ENDC
	IFD	R8SITE
	R8SUB	8,4,D2
	MOVE.W	#$0100,D2
	ELSEIF
	SUBQ.W	#8,(A3)
	ENDC
	JMP	([PagRuts.W,PC,D1.W*4])
	CNOP	0,4
	ENDM
T8LDHLB:	T8WR	D4,D5,H
T8LDHLC:	T8WR	D4,D5,L
T8LDHLD:	T8WR	D4,D6,H
T8LDHLE:	T8WR	D4,D6,L
T8LDHLH:	T8WR	D4,D4,H
T8LDHLL:	T8WR	D4,D4,L
T8LDHLA:	T8WR	D4,D7,L
T8LDBCA:	T8WR	D5,D7,L
T8LDDEA:	T8WR	D6,D7,L
T8LDHLMN:CogePagE D4,A4
	MOVE.B	(A5)+,(A4)
	BEQ.S	T8LDHLMN0
	IFD	R8SITE
	R8SUB	11,5,D2
	MOVE.W	#$0100,D2
	ELSEIF
	SUB.W	#11,(A3)
	ENDC
	JMP	([PagRuts.W,PC,D1.W*4])
	CNOP	0,4
T8LDHLMN0:
	IFD	R8SITE
	R8SUB	11,5,D2
	MOVE.W	#$0100,D2
	ENDC
	MOVE.B	D1,D2
	CheckB	(A4)
	IFND	R8SITE
	SUB.W	#11,(A3)
	ENDC
	JMP	([PagRuts-$400.W,PC,D2.W*4])
	CNOP	0,4
T8LDMA:	MOVE.W	(A5)+,D1
	TST.B	D1
	BEQ.S	T8LDMAM
	ROR.W	#8,D1
	CogePagE D1,A4
	MOVE.B	D7,(A4)
	IFD	R8SITE
	R8SUB	14,6,D2
	MOVE.W	#$0100,D2
	ELSEIF
	SUB.W	#14,(A3)
	ENDC
	JMP	([PagRuts.W,PC,D1.W*4])
	CNOP	0,4
T8LDMAM:	CheckW	D1
	ROR.W	#8,D1
	CogePagE D1,A4
	MOVE.B	D7,(A4)
	IFD	R8SITE
	R8SUB	14,6,D2
	MOVE.W	#$0100,D2
	ELSEIF
	SUB.W	#14,(A3)
	ENDC
	JMP	([PagRuts.W,PC,D1.W*4])
	CNOP	0,4
MapExp:	DC.L	T8LDMA,T8LDHLA,T8LDHLB,T8LDHLC,T8LDHLD,T8LDHLE
	DC.L	T8LDHLH,T8LDHLL,T8LDBCA,T8LDDEA,T8LDHLMN
; -========================================================-


	CNOP	0,4
RutRelen:
	IFEQ	Key_ON
	LEA	$804(A3),A2
	MOVE.L	([A0,$538.W],$30.W),A0
	JSR	Cambio
	ENDC


	MOVE.W	VELOCID,D0

	MOVEQ	#0,D1
	MOVE.W	D0,D1
	SUBQ.W	#6,D0
	BCC.S	RelenTipo1
	LSL.W	#1,D1
	BEQ.S	NoRelen
	ADDQ.W	#2,D1
NoRelen:LEA	Instr,A0
	MOVE.W	#256-1,D0
BucRelen0:
	MOVE.L	4(A0,D0.W*8),(A0,D0.W*8)
	SUB.L	D1,(A0,D0.W*8)
	DBF	D0,BucRelen0
	RTS
RelenTipo1:
	SUB.W	#13,D0
	BCC.S	RelenTipo2
	SUBQ.W	#6,D1
	MOVE.L	(TablaRelen.W,PC,D1.W*4),A1
	LEA	Instr,A0
	MOVE.W	#256-1,D0
BucRelen1:
	MOVE.L	A1,(A0,D0.W*8)
	DBF	D0,BucRelen1
	RTS
RelenTipo2:
	SUB.W	#6+13,D1
	MOVE.W	D1,VELOCID
	LEA	Relentizar2,A1
	LEA	Instr,A0
	MOVE.W	#256-1,D0
BucRelen2:
	MOVE.L	A1,(A0,D0.W*8)
	DBF	D0,BucRelen2
	RTS

	CNOP	0,4
TablaRelen:
	DC.L	Relentizar+(12*2)
	DC.L	Relentizar+(11*2)
	DC.L	Relentizar+(10*2)
	DC.L	Relentizar+(09*2)
	DC.L	Relentizar+(08*2)
	DC.L	Relentizar+(07*2)
	DC.L	Relentizar+(06*2)
	DC.L	Relentizar+(05*2)
	DC.L	Relentizar+(04*2)
	DC.L	Relentizar+(03*2)
	DC.L	Relentizar+(02*2)
	DC.L	Relentizar+(01*2)
	DC.L	Relentizar+(00*2)

	CNOP	0,8
Relentizar:
	REPT	12
	NOP
	ENDR
	JMP	([4.W,A3,D2.W*8])

	CNOP	0,8
Relentizar2:
	MOVE.W	D1,-(SP)
	MOVE.W	Relen(A3),D1
RelBuc:	DBF	D1,RelBuc
	MOVE.W	(SP)+,D1
	JMP	([4.W,A3,D2.W*8])

;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------



;	 -----------------------------
;	- Puertos de Entrada y Salida -
;	 -----------------------------


; -------------------------------
	CNOP	0,8
InXX:	ST	D1
	RTS
; -------------------------------
	CNOP	0,8
INA9:
	MOVE.B	PAA(A3),D1
	AND.W	#$0F,D1
	IFD	LAGLOG			; (lag test) first read of a changed row.
	TST.B	LagKArm
	BEQ.S	INA9n
	CMP.B	LagKRow,D1
	BNE.S	INA9n
	JSR	LagT1K
INA9n:
	ENDC
	MOVE.B	KEY(A3,D1.W),D1
	RTS

; -------------------------------
	CNOP	0,8
INAA:
	MOVE.B	PAA(A3),D1
	RTS

	CNOP	0,8
OUTAA:
	MOVE.B	PAA(A3),D2
	MOVE.B	D1,PAA(A3)
	EOR.B	D1,D2
	BMI.S	PpiClk
	RTS

; -------------------------------
; The PPI's control port. Bit 7 clear: port C's bit 1-3 := bit 0 (6.3: any of
; them, not only CAPS). Mode words (bit 7 set) are ignored.
	CNOP	0,8
OUTAB:
	TST.B	D1
	BMI.S	OUTABR
	MOVE.B	PAA(A3),D2
	LSR.B	#1,D1
	BCS.S	OUTAB1
	AND.W	#7,D1
	BCLR	D1,PAA(A3)
	BRA.S	OUTAB2
OUTAB1:	AND.W	#7,D1
	BSET	D1,PAA(A3)
OUTAB2:	MOVE.B	PAA(A3),D1
	EOR.B	D1,D2
	BMI.S	PpiClk
OUTABR:	RTS

; (6.3) Port C bit 7 changed: the MSX's 1-bit sound output (key click). In the
; Sound mix it goes into the PSG's log as register 16 (PsxWrite), at its cycle.
; Classic: on channel 3, if the noise, the FM and the SCC leave it free.
PpiClk:	TST.B	FMXMixOn
	BEQ.S	PpiClC
	CMP.W	#PSGLOGMAX*8,PsgLogN
	BCC.S	PpiClX
	LEA	PsgLog,A4
	ADDA.W	PsgLogN,A4
	MOVE.B	#16,(A4)+
	MOVE.B	PAA(A3),(A4)+
	MOVE.W	CurLine(A3),(A4)+
	MOVE.W	(A3),(A4)
	ADDQ.W	#8,PsgLogN
PpiClX:	RTS
PpiClC:	TST.B	SFXCHIP
	BNE.S	PpiClX
	TST.B	FMXOn			; (4.0) channel 3 is FMX's.
	BNE.S	PpiClX
	MOVE.B	PSG+7(A3),D2
	AND.B	#%00111000,D2
	EOR.B	#%00111000,D2
	BNE.S	PpiClX
	MOVE.L	#ONDA1,$DFF0D0	; ** Cuando no hay ruido **
	MOVE.W	#1,$DFF0D4
	MOVE.W	#1,$DFF0D6
	MOVE.W	#0,$DFF0D8
	TST.B	PAA(A3)
	BPL.S	PpiClX
	MOVE.W	#50,$DFF0D8
	RTS

; -------------------------------
	CNOP	0,8
INA0:
	ST	D1
	RTS

	CNOP	0,8
INA1:
	ST	D1
	RTS

	CNOP	0,8
OUTA0:
	MOVE.B	D1,DA0(A3)
	RTS

	CNOP	0,8
OUTA1:
	MOVE.B	D1,D2
	MOVE.B	DA0(A3),D1
	AND.W	#$000F,D1
	MOVE.B	D2,PSG(A3,D1.W)
	TST.B	FMXMixOn		; (4.7) Sound mix: registers 0-13 into
	BNE.S	OUTA1M			; the log with the line and its cycle
	JMP	([SOUND.W,PC,D1.W*4])	; count; PsxFrame plays them.
OUTA1M:	CMP.W	#14,D1
	BCC.S	OUTA1P
	CMP.W	#PSGLOGMAX*8,PsgLogN
	BCC.S	OUTA1X
	LEA	PsgLog,A4
	ADDA.W	PsgLogN,A4
	MOVE.B	D1,(A4)+
	MOVE.B	D2,(A4)+
	MOVE.W	CurLine(A3),(A4)+
	MOVE.W	(A3),(A4)
	ADDQ.W	#8,PsgLogN
OUTA1X:	RTS
OUTA1P:	JMP	([SOUND.W,PC,D1.W*4])	; (ports A and B)

	CNOP	0,8
OUTA1S:
	MOVE.B	D1,D2
	MOVE.B	DA0(A3),D1
	AND.W	#$000F,D1
	CMPI.W	#$F,D1
	BNE.S	ESSCC3
	MOVE.B	D2,PSG(A3,D1.W)
	JMP	([SOUND.W,PC,D1.W*4])
ESSCC3:	RTS


	CNOP	0,8
SOUND:
	DC.L	SOUND0
	DC.L	SOUND1
	DC.L	SOUND2
	DC.L	SOUND3
	DC.L	SOUND4
	DC.L	SOUND5
	DC.L	SOUND6
	DC.L	SOUND7
	DC.L	SOUND8
	DC.L	SOUND9
	DC.L	SOUND10
	DC.L	SOUND11
	DC.L	SOUND12
	DC.L	SOUND13
	DC.L	SOUND14
	DC.L	SOUND15
; -------------------------------

	CNOP	0,8
INA2:
	MOVE.B	DA0(A3),D1
	AND.W	#$000F,D1
	CMP.B	#$0E,D1
	BEQ.S	ESLEERJOY
	MOVE.B	PSG(A3,D1.W),D1
	RTS
ESLEERJOY:
	IFD	LAGLOG			; (lag test) first R#14 read after a change.
	TST.B	LagJArm
	BEQ.S	ESLJn
	JSR	LagT1J
ESLJn:
	ENDC
	BTST	#6,PSG+$F(A3)
	BNE.S	ES_PORT2B
	MOVE.B	DATOJOY1(A3),D1
	CMP.B	#1,PMPort		; (5.4) Joystick as Mouse: the mouse's
	BEQ.S	ES_PM			; port shows its nibble.
	RTS
ES_PORT2B:
	MOVE.B	DATOJOY2(A3),D1
	CMP.B	#2,PMPort
	BEQ.S	ES_PM
	RTS
ES_PM:	AND.B	#$F0,D1
	OR.B	PMNib,D1
	RTS

; -------------------------------
	CNOP	0,8
DOS2MAP:
	NOINT
	MOVE.B	D7,D1
	AND.W	#$03,D1
	LEA	DOS2MAPPER(PC),A4
	MOVE.L	0(A4,D1.W*8),SLOTS+$40+(1*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SLOTS+$40+(1*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SLOTSR+$12(A3)

	MOVE.L	0(A4,D1.W*8),SubSLOTS+$40+(1*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SubSLOTS+$40+(1*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SubSLOTSR+$12(A3)

	MOVE.B	DA8(A3),D2

	SUB.W	(A7),A5			<-- Cuidado.

	BFEXTU	D2{28:2},D1
	LSL.B	#2,D1
	LEA	SLOTS(A3),A3		<-- Cuidado. A3 Modificado.
	MOVE.W	-$1E(A3,D1.W*2),RESTA1+0-SLOTS(A3)
	MOVE.L	(1*8)+4(A3,D1.W*8),PagWrite+8+0-SLOTS(A3)

	MOVE.L	(1*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+8+0-SLOTS(A3)
	ADD.W	#$4001,A4
	MOVE.L	A4,RESTA1+0+Desbor-SLOTS(A3)
	ADD.W	#$8000-$4001,A4
	MOVE.L	A4,RESTA1+0+Desbor+4-SLOTS(A3)

	LEA	SubSlots-SLOTS(A3),A3		<-- Cuidado. A3 Modificado.
	MOVE.W	-$1E(A3,D1.W*2),RESTA1+8-SubSLOTS(A3)
	MOVE.L	(1*8)+4(A3,D1.W*8),PagWrite+8+4-SubSLOTS(A3)

	MOVE.L	(1*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+8+4-SubSLOTS(A3)
	ADD.W	#$4001,A4
	MOVE.L	A4,RESTA1+8+Desbor-SubSLOTS(A3)
	ADD.W	#$8000-$4001,A4
	MOVE.L	A4,RESTA1+8+Desbor+4-SubSLOTS(A3)

	LEA	Regs,A3

	MOVE.W	A5,D1
	CogePag	D1,A5

	MOVE.W	D0,D1
	CogePagE D1,A6

	SIINT
	Otra2

	CNOP	0,8
DOS2MAPPER:
	DC.L	DISK2+($4000*0)-$4000,NORAM-$4000
	DC.L	DISK2+($4000*1)-$4000,NORAM-$4000
	DC.L	DISK2+($4000*2)-$4000,NORAM-$4000
	DC.L	DISK2+($4000*3)-$4000,NORAM-$4000

; (4.6) MSX-Music entry points 4110h-4124h, Z80 code (see NoEsMMus).
MMusStub:
	DC.B	$C3,$40,$41		; WRTOPL: JP 4140h
	DC.B	$C9,0,0			; INIOPL: RET
	DC.B	$C9,0,0			; MSTART: RET
	DC.B	$C9,0,0			; MSTOP:  RET
	DC.B	$AF,$C9,0		; RDDATA: XOR A, RET
	DC.B	$C9,0,0			; OPLDRV: RET
	DC.B	$AF,$C9,0		; TSTBGM: XOR A, RET (not playing)
	DS.B	$40-21
	DC.B	$F5,$D3,$7C,$7B,$D3,$7D,$F1,$C9	; 4140h: reg A, data E to the OPLL
MMusStubE:

; -------------------------------

	CNOP	0,8
INA8:
	MOVE.B	DA8(A3),D1
	RTS

	CNOP	0,8
INFC:	MOVE.B	DFC(A3),D1
	OR.B	MMOR(A3),D1
	RTS
	CNOP	0,8
INFD:	MOVE.B	DFD(A3),D1
	OR.B	MMOR(A3),D1
	RTS
	CNOP	0,8
INFE:	MOVE.B	DFE(A3),D1
	OR.B	MMOR(A3),D1
	RTS
	CNOP	0,8
INFF:	MOVE.B	DFF(A3),D1
	OR.B	MMOR(A3),D1
	RTS


	CNOP	0,8
OUTFC:
	NOINT
	AND.W	MMAND(A3),D1
	MOVE.B	D1,DFC(A3)
	LEA	MEMORYMAPPER(PC),A4
	MOVE.L	0(A4,D1.W*8),SLOTS+$60+(0*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SLOTS+$60+(0*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SLOTSR+$18(A3)

	MOVE.L	0(A4,D1.W*8),SubSLOTS+$60+(0*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SubSLOTS+$60+(0*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SubSLOTSR+$18(A3)

	MOVE.B	DA8(A3),D2
	BFEXTU	D2{30:2},D1
	CMP.B	#3,D1
	BEQ.S	OutFCcon
	SIINT
	RTS
OutFCcon:
	SUB.W	4(A7),A5			<-- Cuidado.

	LEA	SLOTS(A3),A3		<-- Cuidado. A3 Modificado.
	LSL.B	#2,D1
	MOVE.W	-$20(A3,D1.W*2),RESTA0+0-SLOTS(A3)
	MOVE.W	-$20(A3,D1.W*2),RESTA0+8-SLOTS(A3)
	MOVE.L	(0*8)+4(A3,D1.W*8),PagWrite+0+0-SLOTS(A3)
	MOVE.L	(0*8)+4(A3,D1.W*8),PagWrite+0+4-SLOTS(A3)

	MOVE.L	(0*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+0+0-SLOTS(A3)
	MOVE.L	A4,PagRead+0+4-SLOTS(A3)
	ADDQ.W	#$0001,A4
	MOVE.L	A4,RESTA0+0+Desbor-SLOTS(A3)
	MOVE.L	A4,RESTA0+8+Desbor-SLOTS(A3)
	ADD.W	#$4000-$0001,A4
	MOVE.L	A4,RESTA0+0+Desbor+4-SLOTS(A3)
	MOVE.L	A4,RESTA0+8+Desbor+4-SLOTS(A3)

	LEA	Regs,A3

	MOVE.W	A5,D1
	CogePag	D1,A5

	MOVE.W	D0,D1
	CogePagE D1,A6

	SIINT
	RTS


	CNOP	0,8
OUTFD:
	NOINT
	AND.W	MMAND(A3),D1
	MOVE.B	D1,DFD(A3)
	LEA	MEMORYMAPPER(PC),A4
	MOVE.L	0(A4,D1.W*8),SLOTS+$60+(1*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SLOTS+$60+(1*8)+04(A3)
	SUB.L	#$4000,SLOTS+$60+(1*8)+00(A3)
	SUB.L	#$4000,SLOTS+$60+(1*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SLOTSR+$1A(A3)
	SUB.W	#$4000,SLOTSR+$1A(A3)

	MOVE.L	0(A4,D1.W*8),SubSLOTS+$60+(1*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SubSLOTS+$60+(1*8)+04(A3)
	SUB.L	#$4000,SubSLOTS+$60+(1*8)+00(A3)
	SUB.L	#$4000,SubSLOTS+$60+(1*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SubSLOTSR+$1A(A3)
	SUB.W	#$4000,SubSLOTSR+$1A(A3)

	MOVE.B	DA8(A3),D2
	BFEXTU	D2{28:2},D1
	CMP.B	#3,D1
	BEQ.S	OutFDcon
	SIINT
	RTS
OutFDcon:
	SUB.W	4(A7),A5			<-- Cuidado.

	LEA	SLOTS(A3),A3		<-- Cuidado. A3 Modificado.
	LSL.B	#2,D1
	MOVE.W	-$1E(A3,D1.W*2),RESTA1+0-SLOTS(A3)
	MOVE.W	-$1E(A3,D1.W*2),RESTA1+8-SLOTS(A3)
	MOVE.L	(1*8)+4(A3,D1.W*8),PagWrite+8+0-SLOTS(A3)
	MOVE.L	(1*8)+4(A3,D1.W*8),PagWrite+8+4-SLOTS(A3)

	MOVE.L	(1*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+8+0-SLOTS(A3)
	MOVE.L	A4,PagRead+8+4-SLOTS(A3)
	ADD.W	#$4001,A4
	MOVE.L	A4,RESTA1+0+Desbor-SLOTS(A3)
	MOVE.L	A4,RESTA1+8+Desbor-SLOTS(A3)
	ADD.W	#$8000-$4001,A4
	MOVE.L	A4,RESTA1+0+Desbor+4-SLOTS(A3)
	MOVE.L	A4,RESTA1+8+Desbor+4-SLOTS(A3)

	LEA	Regs,A3

	MOVE.W	A5,D1
	CogePag	D1,A5

	MOVE.W	D0,D1
	CogePagE D1,A6

	SIINT
	RTS


	CNOP	0,8
OUTFE:
	NOINT
	AND.W	MMAND(A3),D1
	MOVE.B	D1,DFE(A3)
	LEA	MEMORYMAPPER(PC),A4
	MOVE.L	0(A4,D1.W*8),SLOTS+$60+(2*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SLOTS+$60+(2*8)+04(A3)
	SUB.L	#$8000,SLOTS+$60+(2*8)+00(A3)
	SUB.L	#$8000,SLOTS+$60+(2*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SLOTSR+$1C(A3)
	SUB.W	#$8000,SLOTSR+$1C(A3)

	MOVE.L	0(A4,D1.W*8),SubSLOTS+$60+(2*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SubSLOTS+$60+(2*8)+04(A3)
	SUB.L	#$8000,SubSLOTS+$60+(2*8)+00(A3)
	SUB.L	#$8000,SubSLOTS+$60+(2*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SubSLOTSR+$1C(A3)
	SUB.W	#$8000,SubSLOTSR+$1C(A3)

	MOVE.B	DA8(A3),D2
	BFEXTU	D2{26:2},D1
	CMP.B	#3,D1
	BEQ.S	OutFEcon
	SIINT
	RTS
OutFEcon:
	SUB.W	4(A7),A5			<-- Cuidado.

	LEA	SLOTS(A3),A3		<-- Cuidado. A3 Modificado.
	LSL.B	#2,D1
	MOVE.W	-$1C(A3,D1.W*2),RESTA2+0-SLOTS(A3)
	MOVE.W	-$1C(A3,D1.W*2),RESTA2+8-SLOTS(A3)
	MOVE.L	(2*8)+4(A3,D1.W*8),PagWrite+16+0-SLOTS(A3)
	MOVE.L	(2*8)+4(A3,D1.W*8),PagWrite+16+4-SLOTS(A3)

	MOVE.L	(2*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+16+0-SLOTS(A3)
	MOVE.L	A4,PagRead+16+4-SLOTS(A3)
	ADD.L	#$8001,A4
	MOVE.L	A4,RESTA2+0+Desbor-SLOTS(A3)
	MOVE.L	A4,RESTA2+8+Desbor-SLOTS(A3)
	ADD.W	#$C000-$8001,A4
	MOVE.L	A4,RESTA2+0+Desbor+4-SLOTS(A3)
	MOVE.L	A4,RESTA2+8+Desbor+4-SLOTS(A3)

	LEA	Regs,A3

	MOVE.W	A5,D1
	CogePag	D1,A5

	MOVE.W	D0,D1
	CogePagE D1,A6

	SIINT
	RTS


	CNOP	0,8
OUTFF:
	NOINT
	AND.W	MMAND(A3),D1
	MOVE.B	D1,DFF(A3)
	LEA	MEMORYMAPPER(PC),A4
	MOVE.L	0(A4,D1.W*8),SLOTS+$60+(3*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SLOTS+$60+(3*8)+04(A3)
	SUB.L	#$C000,SLOTS+$60+(3*8)+00(A3)
	SUB.L	#$C000,SLOTS+$60+(3*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SLOTSR+$1E(A3)
	SUB.W	#$C000,SLOTSR+$1E(A3)

	MOVE.L	0(A4,D1.W*8),SubSLOTS+$60+(3*8)+00(A3)
	MOVE.L	4(A4,D1.W*8),SubSLOTS+$60+(3*8)+04(A3)
	SUB.L	#$C000,SubSLOTS+$60+(3*8)+00(A3)
	SUB.L	#$C000,SubSLOTS+$60+(3*8)+04(A3)
	MOVE.W	2(A4,D1.W*8),SubSLOTSR+$1E(A3)
	SUB.W	#$C000,SubSLOTSR+$1E(A3)

	MOVE.B	DA8(A3),D2
	BFEXTU	D2{24:2},D1
	CMP.B	#3,D1
	BEQ.S	OutFFcon
	SIINT
	RTS
OutFFcon:
	SUB.W	4(A7),A5			<-- Cuidado.

	LEA	SLOTS(A3),A3		<-- Cuidado. A3 Modificado.
	LSL.B	#2,D1
	MOVE.W	-$1A(A3,D1.W*2),RESTA3+0-SLOTS(A3)
	MOVE.W	-$1A(A3,D1.W*2),RESTA3+8-SLOTS(A3)
	MOVE.L	(3*8)+4(A3,D1.W*8),PagWrite+24+0-SLOTS(A3)
	MOVE.L	(3*8)+4(A3,D1.W*8),PagWrite+24+4-SLOTS(A3)

	MOVE.L	(3*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+24+0-SLOTS(A3)
	MOVE.L	A4,PagRead+24+4-SLOTS(A3)
	ADD.L	#$C001,A4
	MOVE.L	A4,RESTA3+0+Desbor-SLOTS(A3)
	MOVE.L	A4,RESTA3+8+Desbor-SLOTS(A3)
	ADD.W	#$10000-$C001,A4
	MOVE.L	A4,RESTA3+0+Desbor+4-SLOTS(A3)
	MOVE.L	A4,RESTA3+8+Desbor+4-SLOTS(A3)

	LEA	Regs,A3

	MOVE.W	A5,D1
	CogePag	D1,A5

	MOVE.W	D0,D1
	CogePagE D1,A6

	SIINT
	RTS


	CNOP	0,8
OUTA8:
	NOINT
	MOVE.B	D1,D2
	MOVE.B	D2,DA8(A3)

	SUB.W	4(A7),A5			<-- Cuidado.

	BFEXTU	D2{30:2},D1
	LSL.B	#2,D1
	LEA	SLOTS(A3),A3		<-- Cuidado. A3 Modificado.	0-A
	MOVE.W	-$20(A3,D1.W*2),RESTA0+0-SLOTS(A3)
	MOVE.L	(0*8)+4(A3,D1.W*8),PagWrite+0+0-SLOTS(A3)

	MOVE.L	(0*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+0+0-SLOTS(A3)
	ADDQ.W	#$0001,A4
	MOVE.L	A4,RESTA0+0+Desbor-SLOTS(A3)
	ADD.W	#$2000-$0001,A4
	MOVE.L	A4,RESTA0+0+Desbor+4-SLOTS(A3)

	MOVE.L	($640-SLOTS.W,A3,D1.W*8),PagRuts+0


	LEA	SubSlots-SLOTS(A3),A3	<-- Cuidado. A3 Modificado.	0-B
	MOVE.W	-$20(A3,D1.W*2),RESTA0+8-SubSLOTS(A3)
	MOVE.L	(0*8)+4(A3,D1.W*8),PagWrite+0+4-SubSLOTS(A3)

	MOVE.L	(0*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+0+4-SubSLOTS(A3)
	ADD.W	#$2001,A4
	MOVE.L	A4,RESTA0+8+Desbor-SubSLOTS(A3)
	ADD.W	#$4000-$2001,A4
	MOVE.L	A4,RESTA0+8+Desbor+4-SubSLOTS(A3)

	MOVE.L	($644-SubSLOTS.W,A3,D1.W*8),PagRuts+4


	BFEXTU	D2{28:2},D1
	LSL.B	#2,D1
	LEA	Slots-SubSLOTS(A3),A3	<-- Cuidado. A3 Modificado.	1-A
	MOVE.W	-$1E(A3,D1.W*2),RESTA1+0-SLOTS(A3)
	MOVE.L	(1*8)+4(A3,D1.W*8),PagWrite+8+0-SLOTS(A3)

	MOVE.L	(1*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+8+0-SLOTS(A3)
	ADD.W	#$4001,A4
	MOVE.L	A4,RESTA1+0+Desbor-SLOTS(A3)
	ADD.W	#$6000-$4001,A4
	MOVE.L	A4,RESTA1+0+Desbor+4-SLOTS(A3)

	MOVE.L	($648-SLOTS.W,A3,D1.W*8),PagRuts+8


	LEA	SubSlots-SLOTS(A3),A3	<-- Cuidado. A3 Modificado.	1-B
	MOVE.W	-$1E(A3,D1.W*2),RESTA1+8-SubSLOTS(A3)
	MOVE.L	(1*8)+4(A3,D1.W*8),PagWrite+8+4-SubSLOTS(A3)

	MOVE.L	(1*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+8+4-SubSLOTS(A3)
	ADD.W	#$6001,A4
	MOVE.L	A4,RESTA1+8+Desbor-SubSLOTS(A3)
	ADD.W	#$8000-$6001,A4
	MOVE.L	A4,RESTA1+8+Desbor+4-SubSLOTS(A3)

	MOVE.L	($64C-SubSLOTS.W,A3,D1.W*8),PagRuts+$C


	BFEXTU	D2{26:2},D1
	LSL.B	#2,D1
	LEA	Slots-SubSLOTS(A3),A3	<-- Cuidado. A3 Modificado.	2-A
	MOVE.W	-$1C(A3,D1.W*2),RESTA2+0-SLOTS(A3)
	MOVE.L	(2*8)+4(A3,D1.W*8),PagWrite+16+0-SLOTS(A3)

	MOVE.L	(2*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+16+0-SLOTS(A3)
	ADD.L	#$8001,A4
	MOVE.L	A4,RESTA2+0+Desbor-SLOTS(A3)
	ADD.W	#$A000-$8001,A4
	MOVE.L	A4,RESTA2+0+Desbor+4-SLOTS(A3)

	MOVE.L	($650-SLOTS.W,A3,D1.W*8),PagRuts+$10


	LEA	SubSlots-SLOTS(A3),A3	<-- Cuidado. A3 Modificado.	2-B
	MOVE.W	-$1C(A3,D1.W*2),RESTA2+8-SubSLOTS(A3)
	MOVE.L	(2*8)+4(A3,D1.W*8),PagWrite+16+4-SubSLOTS(A3)

	MOVE.L	(2*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+16+4-SubSLOTS(A3)
	ADD.L	#$A001,A4
	MOVE.L	A4,RESTA2+8+Desbor-SubSLOTS(A3)
	ADD.W	#$C000-$A001,A4
	MOVE.L	A4,RESTA2+8+Desbor+4-SubSLOTS(A3)

	MOVE.L	($654-SubSLOTS.W,A3,D1.W*8),PagRuts+$14


	BFEXTU	D2{24:2},D1
	LSL.B	#2,D1
	LEA	Slots-SubSLOTS(A3),A3	<-- Cuidado. A3 Modificado.	3-A
	MOVE.W	-$1A(A3,D1.W*2),RESTA3+0-SLOTS(A3)
	MOVE.L	(3*8)+4(A3,D1.W*8),PagWrite+24+0-SLOTS(A3)

	MOVE.L	(3*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+24+0-SLOTS(A3)
	ADD.L	#$C001,A4
	MOVE.L	A4,RESTA3+0+Desbor-SLOTS(A3)
	ADD.W	#$E000-$C001,A4
	MOVE.L	A4,RESTA3+0+Desbor+4-SLOTS(A3)

	MOVE.L	($658-SLOTS.W,A3,D1.W*8),PagRuts+$18


	LEA	SubSlots-SLOTS(A3),A3	<-- Cuidado. A3 Modificado.	3-B
	MOVE.W	-$1A(A3,D1.W*2),RESTA3+8-SubSLOTS(A3)
	MOVE.L	(3*8)+4(A3,D1.W*8),PagWrite+24+4-SubSLOTS(A3)

	MOVE.L	(3*8)+0(A3,D1.W*8),A4
	MOVE.L	A4,PagRead+24+4-SubSLOTS(A3)
	ADD.L	#$E001,A4
	MOVE.L	A4,RESTA3+8+Desbor-SubSLOTS(A3)
	ADD.W	#$10000-$E001,A4
	MOVE.L	A4,RESTA3+8+Desbor+4-SubSLOTS(A3)

	MOVE.L	($65C-SubSLOTS.W,A3,D1.W*8),PagRuts+$1C


	LEA	Regs,A3		; */*\*/*\*  A3 Restaurado.

	MOVE.W	A5,D1
	CogePag	D1,A5

	MOVE.W	D0,D1
	CogePagE D1,A6
	IFND	NOFDC
	FDCHOOK				; (5.6) WD2793 read hooks
	ENDC

	SIINT
	RTS

; -------------------------------

	IFEQ	FFFF_ON
	CNOP	0,4
FFFF:
	MOVE.B	DA8(A3),D2
	AND.B	#$C0,D2
	BEQ.S	SiFFFF
	Otra2
SiFFFF:
	NOINT
	MOVE.B	(A4),D2
	NOT.B	(A4)
	MOVE.B	(A4),ESROM+$3FFF

	LEA	SUBSLOTS(A3),A4

	BFEXTU	D2{30:2},D1
	LSL.B	#2,D1
	MOVE.W	-$20(A4,D1.W*2),SLOTS-$20(A3)
	MOVE.L	(0*8)+4(A4,D1.W*8),SLOTS+(0*8)+4(A3)
	MOVE.L	(0*8)+0(A4,D1.W*8),SLOTS+(0*8)+0(A3)

	BFEXTU	D2{28:2},D1
	LSL.B	#2,D1
	MOVE.W	-$1E(A4,D1.W*2),SLOTS-$1E(A3)
	MOVE.L	(1*8)+4(A4,D1.W*8),SLOTS+(1*8)+4(A3)
	MOVE.L	(1*8)+0(A4,D1.W*8),SLOTS+(1*8)+0(A3)

	BFEXTU	D2{26:2},D1
	LSL.B	#2,D1
	MOVE.W	-$1C(A4,D1.W*2),SLOTS-$1C(A3)
	MOVE.L	(2*8)+4(A4,D1.W*8),SLOTS+(2*8)+4(A3)
	MOVE.L	(2*8)+0(A4,D1.W*8),SLOTS+(2*8)+0(A3)

	BFEXTU	D2{24:2},D1
	LSL.B	#2,D1
	MOVE.W	-$1A(A4,D1.W*2),SLOTS-$1A(A3)
	MOVE.L	(3*8)+4(A4,D1.W*8),SLOTS+(3*8)+4(A3)
	MOVE.L	(3*8)+0(A4,D1.W*8),SLOTS+(3*8)+0(A3)

	MOVE.B	DA8(A3),D1
	BRA	OUTA8
	ENDC

; -------------------------------

PONBITC:MACRO				; Scr 6
	SWAP	D0
	MOVE.L	#(64*1024),D1
	LSL.B	#1,D2
	ROXL.B	#1,D0
	LSL.W	#1,D2
	LSL.B	#1,D2
	ROXL.B	#1,D0
	LSL.W	#1,D2
	LSL.B	#1,D2
	ROXL.B	#1,D0
	LSL.W	#1,D2
	LSL.B	#1,D2
	ROXL.B	#1,D0
	LSL.W	#1,D2
	BFINS	D0,(A4){\1:4}
	SUB.L	D1,A4
	LSR.W	#4,D2
	LSR.B	#4,D2
	BFINS	D2,(A4){\1:4}
	OR.B	D2,D0
	SUB.L	D1,A4
	BFINS	D0,(A4){\1:4}
	MOVEQ	#0,D1
	SWAP	D0
	ENDM

; --------------------------------------------------------

DARBITA:MACRO				; Scr 5 y 7
	SWAP	D0
	MOVE.W	#(64*512)-1,D0

	MOVE.B	-(A4),D2
	LSL.B	#\1+1,D2
	ROXR.B	#4,D1
	ADD.B	D2,D2
	ROXR.B	#4,D1

	SUB.W	D0,A4

	MOVE.B	-(A4),D2
	LSL.B	#\1+1,D2
	ROXR.B	#4,D1
	ADD.B	D2,D2
	ROXR.B	#4,D1

	SUB.W	D0,A4

	MOVE.B	-(A4),D2
	LSL.B	#\1+1,D2
	ROXR.B	#4,D1
	ADD.B	D2,D2
	ROXR.B	#4,D1

	SUB.W	D0,A4

	MOVE.B	-(A4),D2
	LSL.B	#\1+1,D2
	ROXR.B	#4,D1
	ADD.B	D2,D2
	ROXR.B	#4,D1

	ROL.B	#4,D1
	SWAP	D0
	ENDM


;;PONBITA:MACRO				; Scr 5 y 7
;;	ENDM

; --------------------------------------------------------




DARBITB:MACRO
	SWAP	D0
	MOVE.W	#(32*512),D0
	MOVE.B	(A4),D2
	LSL.B	#\1+1,D2
	ADDX.B	D1,D1
	SUB.W	D0,A4
	MOVE.B	(A4),D2
	LSL.B	#\1+1,D2
	ADDX.B	D1,D1
	SUB.W	D0,A4
	MOVE.B	(A4),D2
	LSL.B	#\1+1,D2
	ADDX.B	D1,D1
	SUB.W	D0,A4
	MOVE.B	(A4),D2
	LSL.B	#\1+1,D2
	ADDX.B	D1,D1
	SUB.W	D0,A4
	MOVE.B	(A4),D2
	LSL.B	#\1+1,D2
	ADDX.B	D1,D1
	SUB.W	D0,A4
	MOVE.B	(A4),D2
	LSL.B	#\1+1,D2
	ADDX.B	D1,D1
	SUB.W	D0,A4
	MOVE.B	(A4),D2
	LSL.B	#\1+1,D2
	ADDX.B	D1,D1
	SUB.W	D0,A4
	MOVE.B	(A4),D2
	LSL.B	#\1+1,D2
	ADDX.B	D1,D1
	SWAP	D0
	ENDM


PONBITB:MACRO				; Scr 8
	SWAP	D0
	MOVE.W	#(32*512),D1
	ROL.B	#1,D2
	BFINS	D2,(A4){\1:1}
	MOVE.B	D2,D0
	SUB.W	D1,A4
	ROL.B	#1,D2
	BFINS	D2,(A4){\1:1}
	OR.B	D2,D0
	SUB.W	D1,A4
	ROL.B	#1,D2
	BFINS	D2,(A4){\1:1}
	OR.B	D2,D0
	SUB.W	D1,A4
	ROL.B	#1,D2
	BFINS	D2,(A4){\1:1}
	OR.B	D2,D0
	SUB.W	D1,A4
	ROL.B	#1,D2
	BFINS	D2,(A4){\1:1}
	OR.B	D2,D0
	SUB.W	D1,A4
	ROL.B	#1,D2
	BFINS	D2,(A4){\1:1}
	OR.B	D2,D0
	SUB.W	D1,A4
	ROL.B	#1,D2
	BFINS	D2,(A4){\1:1}
	OR.B	D2,D0
	SUB.W	D1,A4
	ROL.B	#1,D2
	BFINS	D2,(A4){\1:1}
	OR.B	D2,D0
	SUB.W	D1,A4
	BFINS	D0,(A4){\1:1}
	SWAP	D0
	ENDM

;	------------------------

	CNOP	0,8
IN98:
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BNE.S	IVRAM98
	AND.W	#$3FFF,D1
	LEA	([VRAM.W,A3],D1.W),A2
IVRAM98:
	MOVEQ	#0,D1
	MOVE.B	(A2)+,D1
	RTS


	CNOP	0,8		; Screen 0, 1 y 2
OUT98:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	IFD	TRAPVA			; Debug (TRACE): freeze on a VRAM write to
	CMPA.L	#DIRVRAM+TRAPVA,A2	; TRAPVA from MSX frame TRAPVF on.
	BNE.S	OUT98NoTrap
	CMP.W	#TRAPVF,TrvFrame
	BCS.S	OUT98NoTrap
	IFD	TRAPVV			; ...and with this value.
	CMP.B	#TRAPVV,D1
	BNE.S	OUT98NoTrap
	ENDC
	JMP	TraceFreeze
OUT98NoTrap:
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BEQ.S	VRAM98
	MOVE.B	D2,(A2)+
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	RTS
VRAM98:
	AND.W	#$3FFF,D1
	LEA	([VRAM.W,A3],D1.W),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	MOVE.B	D2,(A2)+
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	RTS

;	-----------

	CNOP	0,8
IN98X:
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BNE.S	IVRAM98X
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
IVRAM98X:
	MOVEQ	#0,D1
	MOVE.B	(A2)+,D1
	RTS


	CNOP	0,8		; Screen 0 (Width 80)
OUT98X:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BEQ.S	VRAM98X
	MOVE.B	D2,(A2)+
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	RTS
VRAM98X:
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	MOVE.B	D2,(A2)+
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	RTS


; OUT98/OUT98X once the SCREEN 5/7 planes are valid (V5All clear): also
; the 1 KB dirty blocks for ActPlanos5. Plain ones otherwise (no cost).
	CNOP	0,8
OUT98M:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BEQ.S	VRAM98M
	MOVE.B	D2,(A2)+
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	LSR.W	#7,D1			; 1 KB block: not in the SCREEN 5/7 planes.
	ST	(VBlk5-REGS.W,A3,D1.W)
	RTS
VRAM98M:
	AND.W	#$3FFF,D1
	LEA	([VRAM.W,A3],D1.W),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	MOVE.B	D2,(A2)+
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	LSR.W	#7,D1			; 1 KB block: not in the SCREEN 5/7 planes.
	ST	(VBlk5-REGS.W,A3,D1.W)
	RTS


	CNOP	0,8
OUT98XM:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BEQ.S	VRAM98XM
	MOVE.B	D2,(A2)+
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	LSR.W	#7,D1			; 1 KB block: not in the SCREEN 5/7 planes.
	ST	(VBlk5-REGS.W,A3,D1.W)
	RTS
VRAM98XM:
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	MOVE.B	D2,(A2)+
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	LSR.W	#7,D1			; 1 KB block: not in the SCREEN 5/7 planes.
	ST	(VBlk5-REGS.W,A3,D1.W)
	RTS

; (4.3) OUT98XM in SCREEN 8 (pair split, SCR0 the SCREEN 5 planes): the byte
; to bank 0/1 (VMAP) and SPRSH, TAB98 at the logical address (BMSConv8),
; VBlk5 at the physical one (the SCREEN 5 planes).
	CNOP	0,8
OUT98XM8:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BNE.S	CRAM98XM8
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
CRAM98XM8:
	ADDQ.L	#1,A2
	MOVE.B	D2,(SPRSH.L,D1.L)
	MOVE.L	D1,A4
	LSR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)
	MOVE.L	A4,D1
	VMAP	D1
	MOVE.B	D2,(DIRVRAM.L,D1.L)
	LSR.L	#8,D1
	LSR.L	#2,D1
	ST	(VBlk5-REGS.W,A3,D1.W)
	MOVEQ	#0,D1
	RTS

;	-----------

	CNOP	0,8
IN98A:
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BNE.S	IVRAM98A
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
IVRAM98A:
	ADDQ.W	#1,A2
POINTA:
	TST.B	Rtg5Dir			; (4.5) RTG: SCREEN 5 reads VRAM (POINTV).
	BNE.L	POINTV
POINTA2:
	ROR.L	#2,D1
	LEA	(SCR0+1+(64*512*3),D1.W),A4
	LSL.L	#1,D1
	BCS	IN98CONA
	BMI.S	IN98A2
	DARBITA	0
	RTS
	CNOP	0,8
IN98A2:
	MOVEQ	#0,D1
	DARBITA	2
	RTS
	CNOP	0,8
IN98CONA:
	BMI.S	IN98A4
IN98A3:
	DARBITA	4
	RTS
	CNOP	0,8
IN98A4:
	MOVEQ	#0,D1
	DARBITA	6
	RTS


; (4.3) SCREEN 7: OUT98A with the byte at its physical place (VMAP) and in
; SPRSH; A2 and the planes keep the logical address.
	CNOP	0,8
VRAM98A7:
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	BRA.S	CRAM98A7
	CNOP	0,8
OUT98A7:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BEQ.S	VRAM98A7
CRAM98A7:
	ADDQ.L	#1,A2
	MOVE.B	D2,(SPRSH.L,D1.L)
	MOVE.L	D1,A4
	VMAP	D1
	MOVE.B	D2,(DIRVRAM.L,D1.L)
	MOVE.L	A4,D1
	BRA	PL98A

	CNOP	0,8
VRAM98A:
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	IFD	U2TRVADDR
	BRA	CRAM98A			; (U2TRAP puts CRAM98A out of .S range.)
	ELSEIF
	BRA.S	CRAM98A
	ENDC

	CNOP	0,8
OUT98AT:				; OUT98A during a mode split: also the
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2			; SCREEN 4 cache's dirty flags.
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BNE.S	CRAM98AT
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
CRAM98AT:
	ROR.L	#3,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)
	ROL.L	#3,D1
	CMP.L	SCRTLo,D1		; In the page shown above the split?
	BCS	CRAM98A
	CMP.L	SCRTHi,D1
	BCC	CRAM98A
	ST	SCRTDirty
	BRA	CRAM98A

	CNOP	0,8		; Screen 5 y 7
OUT98A:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	IFD	U2TRVADDR
	BEQ	VRAM98A			; (U2TRAP puts VRAM98A out of .S range.)
	ELSEIF
	BEQ.S	VRAM98A
	ENDC
CRAM98A:MOVE.B	D2,(A2)+
	TST.B	Rtg5Dir			; (4.5) RTG, SCREEN 5 on VRAM: the planes
	BNE.L	OUT98V			; later (VBlk5; AmiMSX_Rtg_v4.asm).
PL98A:	ADD.L	D1,D1
INIOUTSC5:
	MOVE.W	(INIOUTSC5+2,PC,D2.W*2),D2	; d8=0: Devpac form was (PC,D2.W*2)

	BFINS	D2,SCR0+$18000{D1:2}
	LSR.W	#2,D2
	BFINS	D2,SCR0+$10000{D1:2}
	LSR.B	#2,D2
	BFINS	D2,SCR0+$08000{D1:2}
	LSR.B	#2,D2
	BFINS	D2,SCR0+$00000{D1:2}
	LSR.B	#2,D2
	BFINS	D2,SCR0-$08000{D1:2}
	MOVEQ	#0,D1
	RTS

;;	LSR.L	#4,D1
;;	ST	(TAB98-REGS.W,A3,D1.W)
;;	RTS

	CNOP	0,8
CREATABSC5:
	LEA	TABOUTSC5(PC),A0
	MOVE.W	#256-1,D4
	MOVEQ	#0,D3
CRSCR5BUC:
	MOVE.B	D3,D2
	MOVE.W	#$0400,D1

	ADD.B	D2,D2
	ROL.B	#3,D2
	ROXL.B	#2,D2
	BFINS	D2,D1{30:2}
	MOVE.B	D2,D0
	ROR.B	#4,D2
	ADDX.B	D2,D2
	BFINS	D2,D1{28:2}
	OR.B	D2,D0
	ROL.B	#3,D2
	ROXL.B	#2,D2
	BFINS	D2,D1{26:2}
	OR.B	D2,D0
	ROR.B	#4,D2
	ADDX.B	D2,D2
	BFINS	D2,D1{24:2}
	OR.B	D2,D0
	BFINS	D0,D1{22:2}

	MOVE.W	D1,(A0)+
	ADDQ.B	#1,D3
	DBF	D4,CRSCR5BUC
	RTS
FINOUTSC5:
TABOUSC5SIZ=(FINOUTSC5-INIOUTSC5)-2
	DS.B	$200-TABOUSC5SIZ
TABOUTSC5:DS.W	$110



;	-----------

	CNOP	0,8
IN98C:
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BNE.S	IVRAM98C
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
IVRAM98C:
	MOVEQ	#0,D1
	MOVE.B	(A2)+,D1
POINTC:
	RTS


	CNOP	0,8
VRAM98C:
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	BRA.S	CRAM98C

	CNOP	0,8		; Screen 6
OUT98C:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BEQ.S	VRAM98C
CRAM98C:MOVE.B	D2,(A2)+
	LSR.L	#1,D1
	BCS.S	OUT98C2
	LEA	(SCR0+(64*1024*1),D1.L),A4
	LSR.W	#2,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	PONBITC	0
	RTS
OUT98C2:
	LEA	(SCR0+(64*1024*1),D1.L),A4
	LSR.W	#2,D1
	ST	(TAB98-REGS.W,A3,D1.W)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)
	PONBITC	4
	RTS

;	-----------

	CNOP	0,8
IN98B:
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BNE.S	IVRAM98B
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
IVRAM98B:
	ADDQ.L	#1,A2		; (4.3) A2: the logical address; the byte
	VMAP	D1		; from bank 0/1.
	LEA	(DIRVRAM.L,D1.L),A4
	MOVEQ	#0,D1
	MOVE.B	(A4),D1
	RTS

POINTB:				; (4.3) POINT/LMCM in SCREEN 8: D1 = the logical
	VMAP	D1		; address; the VRAM byte (the planes lag behind
	LEA	(DIRVRAM.L,D1.L),A4	; VDP2Escr8 until the frame's conversion).
	MOVEQ	#0,D1
	MOVE.B	(A4),D1
	RTS


	ADDQ	#1,A2
POINTBp:
	ROR.L	#3,D1
	LEA	(SCR0+(32*512*7),D1.W),A4

	LSL.L	#1,D1
	BCS	IN98CONB	; 1xx
	LSL.L	#1,D1
	BCS	IN98CONB2	; 01x
	BMI	IN98B1		; 001
IN98B0:
	MOVEQ	#0,D1
	DARBITB	0
	RTS

IN98CONB:
	LSL.L	#1,D1
	BCS	IN98CONB3	; 11x
	BMI	IN98B5		; 101
IN98B4:
	MOVEQ	#0,D1
	DARBITB	4
	RTS


IN98CONB2:
	BMI	IN98B3		; 011
IN98B2:
	MOVEQ	#0,D1
	DARBITB	2
	RTS

IN98CONB3:
	BMI	IN98B7		; 111
IN98B6:
	MOVEQ	#0,D1
	DARBITB	6
	RTS


IN98B1:
	MOVEQ	#0,D1
	DARBITB	1
	RTS
IN98B3:
	MOVEQ	#0,D1
	DARBITB	3
	RTS
IN98B5:
	MOVEQ	#0,D1
	DARBITB	5
	RTS
IN98B7:
	MOVEQ	#0,D1
	DARBITB	7
	RTS



	CNOP	0,8
VRAM98B:
	AND.L	#$1FFFF,D1
	LEA	(DIRVRAM.L,D1.L),A2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	BRA.S	CRAM98B

	CNOP	0,8		; Screen 8
OUT98B:
	IFD	U2TRVADDR
	U2TRAP
	ENDC
	MOVE.B	D1,D2
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	TST.B	D1
	BEQ.S	VRAM98B
CRAM98B:ADDQ.L	#1,A2			; (4.3) A2: the logical address. The
	MOVE.B	D2,(SPRSH.L,D1.L)	; byte to bank 0/1 (VMAP) and SPRSH;
	MOVE.L	D1,A4			; the dirty flags stay logical (the
	VMAP	D1			; conversion reads logical runs).
	MOVE.B	D2,(DIRVRAM.L,D1.L)
	MOVE.L	A4,D1
	ROR.L	#3,D1			; (4.4: the plane lookups before this
	ST	(TAB98-REGS.W,A3,D1.W)	; were left over from 3.1)
	ST	(TAB98B-REGS.W,A3,D1.W)	; (Cache bank 2.)


	MOVEQ	#0,D1		; * NEW *
	RTS			; * NEW *


	LSL.L	#1,D1
	BCS	OU98CONB	; 1xx
	LSL.L	#1,D1
	BCS	OU98CONB2	; 01x
	BMI	OUT98B1		; 001
OUT98B0:
	MOVEQ	#0,D1
	PONBITB	0
	RTS

OU98CONB:
	LSL.L	#1,D1
	BCS	OU98CONB3	; 11x
	BMI	OUT98B5		; 101
OUT98B4:
	MOVEQ	#0,D1
	PONBITB	4
	RTS


OU98CONB2:
	BMI	OUT98B3		; 011
OUT98B2:
	MOVEQ	#0,D1
	PONBITB	2
	RTS

OU98CONB3:
	BMI	OUT98B7		; 111
OUT98B6:
	MOVEQ	#0,D1
	PONBITB	6
	RTS


OUT98B1:
	MOVEQ	#0,D1
	PONBITB	1
	RTS
OUT98B3:
	MOVEQ	#0,D1
	PONBITB	3
	RTS
OUT98B5:
	MOVEQ	#0,D1
	PONBITB	5
	RTS
OUT98B7:
	MOVEQ	#0,D1
	PONBITB	7
	RTS



; -------------------------------

	CNOP	0,8
IN99:
	MOVE.L	#OUT99a,DREGOUT99(A3)
	IFD	U2TRV
	TRVLOG	$E4,VDPREGL(A3)		; (U2TRV) status read (S#n)
	ENDC
	MOVE.B	VDPREGL(A3),D2
	JMP	([IVDPPUNT-$400.W,PC,D2.W*4])

	CNOP	0,8
IVDPPUNT:
	DC.L	IVDP0		; 0
	DC.L	IVDP1
	DC.L	IVDP2
	DC.L	IVDP3
	DC.L	IVDPN
	DC.L	IVDP5
	DC.L	IVDPN
	DC.L	IVDP7
	DC.L	IVDP8		; 8	(4.4) SRCH's X
	DC.L	IVDP9
	DC.L	IVDPN
	DC.L	IVDPN
	DC.L	IVDPN
	DC.L	IVDPN
	DC.L	IVDPN
	DC.L	IVDPN		; F

	CNOP	0,8
OUT9Aa:
	MOVE.L	#OUT9Ab,DREGOUT9A(A3)

	AND.B	#$77,D1
	MOVE.B	D1,DATPAL(A3)
	RTS

OUT9Ab:
	MOVE.L	#OUT9Aa,DREGOUT9A(A3)

	MOVE.B	D1,D2			; (4.1.2) Levels by table (PalLvRB/G):
	AND.B	#$07,D2			; openMSX's, not 2n ($EEE white). D2.W
	MOVE.B	(PalLvG-$100.L,D2.W),D2	; is $01xx here (see the MOVEs below).
	MOVEQ	#0,D1
	MOVE.B	DATPAL(A3),D1		; 0RRR0BBB
	MOVE.W	(PalLvRB.L,D1.W*2),D1
	OR.B	D2,D1
	MOVE.B	VDPREGP(A3),D2
	AND.B	#$0F,D2
	ADDQ.B	#1,VDPREGP(A3)
; -=-
	MOVE.W	D1,(MSX2Pal-$200.L,D2.W*2)
; -=-
	MOVE.W	D1,(COLORSPR2+2-$400.L,D2.W*4)
; (4.0) Not to the hardware: the master copper list loads COLORMSX2 and
; COLORSPR2 every frame, so the colours change at a frame start, not half
; way down the frame the Amiga is showing (fades on fast machines).
; -=-
	SWAP	D0
	MOVE.B	MCAGA+10,D0
	TST.B	D2
	BNE.S	OU9ANoCero
	BTST	#5,DVDP8(A3)
	BNE.S	OU9ANoCero
	EOR.B	D0,D2
	MOVE.W	D1,(COLORMSX2+2-$400.L,D2.W*4)
	SWAP	D0
; -=-
	BRA.S	OU9ACap
OU9ANoCero:
	EOR.B	D0,D2
	MOVE.W	D1,(COLORMSX2+2-$400.L,D2.W*4)
	SWAP	D0
; -=-
; Palette write during the display: an event for the copper (AcCoRutPal).
OU9ACap:
	MOVE.W	CurLine(A3),D1
	BEQ	OU9ACapX
	CMP.W	#212,D1
	BCC	OU9ACapX
	TST.W	PalEvN
	BEQ.S	OU9ACapN
	SUB.W	PalEvLast,D1		; Same burst (within 8 lines)?
	CMP.W	#8,D1
	BCS.S	OU9ACapU
	MOVE.W	CurLine(A3),D1
OU9ACapN:
	CMP.W	#PALEVMAX,PalEvN
	BCC	OU9ACapX
	MOVE.W	D1,PalEvLast
	ADDQ.W	#1,D1			; From the next line.
	OR.B	#$04,(TabRasCMDS.L,D1.W)
	MOVE.W	D1,PalEvTmp		; (No stack here: A7 is the Restas table.)
	MOVE.W	PalEvN,D1
	ADD.W	D1,D1
	MOVE.W	PalEvTmp,(PalEvLines.L,D1.W)
	ADDQ.W	#1,PalEvN
	MOVE.B	#3,PalSplitSeen
OU9ACapU:
	MOVE.W	PalEvN,D1
	SUBQ.W	#1,D1
	LSL.W	#5,D1			; 32 bytes an event.
	MOVE.L	MSX2Pal+0,(PalEvBuf+0.L,D1.W)
	MOVE.L	MSX2Pal+4,(PalEvBuf+4.L,D1.W)
	MOVE.L	MSX2Pal+8,(PalEvBuf+8.L,D1.W)
	MOVE.L	MSX2Pal+12,(PalEvBuf+12.L,D1.W)
	MOVE.L	MSX2Pal+16,(PalEvBuf+16.L,D1.W)
	MOVE.L	MSX2Pal+20,(PalEvBuf+20.L,D1.W)
	MOVE.L	MSX2Pal+24,(PalEvBuf+24.L,D1.W)
	MOVE.L	MSX2Pal+28,(PalEvBuf+28.L,D1.W)
OU9ACapX:
	MOVEQ	#0,D1
	RTS

; -=*=-

OUT9B:
	IFD	U2TRV
	TRVLOG	$E8,D1			; (U2TRV) port 9B: indirect register data
	ENDC
	SWAP	D2
	MOVE.B	D1,D2
	MOVE.B	VDPREGE(A3),D1
	BMI.S	NOAUINC
	ADDQ.B	#1,VDPREGE(A3)
	BPL.S	NOAUINC
	AND.B	#$7F,VDPREGE(A3)
NOAUINC:
	AND.W	#$007F,D1
	CMP.B	#$11,D1			; NO SE PUEDE ESCRIBIR A SI MISMO.
	BEQ.S	NOESVD2			; NO SE PUEDE ESCRIBIR A SI MISMO.
	AND.W	#$00FF,D2
	IFD	VWLOG
	VWLOGM
	ENDC
	JMP	([VDPPUNT.W,PC,D1.W*4])
	CNOP	0,8
NOESVD2:SWAP	D2
	RTS

	CNOP	0,8
OUT99a:
	MOVE.L	#OUT99b,DREGOUT99(A3)
	IFD	U2TRV
	TRVLOG	$E1,D1			; (U2TRV) port 99: first byte
	ENDC
	SWAP	D2
	MOVE.B	D1,D2
	SWAP	D2
	RTS
	CNOP	0,8
OUT99b:
	IFD	U2TRV
	BMI	ESVDP			; (U2TRV: the log puts ESVDP out of .S range.)
	ELSEIF
	BMI.S	ESVDP
	ENDC
	MOVE.L	#OUT99a,DREGOUT99(A3)
	IFD	U2TRV
	TRVLOG	$E2,D1			; (U2TRV) port 99: address high byte
	U2TRVPC				; (U2TRV) and the Z80 PC
	ENDC
	SWAP	D2
	AND.B	#$3F,D1
	LSL.W	#8,D1
	MOVE.B	D2,D1
	LEA	([VRAM.W,A3],D1.W),A2
	SWAP	D2
	RTS
ESVDP:
	MOVE.L	#OUT99a,DREGOUT99(A3)
	IFD	U2TRV
	TRVLOG	$E3,D1			; (U2TRV) port 99: register byte
	U2TRVPC				; (U2TRV) and the Z80 PC
	ENDC
	AND.W	#$007F,D1
	SWAP	D2
	AND.W	#$00FF,D2
	IFD	VWLOG
	VWLOGM
	ENDC
	JMP	([VDPPUNT.W,PC,D1.W*4])

	CNOP	0,8
VDPPUNT:
	DC.L	VDP0		; 0
	DC.L	VDP1
	DC.L	VDP2
	DC.L	VDP3
	DC.L	VDP4
	DC.L	VDP5
	DC.L	VDP6
	DC.L	VDP7
	DC.L	VDP8		; 8
	DC.L	VDP9
	DC.L	VDPA
	DC.L	VDPB
	DC.L	VDPC
	DC.L	VDPD
	DC.L	VDPE
	DC.L	VDPF

	DC.L	VDP10		; 10
	DC.L	VDP11
	DC.L	VDP12
	DC.L	VDP13
	DC.L	ARET
	DC.L	ARET
	DC.L	ARET
	DC.L	VDP17
	DC.L	ARET		; 18
	DC.L	VDPR25		; 19: R#25 (V9958: MSK)
	DC.L	VDPR26		; 1A: R#26 (V9958: coarse scroll, kept)
	DC.L	VDPR27		; 1B: R#27 (V9958: fine scroll)
	DC.L	ARET
	DC.L	ARET
	DC.L	ARET
	DC.L	ARET

	DC.L	VDP20		; 20
	DC.L	VDP21
	DC.L	VDP22
	DC.L	VDP23
	DC.L	VDP24
	DC.L	VDP25
	DC.L	VDP26
	DC.L	VDP27
	DC.L	VDP28		; 28
	DC.L	VDP29
	DC.L	VDP2A
	DC.L	VDP2B
	DC.L	VDP2C
	DC.L	VDP2D
	DC.L	VDP2Enada
	DC.L	ARET		; 2F

	REPT	16
	DC.L	ARET		; 30-3F.
	ENDR

	REPT	64
	DC.L	ARET		; 40-7F.
	ENDR

	DC.L	ARET
	DC.L	ARET

; -------------------------------


; -----------------------------=> Conversi�n de tablas para Screen 8
	CNOP	0,8
PasScr8Out:	DS.B	$100
PasScr8In:	DS.B	$100
; -----------------------------<=


; -------------------------------------> Outs para FM-Pack
	CNOP	0,8
IN7C:
;;	MOVE.W	#$F00,$DFF180
	MOVE.B	D7C(A3),D1
	RTS

	CNOP	0,8
IN7D:
;;	MOVE.W	#$F0,$DFF180
	MOVE.B	D7C(A3),D1
	AND.W	#$3F,D1
	MOVE.B	(Tabla7C.W,PC,D1.W),D1
	RTS

	CNOP	0,8
OUT7C:
;;	MOVE.W	#$F,$DFF180
	MOVE.B	D1,D7C(A3)
	RTS

; (5.4) The five drums' keys -> D1.B, as 0Eh's bits (BD SD TOM CYM HH): a
; drum is keyed by 0Eh in rhythm mode and by its channel's own key bit.
FMXDRKEYS	MACRO
	MOVEQ	#0,D1
	BTST	#5,Tabla7C+$E
	BEQ.S	.a\@
	MOVE.B	Tabla7C+$E,D1
	AND.B	#$1F,D1
.a\@:	BTST	#4,Tabla7C+$26
	BEQ.S	.b\@
	OR.B	#$10,D1
.b\@:	BTST	#4,Tabla7C+$27
	BEQ.S	.c\@
	OR.B	#$09,D1
.c\@:	BTST	#4,Tabla7C+$28
	BEQ.S	.d\@
	OR.B	#$06,D1
.d\@:
	ENDM

OUT7D:
;;	MOVE.W	#-1,$DFF180
	ST	FmUsed			; (4.0) The game plays MSX-Music: Smooth
					; display off (its late frames slowed
					; the music: Lilly's Saga, Bombaman).
	IFD	PERF
	ADDQ.L	#1,Opll7DCnt		; (perf.bin: OPLL data writes)
	ENDC
	IFD	FMXREC			; (FMX check build) frame, register, value.
	MOVE.L	FMXRecWP,A4
	CMP.L	#FMXRecWEnd,A4
	BCC.S	O7DRec
	MOVE.W	FMXFrN,(A4)+
	MOVE.B	D7C(A3),(A4)+
	MOVE.B	D1,(A4)+
	MOVE.L	A4,FMXRecWP
O7DRec:
	ENDC
	IFD	FMACC			; (Accurate FM) FmaO7D: the register marked
	JMP	FmaO7D			; written, the write logged for FmaFrame (out
O7DFa:					; of line: the OUTS jumps reach 32 KB).
	ENDC
	MOVE.B	D1,D2
	MOVE.B	D7C(A3),D1
	AND.W	#$3F,D1
	LEA	(Tabla7C.W,PC,D1.W),A4
	CMP.B	#$08,D1			; (4.0, FMX) 00h-07h: custom instrument
	BCS.S	O7DPat			; changed. 20h-28h: key off -> on is a
	SUB.B	#$20,D1			; key-on event for the channel (kept
	CMP.B	#$08,D1			; until the next frame, so that an
	BHI.S	O7DSt			; off/on in one frame retriggers).
	BTST	#4,D2
	BEQ.S	O7DSt
	BTST	#4,(A4)
	BNE.S	O7DSt
	ST	FMXKeyEv-Tabla7C-$20(A4)
O7DSt:	CMP.B	#$EE,D1			; (5.4) 0Eh, 26h-28h (D1 = register - 20h):
	BEQ.S	O7DDr			; a drum's key, off -> on, is an event.
	CMP.B	#6,D1
	BCS.S	O7DSn
	CMP.B	#8,D1
	BLS.S	O7DDr
O7DSn:	MOVE.B	D2,(A4)
	RTS
O7DDr:	JMP	FMXDrWr			; (out of line: the OUTS jumps reach 32 KB)
O7DPat:	ST	FMXPDirty
	MOVE.B	D2,(A4)
	RTS

	CNOP	0,8
Tabla7C:DCB.B	$44,$FF		; Tabla para FM-Pack
	DCB.B	4,0
FMXKeyEv:	DCB.B	9,0		; (4.0) FMX key-on events, channels 0-8.
FMXDrEv:	DC.B	0		; (5.4) drum key-on events, as 0Eh's bits
FMXDrWas:	DC.B	0		; (5.4) (OUT 7Dh: the keys before the write)
		DC.B	0
	IFD	PERF
Opll7DCnt:	DC.L	0
	ENDC
; -------------------------------------<


	CNOP	0,8
IND0:
	ADD.B	#$35,DATD0
	MOVE.B	DATD0,D1
	RTS
DATD0:	DC.W	0


	CNOP	0,8
INB4:
	MOVE.B	DB4(A3),D1
	RTS
	CNOP	0,8
INB5:
	MOVEQ	#0,D1
	MOVE.B	DB4(A3),D1
	MOVE.B	DB5(A3),D2
	LSL.B	#4,D2
	OR.B	D2,D1
	IFD	TURBOR			; (turbo R) RtcTabP: the GT's own block
	MOVE.L	RtcTabP,A4		; (TRRtcInit).
	MOVE.B	(A4,D1.W),D1
	ELSE
	MOVE.B	(TABLAB4,PC,D1.W),D1
	ENDC
	OR.B	#$F0,D1
	RTS

	CNOP	0,8
OUTB4:
	AND.B	#$0F,D1
	MOVE.B	D1,DB4(A3)
	RTS

OUTB5:
	MOVE.B	DB4(A3),D2
	CMP.B	#$0D,D2
	BNE.S	NOES13
	AND.B	#$03,D1
	MOVE.B	D1,DB5(A3)
	RTS
NOES13:
	MOVE.B	D1,D2
	MOVEQ	#0,D1
	MOVE.B	DB5(A3),D1
	LSL.B	#4,D1
	OR.B	DB4(A3),D1
	IFD	TURBOR
	MOVE.L	RtcTabP,A4
	ADDA.W	D1,A4
	ELSE
	LEA	(TABLAB4,PC,D1.W),A4
	ENDC
	MOVE.B	D2,(A4)
	RTS

	IFND	TABLAB4
	CNOP	0,8
TABLAB4:
	DC.L	$F6F2F8F4,$F0F2F5F7,$F2F0F1F7,$F8F0F0F0
	DC.L	$F0F0F0F0,$F0F0F0F0,$F0F0F1F3,$F0F1F0F0
;	DC.L	$FAF9F7F0,$F8F2F7F1,$F1F0F3F0,$F7F2F0F0	; 40
	DC.L	$FAF9F7F0,$F0F5F7F1,$F1F0F3F0,$F7F2F0F0	; 80
	DC.L	$F2F1F4FD,$F6F9F6F7,$F6F1F6F0,$F0F3F0F0
; -------------------------------------------------------------
;	DC.L	$F6F2F8F4,$F0F2F5F7,$F2F0F1F7,$F8F0F0F0
;	DC.L	$F0F0F0F0,$F0F0F0F0,$F0F0F1F3,$F0F1F0F0
;	DC.L	$FAF9F700,$50050F04,$0403F3F0,$F7F2F0F0
;	DC.L	$024FF46B,$B6000000,$00000000,$00F3F0F0
; -------------------------------------------------------------
	ENDC
	DS.L	8
; -------------------------------------<=


; -------------------------------------=> Emulaci�n de la Kanji ROM.
OutD8:
	AND.B	#$3F,D1
	MOVE.B	D1,KanjiD8(A3)
	SF	KanjiCnt(A3)
	RTS
OutD9:
	AND.B	#$3F,D1
	MOVE.B	D1,KanjiD9(A3)
	SF	KanjiCnt(A3)
	RTS

InD9:
	MOVEQ	#0,D1
	MOVE.B	KanjiD9(A3),D1
	LSL.W	#6,D1
	OR.B	KanjiD8(A3),D1
	LSL.L	#5,D1
	OR.B	KanjiCnt(A3),D1
	MOVE.L	DirKanji,A4
	LEA	(A4,D1.L),A4

	ADDQ.B	#$1,D1
	AND.B	#$1F,D1
	MOVE.B	D1,KanjiCnt(A3)

	MOVEQ	#0,D1
	MOVE.B	(A4),D1
	RTS
; -------------------------------------<=

; -------------------------------------=> Emulaci�n Caset.
	CNOP	0,8
ED18:
	TST.B	ModoCaset
	BEQ.S	CasetError2
	BSR.W	MiraCtrlStop
	Otra2
; -=-=-
ED19:
	TST.B	ModoCaset
	BEQ.S	CasetError2
	BSR.W	MiraCtrlStop
	MOVE.B	([LoadCaset]),D7
	ADDQ.L	#1,LoadCaset
	SUBQ.W	#1,SizeCaset
	BCS.W	CasetError
	Otra2
; -=-=-
ED1A:
	TST.B	ModoCaset
	BNE.S	CasetError2
	BSR.S	MiraCtrlStop
	Otra2
; -=-=-
	CNOP	0,8
CasetError2:
	BSET	#0,D3
	Otra2
; -=-=-
ED1B:
	TST.B	ModoCaset
	BNE.S	CasetError2
	BSR.S	MiraCtrlStop
	MOVE.B	D7,([SaveCaset])
	ADDQ.L	#1,SaveCaset
	ADDQ.W	#1,SizeCaset
	BMI.S	CasetError
	Otra2
; -=-=-
	CNOP	0,8
MiraCtrlStop:
	BCLR	#0,D3
	BTST	#1,KEY+6(A3)		; Ctrl
	BNE.S	FinCaset
	ADDQ	#4,SP
	BTST	#4,KEY+7(A3)		; F7.
	BEQ.S	CasetError
	SUBQ	#4,SP
FinCaset:
	RTS
; -=-=-
	CNOP	0,8
CasetError:
	MOVE.L	DirCaset,LoadCaset
	MOVE.L	DirCaset,SaveCaset
	MOVE.W	BucCaset,SizeCaset
	BSET	#0,D3
	Otra2
; -------------------------------------<=

; -------------------------------------=> Emulaci�n Rat�n
	CNOP	0,8
ED16:			;	**** MOUSE EMULATION ****
	TST.B	LEEJOY2(A3)
	BEQ.S	FINRAT

	CMP.B	#12,D7
	BEQ.S	LEEDRAT
	CMP.B	#13,D7
	BEQ.S	LEEXRAT		; Registros PAD:
	MOVE.B	YMOUSE,D7	; 12 ->lee mouse 1 y guarda movs. en mem.
	BRA.S	FINRAT		; 13 ->devuelve en A mov. X mouse 1 (de mem)
LEEXRAT:MOVE.B	XMOUSE,D7	; 14 ->devuelve en A mov. Y mouse 1 (de mem)
	BRA.S	FINRAT		; 16 ->idem que el 12 pero mouse 2
LEEDRAT:MOVE.W	$DFF00A,D1	; 17 ->idem que el 13 pero mouse 2
	MOVE.W	D1,YMOUSE	; 18 ->idem que el 14 pero mouse 2
	MOVE.B	ANTMOY,D2
	SUB.B	D2,YMOUSE
	MOVE.B	ANTMOX,D2
	SUB.B	D2,XMOUSE
	MOVE.W	D1,ANTMOY
	MOVE.B	#-1,D7	; PAD(12) devuelve -1
FINRAT:	Otra2

YMOUSE:	DC.B	0
XMOUSE:	DC.B	0
ANTMOY:	DC.B	0
ANTMOX:	DC.B	0

	CNOP	0,8

; Parchear fichero "HINIROM.2" posici�n &H1AE (contiene C3,DD,34)
; -----------------===========----------=====--------------------
; -------------------------------------<=


; -------------------------------------<=
; -------------------------------------<=


; -------------------------------------=> ROM Mappers.

	CNOP	0,8
PagRuts:
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper0:			; Standard
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper1:			; Konami 1
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	KON18
	DC.L	KON18
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper2:			; Konami 2
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	Kon24
	DC.L	Kon26
	DC.L	Kon28
	DC.L	Kon2A
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper3:			; ASCII 1
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	Asc16
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper4:			; ASCII 2
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	Asc26
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper5:			; SCC 1
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	SCC14
	DC.L	SCC16
	DC.L	SCC18
	DC.L	SCC1A
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper6:			; SCC 2
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	SCC24
	DC.L	SCC26
	DC.L	SCC28
	DC.L	SCC2A
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper7:			; R-Type (4.5)
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	RTyp1
	DC.L	RTyp1
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper8:			; (5.2) ASCII16-X (AmiMSX_Asx_v5.asm); (5.3) every
	DC.L	AsxF0			; write reaches its flash chip
	DC.L	AsxW1
	DC.L	AsxF2
	DC.L	AsxW3
	DC.L	AsxF4
	DC.L	AsxW5
	DC.L	AsxF6
	DC.L	AsxW7

Mapper9:			; (5.4) NEO-16 (AmiMSX_Neo_v5.asm)
	DC.L	NeoW0
	DC.L	NeoW1
	DC.L	NeoW2
	DC.L	NeoW3
	DC.L	NeoW4
	DC.L	NeoW5
	DC.L	NeoW6
	DC.L	NeoW7

;	--=--=--=--=--=--

	CNOP	0,8
OtraInstr:
	Otra2

;	--=--=--=--=--=--

Asc26:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1

	AND.W	#$1000,D1		; �P�gina 0 o 1?
	BNE	KON18

	SUB.W	(A7),A5

	BankNum	MaskROM2,NumROM2

	MULU	#$4100,D1
	ADD.L	MapROMBase1(A3),D1
	SUB.L	#$4000,D1
Asc26J:					; (4.4) (Asc26S: the SRAM page)
	MOVE.L	D1,PagRead+8+0(A3)
	MOVE.L	D1,SLOTS+(32*1)+8(A3)

	MOVE.W	D1,Resta1+0(A3)
	MOVE.W	D1,SLOTSR+(8*1)+2(A3)

	ADD.L	#$0080,D1

	MOVE.L	D1,PagRead+8+4(A3)
	MOVE.L	D1,SubSLOTS+(32*1)+8(A3)

	MOVE.W	D1,Resta1+8(A3)
	MOVE.W	D1,SubSLOTSR+(8*1)+2(A3)

	ADD.L	#$4001-$80,D1
	MOVE.L	D1,Resta1+0+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta1+0+Desbor+4(A3)

	ADDQ.L	#$0001,D1
	MOVE.L	D1,Resta1+8+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta1+8+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

KON18:
	SUB.W	(A7),A5

	BankNum	MaskROM2,NumROM2
KON18N:					; (4.5) (RTyp1: the bank in D1)

	MULU	#$4100,D1
	ADD.L	MapROMBase1(A3),D1
	SUB.L	#$8000,D1
KON18J:					; (4.4) (Asc26S: the SRAM page)
	MOVE.L	D1,PagRead+16+0(A3)
	MOVE.L	D1,SLOTS+(32*1)+16(A3)

	MOVE.W	D1,Resta2+0(A3)
	MOVE.W	D1,SLOTSR+(8*1)+4(A3)

	ADD.L	#$0080,D1

	MOVE.L	D1,PagRead+16+4(A3)
	MOVE.L	D1,SubSLOTS+(32*1)+16(A3)

	MOVE.W	D1,Resta2+8(A3)
	MOVE.W	D1,SubSLOTSR+(8*1)+4(A3)

	ADD.L	#$8001-$80,D1
	MOVE.L	D1,Resta2+0+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta2+0+Desbor+4(A3)

	ADDQ.L	#$0001,D1
	MOVE.L	D1,Resta2+8+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta2+8+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5

	Otra2

; (4.5) R-Type mapper (openMSX RomRType, checked in openMSX 21: any write in
; 4000h-7FFFh, Mapper7 entries 2-3): the written value selects the 16 KB bank
; at 8000h-BFFFh: value AND 17h if bit 4 is set, else value AND 0Fh.
; 4000h-7FFFh stays on bank 17h (set at power on, Slt1EsPowerOn).
RTyp1:
	SUB.W	(A7),A5
	MOVEQ	#0,D1
	MOVE.B	(A4),D1
	BTST	#4,D1
	BEQ.S	RTyp1L
	AND.B	#$17,D1
	BRA.S	RTyp1C
RTyp1L:	AND.B	#$0F,D1
RTyp1C:	CMP.W	NumROM2,D1		; (a smaller ROM: masked as BankNum)
	BCS.S	RTyp1M
	AND.W	MaskROM2(A3),D1
RTyp1M:	BTST	#5,DA8(A3)		; Page 2 on this slot? Any write in
	BNE.S	RTyp1O		; page 1 selects the bank, so the BIOS can
	BTST	#4,DA8(A3)		; do it while page 2 shows its own ROM
	BNE	KON18N		; (MSX2+ slot 0): then only the tables.
RTyp1O:	MULU	#$4100,D1
	ADD.L	MapROMBase1(A3),D1
	SUB.L	#$8000,D1
	MOVE.L	D1,SLOTS+(32*1)+16(A3)
	MOVE.W	D1,SLOTSR+(8*1)+4(A3)
	ADD.L	#$0080,D1
	MOVE.L	D1,SubSLOTS+(32*1)+16(A3)
	MOVE.W	D1,SubSLOTSR+(8*1)+4(A3)
	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

; (4.0) Flash Konami SCC cartridges (Konami Ultimate Collection style, e.g.
; Pampas & Selene, 2 MB): Konami SCC banking plus an AMD flash chip for game
; saves. Writing 7FFFh with bit 4 set enables flash writes; while enabled,
; writes in 4000h-BFFFh are flash commands (unlock AAh at xAAAh, 55h at
; x555h; then A0h: program the next byte, or 80h, unlock, 30h at an address:
; erase its 64 KB sector). Operations end at once (as in openMSX), so a
; program's status poll reads the final data. The ROM image in memory
; changes; nothing is saved to disk. Only ROMs over 512 KB (no real Konami
; SCC game is that big).
FlashReg:
	IFD	FLCOUNT
	ADDQ.W	#1,FlDbg+0		; (perf.bin: 7FFFh writes, last value)
	MOVE.B	(A4),FlDbg+2
	ENDC
	CMP.W	#64,NumROM
	BLS.S	FlashRgX
	MOVE.B	(A4),D1
	BTST	#4,D1
	IFND	FLNEVER
	SNE	FlashOn
	ENDC
	SF	FlState
FlashRgX:
	Otra2

FlashW4:
	MOVE.W	#8,FlPage		; (D2's high word is Z80 state: keep
	BRA.S	FlashW			; off it)
FlashW6:
	MOVE.W	#12,FlPage
	BRA.S	FlashW
FlashW8:
	MOVE.W	#16,FlPage
	BRA.S	FlashW
FlashWA:
	MOVE.W	#20,FlPage
; D1.L = Z80 address, FlPage = page offset (PagRead), (A4) = value.
FlashW:
	IFD	FLCOUNT
	ADDQ.W	#1,FlDbg+4		; (perf.bin: flash command writes)
	ENDC
	MOVEM.L	D3-D4/A0,FlSave		; (no stack here)
	MOVE.B	(A4),D3
	MOVE.W	D1,D4
	AND.W	#$FFF,D4
	TST.B	FlState
	BNE.S	FlashS1
	CMP.B	#$AA,D3			; 0: first unlock cycle.
	BNE	FlashRs
	CMP.W	#$AAA,D4
	BNE	FlashRs
	MOVE.B	#1,FlState
	BRA	FlashX
FlashS1:
	CMP.B	#1,FlState		; 1 / 4: second unlock cycle.
	BEQ.S	FlashU2
	CMP.B	#4,FlState
	BNE.S	FlashS2
FlashU2:
	CMP.B	#$55,D3
	BNE	FlashRs
	CMP.W	#$555,D4
	BNE	FlashRs
	ADDQ.B	#1,FlState
	BRA	FlashX
FlashS2:
	CMP.B	#2,FlState		; 2: command.
	BNE.S	FlashS3
	CMP.W	#$AAA,D4
	BNE	FlashRs
	CMP.B	#$A0,D3
	BNE.S	FlashS2e
	MOVE.B	#3,FlState
	BRA	FlashX
FlashS2e:
	CMP.B	#$80,D3
	BNE	FlashRs
	MOVE.B	#6,FlState
	BRA	FlashX
FlashS3:
	CMP.B	#3,FlState		; 3: program (bits can only go to 0).
	BNE.S	FlashS6
	MOVE.W	FlPage,D4
	MOVE.L	PagRead(A3,D4.W),A0
	CMP.L	#SCCRP,A0		; (6.3) (the SCC is in: its bank)
	BNE.S	FlashP1
	MOVE.L	SccSrc,A0
FlashP1:
	AND.B	D3,(A0,D1.L)
	MOVE.L	D1,D4			; (the bank, for the save)
	AND.L	#$E000,D4
	ADD.L	A0,D4
	SUB.L	MapROMBase1(A3),D4
	DIVU.W	#$2080,D4
	AND.L	#$FFFF,D4
	FLMARK	D4
	IFD	FLCOUNT
	ADDQ.W	#1,FlDbg+6		; (programs)
	ENDC
	BRA	FlashRs
FlashS6:
	CMP.B	#6,FlState		; 6: erase, first unlock cycle again.
	BNE.S	FlashS5
	CMP.B	#$AA,D3
	BNE	FlashRs
	CMP.W	#$AAA,D4
	BNE	FlashRs
	MOVE.B	#4,FlState
	BRA	FlashX
FlashS5:
	CMP.B	#$30,D3			; 5: sector erase (64 KB: 8 banks).
	BNE.S	FlashRs
	MOVE.W	FlPage,D4
	MOVE.L	PagRead(A3,D4.W),A0
	CMP.L	#SCCRP,A0		; (6.3) as FlashS3
	BNE.S	FlashE1
	MOVE.L	SccSrc,A0
FlashE1:
	MOVE.L	D1,D4
	AND.L	#$E000,D4
	ADD.L	D4,A0			; this bank's data
	MOVE.L	A0,D4
	SUB.L	MapROMBase1(A3),D4
	DIVU.W	#$2080,D4
	AND.L	#$F8,D4			; first bank of the sector
	FLMARK	D4
	MOVE.L	D4,D3
	ADDQ.W	#8,D3
	CMP.W	NumROM,D3
	BHI.S	FlashRs
	MULU.W	#$2080,D4
	ADD.L	MapROMBase1(A3),D4
	MOVE.L	D4,A0
	IFD	FLCOUNT
	ADDQ.W	#1,FlDbg+8		; (erases)
	ENDC
	MOVEQ	#8-1,D4
FlashEb:
	MOVE.W	#($2000/4)-1,D3
FlashEf:
	MOVE.L	#$FFFFFFFF,(A0)+
	DBF	D3,FlashEf
	LEA	$80(A0),A0
	DBF	D4,FlashEb
	BRA.L	SccEra			; (6.3) (the copy of the SCC's bank)
FlashRs:
	SF	FlState
FlashX:
	MOVEM.L	FlSave,D3-D4/A0
	CMP.W	#16,FlPage		; (6.3) a command is no store: the
	BEQ.L	SccStr			; ROM's byte back in the SCC's page.
	Otra2

FlSave:	DS.L	3
FlPage:	DS.W	1
FlSect:	DS.B	16			; changed 64 KB sectors (a bit each; 5.4: 8 MB)
FlDirty:	DC.B	0		; changed since the last save
	EVEN
FlDbg:	DS.W	6			; PERF: 7FFF writes, last, commands, programs, erases, mapper
FlashOn:	DC.B	0		; flash writes enabled (7FFFh bit 4)
FlState:	DC.B	0		; command state (0 idle .. 6)
	CNOP	0,4

; -------------------------------------<=
; -------------------------------------<=

; KonamiSCC ("SCC 1"): bank registers at &H5000-&H57FF, &H7000-&H77FF,
; &H9000-&H97FF and &HB000-&HB7FF only, as on the cartridge (openMSX
; RomKonamiSCC). Any write in the page used to switch it: Monster Hunter
; crashed at boot.
SCC14:
	MOVE.L	A4,D1
	SUB.L	PagWrite+8(A3),D1
	TST.B	FlashOn			; (4.0) Flash writes enabled: commands.
	BNE	FlashW4
	AND.W	#$1800,D1
	CMP.W	#$1000,D1
	BEQ	Pag0S1
	Otra2

SCC16:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1
	CMP.W	#$7FFF,D1		; (4.0) Flash cartridges: mode register.
	BEQ	FlashReg
	TST.B	FlashOn			; (4.0) Flash writes enabled: commands.
	BNE	FlashW6
	AND.W	#$1800,D1
	CMP.W	#$1000,D1
	BEQ	Pag1S1
	Otra2

SCC18:
	MOVE.L	A4,D1
	SUB.L	PagWrite+16(A3),D1
	TST.B	FlashOn			; (4.0) Flash writes enabled: commands.
	BNE	FlashW8
	AND.W	#$1800,D1
	CMP.W	#$1000,D1
	BEQ.L	Pag2SC			; (6.3) bank 3Fh: the SCC reads back
	BCS.L	SccStr			; (6.3) (a store in ROM)
	Otra2

SCC1A:
	MOVE.L	A4,D1
	SUB.L	PagWrite+20(A3),D1
	TST.B	FlashOn			; (4.0) Flash writes enabled: commands.
	BNE	FlashWA
	AND.W	#$1800,D1
	CMP.W	#$1000,D1
	BEQ	Pag3S1
	Otra2

SCC24:
	MOVE.L	A4,D1
	SUB.L	PagWrite+8(A3),D1

	SUB.W	#$5000,D1
	BEQ.S	Pag0S1
	Otra2

KON24:
	MOVE.L	A4,D1
	SUB.L	PagWrite+8(A3),D1

	SUB.W	#$4000,D1
	BEQ.S	Pag0S1
	Otra2


Pag0S1:
	SUB.W	(A7),A5

	BankNum	MaskROM,NumROM

	MULU	#$2080,D1
	ADD.L	MapROMBase1(A3),D1
	SUB.L	#$4000,D1
Pag0J:					; (4.4) (Asc16S: the SRAM page)

	MOVE.L	D1,PagRead+8(A3)
	MOVE.L	D1,SLOTS+(32*1)+8(A3)

	MOVE.W	D1,Resta1+0(A3)
	MOVE.W	D1,SLOTSR+(8*1)+2(A3)

	ADD.L	#$4001,D1
	MOVE.L	D1,Resta1+0+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta1+0+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

SCC26:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1

	SUB.W	#$7000,D1
	BEQ.S	Pag1S1
	Otra2

KON26:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1

	SUB.W	#$6000,D1
	NOP			; was: BEQ.S	Pag1S1 (zero-length short branch)



Pag1S1:
	SUB.W	(A7),A5

	BankNum	MaskROM,NumROM

	MULU	#$2080,D1
	ADD.L	MapROMBase1(A3),D1
	SUB.L	#$6000,D1
Pag1J:					; (4.4) (Asc16S: the SRAM page)

	MOVE.L	D1,PagRead+12(A3)
	MOVE.L	D1,SubSLOTS+(32*1)+8(A3)

	MOVE.W	D1,Resta1+8(A3)
	MOVE.W	D1,SubSLOTSR+(8*1)+2(A3)

	ADD.L	#$6001,D1
	MOVE.L	D1,Resta1+8+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta1+8+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

SCC28:
	MOVE.L	A4,D1
	SUB.L	PagWrite+16(A3),D1

	SUB.W	#$9000,D1
	BEQ.L	Pag2SC			; (6.3) as SCC18
	BRA.L	SccStr

KON28:
	MOVE.L	A4,D1
	SUB.L	PagWrite+16(A3),D1

	SUB.W	#$8000,D1
	NOP			; was: BEQ.S	Pag2S1 (zero-length short branch)



Pag2S1:
	SUB.W	(A7),A5

	BankNum	MaskROM,NumROM

	MULU	#$2080,D1
	ADD.L	MapROMBase1(A3),D1
	SUB.L	#$8000,D1
Pag2J:					; (4.4) (Asc16S: the SRAM page)

	MOVE.L	D1,PagRead+16(A3)
	MOVE.L	D1,SLOTS+(32*1)+16(A3)

	MOVE.W	D1,Resta2+0(A3)
	MOVE.W	D1,SLOTSR+(8*1)+4(A3)

	ADD.L	#$8001,D1
	MOVE.L	D1,Resta2+0+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta2+0+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

SCC2A:
	MOVE.L	A4,D1
	SUB.L	PagWrite+20(A3),D1

	SUB.W	#$B000,D1
	BEQ.S	Pag3S1
	Otra2

KON2A:
	MOVE.L	A4,D1
	SUB.L	PagWrite+20(A3),D1

	SUB.W	#$A000,D1
	NOP			; was: BEQ.S	Pag3S1 (zero-length short branch)



Pag3S1:
	SUB.W	(A7),A5

	BankNum	MaskROM,NumROM

	MULU	#$2080,D1
	ADD.L	MapROMBase1(A3),D1
	SUB.L	#$A000,D1
Pag3J:					; (4.4) (Asc16S: the SRAM page)

	MOVE.L	D1,PagRead+20(A3)
	MOVE.L	D1,SubSLOTS+(32*1)+16(A3)

	MOVE.W	D1,Resta2+8(A3)
	MOVE.W	D1,SubSLOTSR+(8*1)+4(A3)

	ADD.L	#$A001,D1
	MOVE.L	D1,Resta2+8+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta2+8+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

; -------------------------------------<=
; -------------------------------------<=

Asc16:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1

	SUB.W	#$6800,D1
	BCS	Pag0S1

	SUB.W	#$800,D1
	BCS	Pag1S1

	SUB.W	#$800,D1
	BCS	Pag2S1

	BRA.W	Pag3S1

; (6.2) Cartridge SRAM (4.4): AmiMSX_Sram_v6.asm.
	CNOP	0,8

; -------------------------------------<=
; -------------------------------------<=


	CNOP	0,8
Mapper0b:			; Standard
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper1b:			; Konami 1
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	KON18b
	DC.L	KON18b
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper2b:			; Konami 2
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	Kon24b
	DC.L	Kon26b
	DC.L	Kon28b
	DC.L	Kon2Ab
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper3b:			; ASCII 1
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	Asc16b
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper4b:			; ASCII 2
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	Asc26b
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper5b:			; SCC 1
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	SCC14b
	DC.L	SCC16b
	DC.L	SCC18b
	DC.L	SCC1Ab
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper6b:			; SCC 2
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	SCC24b
	DC.L	SCC26b
	DC.L	SCC28b
	DC.L	SCC2Ab
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper7b:			; R-Type (4.5)
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	RTyp2
	DC.L	RTyp2
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr
	DC.L	OtraInstr

Mapper8b:			; (5.2) ASCII16-X (AmiMSX_Asx_v5.asm)
	DC.L	OtraInstr
	DC.L	AsxW1b
	DC.L	OtraInstr
	DC.L	AsxW3b
	DC.L	OtraInstr
	DC.L	AsxW5b
	DC.L	OtraInstr
	DC.L	AsxW7b

Mapper9b:			; (5.4) NEO-16 (AmiMSX_Neo_v5.asm)
	DC.L	NeoW0b
	DC.L	NeoW1b
	DC.L	NeoW2b
	DC.L	NeoW3b
	DC.L	NeoW4b
	DC.L	NeoW5b
	DC.L	NeoW6b
	DC.L	NeoW7b

;	--=--=--=--=--=--

Asc26b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1

	AND.W	#$1000,D1		; �P�gina 0 o 1?
	BNE	KON18b

	SUB.W	(A7),A5

	BankNum	MaskROM4,NumROM4

	MULU	#$4100,D1
	ADD.L	MapROMBase2(A3),D1
	SUB.L	#$4000,D1

	MOVE.L	D1,PagRead+8+0(A3)
	MOVE.L	D1,SLOTS+(32*2)+8(A3)

	MOVE.W	D1,Resta1+0(A3)
	MOVE.W	D1,SLOTSR+(8*2)+2(A3)

	ADD.L	#$0080,D1

	MOVE.L	D1,PagRead+8+4(A3)
	MOVE.L	D1,SubSLOTS+(32*2)+8(A3)

	MOVE.W	D1,Resta1+8(A3)
	MOVE.W	D1,SubSLOTSR+(8*2)+2(A3)

	ADD.L	#$4001-$80,D1
	MOVE.L	D1,Resta1+0+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta1+0+Desbor+4(A3)

	ADDQ.L	#$0001,D1
	MOVE.L	D1,Resta1+8+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta1+8+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

KON18b:
	SUB.W	(A7),A5

	BankNum	MaskROM4,NumROM4
KON18bN:				; (4.5) (RTyp2: the bank in D1)

	MULU	#$4100,D1
	ADD.L	MapROMBase2(A3),D1
	SUB.L	#$8000,D1

	MOVE.L	D1,PagRead+16+0(A3)
	MOVE.L	D1,SLOTS+(32*2)+16(A3)

	MOVE.W	D1,Resta2+0(A3)
	MOVE.W	D1,SLOTSR+(8*2)+4(A3)

	ADD.L	#$0080,D1

	MOVE.L	D1,PagRead+16+4(A3)
	MOVE.L	D1,SubSLOTS+(32*2)+16(A3)

	MOVE.W	D1,Resta2+8(A3)
	MOVE.W	D1,SubSLOTSR+(8*2)+4(A3)

	ADD.L	#$8001-$80,D1
	MOVE.L	D1,Resta2+0+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta2+0+Desbor+4(A3)

	ADDQ.L	#$0001,D1
	MOVE.L	D1,Resta2+8+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta2+8+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5

	Otra2

; (4.5) R-Type mapper (openMSX RomRType, checked in openMSX 21: any write in
; 4000h-7FFFh, Mapper7 entries 2-3): the written value selects the 16 KB bank
; at 8000h-BFFFh: value AND 17h if bit 4 is set, else value AND 0Fh.
; 4000h-7FFFh stays on bank 17h (set at power on, Slt2EsPowerOn).
RTyp2:
	SUB.W	(A7),A5
	MOVEQ	#0,D1
	MOVE.B	(A4),D1
	BTST	#4,D1
	BEQ.S	RTyp2L
	AND.B	#$17,D1
	BRA.S	RTyp2C
RTyp2L:	AND.B	#$0F,D1
RTyp2C:	CMP.W	NumROM4,D1		; (a smaller ROM: masked as BankNum)
	BCS.S	RTyp2M
	AND.W	MaskROM4(A3),D1
RTyp2M:	BTST	#4,DA8(A3)		; Page 2 on this slot? Any write in
	BNE.S	RTyp2O		; page 1 selects the bank, so the BIOS can
	BTST	#5,DA8(A3)		; do it while page 2 shows its own ROM
	BNE	KON18bN		; (MSX2+ slot 0): then only the tables.
RTyp2O:	MULU	#$4100,D1
	ADD.L	MapROMBase2(A3),D1
	SUB.L	#$8000,D1
	MOVE.L	D1,SLOTS+(32*2)+16(A3)
	MOVE.W	D1,SLOTSR+(8*2)+4(A3)
	ADD.L	#$0080,D1
	MOVE.L	D1,SubSLOTS+(32*2)+16(A3)
	MOVE.W	D1,SubSLOTSR+(8*2)+4(A3)
	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

; -------------------------------------<=
; -------------------------------------<=

; KonamiSCC ("SCC 1"): bank registers at &H5000-&H57FF, &H7000-&H77FF,
; &H9000-&H97FF and &HB000-&HB7FF only, as on the cartridge (openMSX
; RomKonamiSCC). Any write in the page used to switch it: Monster Hunter
; crashed at boot.
SCC14b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+8(A3),D1
	AND.W	#$1800,D1
	CMP.W	#$1000,D1
	BEQ	Pag0S1b
	Otra2

SCC16b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1
	AND.W	#$1800,D1
	CMP.W	#$1000,D1
	BEQ	Pag1S1b
	Otra2

SCC18b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+16(A3),D1
	AND.W	#$1800,D1
	CMP.W	#$1000,D1
	BEQ.L	Pag2SCb			; (6.3) as SCC18
	BCS.L	SccStr
	Otra2

SCC1Ab:
	MOVE.L	A4,D1
	SUB.L	PagWrite+20(A3),D1
	AND.W	#$1800,D1
	CMP.W	#$1000,D1
	BEQ	Pag3S1b
	Otra2

SCC24b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+8(A3),D1

	SUB.W	#$5000,D1
	BEQ.S	Pag0S1b
	Otra2

KON24b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+8(A3),D1

	SUB.W	#$4000,D1
	BEQ.S	Pag0S1b
	Otra2



Pag0S1b:
	SUB.W	(A7),A5

	BankNum	MaskROM3,NumROM3

	MULU	#$2080,D1
	ADD.L	MapROMBase2(A3),D1
	SUB.L	#$4000,D1

	MOVE.L	D1,PagRead+8(A3)
	MOVE.L	D1,SLOTS+(32*2)+8(A3)

	MOVE.W	D1,Resta1+0(A3)
	MOVE.W	D1,SLOTSR+(8*2)+2(A3)

	ADD.L	#$4001,D1
	MOVE.L	D1,Resta1+0+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta1+0+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

SCC26b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1

	SUB.W	#$7000,D1
	BEQ.S	Pag1S1b
	Otra2

KON26b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1

	SUB.W	#$6000,D1
	NOP			; was: BEQ.S	Pag1S1b (zero-length short branch)



Pag1S1b:
	SUB.W	(A7),A5

	BankNum	MaskROM3,NumROM3

	MULU	#$2080,D1
	ADD.L	MapROMBase2(A3),D1
	SUB.L	#$6000,D1

	MOVE.L	D1,PagRead+12(A3)
	MOVE.L	D1,SubSLOTS+(32*2)+8(A3)

	MOVE.W	D1,Resta1+8(A3)
	MOVE.W	D1,SubSLOTSR+(8*2)+2(A3)

	ADD.L	#$6001,D1
	MOVE.L	D1,Resta1+8+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta1+8+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

SCC28b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+16(A3),D1

	SUB.W	#$9000,D1
	BEQ.L	Pag2SCb
	BRA.L	SccStr

KON28b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+16(A3),D1

	SUB.W	#$8000,D1
	NOP			; was: BCS.S	Pag2S1b (zero-length short branch)



Pag2S1b:
	SUB.W	(A7),A5

	BankNum	MaskROM3,NumROM3

	MULU	#$2080,D1
	ADD.L	MapROMBase2(A3),D1
	SUB.L	#$8000,D1
Pag2Jb:					; (6.3) (Pag2SCb: the SCC)

	MOVE.L	D1,PagRead+16(A3)
	MOVE.L	D1,SLOTS+(32*2)+16(A3)

	MOVE.W	D1,Resta2+0(A3)
	MOVE.W	D1,SLOTSR+(8*2)+4(A3)

	ADD.L	#$8001,D1
	MOVE.L	D1,Resta2+0+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta2+0+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

SCC2Ab:
	MOVE.L	A4,D1
	SUB.L	PagWrite+20(A3),D1

	SUB.W	#$B000,D1
	BEQ.S	Pag3S1b
	Otra2

KON2Ab:
	MOVE.L	A4,D1
	SUB.L	PagWrite+20(A3),D1

	SUB.W	#$A000,D1
	NOP			; was: BEQ.S	Pag3S1b (zero-length short branch)



Pag3S1b:
	SUB.W	(A7),A5

	BankNum	MaskROM3,NumROM3

	MULU	#$2080,D1
	ADD.L	MapROMBase2(A3),D1
	SUB.L	#$A000,D1

	MOVE.L	D1,PagRead+20(A3)
	MOVE.L	D1,SubSLOTS+(32*2)+16(A3)

	MOVE.W	D1,Resta2+8(A3)
	MOVE.W	D1,SubSLOTSR+(8*2)+4(A3)

	ADD.L	#$A001,D1
	MOVE.L	D1,Resta2+8+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,Resta2+8+Desbor+4(A3)

	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

; -------------------------------------<=
; -------------------------------------<=

Asc16b:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1

	SUB.W	#$6800,D1
	BCS	Pag0S1b

	SUB.W	#$800,D1
	BCS	Pag1S1b

	SUB.W	#$800,D1
	BCS	Pag2S1b

	BRA.W	Pag3S1b

; -------------------------------------<=
; -------------------------------------<=




; -------------------------------------<=
; -------------------------------------<=

; -------------------------------------<=
; -------------------------------------<=

	CNOP	0,8
	DS.L	20

	CNOP	0,8
MEMORYMAPPER:
	DC.L	RAM00,RAM00
	DC.L	RAM01,RAM01
	DC.L	RAM02,RAM02
	DC.L	RAM03,RAM03

	DC.L	RAM10,RAM10
	DC.L	RAM11,RAM11
	DC.L	RAM12,RAM12
	DC.L	RAM13,RAM13

	REPT	256-8
	DC.L	NOMEM,NORAM
	ENDR

; ------------------------------------------------------------------

	CNOP	0,8
INSCB:
	DC.L	RLCB0,RLCC,RLCD,RLCE,RLCH,RLCL,RLCHL,RLCA	; 00
	DC.L	RRCB,RRCC,RRCD,RRCE,RRCH,RRCL,RRCHL,RRCA	; 08
	DC.L	RLB,RLC,RLD,RLE,RLH,RLL,RLHL,RLA		; 10
	DC.L	RRB,RRC,RRD,RRE,RRH,RRL,RRHL,RRA		; 18
	DC.L	SLAB,SLAC,SLAD,SLAE,SLAH,SLAL,SLAHL,SLAA	; 20
	DC.L	SRAB,SRAC,SRAD,SRAE,SRAH,SRAL,SRAHL,SRAA	; 28
	DC.L	SRRB,SRRC,SRRD,SRRE,SRRH,SRRL,SRRHL,SRRA	; 30
	DC.L	SRLB,SRLC,SRLD,SRLE,SRLH,SRLL,SRLHL,SRLA	; 38
	DC.L	BIT0B,BIT0C,BIT0D,BIT0E,BIT0H,BIT0L,BIT0HL,BIT0A; 40
	DC.L	BIT1B,BIT1C,BIT1D,BIT1E,BIT1H,BIT1L,BIT1HL,BIT1A; 48
	DC.L	BIT2B,BIT2C,BIT2D,BIT2E,BIT2H,BIT2L,BIT2HL,BIT2A; 50
	DC.L	BIT3B,BIT3C,BIT3D,BIT3E,BIT3H,BIT3L,BIT3HL,BIT3A; 58
	DC.L	BIT4B,BIT4C,BIT4D,BIT4E,BIT4H,BIT4L,BIT4HL,BIT4A; 60
	DC.L	BIT5B,BIT5C,BIT5D,BIT5E,BIT5H,BIT5L,BIT5HL,BIT5A; 68
	DC.L	BIT6B,BIT6C,BIT6D,BIT6E,BIT6H,BIT6L,BIT6HL,BIT6A; 70
	DC.L	BIT7B,BIT7C,BIT7D,BIT7E,BIT7H,BIT7L,BIT7HL,BIT7A; 78
	DC.L	RES0B,RES0C,RES0D,RES0E,RES0H,RES0L,RES0HL,RES0A; 80
	DC.L	RES1B,RES1C,RES1D,RES1E,RES1H,RES1L,RES1HL,RES1A; 88
	DC.L	RES2B,RES2C,RES2D,RES2E,RES2H,RES2L,RES2HL,RES2A; 90
	DC.L	RES3B,RES3C,RES3D,RES3E,RES3H,RES3L,RES3HL,RES3A; 98
	DC.L	RES4B,RES4C,RES4D,RES4E,RES4H,RES4L,RES4HL,RES4A; A0
	DC.L	RES5B,RES5C,RES5D,RES5E,RES5H,RES5L,RES5HL,RES5A; A8
	DC.L	RES6B,RES6C,RES6D,RES6E,RES6H,RES6L,RES6HL,RES6A; B0
	DC.L	RES7B,RES7C,RES7D,RES7E,RES7H,RES7L,RES7HL,RES7A; B8
	DC.L	SET0B,SET0C,SET0D,SET0E,SET0H,SET0L,SET0HL,SET0A; C0
	DC.L	SET1B,SET1C,SET1D,SET1E,SET1H,SET1L,SET1HL,SET1A; C8
	DC.L	SET2B,SET2C,SET2D,SET2E,SET2H,SET2L,SET2HL,SET2A; D0
	DC.L	SET3B,SET3C,SET3D,SET3E,SET3H,SET3L,SET3HL,SET3A; D8
	DC.L	SET4B,SET4C,SET4D,SET4E,SET4H,SET4L,SET4HL,SET4A; E0
	DC.L	SET5B,SET5C,SET5D,SET5E,SET5H,SET5L,SET5HL,SET5A; E8
	DC.L	SET6B,SET6C,SET6D,SET6E,SET6H,SET6L,SET6HL,SET6A; F0
	DC.L	SET7B,SET7C,SET7D,SET7E,SET7H,SET7L,SET7HL,SET7A; F8

INSCBIX:
	DC.L	CBX0,NADA,NADA,NADA,NADA,NADA,RLCIX,NADA	; 00
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RRCIX,NADA	; 08
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RLIX,NADA		; 10
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RRIX,NADA		; 18
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SLAIX,NADA	; 20
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SRAIX,NADA	; 28
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SRRIX,NADA	; 30
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SRLIX,NADA	; 38
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT0IX,NADA	; 40
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT1IX,NADA	; 48
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT2IX,NADA	; 50
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT3IX,NADA	; 58
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT4IX,NADA	; 60
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT5IX,NADA	; 68
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT6IX,NADA	; 70
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT7IX,NADA	; 78
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES0IX,NADA	; 80
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES1IX,NADA	; 88
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES2IX,NADA	; 90
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES3IX,NADA	; 98
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES4IX,NADA	; A0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES5IX,NADA	; A8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES6IX,NADA	; B0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES7IX,NADA	; B8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET0IX,NADA	; C0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET1IX,NADA	; C8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET2IX,NADA	; D0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET3IX,NADA	; D8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET4IX,NADA	; E0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET5IX,NADA	; E8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET6IX,NADA	; F0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET7IX,NADA	; F8

INSCBIY:
	DC.L	CBY0,NADA,NADA,NADA,NADA,NADA,RLCIY,NADA	; 00
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RRCIY,NADA	; 08
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RLIY,NADA		; 10
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RRIY,NADA		; 18
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SLAIY,NADA	; 20
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SRAIY,NADA	; 28
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SRRIY,NADA	; 30
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SRLIY,NADA	; 38
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT0IY,NADA	; 40
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT1IY,NADA	; 48
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT2IY,NADA	; 50
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT3IY,NADA	; 58
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT4IY,NADA	; 60
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT5IY,NADA	; 68
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT6IY,NADA	; 70
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,BIT7IY,NADA	; 78
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES0IY,NADA	; 80
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES1IY,NADA	; 88
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES2IY,NADA	; 90
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES3IY,NADA	; 98
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES4IY,NADA	; A0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES5IY,NADA	; A8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES6IY,NADA	; B0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,RES7IY,NADA	; B8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET0IY,NADA	; C0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET1IY,NADA	; C8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET2IY,NADA	; D0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET3IY,NADA	; D8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET4IY,NADA	; E0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET5IY,NADA	; E8
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET6IY,NADA	; F0
	DC.L	NADA,NADA,NADA,NADA,NADA,NADA,SET7IY,NADA	; F8

INSDD:
	DC.L	DD00,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; 00
	DC.L	NOCO,ADDIXBC,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO	; 08
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; 10
	DC.L	NOCO,ADDIXDE,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO	; 18
	DC.L	NOCO,LDIXN,LDMIX,INCIX,INCHX,DECHX,LDHXN,NOCO	; 20
	DC.L	NOCO,ADDIXIX,LDIXM,DECIX,INCLX,DECLX,LDLXN,NOCO	; 28
	DC.L	NOCO,NOCO,NOCO,NOCO,INCIXM,DECIXM,LDIXMN,NOCO	; 30
	DC.L	NOCO,ADDIXSP,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO	; 38
	DC.L	NOCO,NOCO,NOCO,NOCO,LDBHX,LDBLX,LDBIX,NOCO	; 40
	DC.L	NOCO,NOCO,NOCO,NOCO,LDCHX,LDCLX,LDCIX,NOCO	; 48
	DC.L	NOCO,NOCO,NOCO,NOCO,LDDHX,LDDLX,LDDIX,NOCO	; 50
	DC.L	NOCO,NOCO,NOCO,NOCO,LDEHX,LDELX,LDEIX,NOCO	; 58
	DC.L	LDHXB,LDHXC,LDHXD,LDHXE,LDHXH,LDHXL,LDHIX,LDHXA	; 60
	DC.L	LDLXB,LDLXC,LDLXD,LDLXE,LDLXH,LDLXL,LDLIX,LDLXA	; 68
	DC.L	LDIXB,LDIXC,LDIXD,LDIXE,LDIXH,LDIXL,NOCO,LDIXA	; 70
	DC.L	NOCO,NOCO,NOCO,NOCO,LDAHX,LDALX,LDAIX,NOCO	; 78
	DC.L	NOCO,NOCO,NOCO,NOCO,ADDAHX,ADDALX,ADDAIX,NOCO	; 80
	DC.L	NOCO,NOCO,NOCO,NOCO,ADCAHX,ADCALX,ADCAIX,NOCO	; 88
	DC.L	NOCO,NOCO,NOCO,NOCO,SUBHX,SUBLX,SUBIX,NOCO	; 90
	DC.L	NOCO,NOCO,NOCO,NOCO,SBCHX,SBCLX,SBCIX,NOCO	; 98
	DC.L	NOCO,NOCO,NOCO,NOCO,ANDHX,ANDLX,ANDIX,NOCO	; A0
	DC.L	NOCO,NOCO,NOCO,NOCO,XORHX,XORLX,XORIX,NOCO	; A8
	DC.L	NOCO,NOCO,NOCO,NOCO,ORHX,ORLX,ORIX,NOCO		; B0
	DC.L	NOCO,NOCO,NOCO,NOCO,CPHX,CPLX,CPIX,NOCO		; B8
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; C0
	DC.L	NOCO,NOCO,NOCO,RINSCBIX,NOCO,NOCO,NOCO,NOCO	; C8
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; D0
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; D8
	DC.L	NOCO,POPIX,NOCO,EXSPMIX,NOCO,PUSHIX,NOCO,NOCO	; E0
	DC.L	NOCO,JPIX,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; E8
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; F0
	DC.L	NOCO,LDSPIX,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO	; F8

INSFD:
	DC.L	FD00,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; 00
	DC.L	NOCO,ADDIYBC,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO	; 08
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; 10
	DC.L	NOCO,ADDIYDE,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO	; 18
	DC.L	NOCO,LDIYN,LDMIY,INCIY,INCHY,DECHY,LDHYN,NOCO	; 20
	DC.L	NOCO,ADDIYIY,LDIYM,DECIY,INCLY,DECLY,LDLYN,NOCO	; 28
	DC.L	NOCO,NOCO,NOCO,NOCO,INCIYM,DECIYM,LDIYMN,NOCO	; 30
	DC.L	NOCO,ADDIYSP,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO	; 38
	DC.L	NOCO,NOCO,NOCO,NOCO,LDBHY,LDBLY,LDBIY,NOCO	; 40
	DC.L	NOCO,NOCO,NOCO,NOCO,LDCHY,LDCLY,LDCIY,NOCO	; 48
	DC.L	NOCO,NOCO,NOCO,NOCO,LDDHY,LDDLY,LDDIY,NOCO	; 50
	DC.L	NOCO,NOCO,NOCO,NOCO,LDEHY,LDELY,LDEIY,NOCO	; 58
	DC.L	LDHYB,LDHYC,LDHYD,LDHYE,LDHYH,LDHYL,LDHIY,LDHYA	; 60
	DC.L	LDLYB,LDLYC,LDLYD,LDLYE,LDLYH,LDLYL,LDLIY,LDLYA	; 68
	DC.L	LDIYB,LDIYC,LDIYD,LDIYE,LDIYH,LDIYL,NOCO,LDIYA	; 70
	DC.L	NOCO,NOCO,NOCO,NOCO,LDAHY,LDALY,LDAIY,NOCO	; 78
	DC.L	NOCO,NOCO,NOCO,NOCO,ADDAHY,ADDALY,ADDAIY,NOCO	; 80
	DC.L	NOCO,NOCO,NOCO,NOCO,ADCAHY,ADCALY,ADCAIY,NOCO	; 88
	DC.L	NOCO,NOCO,NOCO,NOCO,SUBHY,SUBLY,SUBIY,NOCO	; 90
	DC.L	NOCO,NOCO,NOCO,NOCO,SBCHY,SBCLY,SBCIY,NOCO	; 98
	DC.L	NOCO,NOCO,NOCO,NOCO,ANDHY,ANDLY,ANDIY,NOCO	; A0
	DC.L	NOCO,NOCO,NOCO,NOCO,XORHY,XORLY,XORIY,NOCO	; A8
	DC.L	NOCO,NOCO,NOCO,NOCO,ORHY,ORLY,ORIY,NOCO		; B0
	DC.L	NOCO,NOCO,NOCO,NOCO,CPHY,CPLY,CPIY,NOCO		; B8
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; C0
	DC.L	NOCO,NOCO,NOCO,RINSCBIY,NOCO,NOCO,NOCO,NOCO	; C8
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; D0
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; D8
	DC.L	NOCO,POPIY,NOCO,EXSPMIY,NOCO,PUSHIY,NOCO,NOCO	; E0
	DC.L	NOCO,JPIY,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; E8
	DC.L	NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO		; F0
	DC.L	NOCO,LDSPIY,NOCO,NOCO,NOCO,NOCO,NOCO,NOCO	; F8

INSED:
	DC.L	ED00,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 00
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 08
	DC.L	ED10,ED11,ED12,ED13,ED14,ED15,ED16,EDNOP		; 10 (ED17 Usado!)
	DC.L	ED18,ED19,ED1A,ED1B,EDNOP,EDNOP,EDNOP,EDNOP		; 18
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 20
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 28
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 30
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 38
	DC.L	INBC,OUTCB,SBCHLBC,LDMBC,NEG,RETN,IM0,LDIA	; 40
	DC.L	IINCC,OUTCC,ADCHLBC,LDBCM,NEG,RETI,IM0,LDRA	; 48
	DC.L	INDC,OUTCD,SBCHLDE,LDMDE,NEG,RETN,IM1,LDAI	; 50
	DC.L	INEC,OUTCE,ADCHLDE,LDDEM,NEG,RETN,IM2,LDAR	; 58
	DC.L	INHC,OUTCH,SBCHLHL,LDMHL2,NEG,RETN,IM0,IRRD	; 60
	DC.L	INLC,OUTCL,ADCHLHL,LDHLM2,NEG,RETN,IM0,IRLD	; 68
	DC.L	IINFC,OUTC0,SBCHLSP,LDMSP,NEG,RETN,IM1,EDNOP	; 70
	DC.L	INAC,OUTCA,ADCHLSP,LDSPM,NEG,RETN,IM2,EDNOP	; 78
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 80
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 88
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 90
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; 98
	DC.L	LDI,CPI,INI,OUTI,EDNOP,EDNOP,EDNOP,EDNOP		; A0
	DC.L	LDD,ICPD,IND,OUTD,EDNOP,EDNOP,EDNOP,EDNOP		; A8
	DC.L	LDIR,CPIR,INIR,OTIR,EDNOP,EDNOP,EDNOP,EDNOP		; B0
	DC.L	LDDR,CPDR,INDR,OTDR,EDNOP,EDNOP,EDNOP,EDNOP		; B8
			; (turbo R) R8SetCpu puts MULUB/MULUW in this table in R800 mode.
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP	; C0
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP	; C8
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP	; D0
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP	; D8
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; E0
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; E8
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP	; F0
	DC.L	EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP,EDNOP		; F8

********************************************************************

; ------------------------------------------------------------------	
	CNOP	0,4
OUTXX:	RTS
	CNOP	0,4
OUT00:
	CMP.L	Desbor+4+4(A7),A5
	BGT.S	OUT0C
OUT00Rut:
	RTS
	CNOP	0,4
OUT0C:	MOVE.B	D1,D2
	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	4(A7),D1
	CogePag	D1,A5
	MOVE.L	(A7),A4				; Dir para el RTS
	LEA	Restas-4(A3,D1.W*8),A7
	MOVE.L	A4,(A7)				; Dir para el RTS
	MOVE.B	D2,D1
	MOVE.B	(A5)+,D2
	TST.B	D1
	JMP	([OUTS-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
; ------------------------------------------------------------------	
	CNOP	0,4
IN00:
	CMP.L	Desbor+4+4(A7),A5
	BGT.S	IN0C
IN00Rut:
	RTS
	CNOP	0,4
IN0C:	SUBQ.W	#1,A5
	MOVE.W	A5,D1
	SUB.W	4(A7),D1
	CogePag	D1,A5
	MOVE.L	(A7),A4				; Dir para el RTS
	LEA	Restas-4(A3,D1.W*8),A7
	MOVE.L	A4,(A7)				; Dir para el RTS
	MOVE.B	(A5)+,D2
	JMP	([Ins-$400.W,PC,D2.W*4])	; Salta a puntero de emulaci�n.
	CNOP	0,4
; ------------------------------------------------------------------	

; -------------------------------------------------------------------
; *******************************************************************
; -------------------------------------------------------------------

	CNOP	0,8
INS:
	DC.L	IN00,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 00
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 08
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 10
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 18
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 20
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 28
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 30
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 38
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 40
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 48
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 50
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 58
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 60
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 68
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 70
	DC.L	InXX,InXX,InXX,InXX,IN7C,IN7D,InXX,InXX		; 78
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 80
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 88
	DC.L	IN90,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; 90
	IFD	TURBOR
	DC.L	R8VI98,R8VI99,R8VI9A,R8VI9B,InXX,InXX,InXX,InXX	; 98 (R8VIO)
	ELSE
	DC.L	IN98,IN99,InXX,InXX,InXX,InXX,InXX,InXX		; 98
	ENDC
	IFD	TURBOR
	DC.L	INA0,INA1,INA2,InXX,INA4,INA5,InXX,T8INA7		; A0
	ELSE
	DC.L	INA0,INA1,INA2,InXX,InXX,InXX,InXX,InXX		; A0
	ENDC
	DC.L	INA8,INA9,INAA,InXX,InXX,InXX,InXX,InXX		; A8
	DC.L	InXX,InXX,InXX,InXX,INB4,INB5,InXX,InXX		; B0
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; B8
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; C0
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; C8
	DC.L	IND0,IND0,IND0,IND0,IND0,InXX,InXX,InXX		; D0
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; D8
	IFD	TURBOR
	DC.L	InXX,InXX,InXX,InXX,INE4,INE5,INE6,INE7		; E0
	ELSE
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; E0
	ENDC
	IFD	TURBOR
	DC.L	InXX,T8INE9,InXX,InXX,InXX,InXX,InXX,InXX		; E8
	ELSE
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; E8
	ENDC
	IFD	TURBOR
	DC.L	InXX,InXX,InXX,InXX,T8INF4,InXX,InXX,InXX		; F0
	ELSE
	DC.L	InXX,InXX,InXX,InXX,InXX,InXX,InXX,InXX		; F0
	ENDC
	DC.L	InXX,InXX,InXX,InXX,INFC,INFD,INFE,INFF		; F8

	CNOP	0,8
OUTS:
	DC.L	OUT00,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 00
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 08
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 10
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 18
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 20
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 28
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 30
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 38
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 40
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 48
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 50
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 58
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 60
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 68
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 70
	DC.L	OutXX,OutXX,OutXX,OutXX,OUT7C,OUT7D,OutXX,OutXX	  ; 78
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 80
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 88
	DC.L	OUT90,OUT91,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; 90
	IFD	TURBOR
	DC.L	R8VO98,R8VO99,R8VO9A,R8VO9B,OutXX,OutXX,OutXX,OutXX ; 98 (R8VIO)
	ELSE
	DC.L	OUT98,OUT99a,OUT9Aa,OUT9B,OutXX,OutXX,OutXX,OutXX ; 98
	ENDC
	IFD	TURBOR
	DC.L	OUTA0,OUTA1,OutXX,OutXX,OUTA4,OUTA5,OutXX,OutXX	  ; A0
	ELSE
	DC.L	OUTA0,OUTA1,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; A0
	ENDC
	DC.L	OUTA8,OutXX,OUTAA,OUTAB,OutXX,OutXX,OutXX,OutXX	  ; A8
	DC.L	OutXX,OutXX,OutXX,OutXX,OUTB4,OUTB5,OutXX,OutXX	  ; B0
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; B8
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; C0
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; C8
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; D0
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; D8
	IFD	TURBOR
	DC.L	OutXX,OutXX,OutXX,OutXX,OUTE4,OUTE5,OUTE6,OutXX	  ; E0
	ELSE
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; E0
	ENDC
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; E8
	IFD	TURBOR
	DC.L	OutXX,OutXX,OutXX,OutXX,T8OUTF4,OutXX,OutXX,OutXX	  ; F0
	ELSE
	DC.L	OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX,OutXX	  ; F0
	ENDC
	IFD	TURBOR
	DC.L	OutXX,OutXX,OutXX,OutXX,T8OUTFC,T8OUTFD,T8OUTFE,T8OUTFF	  ; F8
	ELSE
	DC.L	OutXX,OutXX,OutXX,OutXX,OUTFC,OUTFD,OUTFE,OUTFF	  ; F8
	ENDC
	IFD	TURBOR
; (turbo R) The VDP ports' switched handlers (DREGIN98, DREGOUT98/99/9A:
; screen modes, the 99h/9Ah byte pairs). INS/OUTS hold the R8VIO stubs
; for 98h-9Bh, which jump through these.
	CNOP	0,4
VioTab:	DC.L	IN98,OUT98,OUT99a,OUT9Aa
; (turbo R) VDP port timing in R800 mode (openMSX VDPIODelay, from
; measurements on a real turbo R): the S1990 holds the R800 until 62 ticks
; of 7.16 MHz (8.7 us) have passed since its last access to ports 98h-9Bh.
; The Z80 is not held. In counter units (R800 mode: a line's 456 ticks are
; 397 units, see MiraInterBuc) the gap is 54. R8VIO, on each such IN/OUT:
; the time is the instruction's start (CurLine, the cycles left); a hold
; comes off the line's cycles. When the hold runs past the line end with
; interrupts off (DI: no interrupt can come between), the access belongs
; to a later line: VioYield puts the PC back on the instruction (every
; IN/OUT that reaches these ports is 2 bytes; OUTI/OUTD move HL and B
; after the port as OTIR does) and takes the line end, and the instruction
; runs again there. With interrupts on the access stays at the
; instruction's line (an interrupt must not come between the hold and the
; access). ASO: its line interrupt handler sets R#9 LN = 0 just past line
; 192, so the display does not end (overscan) and the HUD below shows;
; without the hold the write landed at line 189 and ended it at 192.
; No stack (the Z80 core's A7); D1 (the byte), D2 (its high word: the
; 99h latch) and the flags are kept: OUT99b tests the byte's N as the
; I/O instruction's MOVE to D1 left it.
R8LINE=397
VIOGAP=54				; 62 x 397 / 456
R8VIO:	MACRO
	MOVE.W	CCR,VioCC
	TST.B	R800Mode
	BEQ.W	\@x
	MOVEM.L	D1-D2,VioSv
	MOVEQ	#0,D1
	MOVE.W	CurLine(A3),D1
	CMP.W	#255,D1			; The frame's last line runs to the
	BNE.S	\@l			; frame end.
	MOVE.L	#VPeriodNTSC*R8LINE,D1
	BTST	#1,DVDP9(A3)
	BEQ.S	\@f
	MOVE.L	#VPeriodPAL*R8LINE,D1
	BRA.S	\@f
\@l:	ADDQ.W	#1,D1
	MULU.W	#R8LINE,D1
\@f:	MOVE.W	(A3),D2			; The cycles left (an EI's forced line
	TST.B	EIForce			; end, MiraInterEI: those it put aside
	BEQ.S	\@e			; count, as HRVRB).
	ADD.W	EISave,D2
\@e:	EXT.L	D2
	SUB.L	D2,D1			; Now: units into the frame.
	MOVE.L	D1,D2
	SUB.L	VioLast,D2		; Since the last access (MiraInter0
	BMI.S	\@n			; moves it back a frame each frame).
	SUB.L	#VIOGAP,D2
	BPL.S	\@n			; The gap has passed.
	ADD.W	D2,(A3)			; Held for the rest of it...
	BPL.S	\@k
	TST.B	IFF(A3)			; ...past the line end, interrupts off:
	BEQ.W	\@y			; the access is in the next line.
\@k:	SUB.L	D2,D1			; The access at last + gap.
\@n:	MOVE.L	D1,VioLast
	MOVEM.L	VioSv,D1-D2
	BRA.S	\@x
\@y:	MOVEM.L	VioSv,D1-D2
	JMP	VioYield
\@x:	MOVE.W	VioCC,CCR		; The caller's flags (OUT99b: BMI).
	ENDM
	CNOP	0,4
R8VI98:	R8VIO
	JMP	([VioTab])
	CNOP	0,4
R8VI99:	R8VIO
	JMP	IN99
	CNOP	0,4
R8VI9A:	R8VIO				; (no VDP read port: FFh, but held)
	JMP	InXX
	CNOP	0,4
R8VI9B:	R8VIO
	JMP	InXX
	CNOP	0,4
R8VO98:	R8VIO
	JMP	([VioTab+4])
	CNOP	0,4
R8VO99:	R8VIO
	JMP	([VioTab+8])
	CNOP	0,4
R8VO9A:	R8VIO
	JMP	([VioTab+12])
	CNOP	0,4
R8VO9B:	R8VIO
	JMP	OUT9B
; The held access in a later line: drop the handler's return (the I/O
; instruction's JSR), the PC back to the instruction, its opcode fetched
; again as Otra does, and the line end (the counter is negative). As
; BLKYLD. D1's high word stays 0, D2's is the latch.
	CNOP	0,4
VioYield:
	ADDQ.L	#4,A7
	MOVE.W	A5,D1
	SUB.W	(A7),D1			; Z80 address after the instruction
	SUBQ.W	#2,D1			; back to its first byte
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	MOVE.B	(A5)+,D2
	JMP	(MiraInter-Regs.W,A3)
	CNOP	0,4
VioLast:	DC.L	0		; The last access, units into the frame.
VioSv:		DS.L	2
VioCC:		DC.W	0
	ENDC
********************************************************************



	CNOP	0,8
; Mask screen edges (PrefMask, 4.2: Off / 8 / 16 dots each side): the
; display window (AdjustBuf+2, moving with R#18) is exactly the 256 picture
; dots (WinUAE, 21 Oct 2026: Uridium 2's HUD in full as in openMSX with
; Off; 8 hid 8+3 / 8+5 and 16 hid 16+3 / 16+5 with the 4.0 "3 left, 5
; right" margins, so they are 0). MaskL/MaskR = N+EDGEL0 / N+EDGER0, set at
; each frame start (MiraInter0S). 8 covers the scroll columns Lilly's Saga
; redraws past R#18. The V9958's R#25 MSK (left 8 dots, MSX2+) is applied
; whatever the option (AcCoRutAdjust).
EDGEL0=0
EDGER0=0
Act_Adjust:
	IFD	EDGELOG
	JSR	EdgeA		; (debug) Lilly edge log
	ENDC
	IFD	TRACE
	TRVLOG	$FD,MidAdj
	TRVLOG	$FC,TSplit+1
	TRVLOG	$FB,TopR8
	ENDC
	MOVE.B	MidAdj,D2		; R#18 of the playfield (MIDSAMPLE: a split
	AND.W	#$000F,D2		; may change it below: Lilly's Saga HUD).
	BTST	#3,MidR25		; (5.8.2) R#25 YJK: the second half of
	BEQ.S	ActAdjNY		; AdjustBuf and AdjustSpr (R#18's shift
	ADD.W	#16,D2			; + 4: YJKADJ).
ActAdjNY:

	MOVE.W	(AdjustBuf,D2.W*4),AdjPW
	MOVE.B	(AdjustBuf+2,D2.W*4),D1
	ADD.B	MaskL,D1		; Mask screen edges (menu): the window
	MOVE.B	D1,AdjPS		; MaskL/MaskR narrower (0 when Off).
	MOVE.B	(AdjustBuf+2,D2.W*4),D1
	SUB.B	MaskR,D1
	MOVE.B	D1,AdjPE
	ST	AdjPend			; (6.1) With the early sprite pass (EsPass):
	TST.B	EsOn			; at its commit after the wait (E1FAcl),
	BNE.S	ActAdjDef		; with the sprites and the line list.
	BSR	AdjFlush		; Else now, before the render, as before.
ActAdjDef:

	TST.B	BandSprOn		; (4.3) A band with sprites on (BANDSHOT):
	BNE.S	ActAdjSp		; place the overlay as SPRMODE5b/6b draw it
	BTST	#1,TopR8		; (Manbow 2's START: sprites on only below
	BNE	Act_AdjCon		; its pair split). Playfield R#8 (MIDSAMPLE).
ActAdjSp:
	MOVE.L	(AdjustSpr.w,PC,D2.W*4),D1

	LEA	SPRIT0+1,A0
	LEA	SPRIT0b+1,A1
	CMP.W	#1,DirPrefs+$16		; (4.0) Sprites every frame: the overlay
	BNE.S	ActAdjAB		; alternates buffers (SPRMODE51f), so
	TST.B	SprBufB			; only the one drawn this frame takes
	BEQ.S	ActAdjA			; the new position: the one on screen
	MOVE.L	A1,A0			; keeps its own until the switch.
	BRA.S	ActAdjAB
ActAdjA:
	MOVE.L	A0,A1
ActAdjAB:

	MOVE.B	D1,8(A0)
	MOVE.B	D1,(NEXSPR*1)+8(A0)
	MOVE.B	D1,8(A1)
	MOVE.B	D1,(NEXSPR*1)+8(A1)
	SWAP	D1
	MOVE.B	D1,(A0)
	MOVE.B	D1,(NEXSPR*1)(A0)
	MOVE.B	D1,(A1)
	MOVE.B	D1,(NEXSPR*1)(A1)
	ADD.W	#$20,D1
	SWAP	D1
	MOVE.B	D1,(NEXSPR*2)+8(A0)
	MOVE.B	D1,(NEXSPR*3)+8(A0)
	MOVE.B	D1,(NEXSPR*2)+8(A1)
	MOVE.B	D1,(NEXSPR*3)+8(A1)
	SWAP	D1
	MOVE.B	D1,(NEXSPR*2)(A0)
	MOVE.B	D1,(NEXSPR*3)(A0)
	MOVE.B	D1,(NEXSPR*2)(A1)
	MOVE.B	D1,(NEXSPR*3)(A1)
	ADD.W	#$20,D1
	SWAP	D1
	MOVE.B	D1,(NEXSPR*4)+8(A0)
	MOVE.B	D1,(NEXSPR*5)+8(A0)
	MOVE.B	D1,(NEXSPR*4)+8(A1)
	MOVE.B	D1,(NEXSPR*5)+8(A1)
	SWAP	D1
	MOVE.B	D1,(NEXSPR*4)(A0)
	MOVE.B	D1,(NEXSPR*5)(A0)
	MOVE.B	D1,(NEXSPR*4)(A1)
	MOVE.B	D1,(NEXSPR*5)(A1)
	ADD.W	#$20,D1
	SWAP	D1
	MOVE.B	D1,(NEXSPR*6)+8(A0)
	MOVE.B	D1,(NEXSPR*7)+8(A0)
	MOVE.B	D1,(NEXSPR*6)+8(A1)
	MOVE.B	D1,(NEXSPR*7)+8(A1)
	SWAP	D1
	MOVE.B	D1,(NEXSPR*6)(A0)
	MOVE.B	D1,(NEXSPR*7)(A0)
	MOVE.B	D1,(NEXSPR*6)(A1)
	MOVE.B	D1,(NEXSPR*7)(A1)
	RTS
	CNOP	0,8
Act_AdjCon:
	MOVE.W	#INISPR2*$100+$D8,D1
	LEA	SPRIT0+1,A4
	MOVE.B	D1,(A4)
	MOVE.B	D1,(NEXSPR*1)(A4)
	MOVE.B	D1,(NEXSPR*2)(A4)
	MOVE.B	D1,(NEXSPR*3)(A4)
	MOVE.B	D1,(NEXSPR*4)(A4)
	MOVE.B	D1,(NEXSPR*5)(A4)
	MOVE.B	D1,(NEXSPR*6)(A4)
	MOVE.B	D1,(NEXSPR*7)(A4)
	LEA	SPRIT0b+1,A4
	MOVE.B	D1,(A4)
	MOVE.B	D1,(NEXSPR*1)(A4)
	MOVE.B	D1,(NEXSPR*2)(A4)
	MOVE.B	D1,(NEXSPR*3)(A4)
	MOVE.B	D1,(NEXSPR*4)(A4)
	MOVE.B	D1,(NEXSPR*5)(A4)
	MOVE.B	D1,(NEXSPR*6)(A4)
	MOVE.B	D1,(NEXSPR*7)(A4)
	RTS



;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------




;	 ----------------------
;	/  V   V  DDD    PPPP  \
;	|  V   V  D  D   P   P |   -*  Emulador VDP Y9938 v3.07  *-
;	|  V   V  D   D  PPPP  |
;	|   V V   D  D   P     |    Por: Juan Antonio G�mez G�lvez.
;	\    V    DDD    P     /
;	 ----------------------

;		-*(  Ejecutar bajo MC68020 o superior. )*-

IniPant=$30-5

INISPR2=INIPANT-14
FINSPR2=INISPR2


	CNOP	0,8
; <=---------------------------------------------------------=>

; ---------------------------------------=> Screen 0,1,2,3
ModoTxt:
	MOVE.L	(A7)+,RetOut(A3)

	IFD	TURBOR			; (turbo R) A mode-split regime keeps the
	TST.B	MSplitSeen		; render's 32-bit fetch, as ModoTxt4 does
	BEQ.S	MTFmKF			; (F-Nano 2: SCREEN 3 below SCREEN 5 in a
	CMP.W	#$000D,MCAGA+2		; SCREEN 5 render, MCBSet). A text-mode
	BEQ.S	MTFmK			; render puts $0003 back (MCBSet).
MTFmKF:
	ENDC
	MOVE.W	#$0003,MCAGA+2
	IFD	TURBOR
MTFmK:
	ENDC
	MOVEM.L	D0-D2/A0-A1,BUFER(A3)
	LEA	DIRSPRITES,A0
	JSR	CREASPRITES
	MOVEM.L	BUFER(A3),D0-D2/A0-A1

	MOVE.L	#VDP12mT,VDPPunt+($12*4)
	MOVE.L	#VDP17,VDPPUNT+($17*4)

	MOVE.L	#VDP2Enada,VDPPUNT+($2E*4)
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n SI terminada.

	JSR	([DirModoChg.W,A3])		; Actualiza Bit-Planos en VRAM.
	MOVE.L	#ModoChgRET,DirModoChg(A3)

;;	MOVE.B	D1,ScrModo(A3)
	MOVE.L	#IN98,DREGIN98(A3)
	MOVE.L	#OUT98,DREGOUT98(A3)
	TST.B	V5All
	BNE.S	V5AllKeep1		; (A label: the MOVE's size depends on the layout.)
	MOVE.L	#OUT98M,DREGOUT98(A3)
V5AllKeep1:

	MOVE.L	RetOut(A3),-(A7)

	RTS
; ---------------------------------------<=

; ---------------------------------------=> Screen 0b
	CNOP	0,4
ModoTxtX:
	MOVE.L	(A7)+,RetOut(A3)

	MOVE.W	#$0003,MCAGA+2
	MOVEM.L	D0-D2/A0-A1,BUFER(A3)
	LEA	DIRSPRITES,A0
	JSR	CREASPRITES
	MOVEM.L	BUFER(A3),D0-D2/A0-A1

	MOVE.L	#VDP12mT,VDPPunt+($12*4)
	MOVE.L	#VDP17,VDPPUNT+($17*4)

	MOVE.L	#VDP2Enada,VDPPUNT+($2E*4)
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n SI terminada.

	JSR	([DirModoChg.W,A3])		; Actualiza Bit-Planos en VRAM.
	MOVE.L	#ModoChgRET,DirModoChg(A3)

;;	MOVE.B	D1,ScrModo(A3)
	MOVE.L	#IN98X,DREGIN98(A3)
	MOVE.L	#OUT98X,DREGOUT98(A3)
	TST.B	V5All
	BNE.S	V5AllKeep2		; (A label: the MOVE's size depends on the layout.)
	MOVE.L	#OUT98XM,DREGOUT98(A3)
V5AllKeep2:

	MOVE.L	RetOut(A3),-(A7)

	RTS
; ---------------------------------------<=

; ---------------------------------------=> Screen 4
	CNOP	0,4
ModoTxt4:
	MOVE.L	(A7)+,RetOut(A3)

					; (5.0) A mode-split regime keeps the
	TST.B	MSplitSeen		; render's 32-bit fetch (FMODE $D,
	BEQ.S	M4FmKF		; Mode5Fetch): see ModoGfx5.
	CMP.W	#$000D,MCAGA+2
	BEQ.S	M4FmK
M4FmKF:
	MOVE.W	#$000F,MCAGA+2
M4FmK:
	MOVEM.L	D0-D2/A0-A1,BUFER(A3)
	LEA	DIRSPRITES2,A0
	JSR	CREASPRITES
	MOVEM.L	BUFER(A3),D0-D2/A0-A1

	MOVE.L	#VDP12,VDPPunt+($12*4)
	MOVE.L	#VDP17,VDPPUNT+($17*4)

	MOVE.L	#VDP2Enada,VDPPUNT+($2E*4)
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n SI terminada.

	JSR	([DirModoChg.W,A3])		; Actualiza Bit-Planos en VRAM.
	MOVE.L	#ModoChgRET,DirModoChg(A3)

;;	MOVE.B	D1,ScrModo(A3)
	MOVE.L	#IN98X,DREGIN98(A3)
	MOVE.L	#OUT98X,DREGOUT98(A3)
	TST.B	V5All
	BNE.S	V5AllKeep3		; (A label: the MOVE's size depends on the layout.)
	MOVE.L	#OUT98XM,DREGOUT98(A3)
V5AllKeep3:

	MOVE.L	RetOut(A3),-(A7)

	RTS
; ---------------------------------------<=

; ---------------------------------------=> Screen 6
	CNOP	0,4
ModoGfx6:
	MOVE.L	(A7)+,RetOut(A3)
	JSR	([DirModoChg.W,A3])	; (4.1.2) Leaving SCREEN 5/7: the bands VDP
	MOVE.L	#ModoChgRET,DirModoChg(A3)	; commands drew in the planes
					; go to VRAM first (they were lost:
					; Manbow 2's START, HMMM in SCREEN 5,
					; then SCREEN 8; a stale ModoChg5a0
					; later wrote SCREEN 8 planes to VRAM).
	ST	V5All			; (SCR0 reused: SCREEN 5/7 planes gone.)

	MOVE.W	#$000F,MCAGA+2
	MOVEM.L	D0-D2/A0-A1,BUFER(A3)
	LEA	DIRSPRITES2,A0
	JSR	CREASPRITES
	MOVEQ	#-8,D0			; (4.0) COPPER6 shares TabCop5: the
	JSR	Mode5Mod		; SCREEN 5 32-bit modulo back to -8.
	MOVEQ	#0,D0			; (4.0) Planes rebuilt in 32-byte rows.
	JSR	PlSet
	MOVEM.L	BUFER(A3),D0-D2/A0-A1

M6Cap:	MOVE.L	#VDP12,VDPPunt+($12*4)
	MOVE.L	#VDP17,VDPPUNT+($17*4)

	MOVE.L	#VDP2E,VDPPUNT+($2E*4)
	MOVE.L	#Modo6Dats,MSXVideoMode(A3)
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n SI terminada.

;	JSR	([DirModoChg.W,A3])		; Actualiza Bit-Planos en VRAM.
;	BSR	ActPlanos6			; Actualiza VRAM en Bit-Planos.
;	MOVE.L	#ModoChg6a0,DirModoChg(A3)

;;	MOVE.B	D1,ScrModo(A3)
	MOVE.L	#IN98C,DREGIN98(A3)
	MOVE.L	#OUT98C,DREGOUT98(A3)

	MOVE.L	RetOut(A3),-(A7)

	RTS
; ---------------------------------------<=

; ---------------------------------------=> Screen 5
	CNOP	0,4
ModoGfx5:
	MOVE.L	(A7)+,RetOut(A3)

; (5.0) FMODE is the master copper list's word (MCAGA+2), live: the copper
; reads it at each Amiga frame start. The render (after the copper's end-
; of-list interrupt) sets the frame's fetch (Mode5Fetch: $D, 32-bit, once
; R#26 scrolls); in a SCREEN 4/5 split regime (S.T.G.: SCREEN 4 in the
; VBlank, SCREEN 5 at the HUD split) ModoTxt4 and this wrote $F again while
; the next MSX frame was emulated, before the Amiga frame start when the
; render ended early: that frame ran the 64-bit fetch with the 32-bit
; modulo and pointers (HUD rows sheared sideways, a red line at the bottom;
; about a quarter of WinUAE's frames). The regime keeps $D; a SCREEN 4
; render puts its own $F back (BMSPrep).
					; (5.0) A mode-split regime keeps the
	TST.B	MSplitSeen		; render's 32-bit fetch (FMODE $D,
	BEQ.S	M5FmKF		; Mode5Fetch), see above.
	CMP.W	#$000D,MCAGA+2
	BEQ.S	M5FmK
M5FmKF:
	MOVE.W	#$000F,MCAGA+2
M5FmK:
	MOVEM.L	D0-D2/A0-A1,BUFER(A3)
	LEA	DIRSPRITES2,A0
	JSR	CREASPRITES
; (4.0) MSX2+ (V9958On) on AGA: 32-bit bitplane fetch (FMODE $D; the
; sprites stay 64-bit), so the plane pointers can step by 4 bytes for R#26
; and BPLCON1 (1-32) does the rest; 36 bytes a line (W5FETCH), and the
; planes take a wide layout (PlMode; AmiMSX_V9958_v4.asm,
; Docs/msx2plus_phase2.md). Otherwise, and on the MSX2 machine, 64-bit
; fetch, 32-byte rows and the -8 modulo as before.
	SF	V9Scr5
	SF	V9Fm32Ok		; (4.1.2) 64-bit fetch and the MSX2 display
	SF	V9Fm32			; until a game scrolls with R#26 (V9R26Used:
	TST.B	V9R26			; Pl5Want's layout, Mode5Fetch's FMODE and
					; (5.0) Kept in a mode-split regime.
	BNE.S	M5R26U
	TST.B	MSplitSeen
	BNE.S	M5R26K
M5R26U:
	SNE	V9R26Used		; modulo), so a game that never does shows
M5R26K:
					; exactly as on the MSX2 machine. Any of
					; the 6 bits: with SP2, 32 is a real scroll.
; (5.0) A mode-split regime (MSplitSeen, set by MODESW just before) is one
; SCREEN 5 stay entered every frame (S.T.G.: SCREEN 4 HUD, SCREEN 5 from a
; line interrupt), so V9R26Used carries over. Cleared when R#26 was 0 at
; one entry (S.T.G.'s first band wraps through 0 every 37 frames), the
; planes went to layout 0 and back a frame later (two full rebuilds, the
; band and the copper in different strides): HUD doubled, page 0 junk at
; the bottom, a pink playfield, for 3-4 frames.
	TST.B	V9958On
	BEQ.S	M5Fm
	CMP.W	#$01FC,MCAGA
	BNE.S	M5Fm
	ST	V9Scr5
	TST.B	BMSPair			; (4.0) Pair split regime: FMODE is the
	BEQ.S	M5FmW			; frame's top mode's (BMSPost) and the
	TST.B	MSplitSeen		; bottom's switch event's (AcCoBMSw).
	BNE.S	M5Fm
M5FmW:	ST	V9Fm32Ok		; (Mode5Fetch writes FMODE $D when used.)
M5Fm:	MOVEM.L	BUFER(A3),D0-D2/A0-A1

M5Cap:	MOVE.L	#VDP12,VDPPunt+($12*4)
	MOVE.L	#VDP17,VDPPunt+($17*4)	; *m5

	MOVE.L	#VDP2E,VDPPUNT+($2E*4)
	BCLR	#0,DVDPS2(A3)			; Ejecuci�n SI terminada.

	SF	BMSK5
	TST.B	BMSPair			; (4.0) Pair split regime with SCR0 the
	BEQ.S	M5Planes		; SCREEN 8 planes: keep them. This mode
	TST.B	MSplitSeen		; shows from SCREENP (BMSPrep) and writes
	BEQ.S	M5Planes		; VRAM and the dirty flags (OUT98XM).
	CMP.B	#$07,LastRend
	BNE.S	M5Planes
	ST	BMSK5
	MOVE.L	#IN98X,DREGIN98(A3)
	MOVE.L	#OUT98XM,DREGOUT98(A3)
	BRA	M5Keep			; (No layout change, no rebuild: SCR0
					; is SCREEN 8's.)
M5Planes:
	JSR	([DirModoChg.W,A3])		; Actualiza Bit-Planos en VRAM.
	MOVEM.L	D0-D2/A0-A1,BUFER(A3)
	TST.B	MSplitSeen		; (OUT98AT while SCREEN 4/5 splits keep
	BNE.S	M5AT			; coming, as before.)
	ST	SCRTDirty		; (Plain OUT98A: SCREENT may go stale,
	SF	M5Tracked		; and the SCREEN 4 cache.)
	BRA.S	M5NoAT
M5AT:	ST	M5Tracked
M5NoAT:
	JSR	Pl5Want			; (4.0) The planes' layout: the frames'
	TST.B	D0			; choice (PlWant, PRINT5) once there is
	BEQ.S	M5Lay			; one, else this write's SP2 state.
	TST.B	PlWant
	BEQ.S	M5Lay
	MOVE.B	PlWant,D0
M5Lay:	CMP.B	PlMode,D0
	BEQ.S	M5LaySame
	ST	V5All			; Another layout: rebuild the planes.
	JSR	PlSet
M5LaySame:
	MOVE.B	D0,PlWant
	CLR.B	Sp2Cnt
	JSR	Mode5Layout		; Descriptor, port 98h handlers, modulo.
	MOVEM.L	BUFER(A3),D0-D2/A0-A1
	BSR	ActPlanos5			; Actualiza VRAM en Bit-Planos.
	MOVE.L	#ModoChg5a0,DirModoChg(A3)

M5Keep:
;;	MOVE.B	D1,ScrModo(A3)
	SWAP	D2
	MOVEQ	#$17,D1
	MOVE.B	VDPLINY(A3),D2

	MOVE.L	RetOut(A3),-(A7)

	JMP	([VDPPUNT.W,PC,D1.W*4])
; ---------------------------------------<=

; ---------------------------------------=> Screen 7
	CNOP	0,4
ModoGfx7:
	MOVE.L	(A7)+,RetOut(A3)

	MOVE.W	#$000F,MCAGA+2
	MOVEM.L	D0-D2/A0-A1,BUFER(A3)
	LEA	DIRSPRITES2,A0
	JSR	CREASPRITES
	MOVEM.L	BUFER(A3),D0-D2/A0-A1

M7Cap:	MOVE.L	#VDP12,VDPPunt+($12*4)
	MOVE.L	#VDP17,VDPPUNT+($17*4)	; *m7

	MOVE.L	#VDP2E,VDPPUNT+($2E*4)
	MOVE.L	#Modo7Dats,MSXVideoMode(A3)
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n SI terminada.

	JSR	([DirModoChg.W,A3])		; Actualiza Bit-Planos en VRAM.
	TST.B	PlMode			; (4.0) SCREEN 7 shares the planes, in
	BEQ.S	M7LayN			; 32-byte rows: back from a wide layout.
	ST	V5All
	MOVEM.L	D0-D1/A0,BUFER(A3)
	MOVEQ	#0,D0
	JSR	PlSet
	MOVEM.L	BUFER(A3),D0-D1/A0
M7LayN:
	ST	V5All			; (4.3) SCREEN 7's planes are its logical
	BSR	ActPlanos7			; view, SCREEN 5's the physical one (VMAP):
	ST	V5All			; no sharing, all of VRAM both ways.
	MOVE.L	#ModoChg7a0,DirModoChg(A3)

;;	MOVE.B	D1,ScrModo(A3)
	MOVE.L	#IN98A,DREGIN98(A3)
	SF	M5Tracked
	ST	SCRTDirty
	MOVE.L	#OUT98A7,DREGOUT98(A3)	; (4.3) The planar mapping.
	MOVE.L	#SPRSH,SprVB		; (4.3) The sprites read the logical view
	ST	SprShSt			; (SPRSH), the tables refreshed now
	JSR	SprShChk		; (4.4: all of it may be stale).
	SWAP	D2
	MOVEQ	#$17,D1
	MOVE.B	VDPLINY(A3),D2

	MOVE.L	RetOut(A3),-(A7)

	JMP	([VDPPUNT.W,PC,D1.W*4])
; ---------------------------------------<=

; ---------------------------------------=> Screen 8
	CNOP	0,4
ModoGfx8:
	P8INV
	MOVE.L	(A7)+,RetOut(A3)
	JSR	([DirModoChg.W,A3])	; (4.1.2) Leaving SCREEN 5/7: the bands VDP
	MOVE.L	#ModoChgRET,DirModoChg(A3)	; commands drew in the planes
					; go to VRAM first (they were lost:
					; Manbow 2's START, HMMM in SCREEN 5,
					; then SCREEN 8; a stale ModoChg5a0
					; later wrote SCREEN 8 planes to VRAM).
	SF	BMSK8
	TST.B	BMSPair			; (4.0) Pair split regime with SCR0 the
	BEQ.S	M8V5All			; SCREEN 5 planes: keep them. This mode
	TST.B	MSplitSeen		; shows from SCREENP (BMSPrep) and writes
	BEQ.S	M8V5All			; VRAM and the dirty flags (OUT98XM).
	CMP.B	#$07,LastRend
	BEQ.S	M8V5All
	ST	BMSK8
	BRA.S	M8V5Keep
M8V5All:
	ST	V5All			; (SCR0 reused: SCREEN 5/7 planes gone.)
M8V5Keep:
	IFD	VWLOG
	VWLX	$F9,BMSK8
	ENDC

	TST.B	BMSK8			; (4.0) SCR0 kept for SCREEN 5 (pair
	BNE.S	M8FmKeep		; split): its layout stays, and FMODE is
	MOVE.W	#$000F,MCAGA+2		; BMSPost's.
M8FmKeep:
	MOVEM.L	D0-D2/A0-A1,BUFER(A3)
	LEA	DIRSPRITES2,A0
	JSR	CREASPRITES
	TST.B	BMSK8
	BNE.S	M8PlKeep
	MOVEQ	#0,D0			; (4.0) Planes rebuilt in 32-byte rows.
	JSR	PlSet
M8PlKeep:
	MOVEM.L	BUFER(A3),D0-D2/A0-A1

M8Cap:	MOVE.L	#VDP12,VDPPunt+($12*4)
M8Chap:	MOVE.L	#VDP17,VDPPUNT+($17*4)	; *m8

	MOVE.L	#VDP2E,VDPPUNT+($2E*4)
	MOVE.L	#Modo8Dats,MSXVideoMode(A3)
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n SI terminada.

;	JSR	([DirModoChg.W,A3])		; Actualiza Bit-Planos en VRAM.
;	BSR	ActPlanos8			; Actualiza VRAM en Bit-Planos.
;	MOVE.L	#ModoChg8a0,DirModoChg(A3)

;;	MOVE.B	D1,ScrModo(A3)
	MOVE.L	#IN98B,DREGIN98(A3)
	MOVE.L	#OUT98B,DREGOUT98(A3)
	TST.B	BMSK8
	BEQ.S	M8OutB
	MOVE.L	#OUT98XM8,DREGOUT98(A3)	; (Pair split: VRAM, TAB98, VBlk5.)
M8OutB:
	MOVE.L	#SPRSH,SprVB		; (4.3) The sprites read the logical view
	ST	SprShSt			; (SPRSH), the tables refreshed now
	JSR	SprShChk		; (4.4: all of it may be stale).
	SWAP	D2
	MOVEQ	#$17,D1
	MOVE.B	VDPLINY(A3),D2

	MOVE.L	RetOut(A3),-(A7)

	JMP	([VDPPUNT.W,PC,D1.W*4])
; ---------------------------------------<=

; <=---------------------------------------------------------=>

; <=---------------------------------------------------------=>
	CNOP	0,8
TabScr:
	DC.L	PRINT1,ModoTxt	; 1 1G	00 000
	DC.L	PRINT2,ModoTxt	; 2 2G	00 001
	DC.L	PRINT4S,ModoTxt4	; 4 3G	00 010 (PRINT4S: split)
	DC.L	PRINT5,ModoGfx5	; 5 4G	00 011
	DC.L	PRINT6,ModoGfx6	; 6 5G	00 100
	DC.L	PRINT7,ModoGfx7	; 7 6G	00 101
	DC.L	PrtRET,NoCamScr	;	00 110
	DC.L	PRINT8,ModoGfx8	; 8 7G	00 111
	DC.L	PRINT3,ModoTxt	; 3 M	01 000  (Modo MULTI)
	REPT	7
	DC.L	PrtRET,NoCamScr
	ENDR
	DC.L	PRINT0,ModoTxt	; 0 1T	10 000  (Modo 40 columnas)
	DC.L	PRINT0,ModoTxtX
	DC.L	PRINT9,ModoTxtX	; 1 2T	10 010  (Modo 80 columnas)
	REPT	5+8
	DC.L	PRINT0,ModoTxtX
	ENDR
; <=---------------------------------------------------------=>

; <=---------------------------------------------------------=>
VDP0:
	IFD	TRACE
	TRVLOG	$00,D2
	ENDC
	MOVEQ	#$0,D1
	BTST	#4,D2
	BEQ.S	HORINTACT
	MOVE.W	#$8010,D1
HORINTACT:
;;	MOVE.W	D1,([Dir_Scan])
	MOVE.W	D1,Int_H4+2
; IE1 off -> on: an FH raised while IE1 was off (InterHor, PetInt38 = 2,
; cleared at the next line) is not a line interrupt request. The V9938
; requests one only for a match with IE1 on (openMSX: irqHorizontal is set
; at the HSCAN only with IE1 on, and turning IE1 on schedules the next
; match). S#1 FH with IE1 on reads that request, so it goes too. Zanac EX
; Enhanced: its VBlank handler turns IE1 on at line ~215 for the HUD split;
; when the playfield's match (R#19 - R#23) fell on the line of that write,
; AmiMSX took a line interrupt there, ran the playfield split in the VBlank
; and turned IE1 off: the next frame had no HUD (page 0 from the top).
	BTST	#4,D2
	BEQ.S	V0IE1x
	BTST	#4,DVDP0(A3)
	BNE.S	V0IE1x
	TST.B	PetInt38(A3)
	BEQ.S	V0IE1x
	SF	PetInt38(A3)
	BCLR	#0,DVDPS1(A3)
V0IE1x:
; ---
	MOVE.B	D2,DVDP0(A3)
	MOVE.W	D2,D1
	SWAP	D2
	AND.B	#$0E,D1
	LSR.B	#1,D1
	MOVE.B	DVDP1(A3),D2
	AND.B	#$18,D2
	OR.B	D2,D1
	MOVE.L	(TABScr.W,PC,D1.W*8),RVDP(A3)
	CMP.B	ScrModo(A3),D1
	BNE.S	SiCamScr0
	RTS
SiCamScr0:
	MODESW
	JMP	([TABScr+4.W,PC,D1.W*8])
NoCamScr:RTS
; <=---------------------------------------------------------=>
VDP1:
	IFD	TRACE
	TRVLOG	$01,D2
	ENDC
	MOVE.B	DVDP1(A3),D1		; BL (display enable) changed during the
	EOR.B	D2,D1			; display: those lines show the border
	BTST	#6,D1			; (Lilly's Saga turns it off for ~2 lines
	BEQ.S	VDP1NoBl		; at its HUD split while it switches the
	MOVE.W	CurLine(A3),D1		; tables; the copper used to show the
	BEQ.S	VDP1NoBl		; half-switched line). From the line after
	CMP.W	#210,D1			; next: Lilly keeps its last ground line
	BCC.S	VDP1NoBl		; and the two above its HUD go blank, as
	ADDQ.W	#2,D1			; openMSX shows them.
	OR.B	#$08,(TabRasCMDS.L,D1.W)
	MOVE.B	#1,(BlankTab.L,D1.W)	; 1: blank,
	BTST	#6,D2
	BEQ.S	VDP1BlOff
	MOVE.B	#2,(BlankTab.L,D1.W)	; 2: display again.
	CMP.W	#$8100,MCOPP96+2	; (4.0) Display on mid-frame: the frame's
	BEQ.S	VDP1BlOff		; bitplane DMA must be on. If the frame
	MOVE.W	#$8100,MCOPP96+2	; started blank (MiraInter0), blank it
	OR.B	#$08,TabRasCMDS		; from line 0 by colours instead, up to
	MOVE.B	#1,BlankTab		; this event.
VDP1BlOff:
	MOVE.B	#3,PalSplitSeen		; Colours via the copper from line 0.
	SF	S5Valid			; 5th sprite flag: recompute.
	BRA.S	VDP1Set			; Mid-frame BL changes are copper events
					; only: MCOPP96 (the frame's DMACON word,
					; read by the copper at the top of the
					; Amiga frame) keeps the state at line 0,
					; set below and by MiraInter0. Before
					; 4.0 every write set it, so a game whose
					; last BL write in the frame is "off"
					; (Manbow 2's title, off from line 181)
					; showed a black frame.
VDP1NoBl:
	SF	S5Valid			; 5th sprite flag: recompute.
	MOVE.W	#$0100,D1
	BTST	#6,D2
	BEQ.S	VDP1C0
	MOVE.W	#$8100,D1
VDP1C0:
	MOVE.W	D1,MCOPP96+2
VDP1Set:
	MOVE.B	D2,DVDP1(A3)
	MOVE.W	D2,D1
	SWAP	D2
	AND.B	#$18,D1
	MOVE.B	DVDP0(A3),D2
	AND.B	#$0E,D2
	LSR.B	#1,D2
	OR.B	D2,D1
	MOVE.L	(TABScr.W,PC,D1.W*8),RVDP(A3)
	CMP.B	ScrModo(A3),D1
	BNE.S	SiCamScr1
	RTS
SiCamScr1:
	MODESW
	JMP	([TABScr+4.W,PC,D1.W*8])
; <=---------------------------------------------------------=>
;VDP8:
	BTST	#1,D2
	BNE.S	VDP8Con0
	MOVE.B	#$3,COSPR2(A3)

	MOVE.L	A0,-(SP)
	LEA	MSX2Pal+2(PC),A0
	LEA	$DFF1A0+2,A4
	MOVE.W	(A0)+,(A4)+
	REPT	7
	MOVE.L	(A0)+,(A4)+
	ENDR
	MOVE.L	(SP)+,A0
	MOVE.W	#$003F,$DFF104

	BRA.S	VDP8Con1
	CNOP	0,8
VDP8Con0:
	CLR.W	$DFF104
	LEA	$DFF1A0+2,A4
	CLR.W	(A4)+
	REPT	7
	CLR.L	(A4)+
	ENDR

VDP8Con1:
	MOVE.B	D2,DVDP8(A3)
	SWAP	D2
	RTS
; ---
VDP8:
	IFD	TRACE
	TRVLOG	$08,D2
	ENDC
	RSPLITCHK	DVDP8

	MOVE.B	D2,DVDP8(A3)
; (4.1.2) Sprite collision band (SCCalc): the display lines this frame with
; sprites on (SPD clear), SCOnLo to SCOnHi (one past; $7FFF: still on, or
; none for SCOnLo). Uridium 2 turns sprites off for its status panel
; (line ~187) and reads S#0 in the VBlank, with SPD still set. A write in
; the border or the blank sets the next frame's start. No stack: D1.W only.
	MOVE.W	#192,D1
	BTST	#7,DVDP9(A3)
	BEQ.S	SCB192
	MOVE.W	#212,D1
SCB192:	CMP.W	CurLine(A3),D1
	BHI.S	SCBInD
	MOVE.W	#$7FFF,SCOnHi		; Border or blank: the next frame's start.
	MOVE.W	#$7FFF,SCOnLo
	BTST	#1,D2
	BNE.S	SCBDone
	CLR.W	SCOnLo
	BRA.S	SCBDone
SCBInD:	BTST	#1,D2
	BEQ.S	SCBOn
	CMP.W	#$7FFF,SCOnHi		; Off: closes an open band at this line.
	BNE.S	SCBDone
	CMP.W	#$7FFF,SCOnLo
	BEQ.S	SCBDone
	MOVE.W	CurLine(A3),SCOnHi
	BRA.S	SCBDone
SCBOn:	CMP.W	#$7FFF,SCOnLo		; On: opens it (a second band in the frame
	BNE.S	SCBOn2			; joins the first: from its start on).
	MOVE.W	CurLine(A3),SCOnLo
SCBOn2:	MOVE.W	#$7FFF,SCOnHi
SCBDone:
	BTST	#1,D2
	BEQ	VDP8CON
	TST.B	DbOn			; (4.0) Double buffer: the render hides
	BNE	VDP8CON2		; them, in the frame it draws.
	CMP.W	#1,DirPrefs+$16		; (4.0) Sprites every frame: so does the
	BEQ	VDP8CON2		; overlay pass (Act_Adjust, TopR8, bands).
	CMP.W	#192,CurLine(A3)	; Sprites off during the display: left to
	BCS	VDP8CON2		; the render (Act_Adjust, MIDSAMPLE's R#8).
					; Hiding them here hid them for the whole
					; Amiga frame (Lilly's Saga HUD, line 173).

	MOVE.W	#INISPR2*$100+$D8,D1
	LEA	SPRIT0+1,A4
	MOVE.B	D1,(A4)
	MOVE.B	D1,(NEXSPR*1)(A4)
	MOVE.B	D1,(NEXSPR*2)(A4)
	MOVE.B	D1,(NEXSPR*3)(A4)
	MOVE.B	D1,(NEXSPR*4)(A4)
	MOVE.B	D1,(NEXSPR*5)(A4)
	MOVE.B	D1,(NEXSPR*6)(A4)
	MOVE.B	D1,(NEXSPR*7)(A4)
	LEA	SPRIT0b+1,A4
	MOVE.B	D1,(A4)
	MOVE.B	D1,(NEXSPR*1)(A4)
	MOVE.B	D1,(NEXSPR*2)(A4)
	MOVE.B	D1,(NEXSPR*3)(A4)
	MOVE.B	D1,(NEXSPR*4)(A4)
	MOVE.B	D1,(NEXSPR*5)(A4)
	MOVE.B	D1,(NEXSPR*6)(A4)
	MOVE.B	D1,(NEXSPR*7)(A4)
	LEA	$DFF140,A4
	MOVE.W	D1,(A4)
	MOVE.W	D1,$08(A4)
	MOVE.W	D1,$10(A4)
	MOVE.W	D1,$18(A4)
	MOVE.W	D1,$20(A4)
	MOVE.W	D1,$28(A4)
	MOVE.W	D1,$30(A4)
	MOVE.W	D1,$38(A4)
	BRA	VDP8CON2
VDP8CON:
	MOVE.B	#$3,COSPR2(A3)
	TST.B	DbOn			; (4.0) Double buffer: positions come
	BNE	VDP8CON2		; with the frame (Act_Adjust), not here.
	CMP.W	#1,DirPrefs+$16		; (4.0) Sprites every frame: the same. Here
	BEQ	VDP8CON2		; MidAdj is the last 16-line sample, the
					; HUD's R#18 in a game that enables sprites
					; below a top status bar (Manbow 2, line 42:
					; R#18 0 instead of the playfield's 8..7), and
					; it went into both overlay buffers and the
					; sprite registers: the ship crept 15 dots
					; and jumped back at each scroll wrap.

	MOVE.B	MidAdj,D2		; Playfield R#18 (Lilly's Saga sets R#18
					; just after re-enabling sprites).
	AND.W	#$000F,D2
	BTST	#3,MidR25		; (5.8.2) YJK: 4 dots right (YJKADJ).
	BEQ.S	VDP8CNY
	ADD.W	#16,D2
VDP8CNY:
	MOVE.L	(AdjustSpr.w,PC,D2.W*4),D1
SPR2On:
	BTST	#0,$DFF005
	BNE.S	VDP8Slow

	CMP.B	#IniPant+1,$DFF006
	BHI	VDP8Fast
VDP8Slow:
	MOVEM.L	A0/A1,BUFER(A3)
	LEA	SPRIT0+1,A0
	LEA	SPRIT0b+1,A1
	LEA	$DFF140,A4

	MOVE.L	D1,(A4)
	MOVE.L	D1,$08(A4)
	MOVE.B	D1,8(A0)
	MOVE.B	D1,(NEXSPR*1)+8(A0)
	MOVE.B	D1,8(A1)
	MOVE.B	D1,(NEXSPR*1)+8(A1)
	SWAP	D1
	MOVE.B	D1,(A0)
	MOVE.B	D1,(NEXSPR*1)(A0)
	MOVE.B	D1,(A1)
	MOVE.B	D1,(NEXSPR*1)(A1)
	ADD.W	#$20,D1
	SWAP	D1
	MOVE.L	D1,$10(A4)
	MOVE.L	D1,$18(A4)
	MOVE.B	D1,(NEXSPR*2)+8(A0)
	MOVE.B	D1,(NEXSPR*3)+8(A0)
	MOVE.B	D1,(NEXSPR*2)+8(A1)
	MOVE.B	D1,(NEXSPR*3)+8(A1)
	SWAP	D1
	MOVE.B	D1,(NEXSPR*2)(A0)
	MOVE.B	D1,(NEXSPR*3)(A0)
	MOVE.B	D1,(NEXSPR*2)(A1)
	MOVE.B	D1,(NEXSPR*3)(A1)
	ADD.W	#$20,D1
	SWAP	D1
	MOVE.L	D1,$20(A4)
	MOVE.L	D1,$28(A4)
	MOVE.B	D1,(NEXSPR*4)+8(A0)
	MOVE.B	D1,(NEXSPR*5)+8(A0)
	MOVE.B	D1,(NEXSPR*4)+8(A1)
	MOVE.B	D1,(NEXSPR*5)+8(A1)
	SWAP	D1
	MOVE.B	D1,(NEXSPR*4)(A0)
	MOVE.B	D1,(NEXSPR*5)(A0)
	MOVE.B	D1,(NEXSPR*4)(A1)
	MOVE.B	D1,(NEXSPR*5)(A1)
	ADD.W	#$20,D1
	SWAP	D1
	MOVE.L	D1,$30(A4)
	MOVE.L	D1,$38(A4)
	MOVE.B	D1,(NEXSPR*6)+8(A0)
	MOVE.B	D1,(NEXSPR*7)+8(A0)
	MOVE.B	D1,(NEXSPR*6)+8(A1)
	MOVE.B	D1,(NEXSPR*7)+8(A1)
	SWAP	D1
	MOVE.B	D1,(NEXSPR*6)(A0)
	MOVE.B	D1,(NEXSPR*7)(A0)
	MOVE.B	D1,(NEXSPR*6)(A1)
	MOVE.B	D1,(NEXSPR*7)(A1)

	MOVEM.L	BUFER(A3),A0/A1
VDP8CON2:
	MOVEQ	#0,D1
	SWAP	D2
	RTS

VDP8Fast:
	LEA	$DFF140,A4
	MOVE.L	D1,(A4)
	MOVE.L	D1,$08(A4)
	ADD.L	#$200000,D1
	MOVE.L	D1,$10(A4)
	MOVE.L	D1,$18(A4)
	ADD.L	#$200000,D1
	MOVE.L	D1,$20(A4)
	MOVE.L	D1,$28(A4)
	ADD.L	#$200000,D1
	MOVE.L	D1,$30(A4)
	MOVE.L	D1,$38(A4)
	MOVEQ	#0,D1
	SWAP	D2
	RTS

; <=---------------------------------------------------------=>
VDP9:
	IFD	R9LOG			; (debug) each R#9 write: PC, slot, RG9SAV (W60 file)
	MOVE.L	A0,R9A0
	LEA	VDP9Go(PC),A0
	JMP	R9Sub
VDP9Go:
	ENDC
	MOVE.B	D2,DVDP9(A3)
; ---
	BTST	#3,D2
	BNE.S	VD9Con2
	SF	NPla5+7				; Modo interlazado.
	SF	NPla6+7
	SF	NPla7+7
	MOVE.B	#$10,NPla8+7
	BRA.S	VD9Con3
	CNOP	0,8
VD9Con2:
	MOVE.B	#4,NPla5+7
	MOVE.B	#4,NPla6+7
	MOVE.B	#4,NPla7+7
	MOVE.B	#$14,NPla8+7
VD9Con3:
; ---
;	MOVE.B	#((INIPANT+212)&$FF),D1		; Modo 192 o 212
;	BTST	#7,D2
;	BNE.S	VD9CON
;	MOVE.B	#((INIPANT+192)&$FF),D1
;VD9CON:	MOVE.B	D1,VERPAN+6
;	MOVE.B	D1,Ver9+6
; ---
	TST.B	SCRFREC(A3)
	BEQ.S	VD9CON1
	MOVEQ	#0,D1
	BTST	#1,D2
	BEQ.S	VD9CON0
	MOVE.W	#$20,D1
VD9CON0:MOVE.W	D1,$DFF1DC
	IFD	W60LOG
	ST	W60Bc			; (debug) BEAMCON0 written, for the frame-end log
	MOVE.B	D1,W60BcV
	ENDC
	CMP.W	FMXBeam,D1		; (4.0) 50/60 Hz changed: FMX measures
	BEQ.S	VD9CON1			; the frame again (FMXSetN).
	MOVE.W	D1,FMXBeam
	SF	FMXSync
VD9CON1:
; ---
	SWAP	D2
	RTS
; <=---------------------------------------------------------=>
VDP2:
	IFD	TRACE
	IFD	TRAPR2			; Debug: freeze on R#2 = TRAPR2.
	CMP.B	#TRAPR2,D2
	BNE.S	VDP2NoTrap
	JMP	TraceFreeze
VDP2NoTrap:
	ENDC
	TRVLOG	$02,D2
	ENDC
	TSPLITCHK	DVDP2
	MOVE.B	D2,DVDP2(A3)
	MOVE.W	D2,D1
	AND.B	#$7F,D1
	MULU	#$400,D1
	MOVE.L	D1,PVDP2(A3)
	TST.B	L0Arm			; (4.1.2) In the border: shown at once
	BEQ.S	VDP2NoL0		; (L0Prep).
	JMP	VDP2L0
VDP2NoL0:
	MOVEQ	#$17,D1
	MOVE.B	VDPLinY(A3),D2
	JMP	([VDPPUNT.W,PC,D1.W*4])
	SWAP	D2
	RTS
; <=---------------------------------------------------------=>
VDPA:
	TSPLITCHK	DVDP3
	MOVE.B	D2,DVDP3(A3)
	MOVE.B	DVDP3+1(A3),D2
VDP3:
	TSPLITCHK	DVDP3+1
	MOVE.B	D2,DVDP3+1(A3)
	MOVE.W	DVDP3(A3),D1
	AND.W	#$07FF,D1
	MULU	#$40,D1
	CMP.L	PVDP3(A3),D1
	BEQ.S	NOCAM3
	ST	ACTODO(A3)
NOCAM3:	MOVE.L	D1,PVDP3(A3)
	MOVEQ	#0,D1
	MOVE.W	DVDP3(A3),D1
	AND.W	#$0780,D1
	MULU	#$40,D1
	CMP.L	PVDP3B(A3),D1
	BEQ.S	NOCAM3B
	MOVE.L	D1,PVDP3B(A3)		; (Full redraw: RendTabCheck.)
NOCAM3B:MOVEQ	#0,D1
	SWAP	D2
	RTS
; <=---------------------------------------------------------=>
VDP4:
	TSPLITCHK	DVDP4+1
	MOVE.W	D2,DVDP4(A3)
	MOVE.W	D2,D1
	AND.B	#$3F,D1
	MULU	#$800,D1
	CMP.L	PVDP4(A3),D1
	BEQ.S	NOCAM4
	ST	ACTODO(A3)
NOCAM4:	MOVE.L	D1,PVDP4(A3)
	MOVEQ	#0,D1
	MOVE.W	D2,D1
	AND.B	#$3C,D1
	MULU	#$800,D1
	CMP.L	PVDP4B(A3),D1
	BEQ.S	NOCAM4B
	MOVE.L	D1,PVDP4B(A3)		; (Full redraw: RendTabCheck.)
NOCAM4B:MOVEQ	#0,D1
	SWAP	D2
	RTS
; <=---------------------------------------------------------=>
VDPB:
	SF	S5Valid			; 5th sprite flag: recompute.
	MOVE.B	D2,DVDP5(A3)
	MOVE.B	DVDP5+1(A3),D2
VDP5:
	SF	S5Valid			; 5th sprite flag: recompute.
	CMP.W	#192,CurLine(A3)	; Table moved in VBlank: no more 5S this
	BCS.S	VDP5Disp		; frame (the beam checks no lines there).
	MOVE.W	#192,S5Next		; Uridium resets its HUD table at VBlank
VDP5Disp:				; and polls S#0 at once for the line 63 split.
	CMP.B	DVDP5+1(A3),D2
	BEQ.S	VDP5Same
	BANDPEND
VDP5Same:
	MOVE.B	D2,DVDP5+1(A3)
	MOVE.W	DVDP5(A3),D1
	AND.W	#$03FF,D1
	MULU	#$80,D1
	MOVE.L	D1,PVDP5(A3)
	MOVE.W	CurLine(A3),D1		; Sprite tables changed mid-frame
	CMP.W	#SNAPTOP,D1		; between the two snapshots: split
	BLE.S	NoSplit5			; there (IMPSPR draws two passes).
	CMP.W	#SNAPLIN,D1
	BGT.S	NoSplit5
	TST.W	SprSplit
	BNE.S	NoSplit5
	MOVE.W	D1,SprSplit
NoSplit5:
	IFD	TRACE
	TRVLOG	5,D2
	ENDC
	MOVEQ	#0,D1
	SWAP	D2
	RTS
; <=---------------------------------------------------------=>
VDP6:
	MOVE.W	D2,D1
	AND.B	#$3F,D1
	MULU	#$800,D1
	CMP.L	PVDP6(A3),D1
	BEQ.S	NOCAM6
	MOVE.L	D1,PVDP6(A3)		; (Full conversion: TRANSSPR decides.)
	BANDPEND
	MOVE.W	CurLine(A3),D1		; Sprite tables changed mid-frame
	CMP.W	#SNAPTOP,D1		; between the two snapshots: split
	BLE.S	NoSplit6			; there (IMPSPR draws two passes).
	CMP.W	#SNAPLIN,D1
	BGT.S	NoSplit6
	TST.W	SprSplit
	BNE.S	NoSplit6
	MOVE.W	D1,SprSplit
NoSplit6:
	IFD	TRACE
	TRVLOG	6,D2
	ENDC
NOCAM6:
	MOVEQ	#0,D1
	SWAP	D2
	RTS
; <=---------------------------------------------------------=>
VDP7ecs:
	MOVE.B	D2,DVDP7(A3)
	MOVE.W	D2,D1
	AND.W	#$0F,D1
	LSR.B	#4,D2

;;	MOVE.W	(MSXPAL.W,PC,D1.W*2),$DFF180	; Borde.
;;	MOVE.W	(MSXPAL.W,PC,D2.W*2),$DFF182	; Lapiz. (solo scr 0)

	LEA	(MSX2Pal.L,D1.W*2),A4
	MOVE.L	A4,COL00
	LEA	(MSX2Pal.L,D2.W*2),A4
	MOVE.L	A4,COL01

	SWAP	D2
	RTS
; -----
VDP7:
	MOVE.B	D2,DVDP7(A3)
	MOVE.W	D2,D1
	AND.W	#$0F,D1
	LSR.B	#4,D2

;;	MOVE.W	(MSXPAL.W,PC,D1.W*2),$DFF180	; Borde.
;;	MOVE.W	(MSXPAL.W,PC,D2.W*2),$DFF182	; Lapiz. (solo scr 0)

	LEA	(MSX2Pal.L,D1.W*2),A4
	MOVE.L	A4,COL00
	LEA	(MSX2Pal.L,D2.W*2),A4
	MOVE.L	A4,COL01


	SWAP	D0
	MOVE.W	#16-1,D0
	LEA	MSX2Pal+(16*2)(PC),A4
	MOVE.B	D1,MCAGA+10
VDP7BUC:
	MOVE.B	D0,D2
	EOR.B	D1,D2
	MOVE.W	-(A4),(COLORMSX2+2.L,D2.W*4)
;;	MOVE.W	(A4),($DFF180.L,D2.W*2)
	DBF	D0,VDP7BUC
;;	LSL.W	#8,D1
;;	MOVE.B	#$11,D1
;;	MOVE.W	D1,$DFF10C
	SWAP	D0

ARET:	SWAP	D2
	RTS

; (4.0) V9958 (MSX2+ machine only, V9958On; on an MSX2 these registers
; don't exist and stay ignored). R#25 bit 1 (MSK) masks the left 8 dots,
; R#27 (0-7) shifts the picture right without moving the sprites or the
; window: both per display line, through the R#18 copper event (bit 1,
; AcCoRutAdjust), which now carries R#18, R#27, R#25 and R#26 in
; TabRasDATA+3, +5, +6, +7. R#26 (coarse scroll, 8-dot steps) is shown in
; SCREEN 5 on the MSX2+ machine (V9Scr5: the plane pointers step with it,
; AcCoRutGBY5; phase 2 step 1, Docs/msx2plus_phase2.md); elsewhere kept.
; SP2 (R#25 bit 0) is not shown yet.
; (5.8.2) YJK (R#25 bit 3) delays the whole picture 4 dots on the V9958
; (openMSX VDP::execHorAdjust: horizontal adjust + 4, re-synced at the next
; line on a change of R#18 or of that bit): wherever R#18's shift is
; applied it is + 4 on YJK lines (YJKADJ: AdjustBuf/AdjustSpr's second
; half, Adj5Calc, Adj8TCalc, MidR25; RTG: RtgPut). Any R#25 write raises
; the adjust event (VDPR9Ev). Criterion's planet band (SCREEN 12, R#18 = 4)
; cancels it: before, it showed 4 dots left of its SCREEN 5 title below.
VDPR25:	TST.B	V9958On
	BEQ.S	ARET
	MOVE.B	D2,V9R25
	OR.B	D2,V9R25F			; (5.2) the frame's bits (YJK: Yjk8Frame).
	BRA.S	VDPR9Ev
VDPR26:	AND.B	#$3F,D2
	MOVE.B	D2,V9R26
	TST.B	V9958On
	BEQ.S	ARET
	TST.B	D2			; (4.1.2) A scrolling value (any of the 6
	BEQ.S	VDPR26U			; bits: with SP2, 32 is a real scroll): from
	ST	V9R26Used		; now on SCREEN 5 takes the wide layout and
					; the 32-bit fetch (Pl5Want, Mode5Fetch);
					; until then it shows as on the MSX2.
VDPR26U:
	MOVE.W	R26EvN,D1		; (4.0) The frame's writes, for the tile
	CMP.W	#R26EVMAX,D1		; modes' name rotation (NtSrc).
	BCC.S	VDPR26T
	ADDQ.W	#1,R26EvN
	ADD.W	D1,D1
	ADD.W	D1,D1
	MOVE.B	D2,(R26Ev+2.L,D1.W)
	MOVE.W	CurLine(A3),D1
	ADDQ.W	#1,D1
	MOVE.W	R26EvN,D2
	SUBQ.W	#1,D2
	ADD.W	D2,D2
	ADD.W	D2,D2
	MOVE.W	D1,(R26Ev.L,D2.W)
	MOVE.B	V9R26,D2
VDPR26T:
	MOVEQ	#0,D1
	TST.B	V9Scr5
	BEQ	ARET
	BRA.S	VDPR9Ev
VDPR27:	TST.B	V9958On
	BEQ	ARET
	AND.B	#7,D2
	MOVE.B	D2,V9R27
VDPR9Ev:
	MOVE.W	CurLine(A3),D1
	ADDQ.W	#1,D1
	OR.B	#$02,(TabRasCMDS.L,D1.W)
	MOVE.B	VDPAdjust(A3),(TabRasDATA+3.L,D1.W*8)
VDPR9Ev2:				; (From VDP12 too: D1 = event line.)
	MOVE.B	V9R27,(TabRasDATA+5.L,D1.W*8)
	MOVE.B	V9R25,(TabRasDATA+6.L,D1.W*8)
	MOVE.B	V9R26,(TabRasDATA+7.L,D1.W*8)
	TST.B	V9Scr5			; SCREEN 5 on the V9958: the plane
	BEQ.S	VDPR9EvX		; pointers step with the scroll
	OR.B	#$01,(TabRasCMDS.L,D1.W)	; (AcCoRutGBY5): a pointer event
	MOVE.B	DVDP2(A3),(TabRasDATA+1.L,D1.W*8)	; with this line's page
	MOVE.B	VDPLinY(A3),(TabRasDATA+4.L,D1.W*8)	; and R#23.
VDPR9EvX:
	SWAP	D2
	RTS
V9958On:	DC.B	0
V9R25:		DC.B	0
V9R26:		DC.B	0
V9R27:		DC.B	0
V9Scr5:		DC.B	0		; SCREEN 5 on the MSX2+ machine (AGA).
V9R26Used:	DC.B	0		; (4.1.2) R#26 (6 bits) written non-zero since
					; SCREEN 5 was entered (VDPR26, ModoGfx5):
					; the wide layout and the 32-bit fetch
					; are for games that scroll with it;
					; the others display exactly as on MSX2.
V9Fm32Ok:	DC.B	0		; ModoGfx5: FMODE may be switched here
					; (not a pair-split regime).
V9Fm32:		DC.B	0		; The 32-bit fetch is on (Mode5Fetch):
					; Adj5Calc's pointer step and delay.
		EVEN
W5FETCH64=40				; Bytes a line the 64-bit fetch reads
					; (5 units; the MSX2 modulo -8).
W5FETCH=36				; Bytes a line the 32-bit fetch reads
					; (DDFSTRT $40, DDFSTOP $B8: 9 units).
Mod5Cur:	DC.W	-8		; TabCop5/C5AGA modulo in place (Mode5Mod).
AdjCur:		DC.L	0,0		; ActCopperLine: the adjust event in
					; effect (TabRasDATA's 8-byte layout).
COL00:	DC.L	MSX2Pal
COL01:	DC.L	MSX2Pal
	CNOP	0,8
; <=---------------------------------------------------------=>
VDPC:
	MOVE.B	D2,DVDPC(A3)
	MOVE.W	D2,D1
	AND.B	#$0F,D1
	LSR.B	#4,D2
	LEA	(MSX2Pal.L,D2.W*2),A4
	MOVE.L	A4,COL02
	LEA	(MSX2Pal.L,D1.W*2),A4
	MOVE.L	A4,COL03
	SWAP	D2
	RTS
COL02:	DC.L	MSX2Pal
COL03:	DC.L	MSX2Pal
	CNOP	0,8
; <=---------------------------------------------------------=>
VDPD:
	MOVE.W	D2,FLASH(A3)
	SWAP	D2
	RTS
; <=---------------------------------------------------------=>
VDPE:					; Byte alto de VRAM
	IFD	U2TRV
	TRVLOG	$EE,D2			; (U2TRV) R#14
	ENDC
	MOVE.B	D2,D1
	AND.W	#$0007,D1
	SWAP	D1
	LSR.L	#2,D1
	ADD.L	#DIRVRAM,D1
	MOVE.L	D1,VRAM(A3)
	MOVE.L	A2,D1
	SUB.L	#DIRVRAM,D1
	AND.W	#$3FFF,D1
	LEA	([VRAM.W,A3],D1.W),A2
	MOVEQ	#0,D1
	SWAP	D2
	RTS
; <=---------------------------------------------------------=>
MVDPX:	MACRO
	MOVE.B	D2,\1(A3)
	SWAP	D2
	RTS
	ENDM
; <=---------------------------------------------------------=>
VDPF:	AND.B	#$0F,D2
	MVDPX	VDPREGL			; Registro de lectura.
VDP10:	MVDPX	VDPREGP			; Registro de paleta.
VDP11:	MVDPX	VDPREGE			; Registro de escritura.
; <=---------------------------------------------------------=>


;	-----------------------=>  VDP ($13)  Line Interrupt Line.
VDP13:
	IFD	TRACE
	TRVLOG	$13,D2
	ENDC
	MOVE.B	D2,VDPIntY(A3)		; Interrupci�n de scaning.

	MOVEQ	#0,D1
	MOVE.B	D2,D1
	SUB.B	VDPLinY(A3),D1		; HorLine = (Int Y)-(Lin Y)

	MOVE.W	D1,HorLine(A3)

	SWAP	D2
	RTS
;	-----------------------<=




; <=---------------------------------------------------------=>
VDP12mT:
	RSPLITCHK	VDPAdjust
	MOVE.B	D2,VDPAdjust(A3)
	SWAP	D2
	RTS
VDP12:
	IFD	BCR18
	BCLOG	4,D2,CurLine(A3),DVDP2(A3),VDPAdjust(A3)
	ENDC
	RSPLITCHK	VDPAdjust
	MOVE.B	D2,VDPAdjust(A3)

	MOVE.W	CurLine(A3),D1
	ADDQ.W	#1,D1
	OR.B	#$02,(TabRasCMDS,D1.W)		; Act. Adjust X
	MOVE.B	D2,(TabRasDATA+3,D1.W*8)	; VDP ($12)
	BRA	VDPR9Ev2			; (4.0) and the V9958's R#27/R#25/
						; R#26 (0 on MSX2); SWAP D2, RTS there.


	MOVE.B	D2,VDPAdjust(A3)
	AND.W	#$000F,D2

;;	MOVE.W	(AdjustBuf.w,PC,D2.W*4),COPPER2+10
;;	MOVE.W	(AdjustBuf.w,PC,D2.W*4),COPPER2b+10
;;	MOVE.B	(AdjustBuf+2.w,PC,D2.W*4),Ver2+3
;;	MOVE.B	(AdjustBuf+2.w,PC,D2.W*4),Ver2+7
;;	MOVE.B	(AdjustBuf+2.w,PC,D2.W*4),Ver2b+3
;;	MOVE.B	(AdjustBuf+2.w,PC,D2.W*4),Ver2b+7

;	MOVE.W	(AdjustBuf.w,PC,D2.W*4),AdjustX+10
;	MOVE.W	(AdjustBuf.w,PC,D2.W*4),$DFF102
;	MOVE.B	(AdjustBuf+2.w,PC,D2.W*4),VERPAN+3
;	MOVE.W	VERPAN+2,$DFF08E
;	MOVE.B	(AdjustBuf+2.w,PC,D2.W*4),VERPAN+7
;	MOVE.W	VERPAN+6,$DFF090

;;	MOVE.W	(AdjustBuf2.w,PC,D2.W*4),COPPER0+10
;;	MOVE.W	(AdjustBuf2.w,PC,D2.W*4),COPPER9+10
;;	MOVE.B	(AdjustBuf2+2.w,PC,D2.W*4),Ver0+3
;;	MOVE.B	(AdjustBuf2+3.w,PC,D2.W*4),Ver0+7
;;	MOVE.B	(AdjustBuf2+2.w,PC,D2.W*4),Ver9+3
;;	MOVE.B	(AdjustBuf2+3.w,PC,D2.W*4),Ver9+7

	BTST	#1,DVDP8(A3)
	BNE	VDP8CON2

	MOVE.L	(AdjustSpr.w,PC,D2.W*4),D1
	BRA	SPR2On


AdjustSpr:
	DC.W	INISPR2*$100+$50,FINSPR2*$100+$82	;  0
	DC.W	INISPR2*$100+$4F,FINSPR2*$100+$83	; -1
	DC.W	INISPR2*$100+$4F,FINSPR2*$100+$82	; -2
	DC.W	INISPR2*$100+$4E,FINSPR2*$100+$83	; -3
	DC.W	INISPR2*$100+$4E,FINSPR2*$100+$82	; -4
	DC.W	INISPR2*$100+$4D,FINSPR2*$100+$83	; -5
	DC.W	INISPR2*$100+$4D,FINSPR2*$100+$82	; -6
	DC.W	INISPR2*$100+$4C,FINSPR2*$100+$83	; -7
	DC.W	INISPR2*$100+$54,FINSPR2*$100+$82	;  8
	DC.W	INISPR2*$100+$53,FINSPR2*$100+$83	;  7
	DC.W	INISPR2*$100+$53,FINSPR2*$100+$82	;  6
	DC.W	INISPR2*$100+$52,FINSPR2*$100+$83	;  5
	DC.W	INISPR2*$100+$52,FINSPR2*$100+$82	;  4
	DC.W	INISPR2*$100+$51,FINSPR2*$100+$83	;  3
	DC.W	INISPR2*$100+$51,FINSPR2*$100+$82	;  2
	DC.W	INISPR2*$100+$50,FINSPR2*$100+$83	;  1
; (5.8.2) YJK: + 4 (AdjustBuf's second half).
	DC.W	INISPR2*$100+$52,FINSPR2*$100+$82	;  0: +4
	DC.W	INISPR2*$100+$51,FINSPR2*$100+$83	;  1: +3
	DC.W	INISPR2*$100+$51,FINSPR2*$100+$82	;  2: +2
	DC.W	INISPR2*$100+$50,FINSPR2*$100+$83	;  3: +1
	DC.W	INISPR2*$100+$50,FINSPR2*$100+$82	;  4: 0
	DC.W	INISPR2*$100+$4F,FINSPR2*$100+$83	;  5: -1
	DC.W	INISPR2*$100+$4F,FINSPR2*$100+$82	;  6: -2
	DC.W	INISPR2*$100+$4E,FINSPR2*$100+$83	;  7: -3
	DC.W	INISPR2*$100+$56,FINSPR2*$100+$82	;  8: +12
	DC.W	INISPR2*$100+$55,FINSPR2*$100+$83	;  9: +11
	DC.W	INISPR2*$100+$55,FINSPR2*$100+$82	; 10: +10
	DC.W	INISPR2*$100+$54,FINSPR2*$100+$83	; 11: +9
	DC.W	INISPR2*$100+$54,FINSPR2*$100+$82	; 12: +8
	DC.W	INISPR2*$100+$53,FINSPR2*$100+$83	; 13: +7
	DC.W	INISPR2*$100+$53,FINSPR2*$100+$82	; 14: +6
	DC.W	INISPR2*$100+$52,FINSPR2*$100+$83	; 15: +5

; (4.0) The beam-timed R#23/R#2 handlers of SCREEN 5-8 (VDP17m5, m7, m8:
; a BPL1MOD jump written at the Amiga line the beam was in, and page-end
; entries in TabCop5, which the copper never runs) were unreachable: every
; mode installs VDP17 below, which records the write as an event at the
; MSX line (TabRasCMDS/TabRasDATA) and ActCopperLine builds it into the
; per-line copper list (AcCoRutGBY5-8). Removed; Docs/bitmap_line_events.md.

;	-----------------------=>  VDP ($17)  Hardware Vertical Scroll
VDP17:
	RSPLITCHK	VDPLinY
	MOVE.B	D2,VDPLinY(A3)			; Registro de Scroll.

	MOVEQ	#0,D1
	MOVE.B	VDPIntY(A3),D1
	SUB.B	D2,D1			; HorLine = (Int Y)-(Lin Y)
	MOVE.W	D1,HorLine(A3)


	MOVE.W	DesLinY(A3),D1
	CMP.W	CurLine(A3),D1
	BGE.S	VDP17Con0
	OR.B	#$01,(TabRasCMDS.L,D1.W)	; Activa Desbor. anterior
VDP17Con0:


	MOVE.W	CurLine(A3),D1
	ADDQ.W	#1,D1
	OR.B	#$01,(TabRasCMDS,D1.W)		; Act. Scroll Y
	MOVE.B	D2,(TabRasDATA+4,D1.W*8)	; VDP ($17)
	MOVE.B	DVDP2(A3),(TabRasDATA+1,D1.W*8)	; VDP (2)


	MOVEQ	#0,D1
	SUB.B	D2,D1
	CMP.W	CurLine(A3),D1
	BLE.S	VDP17Con1
	MOVE.B	D2,(TabRasDATA+4,D1.W*8)	; VDP ($17)
	MOVE.B	DVDP2(A3),(TabRasDATA+1,D1.W*8)	; VDP (2)
	MOVE.W	D1,DesLinY(A3)
	SWAP	D2
	RTS
VDP17Con1:
	ST	DesLinY+1(A3)
	SWAP	D2
	RTS

;	-----------------------<=

; -=-=-=-=-=-=-=-=-=-=-=-=-

; <=---------------------------------------------------------=>

	CNOP	0,8
ModoChg6a0:
ActPlanos6:
ModoChg8a0:
ActPlanos8:
	RTS

; <=---------------------------------------------------------=>

SIZEX=512/8	; Bytes horizontales.	(Siempre pares)
SIZEY=512	; Lineas verticales

	CNOP	0,8
ModoChg5Dat:
	DC.L	((SIZEX*SIZEY)/2)-1
	DC.L	SCR0+(SIZEX*SIZEY*0)
	DC.L	SCR0+(SIZEX*SIZEY*1)
	DC.L	SCR0+(SIZEX*SIZEY*2)
	DC.L	DIRVRAM
	DC.L	SCR0+(SIZEX*SIZEY*3)

; <=---------------------------------------------------------=>

	CNOP	0,8
ModoChg5a0:
	SF	Chg7
	BRA.S	ModChg57
ModoChg7a0:
	ST	Chg7			; (4.3) SCREEN 7: the bands to VRAM via VMAP.
ModChg57:
	TST.B	DirPrefs+$6B		; Refresh 100% Graphics.
	BNE.S	ModChg50Con
	RTS
ModChg50Con:
	IFND	CMDKEEP
	SF	CmdAny			; (4.0) cleared on leaving SCREEN 5, as
	ENDC
	TST.B	Pl5Dirty		; VRAM = planes unless a VDP command drew
	BNE.S	ModChg5Go		; in them (OUT98A writes both).
	RTS
ModChg5Go:
	IFND	NOMC5WAIT		; (test builds: -DNOMC5WAIT, as 5.2)
	BTST	#6,$DFF002		; (5.3) The planes as the VDP command's last
MC5BltW:BTST	#6,$DFF002		; blit leaves them: on a fast CPU (PiStorm)
	BNE.S	MC5BltW			; it can still run here (RTG flush).
	ENDC
	IFD	BANDCHK
	BCLOG	2,#0,Pl5Band,Pl5Band+2,Pl5Band+4
	ENDC
	SF	Pl5Dirty

	NOINT
	MOVEM.L	D0-D7/A0-A2/A4-A5,BUFER(A3)

	CLR.W	Pl5BI			; (4.0) Only the bands commands drew in
P5Band:	MOVEQ	#0,D0			; (Pl5Band, 16 MSX lines = 8 plane
	MOVE.W	Pl5BI,D0		; lines each; a bit-field offset is
	BFTST	Pl5Band{D0:1}		; the whole long.)
	IFD	BANDCHK
	SNE	BcMk
	ELSE
	BEQ	P5BandN
	ENDC
	TST.B	PlMode			; (4.0) Wide layouts: the band from
	BEQ.S	P5BandN0		; AmiMSX_V9958_v4.asm (back at P5BandN;
	JMP	P4W_BAND		; no second call level on the Restas A7).
P5BandN0:
	TST.B	Chg7			; (4.3) SCREEN 7: P7Band.
	BNE	P7Band
	MOVEM.L	ModoChg5Dat(PC),D7/A0/A1/A2/A4/A5
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	MULU.W	#8*SIZEX,D1		; plane offset
	ADDA.L	D1,A0
	ADDA.L	D1,A1
	ADDA.L	D1,A2
	ADDA.L	D1,A5
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	MULU.W	#8*SIZEX*4,D1		; VRAM offset
	ADDA.L	D1,A4
	MOVE.L	#(8*SIZEX/2)-1,D7	; 8 plane lines of 32 words
	IFD	BANDCHK
	MOVE.L	A4,BcA4
	BCSUM
	MOVE.L	BcSum,BcSum0
	ENDC

P4_BUC:					; (4.0) Table-driven (P2CTab): 4 lookups
	MOVE.W	(A0)+,D0		; per 8 pixels, not 32 bit shifts.
	MOVE.W	(A1)+,D1
	MOVE.W	(A2)+,D2
	MOVE.W	(A5)+,D3
	MOVE.W	D0,D6			; Pixels 0-7: the planes' high bytes.
	LSR.W	#8,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D4
	MOVE.W	D1,D6
	LSR.W	#8,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	ADD.L	D5,D5
	OR.L	D5,D4
	MOVE.W	D2,D6
	LSR.W	#8,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	LSL.L	#2,D5
	OR.L	D5,D4
	MOVE.W	D3,D6
	LSR.W	#8,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	LSL.L	#3,D5
	OR.L	D5,D4
	MOVE.L	D4,(A4)+
	MOVEQ	#0,D6			; Pixels 8-15: the low bytes.
	MOVE.B	D0,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D4
	MOVE.B	D1,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	ADD.L	D5,D5
	OR.L	D5,D4
	MOVE.B	D2,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	LSL.L	#2,D5
	OR.L	D5,D4
	MOVE.B	D3,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	LSL.L	#3,D5
	OR.L	D5,D4
	MOVE.L	D4,(A4)+

	DBF	D7,P4_BUC
	IFD	BANDCHK
	BCSUM
	TST.B	BcMk
	BNE	BcOk
	MOVE.L	D0,BcSv+8
	MOVE.L	BcSum,D0
	CMP.L	BcSum0,D0
	MOVEM.L	BcSv+8,D0		; (MOVEM keeps the flags)
	BEQ	BcOk
	ADDQ.L	#1,BcBad
	BCLOG	3,Pl5BI+1,BcBad+2,BcSum0+2,BcSum+2
	ADDQ.B	#1,BcFrzN		; (freeze after 16 bad bands)
	CMP.B	#16,BcFrzN
	BCS	BcOk
	ST	BcFrz
BcOk:
	ENDC

P5BandN:
	ADDQ.W	#1,Pl5BI
	CMP.W	#64,Pl5BI
	BNE	P5Band
	SF	Chg7
	CLR.L	Pl5Band
	CLR.L	Pl5Band+4

	MOVEM.L	BUFER(A3),D0-D7/A0-A2/A4-A5
	SIINT

	RTS



; <=---------------------------------------------------------=>

	CNOP	0,8
ActPlanos5:
	SF	Act7
	BRA.S	ActPla57
ActPlanos7:
	ST	Act7			; (4.3) SCREEN 7: VRAM via VMAP (PU7_BUC).
ActPla57:
	TST.B	DirPrefs+$6B		; Refresh 100% Graphics.
	BNE.S	ActPla7Con
	RTS
ActPla7Con:

	NOINT
	MOVEM.L	D0-D7/A0-A2/A4-A5,BUFER(A3)
	MOVE.L	A6,ActPA6
	TST.B	V5All			; All of VRAM (start, after SCREEN 6/8)...
	BNE	ActPlaAll
	SUB.L	A6,A6			; ...or the 1 KB blocks written since.
ActPlaBlk:
	CMP.W	#128,A6
	BCC	ActPlaFin
	TST.B	(VBlk5.L,A6.W)
	BEQ.S	ActPlaNx
	SF	(VBlk5.L,A6.W)
	CMP.W	SCRTBLo,A6		; (SCREENT only for its page's blocks.)
	BCS.S	ActPlaNoT
	CMP.W	SCRTBHi,A6
	BCC.S	ActPlaNoT
	ST	SCRTDirty
ActPlaNoT:
	TST.B	PlMode			; (4.0) Wide layouts: AmiMSX_V9958_v4.asm.
	BEQ.S	ActPlaBlkN
	JMP	ActPlaBlkW
ActPlaBlkN:
	TST.B	Act7
	BNE	ActPla7Blk
	MOVE.L	A6,D7
	LSL.L	#8,D7			; 256 plane bytes per 1 KB of VRAM.
	LEA	(SCR0.L,D7.L),A0
	LEA	(SCR0+(SIZEX*SIZEY*1),D7.L),A1
	LEA	(SCR0+(SIZEX*SIZEY*2),D7.L),A2
	LEA	(SCR0+(SIZEX*SIZEY*3),D7.L),A5
	LSL.L	#2,D7
	LEA	(DIRVRAM.L,D7.L),A4
	MOVE.W	#(1024/8)-1,D7
	MOVE.L	#ActPlaNx,ActPRet
	BRA.S	PU4_BUC
ActPlaNx:
	ADDQ.W	#1,A6
	BRA	ActPlaBlk
ActPlaAll:
	SF	V5All
	ST	SCRTDirty
	LEA	VBlk5,A0
	MOVEQ	#(128/4)-1,D7
	TST.B	PlMode			; (4.0) Wide layouts: every block
	BEQ.S	ActPlaClr		; through ActPlaBlkW.
ActPlaSet:
	MOVE.L	#-1,(A0)+
	DBF	D7,ActPlaSet
	SUB.L	A6,A6
	BRA	ActPlaBlk
ActPlaClr:
	CLR.L	(A0)+
	DBF	D7,ActPlaClr
	MOVEM.L	ModoChg5Dat(PC),D7/A0/A1/A2/A4/A5
	MOVE.L	#ActPlaFin,ActPRet
	TST.B	Act7			; (4.3) SCREEN 7: all of the logical
	BNE	PU7_BUC			; VRAM (A4 = bank 0, 4 bytes a step).

PU4_BUC:				; (4.0) Table-driven (C2PTab): 4 lookups
	MOVEQ	#0,D6			; per 8 pixels, not 32 bit shifts.
	MOVE.B	(A4)+,D6		; Pixels 0-7 (VRAM bytes 0-3) -> D4,
	MOVE.L	(C2PTab,PC,D6.W*4),D4	; plane p in byte p (bits 8p+7..8p).
	LSL.L	#6,D4
	MOVE.B	(A4)+,D6
	MOVE.L	(C2PTab,PC,D6.W*4),D5
	LSL.L	#4,D5
	OR.L	D5,D4
	MOVE.B	(A4)+,D6
	MOVE.L	(C2PTab,PC,D6.W*4),D5
	ADD.L	D5,D5
	ADD.L	D5,D5
	OR.L	D5,D4
	MOVE.B	(A4)+,D6
	OR.L	(C2PTab,PC,D6.W*4),D4
	MOVE.B	(A4)+,D6		; Pixels 8-15 (bytes 4-7) -> D5.
	MOVE.L	(C2PTab,PC,D6.W*4),D5
	LSL.L	#6,D5
	MOVE.B	(A4)+,D6
	MOVE.L	(C2PTab,PC,D6.W*4),D3
	LSL.L	#4,D3
	OR.L	D3,D5
	MOVE.B	(A4)+,D6
	MOVE.L	(C2PTab,PC,D6.W*4),D3
	ADD.L	D3,D3
	ADD.L	D3,D3
	OR.L	D3,D5
	MOVE.B	(A4)+,D6
	OR.L	(C2PTab,PC,D6.W*4),D5
	MOVE.W	D4,D0			; Plane words: pixels 0-7 high byte,
	LSL.W	#8,D0			; 8-15 low byte.
	MOVE.B	D5,D0
	MOVE.W	D0,(A0)+
	LSR.L	#8,D4
	LSR.L	#8,D5
	MOVE.W	D4,D0
	LSL.W	#8,D0
	MOVE.B	D5,D0
	MOVE.W	D0,(A1)+
	LSR.L	#8,D4
	LSR.L	#8,D5
	MOVE.W	D4,D0
	LSL.W	#8,D0
	MOVE.B	D5,D0
	MOVE.W	D0,(A2)+
	LSR.L	#8,D4
	LSR.L	#8,D5
	MOVE.W	D4,D0
	LSL.W	#8,D0
	MOVE.B	D5,D0
	MOVE.W	D0,(A5)+
	DBF	D7,PU4_BUC
	JMP	([ActPRet.L])		; (No BSR here: one call level.)
ActPlaFin:
	SF	Act7
	MOVE.L	ActPA6,A6
	MOVEM.L	BUFER(A3),D0-D7/A0-A2/A4-A5
	SIINT

	RTS
ActPA6:		DC.L	0
ActPRet:	DC.L	0
Act7:		DC.B	0		; (4.3) ActPlanos7 running.
Chg7:		DC.B	0		; (4.3) ModoChg7a0 running.
	EVEN

; (4.3) SCREEN 7, 1 KB physical block A6 written since (VBlk5): its 2 KB
; of logical VRAM, the even bytes in bank 0 (block A6 & 63) and the odd
; ones in bank 1, into the planes (512 bytes of each).
ActPla7Blk:
	MOVE.L	A6,D7
	AND.L	#63,D7
	LSL.L	#8,D7
	ADD.L	D7,D7			; Plane bytes: 512 per block.
	LEA	(SCR0.L,D7.L),A0
	LEA	(SCR0+(SIZEX*SIZEY*1),D7.L),A1
	LEA	(SCR0+(SIZEX*SIZEY*2),D7.L),A2
	LEA	(SCR0+(SIZEX*SIZEY*3),D7.L),A5
	ADD.L	D7,D7			; Bank 0: 1 KB per block.
	LEA	(DIRVRAM.L,D7.L),A4
	MOVE.W	#(2048/8)-1,D7
	MOVE.L	#ActPlaNx,ActPRet

; (4.3) PU4_BUC for SCREEN 7: 8 logical bytes (16 pixels) from the two
; banks, A4 = the bank 0 byte of the first (VMAP). Back at ActPRet.
PU7_BUC:
	MOVEQ	#0,D6
	MOVE.B	(A4),D6			; Logical bytes 0-3 (e0 o0 e1 o1) -> D4.
	MOVE.L	(C2PTab,PC,D6.W*4),D4
	LSL.L	#6,D4
	MOVE.B	($10000,A4),D6
	MOVE.L	(C2PTab,PC,D6.W*4),D5
	LSL.L	#4,D5
	OR.L	D5,D4
	MOVE.B	(1,A4),D6
	MOVE.L	(C2PTab,PC,D6.W*4),D5
	ADD.L	D5,D5
	ADD.L	D5,D5
	OR.L	D5,D4
	MOVE.B	($10001,A4),D6
	OR.L	(C2PTab,PC,D6.W*4),D4
	MOVE.B	(2,A4),D6		; Logical bytes 4-7 (e2 o2 e3 o3) -> D5.
	MOVE.L	(C2PTab,PC,D6.W*4),D5
	LSL.L	#6,D5
	MOVE.B	($10002,A4),D6
	MOVE.L	(C2PTab,PC,D6.W*4),D3
	LSL.L	#4,D3
	OR.L	D3,D5
	MOVE.B	(3,A4),D6
	MOVE.L	(C2PTab,PC,D6.W*4),D3
	ADD.L	D3,D3
	ADD.L	D3,D3
	OR.L	D3,D5
	MOVE.B	($10003,A4),D6
	OR.L	(C2PTab,PC,D6.W*4),D5
	ADDQ.L	#4,A4
	MOVE.W	D4,D0
	LSL.W	#8,D0
	MOVE.B	D5,D0
	MOVE.W	D0,(A0)+
	LSR.L	#8,D4
	LSR.L	#8,D5
	MOVE.W	D4,D0
	LSL.W	#8,D0
	MOVE.B	D5,D0
	MOVE.W	D0,(A1)+
	LSR.L	#8,D4
	LSR.L	#8,D5
	MOVE.W	D4,D0
	LSL.W	#8,D0
	MOVE.B	D5,D0
	MOVE.W	D0,(A2)+
	LSR.L	#8,D4
	LSR.L	#8,D5
	MOVE.W	D4,D0
	LSL.W	#8,D0
	MOVE.B	D5,D0
	MOVE.W	D0,(A5)+
	DBF	D7,PU7_BUC
	JMP	([ActPRet.L])

; (4.3) ModoChg7a0's band Pl5BI (D0): 8 SCREEN 7 lines, 2 KB of logical
; VRAM, from the planes to the two banks (bank 0 at band * 1 KB), then
; the same bytes into SPRSH. Back at P5BandN.
P7Band:
	MOVEM.L	ModoChg5Dat(PC),D7/A0/A1/A2/A4/A5
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	MULU.W	#8*SIZEX,D1		; plane offset
	ADDA.L	D1,A0
	ADDA.L	D1,A1
	ADDA.L	D1,A2
	ADDA.L	D1,A5
	ADD.L	D1,D1			; bank 0 offset: band * 1 KB
	ADDA.L	D1,A4
	MOVE.L	#(8*SIZEX/2)-1,D7
P7_BUC:
	MOVE.W	(A0)+,D0
	MOVE.W	(A1)+,D1
	MOVE.W	(A2)+,D2
	MOVE.W	(A5)+,D3
	MOVE.W	D0,D6			; Pixels 0-7: the planes' high bytes.
	LSR.W	#8,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D4
	MOVE.W	D1,D6
	LSR.W	#8,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	ADD.L	D5,D5
	OR.L	D5,D4
	MOVE.W	D2,D6
	LSR.W	#8,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	LSL.L	#2,D5
	OR.L	D5,D4
	MOVE.W	D3,D6
	LSR.W	#8,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	LSL.L	#3,D5
	OR.L	D5,D4
	ROL.L	#8,D4			; Logical bytes 0-3: e0 o0 e1 o1.
	MOVE.B	D4,(A4)
	ROL.L	#8,D4
	MOVE.B	D4,($10000,A4)
	ROL.L	#8,D4
	MOVE.B	D4,(1,A4)
	ROL.L	#8,D4
	MOVE.B	D4,($10001,A4)
	MOVEQ	#0,D6			; Pixels 8-15: the low bytes.
	MOVE.B	D0,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D4
	MOVE.B	D1,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	ADD.L	D5,D5
	OR.L	D5,D4
	MOVE.B	D2,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	LSL.L	#2,D5
	OR.L	D5,D4
	MOVE.B	D3,D6
	MOVE.L	(P2CTab,PC,D6.W*4),D5
	LSL.L	#3,D5
	OR.L	D5,D4
	ROL.L	#8,D4			; Logical bytes 4-7: e2 o2 e3 o3.
	MOVE.B	D4,(2,A4)
	ROL.L	#8,D4
	MOVE.B	D4,($10002,A4)
	ROL.L	#8,D4
	MOVE.B	D4,(3,A4)
	ROL.L	#8,D4
	MOVE.B	D4,($10003,A4)
	ADDQ.L	#4,A4
	DBF	D7,P7_BUC
	MOVEQ	#0,D0			; The band's 2 KB into SPRSH.
	MOVE.W	Pl5BI,D0
	MOVEQ	#11,D1
	LSL.L	D1,D0			; logical start: band * 2 KB
	LEA	(SPRSH.L,D0.L),A1
	LSR.L	#1,D0
	LEA	(DIRVRAM.L,D0.L),A0
	MOVE.W	#1024-1,D7
P7BSh:	MOVE.B	(A0),(A1)+
	MOVE.B	($10000,A0),(A1)+
	ADDQ.L	#1,A0
	DBF	D7,P7BSh
	BRA	P5BandN
; (4.0) SCREEN 5/7 plane conversion tables. P2CTab: a plane byte (8
; pixels, bit 7 first) -> bit 0 of each pixel's nibble in a VRAM long (pixel
; i at bits 31-4i..28-4i); shifted by the plane number. C2PTab: a VRAM byte
; (2 pixels) -> per plane p, its 2 bits (left pixel first) at bits 8p+1..8p.
	CNOP	0,4
P2CTab:
P2CB	SET	0
	REPT	256
	DC.L	(((P2CB>>7)&1)<<28)|(((P2CB>>6)&1)<<24)|(((P2CB>>5)&1)<<20)|(((P2CB>>4)&1)<<16)|(((P2CB>>3)&1)<<12)|(((P2CB>>2)&1)<<8)|(((P2CB>>1)&1)<<4)|(P2CB&1)
P2CB	SET	P2CB+1
	ENDR
C2PTab:
C2PV	SET	0
	REPT	256
	DC.L	((((C2PV>>4)&1)<<1)|(C2PV&1))|(((((C2PV>>5)&1)<<1)|((C2PV>>1)&1))<<8)|(((((C2PV>>6)&1)<<1)|((C2PV>>2)&1))<<16)|(((((C2PV>>7)&1)<<1)|((C2PV>>3)&1))<<24)
C2PV	SET	C2PV+1
	ENDR
V5All:		DC.B	$FF		; SCR0 planes: convert all of VRAM.
Pl5Dirty:	DC.B	0		; SCR0 planes drawn by VDP commands.
	EVEN
Pl5Band:	DC.L	0,0		; (4.0) which 16-line bands (64)
P5CmdM:		DC.L	0,0		; (4.0) the running command's bands
CmdAny:		DC.B	0		; (4.0) a VDP command ran (any mode): the
					; 5 -> 4 cache decision (was Pl5Dirty)
	EVEN
Pl5BI:		DC.W	0
		EVEN

; <=---------------------------------------------------------=>

;  --------------------------------------------------------------------
; <********************************************************************>
;  --------------------------------------------------------------------

	CNOP	0,4
PRINT8ecs:
	MOVE.L	#COPPER8E,NEXTCOPP

	MOVEQ	#0,D1
	MOVE.B	VDPLINY(A3),D1
	MOVE.W	#255,D0
	SUB.W	D1,D0
	ADD.W	#INIPANT,D0
	MOVE.B	D0,COOR8E
	MOVE.B	D0,COOR8BE
	ADDQ.B	#1,COOR8BE
	MOVE.L	#$01A00000,COOR8E-4
	LSR.W	#4,D0
	LSR.W	#4,D0
	BEQ.S	BIEN8
	MOVE.L	#$FFDFFFFE,COOR8E-4
BIEN8:
	MOVE.B	DVDP2(A3),D0
	AND.W	#$0020,D0
	LSL.W	#3,D0
	OR.B	VDPLINY(A3),D0
	MULU	#32,D0
	ADD.L	#SCR0,D0
	MOVE.L	#(32*512),D1
	MOVE.W	#$E0,D3
	ADD.L	D1,D0
	MOVEQ	#1-1,D2
	LEA	PLANO8E,A1
	JSR	HACEPLANOS
	ADD.L	D1,D0
	MOVEQ	#2-1,D2
	JSR	HACEPLANOS
	ADD.L	D1,D0
	MOVEQ	#2-1,D2
	JSR	HACEPLANOS
	RTS

; -=-=-

	CNOP	0,8
PRINT8:	BSR	SprShChk		; (4.3) SPRSH up to date.
	MOVE.L	#COPPER8,D1		; No mover.
	TST.B	BMSOn			; (4.0) Pair split: the top mode's list.
	BEQ.S	PR8List
	MOVE.L	BMSList,D1
PR8List:
	MOVE.L	D1,NEXTCOPP
	MOVE.L	#SPRMODE6,RSPR(A3)

	BSR	Act_Adjust
	BTST	#3,DVDP9(A3)
	BEQ	NoInterlaz8

	MOVE.B	DVDP2(A3),D0		; Pone Bit-Panos en copper.
	AND.W	#$0020,D0
	LSL.W	#3,D0
	MOVE.B	VDPLinY(A3),D0

	MULU	#32,D0
	ADD.L	#SCR0,D0
	LEA	PLANO8+2,A0
	MOVE.L	#(32*512),D1

	MOVE.W	D0,4(A0)
	SWAP	D0
	MOVE.W	D0,(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,12(A0)
	SWAP	D0
	MOVE.W	D0,8(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,20(A0)
	SWAP	D0
	MOVE.W	D0,16(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,28(A0)
	SWAP	D0
	MOVE.W	D0,24(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,36(A0)
	SWAP	D0
	MOVE.W	D0,32(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,44(A0)
	SWAP	D0
	MOVE.W	D0,40(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,52(A0)
	SWAP	D0
	MOVE.W	D0,48(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,60(A0)
	SWAP	D0
	MOVE.W	D0,56(A0)
NoInterlaz8:
; -=-=-

	JSR	BMSEnd8				; (5.2) A pair regime that ended.
	JSR	P8AllChk			; (5.2) After another mode's render.
	JSR	Yjk8Frame			; (5.2) YJK: the planes' state.
	IFD	VWLOG
	VWLX	$FB,YjkOn8		; (debug)
	ENDC
	BSR	PasaPun8Bpl


	BRA	SPRMODE6

	RTS


; -------------------------------=> Actualiza VRAM PUN8 a BPL8 (realtime)
	CNOP	0,4
PasaPun8Bpl:
	IFND	NO_P8SKIP
	TST.B	P8GWrap			; (4.8) 255 voids: every stamp cleared,
	BEQ.S	P8NoWr			; the count from 1.
	SF	P8GWrap
	MOVE.B	#1,P8G
	LEA	P8Gen,A1
	MOVE.W	#4096/4-1,D0
P8GClr:	CLR.L	(A1)+
	DBF	D0,P8GClr
P8NoWr:	MOVE.L	#P8Copy0,D0
	SUB.L	#DirVRAM,D0
	MOVE.L	D0,P8Off0
	MOVE.L	#P8Copy1,D0
	SUB.L	#DirVRAM+$10000,D0
	MOVE.L	D0,P8Off1
	ENDC

	LEA	Scr0,A0
	LEA	PasPun8Fast,A2
	LEA	TablaPun8Bpl,A5
	LEA	DirVRAM,A6		; (4.3) Bank 0 (even logical bytes) in A6,
	MOVE.L	A3,P8SvA3		; bank 1 (odd) in A3 (VMAP).
	LEA	DirVRAM+$10000,A3

	LEA	Tab98,A4

	MOVE.W	#(32*512),D2
	MOVEQ	#(8*4),D3
	MOVE.W	#$0100,D6

	MOVE.W	#(($800*8)/4)-1,D5
PaPu8BpBuc1:
	TST.L	(A4)+
	BNE.S	PaPu8BpRut

	ADDQ	#4,A0
	LEA	16(A6),A6		; (4.3) 32 logical bytes: 16 a bank.
	LEA	16(A3),A3

	DBF	D5,PaPu8BpBuc1
	MOVE.L	P8SvA3,A3
	RTS

	CNOP	0,4
PaPu8BpRut:
	CLR.L	-4(A4)
	IFND	NO_P8SKIP
; (4.8) A marked block whose 32 bytes (16 a bank) are the ones last
; converted here, with no other conversion since (P8Gen = P8G), is already
; in the planes: skipped. Uridium 2 rewrites ~98% of its marked bytes
; with the same values every frame (HMMM strip, HMMV column).
	MOVE.B	P8G,D0
	CMP.B	(P8Gen.L,D5.W),D0
	BNE.S	P8New
	MOVE.L	P8Off0,D0
	MOVE.L	0(A6),D1
	CMP.L	0(A6,D0.L),D1
	BNE.S	P8Cp
	MOVE.L	4(A6),D1
	CMP.L	4(A6,D0.L),D1
	BNE.S	P8Cp
	MOVE.L	8(A6),D1
	CMP.L	8(A6,D0.L),D1
	BNE.S	P8Cp
	MOVE.L	12(A6),D1
	CMP.L	12(A6,D0.L),D1
	BNE.S	P8Cp
	MOVE.L	P8Off1,D0
	MOVE.L	0(A3),D1
	CMP.L	0(A3,D0.L),D1
	BNE.S	P8Cp
	MOVE.L	4(A3),D1
	CMP.L	4(A3,D0.L),D1
	BNE.S	P8Cp
	MOVE.L	8(A3),D1
	CMP.L	8(A3,D0.L),D1
	BNE.S	P8Cp
	MOVE.L	12(A3),D1
	CMP.L	12(A3,D0.L),D1
	BNE.S	P8Cp
	ADDQ	#4,A0			; Skipped.
	LEA	16(A6),A6
	LEA	16(A3),A3
	DBF	D5,PaPu8BpBuc1
	MOVE.L	P8SvA3,A3
	RTS
P8New:	MOVE.B	D0,(P8Gen.L,D5.W)
P8Cp:	MOVE.L	P8Off0,D0		; The bytes converted, kept.
	MOVE.L	0(A6),0(A6,D0.L)
	MOVE.L	4(A6),4(A6,D0.L)
	MOVE.L	8(A6),8(A6,D0.L)
	MOVE.L	12(A6),12(A6,D0.L)
	MOVE.L	P8Off1,D0
	MOVE.L	0(A3),0(A3,D0.L)
	MOVE.L	4(A3),4(A3,D0.L)
	MOVE.L	8(A3),8(A3,D0.L)
	MOVE.L	12(A3),12(A3,D0.L)
	ENDC

	TST.B	YjkOn8			; (5.2) YJK: the block converted first,
	BEQ.S	P8YjN			; A6/A3 on the result.
	JSR	YjkBlk8
P8YjN:
	MOVE.W	#(4)-1,D4
	MOVEQ	#0,D7
PaPu8BpBuc:
	MOVE.B	(A6)+,D7
	MOVE.L	(A5,D7.W*8),D0
	MOVE.L	4(A5,D7.W*8),D1

PaPuMac:MACRO
	ADD.W	D6,D7
	MOVE.B	(A6)+,D7
	BEQ.S	\@EsCero
	OR.L	(A5,D7.W*8),D0
	OR.L	4(A5,D7.W*8),D1
\@EsCero:
	ENDM
PaPuMa8:MACRO				; (4.3) PaPuMac from bank \1 (VMAP).
	ADD.W	D6,D7
	MOVE.B	(\1)+,D7
	BEQ.S	\@EsCero
	OR.L	(A5,D7.W*8),D0
	OR.L	4(A5,D7.W*8),D1
\@EsCero:
	ENDM

	PaPuMa8	A3			; Logical bytes 1-7: odd from bank 1,
	PaPuMa8	A6			; even from bank 0.
	PaPuMa8	A3
	PaPuMa8	A6
	PaPuMa8	A3
	PaPuMa8	A6
	PaPuMa8	A3

	MOVEQ	#0,D7


	MOVE.B	D0,(A2)+
	LSR.W	#8,D0
	MOVE.B	D0,4-1(A2)
	SWAP	D0
	MOVE.B	D0,8-1(A2)
	LSR.W	#8,D0
	MOVE.B	D0,12-1(A2)

	MOVE.B	D1,16-1(A2)
	LSR.W	#8,D1
	MOVE.B	D1,20-1(A2)
	SWAP	D1
	MOVE.B	D1,24-1(A2)
	LSR.W	#8,D1
	MOVE.B	D1,28-1(A2)

	DBF	D4,PaPu8BpBuc
	TST.B	YjkOn8			; (5.2) YJK: back on the banks.
	BEQ.S	P8YjM
	MOVE.L	YjkSv6,A6
	MOVE.L	YjkSv3,A3
P8YjM:

	IFD	P8NOCHIP		; (experiment: the chip writes' cost)
	ADDQ.L	#4,A0
	SUBQ.L	#4,A2
	ELSE
	IFD	P8STAT
	ADDQ.L	#8,PerfRec+32
	MOVE.L	-4(A2),D0
	CMP.L	(A0),D0
	BNE.S	P8SW0
	ADDQ.L	#1,PerfRec+36
P8SW0:	MOVE.L	D0,(A0)+
	LEA	-4(A0,D2.W),A1
	MOVE.L	(A2)+,D0
	CMP.L	(A1),D0
	BNE.S	P8SW1
	ADDQ.L	#1,PerfRec+36
P8SW1:	MOVE.L	D0,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,D0
	CMP.L	(A1),D0
	BNE.S	P8SW2
	ADDQ.L	#1,PerfRec+36
P8SW2:	MOVE.L	D0,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,D0
	CMP.L	(A1),D0
	BNE.S	P8SW3
	ADDQ.L	#1,PerfRec+36
P8SW3:	MOVE.L	D0,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,D0
	CMP.L	(A1),D0
	BNE.S	P8SW4
	ADDQ.L	#1,PerfRec+36
P8SW4:	MOVE.L	D0,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,D0
	CMP.L	(A1),D0
	BNE.S	P8SW5
	ADDQ.L	#1,PerfRec+36
P8SW5:	MOVE.L	D0,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,D0
	CMP.L	(A1),D0
	BNE.S	P8SW6
	ADDQ.L	#1,PerfRec+36
P8SW6:	MOVE.L	D0,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,D0
	CMP.L	(A1),D0
	BNE.S	P8SW7
	ADDQ.L	#1,PerfRec+36
P8SW7:	MOVE.L	D0,(A1)
	SUB.W	D3,A2
	ELSE
	MOVE.L	-4(A2),(A0)+
	LEA	-4(A0,D2.W),A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)

	SUB.W	D3,A2
	ENDC
	ENDC

	DBF	D5,PaPu8BpBuc1
	MOVE.L	P8SvA3,A3
	RTS

	CNOP	0,16
PasPun8Fast:	DS.L	8
P8SvA3:		DC.L	0
	IFND	NO_P8SKIP
P8Off0:		DC.L	0		; P8Copy0 - bank 0, P8Copy1 - bank 1
P8Off1:		DC.L	0
P8G:		DC.B	1		; the stamp now (P8INV)
P8GWrap:	DC.B	0
		EVEN
	ENDC

; (4.4) SprShChk: SPRSH is the logical view of VRAM that the sprite code
; reads in G6/G7. The port writes (OUT98A7, OUT98B, OUT98XM8) and SCREEN 7's
; bands keep it; SCREEN 8's VDP commands write VRAM only and mark the 1 KB
; logical blocks they write in SprStale. Here the stale blocks under the
; sprite tables come from VRAM: colours and attributes (R#5/R#11, 1.5 KB
; around them), the patterns (R#6, 2 KB) and, with "sprites a frame late"
; (DirPrefs+$64), the previous frame's. SprShSt (set on entering G6/G7,
; where anything may have changed) marks every block first. Uridium 2 swaps
; its attribute table every frame (R#5 F7h/FFh); 4.3 copied all 3.5 KB at
; each swap. A3 = REGS. Keeps every register; a leaf (the mode handlers
; call it, with A7 the Restas table).
SPRBLK:	MACRO				; D0 = logical start, D1.W = bytes.
	AND.L	#$1FFFF,D0		; Uses D2, D3, A0, A1.
	MOVEQ	#0,D2
	MOVE.W	D1,D2
	ADD.L	D0,D2
	SUBQ.L	#1,D2
	LSR.L	#8,D0
	LSR.L	#2,D0			; first block
	LSR.L	#8,D2
	LSR.L	#2,D2			; last (past 127: wraps to 0)
\@b:	MOVE.L	D0,D3
	AND.W	#127,D3
	TST.B	(SprStale.L,D3.W)
	BEQ.S	\@n
	SF	(SprStale.L,D3.W)
	MOVE.L	D3,D1
	LSL.L	#8,D1
	ADD.L	D1,D1			; block x 512: its bytes in each bank,
	LEA	(DIRVRAM.L,D1.L),A0
	ADD.L	D1,D1			; x 1024: its logical start.
	LEA	(SPRSH.L,D1.L),A1
	MOVE.W	#512-1,D1
\@c:	MOVE.B	(A0)+,(A1)+
	MOVE.B	($FFFF,A0),(A1)+
	DBF	D1,\@c
\@n:	ADDQ.L	#1,D0
	CMP.L	D2,D0
	BLS.S	\@b
	ENDM
	CNOP	0,4
SprShChk:
	MOVEM.L	D0-D3/A0-A1,SprShSv
	TST.B	SprShSt
	BEQ.S	SprShC1
	SF	SprShSt
	LEA	SprStale,A0
	MOVEQ	#128/4-1,D0
SprShA:	MOVE.L	#-1,(A0)+
	DBF	D0,SprShA
SprShC1:MOVE.L	PVDP5(A3),D0
	SUB.L	#$400,D0
	MOVE.W	#$600,D1
	SPRBLK
	MOVE.L	PVDP6(A3),D0
	MOVE.W	#$800,D1
	SPRBLK
	TST.B	DirPrefs+$64
	BEQ	SprShR1
	MOVEQ	#0,D0
	MOVE.W	AntVDP5,D0
	AND.W	#$03FC,D0
	LSL.L	#7,D0
	SUB.L	#$400,D0
	MOVE.W	#$600,D1
	SPRBLK
	MOVE.L	AntPVDP6,D0
	MOVE.W	#$800,D1
	SPRBLK
SprShR1:
	MOVEM.L	SprShSv,D0-D3/A0-A1
	RTS
SprShSv:	DS.L	6
SprStale:	DCB.B	128,$FF		; (4.4) SPRSH's stale 1 KB blocks.
SprVB:		DC.L	DIRVRAM		; (4.3) The sprite code's VRAM: SPRSH in G6/G7.

; -------------------------------<=


; -------------------------------<=
; -------------------------------<=

	CNOP	0,8
VDP2Escr8:
	MOVEM.L	D0-D7/A0-A6,BUFER(A3)

	MOVE.B	D2,DVDPREG(A3)
	SF	V8CAct		; (4.4) A new command: no HMMC/LMMC bytes.

	LSR.B	#4,D2

	CMP.B	#$0D,D2		; HMMM
	BEQ.S	COPIA8

	CMP.B	#$09,D2		; LMMM
	BEQ.S	COPIA8


	CMP.B	#$0C,D2		; HMMV
	BEQ	COPYVDP8

	CMP.B	#$08,D2		; LMMV
	BEQ	COPYVDP8

	CMP.B	#$0E,D2		; (4.4) YMMM
	BNE.S	V8J1
	JMP	YMMM8
V8J1:
	CMP.B	#$05,D2		; (4.4) PSET
	BNE.S	V8J2
	JMP	PSET8
V8J2:
	CMP.B	#$07,D2		; (4.4) LINE
	BNE.S	V8J3
	JMP	LINE8
V8J3:
	CMP.B	#$0F,D2		; (4.4) HMMC
	BNE.S	V8J4
	JMP	CPU8
V8J4:
	CMP.B	#$0B,D2		; (4.4) LMMC
	BNE.S	V8J5
	JMP	CPU8
V8J5:

	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	JMP	Torna8

; (4.3) HMMM/LMMM (COPIA8) and HMMV/LMMV (COPYVDP8) in SCREEN 8: VRAM
; through VMAP (bank 0 even, bank 1 odd), DIX/DIY, and the logical op of
; LMMM/LMMV (HMMM/HMMV move bytes: IMP). Before 4.3: linear VRAM, always
; rightwards and downwards, LMMV as IMP. The rows are logical, 256 bytes;
; NX 1-256 (0: 256), NY 1-512 (0: 512) as before. The dirty flags (TAB98,
; logical, for PasaPun8Bpl and BMSConv8; VBlk5, physical, for the SCREEN 5
; planes) are set per row, and SPRSH (the sprites' view) is refreshed at
; the next frame (SprShSt). No stack: A7 is the Restas table.
	CNOP	0,8
COPIA8:
	MOVE.W	DVDPSY(A3),D7		; D7: the source row's start.
	MULU	#256,D7
	ADD.W	DVDPSX(A3),D7
	MOVEQ	#0,D6			; Source: VRAM.
	MOVE.B	DVDPREG(A3),D3
	AND.W	#$000F,D3		; LMMM: the op; HMMM: IMP.
	CMP.B	#$09,D2
	BEQ.S	V8Go
	MOVEQ	#0,D3
	BRA.S	V8Go

COPYVDP8:
	MOVEQ	#4,D6			; Source: the colour (R#44).
	MOVE.B	DVDPREG(A3),D3
	AND.W	#$000F,D3		; LMMV: the op; HMMV: IMP.
	CMP.B	#$08,D2
	BEQ.S	V8Go
	MOVEQ	#0,D3

V8Go:	MOVE.W	D3,D4			; Loop: op 0-4 (5-7: IMP), +5 for T,
	AND.W	#7,D4			; +10 for the colour as the source.
	CMP.W	#5,D4
	BCS.S	V8Op
	MOVEQ	#0,D4
V8Op:	BTST	#3,D3
	BEQ.S	V8NoT
	ADDQ.W	#5,D4
V8NoT:	TST.W	D6
	BEQ.S	V8Src
	ADD.W	#10,D4
V8Src:	MOVE.L	(V8Loops.L,D4.W*4),A2

	MOVE.W	DVDPDY(A3),D5		; D5: the destination row's start.
	MULU	#256,D5
	ADD.W	DVDPDX(A3),D5

	MOVEQ	#0,D0			; (4.4) PSET: one dot.
	MOVEQ	#0,D1
	CMP.B	#$05,D2
	BEQ.S	V8NY
	MOVE.W	DVDPNX(A3),D0
	AND.W	#$00FF,D0
	BNE.S	V8NX
	MOVE.W	#$100,D0
V8NX:	SUBQ.W	#1,D0
	CMP.B	#$0E,D2			; (4.4) YMMM: DX to the edge (DIX: to 0).
	BNE.S	V8NXY
	MOVE.W	DVDPDX(A3),D0
	AND.W	#$00FF,D0
	BTST	#2,DVDPARG(A3)
	BNE.S	V8NXY
	NOT.B	D0
V8NXY:	EXT.L	D0
	MOVE.W	DVDPNY(A3),D1
	AND.W	#$01FF,D1
	BNE.S	V8NY0
	MOVE.W	#$200,D1
V8NY0:	SUBQ.W	#1,D1
V8NY:

	MOVE.W	#1,A0			; X step (DIX: -1),
	BTST	#2,DVDPARG(A3)
	BEQ.S	V8DX
	MOVE.W	#-1,A0
V8DX:	MOVE.W	#256,A1			; Y step (DIY: -256).
	BTST	#3,DVDPARG(A3)
	BEQ.S	V8DY
	MOVE.W	#-256,A1
V8DY:	MOVE.B	DVDPCL(A3),D3		; (The colour, for HMMV/LMMV.)
	CMPA.W	#1,A0			; (4.4) IMP rightwards: V8Fast if no
	BNE.S	V8Slow			; row wraps past the end of VRAM.
	SF	V8FCol
	CMPA.L	#V8L0,A2
	BEQ.S	V8FTry
	ST	V8FCol
	CMPA.L	#V8L10,A2
	BNE.S	V8Slow
V8FTry:	MOVE.L	D1,D6
	LSL.L	#8,D6			; (rows - 1) x 256
	MOVE.L	D5,D2			; The destination's lowest and highest
	MOVE.L	D5,D4			; logical bytes.
	CMPA.W	#0,A1
	BPL.S	V8FD1
	SUB.L	D6,D2
	BRA.S	V8FD2
V8FD1:	ADD.L	D6,D4
V8FD2:	ADD.L	D0,D4
	TST.L	D2
	BMI.S	V8Slow
	CMP.L	#$1FFFF,D4
	BHI.S	V8Slow
	TST.B	V8FCol
	BEQ.S	V8FSrc
	JMP	V8Fast
V8FSrc:
	MOVE.L	D7,D2			; The source's.
	MOVE.L	D7,D4
	CMPA.W	#0,A1
	BPL.S	V8FS1
	SUB.L	D6,D2
	BRA.S	V8FS2
V8FS1:	ADD.L	D6,D4
V8FS2:	ADD.L	D0,D4
	TST.L	D2
	BMI.S	V8Slow
	CMP.L	#$1FFFF,D4
	BHI.S	V8Slow
	MOVE.L	D5,D2			; Not overlapping within a row (the
	SUB.L	D7,D2			; byte order would differ).
	BPL.S	V8FO
	NEG.L	D2
V8FO:	CMP.L	D0,D2
	BLS.S	V8Slow
	JMP	V8Fast
V8Slow:	JMP	(A2)


V8Done:					; (4.4: SPRSH by SprStale, marked per row)
V8DnX:	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	SWAP	D2
	RTS


; The destination row's dirty flags: TAB98 over its logical bytes, VBlk5
; for the 1 KB physical blocks of both banks at its two ends. D5 = the
; row's start, D0 = NX-1, A0 = X step. Uses D2, D4, D6.
V8RMK:	MACRO
	MOVE.L	D5,D6
	CMPA.W	#1,A0
	BEQ.S	\@p
	SUB.L	D0,D6
\@p:	MOVE.L	D6,D2
	ADD.L	D0,D2
	AND.L	#$1FFFF,D6
	AND.L	#$1FFFF,D2
	MOVE.L	D6,D4
	LSR.L	#8,D4
	LSR.L	#2,D4
	ST	(SprStale.L,D4.L)	; (4.4) (a row: 1 or 2 KB blocks)
	LSR.L	#1,D4
	ST	(VBlk5.L,D4.L)
	ST	(VBlk5+64,D4.L)
	MOVE.L	D2,D4
	LSR.L	#8,D4
	LSR.L	#2,D4
	ST	(SprStale.L,D4.L)
	LSR.L	#1,D4
	ST	(VBlk5.L,D4.L)
	ST	(VBlk5+64,D4.L)
	LSR.L	#3,D6
	LSR.L	#3,D2
	SUB.L	D6,D2
	BCC.S	\@t
	ADD.L	#$4000,D2		; (past the end of VRAM: wraps)
\@t:	AND.W	#$3FFF,D6
	ST	(TAB98.L,D6.L)
	ADDQ.W	#1,D6
	DBF	D2,\@t
	ENDM

; One loop: \1 = 0 source from VRAM (A5), 1 the colour (D3); \2 = op
; (0 IMP, 1 AND, 2 OR, 3 XOR, 4 NOT); \3 = 1: T (source 0 leaves the
; destination). D7/D5 = source/destination row, A5/A6 their bytes.
V8LP:	MACRO
\@r:
	IFEQ	\2+\3
	CMPA.W	#1,A0			; IMP rightwards: the row is two runs, one
	BNE	\@b0			; per bank (logical bytes 0, 2, 4... and
	MOVE.L	D5,D6			; 1, 3, 5...), for the source and the
	AND.L	#$1FFFF,D6		; destination alike: copy them as runs
	ADD.L	D0,D6			; (not past the end of VRAM, and not when
	CMP.L	#$1FFFF,D6		; the rows overlap: the byte order would
	BHI	\@b0			; differ).
	IFEQ	\1
	MOVE.L	D7,D6
	AND.L	#$1FFFF,D6
	ADD.L	D0,D6
	CMP.L	#$1FFFF,D6
	BHI	\@b0
	MOVE.L	D5,D6
	SUB.L	D7,D6
	BPL.S	\@dp
	NEG.L	D6
\@dp:	CMP.L	D0,D6
	BLS	\@b0
	MOVE.L	D7,D6
	VMAP	D6
	LEA	(DIRVRAM.L,D6.L),A5
	ENDC
	MOVE.L	D5,D6
	VMAP	D6
	LEA	(DIRVRAM.L,D6.L),A6
	MOVE.W	D0,D2			; Even offsets: (NX + 1) / 2 bytes.
	ADDQ.W	#2,D2
	LSR.W	#1,D2
	SUBQ.W	#1,D2
\@f1:
	IFEQ	\1
	MOVE.B	(A5)+,(A6)+
	ELSE
	MOVE.B	D3,(A6)+
	ENDC
	DBF	D2,\@f1
	MOVE.W	D0,D2			; Odd offsets: NX / 2 bytes.
	ADDQ.W	#1,D2
	LSR.W	#1,D2
	BEQ	\@m
	SUBQ.W	#1,D2
	IFEQ	\1
	MOVE.L	D7,D6
	ADDQ.L	#1,D6
	VMAP	D6
	LEA	(DIRVRAM.L,D6.L),A5
	ENDC
	MOVE.L	D5,D6
	ADDQ.L	#1,D6
	VMAP	D6
	LEA	(DIRVRAM.L,D6.L),A6
\@f2:
	IFEQ	\1
	MOVE.B	(A5)+,(A6)+
	ELSE
	MOVE.B	D3,(A6)+
	ENDC
	DBF	D2,\@f2
	BRA	\@m
\@b0:
	ENDC
	MOVE.L	D7,A5
	MOVE.L	D5,A6
	MOVE.W	D0,D4
\@b:
	IFEQ	\1
	MOVE.L	A5,D6
	VMAP	D6
	MOVE.B	(DIRVRAM.L,D6.L),D3
	ADDA.L	A0,A5
	ENDC
	IFNE	\3
	TST.B	D3
	BEQ.S	\@s
	ENDC
	MOVE.L	A6,D6
	VMAP	D6
	IFEQ	\2
	MOVE.B	D3,(DIRVRAM.L,D6.L)
	ENDC
	IFEQ	\2-1
	MOVE.B	(DIRVRAM.L,D6.L),D2
	AND.B	D3,D2
	MOVE.B	D2,(DIRVRAM.L,D6.L)
	ENDC
	IFEQ	\2-2
	MOVE.B	(DIRVRAM.L,D6.L),D2
	OR.B	D3,D2
	MOVE.B	D2,(DIRVRAM.L,D6.L)
	ENDC
	IFEQ	\2-3
	MOVE.B	(DIRVRAM.L,D6.L),D2
	EOR.B	D3,D2
	MOVE.B	D2,(DIRVRAM.L,D6.L)
	ENDC
	IFEQ	\2-4
	MOVE.B	D3,D2
	NOT.B	D2
	MOVE.B	D2,(DIRVRAM.L,D6.L)
	ENDC
\@s:	ADDA.L	A0,A6
	DBF	D4,\@b
\@m:	V8RMK
	ADD.L	A1,D7
	ADD.L	A1,D5
	DBF	D1,\@r
	BRA	V8Done
	ENDM

	CNOP	0,4
V8Loops:
	DC.L	V8L0,V8L1,V8L2,V8L3,V8L4,V8L5,V8L6,V8L7,V8L8,V8L9
	DC.L	V8L10,V8L11,V8L12,V8L13,V8L14,V8L15,V8L16,V8L17,V8L18,V8L19
V8L0:	V8LP	0,0,0
V8L1:	V8LP	0,1,0
V8L2:	V8LP	0,2,0
V8L3:	V8LP	0,3,0
V8L4:	V8LP	0,4,0
V8L5:	V8LP	0,0,1
V8L6:	V8LP	0,1,1
V8L7:	V8LP	0,2,1
V8L8:	V8LP	0,3,1
V8L9:	V8LP	0,4,1
V8L10:	V8LP	1,0,0
V8L11:	V8LP	1,1,0
V8L12:	V8LP	1,2,0
V8L13:	V8LP	1,3,0
V8L14:	V8LP	1,4,0
V8L15:	V8LP	1,0,1
V8L16:	V8LP	1,1,1
V8L17:	V8LP	1,2,1
V8L18:	V8LP	1,3,1
V8L19:	V8LP	1,4,1
SprShSt:	DC.B	$FF		; SPRSH: refresh the sprite tables.
	EVEN

; -------------------------------<=
; -------------------------------<=


	CNOP	0,8
PRINT5:
	MOVE.L	#COPPER5,D1
	TST.B	BMSOn			; (4.0) Pair split: the top mode's list
	BEQ.S	PR5List			; (BMSPrep; one write: the copper
	MOVE.L	BMSList,D1		; interrupt reads NEXTCOPP any time).
PR5List:
	MOVE.L	D1,NEXTCOPP
	MOVE.L	#SPRMODE5,RSPR(A3)

	BSR	Act_Adjust
	JSR	BMSEnd5			; (5.1.1) A pair regime that ended.
	JSR	Pl5Frame		; (4.0) The planes' layout for SP2.
	BTST	#3,DVDP9(A3)
	BEQ.S	NoInterlaz5

	MOVEQ	#0,D0
	MOVE.B	DVDP2(A3),D0		; Pone Bit-Panos en copper.
	AND.W	#$0060,D0
	LSL.W	#3,D0
	MOVE.B	VDPLinY(A3),D0

	JSR	Pl5DispOff		; (4.0) Layouts.
	ADD.L	#SCR0,D0
	LEA	PLANO5+2,A0
	MOVE.L	PlSizeL,D1

	MOVE.W	D0,4(A0)
	SWAP	D0
	MOVE.W	D0,(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,12(A0)
	SWAP	D0
	MOVE.W	D0,8(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,20(A0)
	SWAP	D0
	MOVE.W	D0,16(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,28(A0)
	SWAP	D0
	MOVE.W	D0,24(A0)
NoInterlaz5:
; -=-=-
	IFD	TURBOR
	TST.B	MCBOn			; (turbo R) SCREEN 3 below (MCBSet): the
	BEQ.S	PR5Spr2			; sprites in its mode 1, as PRINT3.
	JMP	PR5MCSp
PR5Spr2:
	ENDC

	BRA	SPRMODE5

	RTS


; ---
	CNOP	0,8
SPR_ECS:
	LEA	DIRSPRITES2,A0
	JSR	CREASPRITES

	LEA	BUFERSPR2-2,A0
	MOVE.L	A0,NUMSPR2
	JSR	CLEARSPR2
	RTS
; ---

; (4.0) Sprites every frame (mode 2): draw into the overlay buffer that isn't
; on screen (SprBufB: 0 = SPRIT0, else SPRIT0b), then point the copper's
; sprite pointers at it, so the switch shows at the next frame with that
; frame's playfield. One buffer, cleared and redrawn while on screen, tore
; and jittered (Space Manbow's ship on BigMig).
SPR1DBL:	MACRO
	JSR	SprWaitSw		; (the buffer may still be on screen)
	ST	SprDrawn		; (DbCommitF: a dropped frame's buffer
					; is drawn again)
	TST.B	SprBufB
	BNE.S	\@b
	LEA	BUFERSPR2-2,A0
	MOVE.L	A0,NUMSPR2
	JSR	CLEARSPR2
	LEA	BUFERSPR2,A5
	LEA	SPRIT0+16,A6
	JSR	IMPSPR2
	LEA	DIRSPRITES2,A0
	JSR	SprSwitch		; (6.1) with the playfield's R#18
	ST	SprBufB
	MOVE.W	FMXVbl,SprSwV
	BRA.S	\@x
\@b:	LEA	BUFERSPR2b-2,A0
	MOVE.L	A0,NUMSPR2
	JSR	CLEARSPR2
	LEA	BUFERSPR2b,A5
	LEA	SPRIT0b+16,A6
	JSR	IMPSPR2
	LEA	DIRSPRITES2b,A0
	JSR	SprSwitch		; (6.1) with the playfield's R#18
	SF	SprBufB
	MOVE.W	FMXVbl,SprSwV
\@x:
	SPRLOG
	ENDM
SprBufB:	DC.B	0
		EVEN
TsMsNx:		DC.W	0		; (TSPLITCHK scratch)
MaskL:		DC.B	0		; (4.2) window edges moved in this frame:
MaskR:		DC.B	0		; 0 or N+EDGEL0 / N+EDGER0 (Mask screen edges)
FmUsed:		DC.B	0		; MSX-Music written since Power ON/Reset
		EVEN
SprSwV:		DC.W	-1		; FMXVbl when the copper was pointed at the
					; buffer just drawn.

; (6.1) The V9938's R#18 moves the whole picture, sprites included, at once. Here three things
; show it: the playfield's shift in the copper (Act_Adjust's BPLCON1 and window, AdjP*, at lines
; 24-25, and the line list's MSX line 0 event at line IniPant: ActCopperLine), the tiles in the
; bitplanes (drawn live: they show as soon as they are drawn) and the sprite overlay (its buffer,
; whose pointers the copper loads at line 0, and its position from Act_Adjust). All three must
; change on the same Amiga frame. Lilly's Saga scrolls 2 dots a frame with R#18, moves its tiles a
; column every 4 frames and covers its scroll seam with border-colour sprites that follow R#18:
; the shift a frame from the sprites showed a dark column and part-drawn tiles at the edges
; (6.0), the shift a frame from the tiles jittered the background by a tile (6.1 Test3).
; With sprites drawn every frame, Smooth display off and SCREEN 4, the sprite pass (into the
; buffer not on screen) runs before the wait for the tick (EsPass), in the time the emulation
; otherwise idles; after the tick, in the vertical blank, E1FAcl writes the shift, the sprite
; pointers and the line list together, and the tiles are drawn after that, as before.
; Late frames (no time left before the tick): the commit just before the tiles (RendDbOk).
; Other modes and settings: the shift and the line list before the render, as in 6.0.
; AdjFlush: the pending AdjP* into the master copper. Keeps every register.
AdjFlush:
	TST.B	AdjPend
	BEQ.S	AdjFlX
	SF	AdjPend
	IFD	EDGELOG
	JSR	EdgeA			; (debug) Lilly edge log
	ENDC
	MOVE.W	AdjPW,AdjustX+10
	MOVE.B	AdjPS,VERPAN+3
	MOVE.B	AdjPE,VERPAN+7
AdjFlX:	RTS
; SPR1DBL: point the copper at the overlay buffer just drawn (A0 = DIRSPRITES2/2b): in the early
; pass at the commit (E1FAcl), else now (lines 0-1: SprBeamOK).
SprSwitch:
	TST.B	EsOn
	BEQ.S	SprSwP
	MOVE.L	A0,EsA0
	ST	EsSw
	RTS
SprSwP:	JSR	SprBeamOK
	JSR	CREASPRITES
	IFD	EDGELOG
	JSR	EdgeS			; (debug) Lilly edge log
	ENDC
	RTS
; Emula1Frame before the wait (and before LrEntry, so LrRead's estimate includes it): the
; early sprite pass when this pass renders SCREEN 4 on AGA with sprites every frame and Smooth
; display off. Keeps every register.
EsPass:
	TST.B	RtgNow
	BNE.S	EsPX
	TST.B	DbOn
	BNE.S	EsPX
	CMP.W	#1,DirPrefs+$16
	BNE.S	EsPX
	TST.W	Refresh
	BNE.S	EsPX
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	Regs,A3
	CMP.L	#PRINT4S,RVDP(A3)	; (SCREEN 4: PRINT4S, which runs PRINT4
	BEQ.S	EsPGo			; with the playfield's tables; the sprite
	CMP.L	#PRINT4,RVDP(A3)	; pass reads only the sprite tables)
	BNE.S	EsPR
EsPGo:	MOVE.B	fps60Dat(A3),EsF60	; (0: the tick passed, a late frame)
	ST	EsOn
	SF	EsSw
	JSR	Act_Adjust
	LEA	Regs,A3
	JSR	SPRMODE6
	SF	EsOn
	ST	EsDone
	ST	EsPend
EsPR:	MOVEM.L	(SP)+,D0-D7/A0-A6
EsPX:	RTS
; Emula1Frame after the wait (AGA): the line list. After an early sprite pass the line list
; goes in with its shift and sprite pointers (EsCommit), in the frame whose picture the tiles
; will be drawn into: when the wait waited (on time) now, at the tick in the bottom border,
; since the tiles follow from the top of the next frame; when late, at the render's start
; (RendDbOk) just before the tiles, as they are drawn into the frame that shows then.
E1FAcl:
	TST.B	EsPend
	BEQ.S	E1FAclN
	TST.B	EsF60
	BNE	EsCommit
	RTS
E1FAclN:
	JMP	ActCopperLine
; The early pass's shift, sprite pointers and line list, outside lines 0 to IniPant+1 (the
; copper loads the sprite pointers at line 0, the shift at lines 24-25 and the line list's
; MSX line 0 at line IniPant), so that all three land in one frame. Keeps every register.
EsCommit:
	SF	EsPend
	MOVEM.L	D0-D7/A0-A6,-(SP)
	TST.B	INTWB
	BNE.S	EsCmG
EsCmW:	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#IniPant+1,D0
	BLS.S	EsCmW
EsCmG:	BSR	AdjFlush
	TST.B	EsSw
	BEQ.S	EsCmL
	SF	EsSw
	MOVE.L	EsA0,A0
	JSR	CREASPRITES
	MOVE.W	FMXVbl,SprSwV
	IFD	EDGELOG
	JSR	EdgeS			; (debug) Lilly edge log
	ENDC
EsCmL:	JSR	ActCopperLine
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
EsA0:		DC.L	0		; (6.1) the early pass's buffer (DIRSPRITES2/2b)
EsOn:		DC.B	0		; (6.1) the early sprite pass is running
EsSw:		DC.B	0		; (6.1) it drew sprites: EsA0 to switch to
EsDone:		DC.B	0		; (6.1) PRINT4: Act_Adjust and sprites done
EsPend:		DC.B	0		; (6.1) E1FAcl: commit the early pass
EsF60:		DC.B	0		; (6.1) fps60Dat at the early pass (0: late)
		EVEN
AdjPend:	DC.B	0		; (6.1) AdjP* not yet in the copper
		EVEN
AdjPW:		DC.W	$8800		; (6.1) BPLCON1
AdjPS:		DC.B	$A1		; (6.1) DIWSTRT's and DIWSTOP's low bytes
AdjPE:		DC.B	$A1
		EVEN
; (4.0) The buffer about to be cleared and drawn was on screen until the
; frame start after the last switch: when the emulation runs late (two
; renders in one Amiga frame: BigMig now and then, the 030 often) wait for
; that frame start, or the sprites are torn (half of Lilly's Saga's hero
; missing for a frame). In Workbench mode (disk access) the VBlank counter
; stops: no wait.
	CNOP	0,4
SprWaitSw:
	TST.B	FmUsed			; (Not with MSX-Music: Smooth display off.)
	BNE.S	SprWsX
	TST.B	PrefDbuf		; (4.0) Only with 'Smooth display (fast
	BEQ.S	SprWsX			; CPUs)': on the 030 preset the wait cost
					; the late frames their catch-up time.)
	MOVE.L	A0,-(SP)
	LEA	SprSwV,A0
	BSR.S	VblWaitSince
	MOVE.L	(SP)+,A0
SprWsX:	RTS
; (4.0) CREASPRITES writes the sprite pointers of the master copper list a
; word at a time; the copper loads them at the start of line 0. Not while the
; beam is in lines 0-1: a pointer half from each buffer showed one column of
; a character from the other buffer (the last pose) or garbage (BigMig, 60
; Hz, where the sprite pass lands near line 0 every frame). Keeps registers.
SprBeamOK:
	MOVE.L	D0,-(SP)
	TST.B	INTWB
	BNE.S	SprBOX
SprBOL:	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#1,D0
	BLS.S	SprBOL
SprBOX:	MOVE.L	(SP)+,D0
	RTS

; Wait until FMXVbl (VBlank interrupts) differs from the word at A0, or the
; beam has wrapped once (a guard). Keeps every register.
VblWaitSince:
	MOVEM.L	D0-D1,-(SP)
	TST.B	INTWB
	BNE.S	VblWsX
	MOVE.W	(A0),D0
	CMP.W	FMXVbl,D0
	BNE.S	VblWsX
	MOVE.L	$DFF004,D1
	LSR.L	#8,D1
	AND.W	#$1FF,D1
VblWsL:	CMP.W	FMXVbl,D0
	BNE.S	VblWsX
	MOVE.W	D1,-(SP)
	MOVE.L	$DFF004,D1
	LSR.L	#8,D1
	AND.W	#$1FF,D1
	CMP.W	(SP)+,D1
	BCC.S	VblWsL
VblWsX:	MOVEM.L	(SP)+,D0-D1
	RTS



; (4.0) Power ON/Reset: empty both sprite overlay buffers. They were only
; ever erased sprite by sprite (CLEARSPR2's lists), so the last game's
; sprites stayed on screen in the next one (Space Manbow's in Galious).
	CNOP	0,4
ClrSprOv:
	MOVEM.L	D0-D1/A0,-(SP)
	LEA	SPRIT0+16,A0
	BSR.S	ClrSprSet
	LEA	SPRIT0b+16,A0
	BSR.S	ClrSprSet
	MOVE.W	#-1,BUFERSPR2-2
	MOVE.W	#-1,BUFERSPR2b-2
	SF	SprBufB
	MOVEM.L	(SP)+,D0-D1/A0
	RTS
ClrSprSet:
	MOVEQ	#8-1,D1			; 8 sprites: their 256 data lines.
ClrSprS:
	MOVE.W	#(8*256*2)/4-1,D0
ClrSprL:
	CLR.L	(A0)+
	DBF	D0,ClrSprL
	LEA	NEXSPR-(8*256*2)(A0),A0
	DBF	D1,ClrSprS
	RTS

	CNOP	0,8
SPRMODE5:
	CMP.W	#3,DirPrefs+$16
	BNE.S	NoModo3fr
	SUBQ.B	#1,Modo3fDat
	BNE.S	SiModo3fr
	MOVE.B	#3,Modo3fDat
	RTS
Modo3fDat:DC.B	3
	CNOP	0,8
NoModo3fr:
	TST.W	DirPrefs+$16
	BEQ	SPR_ECS
SiModo3fr:
	LEA	ContaSPR2(PC),A4
	BTST	#0,(A4)
	BEQ.S	SPRMODE5con

	CMP.W	#$01,DirPrefs+$16
	BEQ	SPRMODE51f
SPRMODE5con:
	ADDQ.B	#1,(A4)
	MOVE.B	(A4),D0
	AND.W	#$0003,D0

	LEA	4(A4,D0.W*8),A4
	LSR.B	#1,D0
	BCS	SPRMODE5b

	MOVE.L	(A4),A0
	MOVE.L	A0,NUMSPR2
	PERFMARK
	JSR	CLEARSPR2
	PERFSUB	4			; 4: CLEARSPR2
	RTS

	CNOP	0,8
SPRMODE5b:
	LEA	REGS(PC),A3
	TST.B	BandSprOn	; (4.0) Or a band with them on (BANDSHOT).
	BNE.S	SISPRASC
	BTST	#1,TopR8	; Sprites on (playfield R#8, MIDSAMPLE).
	BEQ.S	SISPRASC

	SUBQ.B	#1,COSPR2(A3)
	BCC.S	SISPRASC
	SF	COSPR2(A3)
SISPRASC:
	MOVE.L	A4,-(SP)
	PERFMARK
	BSR	BITPLASPR
	PERFSUB	0			; 0: BITPLASPR (patterns)
	BSR	BITSPRCOL
	PERFSUB	1			; 1: BITSPRCOL (colours, attributes)
	BSR	BandPatSync		; (5.2) The bands' own R#6 tables.
	MOVE.L	(SP)+,A4

	MOVE.L	-4(A4),A0
	JSR	CREASPRITES
	PERFSUB	2			; 2: CREASPRITES
	SPRLOG

	LEA	REGS(PC),A3
	TST.B	COSPR2(A3)
	BEQ	SPR2OFF

	MOVE.L	(A4)+,A5
	MOVE.L	A5,NUMSPR2
	ADDQ	#2,A5
	MOVE.L	(A4),A6
	JSR	IMPSPR2
	PERFSUB	3			; 3: IMPSPR2 (draw)
SPR2OFF:
	RTS

	CNOP	0,8
SPRMODE51f:
	LEA	REGS(PC),A3
	TST.B	BandSprOn	; (4.0) Or a band with them on (BANDSHOT).
	BNE.S	SISPRASC1f
	BTST	#1,TopR8	; Sprites on (playfield R#8, MIDSAMPLE).
	BEQ.S	SISPRASC1f

	SUBQ.B	#1,COSPR2(A3)
	BCC.S	SISPRASC1f
	SF	COSPR2(A3)
SISPRASC1f:
	BSR	BITPLASPR
	BSR	BITSPRCOL
	BSR	BandPatSync		; (5.2)

	LEA	REGS(PC),A3
	TST.B	COSPR2(A3)
	BEQ	SPR2OFF1f

	SPR1DBL	1f
	RTS
SPR2OFF1f:
	RTS



	CNOP	0,8
ContaSPR2:
	DC.W	1,0
	DC.L	BUFERSPR2-2	; 0
	DC.L	DIRSPRITES2
	DC.L	BUFERSPR2-2	; 1
	DC.L	SPRIT0+16
	DC.L	BUFERSPR2b-2	; 2
	DC.L	DIRSPRITES2b
	DC.L	BUFERSPR2b-2	; 3
	DC.L	SPRIT0b+16


	CNOP	0,8
SPRMODE6:
	IFD	TRACE
	ADDQ.L	#1,TraceHdr+56		; Debug: SPRMODE6 calls.
	MOVE.W	DirPrefs+$16,TraceHdr+70
	MOVE.B	REGS+COSPR2,TraceHdr+72
	ENDC
	CMP.W	#3,DirPrefs+$16
	BNE.S	NoModo63fr
	SUBQ.B	#1,Modo3fDat
	BNE.S	SiModo63fr
	MOVE.B	#3,Modo3fDat
	RTS
	CNOP	0,8
NoModo63fr:
	TST.W	DirPrefs+$16
	BEQ	SPR_ECS
SiModo63fr:
	LEA	ContaSPR2(PC),A4
	BTST	#0,(A4)
	BEQ.S	SPRMODE6con

	CMP.W	#$01,DirPrefs+$16
	BEQ	SPRMODE61f
SPRMODE6con:
	ADDQ.B	#1,(A4)
	MOVE.B	(A4),D0
	AND.W	#$0003,D0

	LEA	4(A4,D0.W*8),A4
	LSR.B	#1,D0
	BCS.S	SPRMODE6b

	MOVE.L	(A4),A0
	MOVE.L	A0,NUMSPR2
	JSR	CLEARSPR2
	RTS

	CNOP	0,8
SPRMODE6b:
	LEA	REGS(PC),A3
	TST.B	BandSprOn	; (4.0) Or a band with them on (BANDSHOT).
	BNE.S	SISPRASC6
	BTST	#1,TopR8	; Sprites on (playfield R#8, MIDSAMPLE).
	BEQ.S	SISPRASC6

	SUBQ.B	#1,COSPR2(A3)
	BCC.S	SISPRASC6
	SF	COSPR2(A3)
SISPRASC6:
;	MOVE.L	A4,-(SP)
;;	BSR	BITPLASPR6
;;	BSR	BITSPRCOL6
;	MOVE.L	(SP)+,A4

	MOVE.L	-4(A4),A0
	JSR	CREASPRITES

	LEA	REGS(PC),A3
	TST.B	COSPR2(A3)
	BEQ.S	SPR2OFF6

	MOVE.L	(A4)+,A5
	MOVE.L	A5,NUMSPR2
	ADDQ	#2,A5
	MOVE.L	(A4),A6
	IFD	TRACE
	ADDQ.L	#1,TraceHdr+60		; Debug: IMPSPR2 calls (mode 6).
	ENDC
	JSR	IMPSPR2
	RTS
SPR2OFF6:
	IFD	TRACE
	ADDQ.L	#1,TraceHdr+64		; Debug: sprites off.
	ENDC
	RTS

	CNOP	0,8
SPRMODE61f:
	LEA	REGS(PC),A3
	TST.B	BandSprOn	; (4.0) Or a band with them on (BANDSHOT).
	BNE.S	SISPRASC1fb
	BTST	#1,TopR8	; Sprites on (playfield R#8, MIDSAMPLE).
	BEQ.S	SISPRASC1fb

	SUBQ.B	#1,COSPR2(A3)
	BCC.S	SISPRASC1fb
	SF	COSPR2(A3)
SISPRASC1fb:
;;	BSR	BITPLASPR
;;	BSR	BITSPRCOL

	LEA	REGS(PC),A3
	TST.B	COSPR2(A3)
	BEQ	SPR2OFF1fb

	SPR1DBL	1fb
SPR2OFF1fb:
	RTS




;  *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

	CNOP	0,8
PRINT7:
	BSR	SprShChk		; (4.3) SPRSH up to date.
	MOVE.L	#COPPER7,NEXTCOPP
	MOVE.L	#SPRMODE5,RSPR(A3)

	BSR	Act_Adjust
	BTST	#3,DVDP9(A3)
	BEQ.S	NoInterlaz7

	MOVE.B	DVDP2(A3),D0		; Pone Bit-Panos en copper.
	AND.W	#$0020,D0
	LSL.W	#3,D0
	MOVE.B	VDPLinY(A3),D0

	MULU	#64,D0
	ADD.L	#SCR0,D0
	LEA	PLANO7+2,A0
	MOVE.L	#(64*512),D1

	MOVE.W	D0,4(A0)
	SWAP	D0
	MOVE.W	D0,(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,12(A0)
	SWAP	D0
	MOVE.W	D0,8(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,20(A0)
	SWAP	D0
	MOVE.W	D0,16(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,28(A0)
	SWAP	D0
	MOVE.W	D0,24(A0)
NoInterlaz7:
; -=-=-

	BRA	SPRMODE5

	RTS

;  *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*


	CNOP	0,8
; (5.2) BANDSHOT in SCREEN 5 (its plane layouts): the colour table and the
; attributes from the planes first (BITSPRCOL), as the commands draw in the
; planes and VRAM catches up at the frame end only for the end's tables.
; F-1 Spirit 3D rewrites the car's colours (0F400h) with HMMM each frame and
; shows them above the dashboard's (1F400h): they stayed 0, no car. Not with
; Rtg5Dir (the commands on VRAM, the planes stale). All registers kept.
; Called on BCSyStk (BANDSHOT), not the Z80 core's A7.
	CNOP	0,4
BandColSync:
	TST.B	Rtg5Dir
	BNE.S	BCSyX
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	REGS,A0
	MOVE.L	MSXVideoMode(A0),D0
	CMP.L	#Modo5Dats,D0
	BEQ.S	BCSyGo
	CMP.L	#Modo5WDats,D0
	BEQ.S	BCSyGo
	CMP.L	#Modo5PDats,D0
	BNE.S	BCSyN
BCSyGo:	BSR	BITSPRCOL
BCSyN:	MOVEM.L	(SP)+,D0-D7/A0-A6
BCSyX:	RTS

; (5.2) Sprite bands (BANDSHOT) with a pattern table other than the frame
; end's R#6: that table from the planes as well (BITPLASPR; commands draw in
; the planes), once a table. F-1 Spirit 3D: the car's patterns at 0F800h
; above line 128, the dashboard's at 1F800h below it. All registers kept.
	CNOP	0,4
BandPatSync:
	TST.B	BandOn
	BEQ.S	BPSyX
	TST.W	BandN
	BEQ.S	BPSyX
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVEQ	#0,D7
	MOVE.L	REGS+PVDP6,D6		; (done: BITPLASPR)
BPSyL:	LEA	BandPat,A0
	MOVE.L	(A0,D7.W*4),D0
	CMP.L	D6,D0
	BEQ.S	BPSyN
	MOVE.W	D7,D1			; Not a table an earlier band had.
	LEA	BandPat,A0
BPSyC:	SUBQ.W	#1,D1
	BMI.S	BPSyGo
	CMP.L	(A0,D1.W*4),D0
	BEQ.S	BPSyN
	BRA.S	BPSyC
BPSyGo:	MOVEM.L	D6-D7,-(SP)
	BSR	BITPLASPRd
	MOVEM.L	(SP)+,D6-D7
BPSyN:	ADDQ.W	#1,D7
	CMP.W	BandN,D7
	BCS.S	BPSyL
	MOVEM.L	(SP)+,D0-D7/A0-A6
BPSyX:	RTS

BITPLASPR:
	LEA	REGS(PC),A6
	MOVE.L	PVDP6(A6),D0		; Puntero Gfx Sprits VRAM
BITPLASPRd:				; (5.2) D0 = the table (BandPatSync).
	MOVE.L	D0,-(SP)
	LSR.L	#2,D0
	LEA	(SCR0.L,D0.L),A0
	LSR.W	#6,D0
	LEA	(TABSPR.L,D0.W),A6
	TST.B	PlMode			; (4.0) Wide layouts: the table's line
	BEQ.S	BPlSprN			; (PlAddrOff; 2 KB tables stay in a page).
	MOVE.L	(SP),D0
	JSR	PlAddrOff
	LEA	(SCR0.L,D0.L),A0
BPlSprN:
	MOVE.L	PlSizeL,D1
	MOVE.L	A0,A1
	ADD.L	D1,A1
	MOVE.L	A1,A2
	ADD.L	D1,A2
	MOVE.L	A2,A3
	ADD.L	D1,A3

	MOVE.L	SprVB,A4		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	(SP)+,A4

	LEA	TABLAP4B(PC),A5
	MOVE.W	#$100,D6

	MOVEQ	#(64/8)-1,D5
P4_BUCI:
	TST.B	(A6)+
	BNE.S	REDESPR

	ADDA.W	PlStr2W,A0		; (two lines)
	ADDA.W	PlStr2W,A1
	ADDA.W	PlStr2W,A2
	ADDA.W	PlStr2W,A3
	ADD.W	#(8*4*8),A4

	DBF	D5,P4_BUCI
	RTS

	CNOP	0,8
REDESPR:
	SF	-1(A6)
	MOVEM.L	D5/A6,-(SP)
BPL4PUN:
	LEA	(256*4*2)(A5),A6
	MOVEQ	#$0,D5

	MOVE.W	#(16)-1,D7
P4BBUC:
	MOVE.L	(A0)+,D0
	MOVE.L	(A1)+,D1
	MOVE.L	(A2)+,D2
	MOVE.L	(A3)+,D3

	MOVE.B	D0,D5
	MOVE.L	(A5,D5.W*4),D4
	MOVE.B	D1,D6
	OR.L	(A5,D6.W*4),D4
	MOVE.B	D2,D5
	OR.L	(A6,D5.W*4),D4
	MOVE.B	D3,D6
	OR.L	(A6,D6.W*4),D4
	MOVE.L	D4,$0C(A4)

	LSR.W	#8,D0
	LSR.W	#8,D1
	LSR.W	#8,D2
	LSR.W	#8,D3

	MOVE.L	(A5,D0.W*4),D4
	MOVE.B	D1,D6
	OR.L	(A5,D6.W*4),D4
	OR.L	(A6,D2.W*4),D4
	MOVE.B	D3,D6
	OR.L	(A6,D6.W*4),D4
	MOVE.L	D4,$08(A4)

	SWAP	D0
	SWAP	D1
	SWAP	D2
	SWAP	D3

	MOVE.B	D0,D5
	MOVE.L	(A5,D5.W*4),D4
	MOVE.B	D1,D6
	OR.L	(A5,D6.W*4),D4
	MOVE.B	D2,D5
	OR.L	(A6,D5.W*4),D4
	MOVE.B	D3,D6
	OR.L	(A6,D6.W*4),D4
	MOVE.L	D4,$04(A4)

	LSR.W	#8,D0
	LSR.W	#8,D1
	LSR.W	#8,D2
	LSR.W	#8,D3

	MOVE.L	(A5,D0.W*4),D4
	MOVE.B	D1,D6
	OR.L	(A5,D6.W*4),D4
	OR.L	(A6,D2.W*4),D4
	MOVE.B	D3,D6
	OR.L	(A6,D6.W*4),D4
	MOVE.L	D4,(A4)
	ADD.W	#$10,A4
	CMP.W	#8,D7			; (4.0) Wide layouts: past the first
	BNE.S	BPlSprNx		; line's 16 words, over its copy.
	ADDA.W	PlSkipW,A0
	ADDA.W	PlSkipW,A1
	ADDA.W	PlSkipW,A2
	ADDA.W	PlSkipW,A3
BPlSprNx:
	DBF	D7,P4BBUC
	ADDA.W	PlSkipW,A0		; (4.1.1) ...and over the second line's
	ADDA.W	PlSkipW,A1		; copy too, or every block after a
	ADDA.W	PlSkipW,A2		; rebuilt one is read a line early
	ADDA.W	PlSkipW,A3		; (Pampas & Selene's left-facing patterns).

	MOVEM.L	(SP)+,D5/A6
	DBF	D5,P4_BUCI
	RTS


B4PMAC:	MACRO
	MOVEQ	#0,D2
	MOVE.B	D0,D1
	BFINS	D1,D2{31-\1:1}
	LSR.B	#1,D1
	BFINS	D1,D2{27-\1:1}
	LSR.B	#1,D1
	BFINS	D1,D2{23-\1:1}
	LSR.B	#1,D1
	BFINS	D1,D2{19-\1:1}
	LSR.B	#1,D1
	BFINS	D1,D2{15-\1:1}
	LSR.B	#1,D1
	BFINS	D1,D2{11-\1:1}
	LSR.B	#1,D1
	BFINS	D1,D2{07-\1:1}
	LSR.B	#1,D1
	BFINS	D1,D2{03-\1:1}
	MOVE.L	D2,(\2)+
	ENDM


CREATABB4P:
	LEA	TABLAP4B+(256*4*0),A0
	LEA	TABLAP4B+(256*4*1),A1
	LEA	TABLAP4B+(256*4*2),A2
	LEA	TABLAP4B+(256*4*3),A3

	MOVEQ	#0,D0
	MOVE.W	#256-1,D7
P4BBUC0:
	B4PMAC	0,A0
	B4PMAC	1,A1
	B4PMAC	2,A2
	B4PMAC	3,A3

	ADDQ.B	#1,D0
	DBF	D7,P4BBUC0
	RTS	

	CNOP	0,8
TABLAP4B:DS.B	256*4*4
	ds.b	20

; ------------------

	CNOP	0,8
BITSPRCOL:
	LEA	REGS(PC),A3
	MOVE.L	SprVB,A4		; (4.3) VRAM, or SPRSH in SCREEN 7/8.

	MOVE.L	PVDP5(A3),D0		; Coordenadas sprites.
	ADD.L	D0,A4			; Coordenadas sprites Bpl.
	MOVE.W	DVDP5(A3),D1
	AND.W	#$0003,D1
	MULU	#$80,D1
	ADD.W	#512,D1
	SUB.W	D1,A4
	SUB.L	D1,D0
	LSR.L	#2,D0
	LEA	(SCR0.L,D0.L),A0
	LSR.W	#6,D0
	LEA	(TABSPR.L,D0.W),A6
	TST.B	PlMode			; (4.0) Wide layouts (PlAddrOff).
	BEQ.S	BSpColN
	MOVE.L	A4,D0
	SUB.L	SprVB,D0
	JSR	PlAddrOff
	LEA	(SCR0.L,D0.L),A0
BSpColN:
	MOVE.L	PlSizeL,D1
	MOVE.L	A0,A1
	ADD.L	D1,A1
	MOVE.L	A1,A2
	ADD.L	D1,A2
	MOVE.L	A2,A3
	ADD.L	D1,A3

	LEA	TABLAP4B(PC),A5
	MOVE.W	#$100,D6


	MOVEQ	#(3)-1,D5
P4_BUC3I:
	TST.B	(A6)+
	BNE.S	COORSPR

	ADDA.W	PlStr2W,A0		; (two lines)
	ADDA.W	PlStr2W,A1
	ADDA.W	PlStr2W,A2
	ADDA.W	PlStr2W,A3
	ADD.W	#(8*8*4),A4

	DBF	D5,P4_BUC3I
	RTS

	CNOP	0,8
COORSPR:
	SF	-1(A6)
	MOVEM.L	D5/A6,-(SP)
BPL4PUN2:
	LEA	(256*4*2)(A5),A6
	MOVEQ	#$0,D5

	MOVE.W	#(16)-1,D7
P4BBUC2:
	MOVE.L	(A0)+,D0
	MOVE.L	(A1)+,D1
	MOVE.L	(A2)+,D2
	MOVE.L	(A3)+,D3

	MOVE.B	D0,D5
	MOVE.L	(A5,D5.W*4),D4
	MOVE.B	D1,D6
	OR.L	(A5,D6.W*4),D4
	MOVE.B	D2,D5
	OR.L	(A6,D5.W*4),D4
	MOVE.B	D3,D6
	OR.L	(A6,D6.W*4),D4
	MOVE.L	D4,$0C(A4)

	LSR.W	#8,D0
	LSR.W	#8,D1
	LSR.W	#8,D2
	LSR.W	#8,D3

	MOVE.L	(A5,D0.W*4),D4
	MOVE.B	D1,D6
	OR.L	(A5,D6.W*4),D4
	OR.L	(A6,D2.W*4),D4
	MOVE.B	D3,D6
	OR.L	(A6,D6.W*4),D4
	MOVE.L	D4,$08(A4)

	SWAP	D0
	SWAP	D1
	SWAP	D2
	SWAP	D3

	MOVE.B	D0,D5
	MOVE.L	(A5,D5.W*4),D4
	MOVE.B	D1,D6
	OR.L	(A5,D6.W*4),D4
	MOVE.B	D2,D5
	OR.L	(A6,D5.W*4),D4
	MOVE.B	D3,D6
	OR.L	(A6,D6.W*4),D4
	MOVE.L	D4,$04(A4)

	LSR.W	#8,D0
	LSR.W	#8,D1
	LSR.W	#8,D2
	LSR.W	#8,D3

	MOVE.L	(A5,D0.W*4),D4
	MOVE.B	D1,D6
	OR.L	(A5,D6.W*4),D4
	OR.L	(A6,D2.W*4),D4
	MOVE.B	D3,D6
	OR.L	(A6,D6.W*4),D4
	MOVE.L	D4,(A4)
	ADD.W	#$10,A4
	CMP.W	#8,D7			; (4.0) Wide layouts: over the copy.
	BNE.S	BSpColNx
	ADDA.W	PlSkipW,A0
	ADDA.W	PlSkipW,A1
	ADDA.W	PlSkipW,A2
	ADDA.W	PlSkipW,A3
BSpColNx:
	DBF	D7,P4BBUC2
	ADDA.W	PlSkipW,A0		; (4.1.1) And the second line's copy
	ADDA.W	PlSkipW,A1		; (as BITPLASPR).
	ADDA.W	PlSkipW,A2
	ADDA.W	PlSkipW,A3

	MOVEM.L	(SP)+,D5/A6
	DBF	D5,P4_BUC3I
	RTS


; -------------------------------------------------------

	CNOP	0,8
PRINT6:
	MOVE.B	DVDP7(A3),D1
	AND.W	#$0003,D1
	MOVE.W	(MSX2Pal.L,D1.W*2),D0
	MOVE.W	D0,COLORMSX2+2		; Color del Borde.

PRINT6ecs:
	MOVE.L	#COPPER6,NEXTCOPP
	MOVE.L	#SPRMODE6,RSPR(A3)

	BSR	Act_Adjust


	MOVE.B	DVDP2(A3),D0
	AND.W	#$0060,D0
	LSL.W	#3,D0
	OR.B	VDPLINY(A3),D0
	MULU	#64,D0
	ADD.L	#SCR0,D0

	MOVE.L	#(64*1024),D1
	MOVEQ	#2-1,D2
	MOVE.W	#$E0,D3
	LEA	PLANO6,A1
	JSR	HACEPLANOS

	BRA	SPRMODE6

	RTS



; -------------------------------------------------
; -------------------------------------------------
; -------------------------------------------------
; -------------------------------------------------
; -------------------------------------------------

; ---------------------------------------------------------

; SCPATT row,base: pattern row (row register: pattern line, base: the
; sprite's pattern in VRAM) as 32 bits, leftmost pixel in bit 31 (16 wide
; with SI, doubled with MAG), into the row register. Uses D1.
SCPATT:	MACRO
	MOVEQ	#0,D1
	MOVE.B	(\2,\1.W),D1
	TST.B	SCSI
	BEQ.S	\@8
	LSL.W	#8,D1
	MOVE.B	16(\2,\1.W),D1
	TST.B	SCMag
	BEQ.S	\@16
	MOVEQ	#0,\1			; 16 -> 32 bits.
	MOVE.B	D1,\1
	MOVE.W	(SCDbl.L,\1.W*2),\1
	LSR.W	#8,D1
	MOVE.W	(SCDbl.L,D1.W*2),D1
	SWAP	D1
	MOVE.W	\1,D1
	MOVE.L	D1,\1
	BRA.S	\@E
\@16:	SWAP	D1			; 16 bits.
	MOVE.L	D1,\1
	BRA.S	\@E
\@8:	TST.B	SCMag
	BEQ.S	\@8b
	MOVE.W	(SCDbl.L,D1.W*2),D1	; 8 -> 16 bits.
	SWAP	D1
	MOVE.L	D1,\1
	BRA.S	\@E
\@8b:	ROR.L	#8,D1			; 8 bits.
	MOVE.L	D1,\1
\@E:
	ENDM

IVDP0:
	SF	PetInt38+1(A3)

	MOVE.B	Estado(A3),D1
	SF	Estado(A3)
	IFD	TURBOR
	TST.B	TRHw			; (turbo R) collisions per line (5.0: with
	BNE	TRSC			; the turbo R hardware, TRMachSet)
	ENDC
	TST.B	SCPend			; Sprite collision of the last frame.
	IFND	NOSPRCOL		; (A/B: -DNOSPRCOL=1: same code size, never
	BNE	SCCalc			; checks.)
	ELSEIF
	BRA.W	SCBack
	ENDC
SCBack:
;;	BFTST	$DFF00E{1:6}		; Colisi�n de sprites?
;;	BNE.S	SiDetecSpr

; 5th sprite flag (TMS9918 / V9938 sprite mode 1, as openMSX SpriteChecker):
; S#0 reads 5S (bit 6) and the 5th sprite's number (bits 4-0) once the beam
; has passed a line with more than 4 sprites. Reading clears it and the next
; such line sets it again, with its own 5th sprite. MSX1 games use this as a
; raster split (Uridium polls S#0 for $5C: 5S + sprite #28).
; D2 is saved: its byte 1 and high word belong to the Z80 core.
	MOVE.L	D2,S5D2
	TST.B	S5Valid
	BNE.S	S0Have
	BRA	S5Calcula		; No BSR: A7 is not a stack here.
S0Have:
	MOVE.W	S5Next,D2		; Next line not reported yet.
S0Buc:	CMP.W	CurLine(A3),D2
	BGT.S	S0Nada			; Beam not there yet.
	CMP.W	#192,D2
	BCC.S	S0Nada
	CMP.B	#$FF,(S5Tab.L,D2.W)
	BNE.S	S0Si
	ADDQ.W	#1,D2
	BRA.S	S0Buc
S0Si:	AND.B	#$A0,D1
	OR.B	#$40,D1
	OR.B	(S5Tab.L,D2.W),D1
	ADDQ.W	#1,D2
S0Nada:	MOVE.W	D2,S5Next
; Idle poll: the same IN instruction (A5) reading the same S#0 again. The
; answer can only change at a line boundary (5S, VBlank, line interrupt),
; so end the line now instead of emulating the rest of the busy loop
; (Uridium waits ~60 lines a frame for its 5S split this way).
; Only a loop: the last S#0 read was in this line or the one before. A
; read once a frame is not a poll, though it may be the same IN with the
; same answer: Zanac EX's VBlank handler (4BF5h, 80h each frame on the
; title) lost the rest of its line, read S#1 a line late (VBlank + 2.3
; lines, openMSX 1.34) and saw FH there (page 1 shown, sprites off).
	MOVE.W	CmdFrN,D2		; This read's line: the frame's low byte
	LSL.W	#8,D2			; and CurLine (0-255),
	MOVE.B	CurLine+1(A3),D2
	SUB.W	S0LastLn,D2		; lines since the last read
	ADD.W	D2,S0LastLn		; (S0LastLn: this one now).
	CMP.W	#1,D2
	BHI.S	S0Idle0			; More than a line ago: no loop.
	CMP.L	S0LastA5,A5
	BNE.S	S0Idle0
	CMP.B	S0LastV,D1
	BNE.S	S0Idle1
	ADDQ.B	#1,S0IdleN
	CMP.B	#2,S0IdleN
	BCS.S	S0IdleX
	CLR.W	(A3)			; Cycles left in this line: none.
	BRA.S	S0IdleX
S0Idle0:MOVE.L	A5,S0LastA5
S0Idle1:MOVE.B	D1,S0LastV
	SF	S0IdleN
S0IdleX:
	MOVE.L	S5D2,D2
	RTS

; S5Tab[line] = number of the 5th sprite on that display line, or $FF.
S5Calcula:
	ST	S5Valid
	MOVEM.L	D0-D1/D3-D7/A0-A1,S5Save
	LEA	S5Tab,A1		; No 5th sprite on any line yet.
	MOVEQ	#(192/4)-1,D0
	MOVEQ	#-1,D1
S5TabClr:
	MOVE.L	D1,(A1)+
	DBF	D0,S5TabClr
	MOVE.B	DVDP0(A3),D2		; Mode 1 sprites: G1, G2, MC only
	AND.B	#$0C,D2			; (M4, M5 clear) and not text (M1).
	BNE	S5Fin
	BTST	#4,DVDP1(A3)
	BNE	S5Fin
	BTST	#1,DVDP8(A3)		; SPD: sprites disabled.
	BNE	S5Fin
	LEA	S5Cnt,A1		; Per-line counters.
	MOVEQ	#(256/4)-1,D0
S5Clr:	CLR.L	(A1)+
	DBF	D0,S5Clr
	LEA	S5Cnt,A1
	MOVE.L	PVDP5(A3),A0		; Sprite attribute table.
	ADD.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	MOVEQ	#8,D5			; Height: 8, 16 (SI), x2 (MAG).
	BTST	#1,DVDP1(A3)
	BEQ.S	S5NoSI
	MOVEQ	#16,D5
S5NoSI:	BTST	#0,DVDP1(A3)
	BEQ.S	S5NoMag
	ADD.W	D5,D5
S5NoMag:
	MOVEQ	#0,D7			; Sprite number.
S5Spr:	MOVEQ	#0,D3
	MOVE.B	(A0),D3			; Y
	CMP.B	#208,D3			; End of the list.
	BEQ.S	S5Fin
	ADDQ.W	#1,D3			; Shown from line Y+1...
	CMP.W	#$E1,D3			; ...Y >= $E0 starts above line 0.
	BCS.S	S5Pos
	SUB.W	#256,D3
S5Pos:	MOVE.W	D5,D4
	SUBQ.W	#1,D4
S5Lin:	TST.W	D3
	BMI.S	S5Sig
	CMP.W	#192,D3
	BCC.S	S5Sig
	ADDQ.B	#1,(A1,D3.W)
	CMP.B	#5,(A1,D3.W)
	BNE.S	S5Sig
	MOVE.B	D7,(S5Tab.L,D3.W)	; This sprite is the line's 5th.
S5Sig:	ADDQ.W	#1,D3
	DBF	D4,S5Lin
	ADDQ.W	#4,A0
	ADDQ.W	#1,D7
	CMP.W	#32,D7
	BCS.S	S5Spr
S5Fin:	MOVEM.L	S5Save,D0-D1/D3-D7/A0-A1
	BRA	S0Have
SiDetecSpr:
	OR.B	#$20,D1
	RTS

; Sprite collision flag (S#0 bit 5), as the VDP and openMSX SpriteChecker:
; set when two sprites shown on the same display line have a set pattern
; pixel in the same visible column. Only the first 4 (mode 1) / 8 (mode 2)
; sprites of a line are shown; the list ends at Y = 208 / 216; EC moves a
; sprite 32 pixels left; in mode 2, CC or IC in the line's colour byte leave
; the sprite out. No collisions with sprites or the display off, or in text
; modes. Checked once a frame, at the first S#0 read after the frame (the
; BIOS interrupt handler's), on the sprite tables as they are then; the
; read clears the bit (Estado). L'Abbaye des Morts only runs its hit test
; when the bit is set.
; No stack (A7 is the Restas table): registers saved in SCSave, back by BRA.
SCCalc:
	IFD	PERF
	ADDQ.L	#1,SCCalls		; (PERF dump: checks run.)
	ENDC
	SF	SCPend
	SF	SCHit
	SF	SCCutOK
	MOVEM.L	D0-D7/A0-A6,SCSave
	TST.B	SCDblOK
	BNE.S	SCDblY
	LEA	SCDbl,A0		; SCDbl[b] = b with each bit doubled.
	MOVEQ	#0,D0
SCDblB:	MOVEQ	#0,D1
	MOVEQ	#7,D2
SCDblC:	LSL.W	#2,D1
	BTST	D2,D0
	BEQ.S	SCDblD
	OR.W	#3,D1
SCDblD:	DBF	D2,SCDblC
	MOVE.W	D1,(A0)+
	ADDQ.W	#1,D0
	CMP.W	#256,D0
	BNE.S	SCDblB
	ST	SCDblOK
SCDblY:
	MOVE.B	DVDP1(A3),D0
	BTST	#6,D0			; Display off.
	BEQ	SCEnd
	BTST	#4,D0			; Text mode.
	BNE	SCEnd
	CMP.W	#$7FFF,SCBandF		; (4.1.2) SPD: no display line with sprites
	BEQ	SCEnd			; on in the frame (R#8 at the read may be the
					; status panel's: Uridium 2).
	MOVEQ	#8,D6			; Height: 8, 16 (SI), x2 (MAG).
	BTST	#1,D0
	SNE	SCSI
	BEQ.S	SCNoSI
	MOVEQ	#16,D6
SCNoSI:	BTST	#0,D0
	SNE	SCMag
	BEQ.S	SCNoMag
	ADD.W	D6,D6
SCNoMag:MOVE.W	D6,SCH
	MOVE.B	DVDP0(A3),D0		; Mode 2: G3-G7 (M4 or M5).
	AND.B	#$0C,D0
	SNE	SCM2
	MOVE.W	#192,SCNL
	MOVEQ	#4,D1
	MOVE.W	#208,D4
	TST.B	SCM2
	BEQ.S	SCMode1
	MOVEQ	#8,D1
	MOVE.W	#216,D4
	BTST	#7,DVDP9(A3)		; 212 lines.
	BEQ.S	SCMode1
	MOVE.W	#212,SCNL
SCMode1:MOVE.W	D1,SCLim
	MOVE.L	PVDP5(A3),D0		; Attribute table (mode 2: A8, A7 from
	TST.B	SCM2			; R#5 not used, colours 512 bytes below).
	BEQ.S	SCSat1
	AND.L	#$1FE7F,D0
SCSat1:	MOVE.W	D4,SCStop
	MOVE.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	D0,A0
	LEA	-$200(A0),A1		; Colours (mode 2).
	MOVE.L	SprVB,A2
	ADD.L	PVDP6(A3),A2		; Pattern table.
; 1. The sprites on screen, in table order (SCSpr, for the per-line limit).
; Those that can collide also go into SCList, sorted by top: a pixel in the
; pattern and (mode 2) a line without CC or IC. Parked blank sprites and
; the CC half of layered colour sprites can't.
	LEA	SCSpr,A4
	MOVEQ	#0,D5			; Sprites collected.
	MOVEQ	#0,D2			; ...that can collide.
	MOVEQ	#32-1,D3
SCGet:	MOVEQ	#0,D0
	MOVE.B	(A0),D0			; Y
	CMP.W	D4,D0			; End of the list.
	BEQ	SCGot
	ADDQ.W	#1,D0			; Shown from line Y+1; one that would
	MOVE.W	D0,D1			; run past line 255 starts above line 0.
	ADD.W	D6,D1
	CMP.W	#256,D1
	BLE.S	SCTop
	SUB.W	#256,D0
SCTop:	CMP.W	SCNL,D0			; Below the display: never shown.
	BGE	SCNext
	MOVE.W	D0,(A4)
	MOVEQ	#0,D0
	MOVE.B	1(A0),D0		; X
	TST.B	SCM2
	BNE.S	SCX
	BTST	#7,3(A0)		; Mode 1 EC.
	BEQ.S	SCX
	SUB.W	#32,D0
SCX:	MOVE.W	D0,2(A4)
	MOVEQ	#0,D0
	MOVE.B	2(A0),D0		; Pattern.
	TST.B	SCSI
	BEQ.S	SCPat
	AND.B	#$FC,D0
SCPat:	LSL.W	#3,D0
	LEA	(A2,D0.W),A6
	MOVE.L	A6,4(A4)
	MOVE.L	A1,8(A4)
	MOVE.L	(A6),D1			; Any pixel?
	OR.L	4(A6),D1
	TST.B	SCSI
	BEQ.S	SCBlank
	OR.L	8(A6),D1
	OR.L	12(A6),D1
	OR.L	16(A6),D1
	OR.L	20(A6),D1
	OR.L	24(A6),D1
	OR.L	28(A6),D1
SCBlank:TST.L	D1
	BEQ	SCKeep
	TST.B	SCM2
	BEQ.S	SCCan
	MOVEQ	#8-1,D1			; Mode 2: a line without CC and IC?
	TST.B	SCSI
	BEQ.S	SCCcL
	MOVEQ	#16-1,D1
SCCcL:	MOVE.B	(A1,D1.W),D0
	AND.B	#$60,D0
	BEQ.S	SCCan
	DBF	D1,SCCcL
	BRA	SCKeep
SCCan:	LEA	SCList,A3			; Insert into SCList, by top.
	MOVE.W	D2,D7
	LSL.W	#5,D7
	ADD.W	D7,A3
	MOVE.W	(A4),D0
SCIns:	CMP.L	#SCList,A3
	BEQ.S	SCInsW
	CMP.W	-32(A3),D0
	BGE.S	SCInsW
	MOVE.L	-32(A3),(A3)
	MOVE.L	-28(A3),4(A3)
	MOVE.L	-24(A3),8(A3)
	MOVE.L	-20(A3),12(A3)
	MOVE.L	-16(A3),16(A3)
	SUB.W	#32,A3
	BRA.S	SCIns
SCInsW:	MOVE.W	2(A4),D7		; Columns: X to X + width, from X - 32
	MOVE.W	D7,16(A3)		; if some line has EC (mode 2).
	ADD.W	D6,D7
	MOVE.W	D7,18(A3)
	TST.B	SCM2
	BEQ.S	SCInsE
	MOVEQ	#8-1,D7
	TST.B	SCSI
	BEQ.S	SCEcL
	MOVEQ	#16-1,D7
SCEcL:	TST.B	(A1,D7.W)
	BMI.S	SCEcY
	DBF	D7,SCEcL
	BRA.S	SCInsE
SCEcY:	SUB.W	#32,16(A3)
SCInsE:	MOVE.W	D0,(A3)			; Top,
	ADD.W	D6,D0
	MOVE.W	D0,2(A3)		; bottom (one past),
	MOVE.W	2(A4),4(A3)		; X,
	MOVE.W	D5,6(A3)		; number in SCSpr,
	MOVE.L	4(A4),8(A3)		; pattern,
	MOVE.L	A1,12(A3)		; colours.
	ADDQ.W	#1,D2
SCKeep:	ADD.W	#16,A4
	ADDQ.W	#1,D5
SCNext:	ADDQ.W	#4,A0
	ADD.W	#16,A1
	DBF	D3,SCGet
SCGot:	CMP.W	#2,D2			; Fewer than two can collide.
	BCS	SCEnd
	MOVE.W	D5,SCN
	MOVE.W	D2,SCM
; 2. Sweep SCList: for sprite J, the earlier ones (by top) whose lines reach
; J's top; all are SCH high, so the first that ends above J ends the scan.
; Then columns close enough; 3. then line by line.
	MOVEQ	#1,D7
SCJ:	CMP.W	SCM,D7
	BGE	SCEnd
	MOVE.W	D7,D1
	LSL.W	#5,D1
	LEA	SCList,A4
	ADD.W	D1,A4
	LEA	-32(A4),A5
	MOVE.W	D7,D6
	SUBQ.W	#1,D6
	MOVE.W	(A4),D0			; Top of J,
	MOVE.W	16(A4),D3		; its columns.
	MOVE.W	18(A4),D4
SCI:	CMP.W	2(A5),D0		; I ends above J: so do all before it.
	BGE.S	SCJNx
	CMP.W	16(A5),D4		; Columns overlap?
	BLE.S	SCIf
	CMP.W	18(A5),D3
	BLT.S	SCPair
SCIf:	SUB.W	#32,A5
	DBF	D6,SCI
SCJNx:	ADDQ.W	#1,D7
	BRA.S	SCJ
SCPair:	CMP.W	SCBandF,D0		; Lines both cover: D0 (J's top, from
	BGE.S	SCP1			; the band's first line, 0 or more) to
	MOVE.W	SCBandF,D0		; I's bottom (to the end of the display
SCP1:	MOVE.W	2(A5),D1		; and of the band), less one.
	CMP.W	SCNL,D1
	BLE.S	SCP1b
	MOVE.W	SCNL,D1
SCP1b:	CMP.W	SCBandF+2,D1
	BLE.S	SCP2
	MOVE.W	SCBandF+2,D1
SCP2:	CMP.W	D1,D0
	BGE	SCINx
	MOVE.W	D1,SCHi
	MOVE.W	6(A4),D1		; The later one in the table decides
	CMP.W	6(A5),D1		; whether both are shown on a line.
	BCC.S	SCP3
	MOVE.W	6(A5),D1
SCP3:	MOVE.B	D1,SCRk
SCL:	MOVE.W	D0,D2			; Pattern rows.
	SUB.W	(A5),D2
	MOVE.W	D0,D3
	SUB.W	(A4),D3
	TST.B	SCMag
	BEQ.S	SCR1
	LSR.W	#1,D2
	LSR.W	#1,D3
SCR1:	MOVE.W	4(A5),D4		; X of I and J.
	MOVE.W	4(A4),D5
	TST.B	SCM2
	BEQ.S	SCVis
	MOVE.L	12(A5),A6		; Mode 2: the line's colour bytes.
	MOVE.B	(A6,D2.W),D1
	AND.B	#$60,D1			; CC or IC
	BNE	SCLNx
	TST.B	(A6,D2.W)		; EC
	BPL.S	SCE1
	SUB.W	#32,D4
SCE1:	MOVE.L	12(A4),A6
	MOVE.B	(A6,D3.W),D1
	AND.B	#$60,D1
	BNE	SCLNx
	TST.B	(A6,D3.W)
	BPL.S	SCVis
	SUB.W	#32,D5
SCVis:	TST.B	SCCutOK			; Both shown on line D0 (among the
	BEQ	SCCutMk			; first SCLim there)?
SCCutBk:MOVE.B	(SCCut.L,D0.W),D1
	CMP.B	SCRk,D1
	BLS	SCLNx
	MOVE.L	8(A5),A6		; Row patterns, leftmost pixel in bit 31.
	SCPATT	D2,A6
	MOVE.L	8(A4),A6
	SCPATT	D3,A6
	SUB.W	D4,D5			; D5 = Xj - Xi.
	BMI.S	SCDNeg
	CMP.W	#32,D5
	BGE	SCLNx
	LSR.L	D5,D3
	AND.L	D3,D2			; Common pixels, column 0 at Xi.
	BRA.S	SCClip
SCDNeg:	NEG.W	D5
	CMP.W	#32,D5
	BGE	SCLNx
	LSR.L	D5,D2
	AND.L	D3,D2			; Column 0 at Xj.
	SUB.W	D5,D4
SCClip:	TST.L	D2
	BEQ.S	SCLNx
	TST.W	D4			; Left of the screen: not shown.
	BPL.S	SCClip2
	MOVE.W	D4,D5
	NEG.W	D5
	CMP.W	#32,D5
	BGE.S	SCLNx
	MOVEQ	#-1,D1
	LSR.L	D5,D1
	AND.L	D1,D2
SCClip2:MOVE.W	#256,D5			; Right of column 255: not shown.
	SUB.W	D4,D5
	CMP.W	#32,D5
	BGE.S	SCClip3
	MOVEQ	#-1,D1
	LSR.L	D5,D1
	NOT.L	D1
	AND.L	D1,D2
SCClip3:TST.L	D2
	BNE	SCHitY
SCLNx:	ADDQ.W	#1,D0
	CMP.W	SCHi,D0
	BLT	SCL
SCINx:	MOVE.W	(A4),D0			; Back to the sweep.
	MOVE.W	16(A4),D3
	MOVE.W	18(A4),D4
	BRA	SCIf

; SCCut[line] = number (in SCSpr) of the first sprite not shown on that line
; (every sprite counts, blank or not). Built once per check, when a pair
; first reaches the pixel test. Keeps D0, D2-D7, A4, A5.
SCCutMk:
	MOVEM.L	D0/D2-D3,SCCutSv
	LEA	SCCnt,A6
	MOVEQ	#(256/4)-1,D1
SCCutC:	CLR.L	(A6)+			; SCCnt: 0,
	DBF	D1,SCCutC
	MOVEQ	#(256/4)-1,D1		; SCCut: $FF.
SCCutF:	MOVE.L	#-1,(A6)+
	DBF	D1,SCCutF
	LEA	SCSpr,A6
	MOVEQ	#0,D3			; Sprite number.
SCCutS:	MOVE.W	(A6),D0			; Lines D0..D0+SCH-1, clipped.
	MOVE.W	SCH,D2
	SUBQ.W	#1,D2
SCCutL:	TST.W	D0
	BMI.S	SCCutN
	CMP.W	SCNL,D0
	BGE.S	SCCutX
	ADDQ.B	#1,(SCCnt.L,D0.W)
	MOVE.B	(SCCnt.L,D0.W),D1
	CMP.B	SCLim+1,D1
	BLS.S	SCCutN
	CMP.B	#$FF,(SCCut.L,D0.W)
	BNE.S	SCCutN
	MOVE.B	D3,(SCCut.L,D0.W)
SCCutN:	ADDQ.W	#1,D0
	DBF	D2,SCCutL
SCCutX:	ADD.W	#16,A6
	ADDQ.W	#1,D3
	CMP.W	SCN,D3
	BLT.S	SCCutS
	ST	SCCutOK
	MOVEM.L	SCCutSv,D0/D2-D3
	BRA	SCCutBk
SCHitY:
	IFD	TURBOR
	TST.B	TRHw
	BEQ.S	SCHitN
	ST	(TRSCTab.L,D0.W)	; (turbo R) the line, then the rest
	BRA	SCLNx
SCHitN:
	ENDC
	ST	SCHit
SCEnd:	MOVEM.L	SCSave,D0-D7/A0-A6
	IFD	TURBOR
	TST.B	TRHw
	BNE	TRSCAft
	ENDC
	IFD	SCDISCARD		; (Cost A/B: check, but report nothing.)
	SF	SCHit
	ENDC
	TST.B	SCHit
	BEQ	SCBack
	OR.B	#$20,D1
	BRA	SCBack

	IFD	TURBOR
; (turbo R) Sprite collision per line, as openMSX: the flag is set as the
; beam passes a line where two sprites meet; reading S#0 clears it, and the
; next such line sets it again. The FS-A1GT opening's R800 logo uses this
; as a raster sync (7A1Eh: polls S#0 bit 5, then writes R#26/27 for the
; line). SCCalc runs once a frame, at the first S#0 read after the frame
; ends, on the sprite tables as they are then, and marks every line with a
; collision in TRSCTab; the table is the next frame's. A read reports the
; lines from TRSCNx up to the beam (CurLine). At the frame end the lines
; not reported yet (the frame just ended) come first, then the new table;
; read in the blank, it waits for line 0 (TRSCVb). D1 = S#0 so far; D2
; kept (SCBack); no stack (A7 is the Restas table).
TRSC:
	MOVE.L	D2,TRSCD2
	TST.B	SCPend
	BEQ.S	TRSCRep
	MOVE.W	TRSCNx,D2		; The ended frame's lines not reported.
TRSCt:	TST.B	(TRSCTab.L,D2.W)
	BEQ.S	TRSCt1
	OR.B	#$20,D1
	BRA.S	TRSCt2
TRSCt1:	ADDQ.W	#1,D2
	CMP.W	#256,D2
	BCS.S	TRSCt
TRSCt2:	MOVE.L	A0,TRSCA0		; New table.
	LEA	TRSCTab,A0
	MOVEQ	#(256/4)-1,D2
TRSCc:	CLR.L	(A0)+
	DBF	D2,TRSCc
	MOVE.L	TRSCA0,A0
	CLR.W	TRSCNx
	MOVE.W	#192,D2			; Read in the blank: the table waits for
	BTST	#7,DVDP9(A3)		; line 0.
	BEQ.S	TRSCb
	MOVE.W	#212,D2
TRSCb:	MOVE.W	D2,TRSCNL
	CMP.W	CurLine(A3),D2
	SLS	TRSCVb
	MOVE.L	TRSCD2,D2
	BRA	SCCalc			; (back at TRSCAft, D2 as it was)
TRSCAft:
	MOVE.L	D2,TRSCD2
TRSCRep:
	TST.B	TRSCVb
	BEQ.S	TRSCr0
	MOVE.W	CurLine(A3),D2
	CMP.W	TRSCNL,D2
	BCC.S	TRSCX			; Still in the blank.
	SF	TRSCVb
TRSCr0:	MOVE.W	TRSCNx,D2
TRSCr:	CMP.W	CurLine(A3),D2
	BGT.S	TRSCX			; Beam not there yet.
	CMP.W	#256,D2
	BCC.S	TRSCX
	TST.B	(TRSCTab.L,D2.W)
	BEQ.S	TRSCr1
	OR.B	#$20,D1
TRSCr1:	ADDQ.W	#1,D2
	MOVE.W	D2,TRSCNx
	BRA.S	TRSCr
TRSCX:	MOVE.L	TRSCD2,D2
	BRA	SCBack

TRSCD2:	DC.L	0
TRSCA0:	DC.L	0
TRSCNx:	DC.W	0			; Next line not reported.
TRSCNL:	DC.W	0			; Display lines (192, 212).
TRSCVb:	DC.B	0			; Table waits for line 0.
	EVEN
	ENDC

IVDP0Spr:
	MOVE.B	Estado(A3),D1
	MOVE.B	#$20,Estado(A3)		; Colisi�n de sprites ON.
	RTS

; -------------------------------------------------

; FHWINB: S#1 FH with IE1 off is up from the match (the right border of the
; line, where AmiMSX starts its line and raises FH, InterHor) to the start
; of the next left border: 288 VDP clocks, 316 in the text modes (openMSX
; VDP::readStatusReg; measured on the Zanac EX title: FH from VBlank + 1.79
; to + 2.0 lines for a match on line 213). It was up the whole line. \1 a
; line in counter units, \2 \3 the window (graphic, text modes). Clears
; DVDPS1 bit 0 past the window. Trashes D1 (its high word too).
FHWINB:	MACRO
	MOVE.W	(A3),D1			; The line's cycles left (an EI's forced
	TST.B	EIForce			; line end, MiraInterEI: the cycles
	BEQ.S	\@f			; it put aside count).
	ADD.W	EISave,D1
\@f:	CMP.W	#\1,D1
	BLE.S	\@l
	SUB.W	#(VPeriodNTSC-256)*\1,D1 ; The frame's last stretch (CurLine
	BTST	#1,DVDP9(A3)		; 255: lines 255 to the end in one go,
	BEQ.S	\@l			; MiraInter255): FH's line is its first.
	SUB.W	#(VPeriodPAL-VPeriodNTSC)*\1,D1
\@l:	BTST	#4,ScrModo(A3)		; M1: TEXT1, TEXT2.
	BNE.S	\@t
	CMP.W	#\1-\2,D1
	BRA.S	\@c
\@t:	CMP.W	#\1-\3,D1
\@c:	BGT.S	\@x
	BCLR	#0,DVDPS1(A3)		; Past the window: FH down.
\@x:
	ENDM
; FHWIN: FHWINB for the build (turbo R: 7.16 MHz ticks, 456 a line in Z80
; mode, 397 in R800 mode: 288 and 316 VDP clocks = 84 and 92).
FHWIN:	MACRO
	IFD	R8SITE
	TST.B	R800Mode
	BNE.W	\@R
	FHWINB	HPeriod,48*ZCYC,53*ZCYC
	BRA.W	\@E
\@R:	FHWINB	397,84,92
\@E:
	ELSEIF
	FHWINB	HPeriod,48,53
	ENDC
	ENDM

IVDP1:
	SF	PetInt38(A3)
	BTST	#0,DVDPS1(A3)		; FH up with IE1 off: only in its window
	BEQ	IVDP1g			; (FHWIN).
	BTST	#4,DVDP0(A3)
	BNE	IVDP1g
	FHWIN
IVDP1g:	MOVEQ	#0,D1
	MOVE.B	DVDPS1(A3),D1
	BCLR	#0,DVDPS1(A3)		; Interrupci�n Horizontal.
;	BCHG	#7,DVDPS1(A3)		; Lightpen.
;	BSET	#2,D1			; Activaci�n modo MSX2+
	RTS

; -------------------------------------------------

; (4.3) S#2 CE: busy until the command's end time (CETime). D1 only.
CEPOLL:	MACRO
	IFND	NOCETIME
	TST.B	CEPend
	BEQ.S	\@X
	MOVE.W	CmdFrN,D1
	SUB.W	CEEndFr,D1
	BMI.S	\@B			; End in a later frame: busy.
	BNE.S	\@D			; In an earlier one: done.
	MOVE.W	CurLine(A3),D1
	CMP.W	CEEndL,D1
	BCS.S	\@B
	BHI.S	\@D
	MOVE.W	(A3),D1			; The end line: cycles left count down.
	CMP.W	CEEndLeft,D1
	BLE.S	\@D
\@B:	BSET	#0,D2
	BRA.S	\@X
\@D:	SF	CEPend
\@X:
	ENDC
	ENDM
; (5.2) S#2 HR (bit 5) and VR (bit 6) as the V99x8 gives them, measured in
; openMSX with tools/make_hrtest.py (Docs/agent_notes/hr_timing.md). HR is 1
; from the right border, where FH comes, for 312 VDP clocks (52 Z80 cycles),
; 404 (68) in the text modes, on every line, VBlank too; R#18 moves FH and HR
; together. AmiMSX raises FH at the line start (InterHor), so HR is 1 for the
; line's first 52 (68) cycles. (Was: its last 42, in every mode, and a 256
; cycle period on the frame's last line, 255-312.) VR is 1 from the VBlank
; interrupt (line 192 or 212, R#9 LN: MiraInter192/212) to one line before
; line 0: 193 or 213 lines of VR 0 (was 212 lines, LN ignored).
; HRVRB \1 a line in counter units, \2 \3 the cycles left down to which HR
; is 1 (graphic, text modes); clears D2 bit 5/6 when HR/VR are 0. Trashes D1
; (its high word too: the caller ends with MOVEQ #0,D1). A line end runs
; when the counter goes below 0: 0 left is still the old line, and a line's
; first instruction sees a line - 1 at most (where FH shows): HR for the 52
; (68) cycles from there, as openMSX shows them from FH on.
HRVRB:	MACRO
	MOVE.W	(A3),D1			; The line's cycles left (an EI's forced
	TST.B	EIForce			; line end, MiraInterEI: the cycles
	BEQ.S	\@f			; it put aside count).
	ADD.W	EISave,D1
\@f:	SWAP	D1
	MOVE.W	CurLine(A3),D1
	CMP.W	#255,D1			; The frame's last line (255 to its end):
	BNE.S	\@d			; VR 0 again for the last line.
	SWAP	D1
	CMP.W	#\1,D1
	BGE.S	\@h
	BCLR	#6,D2
	BRA.S	\@h
\@d:	BTST	#7,DVDP9(A3)		; The display lines: 212 (LN) or 192.
	BNE.S	\@l
	CMP.W	#192,D1
	BRA.S	\@c
\@l:	CMP.W	#212,D1
\@c:	BCC.S	\@v
	BCLR	#6,D2
\@v:	SWAP	D1
\@h:	TST.W	D1			; None left: the line end hasn't run
	BLE.S	\@n			; yet (FH not up either): HR 0.
	CMP.W	#\1,D1
	BLS.S	\@x
	EXT.L	D1			; More than a line (the last line): the
	DIVU.W	#\1,D1			; place in it, left mod a line (0 is
	SWAP	D1			; still the line before, as below).
\@x:	CMP.W	#\2,D1
	BCC.S	\@r
	CMP.W	#\3,D1
	BCS.S	\@n
	BTST	#4,ScrModo(A3)		; M1: TEXT1, TEXT2.
	BNE.S	\@r
\@n:	BCLR	#5,D2
\@r:
	ENDM
; HRVR: HRVRB for the build. Turbo R: the counter runs in 7.16 MHz ticks,
; 456 a line in Z80 mode (52 Z80 cycles = 104), 397 in R800 mode (the line's
; 228 Z80 cycles: 52 = 90.5).
HRVR:	MACRO
	IFD	R8SITE
	TST.B	R800Mode
	BNE.W	\@R
	HRVRB	HPeriod,HPeriod-104,HPeriod-136
	BRA.W	\@E
\@R:	HRVRB	397,397-91,397-118
\@E:
	ELSEIF
	HRVRB	HPeriod,HPeriod-52,HPeriod-68
	ENDC
	ENDM
IVDP2:
	MOVE.B	DVDPS2(A3),D2
	OR.B	#$6C,D2		;  HR, VR 1 (cleared by HRVR)

	HRVR

; (5.3) TR (bit 7) as the V9958 keeps it: 1 from an LMMC, HMMC or LMCM
; start (HMMCont, LMCM, the SCREEN 8 and RTG SCREEN 5 starts), still 1
; after an LMMC/HMMC ends and through later commands, 0 after an R#44
; write with no command running (V2CNoCopy) and after LMCM's last dot
; (IVDP7). Measured in openMSX 21 (FS-A1GT); 0 at power-on. (Was the
; busy bit of the read before, or 1 always with the $6E option.)

;;;	BCHG	#1,DVDPS2(A3)		; Muestra de campo.

	CEPOLL
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	RTS

	CNOP	0,8

; -------------------------------------------------
; -------------------------------------------------

IVDP2060:
	MOVE.B	DVDPS2(A3),D2
	OR.B	#$6C,D2		;  HR, VR 1 (cleared by HRVR)

	HRVR

; (5.3) TR as stored (IVDP2).

;;;	BCHG	#1,DVDPS2(A3)		; Muestra de campo.

	CEPOLL
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	RTS

; -------------------------------------------------
; -------------------------------------------------

IVDPN:
	NOT.B	POPIN
	MOVE.B	POPIN,D1

	RTS
	CNOP	0,8
POPIN:	DC.W	0

; -------------------------------------------------

IVDP3:
	MOVE.W	$DFF00A,D1
	RTS

; -------------------------------------------------

IVDP5:
	MOVE.W	$DFF00A,D1
	LSR.W	#8,D1
	RTS

; -------------------------------------------------

IVDP8:					; (4.4) S#8/S#9: SRCH's X (SrchBX).
	MOVEQ	#0,D1
	MOVE.B	SrchBX+1,D1
	RTS
IVDP9:
	MOVEQ	#0,D1
	MOVE.B	SrchBX,D1
	RTS

IVDP7:
	BTST	#0,DVDPS2(A3)		; �Ejecuci�n terminada?
	BNE.S	IVDP7Con
	MOVE.B	COLREAD(A3),D1
	RTS
	CNOP	0,8
IVDP7Con:
	MOVEM.L	D0-D7/A0-A6,BUFER(A3)
	MOVE.L	(SP)+,PilaIVDP7

	MOVE.L	MODOPantV7(PC),A4

	MOVE.W	DVDPSY2(A3),D1
	MULU	$2A(A4),D1
	MOVEQ	#0,D0
	MOVE.W	DVDPSX2(A3),D0
	MOVE.W	D0,D4
	MOVE.W	$28(A4),D2
	LSR.W	D2,D0
	ADD.L	D0,D1

	NOT.W	D4
	AND.W	$28(A4),D4
	MULU	$20(A4),D4

	MOVE.B	$22(A4),D3
	JSR	([$24.W,A4])
	LSR.B	D4,D1
	AND.B	D3,D1
	MOVE.B	D1,COLREAD(A3)


	MOVEQ	#1,D0
	BTST	#2,DVDPARG(A3)
	BEQ.S	vLMCMDESX
	MOVEQ	#-1,D0
vLMCMDESX:
	ADD.W	D0,DVDPSX2(A3)


	SUBQ.W	#1,CONTA2CX(A3)
	BNE.S	vLMCMCON0

	MOVE.W	DVDPSX(A3),DVDPSX2(A3)
	MOVE.W	CONTA3CX(A3),CONTA2CX(A3)	; (5.8) (LMCM)


	MOVEQ	#1,D0
	BTST	#3,DVDPARG(A3)
	BEQ.S	vLMCMDESY
	MOVEQ	#-1,D0
vLMCMDESY:
	ADD.W	D0,DVDPSY2(A3)

	SUBQ.W	#1,CONTA2C(A3)
	BNE.S	vLMCMCON0
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n terminada.
	BCLR	#7,DVDPS2(A3)		; (5.3) TR 0: no more dots.
vLMCMCON0:


	MOVE.L	PilaIVDP7(PC),-(SP)
	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	MOVE.B	COLREAD(A3),D1
	RTS

PilaIVDP7:	DC.L	0
MODOPantV7:	DC.L	MODO5DATS

; ---------------------------------------------------------
; -------------------------------------------------
; -------------------------------------------------


;	 ----------------------------
;	- Emulaci�n de Screens 0,1,2 -
;	 ----------------------------

	CNOP	0,8
PRINT0:
	MOVE.L	#COPPER0,NEXTCOPP
	MOVE.W	([COL00.W,PC]),COLOR0+2	; Color del Borde.
	MOVE.W	([COL01.W,PC]),COLOR0+6	; Color del Lapiz.
	TST.B	ACTODO(A3)
	BNE	ACTUALIZA0
	BSR	PREPARATXT0	; Actualiza Gfx De caracteres ya impresos.
	BSR	COPIATXT0	; Actualiza Pantalla.
	RTS

	CNOP	0,8
PRINT9:
	MOVE.L	#COPPER9,NEXTCOPP
	MOVE.W	([COL00.W,PC]),COLOR9+2	 ; Color del Borde.
	MOVE.W	([COL01.W,PC]),COLOR9+6	 ; Color del Lapiz.
	MOVE.W	([COL02.W,PC]),COLOR9+14 ; Color del Lapiz 2.
	MOVE.W	([COL03.W,PC]),COLOR9+10 ; Color del Lapiz 3.
	BSR	MIRAFLASH
	TST.B	ACTODO(A3)
	BNE	ACTUALIZA9
	BSR	PREPARATXT9	; Actualiza Gfx De caracteres ya impresos.
	BSR	COPIATXT9	; Actualiza Pantalla.
	RTS

*****************************************************

	CNOP	0,8
PRINT1:
	MOVEQ	#0,D1
	MOVE.B	MCAGA+10,D1
	LSL.W	#1,D1
	ADD.W	#$180,D1
	MOVE.W	D1,COLOR2
	MOVE.W	D1,COLOR2B
	MOVE.W	([COL00.W,PC]),COLOR2+2	 ; Color del Borde.
	MOVE.W	([COL00.W,PC]),COLOR2B+2 ; Color del Borde.
	BSR	TRANSSPR	; Actualiza Gfx Sprites.
	BSR	IMPSPR		; Actualiza Coor. Sprites
	BSR	MIRACOLOR	; Actualiza Color de caracteres ya impresos.
	TST.B	ACTODO(A3)
	BNE.S	ACTUTODO1
	BSR	PREPARATXT1	; Actualiza Gfx De caracteres ya impresos.
	BSR	TRANSBLT1	; Actualiza Gfx y colores de Caracteres.
	BSR	COPIATXT1	; Actualiza Pantalla.
	BSR	BorraSprTab	; Borra Tabla de actualizaci�n de Sprites.
	RTS

	CNOP	0,8
ACTUTODO1:
	BSR	TRANSBLT1	; Actualiza Gfx y colores de Caracteres.
	BSR	ACTUALIZA1	; Actualiza pantalla al 100%
	BSR	BorraSprTab	; Borra Tabla de actualizaci�n de Sprites.
	RTS

************************************************************

	CNOP	0,8
PRINT2:
	IFD	TRACE
	ADDQ.L	#1,TraceHdr+48		; Debug: SCREEN 2 redraws.
	ENDC
	MOVEQ	#0,D1
	MOVE.B	MCAGA+10,D1
	LSL.W	#1,D1
	ADD.W	#$180,D1
	MOVE.W	D1,COLOR2
	MOVE.W	D1,COLOR2B
	MOVE.W	([COL00.W,PC]),COLOR2+2	 ; Color del Borde.
	MOVE.W	([COL00.W,PC]),COLOR2B+2 ; Color del Borde.


	MOVE.W	#($800*4*2),SumaBpl	; Truco de UN SOLO Banco
	MOVE.W	#($100),SumaVRAM
; (Shared pattern/colour blocks: see TBloque.)
NoEsTruco:


	BSR	TRANSSPR	; Actualiza Gfx Sprites.
	BSR	IMPSPR		; Actualiza Coor. Sprites
	JSR	RendTabCheck
	TST.B	ACTODOB(A3)
	BNE	ACTUTODO2
	BSR	COPIATXT	; Actualiza Pantalla.
	BSR	PREPARATXT	; Actualiza Gfx De caracteres ya impresos.
	BSR	TRANSBLT	; Actualiza Gfx y colores de Caracteres.
	TST.B	PrepMark		; (4.1.2) Marked tiles: redraw now, from
	BEQ.S	P2NoMark		; the updated cache (as PRINT4).
	SF	PrepMark
	BSR	COPIATXT
P2NoMark:
	BSR	BorraSprTab	; Borra Tabla de actualizaci�n de Sprites.
	JMP	Planos2			; (The bank's screen: SCREEN 2 only.)

	CNOP	0,8
ACTUTODO2:
	IFD	TRACE
	ADDQ.L	#1,TraceHdr+52		; Debug: full SCREEN 2 redraws.
	ENDC
	BSR	TRANSBLT	; Actualiza Gfx y colores de Caracteres.
	BSR	ACTUALIZA	; Actualiza pantalla al 100%
	BSR	BorraSprTab	; Borra Tabla de actualizaci�n de Sprites.
	JMP	Planos2

************************************************************

	CNOP	0,8
PRINT3:
	IFD	TURBOR
	TST.B	MCBOn			; (turbo R) A SCREEN 4/5/3 frame renders
	BEQ.S	PRINT3n			; as SCREEN 5 (MCBSet).
	JMP	PRINT5
PRINT3n:
	ENDC
	MOVEQ	#0,D1
	MOVE.B	MCAGA+10,D1
	LSL.W	#1,D1
	ADD.W	#$180,D1
	MOVE.W	D1,COLOR2
	MOVE.W	D1,COLOR2B
	MOVE.W	([COL00.W,PC]),COLOR2+2	 ; Color del Borde.
	MOVE.W	([COL00.W,PC]),COLOR2B+2 ; Color del Borde.
	BSR	TRANSSPR	; Actualiza Gfx Sprites.
	BSR	IMPSPR		; Actualiza Coor. Sprites

	TST.B	ACTODO(A3)
	BNE.S	ActuTodo3

	BSR	PreparaTxt3	; Actualiza Gfx De caracteres ya impresos.
	BSR	CopiaTexto3	; Actualiza Pantalla.
	BSR	BorraSprTab	; Borra Tabla de actualizaci�n de Sprites.
	RTS

	CNOP	0,8
ActuTodo3:
	BSR	Actualiza3	; Actualiza Pantalla al 100%.
	BSR	BorraSprTab	; Borra Tabla de actualizaci�n de Sprites.
	RTS

************************************************************

	CNOP	0,8
PRINT4:
	TST.B	DbOn			; (4.0) Double buffer: VDP_Emul's COP2LC
	BEQ.S	P4NxCop			; at $FC stays the shown snapshot (the
	TST.B	DbFirst			; live COPPER4 is being rebuilt; a frame
	BEQ.S	P4NxKeep		; that overran showed it half drawn).
P4NxCop:
	MOVE.L	#COPPER4,NEXTCOPP
P4NxKeep:

; -=-=-
	TST.B	EsDone			; (6.1) done before the wait (EsPass)
	BNE.S	P4EsA
	BSR	Act_Adjust
P4EsA:
; -=-=-
	MOVEQ	#0,D1
	MOVE.B	MCAGA+10,D1
	LSL.W	#1,D1
	ADD.W	#$180,D1
	MOVE.W	D1,COLOR4
	MOVE.W	([COL00.W,PC]),COLOR4+2	 ; Color del Borde.
; -=-=-
	MOVEQ	#0,D0			; Pone Bit-Panos en copper.
	MOVE.B	VDPLinY(A3),D0

	MOVE.B	#255,D1
	SUB.B	D0,D1
	ADD.B	#IniPant+1,D1
	BCC.S	NoDesbPla4
	MOVEQ	#-1,D1
NoDesbPla4:
	SUBQ.B	#1,D1
	MOVE.B	D1,Plano4b-4


	MULU	#(32*4),D0
	ADD.L	DbScr,D0		; (4.0: the back buffer when double)
	LEA	PLANO4+2,A0
	MOVEQ	#(32),D1

	MOVE.W	D0,4(A0)
	SWAP	D0
	MOVE.W	D0,(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,12(A0)
	SWAP	D0
	MOVE.W	D0,8(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,20(A0)
	SWAP	D0
	MOVE.W	D0,16(A0)
	SWAP	D0
	ADD.L	D1,D0
	MOVE.W	D0,28(A0)
	SWAP	D0
	MOVE.W	D0,24(A0)
; -=-=-

	MOVE.W	#($800*4*2),SumaBpl	; Truco de UN SOLO Banco
	MOVE.W	#($100),SumaVRAM
; (Shared pattern/colour blocks: see TBloque.)
NoEsTruco2:
	TST.B	EsDone			; (6.1) drawn before the wait (EsPass)
	BNE.S	P4EsS
	BSR	SPRMODE6		; (4.0) Sprites first, then the tiles:
					; the sprite buffer switch then makes
					; the frame the playfield shows in
					; (BigMig: the tile pass ends well into
					; the next frame).
P4EsS:
	PERFMARK
	IFD	EDGELOG
	JSR	EdgeT0		; (debug) Lilly edge/jitter log
	ENDC

	LEA	REGS(PC),A3
	JSR	RendTabCheck
	TST.B	ACTODOB(A3)
	BNE	ACTUTODO4
	TST.B	BankSw			; Other cache bank: copy the screen.
	BNE	ACTUTODO4


	JSR	NtSrc			; (4.0) Tabla de texto (R#26: rotated).
	MOVEQ	#(4)-1,D7
	BSR	COPIATXT4	; Actualiza Pantalla.

	MOVE.W	#((32*8*4)/4)-1,D0
	MOVE.W	#(4)-1,D3
	BSR	PREPARATXT4	; Actualiza Gfx De caracteres ya impresos.
	MOVE.W	#((32*8*4)/4)-1,D0
	BSR	TRANSBLT4	; Actualiza Gfx y colores de Caracteres.
; (4.1.2) Tiles whose pattern or colour changed (PREPARATXT4 wrote their
; inverted names into the shadow) are redrawn now, from the updated cache,
; not by the next frame's pass: a mark left for the next frame is lost when
; the name changes to its inverse meanwhile (a star tile $FF erased to $00
; in Gradius 2 with the MSX2+ patch: the star stayed on screen).
	TST.B	PrepMark
	BEQ.S	P4NoMark
	SF	PrepMark
	JSR	NtSrc
	MOVEQ	#(4)-1,D7
	BSR	COPIATXT4
P4NoMark:

	PERFSUB	5			; 5: SCREEN 4 tiles (partial)
	RTS
; -=-=-
	CNOP	0,8
ACTUTODO4:
	MOVE.W	#((32*8*4)/4)-1,D0
	BSR	TRANSBLT4	; Actualiza Gfx y colores de Caracteres.
	LEA	REGS(PC),A3
	JSR	NtSrc			; (4.0) Tabla de texto (R#26: rotated).
	MOVEQ	#(4)-1,D6
	BSR	ACTUALIZA4	; Actualiza pantalla al 100%

	PERFSUB	6			; 6: SCREEN 4 full redraw
	RTS

************************************************************

	CNOP	0,8
TRANSSPR:
	LEA	REGS(PC),A3
	MOVE.B	DATOSPR,D0
	AND.B	#$03,D0			; SI and (4.1.2) MAG.
	MOVE.B	DVDP1(A3),D1
	AND.B	#$03,D1
	CMP.B	D1,D0
	BEQ.S	NOCAMS
	ST	ACTSPR(A3)
NOCAMS:	MOVE.B	D1,DATOSPR
	MOVE.L	PVDP6(A3),D0		; Pattern table not the one converted
	CMP.L	SprLastP6,D0		; last: full conversion. Decided here,
	BEQ.S	SprP6Same		; not on each R#6 write: Uridium switches
	MOVE.L	D0,SprLastP6		; R#6 for its HUD and back every frame.
	ST	ACTSPR(A3)
SprP6Same:
	BTST	#0,D1			; (4.1.2) MAG, with a bank for it:
	BEQ.S	SprNoMagT		; magnified data (SPRMAG).
	TST.L	MagBank
	BEQ.S	SprNoMagT
	BTST	#1,D1
	BNE.S	SprMag16T
	JMP	TRANSSPR8M
SprMag16T:
	JMP	TRANSSPR16M
SprNoMagT:
	BTST	#1,D1		; Mira si es imprimir spr de 8*8 o 16*16
	BEQ	TRANSSPR8
	JMP	TRANSSPR16S		; (+ split slots, at the end)

;  --------------------------------------------------------------------
; <********************************************************************>
;  --------------------------------------------------------------------

	CNOP	0,8
; ----------------------------->  Actualiza Gfx de caracteres en pantalla.
PREPARATXT0:
	LEA	REGS(PC),A3
	LEA	TAB98(PC),A5
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	D0,A5

	MOVE.L	A5,A0
	MOVE.L	A5,A1
	ADD.W	#(32*8),A1
	MOVE.W	#(((32*8)/4)/2)-1,D0
PREBUC00:
	TST.L	(A0)+
	BNE.S	PREPRUT0
	TST.L	-(A1)
	DBNE	D0,PREBUC00
	TST.W	D0
	BPL.S	PREPRUT0
	RTS
	CNOP	0,8
PREPRUT0:
	LEA	DIRVRAM,A0
	ADD.L	PVDP2(A3),A0		; Tabla de texto.
	LEA	TXT2(PC),A1
	MOVEQ	#0,D1
	MOVE.W	#((40*24)/4)-1,D0
PREPBUC0:
	MOVE.L	(A0)+,D2

	MOVE.B	D2,D1
	TST.B	(A5,D1.W)
	BEQ.S	PONULO00
	NOT.B	D1
	MOVE.B	D1,3(A1)
PONULO00:LSR.W	#8,D2
	TST.B	(A5,D2.W)
	BEQ.S	PONULO10
	NOT.B	D2
	MOVE.B	D2,2(A1)
PONULO10:SWAP	D2
	MOVE.B	D2,D1
	TST.B	(A5,D1.W)
	BEQ.S	PONULO20
	NOT.B	D1
	MOVE.B	D1,1(A1)
PONULO20:LSR.W	#8,D2
	TST.B	(A5,D2.W)
	BEQ.S	PONULO30
	NOT.B	D2
	MOVE.B	D2,(A1)
PONULO30:ADDQ.W	#4,A1
	DBF	D0,PREPBUC0

	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS

	CNOP	0,8
CEROSR:	DS.L	20
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Imprime  Gfx de caracteres en pantalla.
ACTUALIZA0:
	LEA	REGS(PC),A3

	SF	ACTODO(A3)

	LEA	DIRVRAM,A1
	MOVE.L	A1,A0
	ADD.L	PVDP2(A3),A0		; Tabla de caracteres.
	ADD.L	PVDP4(A3),A1		; Tabla Gfx Caracteres VRAM

	LEA	SCREEN,A2			; Pantalla Destino Amiga.
	LEA	TXT2(PC),A4		; Tabla de texto actual en planos.
	MOVEQ	#0,D1
	MOVE.W	#(40*24)-1,D0
BUC0B:
	MOVE.B	(A0)+,D1
	MOVE.B	D1,(A4)+
	MOVEM.L	(A1,D1.W*8),D2-D3
	MOVE.B	D2,(40*24*3)(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(40*24*2)(A2)
	SWAP.W	D2
	MOVE.B	D2,(40*24*1)(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(A2)+
	MOVE.B	D3,(40*24*7)-1(A2)
	LSR.W	#8,D3
	MOVE.B	D3,(40*24*6)-1(A2)
	SWAP	D3
	MOVE.B	D3,(40*24*5)-1(A2)
	LSR.W	#8,D3
	MOVE.B	D3,(40*24*4)-1(A2)
	DBF	D0,BUC0B

	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Imprime caracteres en pantalla.
COPIATXT0:
	LEA	REGS(PC),A3
	LEA	DIRVRAM,A1
	MOVE.L	A1,A0
	ADD.L	PVDP2(A3),A0		; Tabla de caracteres.
	ADD.L	PVDP4(A3),A1		; Tabla Gfx Caracteres VRAM

	LEA	SCREEN,A2			; Pantalla Destino Amiga.
	LEA	TXT2(PC),A3		; Tabla de texto actual en planos.
	MOVE.W	#((40*24)/4)-1,D0
	MOVEQ	#0,D1
	BRA.S	BUC0

	CNOP	0,8
BUC0:
	CMP.L	(A0)+,(A3)+
	BNE.S	COPIA0R0
	ADDQ.W	#4,A2
	DBF	D0,BUC0
	RTS

	CNOP	0,8
COPIA0R0:
	MOVE.L	-4(A0),D4
	MOVE.L	-4(A3),D5

	ADDQ.W	#3,A2

	MOVE.B	D4,D1
	CMP.B	D5,D1
	BEQ.S	COPIA0R1
	MOVE.B	D1,-1(A3)
	BSR.S	COPIA0
COPIA0R1:
	SUBQ.W	#1,A2
	LSR.W	#8,D4
	LSR.W	#8,D5
	MOVE.B	D4,D1
	CMP.B	D5,D1
	BEQ.S	COPIA0R2
	MOVE.B	D1,-2(A3)
	BSR.S	COPIA0
COPIA0R2:
	SUBQ.W	#1,A2
	SWAP	D4
	SWAP	D5
	MOVE.B	D4,D1
	CMP.B	D5,D1
	BEQ.S	COPIA0R3
	MOVE.B	D1,-3(A3)
	BSR.S	COPIA0
COPIA0R3:
	SUBQ.W	#1,A2
	LSR.W	#8,D4
	LSR.W	#8,D5
	MOVE.B	D4,D1
	CMP.B	D5,D1
	BEQ.S	COPIA0R4
	MOVE.B	D1,-4(A3)
	BSR.S	COPIA0
COPIA0R4:
	ADDQ.W	#4,A2
	DBF	D0,BUC0
	RTS

	CNOP	0,8
COPIA0:
	MOVEM.L	(A1,D1.W*8),D2-D3

	MOVE.B	D2,(40*24*3)(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(40*24*2)(A2)
	SWAP.W	D2
	MOVE.B	D2,(40*24*1)(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(A2)

	MOVE.B	D3,(40*24*7)(A2)
	LSR.W	#8,D3
	MOVE.B	D3,(40*24*6)(A2)
	SWAP	D3
	MOVE.B	D3,(40*24*5)(A2)
	LSR.W	#8,D3
	MOVE.B	D3,(40*24*4)(A2)
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Actualiza Gfx de caracteres en pantalla.
MIRAFLASH:
	SUBQ.B	#1,FLASH(A3)
	BPL.S	MIRET
	SF	FLASH(A3)
	BTST	#4,NBIT9+6
	BNE.S	MODO4COL
MODO2COL:
	MOVE.B	FLASH+1(A3),D1
	BEQ.S	DOSCOL
	AND.B	#$0F,D1
	LSL.B	#3,D1
	MOVE.B	D1,FLASH(A3)
	BEQ.S	MODO4COL
DOSCOL:	MOVE.B	#$92,NBIT9+6
MIRET:	RTS
	CNOP	0,8
MODO4COL:
	MOVE.B	FLASH+1(A3),D1
	LSR.B	#4,D1
	LSL.B	#3,D1
	MOVE.B	D1,FLASH(A3)
	BEQ.S	MODO2COL
	MOVE.B	#$A2,NBIT9+6
	RTS
	CNOP	0,8
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Actualiza Gfx de caracteres en pantalla.
PREPARATXT9:
	LEA	REGS(PC),A3
	LEA	TAB98(PC),A5
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	D0,A5

	MOVE.L	A5,A0
	MOVE.L	A5,A1
	ADD.W	#(32*8),A1
	MOVE.W	#(((32*8)/4)/2)-1,D0
PREBUC09:
	TST.L	(A0)+
	BNE.S	PREPRUT9
	TST.L	-(A1)
	DBNE	D0,PREBUC09
	TST.W	D0
	BPL.S	PREPRUT9
	RTS
	CNOP	0,8
PREPRUT9:
	LEA	DIRVRAM,A0
	ADD.L	PVDP2(A3),A0		; Tabla de texto.
	MOVE.B	DVDP2(A3),D1
	AND.W	#$0003,D1
	MULU	#$400,D1
	SUB.W	D1,A0
	LEA	TXT2(PC),A1
	MOVEQ	#0,D1
	MOVE.W	#((80*27)/4)-1,D0
PREPBUC9:
	MOVE.L	(A0)+,D2

	MOVE.B	D2,D1

	TST.B	(A5,D1.W)
	BEQ.S	PONULO09
	NOT.B	D1
	MOVE.B	D1,3(A1)
PONULO09:LSR.W	#8,D2
	TST.B	(A5,D2.W)
	BEQ.S	PONULO19
	NOT.B	D2
	MOVE.B	D2,2(A1)
PONULO19:SWAP	D2
	MOVE.B	D2,D1
	TST.B	(A5,D1.W)
	BEQ.S	PONULO29
	NOT.B	D1
	MOVE.B	D1,1(A1)
PONULO29:LSR.W	#8,D2
	TST.B	(A5,D2.W)
	BEQ.S	PONULO39
	NOT.B	D2
	MOVE.B	D2,(A1)
PONULO39:ADDQ.W	#4,A1
	DBF	D0,PREPBUC9

	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR9(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS

	CNOP	0,8
CEROSR9:DS.L	20
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Imprime  Gfx de caracteres en pantalla.
ACTUALIZA9:
	LEA	REGS(PC),A3

	SF	ACTODO(A3)

	LEA	DIRVRAM,A1
	MOVE.L	A1,A0
	ADD.L	PVDP2(A3),A0		; Tabla de caracteres.
	MOVE.B	DVDP2(A3),D1
	AND.W	#$0003,D1
	MULU	#$400,D1
	SUB.W	D1,A0
	ADD.L	PVDP4(A3),A1		; Tabla Gfx Caracteres VRAM

	LEA	SCREEN,A2			; Pantalla Destino Amiga.
	LEA	TXT2(PC),A4		; Tabla de texto actual en planos.
	MOVEQ	#0,D1
	MOVE.W	#(80*27)-1,D0
BUC9B:
	MOVE.B	(A0)+,D1
	MOVE.B	D1,(A4)+
	MOVEM.L	(A1,D1.W*8),D2-D3
	MOVE.B	D2,(80*27*3)(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(80*27*2)(A2)
	SWAP.W	D2
	MOVE.B	D2,(80*27*1)(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(A2)+
	MOVE.B	D3,(80*27*7)-1(A2)
	LSR.W	#8,D3
	MOVE.B	D3,(80*27*6)-1(A2)
	SWAP	D3
	MOVE.B	D3,(80*27*5)-1(A2)
	LSR.W	#8,D3
	MOVE.B	D3,(80*27*4)-1(A2)
	DBF	D0,BUC9B


	LEA	DIRVRAM,A0
	ADD.L	PVDP3(A3),A0		; Tabla de caracteres.
	MOVE.W	DVDP3(A3),D1
	AND.W	#$0007,D1
	MULU	#$40,D1
	SUB.W	D1,A0
	LEA	SCREEN+(80*27*8),A2	; Pantalla Destino Amiga.
	LEA	TABCOL9(PC),A1
	MOVE.W	#(68)-1,D0
BUC9YA:
	MOVE.L	(A0)+,D2
	MOVE.L	D2,(A1)+
	REPT	32
	ADD.L	D2,D2
	SCS	(A2)+
	ENDR
	DBF	D0,BUC9YA


	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR9(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS

	CNOP	0,8
TABCOL9:DS.B	300
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Imprime caracteres en pantalla.
COPIATXT9:
	LEA	REGS(PC),A3
	LEA	DIRVRAM,A0
	ADD.L	PVDP3(A3),A0		; Tabla de caracteres.
	MOVE.W	DVDP3(A3),D1
	AND.W	#$0007,D1
	MULU	#$40,D1
	SUB.W	D1,A0
	LEA	SCREEN+(80*27*8),A2	; Pantalla Destino Amiga.
	LEA	TABCOL9(PC),A1
	MOVE.W	#32,D1
	MOVE.W	#(68)-1,D0
BUC9YS:
	CMP.L	(A0)+,(A1)+
	BNE.S	CAMBI9
	ADD.W	D1,A2
	DBF	D0,BUC9YS
	BRA	NOCAMBI9
	CNOP	0,8
CAMBI9:
	MOVE.L	-4(A0),D2
	MOVE.L	D2,-4(A1)
	REPT	32
	ADD.L	D2,D2
	SCS	(A2)+
	ENDR
	DBF	D0,BUC9YS
NOCAMBI9:

	LEA	DIRVRAM,A1
	MOVE.L	A1,A0
	ADD.L	PVDP2(A3),A0		; Tabla de caracteres.
	MOVE.B	DVDP2(A3),D1
	AND.W	#$0003,D1
	MULU	#$400,D1
	SUB.W	D1,A0
	ADD.L	PVDP4(A3),A1		; Tabla Gfx Caracteres VRAM

	LEA	SCREEN,A2			; Pantalla Destino Amiga.
	LEA	TXT2(PC),A3		; Tabla de texto actual en planos.
	MOVE.W	#((80*27)/4)-1,D0
	MOVEQ	#0,D1
	BRA.S	BUC9

	CNOP	0,8
BUC9:
	CMP.L	(A0)+,(A3)+
	BNE.S	COPIA9R0
	ADDQ.W	#4,A2
	DBF	D0,BUC9
	RTS

	CNOP	0,8
COPIA9R0:
	MOVE.L	-4(A0),D4
	MOVE.L	-4(A3),D5

	ADDQ.W	#3,A2

	MOVE.B	D4,D1
	CMP.B	D5,D1
	BEQ.S	COPIA9R1
	MOVE.B	D1,-1(A3)
	BSR.S	COPIA9
COPIA9R1:
	SUBQ.W	#1,A2
	LSR.W	#8,D4
	LSR.W	#8,D5
	MOVE.B	D4,D1
	CMP.B	D5,D1
	BEQ.S	COPIA9R2
	MOVE.B	D1,-2(A3)
	BSR.S	COPIA9
COPIA9R2:
	SUBQ.W	#1,A2
	SWAP	D4
	SWAP	D5
	MOVE.B	D4,D1
	CMP.B	D5,D1
	BEQ.S	COPIA9R3
	MOVE.B	D1,-3(A3)
	BSR.S	COPIA9
COPIA9R3:
	SUBQ.W	#1,A2
	LSR.W	#8,D4
	LSR.W	#8,D5
	MOVE.B	D4,D1
	CMP.B	D5,D1
	BEQ.S	COPIA9R4
	MOVE.B	D1,-4(A3)
	BSR.S	COPIA9
COPIA9R4:
	ADDQ.W	#4,A2
	DBF	D0,BUC9
	RTS

	CNOP	0,8
COPIA9:
	MOVEM.L	(A1,D1.W*8),D2-D3

	MOVE.B	D2,(80*27*3)(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(80*27*2)(A2)
	SWAP.W	D2
	MOVE.B	D2,(80*27*1)(A2)
	LSR.W	#8,D2
	MOVE.B	D2,(A2)

	MOVE.B	D3,(80*27*7)(A2)
	LSR.W	#8,D3
	MOVE.B	D3,(80*27*6)(A2)
	SWAP	D3
	MOVE.B	D3,(80*27*5)(A2)
	LSR.W	#8,D3
	MOVE.B	D3,(80*27*4)(A2)
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Actualiza Gfx de caracteres en pantalla.
PREPARATXT1:
PreparaTxt3:
	LEA	REGS(PC),A3
	LEA	TAB98(PC),A5
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	D0,A5

	MOVE.L	A5,A0
	MOVE.L	A5,A1
	ADD.W	#(32*8),A1
	MOVE.W	#(((32*8)/4)/2)-1,D0
PREBUC01:
	TST.L	(A0)+
	BNE.S	PREPRUT1
	TST.L	-(A1)
	DBNE	D0,PREBUC01
	TST.W	D0
	BPL.S	PREPRUT1
	RTS
	CNOP	0,8
PREPRUT1:
	LEA	DIRVRAM,A0
	ADD.L	PVDP2(A3),A0		; Tabla de texto.
	LEA	TXT2(PC),A1
	MOVEQ	#0,D1
	MOVE.W	#((32*24)/4)-1,D0
PREPBUC1:
	MOVE.L	(A0)+,D2

	MOVE.B	D2,D1
	TST.B	(A5,D1.W)
	BEQ.S	PONULO01
	NOT.B	D1
	MOVE.B	D1,3(A1)
PONULO01:LSR.W	#8,D2
	TST.B	(A5,D2.W)
	BEQ.S	PONULO11
	NOT.B	D2
	MOVE.B	D2,2(A1)
PONULO11:SWAP	D2
	MOVE.B	D2,D1
	TST.B	(A5,D1.W)
	BEQ.S	PONULO21
	NOT.B	D1
	MOVE.B	D1,1(A1)
PONULO21:LSR.W	#8,D2
	TST.B	(A5,D2.W)
	BEQ.S	PONULO31
	NOT.B	D2
	MOVE.B	D2,(A1)
PONULO31:ADDQ.W	#4,A1
	DBF	D0,PREPBUC1
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Actualiza color de caracteres ya impresos.
MIRACOLOR:
	LEA	REGS(PC),A3
	LEA	DIRVRAM,A0
	ADD.L	PVDP3(A3),A0		; Tabla Colores Caracteres VRAM
	LEA	TAB98(PC),A2
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	D0,A2
	LEA	COLSCR1,A1
	MOVEQ	#-1,D1
	MOVEQ	#-1,D2
	MOVEQ	#32-1,D0
COLIBUC1:
	CMP.B	(A0)+,(A1)+
	BEQ.S	COLORIGUAL
	MOVEM.L	D1-D2,(A2)
COLORIGUAL:
	ADDQ	#8,A2
	DBF	D0,COLIBUC1
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Transforma Vram MSX a GfxBlt Amiga.
TRASF1:	MACRO
	MOVE.W	(A0),D1
	MOVE.B	D7,D1
	MOVE.L	(A1,D1.L*4),D2
	ADDQ	#1,A0
	MOVEP.L	D2,\1(A2)
	ENDM
TRANSBLT1:
	LEA	REGS(PC),A3
	LEA	DIRVRAM,A0
	MOVE.L	A0,A4
	ADD.L	PVDP4(A3),A0		; Tabla Gfx Caracteres VRAM
	ADD.L	PVDP3(A3),A4		; Tabla Colores Caracteres VRAM

	LEA	TABLA7E,A1
	LEA	GFXCA,A2
	MOVE.W	#$40,D3
	MOVEQ	#0,D1

	TST.B	Modo060(A3)		; Mira si es un 060.
	BNE	TRANSBLT1060

	TST.B	ACTODO(A3)
	BNE	TRANSCHEC1

	LEA	TAB98(PC),A5
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	D0,A5
	LEA	COLSCR1(PC),A6
	MOVE.W	#($40*4),D5
	MOVE.W	#(4*8),D6
	MOVEQ	#(32)-1,D4
TRASFBUC31:
	MOVE.B	(A4)+,D7
	MOVEQ	#((8)/4)-1,D0
	CMP.B	(A6)+,D7
	BNE	OTROCOL1	
TRASFBUC21:
	TST.L	(A5)+
	BNE.S	TRANSCHECK1
	ADD.W	D6,A0
	ADD.W	D5,A2
	DBF	D0,TRASFBUC21
	DBF	D4,TRASFBUC31
	RTS
	CNOP	0,8
TRANSCHECK1:
	TST.B	-4(A5)
	BEQ.S	NOCOP01
	BSR.S	TRANSCOPY1
NOCOP01:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-3(A5)
	BEQ.S	NOCOP11
	BSR.S	TRANSCOPY1
NOCOP11:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-2(A5)
	BEQ.S	NOCOP21
	BSR.S	TRANSCOPY1
NOCOP21:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-1(A5)
	BEQ.S	NOCOP31
	BSR.S	TRANSCOPY1
NOCOP31:ADD.W	D3,A2
	ADDQ.W	#8,A0
	CLR.L	-4(A5)
	DBF	D0,TRASFBUC21
	DBF	D4,TRASFBUC31
	RTS
	CNOP	0,8
TRANSCOPY1:
	TRASF1	$00
	TRASF1	$08
	TRASF1	$10
	TRASF1	$18
	TRASF1	$20
	TRASF1	$28
	TRASF1	$30
	TRASF1	$38
	SUBQ.W	#8,A0
	RTS
	CNOP	0,8
OTROCOL1:
	MOVE.B	D7,-1(A6)
	MOVEQ	#(8)-1,D0
TRASFBUCB1:
	TRASF1	$00
	TRASF1	$08
	TRASF1	$10
	TRASF1	$18
	TRASF1	$20
	TRASF1	$28
	TRASF1	$30
	TRASF1	$38
	ADD.W	D3,A2
	DBF	D0,TRASFBUCB1
	CLR.L	(A5)+
	CLR.L	(A5)+
	DBF	D4,TRASFBUC31
	RTS
	CNOP	0,8
TRANSCHEC1:
	SF	ACTODO(A3)
	MOVEQ	#(32)-1,D4
TRASFBUC01:
	MOVE.B	(A4)+,D7
	MOVEQ	#(8)-1,D0
TRASFBUC1:
	TRASF1	$00
	TRASF1	$08
	TRASF1	$10
	TRASF1	$18
	TRASF1	$20
	TRASF1	$28
	TRASF1	$30
	TRASF1	$38
	ADD.W	D3,A2
	DBF	D0,TRASFBUC1
	DBF	D4,TRASFBUC01

	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR1(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS

	CNOP	0,8
CEROSR1:DS.L	20
	CNOP	0,8
COLSCR1:DS.B	36


TRASF16:MACRO
	MOVE.W	(A0),D1
	MOVE.B	D7,D1
	MOVE.L	(A1,D1.L*4),D2
	ADDQ	#1,A0
	MOVE.B	D2,\1+6(A2)
	LSR.W	#8,D2
	MOVE.B	D2,\1+4(A2)
	SWAP	D2
	MOVE.B	D2,\1+2(A2)
	LSR.W	#8,D2
	MOVE.B	D2,\1(A2)
	ENDM

	CNOP	0,8
TRANSBLT1060:

	TST.B	ACTODO(A3)
	BNE	TRANSCHEC16

	LEA	TAB98(PC),A5
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	D0,A5
	LEA	COLSCR1(PC),A6
	MOVE.W	#($40*4),D5
	MOVE.W	#(4*8),D6
	MOVEQ	#(32)-1,D4
TRASFBUC316:
	MOVE.B	(A4)+,D7
	MOVEQ	#((8)/4)-1,D0
	CMP.B	(A6)+,D7
	BNE	OTROCOL16	
TRASFBUC216:
	TST.L	(A5)+
	BNE.S	TRANSCHECK16
	ADD.W	D6,A0
	ADD.W	D5,A2
	DBF	D0,TRASFBUC216
	DBF	D4,TRASFBUC316
	RTS
	CNOP	0,8
TRANSCHECK16:
	TST.B	-4(A5)
	BEQ.S	NOCOP016
	BSR.S	TRANSCOPY16
NOCOP016:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-3(A5)
	BEQ.S	NOCOP116
	BSR.S	TRANSCOPY16
NOCOP116:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-2(A5)
	BEQ.S	NOCOP216
	BSR.S	TRANSCOPY16
NOCOP216:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-1(A5)
	BEQ.S	NOCOP316
	BSR.S	TRANSCOPY16
NOCOP316:ADD.W	D3,A2
	ADDQ.W	#8,A0
	CLR.L	-4(A5)
	DBF	D0,TRASFBUC216
	DBF	D4,TRASFBUC316
	RTS
	CNOP	0,8
TRANSCOPY16:
	TRASF16	$00
	TRASF16	$08
	TRASF16	$10
	TRASF16	$18
	TRASF16	$20
	TRASF16	$28
	TRASF16	$30
	TRASF16	$38
	SUBQ.W	#8,A0
	RTS
	CNOP	0,8
OTROCOL16:
	MOVE.B	D7,-1(A6)
	MOVEQ	#(8)-1,D0
TRASFBUCB16:
	TRASF16	$00
	TRASF16	$08
	TRASF16	$10
	TRASF16	$18
	TRASF16	$20
	TRASF16	$28
	TRASF16	$30
	TRASF16	$38
	ADD.W	D3,A2
	DBF	D0,TRASFBUCB16
	CLR.L	(A5)+
	CLR.L	(A5)+
	DBF	D4,TRASFBUC316
	RTS
	CNOP	0,8
TRANSCHEC16:
	SF	ACTODO(A3)
	MOVEQ	#(32)-1,D4
TRASFBUC016:
	MOVE.B	(A4)+,D7
	MOVEQ	#(8)-1,D0
TRASFBUC16:
	TRASF16	$00
	TRASF16	$08
	TRASF16	$10
	TRASF16	$18
	TRASF16	$20
	TRASF16	$28
	TRASF16	$30
	TRASF16	$38
	ADD.W	D3,A2
	DBF	D0,TRASFBUC16
	DBF	D4,TRASFBUC016

	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR1(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Copia Caracteres en Pantalla.
COPIATXT1:
	LEA	TXT2(PC),A1

	LEA	REGS(PC),A3
	LEA	DIRVRAM,A0
	ADD.L	PVDP2(A3),A0		; Tabla de texto.

	LEA	SCREEN,A4			; Pantalla Destino Amiga.
	LEA	GFXCA,A5

	LEA	$DFF002,A6
ESPBLTT1:BTST	#$E,(A6)
	BNE.S	ESPBLTT1
	MOVE.W	#$0DFC,$40-2(A6)	; Datos para Blitter.
	MOVE.W	#$8000,$42-2(A6)
	MOVE.W	#0,$64-2(A6)
	MOVE.W	#0,$62-2(A6)
	MOVE.W	#32-2,$66-2(A6)
	MOVE.L	#-1,$44-2(A6)

	MOVE.W	#(32*4*8)-32,D5
	MOVE.W	#(32*$40)+1,D3
	MOVEQ	#$E,D7
	MOVE.W	#(8*3)-1,D0
COPIABUC1Z:
	MOVE.W	#(32/4)-1,D4
COPIABUCZ:
	CMP.L	(A0)+,(A1)+
	BEQ.S	NOCOPIA2Z

	MOVE.L	-4(A0),D2
	MOVE.L	D2,D6
	MOVEQ	#0,D1
	SWAP	D2
	CMP.W	-4(A1),D2
	BEQ.S	NOCOPIA22Z
	MOVE.B	D2,D1
	LSL.W	#3,D1
	LEA	(A5,D1.W*8),A2
	LSR.W	#8,D2
	LSL.W	#3,D2
	LEA	(A5,D2.W*8),A3
	BTST	D7,(A6)		; (4.0) a dummy read: BBUSY may show a
				; cycle after BLTSIZE (fast CPUs)
	BTST	D7,(A6)		; (5.6) and a second: one was not
				; enough on the PiStorm (SymbOS desktop
				; fill lost a plane, RTG)
ESPBLTP2Z:
	BTST	D7,(A6)
	BNE.S	ESPBLTP2Z
	MOVEM.L	A2-A4,$4C-2(A6)
	MOVE.W	D3,$58-2(A6)
NOCOPIA22Z:
	SWAP	D2
	CMP.W	-2(A1),D2
	BEQ.S	COPIADO2Z
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSL.W	#3,D1
	LEA	(A5,D1.W*8),A2
	LSR.W	#8,D2
	LSL.W	#3,D2
	LEA	(A5,D2.W*8),A3
	ADDQ	#2,A4
	BTST	D7,(A6)		; (4.0) a dummy read: BBUSY may show a
				; cycle after BLTSIZE (fast CPUs)
	BTST	D7,(A6)		; (5.6) and a second: one was not
				; enough on the PiStorm (SymbOS desktop
				; fill lost a plane, RTG)
ESPBLTP2BZ:
	BTST	D7,(A6)
	BNE.S	ESPBLTP2BZ
	MOVEM.L	A2-A4,$4C-2(A6)
	SUBQ	#2,A4
	MOVE.W	D3,$58-2(A6)
COPIADO2Z:
	MOVE.L	D6,-4(A1)
NOCOPIA2Z:
	ADDQ	#4,A4
	DBF	D4,COPIABUCZ
	ADD.W	D5,A4
	DBF	D0,COPIABUC1Z
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Imprime  Gfx de caracteres en pantalla.
ACTUALIZA1:
	LEA	TXT2(PC),A1

	LEA	REGS(PC),A3
	LEA	DIRVRAM,A0
	ADD.L	PVDP2(A3),A0		; Tabla de texto.

	LEA	SCREEN,A4			; Pantalla Destino Amiga.
	LEA	GFXCA,A5

	LEA	$DFF002,A6
ESPBLTA1:BTST	#$E,(A6)
	BNE.S	ESPBLTA1
	MOVE.W	#$0DFC,$40-2(A6)	; Datos para Blitter.
	MOVE.W	#$8000,$42-2(A6)
	MOVE.W	#0,$64-2(A6)
	MOVE.W	#0,$62-2(A6)
	MOVE.W	#32-2,$66-2(A6)
	MOVE.L	#-1,$44-2(A6)

	MOVE.W	#(32*4*8)-32,D5
	MOVE.W	#(32*$40)+1,D3
	MOVEQ	#$E,D7
	MOVE.W	#(8*3)-1,D0
COPIABUCA1Z:
	MOVE.W	#(32/2)-1,D4
COPIABUCAZ:
	MOVE.W	(A0)+,D2
	MOVE.W	D2,(A1)+
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSL.W	#3,D1
	LEA	(A5,D1.W*8),A2
	LSR.W	#8,D2
	LSL.W	#3,D2
	LEA	(A5,D2.W*8),A3
ESPBLTPAZ:
	BTST	D7,(A6)
	BNE.S	ESPBLTPAZ
	MOVEM.L	A2-A4,$4C-2(A6)
	MOVE.W	D3,$58-2(A6)
	ADDQ	#2,A4
	DBF	D4,COPIABUCAZ
	ADD.W	D5,A4
	DBF	D0,COPIABUCA1Z
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Imprime  Gfx de caracteres en pantalla.
Actualiza3:
	LEA	TXT2(PC),A1

	LEA	REGS(PC),A3
	LEA	DIRVRAM,A0
	MOVE.L	A0,A5
	ADD.L	PVDP2(A3),A0		; Tabla de texto.
	ADD.L	PVDP4(A3),A5		; Tabla de Colores.

	LEA	SCREEN,A4		; Pantalla Destino Amiga.
	LEA	TABLA7E,A6		; Tabla de conversi�n de Gfx (MSX=>Amiga)

	MOVE.L	#$0000F000,D1
	MOVE.W	#(32*8*4)-32,D7
	MOVEQ	#0,D2
	MOVEQ	#(6)-1,D6
Act3Buc02:
	MOVEQ	#(4)-1,D5
Act3Buc01:
	MOVEQ	#(32)-1,D4
Act3Buc00:
	MOVE.B	(A0)+,D2
	MOVE.B	D2,(A1)+
	LEA	(A5,D2.W*8),A2

	MOVE.B	(A2)+,D1			; Parte de Arriba
	MOVE.L	(A6,D1.L*4),D0

	MOVE.B	D0,(32*3)(A4)
	MOVE.B	D0,(32*3)+(32*4*1)(A4)
	MOVE.B	D0,(32*3)+(32*4*2)(A4)
	MOVE.B	D0,(32*3)+(32*4*3)(A4)
	LSR.W	#8,D0
	MOVE.B	D0,(32*2)(A4)
	MOVE.B	D0,(32*2)+(32*4*1)(A4)
	MOVE.B	D0,(32*2)+(32*4*2)(A4)
	MOVE.B	D0,(32*2)+(32*4*3)(A4)
	SWAP	D0
	MOVE.B	D0,32(A4)
	MOVE.B	D0,32+(32*4*1)(A4)
	MOVE.B	D0,32+(32*4*2)(A4)
	MOVE.B	D0,32+(32*4*3)(A4)
	LSR.W	#8,D0
	MOVE.B	D0,(A4)+
	MOVE.B	D0,(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*3)-1(A4)

	MOVE.B	(A2)+,D1			; Parte de Abajo
	MOVE.L	(A6,D1.L*4),D0

	MOVE.B	D0,(32*4*4)+(32*3)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*3)+(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*3)+(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*3)+(32*4*3)-1(A4)
	LSR.W	#8,D0
	MOVE.B	D0,(32*4*4)+(32*2)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*2)+(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*2)+(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*2)+(32*4*3)-1(A4)
	SWAP	D0
	MOVE.B	D0,(32*4*4)+32-1(A4)
	MOVE.B	D0,(32*4*4)+32+(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*4)+32+(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*4)+32+(32*4*3)-1(A4)
	LSR.W	#8,D0
	MOVE.B	D0,(32*4*4)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*4*3)-1(A4)

	DBF	D4,Act3Buc00
	ADD.W	D7,A4
	ADDQ.W	#(2),A5
	DBF	D5,Act3Buc01
	SUBQ.W	#(2*4),A5
	DBF	D6,Act3Buc02


	SF	ACTODO(A3)


	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR1(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Imprime  Gfx de caracteres en pantalla.
CopiaTexto3:
	LEA	TXT2(PC),A1

	LEA	REGS(PC),A3
	LEA	DIRVRAM,A0
	MOVE.L	A0,A5
	ADD.L	PVDP2(A3),A0		; Tabla de texto.
	ADD.L	PVDP4(A3),A5		; Tabla de Colores.

	LEA	SCREEN,A4		; Pantalla Destino Amiga.
	LEA	TABLA7E,A6		; Tabla de conversi�n de Gfx (MSX=>Amiga)

	MOVE.L	#$0000F000,D1
	MOVE.W	#(32*8*4)-32,D7
	MOVEQ	#0,D2
	MOVEQ	#(6)-1,D6
Copia3Buc02:
	MOVEQ	#(4)-1,D5
Copia3Buc01:
	MOVEQ	#(32)-1,D4
Copia3Buc00:
	CMP.B	(A0)+,(A1)+
	BNE.S	Copia3Con
	ADDQ.W	#1,A4
	DBF	D4,Copia3Buc00
	ADD.W	D7,A4
	ADDQ.W	#(2),A5
	DBF	D5,Copia3Buc01
	SUBQ.W	#(2*4),A5
	DBF	D6,Copia3Buc02


	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR1(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS

	CNOP	0,8
Copia3Con:
	MOVE.B	-1(A0),D2
	MOVE.B	D2,-1(A1)
	LEA	(A5,D2.W*8),A2

	MOVE.B	(A2)+,D1			; Parte de Arriba
	MOVE.L	(A6,D1.L*4),D0

	MOVE.B	D0,(32*3)(A4)
	MOVE.B	D0,(32*3)+(32*4*1)(A4)
	MOVE.B	D0,(32*3)+(32*4*2)(A4)
	MOVE.B	D0,(32*3)+(32*4*3)(A4)
	LSR.W	#8,D0
	MOVE.B	D0,(32*2)(A4)
	MOVE.B	D0,(32*2)+(32*4*1)(A4)
	MOVE.B	D0,(32*2)+(32*4*2)(A4)
	MOVE.B	D0,(32*2)+(32*4*3)(A4)
	SWAP	D0
	MOVE.B	D0,32(A4)
	MOVE.B	D0,32+(32*4*1)(A4)
	MOVE.B	D0,32+(32*4*2)(A4)
	MOVE.B	D0,32+(32*4*3)(A4)
	LSR.W	#8,D0
	MOVE.B	D0,(A4)+
	MOVE.B	D0,(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*3)-1(A4)

	MOVE.B	(A2)+,D1			; Parte de Abajo
	MOVE.L	(A6,D1.L*4),D0

	MOVE.B	D0,(32*4*4)+(32*3)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*3)+(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*3)+(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*3)+(32*4*3)-1(A4)
	LSR.W	#8,D0
	MOVE.B	D0,(32*4*4)+(32*2)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*2)+(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*2)+(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*2)+(32*4*3)-1(A4)
	SWAP	D0
	MOVE.B	D0,(32*4*4)+32-1(A4)
	MOVE.B	D0,(32*4*4)+32+(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*4)+32+(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*4)+32+(32*4*3)-1(A4)
	LSR.W	#8,D0
	MOVE.B	D0,(32*4*4)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*4*1)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*4*2)-1(A4)
	MOVE.B	D0,(32*4*4)+(32*4*3)-1(A4)

	DBF	D4,Copia3Buc00
	ADD.W	D7,A4
	ADDQ.W	#(2),A5
	DBF	D5,Copia3Buc01
	SUBQ.W	#(2*4),A5
	DBF	D6,Copia3Buc02


	LEA	TAB98(PC),A6
	MOVE.L	PVDP4(A3),D0		; Tabla Gfx Caracteres VRAM
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSR1(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Actualiza Gfx de caracteres en pantalla.
PREPARATXT:
	MOVE.W	#(3)-1,D3
PREPARATXT4:			; D3 = screen blocks - 1 (3 or 4 blocks of 8 rows)
	LEA	REGS(PC),A3
	MOVE.L	Txt2Ptr,A1		; Name shadow of the bank (RendTabCheck).
	MOVEQ	#0,D1
	MOVEQ	#0,D7			; Block.
PREPBLQ:
	BSR	TBloque			; A4/A5: this block's dirty flags.
	MOVE.L	A4,A0			; Anything changed in its tables?
	MOVEQ	#(256/4)-1,D0
PRECHK0:TST.L	(A0)+
	BNE.S	PREPRUT
	DBF	D0,PRECHK0
	MOVE.L	A5,A0
	MOVEQ	#(256/4)-1,D0
PRECHK1:TST.L	(A0)+
	BNE.S	PREPRUT
	DBF	D0,PRECHK1
	ADD.W	#256,A1			; No: skip its 256 names.
	BRA	PREPSIG
	CNOP	0,8
PREPRUT:
	ST	PrepMark		; (4.1.2) Marks made: PRINT2/4 redraw now.
	JSR	NtSrc			; (4.0) Tabla de texto (R#26: rotated).
	MOVE.W	D7,D0
	LSL.W	#8,D0
	ADD.W	D0,A0			; This block's names.
	MOVE.W	#((32*8)/4)-1,D0
PREPBUC:
	MOVE.L	(A0)+,D2

	MOVE.B	D2,D1
	TST.B	(A4,D1.W)
	BNE.S	PONULO0B
	TST.B	(A5,D1.W)
	BEQ.S	PONULO0
PONULO0B:NOT.B	D1
	MOVE.B	D1,3(A1)
PONULO0:LSR.W	#8,D2
	TST.B	(A4,D2.W)
	BNE.S	PONULO1B
	TST.B	(A5,D2.W)
	BEQ.S	PONULO1
PONULO1B:NOT.B	D2
	MOVE.B	D2,2(A1)
PONULO1:SWAP	D2
	MOVE.B	D2,D1
	TST.B	(A4,D1.W)
	BNE.S	PONULO2B
	TST.B	(A5,D1.W)
	BEQ.S	PONULO2
PONULO2B:NOT.B	D1
	MOVE.B	D1,1(A1)
PONULO2:LSR.W	#8,D2
	TST.B	(A4,D2.W)
	BNE.S	PONULO3B
	TST.B	(A5,D2.W)
	BEQ.S	PONULO3
PONULO3B:NOT.B	D2
	MOVE.B	D2,(A1)
PONULO3:ADDQ.W	#4,A1
	DBF	D0,PREPBUC
PREPSIG:
	ADDQ.W	#1,D7
	CMP.W	D3,D7
	BLS	PREPBLQ
	RTS

	CNOP	0,4
SumaVRAM:DC.W	$100			; (No longer used: see TBloque.)
TBlqUlt:DC.W	0			; Last screen block (TRANSBLT).
PrepMark:DC.B	0			; (4.1.2) PREPARATXT/4 inverted names in
	EVEN				; the shadow this pass (see PRINT4).

; Tables of SCREEN 2/4 screen block t (D7.W) with the TMS9918/V9938 masks:
; colour  = PVDP3B + ((t & (R#3>>5)) << 11), only R#3 bits 5-6 masking the
;           block (bits 0-4 masking characters is not supported);
; pattern = PVDP4B + ((t & R#4) << 11), R#4 bits 0-1.
; Standard values (R#3=$FF, R#4=3) give the usual contiguous 2Kb blocks;
; Uridium uses R#3=$1F/$9F, one colour table for all blocks. v3.1 assumed
; pattern = colour +/- $2000 and contiguous blocks.
; Out: A0 = colour table in DIRVRAM, D4.L = pattern - colour,
; A4/A5 = TAB98 dirty flags of the colour/pattern table. Uses D5/D6.
TBloque:
	MOVEQ	#0,D6
	MOVE.B	DVDP3+1(A3),D6		; R#3
	LSR.B	#5,D6
	AND.W	D7,D6
	AND.W	#3,D6
	LSL.L	#8,D6
	LSL.L	#3,D6
	ADD.L	PVDP3B(A3),D6		; Colour table of the block.
	MOVEQ	#0,D5
	MOVE.W	DVDP4(A3),D5		; R#4
	AND.W	D7,D5
	AND.W	#3,D5
	LSL.L	#8,D5
	LSL.L	#3,D5
	ADD.L	PVDP4B(A3),D5		; Pattern table of the block.
	LEA	DIRVRAM,A0
	ADD.L	D6,A0
	MOVE.L	D5,D4
	SUB.L	D6,D4
	LSR.L	#3,D6
	LSR.L	#3,D5
	MOVE.L	TabFlagPtr,A4		; Flags of the cache bank in use.
	ADD.L	D6,A4
	MOVE.L	TabFlagPtr,A5
	ADD.L	D5,A5
	RTS
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Transforma Vram MSX a GfxBlt Amiga.
TRASF:	MACRO
	MOVE.W	(A0,D4.L),D1
	MOVE.B	(A0)+,D1
	MOVE.L	(A1,D1.L*4),D2
	MOVEP.L	D2,\1(A2)
	ENDM
TRANSBLT:
	MOVE.W	#((32*8*3)/4)-1,D0
TRANSBLT4:			; D0 = characters/4 - 1: 3 or 4 blocks of 256.
	BTST	#6,$DFF002		; (4.0) The last COPIATXT4 blit may still
TRB4Wt:	BTST	#6,$DFF002		; read GFXCA, which this rewrites (fast
	BNE.S	TRB4Wt			; CPUs: glyphs mixed old/new).
	LEA	REGS(PC),A3
	ADDQ.W	#1,D0
	LSR.W	#6,D0
	SUBQ.W	#1,D0
	MOVE.W	D0,TBlqUlt
	LEA	TABLA7E,A1
	MOVE.L	GfxCaPtr,A2		; Cache bank in use (RendTabCheck).
	MOVE.W	#$40,D3
	MOVEQ	#0,D1
	MOVEQ	#0,D7			; Block.

	TST.B	Modo060(A3)		; Mira si es un 060.
	BNE	TRANSBLT46

	TST.B	ACTODOB(A3)
	BNE	TRANSCHEC
TRBLQ:
	BSR	TBloque
	MOVE.W	#($40*4),D5
	MOVE.W	#(4*8),D6
	MOVE.W	#(256/4)-1,D0
TRASFBUC2:
	TST.L	(A4)+
	BNE.S	TRANSCheckB
	TST.L	(A5)+
	BNE.S	TRANSCHECK
	ADD.W	D6,A0
	ADD.W	D5,A2
	DBF	D0,TRASFBUC2
	BRA	TRSIG
	CNOP	0,8
TRANSCheckB:
	ADDQ.W	#4,A5
TRANSCHECK:
	TST.B	-4(A4)
	BNE.S	NOCOP0
	TST.B	-4(A5)
	BEQ.S	NOCOP0B
NOCOP0:	BSR.S	TRANSCOPY
NOCOP0B:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-3(A4)
	BNE.S	NOCOP1
	TST.B	-3(A5)
	BEQ.S	NOCOP1B
NOCOP1:	BSR.S	TRANSCOPY
NOCOP1B:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-2(A4)
	BNE.S	NOCOP2
	TST.B	-2(A5)
	BEQ.S	NOCOP2B
NOCOP2:	BSR.S	TRANSCOPY
NOCOP2B:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-1(A4)
	BNE.S	NOCOP3
	TST.B	-1(A5)
	BEQ.S	NOCOP3B
NOCOP3:	BSR.S	TRANSCOPY
NOCOP3B:ADD.W	D3,A2
	ADDQ.W	#8,A0
	DBF	D0,TRASFBUC2
TRSIG:
	ADDQ.W	#1,D7
	CMP.W	TBlqUlt(PC),D7
	BLS	TRBLQ
	BRA	TRCLRTODO

; Clear the dirty flags only after every block is done: blocks can share
; their tables (R#3/R#4 masks), so clearing while rendering block 0 hid the
; changes from blocks 1-3 (Chikubi Ninja, SCREEN 4 with R#3=$9F R#4=0).
TRCLRTODO:
	MOVEQ	#0,D7
TRCLRB:	BSR	TBloque
	MOVEQ	#(256/4)-1,D0
TRCLRL:	CLR.L	(A4)+
	CLR.L	(A5)+
	DBF	D0,TRCLRL
	ADDQ.W	#1,D7
	CMP.W	TBlqUlt(PC),D7
	BLS	TRCLRB
	RTS
	CNOP	0,8
TRANSCOPY:
	TRASF	$00
	TRASF	$08
	TRASF	$10
	TRASF	$18
	TRASF	$20
	TRASF	$28
	TRASF	$30
	TRASF	$38
	SUBQ.W	#8,A0
	RTS
	CNOP	0,8
TRANSCHEC:
	SF	ACTODOB(A3)
TRCBLQ:
	BSR	TBloque
	MOVE.W	#256-1,D0
TRASFBUC:
	TRASF	$00
	TRASF	$08
	TRASF	$10
	TRASF	$18
	TRASF	$20
	TRASF	$28
	TRASF	$30
	TRASF	$38
	ADD.W	D3,A2
	DBF	D0,TRASFBUC
	ADDQ.W	#1,D7
	CMP.W	TBlqUlt(PC),D7
	BLS	TRCBLQ
	BRA	TRCLRTODO

	CNOP	0,8
CEROSR2:DS.L	20

TRASF6:	MACRO
	MOVE.W	(A0,D4.L),D1
	MOVE.B	(A0)+,D1
	MOVE.L	(A1,D1.L*4),D2
	MOVE.B	D2,\1+6(A2)
	LSR.W	#8,D2
	MOVE.B	D2,\1+4(A2)
	SWAP	D2
	MOVE.B	D2,\1+2(A2)
	LSR.W	#8,D2
	MOVE.B	D2,\1(A2)
	ENDM

	CNOP	0,8
TRANSBLT46:

	TST.B	ACTODOB(A3)
	BNE	TRANSCHEC6
TRBLQ6:
	BSR	TBloque
	MOVE.W	#($40*4),D5
	MOVE.W	#(4*8),D6
	MOVE.W	#(256/4)-1,D0
TRASFBUC26:
	TST.L	(A4)+
	BNE.S	TRANSCheckB6
	TST.L	(A5)+
	BNE.S	TRANSCHECK6
	ADD.W	D6,A0
	ADD.W	D5,A2
	DBF	D0,TRASFBUC26
	BRA	TRSIG6
	CNOP	0,8
TRANSCheckB6:
	ADDQ.W	#4,A5
TRANSCHECK6:
	TST.B	-4(A4)
	BNE.S	NOCOP06
	TST.B	-4(A5)
	BEQ.S	NOCOP0B6
NOCOP06:BSR.S	TRANSCOPY6
NOCOP0B6:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-3(A4)
	BNE.S	NOCOP16
	TST.B	-3(A5)
	BEQ.S	NOCOP1B6
NOCOP16:BSR.S	TRANSCOPY6
NOCOP1B6:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-2(A4)
	BNE.S	NOCOP26
	TST.B	-2(A5)
	BEQ.S	NOCOP2B6
NOCOP26:BSR.S	TRANSCOPY6
NOCOP2B6:ADD.W	D3,A2
	ADDQ.W	#8,A0
	TST.B	-1(A4)
	BNE.S	NOCOP36
	TST.B	-1(A5)
	BEQ.S	NOCOP3B6
NOCOP36:BSR.S	TRANSCOPY6
NOCOP3B6:ADD.W	D3,A2
	ADDQ.W	#8,A0
	DBF	D0,TRASFBUC26
TRSIG6:
	ADDQ.W	#1,D7
	CMP.W	TBlqUlt(PC),D7
	BLS	TRBLQ6
	BRA	TRCLRTODO
	CNOP	0,8
TRANSCOPY6:
	TRASF6	$00
	TRASF6	$08
	TRASF6	$10
	TRASF6	$18
	TRASF6	$20
	TRASF6	$28
	TRASF6	$30
	TRASF6	$38
	SUBQ.W	#8,A0
	RTS
	CNOP	0,8
TRANSCHEC6:
	SF	ACTODOB(A3)
TRCBLQ6:
	BSR	TBloque
	MOVE.W	#256-1,D0
TRASFBUC6:
	TRASF6	$00
	TRASF6	$08
	TRASF6	$10
	TRASF6	$18
	TRASF6	$20
	TRASF6	$28
	TRASF6	$30
	TRASF6	$38
	ADD.W	D3,A2
	DBF	D0,TRASFBUC6
	ADDQ.W	#1,D7
	CMP.W	TBlqUlt(PC),D7
	BLS	TRCBLQ6
	BRA	TRCLRTODO

; -----------------------------<

	CNOP	0,8
TABLABUF:
	DC.L	BUFTXT2
	DC.L	BUFTXT1

	CNOP	0,8
; ----------------------------->  Copia Caracteres en Pantalla.
COPIATXT:
	LEA	REGS(PC),A3
	JSR	NtSrc			; (4.0) Tabla de texto (R#26: rotated).

	LEA	TABLABUF(PC),A2
	MOVE.L	4(A2),A1

	MOVEQ	#32,D1
	MOVEQ	#((32*24)/32)-1,D0
COPYBUF:
	MOVEM.L	(A0)+,D2-D7/A4-A5
	MOVEM.L	D2-D7/A4-A5,(A1)
	ADD.W	D1,A1
	DBF	D0,COPYBUF

	MOVE.L	(A2),A0
	MOVE.L	4(A2),(A2)
	MOVE.L	A0,4(A2)
	MOVE.L	(A2),A0			; This frame's names, not last frame's:
					; with a screen per cache bank (Uridium's
					; two table sets) last frame's names belong
					; to the other set. (As SCREEN 4.)

	MOVEQ	#(3)-1,D7
COPIATXT4:
	TST.B	CpuTiles		; (4.4) 68040/060: tiles by the CPU.
	BNE	COPIATXTF

	MOVE.L	Txt2Ptr,A1		; Name shadow of the bank (RendTabCheck).
	MOVE.L	ScreenPtr,A4		; Screen of the bank (RendTabCheck).
	MOVE.L	GfxCaPtr,A5		; Cache bank in use (RendTabCheck).

	LEA	$DFF002,A6
ESPBLTT2:BTST	#$E,(A6)
	BNE.S	ESPBLTT2
	MOVE.W	#$0DFC,$40-2(A6)	; Datos para Blitter.
	MOVE.W	#$8000,$42-2(A6)
	MOVE.W	#0,$64-2(A6)
	MOVE.W	#0,$62-2(A6)
	MOVE.W	#32-2,$66-2(A6)
	MOVE.L	#-1,$44-2(A6)

	MOVE.W	#(32*4*8)-32,D5
	MOVE.W	#(32*$40)+1,D3
;;;	MOVEQ	#(3)-1,D7		; Est� mas arriba.
COPIABUC2:
	MOVE.W	#(8)-1,D0
COPIABUC1:
	MOVE.W	#(32/4)-1,D4
COPIABUC:
	CMP.L	(A0)+,(A1)+
	BEQ	NOCOPIA2

	MOVE.L	-4(A0),D2
	MOVE.L	D2,D6
	MOVEQ	#0,D1
	SWAP	D2
	CMP.W	-4(A1),D2
	BEQ.S	NOCOPIA22
	MOVE.B	D2,D1
	LSL.W	#3,D1
	LEA	(A5,D1.W*8),A2
	LSR.W	#8,D2
	LSL.W	#3,D2
	LEA	(A5,D2.W*8),A3
	BTST	#$E,(A6)		; (4.0) a dummy read: BBUSY may show a
				; cycle after BLTSIZE (fast CPUs)
	BTST	#$E,(A6)		; (5.6) and a second: one was not
				; enough on the PiStorm (SymbOS desktop
				; fill lost a plane, RTG)
ESPBLTP2:
	BTST	#$E,(A6)
	BNE.S	ESPBLTP2
	MOVEM.L	A2-A4,$4C-2(A6)
	MOVE.W	D3,$58-2(A6)
	DBROW				; (4.0) row drawn (double buffer)
NOCOPIA22:
	SWAP	D2
	CMP.W	-2(A1),D2
	BEQ.S	COPIADO2
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSL.W	#3,D1
	LEA	(A5,D1.W*8),A2
	LSR.W	#8,D2
	LSL.W	#3,D2
	LEA	(A5,D2.W*8),A3
	ADDQ	#2,A4
	BTST	#$E,(A6)		; (4.0) a dummy read: BBUSY may show a
				; cycle after BLTSIZE (fast CPUs)
	BTST	#$E,(A6)		; (5.6) and a second: one was not
				; enough on the PiStorm (SymbOS desktop
				; fill lost a plane, RTG)
ESPBLTP2B:
	BTST	#$E,(A6)
	BNE.S	ESPBLTP2B
	MOVEM.L	A2-A4,$4C-2(A6)
	SUBQ	#2,A4
	MOVE.W	D3,$58-2(A6)
	DBROW				; (4.0) row drawn (double buffer)
COPIADO2:
	MOVE.L	D6,-4(A1)
NOCOPIA2:
	ADDQ	#4,A4
	DBF	D4,COPIABUC
	ADD.W	D5,A4
	DBF	D0,COPIABUC1
	ADD.W	SumaBpl(PC),A5
	DBF	D7,COPIABUC2
	RTS

	CNOP	0,8
SumaBpl:DC.W	($800*4*2)

	CNOP	0,8
CONTA3:	DC.W	(32*24)/32
	CNOP	0,8
BUFTXT1:DS.B	40*30
	EVEN
BUFTXT2:DS.B	40*30
	EVEN
TXT2:	DS.B	80*30
	EVEN
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Imprime  Gfx de caracteres en pantalla.
ACTUALIZA:
	LEA	REGS(PC),A3
	JSR	NtSrc			; (4.0) Tabla de texto (R#26: rotated).

	MOVE.L	A0,A6
	MOVE.L	TABLABUF(PC),A1

	MOVEQ	#32,D1
	MOVEQ	#((32*24)/32)-1,D0
COPYBUF2:
	MOVEM.L	(A6)+,D2-D7/A4-A5
	MOVEM.L	D2-D7/A4-A5,(A1)
	ADD.W	D1,A1
	DBF	D0,COPYBUF2

	MOVEQ	#(3)-1,D6
ACTUALIZA4:
	TST.B	DbOn			; (4.0) Full redraw: every row (double
	BEQ.S	ACT4NoDb		; buffer).
	MOVE.L	#-1,DbRowsCur
ACT4NoDb:
	MOVE.L	Txt2Ptr,A1		; Name shadow of the bank (RendTabCheck).
	MOVE.L	ScreenPtr,A4		; Screen of the bank (RendTabCheck).
	MOVE.L	GfxCaPtr,A5		; Cache bank in use (RendTabCheck).
	TST.B	CpuTiles		; (4.4) 68040/060: tiles by the CPU.
	BNE	ACTUALIZAF

	LEA	$DFF002,A6
ESPBLTA2:BTST	#$E,(A6)
	BNE.S	ESPBLTA2
	MOVE.W	#$0DFC,$40-2(A6)	; Datos para Blitter.
	MOVE.W	#$8000,$42-2(A6)
	MOVE.W	#0,$64-2(A6)
	MOVE.W	#0,$62-2(A6)
	MOVE.W	#32-2,$66-2(A6)
	MOVE.L	#-1,$44-2(A6)

	MOVE.W	#(32*4*8)-32,D5
	MOVE.W	#(32*$40)+1,D3
	MOVEQ	#$E,D7

;;;	MOVEQ	#(3)-1,D6		; Est� mas arriba.
COPIABUCB2:
	MOVEQ	#(8)-1,D0
COPIABUCB1Z:
	MOVE.W	#(32/2)-1,D4
COPIABUCBZ:
	MOVE.W	(A0)+,D2
	MOVE.W	D2,(A1)+
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSL.W	#3,D1
	LEA	(A5,D1.W*8),A2
	LSR.W	#8,D2
	LSL.W	#3,D2
	LEA	(A5,D2.W*8),A3
	BTST	D7,(A6)		; (4.0) a dummy read: BBUSY may show a
				; cycle after BLTSIZE (fast CPUs)
	BTST	D7,(A6)		; (5.6) and a second: one was not
				; enough on the PiStorm (SymbOS desktop
				; fill lost a plane, RTG)
ESPBLTPBZ:
	BTST	D7,(A6)
	BNE.S	ESPBLTPBZ
	MOVEM.L	A2-A4,$4C-2(A6)
	MOVE.W	D3,$58-2(A6)
	ADDQ	#2,A4
	DBF	D4,COPIABUCBZ
	ADD.W	D5,A4
	DBF	D0,COPIABUCB1Z
	ADD.W	SumaBpl(PC),A5
	DBF	D6,COPIABUCB2
	RTS

; (4.4) SCREEN 2/4 tiles by the CPU on a 68040/060 (CpuTiles): the
; character cache is in fast RAM (GFXCAF/GFXCA2F, same layout) and each
; pair of characters is written to the screen as 32 words, as the blit
; above makes it (A = the left character, B = the right one shifted 8 dots,
; D = A|B). A blit per pair with a wait for each was most of the time in
; Lotus F3's name-table shift frames on the PiStorm (late every 4th frame:
; jitter). COPIATXTF is COPIATXT4, ACTUALIZAF the rest of ACTUALIZA4.
CPUBLTW:	MACRO			; Wait until a blit (screen copies,
	BTST	#6,$DFF002		; DbCatch) is done before the CPU writes.
\@w:	BTST	#6,$DFF002
	BNE.S	\@w
	ENDM

	CNOP	0,8
COPIATXTF:
	MOVE.L	Txt2Ptr,A1
	MOVE.L	ScreenPtr,A4
	MOVE.L	GfxCaPtr,A5
	CPUBLTW
	MOVE.W	#(32*4*8)-32,D5
CTFB2:	MOVE.W	#(8)-1,D0
CTFB1:	MOVE.W	#(32/4)-1,D4
CTFB:	CMP.L	(A0)+,(A1)+
	BEQ.S	CTFNo
	MOVE.L	-4(A0),D2
	MOVE.L	D2,D6
	SWAP	D2
	CMP.W	-4(A1),D2
	BEQ.S	CTF2
	BSR	CpuPair
	DBROW
CTF2:	SWAP	D2
	CMP.W	-2(A1),D2
	BEQ.S	CTFDone
	ADDQ.W	#2,A4
	BSR	CpuPair
	DBROW
	SUBQ.W	#2,A4
CTFDone:MOVE.L	D6,-4(A1)
CTFNo:	ADDQ.W	#4,A4
	DBF	D4,CTFB
	ADD.W	D5,A4
	DBF	D0,CTFB1
	ADD.W	SumaBpl(PC),A5
	DBF	D7,CTFB2
	RTS

	CNOP	0,8
ACTUALIZAF:
	CPUBLTW
	MOVE.W	#(32*4*8)-32,D5
ACTFB2:	MOVEQ	#(8)-1,D0
ACTFB1:	MOVE.W	#(32/2)-1,D4
ACTFB:	MOVE.W	(A0)+,D2
	MOVE.W	D2,(A1)+
	BSR	CpuPair
	ADDQ.W	#2,A4
	DBF	D4,ACTFB
	ADD.W	D5,A4
	DBF	D0,ACTFB1
	ADD.W	SumaBpl(PC),A5
	DBF	D6,ACTFB2
	RTS

; The pair D2.W (high byte the left character, low byte the right one) from
; the cache at A5 to the screen at A4: 8 rows of 4 interleaved planes, 32
; bytes apart. Cache words hold a row's plane in the high byte, 0 in the low
; one. Uses D1/A2/A3.
	CNOP	0,8
CpuPair:
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSL.W	#6,D1
	LEA	(A5,D1.L),A2		; Right character.
	MOVE.W	D2,D1
	LSR.W	#8,D1
	LSL.W	#6,D1
	LEA	(A5,D1.L),A3		; Left character.
CpTk	SET	0
	REPT	32
	MOVE.W	CpTk*2(A3),D1
	MOVE.B	CpTk*2(A2),D1
	MOVE.W	D1,CpTk*32(A4)
CpTk	SET	CpTk+1
	ENDR
	RTS
CpuTiles:	DC.B	0		; (4.4) 68040/060: SCREEN 2/4 tiles by
		EVEN			; the CPU, from GFXCAF/GFXCA2F (MC68020).
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Crea Copper con Spites de 16*16.
SPRADD=68
IMPSPR:
SPR16:
	LEA	TABLASPR(PC),A0
	MOVEQ	#(4*8)-1,D0
	MOVEQ	#0,D1
	MOVEQ	#0,D2
	MOVEQ	#0,D3
	MOVEQ	#0,D4
	MOVEQ	#0,D5
	MOVEQ	#0,D6
	MOVEQ	#0,D7
SPRTABBUC:
	MOVEM.L	D1-D7,(A0)
	MOVEM.L	D1-D7,(7*4)(A0)
	ADD.W	#(7*4*2),A0
	DBF	D0,SPRTABBUC

	LEA	TABLASPR2(PC),A0
	MOVE.L	#$04040404,D1
	MOVE.L	D1,D2
	MOVE.L	D1,D3
	MOVE.L	D1,D4
	MOVE.W	#(4*8),D5
	MOVEQ	#7-1,D0
SPRTABBUC2:
	MOVEM.L	D1-D4,(A0)
	MOVEM.L	D1-D4,(4*4)(A0)
	ADD.W	D5,A0
	DBF	D0,SPRTABBUC2

	MOVE.L	NEXTCOL,A3
	MOVE.L	8(A3),A0	 ; Lineas de Copper a restaurar.
	MOVE.L	#$01A00000,D0
	MOVE.L	D0,D1
	MOVE.L	D0,D2
	MOVE.L	D0,D3
SPRTABBUC3:
	MOVE.L	(A0)+,D7
	BEQ.S	FINSPRTAB3
	MOVE.L	D7,A1
	MOVEM.L	D0-D3,(A1)
	BRA.S	SPRTABBUC3
FINSPRTAB3:

	LEA	REGS(PC),A3
	LEA	DIRVRAM,A0
	MOVE.L	A0,A1
	ADD.L	PVDP5(A3),A0	; Coordenadas sprites.
	TST.B	SnapOK			; Mid-frame snapshot (MiraInterSnap).
	BEQ.S	ImpSprNoSnap
	LEA	SprSnap+512,A0
ImpSprNoSnap:
	LEA	TABLASPR(PC),A6	; Tabla de lineas usadas por sprits.
	MOVE.L	NEXTCOL,A3
	MOVE.L	4(A3),A2	; Inicio Copper. (Coor: -15)
	MOVE.L	8(A3),A5	; Lineas de Copper a restaurar.
	MOVE.L	#$40000,D4

	LEA	REGS(PC),A1
	SF	MagOn			; (4.1.2) R#1 MAG with a bank for it:
	BTST	#0,DVDP1(A1)		; magnified sprites, one or two Amiga
	BEQ.S	SprNoMagI		; sprites each (SPRMAG).
	TST.L	MagBank
	BEQ.S	SprNoMagI
	ST	MagOn
	JMP	SPRMAG
SprNoMagI:
	BTST	#1,DVDP1(A1)	; Mira si es imprimir spr de 8*8 o 16*16
	BEQ	SPR8

	IFD	TRACE
	TRVLOG	$FE,SplitOK
	ENDC
	MOVE.L	GFXSPR,A1	; Sprites en formato Amiga.
	MOVE.W	#32-1,D6
	MOVE.W	#0,SprWinLo		; Whole screen...
	MOVE.W	#$7FFF,SprWinHi
	SF	SprPass2
	TST.B	SplitOK
	BEQ.S	SPR16BUC
	MOVE.L	A0,SprSatM		; ...or the top snapshot above the
	LEA	SprSnapT+512,A0		; split, then (FINSPR16) the main one
	MOVE.W	SprSplit,SprWinHi	; below it.
	ADD.W	#14,SprWinHi
	ST	SprPass2
	TST.L	GFXSPRT			; Top table's own pattern slots.
	BEQ.S	SPR16BUC
	MOVE.L	GFXSPRT,A1
SPR16BUC:
	MOVEM.L	SPRDATS(PC),D0-D3

	MOVEQ	#0,D5
	MOVE.B	(A0)+,D0	; MSX Y
	CMP.B	#208,D0
	BEQ	NOMASPR
	ADD.B	#15,D0		; �Se ve en pantalla?
	CMP.W	#(192+15),D0
	BGE	OTROSPRI
	CMP.W	SprWinLo,D0		; In this pass's part of the screen?
	BLT	OTROSPRI
	CMP.W	SprWinHi,D0
	BGE	OTROSPRI

	MOVE.B	D0,D5
	ADD.B	#INIPANT-15+3,D0 ; Suma Coor Y , �Se ve en pantalla?
	BCS.S	OTROSPRI

	SUBQ.B	#2,D0
	LSL.W	#8,D0		; Coor Y inicial Amiga.
	MOVE.B	(A0)+,D0	; MSX X

	MOVE.W	D0,D1
	ADD.W	#$1000,D1
	BCC.S	NOSALPAN
	MOVE.W	#$FF00,D1
NOSALPAN:
	SF	D1
	LSR.B	#1,D0
	ROXL.B	#1,D1		; Amiga Y final y bit 0 de X

	TST.B	1(A0)		; �Modo Coor. X=X-32?
	BPL.S	SPRNONEG
	SUB.B	#16,D0
SPRNONEG:
	ADD.B	#$50,D0		; Amiga X  (Amiga Y,X en .w)

	MOVEQ	#8-1,D7
	LEA	-1(A6,D5.W),A4
CHESPRBUC:
	TST.L	(A4)
	BNE.S	NOSPRLIBRE
	TST.L	14(A4)
	BNE.S	NOSPRLIBRE
	TST.L	4(A4)			; (4.6) The middle too: a sprite placed
	BNE.S	NOSPRLIBRE		; by SprTrim can hold fewer than the 18
	TST.L	8(A4)			; lines (and sit inside them).
	BNE.S	NOSPRLIBRE
	TST.W	12(A4)
	BEQ	SPRLIBRE
NOSPRLIBRE:
	ADD.W	#(192+16+16),A4
	ADD.L	D4,D0
	ADD.L	D4,D0
	ADD.L	D4,D1
	ADD.L	D4,D1
	ADD.L	D4,D2
	ADDQ.B	#1,D3
	DBF	D7,CHESPRBUC
	BRA	SprTrim			; (4.6) No Amiga sprite free: try again
OTROSPR:				; without the pattern's blank top rows.
	ADDQ.W	#2,A0
	DBF	D6,SPR16BUC
NOMASPR:
	BRA	FINSPR16

	CNOP	0,8
OTROSPRI:
	ADDQ.W	#3,A0
	DBF	D6,SPR16BUC
	BRA	FINSPR16

	CNOP	0,8
SPRLIBRE:
	LEA	(TABLASPR2.W,PC,D5.W),A3
	TST.B	(A3)
	BNE.S	CONTSPR
	TST.B	-1(A3)
	BEQ.S	OTROSPR
	SUBQ.W	#1,A3
	SUBQ.W	#1,D5
CONTSPR:
	SUBQ.B	#1,(A3)

;;	MOVE.L	D0,(A4)
;;	MOVEP.L	D0,05(A4)
;;	MOVEP.L	D0,11(A4)

	MOVE.L	D0,(A4)+
	MOVE.L	D0,(A4)+
	MOVE.L	D0,(A4)+
	MOVE.L	D0,(A4)+
	MOVE.W	D0,(A4)

	MULU	#SPRADD,D5
	LEA	(A2,D5.W),A4	; Coge Direcci�n Y del Copper.

	MOVEQ	#0,D5
	MOVE.B	(A3),D5
	LSL.W	#4,D5
	ADD.W	D5,A4
	MOVE.L	A4,(A5)+

	MOVE.B	(A0)+,D5
	AND.W	#$00FC,D5
	MULU	#9,D5
	LEA	(A1,D5.W*2),A3	; Coge puntero Gfx Sprit.
	TST.B	-3(A3)
	BEQ.S	NOSUMAS
	ADD.W	#$1200,A3
NOSUMAS:
	MOVE.B	(A0)+,D5
	AND.W	#$000F,D5	; �Es de color trasparente?
	BNE.S	NOSPRTRAS
	LEA	(-18*4)(A1),A3
NOSPRTRAS:
	LSR.B	#1,D3
	BCC.S	NOSPR2
	SUBQ.W	#2,A3
	ADD.L	#$20000,D3
NOSPR2:
	SUBQ.B	#1,D3
	BMI.S	SPRBIEN
RESTASPR:
	ADD.L	D4,D3
	ADD.L	D4,D3
	DBF	D3,RESTASPR
SPRBIEN:
	MOVE.W	(MSX2Pal.L,D5.W*2),D3
	MOVE.W	A3,D2
	MOVEM.L	D0-D3,(A4)
	DBF	D6,SPR16BUC
FINSPR16:
	TST.B	SprPass2		; Split: now the part below it.
	BEQ.S	FinSpr16b
	SF	SprPass2
	MOVE.L	SprSatM,A0
	MOVE.W	SprSplit,SprWinLo
	MOVE.W	#$7FFF,SprWinHi
	MOVE.W	#32-1,D6
	MOVE.L	GFXSPR,A1
	BRA	SPR16BUC
FinSpr16b:
	CLR.L	(A5)+
	MOVE.L	NEXTCOL,A4
	MOVE.L	ACTUCOL,NEXTCOL
	MOVE.L	A4,ACTUCOL
	LEA	REGS(PC),A3
	JSR	SpMPtrs			; (4.1.2) Sprite pointers: magnified bank or not.
NOPONER2:
	CMP.B	#$1A,$DFF006	; Mira Timming Y.
	BEQ.S	NOPONER2
	MOVE.L	(A4),$DFF084
	MOVE.L	(A4),NEXTCOPP
	RTS

; (4.6) SPR16 found no free Amiga sprite for this MSX sprite (each takes 18
; lines of one: the line before, 16 rows, the line after). Uridium's HUD
; stacks rows of four 16x16 sprites 8 lines apart, each with dots in its
; lower rows only (score digits, logo), so every second row of sprites found
; all eight busy and was lost: the rows openMSX shows in another colour.
; Here the sprite starts at its first row with dots (f): Amiga VSTART + f,
; the data pointer 4*f bytes on, VSTOP as before, and it needs only lines
; Y+15+f-1 .. Y+15+16 free (checked a byte at a time). Transparent or empty
; patterns, and those with dots in row 0, stay dropped as before.
; Entry: the channel loop ran out (D0-D3 stepped 8 times), A0 at the
; pattern byte, D5 = Y+15, D6 the sprite count; out to OTROSPR, or as
; SPRLIBRE (at NOSPRTRAS) with A3 = data, A4 = copper entry, D5 = colour.
	CNOP	0,4
SprTrim:
	SUB.L	#$400000,D0		; Back to Amiga sprite 0.
	SUB.L	#$400000,D1
	SUB.L	#$200000,D2
	CLR.B	D3
	MOVEQ	#0,D7
	MOVE.B	1(A0),D7
	AND.B	#$0F,D7
	BEQ	OTROSPR			; Transparent colour.
	MOVE.B	(A0),D7
	AND.W	#$00FC,D7
	MULU	#18,D7			; 72 bytes per slot.
	LEA	(A1,D7.L),A3
	TST.B	-3(A3)
	BEQ.S	SpTrA
	ADD.W	#$1200,A3
SpTrA:	TST.W	(A3)
	BNE	OTROSPR			; Dots in row 0: nothing to trim.
	MOVEQ	#4,D7
SpTrRow:TST.W	(A3,D7.W)
	BNE.S	SpTrGot
	ADDQ.W	#4,D7
	CMP.W	#64,D7
	BCS.S	SpTrRow
	BRA	OTROSPR			; No dots at all.
SpTrGot:
	ADD.W	D7,A3			; First row with dots.
	MOVE.L	A3,SprTrPtr
	LSR.W	#2,D7			; f (1-15).
	MOVE.W	D6,-(SP)
	MOVEQ	#17,D6
	SUB.W	D7,D6			; Lines to check and mark, minus 1.
	MOVE.W	D6,SprTrLen
	ADD.W	D7,D5			; Its first line with dots.
	CMP.W	#(192+15),D5
	BGE.S	SpTrNo
	LSL.W	#8,D7
	ADD.W	D7,D0			; VSTART + f.
	BCS.S	SpTrNo
	LEA	-1(A6,D5.W),A4
	MOVEQ	#8-1,D7
SpTrCh:	MOVE.L	A4,A3
	MOVE.W	SprTrLen,D6
SpTrB:	TST.B	(A3)+
	DBNE	D6,SpTrB
	BEQ.S	SpTrFree
	ADD.W	#(192+16+16),A4
	ADD.L	D4,D0
	ADD.L	D4,D0
	ADD.L	D4,D1
	ADD.L	D4,D1
	ADD.L	D4,D2
	ADDQ.B	#1,D3
	DBF	D7,SpTrCh
SpTrNo:	MOVE.W	(SP)+,D6
	BRA	OTROSPR
SpTrFree:
	LEA	(TABLASPR2.W,PC,D5.W),A3	; A copper entry, as SPRLIBRE.
	TST.B	(A3)
	BNE.S	SpTrCont
	TST.B	-1(A3)
	BEQ.S	SpTrNo
	SUBQ.W	#1,A3
	SUBQ.W	#1,D5
SpTrCont:
	SUBQ.B	#1,(A3)
	MOVE.W	SprTrLen,D6
SpTrMk:	ST	(A4)+			; Its lines are taken.
	DBF	D6,SpTrMk
	MOVE.W	(SP)+,D6
	MULU	#SPRADD,D5
	LEA	(A2,D5.W),A4
	MOVEQ	#0,D5
	MOVE.B	(A3),D5
	LSL.W	#4,D5
	ADD.W	D5,A4
	MOVE.L	A4,(A5)+
	ADDQ.W	#1,A0			; (Pattern.)
	MOVE.L	SprTrPtr,A3
	MOVE.B	(A0)+,D5
	AND.W	#$000F,D5
	BRA	NOSPRTRAS

	CNOP	0,8
SPRDATS:
	DC.L	$01400000	; Usado para Control 1.
	DC.L	$01420000	; Usado para Control 2.
	DC.L	$01220000	; Usado para Dir. Gfx Sprit.
	DC.L	$01A20000	; Usado para Colores Sprit.

	CNOP	0,8
MSX1PAL:DC.W	$0000,$0000,$03D3,$07F7
	DC.W	$033F,$057F,$0B33,$05DF
	DC.W	$0F33,$0F77,$0DD3,$0DD9
	DC.W	$0393,$0D5B,$0BBB,$0FFF

	CNOP	0,8
MSX2Pal:	DC.W	$0000,$0000,$03D3,$07F7
	DC.W	$033F,$057F,$0B33,$05DF
	DC.W	$0F33,$0F77,$0DD3,$0DD9
	DC.W	$0393,$0D5B,$0BBB,$0FFF

; (4.1.2) MSX 3-bit level n -> Amiga nibble: the nearest to openMSX's
; 255*(n/7)^(1/1.1) (its default gamma 1.1): 0,3,5,7,9,11,13,15. AGA
; (LOCT 0) shows nibble*17: 0,51,85,119,153,187,221,255 (openMSX
; 0,43,81,118,153,187,221,255). PalLvRB: palette byte 0RRR0BBB -> $0R0B;
; PalLvG: green level -> $G0.
	CNOP	0,8
PalLvRB:
	DC.W	$0000,$0003,$0005,$0007,$0009,$000B,$000D,$000F
	DC.W	$0000,$0003,$0005,$0007,$0009,$000B,$000D,$000F
	DC.W	$0300,$0303,$0305,$0307,$0309,$030B,$030D,$030F
	DC.W	$0300,$0303,$0305,$0307,$0309,$030B,$030D,$030F
	DC.W	$0500,$0503,$0505,$0507,$0509,$050B,$050D,$050F
	DC.W	$0500,$0503,$0505,$0507,$0509,$050B,$050D,$050F
	DC.W	$0700,$0703,$0705,$0707,$0709,$070B,$070D,$070F
	DC.W	$0700,$0703,$0705,$0707,$0709,$070B,$070D,$070F
	DC.W	$0900,$0903,$0905,$0907,$0909,$090B,$090D,$090F
	DC.W	$0900,$0903,$0905,$0907,$0909,$090B,$090D,$090F
	DC.W	$0B00,$0B03,$0B05,$0B07,$0B09,$0B0B,$0B0D,$0B0F
	DC.W	$0B00,$0B03,$0B05,$0B07,$0B09,$0B0B,$0B0D,$0B0F
	DC.W	$0D00,$0D03,$0D05,$0D07,$0D09,$0D0B,$0D0D,$0D0F
	DC.W	$0D00,$0D03,$0D05,$0D07,$0D09,$0D0B,$0D0D,$0D0F
	DC.W	$0F00,$0F03,$0F05,$0F07,$0F09,$0F0B,$0F0D,$0F0F
	DC.W	$0F00,$0F03,$0F05,$0F07,$0F09,$0F0B,$0F0D,$0F0F
PalLvG:	DC.B	$00,$30,$50,$70,$90,$B0,$D0,$F0
	CNOP	0,8
GFXSPR:		DC.L	NOSPRIT+(24*4)
GFXSPR8:	DC.L	NOSPRIT+(24*4)
NEXTCOL:	DC.L	COPSPRDATB
ACTUCOL:	DC.L	COPSPRDAT
DATOSPR:	DC.L	0
COPSPRDAT:
	DC.L	COPPER2
	DC.L	COPSPR2
	DC.L	TABLASPR3A
COPSPRDATB:
	DC.L	COPPER2B
	DC.L	COPSPR2B
	DC.L	TABLASPR3B
	DC.L	0

	DC.L	0
TABLASPR:	DS.B	(32+192)*8
	CNOP	0,8
	DC.L	0
TABLASPR2:	DCB.B	32+192,4
	CNOP	0,8
	DC.L	0
TABLASPR3A:	DS.B	(64+2)*4	; (4.1.2) 64: two entries per magnified sprite.
	CNOP	0,8
	DC.L	0
TABLASPR3B:	DS.B	(64+2)*4
	DC.L	0,0
SprTrPtr:	DC.L	0		; (4.6) SprTrim: data from the first row
SprTrLen:	DC.W	0		; with dots; lines to mark - 1.
	EVEN
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Crea Copper con Spites de 8*8.
SPR8:
	MOVE.L	GFXSPR8,A1	; Sprites en formato Amiga.
	MOVE.W	#32-1,D6
SPR8BUC:
	MOVEM.L	SPRDATS(PC),D0-D3

	MOVEQ	#0,D5
	MOVE.B	(A0)+,D0	; MSX Y
	CMP.B	#208,D0
	BEQ.S	NOMASPR8
	ADD.B	#15,D0		; �Se ve en pantalla?
	CMP.W	#(192+15),D0
	BGE.S	OTROSPRI8

	MOVE.B	D0,D5
	ADD.B	#INIPANT-15+3,D0 ; Suma Coor Y , �Se ve en pantalla?
	BCS.S	OTROSPRI8

	SUBQ.B	#2,D0
	LSL.W	#8,D0		; Coor Y inicial Amiga.
	MOVE.B	(A0)+,D0	; MSX X

	MOVE.W	D0,D1
	ADD.W	#$0800,D1
	BCC.S	NOSALPAN8
	MOVE.W	#$FF00,D1
NOSALPAN8:
	SF	D1
	LSR.B	#1,D0
	ROXL.B	#1,D1		; Amiga Y final y bit 0 de X

	TST.B	1(A0)		; �Modo Coor. X=X-32?
	BPL.S	SPRNONEG8
	SUB.B	#16,D0
SPRNONEG8:
	ADD.B	#$50,D0		; Amiga X  (Amiga Y,X en .w)

	MOVEQ	#8-1,D7
	LEA	-1(A6,D5.W),A4
CHESPRBUC8:
	TST.L	(A4)
	BNE.S	NOSPRLIBRE8
	TST.L	6(A4)
	BEQ.S	SPRLIBRE8
NOSPRLIBRE8:
	ADD.W	#(192+16+16),A4
	ADD.L	D4,D0
	ADD.L	D4,D0
	ADD.L	D4,D1
	ADD.L	D4,D1
	ADD.L	D4,D2
	ADDQ.B	#1,D3
	DBF	D7,CHESPRBUC8
OTROSPR8:
	ADDQ.W	#2,A0
	DBF	D6,SPR8BUC
NOMASPR8:
	BRA	FINSPR8

	CNOP	0,8
OTROSPRI8:
	ADDQ.W	#3,A0
	DBF	D6,SPR8BUC
	BRA	FINSPR8

	CNOP	0,8
SPRLIBRE8:
	LEA	(TABLASPR2.W,PC,D5.W),A3
	TST.B	(A3)
	BNE.S	CONTSPR8
	TST.B	-1(A3)
	BEQ.S	OTROSPR8
	SUBQ.W	#1,A3
	SUBQ.W	#1,D5
CONTSPR8:
	SUBQ.B	#1,(A3)

;;	MOVE.W	D0,(A4)
;;	MOVEP.L	D0,2(A4)

	MOVE.L	D0,(A4)+
	MOVE.L	D0,(A4)+
	MOVE.W	D0,(A4)

	MULU	#SPRADD,D5
	LEA	(A2,D5.W),A4	; Coge Direcci�n Y del Copper.

	MOVEQ	#0,D5
	MOVE.B	(A3),D5
	LSL.W	#4,D5
	ADD.W	D5,A4
	MOVE.L	A4,(A5)+

	MOVEQ	#0,D5
	MOVE.B	(A0)+,D5
	MULU	#9*2,D5
	LEA	(A1,D5.W*2),A3	; Coge puntero Gfx Sprit.
	TST.B	-3(A3)
	BEQ.S	NOSUMAS8
	ADD.W	#$1200*2,A3
NOSUMAS8:
	MOVE.B	(A0)+,D5
	AND.W	#$000F,D5	; �Es de color trasparente?
	BNE.S	NOSPRTRAS8
	LEA	(-9*4)(A1),A3
NOSPRTRAS8:
	LSR.B	#1,D3
	BCC.S	NOSPR28
	SUBQ.W	#2,A3
	ADD.L	#$20000,D3
NOSPR28:
	SUBQ.B	#1,D3
	BMI.S	SPRBIEN8
RESTASPR8:
	ADD.L	D4,D3
	ADD.L	D4,D3
	DBF	D3,RESTASPR8
SPRBIEN8:
	MOVE.W	(MSX2Pal.L,D5.W*2),D3
	MOVE.W	A3,D2
	MOVEM.L	D0-D3,(A4)
	DBF	D6,SPR8BUC
FINSPR8:
	CLR.L	(A5)+
	MOVE.L	NEXTCOL,A4
	MOVE.L	ACTUCOL,NEXTCOL
	MOVE.L	A4,ACTUCOL
	LEA	REGS(PC),A3
;	TST.B	ACTODO(A3)
;	BNE.S	NOPONER28
;	MOVE.L	(A4),$DFF084
;NOPONER28:
	JSR	SpMPtrs			; (4.1.2) Sprite pointers: magnified bank or not.
	MOVE.L	(A4),NEXTCOPP
	RTS

	CNOP	0,8
; ----------------------------->  Transforma Sprites 16*16 MSX en Sprites Amiga.
PONSPR:	MACRO
	MOVE.B	\1,\2+12(A4)
	LSR.W	#8,\1
	MOVE.B	\1,\2+08(A4)
	SWAP	\1
	MOVE.B	\1,\2+04(A4)
	LSR.W	#8,\1
	MOVE.B	\1,\2+00(A4)
	ENDM
TRANSSPR16:
	LEA	REGS(PC),A3
	MOVE.L	GFXSPR,A1
	MOVE.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	PVDP6(A3),A0		; Tabla Gfx Sprits VRAM
	MOVE.W	#64-1,D0
	MOVE.W	#(18*4),D1

	TST.B	ACTSPR(A3)
	BNE	SPRCOPBUC

	LEA	TAB98,A2
	MOVE.L	PVDP6(A3),D2
	LSR.L	#3,D2
	ADD.W	D2,A2

	MOVE.W	#(4*8),D2
SPRCOPBUC2:
	TST.L	(A2)+
	BNE.S	SPRCOPIA
	ADD.W	D2,A0
	ADD.W	D1,A1
	DBF	D0,SPRCOPBUC2
	RTS

	CNOP	0,8
SPRCOPIA:
	MOVE.L	A1,A4
	NOT.B	-3(A1)
	BEQ.S	NOSUMAS2
	ADD.W	#$1200,A4
NOSUMAS2:
	MOVEM.L	(A0)+,D4-D7
	PONSPR	D4,00
	PONSPR	D5,16
	PONSPR	D6,32
	PONSPR	D7,48
	MOVEM.L	(A0)+,D4-D7
	PONSPR	D4,01
	PONSPR	D5,17
	PONSPR	D6,33
	PONSPR	D7,49
	ADD.W	D1,A1
;;;	CLR.L	-4(A2)
	DBF	D0,SPRCOPBUC2
	RTS

	CNOP	0,8
SPRCOPBUC:
	MOVE.L	A1,A4
	NOT.B	-3(A1)
	BEQ.S	NOSUMAS1
	ADD.W	#$1200,A4
NOSUMAS1:
	MOVEM.L	(A0)+,D4-D7
	PONSPR	D4,00
	PONSPR	D5,16
	PONSPR	D6,32
	PONSPR	D7,48
	MOVEM.L	(A0)+,D4-D7
	PONSPR	D4,01
	PONSPR	D5,17
	PONSPR	D6,33
	PONSPR	D7,49
	ADD.W	D1,A1
	DBF	D0,SPRCOPBUC
	SF	ACTSPR(A3)
	RTS


	CNOP	0,8
CEROSRS:DS.L	20
; -----------------------------<

	CNOP	0,8
; ----------------------------->  Transforma Sprites 8*8 MSX en Sprites Amiga.
PONSPR8:MACRO
	MOVE.B	\1,\2+12(A4)
	LSR.W	#8,\1
	MOVE.B	\1,\2+08(A4)
	SWAP	\1
	MOVE.B	\1,\2+04(A4)
	LSR.W	#8,\1
	MOVE.B	\1,\2+00(A4)
	ENDM
TRANSSPR8:
	LEA	REGS(PC),A3
	MOVE.L	GFXSPR8,A1
	MOVE.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	PVDP6(A3),A0		; Tabla Gfx Sprits VRAM
	MOVE.W	#64-1,D0
	MOVE.W	#(18*4*2),D1

	TST.B	ACTSPR(A3)
	BNE	SPRCOPBUC8

	LEA	TAB98,A2
	MOVE.L	PVDP6(A3),D2
	LSR.L	#3,D2
	ADD.W	D2,A2

	MOVE.W	#(4*8),D2
SPRCOPBUC28:
	TST.L	(A2)+
	BNE.S	SPRCOPIA8
	ADD.W	D2,A0
	ADD.W	D1,A1
	DBF	D0,SPRCOPBUC28
	RTS

	CNOP	0,8
SPRCOPIA8:
	MOVE.L	A1,A4
	NOT.B	(9*4*3)-3(A1)
	NOT.B	(9*4*2)-3(A1)
	NOT.B	(9*4)-3(A1)
	NOT.B	-3(A1)
	BEQ.S	NOSUMAS28
	ADD.W	#$1200*2,A4
NOSUMAS28:
	MOVEM.L	(A0)+,D4-D7
	PONSPR8	D4,00
	PONSPR8	D5,16
	PONSPR8	D6,36
	PONSPR8	D7,52
	MOVEM.L	(A0)+,D4-D7
	PONSPR8	D4,72
	PONSPR8	D5,88
	PONSPR8	D6,108
	PONSPR8	D7,124
	ADD.W	D1,A1
;;;	CLR.L	-4(A2)
	DBF	D0,SPRCOPBUC28
	RTS

	CNOP	0,8
SPRCOPBUC8:
	MOVE.L	A1,A4
	NOT.B	(9*4*3)-3(A1)
	NOT.B	(9*4*2)-3(A1)
	NOT.B	(9*4)-3(A1)
	NOT.B	-3(A1)
	BEQ.S	NOSUMAS18
	ADD.W	#$1200*2,A4
NOSUMAS18:
	MOVEM.L	(A0)+,D4-D7
	PONSPR8	D4,00
	PONSPR8	D5,16
	PONSPR8	D6,36
	PONSPR8	D7,52
	MOVEM.L	(A0)+,D4-D7
	PONSPR8	D4,72
	PONSPR8	D5,88
	PONSPR8	D6,108
	PONSPR8	D7,124
	ADD.W	D1,A1
	DBF	D0,SPRCOPBUC8
	SF	ACTSPR(A3)
	RTS
; -----------------------------<

; -----------------------------> Borra actualizaci�n de tabla de Sprites
	CNOP	0,8
BorraSprTab:
	LEA	TAB98(PC),A6
	MOVE.L	REGS+PVDP6(PC),D0	; Tabla Gfx Sprites VRAM. (5.0) Not
					; PVDP6(A3): COPIATXT and ACTUALIZA leave A3
					; on the tile cache (PRINT2's marked-tile
					; pass, full redraws), and the clear below
					; then zeroed 256 bytes anywhere within
					; 32 KB of TAB98 (Test5's Nemesis 2 crash).
	LSR.L	#3,D0
	ADD.W	#256,D0
	ADD.W	D0,A6

	MOVEM.L	CEROSRS(PC),D0-D7/A0-A5
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7/A0-A5,-(A6)
	MOVEM.L	D0-D7,-(A6)
	RTS
; -----------------------------<


; ---------------------	; F F ; ---------------- ;
; ---------------------	; I I ; ---------------- ;
; ---------------------	; N N ; ---------------- ;







PagRead=-32
PagWrite=$10
Restas=-96+4
Desbor=-160-Restas

Punts=PagRead
Tipos=PagWrite

	CNOP	0,8
	DS.L	16


		DC.W	0
PauseDat=-$146	DC.B	0	;-$146
PauseKey=-$145	DC.B	0	;-$145

DesLinY=-$144	DC.W	0	;-$144(A3)
HaltDat=-$142	DC.B	0	;-$142(A3)
fps60Dat=-$141	DC.B	0	;-$141(A3)
RetOut=-$140	DC.L	0	;-$140(A3)
CurLine=-$13C	DC.W	0	;-$13C(A3)
HorLine=-$13A	DC.W	0	;-$13A(A3)
;			 ^ ^ ^ ^
	DC.W	0	;-$13C(A3)
	DC.B	0	;-$13A(A3)	PauseKey
	DC.B	0	;-$139(A3)	PauseDat

	DC.B	0	;-$138(A3)	Contador 2
	DC.B	0	;-$137(A3)	KanjiD9
	DC.B	0	;-$136(A3)	KanjiD8
	DC.B	0	;-$135(A3)	KanjiCnt

	DC.L	0	;-$134(A3)	RVDP	Salto Rutina Impresi�n

	DC.L	0	; -304(A3)	PVDP2
	DC.L	0	; -300(A3)	PVDP3
	DC.L	0	; -296(A3)	PVDP4
	DC.L	0	; -292(A3)	PVDP5
	DC.L	0	; -288(A3)	PVDP6
	DC.L	0	; -284(A3)	PVDP3B
	DC.L	0	; -280(A3)	PVDP4B

	DS.L	16	; -276(A3)	BUFER	(16*4 Bytes)
	DC.W	0	; -212(A3)	Contador 1
	DC.B	0	; -210(A3)	PRINTER
	DC.B	0	; -209(A3)	R
	DC.B	0	; -208(A3)	DFFFF
	DC.B	0	; -207(A3)	DInsBuc
	DC.W	0	; -206(A3)	FLASH
	DC.W	0	; -204(A3)	DVDP3
	DC.W	0	; -202(A3)	DVDP5
	DC.B	0	; -200(A3)	DB5
	DC.B	0	; -199(A3)	DB4
	DC.B	0	; -198(A3)	DVDPARG
	DC.B	0	; -197(A3)	VDPIntY
	DC.W	0	; -196(A3)	DVDPSX
	DC.W	0	; -194(A3)	DVDPSY
	DC.W	0	; -192(A3)	DVDPDX
	DC.W	0	; -190(A3)	DVDPDY
	DC.W	0	; -188(A3)	DVDPNX
	DC.W	0	; -186(A3)	DVDPNY
	DC.B	0	; -184(A3)	DVDP8
	DC.B	0	; -183(A3)	DVDP9
	DC.B	0	; -182(A3)	DVDP2
	DC.B	0	; -181(A3)	VDPLINY
	DC.W	0	; -180(A3)	DATPAL
	DC.B	0	; -178(A3)	VDPAdjust
	DC.B	0	; -177(A3)	VDPREGL
	DC.B	0	; -176(A3)	VDPREGP
	DC.B	0	; -175(A3)	VDPREGE
	DC.L	0	; -174(A3)	DirModoChg
	DC.L	0	; -170(A3)	Ant_PC
	DC.W	0	; -166(A3)	RESAB
	DC.B	3	; -164(A3)	DFC
	DC.B	2	; -163(A3)	DFD
	DC.B	1	; -162(A3)	DFE
	DC.B	0	; -161(A3)	DFF

	DC.L	0,0	; -160(A3)	DIRPAG0		Desbor.
	DC.L	0,0	; -152(A3)	DIRPAG1
	DC.L	0,0	; -144(A3)	DIRPAG2
	DC.L	0,0	; -136(A3)	DIRPAG3
	DC.L	0,0	; -128(A3)
	DC.L	0,0	; -120(A3)
	DC.L	0,0	; -112(A3)
	DC.L	0,0	; -104(A3)

	DS.L	16	; -96(A3)	Resta0+4	Restas.

	DC.L	0	; -32(A3)	PagRead
	DC.L	0	; -28(A3)
	DC.L	0	; -24(A3)
	DC.L	0	; -20(A3)
	DC.L	0	; -16(A3)
	DC.L	0	; -12(A3)
	DC.L	0	; -08(A3)
	DC.L	0	; -04(A3)
REGS:
	DC.W	0	;    (A3)	Cycles
	DC.W	0	;   2(A3)	HL
	DC.W	0	;   4(A3)	BC
	DC.W	0	;   6(A3)	DE
	DC.B	0	;   8(A3)	PAUSA
	DC.B	0	;   9(A3)	RUNINT
	DC.B	0	;  $A(A3)	I
	DC.B	0	;  $B(A3)	IFF
	DC.B	0	;  $C(A3)	D99
	DC.B	0	;  $D(A3)	DA0
	DC.B	0	;  $E(A3)	ESTADO
	DC.B	0	;  $F(A3)	DA8	Slots (Out $A8)

	DC.L	0	; $10(A3)	PagWrite
	DC.L	0	; $14(A3)		
	DC.L	0	; $18(A3)		
	DC.L	0	; $1C(A3)		
	DC.L	0	; $20(A3)
	DC.L	0	; $24(A3)		
	DC.L	0	; $28(A3)		
	DC.L	0	; $2C(A3)		

	DC.W	0	; $30(A3)	MaskROM3
	DC.W	0	; $32(A3)	MaskROM3

	DC.B	0	; $34(A3)	PAA
	DC.B	0	; $35(A3)	ACTODO
	DC.B	0	; $36(A3)	DVDP0
	DC.B	0	; $37(A3)	DVDP1

	DC.L	0	; $38(A3)	VRAM

	DC.B	0	; $3C(A3)	DATOJOY1
	DC.B	0	; $3D(A3)	DATOJOY2
	DC.B	0	; $3E(A3)	LEEJOY2
	DC.B	0	; $3F(A3)	ACTSPR

	DC.B	$FF	; $40(A3)	Teclado MSX 0	(KEY)
	DC.B	$FF	; $41(A3)	Teclado MSX 1
	DC.B	$FF	; $42(A3)	Teclado MSX 2
	DC.B	$FF	; $43(A3)	Teclado MSX 3
	DC.B	$FF	; $44(A3)	Teclado MSX 4
	DC.B	$FF	; $45(A3)	Teclado MSX 5
	DC.B	$FF	; $46(A3)	Teclado MSX 6
	DC.B	$FF	; $47(A3)	Teclado MSX 7
	DC.B	$FF	; $48(A3)	Teclado MSX 8
	DCB.B	7,$FF

	DC.L	SPRMODE5; $50(A3)	RSPR  Emulaci�n MSX2 Sprits.
	DC.L	0	; $54(A3)	MapROMBase1
	DC.L	0	; $58(A3)	MapROMBase2
	DC.W	0	; $5C(A3)	MaskROM
	DC.W	0	; $5E(A3)	MaskROM2

	DS.B	16	; $60(A3)	PSG  (Sounds 0-15)

	DC.W	0	; $70(A3)	CONTPILA
	DC.B	0	; $72(A3)	Int_EI_H
	DC.B	0	; $73(A3)	Int_EI_V
	DC.W	0	; $74(A3)	Relen
	DC.B	0	; $76(A3)	IntDesbor
	DC.B	0	; $77(A3)
	DC.B	0	; $78(A3)	INTERDAT
	DC.B	0	; $79(A3)	CapsLock
	DC.B	0	; $7A(A3)	SCRMODO
	DC.B	0	; $7B(A3)	ACTODOB

	DC.B	0	; $7C(A3)	Flags_Par  (TAB_Flags)
	DC.B	0	; $7D(A3)	Flags_Push
	DC.B	0	; $7E(A3)	Flags_Pop
	DC.B	0	; $7F(A3)	Flags_DAA

	DS.B	$480	; $80(A3)	(TAB_Flags)

; -----------------------------------------------

			; $500(A3) / -$20(A4)  Memory Mapper.
	DC.W	0,0,0,0
	DC.W	0,0,0,0
	DC.W	0,0,0,0
	DC.W	0,0,0,0
SLOT0:			; $520(A3)		SLOTS:
	DC.L	NOMEM-$0000,NORAM-$0000
	DC.L	NOMEM-$4000,NORAM-$4000
	DC.L	NOMEM-$8000,NORAM-$8000
	DC.L	NOMEM-$C000,NORAM-$C000
SLOT1:			; $540(A3)
	DC.L	NOMEM-$0000,NORAM-$0000
	DC.L	NOMEM-$4000,NORAM-$4000
	DC.L	NOMEM-$8000,SCCKO-$8000
	DC.L	NOMEM-$C000,NORAM-$C000
SLOT2:			; $560(A3)
	DC.L	NOMEM-$0000,NORAM-$0000
	DC.L	NOMEM-$4000,NORAM-$4000
	DC.L	NOMEM-$8000,SCCKO-$8000
	DC.L	NOMEM-$C000,NORAM-$C000
SLOT3:			; $580(A3)
	DC.L	RAM03-$0000,RAM03-$0000
	DC.L	RAM02-$4000,RAM02-$4000
	DC.L	RAM01-$8000,RAM01-$8000
	DC.L	RAM00-$C000,RAM00-$C000

			; $5A0(A3) / -$20(A4)  Restas
	DC.W	0,0,0,0
	DC.W	0,0,0,0
	DC.W	0,0,0,0
	DC.W	0,0,0,0
			; $5C0(A3) (A4)	SUBSLOTS:
SUBSLOT0:
	DC.L	ROM20-$0000,NORAM-$0000
	DC.L	ROM21-$4000,NORAM-$4000
	DC.L	NOMEM-$8000,NORAM-$8000
	DC.L	ESROM-$C000,NORAM-$C000
SUBSLOT1:		; $5E0(A3)
	DC.L	ROM22-$0000,NORAM-$0000
	DC.L	NOMEM-$4000,NORAM-$4000
	DC.L	NOMEM-$8000,NORAM-$8000
	DC.L	ESROM-$C000,NORAM-$C000
SUBSLOT2:		; $600(A3)
	DC.L	NOMEM-$0000,NORAM-$0000
	DC.L	NOMEM-$4000,NORAM-$4000
	DC.L	NOMEM-$8000,NORAM-$8000
	DC.L	ESROM-$C000,NORAM-$C000
SUBSLOT3:		; $620(A3)
	DC.L	NOMEM-$0000,NORAM-$0000
	DC.L	NOMEM-$4000,NORAM-$4000
	DC.L	NOMEM-$8000,NORAM-$8000
	DC.L	ESROM-$C000,NORAM-$C000

;   ---------------------------------------------------------------------

	REPT	8
	DC.L	OtraInstr	; $640(A3)	Slot 0 Mapper Base
	DC.L	OtraInstr	; $660(A3)	Slot 1 Mapper Base
	DC.L	OtraInstr	; $680(A3)	Slot 2 Mapper Base
	DC.L	OtraInstr	; $6A0(A3)	Slot 3 Mapper Base
	ENDR

;   ---------------------------------------------------------------------

	DC.L	0	; $6C0(A3)	DIRPILA
	DC.B	0	; $6C4(A3)	DVDP7
	DC.B	0	; $6C5(A3)	DVDPC
	DC.B	0	; $6C6(A3)	DVDPCL
	DC.B	0	; $6C7(A3)	DVDPS2
	DC.W	0	; $6C8(A3)	MMAND
	DC.B	0	; $6CA(A3)	MMOR
	DC.B	0	; $6CB(A3)	DVDPS1
	DC.W	0	; $6CC(A3)	CONTA2C
	DC.W	0	; $6CE(A3)	CONTA2CX
	DC.L	0	; $6D0(A3)	DVDPSX2 y DVDPSY2
	DC.L	0	; $6D4(A3)	DVDPSX2 y DVDPSY2
	DC.L	0	; $6D8(A3)	DVDPSX2 y DVDPSY2
	DC.L	0	; $6DC(A3)	MSXVideoMode
	DC.B	0	; $6E0(A3)	DVDPREG
	DC.B	0	; $6E1(A3)	COLREAD
	DC.W	0	; $6E2(A3)	PetInt38
	DC.B	0	; $6E4(A3)	COSPR2
	DC.B	0	; $6E5(A3)	Tipo_Int
	DC.B	0	; $6E6(A3)	ModoInt
	DC.B	0	; $6E7(A3)	MULTEC
	DC.B	0	; $6E8(A3)	SCRFREC
	DC.B	0	; $6E9(A3)
	DC.W	0	; $6EA(A3)	CONTA3CX
	DC.B	0	; $6EC(A3)	D7C
	DC.B	0	; $6ED(A3)	Modo_EI
	DC.B	0	; $6EE(A3)	ScanningY
	DC.B	0	; $6EF(A3)	Modo060
	DC.L	0	; $6F0(A3)	(was CPUCopyBufer: see CPUCopyBuf)
	DC.B	0	; $6F4(A3)	DatDAA
	DC.B	0	; $6F5(A3)	DatKind
	DC.W	0	; $6F6(A3)	DVDP4

;	*=*=*  USA POR LA PARTE DE ARRIBA *=*=*   Haz caso Juan.

;   ---------------------------------------------------------------------

FREGS:	DS.B	$800-(FREGS-REGS)
;	 ------------------------------------------------------------
;	**  Tablas de instrucciones del Z-80A Simulado por MC68020  **
;	 ------------------------------------------------------------
INSTR:			; $800(A3)

	IFEQ	Key_ON

	DC.L	NOP,LDBCN,LDBCA,INCBC,INCB,DECB,LDBN,IRLCA	; 00
	DC.L	EXAF,ADDHLBC,LDABC,DECBC,INCC,DECC,LDCN,IRRCA	; 08
	DC.L	DJNZ,LDDEN,LDDEA,INCDE,INCD,DECD,LDDN,IRRA	; 10
	DC.L	JR,ADDHLDE,LDADE,DECDE,INCE,DECE,LDEN,IRLA	; 18
	DC.L	JRZ,LDHLN,LDMHL,INCHL,INCH,DECH,LDHN,DAA	; 20
	DC.L	JRNZ,ADDHLHL,LDHLM,DECHL,INCL,DECL,LDLN,ICPL	; 28
	DC.L	JRNC,LDSPN,LDMA,INCSP,INCHLM,DECHLM,LDHLMN,SCF	; 30
	DC.L	JRC,ADDHLSP,LDAM,DECSP,INCA,DECA,LDAN,CCF	; 38
	DC.L	LDBB,LDCB,LDBD,LDBE,LDBH,LDBL,LDBHL,LDBA	; 40
	DC.L	LDBC,LDCC,LDCD,LDCE,LDCH,LDCL,LDCHL,LDCA	; 48
	DC.L	LDDB,LDDC,LDDD,LDDE,LDDH,LDDL,LDDHL,LDDA	; 50
	DC.L	LDEB,LDEC,LDED,LDEE,LDEH,LDEL,LDEHL,LDEA	; 58
	DC.L	LDHB,LDHC,LDHD,LDHE,LDHH,LDHL,LDHHL,LDHA	; 60
	DC.L	LDLB,LDLC,LDLD,LDLH,LDLE,LDLL,LDLHL,LDLA	; 68
	DC.L	LDHLB,LDHLC,LDHLD,LDHLE,LDHLH,LDHLL,HALT,LDHLA	; 70
	DC.L	LDAB,LDAC,LDAD,LDAE,LDAH,LDAL,LDAHL,LDAA	; 78
	DC.L	ADDAB,ADDAC,ADDAD,ADDAE,ADDAH,ADDAL,ADDAHL,ADDAA; 80
	DC.L	ADCAB,ADCAC,ADCAD,ADCAE,ADCAH,ADCAL,ADCAHL,ADCAA; 88
	DC.L	SUBB,SUBC,SUBD,SUBE,SUBH,SUBL,SUBHL,SUBA	; 90
	DC.L	SBCB,SBCC,SBCD,SBCE,SBCH,SBCL,SBCHL,SBCA	; 98
	DC.L	ANDB,ANDC,ANDD,ANDE,ANDH,ANDL,ANDHL,ANDA	; A0
	DC.L	XORB,XORC,XORD,XORE,XORH,XORL,XORHL,XORA	; A8
	DC.L	ORB,ORC,ORD,ORE,ORH,ORL,ORHL,ORA		; B0
	DC.L	CPB,CPC,CPD,CPE,CPH,CPL,CPHL,CPA		; B8
	DC.L	RETNZ,POPBC,JPNZ,CALL,CALLNZ,PUSHBC,ADDAN,RST0	; C0
	DC.L	RETZ,IRET,JPZ,RINSCB,CALLZ,JP,ADCAN,RST8	; C8
	DC.L	RETNC,POPDE,JPNC,OUTNA,CALLNC,PUSHDE,SUBN,RST10	; D0
	DC.L	RETC,EXX,JPC,INAN,CALLC,RINSDD,SBCN,RST18	; D8
	DC.L	RETPO,POPHL,JPPO,EXSPHL,CALLPO,PUSHHL,ANDN,RST20; E0
	DC.L	RETPE,JPHL,JPPE,EXDEHL,CALLPE,RINSED,XORN,RST28	; E8
	DC.L	RETP,POPAF,JPP,DI,CALLP,PUSHAF,ORN,RST30	; F0
	DC.L	RETM,LDSPHL,JPM,EI,CALLM,RINSFD,CPN,RST38	; F8
	DS.L	256

	ELSEIF

	DC.L	NOP,LDBCN,LDBCA,INCBC,INCB,DECB,LDBN,IRLCA	; 00
	DC.L	EXAF,ADDHLBC,LDABC,DECBC,INCC,DECC,LDCN,IRRCA	; 08
	DC.L	DJNZ,LDDEN,LDDEA,INCDE,INCD,DECD,LDDN,IRLA	; 10
	DC.L	JR,ADDHLDE,LDADE,DECDE,INCE,DECE,LDEN,IRRA	; 18
	DC.L	JRNZ,LDHLN,LDMHL,INCHL,INCH,DECH,LDHN,DAA	; 20
	DC.L	JRZ,ADDHLHL,LDHLM,DECHL,INCL,DECL,LDLN,ICPL	; 28
	DC.L	JRNC,LDSPN,LDMA,INCSP,INCHLM,DECHLM,LDHLMN,SCF	; 30
	DC.L	JRC,ADDHLSP,LDAM,DECSP,INCA,DECA,LDAN,CCF	; 38
	DC.L	LDBB,LDBC,LDBD,LDBE,LDBH,LDBL,LDBHL,LDBA	; 40
	DC.L	LDCB,LDCC,LDCD,LDCE,LDCH,LDCL,LDCHL,LDCA	; 48
	DC.L	LDDB,LDDC,LDDD,LDDE,LDDH,LDDL,LDDHL,LDDA	; 50
	DC.L	LDEB,LDEC,LDED,LDEE,LDEH,LDEL,LDEHL,LDEA	; 58
	DC.L	LDHB,LDHC,LDHD,LDHE,LDHH,LDHL,LDHHL,LDHA	; 60
	DC.L	LDLB,LDLC,LDLD,LDLE,LDLH,LDLL,LDLHL,LDLA	; 68
	DC.L	LDHLB,LDHLC,LDHLD,LDHLE,LDHLH,LDHLL,HALT,LDHLA	; 70
	DC.L	LDAB,LDAC,LDAD,LDAE,LDAH,LDAL,LDAHL,LDAA	; 78
	DC.L	ADDAB,ADDAC,ADDAD,ADDAE,ADDAH,ADDAL,ADDAHL,ADDAA; 80
	DC.L	ADCAB,ADCAC,ADCAD,ADCAE,ADCAH,ADCAL,ADCAHL,ADCAA; 88
	DC.L	SUBB,SUBC,SUBD,SUBE,SUBH,SUBL,SUBHL,SUBA	; 90
	DC.L	SBCB,SBCC,SBCD,SBCE,SBCH,SBCL,SBCHL,SBCA	; 98
	DC.L	ANDB,ANDC,ANDD,ANDE,ANDH,ANDL,ANDHL,ANDA	; A0
	DC.L	XORB,XORC,XORD,XORE,XORH,XORL,XORHL,XORA	; A8
	DC.L	ORB,ORC,ORD,ORE,ORH,ORL,ORHL,ORA		; B0
	DC.L	CPB,CPC,CPD,CPE,CPH,CPL,CPHL,CPA		; B8
	DC.L	RETNZ,POPBC,JPNZ,JP,CALLNZ,PUSHBC,ADDAN,RST0	; C0
	DC.L	RETZ,IRET,JPZ,RINSCB,CALLZ,CALL,ADCAN,RST8	; C8
	DC.L	RETNC,POPDE,JPNC,OUTNA,CALLNC,PUSHDE,SUBN,RST10	; D0
	DC.L	RETC,EXX,JPC,INAN,CALLC,RINSDD,SBCN,RST18	; D8
	DC.L	RETPO,POPHL,JPPO,EXSPHL,CALLPO,PUSHHL,ANDN,RST20; E0
	DC.L	RETPE,JPHL,JPPE,EXDEHL,CALLPE,RINSED,XORN,RST28	; E8
	DC.L	RETP,POPAF,JPP,DI,CALLP,PUSHAF,ORN,RST30	; F0
	DC.L	RETM,LDSPHL,JPM,EI,CALLM,RINSFD,CPN,RST38	; F8
	DS.L	256

	ENDC

;   ---------------------------------------------------------------------
	DS.L	20
;   ---------------------------------------------------------------------

	IFD	TURBOR
DREGIN98=VioTab-REGS
DREGOUT98=(VioTab+4)-REGS
DREGOUT99=(VioTab+8)-REGS
DREGOUT9A=(VioTab+12)-REGS
	ELSE
DREGIN98=(INS+($98*4))-REGS
DREGOUT98=(OUTS+($98*4))-REGS
DREGOUT99=(OUTS+($99*4))-REGS
DREGOUT9A=(OUTS+($9A*4))-REGS
	ENDC

;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------



	CNOP	0,4
; Line interrupt line reached: FH (S#1 bit 0). With IE1 on (R#0 bit 4) it
; stays up until S#1 is read and requests the interrupt (FastInterRun).
; With IE1 off it is cleared at the next line, and S#1 reads show it only
; for the first 288 VDP clocks (316 text) of the line (FHWIN), as openMSX:
; Jailbreak polls FH with IE1 off right after setting R#19, while Zanac EX's
; VBlank handler must not see a match from line 208 (it would take its
; line-interrupt path in VBlank: page 1 shown, sprites off).
InterHor:
	BSET	#0,DVDPS1(A3)		; Petici�n de Interrupci�n Horizontal.
	MOVE.B	#7,PetInt38(A3)		; Petici�n de Interrupci�n.
	BTST	#4,DVDP0(A3)
	BNE.S	InterHorX
	MOVE.B	#2,PetInt38(A3)		; IE1 off: cleared at the next line (1 would
					; clear it here, before the line runs).
InterHorX:
	JMP	([JumpCurLine.W,PC,D1.W*4])

	CNOP	0,8
MiraInter:
	IFD	EXCALL			; (5.0, debug) the Z80 PC (after the
	MOVE.L	A4,ExcPcSv		; opcode) and the line at each line
	MOVE.L	ExcPcPtr,A4		; end, a ring of 1024 (ExcReport).
	MOVE.W	A5,D1			; D1 is free here (as TRPcLog).
	SUB.W	(A7),D1
	MOVE.W	D1,(A4)+
	MOVE.W	CurLine(A3),(A4)+
	CMP.L	#ExcPcEnd,A4
	BCS.S	MiraXR
	LEA	ExcPcRing,A4
MiraXR:	MOVE.L	A4,ExcPcPtr
	MOVE.L	ExcPcSv,A4
	ENDC
	IFD	TURBOR
	IFD	PERF
	JMP	TRPcLog			; (debug) PC ring
MiraInterL:
	ENDC
	TST.B	R8Pend			; (turbo R) a CPU switch due
	BNE.L	R8PendDo
	ENDC
MiraInterN:
	TST.B	EIForce			; (4.1.2) Forced by EI: not a line end.
	BNE.S	MiraInterEI
	TST.B	BandSplitP		; A split asked for a band here.
	BEQ.S	MiraInterBRet
	JMP	MiraInterBSplit
MiraInterBRet:
	ADDQ.B	#1,CurLine+1(A3)
	MOVE.W	CurLine(A3),D1
	CMP.W	HorLine(A3),D1		; �Generar Line Int.?
	BEQ.S	InterHor
	JMP	([JumpCurLine.W,PC,D1.W*4])

; (4.1.2) The instruction after an EI with an interrupt pending has run:
; the line's cycles back, then the interrupt as a line end would take it
; (InterRunV / InterRun check IE0 or IE1 and IFF; D2 holds the opcode
; already fetched, as at InterX), the line interrupt first as in
; FastInterRun / FaInRuCon. Not FastInterRun itself: that counts the
; line interrupt's FH lines down once a line.
MiraInterEI:
	SF	EIForce
	MOVE.W	EISave,D1
	ADD.W	D1,(A3)
	MOVEQ	#0,D1
	TST.B	PetInt38(A3)		; Line interrupt pending (FH up)...
	BEQ.S	MiraInterEIV
	BTST	#4,DVDP0(A3)		; ...with IE1 on: looked at before the
	BNE	InterRun		; VBlank, as FastInterRun does (a title
					; with IE0 off that never reads S#0 keeps
					; the VBlank flag up; InterRunV would
					; then return without the line one).
MiraInterEIV:
	TST.B	PetInt38+1(A3)		; VBlank pending.
	BNE	InterRunV
	JMP	([A3,D2.W*8])		; Vuelta al Z-80 emul.

MiraInter0:
	IFD	TURBOR			; (turbo R) R8VIO's last VDP access
	CMP.L	#-VPeriodPAL*R8LINE,VioLast ; counts from the frame start:
	BLT.S	MI0Vio			; back a frame (no further than that).
	SUB.L	#VPeriodNTSC*R8LINE,VioLast
	BTST	#1,DVDP9(A3)
	BEQ.S	MI0Vio
	SUB.L	#(VPeriodPAL-VPeriodNTSC)*R8LINE,VioLast
MI0Vio:
	ENDC
	IFD	SNAPLIVE
	TST.W	SnapLvN
	BEQ.S	MI0NoLive
	JMP	SnapLiveDo
MI0NoLive:
	ENDC
	IFD	BCR18
	BCLOG	5,VDPAdjust(A3),MidAdj-1,DVDP2(A3),VDPLinY(A3)
	ENDC
	ADDQ.B	#1,RFrame		; (LD A,R)
	ADDQ.W	#1,CmdFrN		; (4.3) CE busy time (CETime).
	IFND	NOFDC
	MOVE.L	#VPeriodPAL*HPeriod,D1	; (5.6) the WD2793 clock: a frame on
	BTST	#1,DVDP9(A3)
	BNE.S	FdcFrPal
	MOVE.L	#VPeriodNTSC*HPeriod,D1
FdcFrPal:	ADD.L	D1,FdcClk
	ENDC
	IFD	TURBOR
	MOVE.L	#VPeriodPAL*HPeriod,D1	; (turbo R) the E6h timer: a frame
	BTST	#1,DVDP9(A3)		; on (Z80 cycles, mod 14 x 65536).
	BNE.S	TRE6Pal
	MOVE.L	#VPeriodNTSC*HPeriod,D1
TRE6Pal:	ADD.L	D1,TRE6Acc
	CMP.L	#14*ZCYC*65536,TRE6Acc
	BCS.S	TRE6Ok
	SUB.L	#14*ZCYC*65536,TRE6Acc
TRE6Ok:
	MOVEQ	#0,D1			; (turbo R) the PCM count's lines.
	MOVE.W	#VPeriodPAL,D1
	BTST	#1,DVDP9(A3)
	BNE.S	PcmFrP
	MOVE.W	#VPeriodNTSC,D1
PcmFrP:	ADD.L	D1,PcmFrLn
	ENDC
	CLR.B	FastLineLeft
	CMP.B	#3,DirPrefs+$7E
	BEQ.S	MI0Fast10
	CMP.B	#4,DirPrefs+$7E
	BEQ.S	MI0Fast25
	CMP.B	#5,DirPrefs+$7E
	BEQ.S	MI0Fast50
	BRA.S	MI0FastDone
MI0Fast10:
	BTST	#1,DVDP9(A3)
	BEQ.S	MI0Fast10N
	MOVE.B	#31,FastLineLeft
	BRA.S	MI0FastDone
MI0Fast10N:
	MOVE.B	#26,FastLineLeft
	BRA.S	MI0FastDone
MI0Fast25:
	BTST	#1,DVDP9(A3)
	BEQ.S	MI0Fast25N
	MOVE.B	#78,FastLineLeft
	BRA.S	MI0FastDone
MI0Fast25N:
	MOVE.B	#65,FastLineLeft
	BRA.S	MI0FastDone
MI0Fast50:
	BTST	#1,DVDP9(A3)
	BEQ.S	MI0Fast50N
	MOVE.B	#156,FastLineLeft
	BRA.S	MI0FastDone
MI0Fast50N:
	MOVE.B	#131,FastLineLeft
MI0FastDone:
	SF	L0Arm			; (4.1.2) The display starts (L0Prep).
	SF	S5Valid			; 5th sprite flag: new frame.
	CLR.W	S5Next
	MOVE.W	#$0100,D1		; (4.0) The frame's bitplane DMA (MCOPP96)
	BTST	#6,DVDP1(A3)		; is R#1 BL as the display starts; changes
	BEQ.S	MI0BlOff		; during the display are BlankTab events
	MOVE.W	#$8100,D1		; (VDP1).
MI0BlOff:
	MOVE.W	D1,MCOPP96+2

;;	SF	PetInt38+1(A3)
;;	BCLR	#7,Estado(A3)		; Petici�n de Interrupci�n Vertical.


	MOVE.B	OverDat,VERPAN+6
	MOVE.B	OverDat,Ver9+6

	MOVE.B	DVDP2(A3),TabRasDATA+1	 ; VDP (2)
	MOVE.B	VDPAdjust(A3),TabRasDATA+3 ; VDP ($12)
	MOVE.B	V9R27,TabRasDATA+5	 ; (4.0) V9958 R#27, R#25
	MOVE.B	V9R25,TabRasDATA+6
	MOVE.B	V9R25,V9R25F		; (5.2) (the frame's R#25 bits from here)
	MOVE.B	V9R26,TabRasDATA+7
	MOVE.B	V9R26,R26Top		; (4.0) Tile modes: R#26 at the frame
	CLR.W	R26EvN			; start, no writes yet, NTROT stale.
	SF	NtFrame
	MOVE.B	VDPLinY(A3),TabRasDATA+4 ; VDP ($17)
	OR.B	#$03,TabRasCMDS		 ; Adjust + Scroll Y

	MOVEQ	#0,D1
	SUB.B	VDPLinY(A3),D1
	MOVE.W	D1,DesLinY(A3)
	MOVE.B	VDPLinY(A3),(TabRasDATA+4,D1.W*8) ; VDP ($17)
	MOVE.B	DVDP2(A3),(TabRasDATA+1,D1.W*8)	; VDP (2)
MiraInterBuc:
	IFD	R8SITE			; (turbo R) the R800 loses 27 of every
	MOVE.L	D1,R8LnSv		; 210 cycles to DRAM refresh (openMSX):
	MOVE.W	R8CostH+2*R8NH,D1	; 397 of the line's 456 ticks run
	R8H	228,397			; instructions in R800 mode
	ADD.W	D1,(A3)
	MOVEM.L	R8LnSv,D1		; (MOVEM: the ADD's flags stay)
	ELSEIF
	ADD.W	#HPeriod,(A3)		; Suma Cyclos de 1 linea.
	ENDC
	BMI.W	MiraInterCU
	IFD	CORRCHK
	JMP	CorrTest
CorrRet:
	ENDC
	TST.W	PetInt38(A3)
	BNE.S	FastInterRun
	JMP	([A3,D2.W*8])		; Vuelta al Z-80 emul.

; (4.6) A whole line went by without the Z80: a long instruction (LDIR,
; OTIR: up to ~125 lines in one go) still owes its cycles. FastInterRun only
; runs when the Z80 does, so a line interrupt flag raised with IE1 off (seen
; during its own line only, InterHor) stayed up until the instruction ended
; and the next interrupt's handler read it in S#1. Manbow 2's title: its
; split leaves R#23 = 9Ah, so FH comes at line 223 with IE1 off; an LDIR
; across the VBlank kept it up, the VBlank interrupt (taken late) saw FH,
; ran the split's handler, and the next frame started with the bottom's
; page 1 / 9Ah from line 0. Count it down here as FastInterRun does. With
; IE1 on the request stays pending as before.
MiraInterCU:
	TST.B	PetInt38(A3)
	BEQ	MiraInter
	BTST	#4,DVDP0(A3)
	BNE	MiraInter
	SUBQ.B	#1,PetInt38(A3)
	BNE	MiraInter
	BCLR	#0,DVDPS1(A3)
	JMP	MiraInter

	CNOP	0,4
MiraInter255:
	IFD	R8SITE
	MOVE.W	R8CostH+2*R8NH,D1	; (turbo R: R800 lines of 397)
	R8H	(VPeriodPAL-255)*228,(VPeriodPAL-255)*397
	ELSEIF
	MOVE.W	#(VPeriodPAL-255)*HPeriod,D1	; Suma Cyclos de x lineas PAL.
	ENDC
	BTST	#1,DVDP9(A3)
	BNE.S	EsModoPal
	IFD	R8SITE
	MOVE.W	R8CostH+2*R8NH,D1
	R8H	(VPeriodNTSC-255)*228,(VPeriodNTSC-255)*397
	ELSEIF
	MOVE.W	#(VPeriodNTSC-255)*HPeriod,D1	; Suma Cyclos de x lineas NTSC.
	ENDC
EsModoPal:
	ADD.W	D1,(A3)
	BMI	MiraInter
	TST.W	PetInt38(A3)
	BNE.S	FastInterRun
	JMP	([A3,D2.W*8])		; Vuelta al Z-80 emul.


	CNOP	0,4
FastInterRun:
	TST.B	PetInt38(A3)
	BEQ	InterRunV
	BTST	#4,DVDP0(A3)		; IE1 on: FH and the request stay up until
	BNE	InterRun		; S#1 is read (the V9938 holds INT; openMSX's
					; irqHorizontal), however long the Z80 runs
					; with interrupts off. They expired after
					; 7 lines: PapaZeroR's main loop has a
					; 22-24 line DI stretch, and when it covered
					; the HUD split's line (159) the split was
					; lost, SCREEN 3 to the bottom that frame.
	SUBQ.B	#1,PetInt38(A3)		; IE1 off: FH cleared after its own line.
	BNE.S	FaInRuCon
	BCLR	#0,DVDPS1(A3)		; Quita Petici�n de Interrupci�n Horizontal.
	TST.B	PetInt38+1(A3)
	BNE	InterRunV
	BRA	InterX
FaInRuCon:
	BTST	#4,DVDP0(A3)		; �Interrupci�n Horizontal?
	BNE	InterRun
	TST.B	PetInt38+1(A3)
	BNE	InterRunV
	BRA	InterX


ZALI:	SUBQ	#1,A5
	CLR.L	DIRCONTI+2
	SUBQ.B	#1,CurLine+1(A3)
	JMP	SALIR

;	------------------------=> Modo "Fast CPU"
	CNOP	0,4
ModoFastCPU:
	TST.B	fps60Dat(A3)		; �Se ha desbordado el frame?
	BEQ	EmulaGfx

	CMP.B	#1,DirPrefs+$7E
	BEQ.S	ModoFastNoCap
	SUBQ.B	#1,FastLineLeft
	BCS	EmulaGfx
ModoFastNoCap:
	SUBQ.B	#1,CurLine+1(A3)

	IFD	R8SITE			; (turbo R) the R800 loses 27 of every
	MOVE.L	D1,R8LnSv		; 210 cycles to DRAM refresh (openMSX):
	MOVE.W	R8CostH+2*R8NH,D1	; 397 of the line's 456 ticks run
	R8H	228,397			; instructions in R800 mode
	ADD.W	D1,(A3)
	MOVEM.L	R8LnSv,D1		; (MOVEM: the ADD's flags stay)
	ELSEIF
	ADD.W	#HPeriod,(A3)
	ENDC
	BMI	MiraInter

	JMP	([A3,D2.W*8])		; Vuelta al Z-80 emul.
;	------------------------<=

MiraInter192:
	IFND	NOSEG
	SEGCLOSE
	ENDC
	CMP.B	#1,DirPrefs+$7E
	BEQ	ModoFastCPU
	CMP.B	#3,DirPrefs+$7E
	BEQ	ModoFastCPU
	CMP.B	#4,DirPrefs+$7E
	BEQ	ModoFastCPU
	CMP.B	#5,DirPrefs+$7E
	BEQ	ModoFastCPU

EmulaGfx:
	BTST	#2,Key+14(A3)		; �Help Pulsada?
	BEQ	ZALI


	MOVE.B	#((INIPANT+224)&$FF),OverDat


;	-----------------------------
	MOVEM.L	D0-D7/A0-A7,Bufer(A3)
	LEA	BufBasura(PC),A7
PausaBuc:
;	---
	BSR	Emula1Frame
;	---
	LEA	Regs(PC),A3
	IFND	NO_LATEREAD
	JSR	LrRead			; (4.7) AGA live drawing: the input read
	ENDC				; just before the next tick (lag-4.7.md).

	BTST	#3,KEY+$E(A3)		; Modo MSX PAUSE
	BNE.S	PauseFin

	BTST	#3,PauseKey(A3)
	BEQ.S	PauseFin

	NOT.B	PauseDat(A3)
PauseFin:
	MOVE.B	KEY+$E(A3),PauseKey(A3)

	TST.B	PauseDat(A3)		; Modo MSX PAUSE
	BNE.S	PausaBuc
;	---
	MOVEM.L	Bufer(A3),D0-D7/A0-A7
;	-----------------------------

	BTST	#7,DVDP9(A3)		; �Modo 192?
	BNE	MiraInterBuc

	MOVE.B	#((INIPANT+192)&$FF),OverDat

	BRA.S	MiraInterVB	


	CNOP	0,4
MiraInter212:
	BTST	#7,DVDP9(A3)		; �Modo 212?
	BEQ	MiraInterBuc

	MOVE.B	#((INIPANT+212)&$FF),OverDat		; Modo 192 o 212

	NOP			; was: BRA.S	MiraInterVB (zero-length short branch)


	CNOP	0,4
MiraInterVB:

InterVer:
	ST	SCPend			; Sprite collisions: check at next S#0.
	MOVE.L	SCOnLo,SCBandF		; (4.1.2) This frame's sprite lines (SCCalc),
	MOVE.W	#$7FFF,SCOnHi		; the next frame's from the R#8 now.
	MOVE.W	#$7FFF,SCOnLo
	BTST	#1,DVDP8(A3)
	BNE.S	InterVerSB
	CLR.W	SCOnLo
InterVerSB:
	BSET	#7,Estado(A3)		; Petici�n de Interrupci�n Vertical.
	ST	PetInt38+1(A3)
	IFD	U2TRV
	TRVLOG	$EF,IFF(A3)		; (U2TRV) VBlank interrupt raised (IFF)
	ENDC

	IFD	R8SITE			; (turbo R) the R800 loses 27 of every
	MOVE.L	D1,R8LnSv		; 210 cycles to DRAM refresh (openMSX):
	MOVE.W	R8CostH+2*R8NH,D1	; 397 of the line's 456 ticks run
	R8H	228,397			; instructions in R800 mode
	ADD.W	D1,(A3)
	MOVEM.L	R8LnSv,D1		; (MOVEM: the ADD's flags stay)
	ELSEIF
	ADD.W	#HPeriod,(A3)
	ENDC
	BMI	MiraInter
InterRunV:
	BTST	#5,DVDP1(A3)		; �Interrupci�n Vertical?
	BEQ.S	InterX

InterRun:
	TST.B	IFF(A3)			; �Modo DI?
	BNE.S	SiInterRun
InterX:	JMP	([A3,D2.W*8])		; Vuelta al Z-80 emul.

SiInterRun:
	IFD	U2TRV
	TRVLOG	$E5,PetInt38(A3)	; (U2TRV) interrupt accepted (PetInt38)
	ENDC

	SF	IFF(A3)			; ( DI ) Interrupciones OFF.

;	----------------------=>  Mira si estamos en Halt y procede...
	TST.B	HaltDat(A3)
	BEQ.S	NoModoHalt
	SF	HaltDat(A3)
	ADDQ.W	#1,A5
NoModoHalt:
;	----------------------<=

;	----------------
	SUBQ.W	#1,A5
	SUB.W	(A7),A5
	MOVE.W	A5,D2
;	----------------
	IFD	R8SITE
	R8SUB	13,7,D1			; (turbo R) R800: 7, an estimate (as RST)
	ELSEIF
	SUB.W	#13,(A3)		; * Resta Cycles * (4.0) 13 as a Z80 IM 1 (was 7)
	ENDC
;	----------------
	MOVEQ	#0,D1
	SUBQ.W	#2,D0
	MOVE.W	D0,D1
	CogePagE D1,A6
	move.b	d2,(a6)
	MOVE.W	D0,D1
	ADDQ.W	#1,D1
	CogePagE D1,A4
	lsr.w	#8,d2
	move.b	d2,(a4)

	MOVE.W	#$0100,D2
	MOVE.L	PagRead(A3),A4
	LEA	$38(A4),A5
	LEA	RESTA0(A3),A7
;	----------------
	TST.B	ModoInt(A3)
	BNE.S	NoModo1
	Otra2
;	----------------
NoModo1:
	BMI.S	SiModo2			; �Es Modo IM 0?
	LEA	$38(A4),A5		; (4.0) IM 0: the MSX bus reads FFh = RST 38h
	Otra2				; (as openMSX). It went to 0066h (NMI).
;	----------------
SiModo2:
	IFD	R8SITE
	R8SUB	6,3,D1			; (4.0) IM 2: 19 cycles (R800: +3, estimate)
	ELSEIF
	SUBQ.W	#6,(A3)			; (4.0) IM 2: 19 cycles
	ENDC
	MOVE.W	I(A3),D1
	ST	D1
	CogePag	D1,A4
	MOVE.W	(A4),D1
	ROR.W	#8,D1
	CogePag	D1,A5
	LEA	Restas(A3,D1.W*8),A7
	Otra2
;	----------------




;	----------------
	CNOP	0,4
JumpCurLine:
	DC.L	MiraInter0S	; 0 (-> MiraInter0)
	REPT	7
	DC.L	MiraInterBuc	; 1 -> 7
	ENDR
	DC.L	MiraInterSnapT	; 8: sprite snapshot, top of the screen
	REPT	7
	DC.L	MiraInterBuc	; 9 -> 15
	ENDR
	DC.L	MiraInterBand	; 16: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 17 -> 31
	ENDR
	DC.L	MiraInterBand	; 32: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 33 -> 47
	ENDR
	DC.L	MiraInterBand	; 48: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 49 -> 63
	ENDR
	DC.L	MiraInterBand	; 64: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 65 -> 79
	ENDR
	DC.L	MiraInterBand	; 80: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 81 -> 95
	ENDR
	DC.L	MiraInterSnap	; 96: sprite snapshot (+ band)
	REPT	15
	DC.L	MiraInterBuc	; 97 -> 111
	ENDR
	DC.L	MiraInterBand	; 112: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 113 -> 127
	ENDR
	DC.L	MiraInterBand	; 128: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 129 -> 143
	ENDR
	DC.L	MiraInterBand	; 144: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 145 -> 159
	ENDR
	DC.L	MiraInterBand	; 160: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 161 -> 175
	ENDR
	DC.L	MiraInterBand	; 176: mode 2 band snapshot
	REPT	15
	DC.L	MiraInterBuc	; 177 -> 191
	ENDR

	DC.L	MiraInter192	; 192

	REPT	212-193
	DC.L	MiraInterBuc	; 193 -> 211
	ENDR

	DC.L	MiraInter212	; 212

	REPT	255-213
	DC.L	MiraInterBuc	; 213 -> 254
	ENDR

	DC.L	MiraInter255	; 255
;	----------------

;	----------------
	CNOP	0,8
		DS.L	80	; No Quitar. (Va delante de BufBasura)
BufBasura:	DS.L	20
;	----------------


; ---------------------------------=> Emulaci�n de 1 Frame.
	CNOP	0,4
Emula1Frame:
	IFD	LAGLOG			; (4.7 lag test build) end of the
	JSR	LagEntry		; emulated frame: beam and VBlank.
	ENDC
	JSR	EsPass			; (6.1) the sprites before the wait
	IFND	NO_LATEREAD
	BSR	LrEntry			; (4.7) this frame's emulation time
	ENDC
	IFND	NO_EARLYDRAW		; (4.7) An RTG frame is drawn as soon as
	SF	EarlyDone		; it is emulated, not after the wait for
	JSR	RtgUse			; the next tick: on screen a frame sooner
	TST.B	RtgNow			; (Docs/agent_notes/lag-4.7.md); so is a
	IFND	NO_EARLYDB		; Smooth Display frame (E1FEarDb). Other
	BEQ.S	E1FEarA			; AGA frames as before: drawn after the
	ELSE				; wait.
	BEQ.S	E1FLate
	ENDC
	BSR	E1FTail
	ST	EarlyDone
	IFND	NO_EARLYDB
	BRA.S	E1FLate
E1FEarA:
	BSR	E1FEarDb
	ENDC
E1FLate:
	TST.B	EarlyDone		; (committed after the early render)
	BNE.S	E1FComX
	ENDC
	JSR	DbCommitF		; (4.0) double buffer: show the last frame
					; (or drop it, if late: DbCommitF)
E1FComX:
	IFD	PERF
	JSR	PerfStamp		; A: Z80 frame done.
	MOVE.L	PerfNow,PerfA
	ENDC

	IFND	NO_LATEREAD
	BSR	LrPreW			; (4.7) will it wait for the tick?
	ENDC
	IFD	W60LOG
	JSR	W60Pre			; (debug) the frame-end log
	ENDC
	BSR	Wait60fps
	IFD	W60LOG
	JSR	W60Post
	ENDC
	IFND	NO_LATEREAD
	BSR	LrTickSt		; (4.7) the tick's time
	ENDC

	IFD	PERF
	JSR	PerfStamp		; B: waited for the Amiga frame.
	MOVE.L	PerfNow,PerfB
	ENDC
	IFD	PERF			; (4.0) Display timing: Amiga frames
	MOVEM.L	D0-D1/A0,-(SP)		; since the last MSX frame, by MSX frame
	MOVE.L	PerfTick,D0		; (DispLog, perf.bin): 1 = smooth, 2+ =
	SUB.L	DispLast,D0		; the frame before stayed on screen
	ADD.L	D0,DispLast		; longer (judder).
	CMP.L	#255,D0
	BLS.S	DispLg1
	MOVE.L	#255,D0
DispLg1:
	MOVE.L	DispN,D1
	AND.W	#4095,D1
	LEA	DispLog,A0
	MOVE.B	D0,(A0,D1.W)
	MOVE.L	$DFF004,D0		; (and the beam line / 2 at that point)
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	LSR.W	#1,D0
	LEA	DispLine,A0
	MOVE.B	D0,(A0,D1.W)
	LEA	DispTick,A0
	MOVE.B	PerfTick+3,(A0,D1.W)
	ADDQ.L	#1,DispN
	MOVEM.L	(SP)+,D0-D1/A0
	ENDC

	IFND	NO_EARLYDRAW
	TST.B	EarlyDone		; (4.7) Drawn before the wait: its copper
	BNE.S	E1FRtgL			; list too.
	TST.B	RtgNow			; (4.7: RtgUse ran before the wait)
	ELSE
	JSR	RtgUse			; (4.5) An RTG frame: RtgFrame reads the
	ENDC
	BNE.S	E1FRtgL			; line events, no copper list is built.
	JSR	DbLineSafe		; (4.0) not the copper list on screen
	IFD	COPLINEDB
	JSR	CopLineSafe		; (review R5) nor after a late flip
	ENDC
	JSR	BMSPrep			; (4.0) bitmap-pair mode split: the top page
	JSR	E1FAcl			; *Z0* (6.1: or with the sprites)
E1FRtgL:

	LEA	Regs(PC),A3
	IFND	NO_LATEREAD
	BSR	LrDecide		; (4.7) LateRd: the input waits for LrRead
	ENDC
	JSR	Act_Hardware

	BTST	#0,KEY+14(A3)		; (4.0) Left Amiga (0 = pressed): swap the
	BNE.S	DskSwUp			; virtual disks in drives A and B (once per
	TST.B	DskSwHeld		; press); the power LED blinks.
	BNE.S	DskSwLd
	ST	DskSwHeld
	TST.L	DIRVD1
	BEQ.S	DskSwLd
	MOVE.L	DIRVD0,DskSwT
	MOVE.L	DIRVD1,DIRVD0
	MOVE.L	DskSwT,DIRVD1
	MOVE.B	#25,DskSwLed
	BRA.S	DskSwLd
DskSwUp:
	SF	DskSwHeld
DskSwLd:
	TST.B	DskSwLed
	BEQ.S	DskSwFin
	SUBQ.B	#1,DskSwLed
	BEQ.S	DskSwOff
	BCLR	#1,$BFE001		; (LED on)
	BRA.S	DskSwFin
DskSwOff:
	FILTOFF		; (LED off)
DskSwFin:

	TST.L	KeyScrPtr		; Scripted test input (CLI key script).
	BEQ.S	NoKeyScr
	JSR	KeyScrRun
	IFD	STATEDUMP
	TST.B	DumpPend
	BEQ.S	NoKeyScr
	JSR	StDumpGo
	ENDC
NoKeyScr:
	IFD	AHIREPRO
	JSR	AhiRpFrame		; (test) AHI Repro: its Help each play
	ENDC
	IFD	LAGLOG			; (lag test) the input as sampled.
	JSR	LagSample
	ENDC

	IFD	PERFSPACE
; Test input that doesn't depend on window focus: Space (MSX row 8 bit 0,
; 0 = pressed) for 5 frames every 100 MSX frames from frame PERFSPACE on.
	ADDQ.L	#1,PerfFrN
	MOVE.L	PerfFrN,D1
	SUB.L	#PERFSPACE,D1
	BCS.S	PerfSpOff
	DIVU	#100,D1
	SWAP	D1
	CMP.W	#5,D1
	BCC.S	PerfSpOff
	BCLR	#0,KEY+8(A3)
	BRA.S	PerfSpFin
PerfFrN:	DC.L	0
PerfSpOff:
	BSET	#0,KEY+8(A3)
PerfSpFin:
	ENDC
	IFD	PERFKEY0
; Test input: "0" (MSX row 0 bit 0) for 10 frames from frame PERFKEY0
; (Monster Hunter: "push 0 to use SCC" on its title).
	MOVE.L	PerfFrN,D1
	SUB.L	#PERFKEY0,D1
	CMP.L	#10,D1
	BCC.S	PerfK0Off
	BCLR	#0,KEY+0(A3)
	BRA.S	PerfK0Fin
PerfK0Off:
	BSET	#0,KEY+0(A3)
PerfK0Fin:
	ENDC
	IFD	PERFDOWN
; Test input: a cursor key (MSX row 8 bit PERFDBIT: 4 left, 5 up, 6 down
; (default), 7 right) for 5 frames at frames PERFDOWN, +20 and +40.
; Relevo's Snowboarding: down x3 in its menu; BUN-GA-RUA: left (English)
; on its title. Then Space (PERFSPACE).
	IFND	PERFDBIT
PERFDBIT=6
	ENDC
	MOVE.L	PerfFrN,D1
	SUB.L	#PERFDOWN,D1
	BCS.S	PerfDnOff
	CMP.L	#60,D1
	BCC.S	PerfDnOff
	DIVU	#20,D1
	SWAP	D1
	CMP.W	#5,D1
	BCC.S	PerfDnOff
	BCLR	#PERFDBIT,KEY+8(A3)
	BRA.S	PerfDnFin
PerfDnOff:
	BSET	#PERFDBIT,KEY+8(A3)
PerfDnFin:
	ENDC

	IFD	PERF
	JSR	PerfStamp		; C: copper + hardware updates.
	MOVE.L	PerfNow,PerfC
	ENDC

	IFND	NO_EARLYDRAW		; (4.7) Drawn before the wait: only this
	TST.B	EarlyDone		; pass's key-script SNAP is left (the
	BEQ.S	E1FTail			; frame it holds is the one just drawn).
	TST.W	SnapPend
	BEQ.S	E1FEarX
	JSR	KeySnapDo
E1FEarX:
	RTS
	ENDC
E1FTail:
	TST.W	Refresh(PC)
	BNE	RefrCon
	MOVE.W	DirPrefs+$14,Refresh

	IFD	PERF
	MOVE.B	ScrModo(A3),PerfIntMin	; Screen mode of the last render,
	MOVE.B	DVDP0(A3),PerfIntMin+1	; and R#0.
	ENDC
	MOVE.B	ScrModo(A3),D1		; Another mode than the last render
	CMP.B	LastRend,D1		; (MODESW may have kept the caches).
	BEQ.S	RendSame
	MOVE.B	D1,LastRend
	ST	ACTODO(A3)
	ST	ACTODOB(A3)
	CMP.B	#$07,D1			; (5.2) Into SCREEN 8: SCR0 holds another
	SEQ	P8All			; mode's planes (P8AllChk).
RendSame:
	IFD	VWLOG
	VWLX	$FA,ScrModo(A3)	; (debug) this render's mode
	ENDC
	TST.B	RtgNow			; (4.5) On RTG: drawn there, nothing for
	BEQ.S	RendAga			; the AGA screen.
	SF	BMSOn			; (5.3) RTG: no pair-split display (BMSPrep
	CMP.B	#3,ScrModo(A3)		; runs for AGA frames only). End a pair
	BNE.S	RendRt8			; regime whose splits stopped, as PRINT5 and
	JSR	BMSEnd5			; PRINT8 do: else SCREEN 5 VDP commands
	BRA.S	RendRtF			; kept drawing into SCREEN 8's planes and
RendRt8:CMP.B	#7,ScrModo(A3)		; never reached VRAM, which is all RTG
	BNE.S	RendRtF			; shows (F-1 Spirit 3D Special: the
	JSR	BMSEnd8			; title's text, the race's helmet).
RendRtF:
	SF	EsDone			; (6.1) (an early AGA sprite pass is unused)
	SF	EsPend
	JSR	RtgFrame
	BRA.S	RendDone
RendAga:
	TST.B	DbOn			; (4.0) Double buffer: SCREEN 4 only.
	BEQ.S	RendDbOk
	CMP.L	#PRINT4S,RVDP(A3)
	BEQ.S	RendDbOk
	ADDQ.L	#1,DbStopR		; (debug: stopped by another renderer)
	JSR	DbStop
RendDbOk:
	TST.B	EsPend			; (6.1) a late frame's early sprite pass:
	BEQ.S	RendEsN			; its shift, sprites and line list just
	JSR	EsCommit		; before the tiles
RendEsN:
	JSR	([RVDP.W,A3])		; Emulaci�n del VDP.
	IFD	EDGELOG
	JSR	EdgeT1		; (debug) Lilly edge/jitter log
	ENDC
	SF	EsDone			; (6.1) the early sprite pass is used up
	JSR	BMSPost			; (4.0) pair split: COPPER8P's colours
	JSR	DdfSync			; (4.1.2) DDFSTRT/STOP follow FMODE
	TST.B	DbStopCop		; (4.0) Smooth display stopped this frame
	BEQ.S	RendNoSt		; after the $FC interrupt: the new mode's
	SF	DbStopCop		; list now, not the live COPPER4 template
	TST.B	CopIntDone		; (back buffer's pointers) for a frame.
	BEQ.S	RendNoSt
	MOVE.L	NEXTCOPP,$DFF084
RendNoSt:
	IFD	COPLINEDB
	JSR	CopLineFlip		; (4.0 draft) the list just built shows next
	ENDC
RendDone:
	IFD	LAGLOG			; (lag test) render done, VRAM sum.
	JSR	LagRender
	ENDC
	TST.W	SnapPend		; Key-script SNAP: hold this frame.
	BEQ.S	NoSnapDo
	JSR	KeySnapDo
NoSnapDo:
	IFD	TURBOR
	JSR	MCBEnd			; (turbo R) The frame's mode back (MCBSet).
	ENDC
	IFD	PERF
	JSR	PerfStamp		; D: VDP render done.
	MOVE.L	PerfNow,PerfD
	ADDQ.L	#1,PerfRec+24
	JSR	PerfFrame
	ENDC
	RTS
	IFND	NO_EARLYDRAW
	IFND	NO_EARLYDB
; (4.7) A Smooth Display frame (SCREEN 4, PRINT4S, the double buffer
; running) before the wait: its copper list, the render into the back buffer
; and the commit, then the wait for the tick and the input read. Shown from
; the second VBlank after the read of the input it answers, not the third.
; Not the frame that starts the double buffer (DbPre, in the render), nor
; one where DbPre would stop it (option off, MSX-Music).
E1FEarDb:
	LEA	Regs(PC),A3
	TST.B	DbOn
	BEQ.S	E1FEdX
	TST.B	PrefDbuf
	BEQ.S	E1FEdX
	TST.B	FmUsed
	BNE.S	E1FEdX
	CMP.L	#PRINT4S,RVDP(A3)
	BNE.S	E1FEdX
	JSR	ActBorder		; (the border colour goes in the snapshot)
	JSR	DbLineSafe
	IFD	COPLINEDB
	JSR	CopLineSafe
	ENDC
	JSR	BMSPrep
	JSR	ActCopperLine
	LEA	Regs(PC),A3		; (ActCopperLine's list pointer)
	BSR	E1FTail
	JSR	DbCommitF
	ST	EarlyDone
E1FEdX:
	RTS
	ENDC
	ENDC
RefrCon:
	IFD	TURBOR
	JSR	MCBEnd			; (turbo R) The frame's mode back (MCBSet).
	ENDC
	SUBQ.W	#1,Refresh
	TST.B	RtgNow			; (4.5) RTG frame skipped: its line
	BEQ.S	RefrNoRtg		; events used up all the same.
	JSR	RtgClrEv
RefrNoRtg:
	IFD	COPLINEDB
	JSR	CopLineFlip
	ENDC
	IFD	PERF
	MOVE.L	PerfC,PerfD		; Frame skipped: no render.
	JSR	PerfFrame
	ENDC
	RTS


Refresh:DC.W	0
	IFND	NO_EARLYDRAW
EarlyDone:	DC.B	0		; (4.7) this frame was drawn before the wait
		EVEN
	ENDC

	IFND	NO_LATEREAD
; (4.7) Fix B, the late input read (Docs/agent_notes/lag-4.7.md). With AGA
; live drawing the frame is drawn at the tick, the Z80 then emulates the
; next one and the loop idles until the next tick. LrRead moves the
; keyboard and joystick read from the tick to the end of that idle time:
; the next tick (this one plus the measured period) less the slowest
; emulation of the last 32 frames and a margin. Times are CIA-B TOD counts
; (one a native line, in any display mode). A late frame costs no frame
; (Wait60fps returns at once, the render starts late). The sound stays at
; the tick (Act_Hardware). Off for RTG, Smooth Display, Fast CPU, Turbo.
LRMARGIN=24
TodNow:					; D0.L = CIA-B TOD (the high byte
	MOVEQ	#0,D0			; latches, the low byte last).
	MOVE.B	$BFDA00,D0
	LSL.L	#8,D0
	MOVE.B	$BFD900,D0
	LSL.L	#8,D0
	MOVE.B	$BFD800,D0
	RTS
LrEntry:				; Emula1Frame entry: the Z80 frame is done.
	MOVEM.L	D0-D1/A0,-(SP)
	BSR.S	TodNow
	SUB.L	LrRd(PC),D0
	AND.L	#$FFFFFF,D0
	CMP.L	#$7FFF,D0
	BLS.S	LrEn1
	MOVE.W	#$7FFF,D0
LrEn1:	MOVE.W	LrIdx(PC),D1
	ADDQ.W	#2,D1
	AND.W	#62,D1
	MOVE.W	D1,LrIdx
	LEA	LrRing(PC),A0
	MOVE.W	D0,(A0,D1.W)
	MOVEM.L	(SP)+,D0-D1/A0
	RTS
LrPreW:					; Before Wait60fps: does it wait?
	MOVE.L	A0,-(SP)
	LEA	Regs(PC),A0
	SF	LrWait
	CMP.B	#2,DirPrefs+$7E		; (Turbo: no wait)
	BEQ.S	LrPw1
	TST.B	fps60Dat(A0)		; (0: the tick has passed already)
	SNE	LrWait
LrPw1:	MOVE.L	(SP)+,A0
	RTS
LrTickSt:				; After Wait60fps: the tick's time.
	MOVEM.L	D0-D1,-(SP)
	BSR.S	TodNow
	TST.B	LrWait
	BEQ.S	LrTs2			; (no wait: not the tick's time)
	TST.B	LrTOk
	BEQ.S	LrTs1
	MOVE.L	D0,D1			; two ticks in a row: the period
	SUB.L	LrTick(PC),D1
	AND.L	#$FFFFFF,D1
	CMP.L	#200,D1
	BCS.S	LrTs0
	CMP.L	#330,D1
	BHI.S	LrTs0
	MOVE.W	D1,LrPer
	BRA.S	LrTs1
LrTs0:	CLR.W	LrPer
LrTs1:	MOVE.L	D0,LrTick
LrTs2:	MOVE.B	LrWait,LrTOk
	MOVEM.L	(SP)+,D0-D1
	RTS
LrDecide:				; Before Act_Hardware: read late?
	SF	LateRd
	TST.B	EarlyDone		; (RTG, early Smooth Display: drawn)
	BNE.S	LrDcX
	TST.B	RtgNow
	BNE.S	LrDcX
	TST.B	DbOn			; (double buffer: the commit's timing)
	BNE.S	LrDcX
	TST.B	DirPrefs+$7E		; (Fast CPU, Turbo)
	BNE.S	LrDcX
	TST.B	LrTOk			; (this tick's time is known)
	BEQ.S	LrDcX
	TST.W	LrPer
	BEQ.S	LrDcX
	ST	LateRd
LrDcX:	RTS
LrRead:					; After Emula1Frame (EmulaGfx).
	TST.B	LateRd
	BEQ.S	LrRdT
	LEA	LrRing(PC),A0		; D2 = the slowest of the last 32
	MOVEQ	#31,D1
	MOVEQ	#0,D2
LrMx:	CMP.W	(A0)+,D2
	BCC.S	LrMx2
	MOVE.W	-2(A0),D2
LrMx2:	DBF	D1,LrMx
	MOVEQ	#0,D1
	MOVE.W	LrPer(PC),D1
	SUB.L	D2,D1
	SUB.L	#LRMARGIN,D1		; lines from the tick to the read
	BLE.S	LrRdK			; (no time to spare: read now)
	ADD.L	LrTick(PC),D1
	AND.L	#$FFFFFF,D1		; D1 = the time of the read
LrWt:	BSR	TodNow
	MOVE.L	D1,D2
	SUB.L	D0,D2
	AND.L	#$FFFFFF,D2		; lines still to wait
	BEQ.S	LrRdK
	CMP.L	#400,D2			; (past it)
	BLS.S	LrWt
LrRdK:	LEA	Regs(PC),A3
	JSR	ActKeyJoy
	IFD	LAGLOG			; (lag test) the read's time in this
	MOVE.L	LagRPtr,A0		; frame's record (LagSample's VBlank
	MOVE.W	FMXVbl,-4(A0)		; and beam words).
	JSR	LagBeam
	MOVE.W	D0,-2(A0)
	ENDC
LrRdT:	BSR	TodNow
	MOVE.L	D0,LrRd
	LEA	Regs(PC),A3
	RTS
LrTick:	DC.L	0			; TOD at the last tick
LrRd:	DC.L	0			; TOD at the last input read
LrPer:	DC.W	0			; tick to tick, lines (0: not known)
LrIdx:	DC.W	0
LrRing:	DS.W	32			; emulation times, lines
LateRd:	DC.B	0			; this frame's input is read in LrRead
LrWait:	DC.B	0			; Wait60fps will wait for the tick
LrTOk:	DC.B	0			; LrTick is this tick's time
		EVEN
	ENDC

	IFD	COPLINEDB
; (4.0 draft, vasm -DCOPLINEDB=1) The per-line copper list double-buffered
; in every mode: the list ActCopperLine just built (CopperLineDos) becomes
; the one the mode's copper jumps to (ZALTO4-8) from the next frame start,
; and the next frame builds the other (DbSwapLines: list, routines and the
; restore table). Before, one list was rebuilt in place, and when the
; emulation ran late (Wait60fps returns at once) the rebuild overlapped the
; copper's run of it: lines above the beam kept last frame's events, lines
; below got the new ones. Smooth display swaps for itself (DbPost): nothing
; here while it is on. The jump's two words are not written while the
; copper is about to read them (lines 24-28). Docs/bitmap_line_events.md.
; (review R5) The copper reads the jump at line IniPant-17 = 26 in SCREEN 4
; (COPPER4) but at IniPant-1 = 42 in SCREEN 5-8 (NPLAx's second WAIT), so
; the wait covers lines 24-28 and 40-44. A flip after line 24 may come after
; this frame's read: the copper then runs the old list (Dos after the swap)
; to the end of the display, and the next rebuild must wait for that
; (CopLineSafe, as DbLineSafe does for Smooth display).
	CNOP	0,4
CopLineFlip:
	TST.B	DbOn
	BNE	CopLFX
	MOVE.L	D0,-(SP)
	SF	CopFlipLate
	TST.B	INTWB
	BNE.S	CopLFGo
CopLFW:	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#24,D0
	BCS.S	CopLFGo			; before both reads: shows this frame
	CMP.W	#$FC,D0
	BCC.S	CopLFGo			; after the list's end: next frame, safe
	ST	CopFlipLate		; the copper keeps the old list this frame
	SUB.W	#24,D0
	CMP.W	#5,D0
	BCS.S	CopLFW			; 24-28: SCREEN 4's read
	SUB.W	#16,D0
	CMP.W	#5,D0
	BCS.S	CopLFW			; 40-44: SCREEN 5-8's read
CopLFGo:
	MOVE.W	FMXVbl,CopFlipV
	MOVE.L	CopperLineDos,D0
	MOVE.W	D0,ZALTO4+6
	MOVE.W	D0,ZALTO5+6
	MOVE.W	D0,ZALTO6+6
	MOVE.W	D0,ZALTO7+6
	MOVE.W	D0,ZALTO8+6
	SWAP	D0
	MOVE.W	D0,ZALTO4+2
	MOVE.W	D0,ZALTO5+2
	MOVE.W	D0,ZALTO6+2
	MOVE.W	D0,ZALTO7+2
	MOVE.W	D0,ZALTO8+2
	JSR	DbSwapLines
	MOVE.L	(SP)+,D0
CopLFX:	RTS

; Before ActCopperLine: after a late flip the list it is about to rebuild is
; the one the copper is still running; wait until the beam is past the
; list's end ($FC) or a VBlank has come (as DbLineSafe). Keeps registers.
CopLineSafe:
	TST.B	DbOn
	BNE.S	CopLSX
	TST.B	CopFlipLate
	BEQ.S	CopLSX
	SF	CopFlipLate
	TST.B	INTWB
	BNE.S	CopLSX
	MOVEM.L	D0-D1,-(SP)
	MOVE.W	CopFlipV,D1
CopLSL:	CMP.W	FMXVbl,D1
	BNE.S	CopLSY
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#$FC,D0
	BCS.S	CopLSL
CopLSY:	MOVEM.L	(SP)+,D0-D1
CopLSX:	RTS
CopFlipLate:	DC.B	0
	EVEN
CopFlipV:	DC.W	0
	ENDC

; ---------------------------------=> Espera a 60fps
	CNOP	0,4
Wait60fps:
	LEA	Regs(PC),A3
	IFD	AHI
	TST.B	AhiPlay			; (AHI) the wait through StYield, the OS let in
	BEQ.S	W60Ahi0
	JMP	AhiW60
W60Ahi0:
	ENDC
	CMP.B	#2,DirPrefs+$7E		; �Modo Turbo?
	BEQ.S	NoWait60fps

	TST.B	fps60Dat(A3)
	BEQ.S	NoWait60fps

;;OFROFO:
;;	BTST	#6,$BFE001
;;	BEQ.S	OFROFO

;;EWCCFT:
;;	CMP.B	#$FF,$DFF006
;;	BNE.S	EWCCFT


	MOVE.B	#2,fps60Dat(A3)
Wait60fpsBuc:
	IFD	RTGDBG
	ADDQ.L	#1,RtgDbSpin		; (debug: time to spare, RTG speed row)
	ENDC
	CMP.B	#2,fps60Dat(A3)
	BEQ.S	Wait60fpsBuc
NoWait60fps:
	MOVE.B	#1,fps60Dat(A3)
	RTS
; ---------------------------------<=



;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-


; ***********************************************************
	DC.L	0
	CNOP	0,8
VBlk5:	DS.B	128		; VRAM 1 KB blocks written outside SCREEN 5/7.
TAB98:	DS.B	$800*8	; VRAM de 128Kb !!!!
	DC.L	0
	CNOP	0,8
	DS.B	512	; Seguridad!
TABSPR:	DS.B	512	; VRAM de 128Kb !!!
	DS.B	512	; Seguridad!
	DS.L	8

	IFNE	(TAB98-REGS)>$7FFE
	FAIL	"(TAB98-REGS) > 32Kb"
	ENDC
	CNOP	0,8
TAB98B:	DS.B	$800*8	; Dirty flags of cache bank 2 (GFXCA2).
	DC.L	0
	IFNE	(TAB98B-REGS)>$7FFE
	FAIL	"(TAB98B-REGS) > 32Kb"
	ENDC
; ***********************************************************





;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------





	CNOP	0,8
VDP20:	MVDPX	DVDPSX+1
VDP21:	MVDPX	DVDPSX
VDP22:	MVDPX	DVDPSY+1
VDP23:	MVDPX	DVDPSY
VDP24:	MVDPX	DVDPDX+1
VDP25:	MVDPX	DVDPDX
VDP26:	MVDPX	DVDPDY+1
VDP27:	MVDPX	DVDPDY
VDP28:	MVDPX	DVDPNX+1
VDP29:	MVDPX	DVDPNX
VDP2A:	MVDPX	DVDPNY+1
VDP2B:	MVDPX	DVDPNY
VDP2D:	MVDPX	DVDPARG
; <=---------------------------------------------------------=>
VDP2C:
	IFD	TRACE
	TRVLOG	$2C,D2			; (Trace: CPU colour bytes, LMMC/HMMC data.)
	ENDC
	ST	CmdAny			; (4.0) a command drew (any mode)
	ST	BMSCmd			; (4.0) pair split: the top page whole again
	ST	SCRTDirty
	MOVE.B	D2,DVDPCL(A3)
	MOVE.B	DVDPREG(A3),D2
	BTST	#0,DVDPS2(A3)		; �Ejecuci�n terminada?
	BEQ.S	V2CNoCopy

	IInsBuc
	MOVEM.L	D0-D7/A0-A6,BUFER(A3)

	MOVE.L	MSXVideoMode(A3),A4
	TST.B	V8CAct			; (4.4) SCREEN 8 HMMC/LMMC: to VRAM.
	BEQ.S	C8J
	JMP	C8In
C8J:
	TST.B	V5CAct			; (4.5) SCREEN 5 HMMC/LMMC on VRAM (RTG).
	BEQ.S	C5J
	JMP	C5In
C5J:

	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSR.B	#4,D1
	JMP	([COMANDOS.W,PC,D1.W*4])

	CNOP	0,8
V2CNoCopy:				; (5.3) R#44 with no command running: TR
	IFND	NOCETIME		; 0. A block command still busy (CEPOLL's
	TST.B	CEPend			; test, CETime) leaves TR as it is.
	BEQ.S	V2CIdle
	MOVE.W	CmdFrN,D1
	SUB.W	CEEndFr,D1
	BMI.S	V2CBusy
	BNE.S	V2CIdle
	MOVE.W	CurLine(A3),D1
	CMP.W	CEEndL,D1
	BCS.S	V2CBusy
	BHI.S	V2CIdle
	MOVE.W	(A3),D1
	CMP.W	CEEndLeft,D1
	BGT.S	V2CBusy
	ENDC
V2CIdle:
	BCLR	#7,DVDPS2(A3)
V2CBusy:
	MOVEQ	#0,D1
	SWAP	D2
	RTS

; <=---------------------------------------------------------=>
	CNOP	0,8
VDP2Enada:
	MOVE.B	D2,DVDPREG(A3)
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n terminada.
	CLR.W	CONTA2C(A3)
	SWAP	D2
	RTS
; -=*=*=-
	CNOP	0,8
VDP2E:
	IFD	BANDCHK
	BCLOG	1,D2,DVDPDY(A3),DVDPNY(A3),DVDPSY(A3)
	ENDC
; (4.3) CETime: a block command's busy time, from openMSX 21's per-access
; costs (VDP cycles, 1368 a line, 6 per Z80 cycle): HMMV 48 a byte, HMMM 88,
; YMMM 64, LMMV 96 a dot, LMMM 120, LINE 112 a dot + 32 a minor step, plus
; 56-64 a row. In the display window (BL on, lines 0..191/211) the VDP gets
; fewer access slots: x3/2 with sprites on, x5/4 with them off (Jailbreak's
; HMMM measured in openMSX). The end is kept as frame, line and cycles left
; for the S#2 reads (CEPOLL). No stack (A7 is the Restas table).
	IFND	NOCETIME
	MOVEM.L	D0-D6/A4,CESave
	SF	CEPend
	MOVE.L	MSXVideoMode(A3),A4
	CMP.L	#MODO5DATS,A4
	BEQ.S	CETmMd
	CMP.L	#MODO5WDATS,A4
	BEQ.S	CETmMd
	CMP.L	#MODO5PDATS,A4
	BEQ.S	CETmMd
	CMP.L	#MODO6DATS,A4
	BEQ.S	CETmMd
	CMP.L	#MODO7DATS,A4
	BEQ.S	CETmMd
	CMP.L	#MODO8DATS,A4
	BNE	CETmX
CETmMd:	MOVEQ	#0,D3
	MOVE.B	D2,D3
	LSR.B	#4,D3			; Command 0-15.
	MOVE.W	DVDPNX(A3),D4		; NX (dots), 0 = 512, at most the width.
	AND.W	#511,D4
	BNE.S	CETmNX
	MOVE.W	#512,D4
CETmNX:	CMP.W	$0C(A4),D4
	BLS.S	CETmNX2
	MOVE.W	$0C(A4),D4
CETmNX2:MOVE.W	DVDPNY(A3),D5		; NY, 0 = 1024.
	AND.W	#1023,D5
	BNE.S	CETmNY
	MOVE.W	#1024,D5
CETmNY:	MOVEQ	#0,D6
	MOVE.W	D4,D6
	CMP.B	#$C,D3
	BEQ.S	CETmHV
	CMP.B	#$D,D3
	BEQ.S	CETmHM
	CMP.B	#$E,D3
	BEQ.S	CETmYM
	CMP.B	#$8,D3
	BEQ.S	CETmLV
	CMP.B	#$9,D3
	BEQ.S	CETmLM
	CMP.B	#$7,D3
	BNE	CETmX			; Others: no busy time (as before).
	ADDQ.W	#1,D6			; LINE: NX+1 dots, NY minor steps.
	MULU.W	#112,D6
	MULU.W	#32,D5
	ADD.L	D5,D6
	BRA.S	CETmGo
CETmYM:	MOVE.W	DVDPDX(A3),D4		; YMMM: DX to the edge (DIX: to 0).
	AND.W	$04(A4),D4
	BTST	#2,DVDPARG(A3)
	BNE.S	CETmYL
	NEG.W	D4
	ADD.W	$0C(A4),D4
	SUBQ.W	#1,D4
CETmYL:	ADDQ.W	#1,D4
	MOVE.W	D4,D6
	DIVU.W	$1C(A4),D6		; Bytes.
	MULU.W	#64,D6
	ADD.W	#64,D6
	BRA.S	CETmRw
CETmHV:	DIVU.W	$1C(A4),D6		; HMMV: bytes x 48 + 56.
	MULU.W	#48,D6
	ADD.W	#56,D6
	BRA.S	CETmRw
CETmHM:	DIVU.W	$1C(A4),D6		; HMMM: bytes x 88 + 64.
	MULU.W	#88,D6
	ADD.W	#64,D6
	BRA.S	CETmRw
CETmLV:	MULU.W	#96,D6			; LMMV: dots x 96 + 64.
	ADD.W	#64,D6
	BRA.S	CETmRw
CETmLM:	MULU.W	#120,D6			; LMMM: dots x 120 + 64.
	ADD.W	#64,D6
CETmRw:	MULU.W	D5,D6			; x rows.
CETmGo:					; D6 = VDP cycles at the blank rate.
	MOVE.W	CurLine(A3),D3		; T = now in the frame (VDP cycles).
	MOVE.L	#VPeriodPAL*HPeriod,A4
	BTST	#1,DVDP9(A3)
	BNE.S	CETmP
	MOVE.L	#VPeriodNTSC*HPeriod,A4
CETmP:	CMP.W	#255,D3
	BNE.S	CETmP2
	MOVE.L	A4,D3
	BRA.S	CETmP3
CETmP2:	ADDQ.W	#1,D3
	MULU.W	#HPeriod,D3
CETmP3:	MOVE.W	(A3),D4
	EXT.L	D4
	SUB.L	D4,D3
	MULU.L	#ZVDP,D3
	MOVE.L	A4,D4			; Frame length (VDP cycles).
	MULU.L	#ZVDP,D4
	MOVE.L	D4,A4
	MOVEQ	#0,D5			; Display window end, 0 with BL off.
	BTST	#6,DVDP1(A3)
	BEQ.S	CETmBL
	MOVE.L	#192*HPeriod*ZVDP,D5
	BTST	#7,DVDP9(A3)
	BEQ.S	CETmBL
	MOVE.L	#212*HPeriod*ZVDP,D5
CETmBL:	MOVEQ	#3,D1			; Display rate num/den: 3/2 sprites on,
	MOVEQ	#2,D2			; 5/4 off (R#8 SPD).
	BTST	#1,DVDP8(A3)
	BEQ.S	CETmSp
	MOVEQ	#5,D1
	MOVEQ	#4,D2
CETmSp:	MOVEQ	#0,D0			; Frames ahead.
CETmLp:	CMP.L	D5,D3
	BCC.S	CETmBk
	MOVE.L	D5,D4			; In the display: room = (end - T) x den / num.
	SUB.L	D3,D4
	MULU.L	D2,D4
	DIVU.L	D1,D4
	CMP.L	D4,D6
	BHI.S	CETmDM
	MULU.L	D1,D6			; Ends here: T += N x num / den.
	DIVU.L	D2,D6
	ADD.L	D6,D3
	BRA.S	CETmEnd
CETmDM:	SUB.L	D4,D6
	MOVE.L	D5,D3
CETmBk:	MOVE.L	A4,D4			; In the blank: room = frame end - T.
	SUB.L	D3,D4
	CMP.L	D4,D6
	BHI.S	CETmBM
	ADD.L	D6,D3
	BRA.S	CETmEnd
CETmBM:	SUB.L	D4,D6
	MOVEQ	#0,D3
	ADDQ.W	#1,D0
	CMP.W	#100,D0			; (A runaway guard: 2 s.)
	BCS.S	CETmLp
CETmEnd:
	IFD	R8SITE
	DIVU.L	#ZVDP*ZCYC,D3		; (turbo R, 5.0) End: whole Z80 cycles,
	MULU.L	#ZCYC,D3		; in counter units (as the normal build).
	ELSEIF
	DIVU.L	#ZVDP,D3		; End: counter units in its frame.
	ENDC
	ADD.W	CmdFrN,D0
	MOVE.W	D0,CEEndFr
	MOVE.L	D3,D4			; Line, and the cycles left there.
	DIVU.L	#HPeriod,D4
	CMP.L	#255,D4
	BCS.S	CETmL
	MOVE.L	A4,D4			; Line 255 runs to the frame end.
	DIVU.L	#ZVDP,D4
	SUB.L	D3,D4
	MOVE.W	D4,CEEndLeft
	MOVE.W	#255,CEEndL
	BRA.S	CETmOn
CETmL:	MOVE.W	D4,CEEndL
	ADDQ.L	#1,D4
	MULU.L	#HPeriod,D4
	SUB.L	D3,D4
	MOVE.W	D4,CEEndLeft
CETmOn:	ST	CEPend
CETmX:	MOVEM.L	CESave,D0-D6/A4
	ENDC
	ST	CmdAny			; (4.0) a command drew (any mode)
	ST	BMSCmd			; (4.0) pair split: the top page whole again
	ST	SCRTDirty
	CMP.B	#$07,ScrModo(A3)
	BNE.S	Torna8
	JMP	VDP2Escr8
Torna8:
	TST.B	Rtg5Dir			; (4.5) RTG: SCREEN 5 commands on VRAM
	BEQ.S	Torna5			; (AmiMSX_Rtg_v4.asm, VDP2E5V).
	JMP	VDP2E5V
Torna5:

	IInsBuc
	MOVEM.L	D0-D7/A0-A6,BUFER(A3)

	CMP.L	#Modo5WDats,MSXVideoMode(A3)	; (4.0) ...and the wide layouts
	BEQ.S	P5MkGo
	CMP.L	#Modo5PDats,MSXVideoMode(A3)
	BEQ.S	P5MkGo
	CMP.L	#Modo5Dats,MSXVideoMode(A3)	; (4.0) Commands draw in the planes
	BEQ.S	P5MkGo			; only (SCREEN 5/7). Mark the 16-line
	CMP.L	#Modo7Dats,MSXVideoMode(A3)	; bands they draw in (Pl5Band), so
	BNE	P5MkAll			; leaving the mode converts only those
P5MkGo:
	CLR.L	P5CmdM			; (this command's bands)
	CLR.L	P5CmdM+4
	MOVE.B	D2,D3			; back to VRAM (ModoChg5a0).
	AND.W	#$F0,D3
	CMP.B	#$40,D3			; POINT, SRCH, LMCM: read only.
	BEQ	P5MkX
	CMP.B	#$60,D3
	BEQ	P5MkX
	CMP.B	#$A0,D3
	BEQ	P5MkX
	CMP.B	#$80,D3			; PSET, LINE (and STOP): all bands.
	BCC.S	P5MkBlk
	TST.B	D3
	BEQ	P5MkX
P5MkAll:				; (Commands in other modes: all bands,
	MOVEQ	#-1,D3			; as before 4.0.)
	MOVE.L	D3,P5CmdM
	MOVE.L	D3,P5CmdM+4
	BRA.S	P5MkOr
P5MkBlk:
	MOVE.W	DVDPDY(A3),D3		; Block commands: DY .. DY+-(NY-1).
	AND.W	#1023,D3
	MOVE.W	DVDPNY(A3),D4
	AND.W	#1023,D4
	BNE.S	P5MkN
	MOVE.W	#1024,D4
P5MkN:	BTST	#3,DVDPARG(A3)		; DIY: upwards.
	BEQ.S	P5MkDn
	SUB.W	D4,D3
	ADDQ.W	#1,D3
	AND.W	#1023,D3
P5MkDn:	CMP.L	#Modo7Dats,MSXVideoMode(A3)	; (4.3) SCREEN 7: 256-byte lines,
	BNE.S	P5MkD5			; so a band (2 KB, Pl5Band) is 8 of
	ADD.W	D3,D3			; them: count in half lines.
	ADD.W	D4,D4
P5MkD5:	MOVEQ	#0,D5			; First band, last band (wrapping).
	MOVE.W	D3,D5			; (D5's high word must be 0: the
	LSR.W	#4,D5			; bit-field offset is the whole long.)
	ADD.W	D4,D3
	SUBQ.W	#1,D3
	LSR.W	#4,D3
	SUB.W	D5,D3			; bands - 1
P5MkB:	AND.W	#63,D5
	BFSET	P5CmdM{D5:1}
	ADDQ.W	#1,D5
	DBF	D3,P5MkB
P5MkOr:	MOVE.L	P5CmdM,D3
	OR.L	D3,Pl5Band
	OR.L	D3,EEDirty		; (5.2) (EEPass)
	MOVE.L	P5CmdM+4,D3
	OR.L	D3,Pl5Band+4
	OR.L	D3,EEDirty+4
	ST	Pl5Dirty
P5MkX:

	MOVE.B	D2,DVDPREG(A3)
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n terminada.
	SF	V8CAct			; (4.4) (no SCREEN 8 HMMC/LMMC bytes)
	SF	V5CAct			; (4.5) (nor SCREEN 5 ones to VRAM)
	CLR.W	CONTA2C(A3)

	MOVE.L	DVDPSX(A3),DVDPSX2(A3)
	MOVE.L	DVDPDX(A3),DVDPDX2(A3)
	MOVE.L	DVDPNX(A3),DVDPNX2(A3)

	MOVE.L	MSXVideoMode(A3),A4

	MOVE.L	$04(A4),D1
	AND.L	D1,DVDPSX2(A3)
	AND.L	D1,DVDPDX2(A3)
	AND.L	D1,DVDPNX2(A3)

	LEA	$DFF002,A2

	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSR.B	#4,D1
	JMP	([COMANDOS.W,PC,D1.W*4])

	CNOP	0,8
COMANDOS:
	DC.L	STOP	; 0	STOP
	DC.L	STOP	; 1
	DC.L	STOP	; 2
	DC.L	STOP	; 3
	DC.L	POINT	; 4	POINT
	DC.L	PSET	; 5	PSET
	DC.L	SRCH	; 6	SRCH (4.4)
	DC.L	LINE	; 7	LINE
	DC.L	LMMV	; 8	Paint Punto.
	DC.L	LMMM	; 9	Copia de VRAM a punto.
	DC.L	LMCM	; A	Copia a la CPU.
	DC.L	LMMC	; B	Copia CPU a la VRAM.
	DC.L	HMMV	; C	Paint Byte.
	DC.L	HMMM	; D	Copia de VRAM a Byte.
	DC.L	YMMM	; E	Copia de VRAM a Byte. (Solo Y)
	DC.L	HMMC	; F	Copia de CPU a VRAM a Byte.

; ------------------------------------------------

; (4.0) Start a blit of D4.L = (rows<<6)|words: BLTSIZE, or BLTSIZV/BLTSIZH
; in the wide layouts, whose doubled rows can pass 1024. A2 = $DFF002.
BLTSZ:	MACRO
	TST.W	$3C(A4)
	BEQ.S	\@n
	MOVE.L	\1,BltSzTmp		; (no stack: A7 is the Restas table)
	LSR.L	#6,\1
	MOVE.W	\1,$5C-2(A2)
	MOVE.L	BltSzTmp,\1
	AND.W	#63,\1
	MOVE.W	\1,$5E-2(A2)
	MOVE.L	BltSzTmp,\1
	BRA.S	\@x
\@n:	MOVE.W	\1,$58-2(A2)
\@x:
	ENDM

; (5.6 debug, -DBLTRACE) After a plane blit's dummy BBUSY read: count the
; blits (BlN), those the next read already shows idle (BlI), and those of
; 8 rows or more (BlIBig: a blit that size can't be done yet, so BBUSY came
; late, the PiStorm race), with the last such size (BlLast). \1 = the size
; as BLTSZ takes it. No stack (A7 is the Restas table); flags not kept.
BLTCHK:	MACRO
	IFD	BLTRACE
	ADDQ.L	#1,BlN
	BTST	#$E,(A2)
	BNE.S	\@x
	ADDQ.L	#1,BlI
	CMP.L	#8<<6,\1
	BCS.S	\@x
	ADDQ.L	#1,BlIBig
	MOVE.L	\1,BlLast
\@x:
	ENDC
	ENDM

	CNOP	0,8
STOP:
	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc
	SWAP	D2
	RTS

; ------------------------------------------------

	CNOP	0,8
YMMM:
	AND.W	#$FFFE,DVDPDX2(A3)		; Mascara de X dots.
	BTST	#2,DVDPARG(A3)
	BEQ.S	NoYMMMMaskX
	OR.W	#$0001,DVDPDX2(A3)		; Mascara de X dots.
NoYMMMMaskX:

	MOVE.W	DVDPDX2(A3),DVDPSX2(A3)
	CLR.W	DVDPNX2(A3)

	MOVE.L	(A7)+,RetOut(A3)
	BSR	CALCULAR
	MOVE.L	RetOut(A3),-(A7)

	OR.W	#$0FCA,D0

	AND.W	#$000F,D2
	JMP	([OPERACIONES.W,PC,D2.W*4])

; ------------------------------------------------

	CNOP	0,8
HMMV:
	MOVE.W	$1A(A4),D1		; (4.4) Whole bytes: the mode's X mask
	AND.W	D1,DVDPNX2(A3)		; (SCREEN 6: 4 dots a byte).
	AND.W	D1,DVDPDX2(A3)
	BTST	#2,DVDPARG(A3)
	BEQ.S	NoHMMVMaskX
	NOT.W	D1
	OR.W	D1,DVDPDX2(A3)
NoHMMVMaskX:
; (4.4) HMMV fills bytes, so each dot of the byte keeps its own colour (a
; SCREEN 5/7 byte 7Ch is the dots 7 and C; before 4.4 every dot took the
; low nibble, as in LMMV). HVPDat: the blitter's B data for 16 dots, per
; plane (the mask plane, then the colour planes). The pattern repeats
; every byte and DX is a whole byte, so the B shift keeps it. HMMV has no
; logical op (IMP).
	MOVE.W	$1C(A4),D1		; Dots a byte.
	CMP.W	#2,D1
	BCS.S	LMMV
	LEA	HVPDat,A0
	CLR.L	(A0)
	CLR.L	4(A0)
	CLR.L	8(A0)
	CLR.L	12(A0)
	MOVE.W	$20(A4),D3		; Bits a dot.
	MOVEQ	#0,D6			; Dot k = 0..15: bit 15-k of each word.
HVPk:	MOVE.W	D1,D4
	SUBQ.W	#1,D4
	MOVE.W	D6,D5
	AND.W	D4,D5
	SUB.W	D5,D4			; Dots after it in its byte: its
	MULU	D3,D4			; colour's shift.
	MOVEQ	#0,D5
	MOVE.B	DVDPCL(A3),D5
	LSR.W	D4,D5
	AND.B	$22(A4),D5
	BEQ.S	HVPn
	MOVE.L	D6,D4
	BFSET	(A0){D4:1}		; The mask plane: not colour 0.
	MOVE.W	$10(A4),D2
	SUBQ.W	#1,D2
HVPj:	ADD.W	#16,D4
	LSR.B	#1,D5
	BCC.S	HVPc
	BFSET	(A0){D4:1}
HVPc:	DBF	D2,HVPj
HVPn:	ADDQ.W	#1,D6
	CMP.W	#16,D6
	BCS.S	HVPk
	CLR.W	DVDPSX2(A3)
	MOVE.L	(A7)+,RetOut(A3)
	BSR	CALCULAR
	MOVE.L	RetOut(A3),-(A7)
	OR.W	#$03CA,D0
	AND.W	#$0FFF,D1
	BRA	HVPAT

LMMV:
	CLR.W	DVDPSX2(A3)
	MOVE.L	(A7)+,RetOut(A3)
	BSR	CALCULAR
	MOVE.L	RetOut(A3),-(A7)

	OR.W	#$03CA,D0
	AND.W	#$0FFF,D1

	AND.W	#$000F,D2
	JMP	([OPERACIONES.W,PC,D2.W*4])

; ------------------------------------------------

	CNOP	0,8
POINT:
	MOVE.W	DVDPSY2(A3),D1
	MULU	$2A(A4),D1
	MOVEQ	#0,D0
	MOVE.W	DVDPSX2(A3),D0
	MOVE.W	D0,D4
	MOVE.W	$28(A4),D2
	LSR.W	D2,D0
	ADD.L	D0,D1

	NOT.W	D4
	AND.W	$28(A4),D4
	MULU	$20(A4),D4

	MOVE.B	$22(A4),D3
					; (5.0) A7 is the Restas entry: a second
	MOVE.L	(A7)+,RetOut(A3)	; call level wrote over the entry before
					; it (RESTA0, POINT from 2000h-3FFFh).
	JSR	([$24.W,A4])
	MOVE.L	RetOut(A3),-(A7)
	LSR.B	D4,D1
	AND.B	D3,D1
	MOVE.B	D1,COLREAD(A3)
	BRA	V2EMAL

; ------------------------------------------------

; (4.4) SRCH: from (SX, SY) along X (DIX: leftwards) for a dot of the
; colour CLR (ARG's EQ: for a dot of another colour), as in openMSX. Found:
; S#2 BD (bit 4) set, S#8/S#9 its X; not found (past the edge): BD clear,
; S#8/S#9 the X past the edge (FE00h | X, as openMSX's getBorderX). Before
; 4.4 SRCH did nothing and BD toggled at each S#2 read. The dots are read
; as POINT reads them (the mode's $24 routine, which uses D0-D2 and A4).
	CNOP	0,8
SRCH:
					; (5.0) As POINT: our return off A7 while
	MOVE.L	(A7)+,RetOut(A3)	; the dots are read (JSR below).
	MOVE.L	A4,A5
	MOVEQ	#0,D5
	MOVE.W	DVDPSX2(A3),D5		; X.
	MOVEQ	#1,D6
	BTST	#2,DVDPARG(A3)
	BEQ.S	SrchTX
	MOVEQ	#-1,D6
SrchTX:	MOVE.B	DVDPCL(A3),D7
	AND.B	$22(A4),D7		; The colour.
	MOVE.W	$0C(A4),A6		; The width (256 or 512).
SrchLp:	MOVE.L	A5,A4
	MOVE.W	DVDPSY2(A3),D1
	MULU	$2A(A4),D1
	MOVEQ	#0,D0
	MOVE.W	D5,D0
	MOVE.W	D0,D4
	MOVE.W	$28(A4),D2
	LSR.W	D2,D0
	ADD.L	D0,D1
	NOT.W	D4
	AND.W	$28(A4),D4
	MULU	$20(A4),D4
	MOVE.B	$22(A4),D3
	JSR	([$24.W,A4])
	LSR.B	D4,D1
	AND.B	D3,D1
	CMP.B	D7,D1
	SEQ	D2
	BTST	#1,DVDPARG(A3)		; EQ: stop at another colour.
	BEQ.S	SrchEq
	NOT.B	D2
SrchEq:	TST.B	D2
	BNE.S	SrchHit
	ADD.W	D6,D5
	MOVE.W	A6,D2
	AND.W	D5,D2			; Past the edge (either side)?
	BEQ.S	SrchLp
	BCLR	#4,DVDPS2(A3)
	BRA.S	SrchEnd
SrchHit:BSET	#4,DVDPS2(A3)
SrchEnd:OR.W	#$FE00,D5
	MOVE.W	D5,SrchBX
					; (5.0) Our return back on A7.
	MOVE.L	RetOut(A3),-(A7)
	BRA	V2EMAL
SrchBX:	DC.W	$FFFF			; S#9 (high byte), S#8 (low byte).

	CNOP	0,8
PSET:
	MOVE.W	#1,DVDPNX2(A3)
	MOVE.W	#1,DVDPNY2(A3)
	MOVE.L	(A7)+,RetOut(A3)
	BSR	CALCULAR
	MOVE.L	RetOut(A3),-(A7)

	OR.W	#$03CA,D0
	AND.W	#$0FFF,D1
	AND.W	#$000F,D2
	JMP	([OPERACIONES.W,PC,D2.W*4])

; ------------------------------------------------

	CNOP	0,8
LMCM:
	BSET	#7,DVDPS2(A3)		; (5.3) TR 1: a dot ready.
	BSET	#0,DVDPS2(A3)		; Ejecuci�n no terminada.
	BNE	V2EMAL

	MOVE.L	A4,MODOPantV7

; (5.8) NX 0 is the full width and NY 0 the full height, as LMMC does
; (LMMCNoCeroX): NX = 512 (R#41 = 02h) masks to 0 in SCREEN 7 and the row
; counter ran 65536 reads, so CE never cleared (Earth, Sub ROM COPY to an
; array). CONTA3CX keeps the row length for the next rows (IVDP7).
	MOVE.W	DVDPNX2(A3),CONTA2CX(A3)
	BNE.S	LmcmNX
	MOVE.W	$0C(A4),CONTA2CX(A3)
LmcmNX:	MOVE.W	CONTA2CX(A3),CONTA3CX(A3)
	MOVE.W	DVDPNY2(A3),CONTA2C(A3)
	BNE.S	LmcmNY
	MOVE.W	$0E(A4),CONTA2C(A3)
LmcmNY:

	BRA	V2EMAL

; ------------------------------------------------

	CNOP	0,8
HMMC:
	MOVE.W	$1C(A4),D0
	SUBQ.B	#1,D0

	MOVE.W	$1A(A4),D1		; Mascara de X dots.
	AND.W	D1,DVDPDX2(A3)
	AND.W	D1,DVDPNX2(A3)

	AND.W	#$000F,D2
	MOVE.L	$34(A4),A0		; (4.0) the layout's routines
	MOVE.W	D2,D1			; (4.6) IMP (op 0 or 4) with 2 dots of
	AND.W	#$000B,D1		; 4 bits a byte (SCREEN 5/7): HMMCI4,
	BNE.S	HMMCGen			; the routine kept just before the
	CMP.W	#2,$1C(A4)		; layout's table.
	BNE.S	HMMCGen
	CMP.W	#4,$10(A4)
	BNE.S	HMMCGen
	MOVE.L	-4(A0),A0
	BRA.S	HMMCGo
HMMCGen:
	MOVE.L	(A0,D2.W*4),A0
HMMCGo:

	MOVE.B	DVDPCL(A3),D2

	BRA.S	HMMCont
; -=-=-=-
	CNOP	0,8
LMMC:
	MOVEQ	#0,D0

	AND.W	#$000F,D2
	MOVE.L	$34(A4),A0		; (4.0) the layout's routines
	MOVE.L	(A0,D2.W*4),A0

	MOVE.B	DVDPCL(A3),D2
	MOVE.W	$30(A4),D1
	ROL.B	D1,D2
HMMCont:
	BSET	#7,DVDPS2(A3)		; (5.3) TR 1: ready for a byte.
	BSET	#0,DVDPS2(A3)		; Ejecuci�n no terminada.
	BNE	NoIniLMMC


	MOVE.W	DVDPNX2(A3),CONTA2CX(A3)
	BNE.S	LMMCNoCeroX
	MOVE.W	$0C(A4),CONTA2CX(A3)
LMMCNoCeroX:
	MOVE.W	CONTA2CX(A3),CONTA3CX(A3)

	MOVE.W	DVDPNY2(A3),CONTA2C(A3)
	BNE.S	LMMCNoCeroY
	MOVE.W	$0E(A4),CONTA2C(A3)
LMMCNoCeroY:


	MOVE.W	DVDPDY2(A3),D1
	TST.W	$3C(A4)			; (4.0) Wide layouts: the line's bit
	BEQ.S	LmmcDyN			; offset (PLROWOFF; no stack here).
	AND.L	#$3FF,D1
	PLROWOFF	D1
	LSL.L	#3,D1
	BRA.S	LmmcDyW
LmmcDyN:
	MULU	$32(A4),D1
LmmcDyW:
	MOVEQ	#0,D7
	MOVE.W	DVDPDX2(A3),D7
	ADD.L	D7,D1

	MOVEQ	#0,D6
	MOVEQ	#$1,D5
	BTST	#2,DVDPARG(A3)
	BEQ.S	LMMCDESX
	MOVEQ	#-1,D5

	MOVE.W	$32(A4),D6
	ADD.W	CONTA2CX(A3),D6

	BTST	#3,DVDPARG(A3)
	BEQ.S	LMMCDESY

	MOVE.W	$32(A4),D6
	SUB.W	CONTA2CX(A3),D6
	NEG.L	D6

	BRA.S	LMMCDESY
	CNOP	0,4
LMMCDESX:
	MOVE.W	$32(A4),D6
	SUB.W	CONTA2CX(A3),D6
	BTST	#3,DVDPARG(A3)
	BEQ.S	LMMCDESY
	MOVE.W	$32(A4),D6
	ADD.W	CONTA2CX(A3),D6
	NEG.L	D6
LMMCDESY:

	TST.W	$3C(A4)			; (4.0) Wide layouts: the sprite tables'
	BEQ.S	LmmcTsN			; flags for the whole rectangle now (the
	MOVEM.L	D0-D1,LmmcSv		; bit offset no longer gives the line).
	MOVE.W	DVDPDY2(A3),D0
	MOVE.W	CONTA2C(A3),D1
	BTST	#3,DVDPARG(A3)
	BEQ.S	LmmcTsD
	SUB.W	D1,D0
	ADDQ.W	#1,D0
LmmcTsD:
	LSR.W	#1,D0			; TABSPR: 256 VRAM bytes, 2 lines each
	ADDQ.W	#1,D1
	LSR.W	#1,D1
	AND.W	#$1FF,D0
LmmcTsB:
	ST	(TABSPR.L,D0.W)
	ADDQ.W	#1,D0
	AND.W	#$1FF,D0
	DBF	D1,LmmcTsB
	MOVEM.L	LmmcSv,D0-D1
LmmcTsN:

	MOVE.W	$10(A4),D4
	MOVE.L	$2C(A4),A5

	MOVEM.L	D1/D4/D5/D6/A5,CPUCopyBuf

NoIniLMMC:

	JMP	(A0)

	CNOP	4,8
	DC.L	HMMCImp		; -4: (4.6) HMMC IMP, 2 dots of 4 bits (HMMC)
LMMCPunteros:
	DC.L	LMMCImp		; 0
	DC.L	LMMCAnd		; 1
	DC.L	LMMCOr		; 2
	DC.L	LMMCXor		; 3
	DC.L	LMMCImp		; 4
	DC.L	LMMCAnd		; 5
	DC.L	LMMCOr		; 6
	DC.L	LMMCXor		; 7
	DC.L	LMMCTImp	; 8
	DC.L	LMMCTAnd	; 9
	DC.L	LMMCTOr		; A
	DC.L	LMMCTXor	; B
	DC.L	LMMCTImp	; C
	DC.L	LMMCTAnd	; D
	DC.L	LMMCTOr		; E
	DC.L	LMMCTXor	; F


LMMCRut:MACRO

	MOVEM.L	CPUCopyBuf,D1/D4/D5/D6/A5

\@LMMCBuc1:

	MOVE.L	A5,A6
	MOVE.W	D4,D7

	IFC	"Cero","\1"
	BFTST	D2{24:D7}
	BNE.S	\@LMMCopy
	ROL.B	D7,D2
	BRA.S	\@NoLMMCopy
	CNOP	0,4
\@LMMCopy:
	ENDC

	SUBQ.B	#1,D7
	MOVEQ	#0,D3
\@LMMCBuc0:

	ROL.B	#1,D2			; Pone en Bit 0 el bit a copiar.

	IFC	"Xor","\2"

	BCC.S	\@NoCopy

	BFTST	(A6){D1:1}
	BEQ.S	\@SiCopy

	OR.B	#$01,D2			; Lo pone de 0 a 1 tras el Xor.

	ENDC

	IFC	"And","\2"
	BCS.S	\@NoCopy
	ENDC

	IFC	"Or","\2"
	BCC.S	\@NoCopy
	ENDC

\@SiCopy:

	BFINS	D2,(A6){D1:1}
	IFNC	"\3","0"
	BFINS	D2,\3(A6){D1:1}		; (4.0) the row's copy
	ENDC
\@NoCopy:
	OR.B	D2,D3
	SUB.L	$16(A4),A6
	DBF	D7,\@LMMCBuc0
	BFINS	D3,(A6){D1:1}
	IFNC	"\3","0"
	BFINS	D3,\3(A6){D1:1}
	ENDC
\@NoLMMCopy:

	ADD.L	D5,CPUCopyBuf

	SUBQ.W	#1,CONTA2CX(A3)
	BNE.S	\@NoResXLMMC

	ADD.L	D6,CPUCopyBuf

	SUBQ.W	#1,CONTA2C(A3)
	BEQ.S	\@LMMCFinalizar

	MOVE.W	CONTA3CX(A3),CONTA2CX(A3)

\@NoResXLMMC:
	ADDQ.L	#1,D1
	DBF	D0,\@LMMCBuc1

	IFC	"\3","0"		; (4.0: wide layouts marked at the start)
	LSR.L	#8,D1
	TST.W	$1E(A4)
	BEQ.S	\@NoRotes
	LSR.L	#1,D1
\@NoRotes:
	ST	(TABSPR.L,D1.W)
	ENDC


	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc
	SWAP	D2
	RTS

\@LMMCFinalizar:
	BCLR	#0,DVDPS2(A3)		; Ejecuci�n SI terminada.
	IFD	TRVLMMC
	CMP.W	#TRVLMMC,CONTA3CX(A3)
	BNE.S	\@nt
	ST	TrvLmmcDone
\@nt:
	ENDC
	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc
	SWAP	D2
	RTS

	ENDM


	CNOP	0,8
LMMCImp:	LMMCRut	Copy,Imp,0
LMMCAnd:	LMMCRut	Copy,And,0
LMMCOr:		LMMCRut	Copy,Or,0
LMMCXor:	LMMCRut	Copy,Xor,0
LMMCTImp:	LMMCRut	Cero,Imp,0
LMMCTAnd:	LMMCRut	Cero,And,0
LMMCTOr:	LMMCRut	Cero,Or,0
LMMCTXor:	LMMCRut	Cero,Xor,0

; (4.0) The wide layouts: each pixel also into the row's copy, 32 bytes on
; (layout 1) or 64 (layout 2, SP2).
	CNOP	0,8
LMMCImpW:	LMMCRut	Copy,Imp,32
LMMCAndW:	LMMCRut	Copy,And,32
LMMCOrW:	LMMCRut	Copy,Or,32
LMMCXorW:	LMMCRut	Copy,Xor,32
LMMCTImpW:	LMMCRut	Cero,Imp,32
LMMCTAndW:	LMMCRut	Cero,And,32
LMMCTOrW:	LMMCRut	Cero,Or,32
LMMCTXorW:	LMMCRut	Cero,Xor,32
	CNOP	0,8
LMMCImpP:	LMMCRut	Copy,Imp,64
LMMCAndP:	LMMCRut	Copy,And,64
LMMCOrP:	LMMCRut	Copy,Or,64
LMMCXorP:	LMMCRut	Copy,Xor,64
LMMCTImpP:	LMMCRut	Cero,Imp,64
LMMCTAndP:	LMMCRut	Cero,And,64
LMMCTOrP:	LMMCRut	Cero,Or,64
LMMCTXorP:	LMMCRut	Cero,Xor,64

	CNOP	4,8
	DC.L	HMMCImpW	; -4: (4.6) HMMC IMP (HMMC)
LMMCPunterosW:
	DC.L	LMMCImpW,LMMCAndW,LMMCOrW,LMMCXorW
	DC.L	LMMCImpW,LMMCAndW,LMMCOrW,LMMCXorW
	DC.L	LMMCTImpW,LMMCTAndW,LMMCTOrW,LMMCTXorW
	DC.L	LMMCTImpW,LMMCTAndW,LMMCTOrW,LMMCTXorW
	DC.L	HMMCImpP	; -4: (4.6) HMMC IMP (HMMC)
LMMCPunterosP:
	DC.L	LMMCImpP,LMMCAndP,LMMCOrP,LMMCXorP
	DC.L	LMMCImpP,LMMCAndP,LMMCOrP,LMMCXorP
	DC.L	LMMCTImpP,LMMCTAndP,LMMCTOrP,LMMCTXorP
	DC.L	LMMCTImpP,LMMCTAndP,LMMCTOrP,LMMCTXorP

; (4.6) HMMC with IMP in SCREEN 5/7 (2 dots of 4 bits a byte): what
; LMMCRut Copy,Imp does for the byte's two dots, with each plane's 2 bits in
; one bit-field write from TABOUTSC5 (port 98h's table: bits 1-0 the last
; plane .. 7-6 the first, 9-8 the mask plane, the left dot the high bit of
; each), so 5 chip RAM writes a byte instead of 10 (10 instead of 20 with the
; wide layouts' copy at \1). Same planes, mask, TABSPR mark, counters and end
; as the dot loop. The dot loop (\2) when the two dots could part: an odd bit
; offset, or the row could end after the first dot (CONTA2CX odd or under 2;
; HMMC keeps DX and NX even, so neither happens). Zanac EX: about 20% of the
; 030's time was this loop. No stack (A7 is the Restas table).
HMMCI4:	MACRO
	MOVEM.L	CPUCopyBuf,D1/D4/D5/D6/A5
	MOVE.W	CONTA2CX(A3),D7
	CMP.W	#2,D7
	BCS	\2
	OR.W	D1,D7
	BTST	#0,D7
	BNE	\2
	MOVEQ	#0,D3
	MOVE.B	D2,D3
	MOVE.W	(TABOUTSC5.L,D3.W*2),D3
	MOVE.L	$16(A4),D7		; a plane's size
	MOVE.L	A5,A6			; the last plane
	BFINS	D3,(A6){D1:2}
	IFNC	"\1","0"
	BFINS	D3,\1(A6){D1:2}
	ENDC
	SUB.L	D7,A6
	LSR.W	#2,D3
	BFINS	D3,(A6){D1:2}
	IFNC	"\1","0"
	BFINS	D3,\1(A6){D1:2}
	ENDC
	SUB.L	D7,A6
	LSR.W	#2,D3
	BFINS	D3,(A6){D1:2}
	IFNC	"\1","0"
	BFINS	D3,\1(A6){D1:2}
	ENDC
	SUB.L	D7,A6
	LSR.W	#2,D3
	BFINS	D3,(A6){D1:2}		; the first plane
	IFNC	"\1","0"
	BFINS	D3,\1(A6){D1:2}
	ENDC
	SUB.L	D7,A6
	LSR.W	#2,D3
	BFINS	D3,(A6){D1:2}		; the mask plane (dot not 0)
	IFNC	"\1","0"
	BFINS	D3,\1(A6){D1:2}
	ENDC
	ADD.L	D5,D5
	ADD.L	D5,CPUCopyBuf		; two dots on
	SUBQ.W	#2,CONTA2CX(A3)
	BNE.S	\@Row
	ADD.L	D6,CPUCopyBuf
	SUBQ.W	#1,CONTA2C(A3)
	BEQ.S	\@Fin
	MOVE.W	CONTA3CX(A3),CONTA2CX(A3)
\@Row:
	IFC	"\1","0"		; (wide layouts: marked at the start)
	ADDQ.L	#2,D1
	LSR.L	#8,D1
	TST.W	$1E(A4)
	BEQ.S	\@NoRot
	LSR.L	#1,D1
\@NoRot:
	ST	(TABSPR.L,D1.W)
	ENDC
	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc
	SWAP	D2
	RTS
\@Fin:
	BCLR	#0,DVDPS2(A3)		; Ejecucion SI terminada.
	IFD	TRVLMMC
	CMP.W	#TRVLMMC,CONTA3CX(A3)
	BNE.S	\@nt
	ST	TrvLmmcDone
\@nt:
	ENDC
	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc
	SWAP	D2
	RTS
	ENDM

	CNOP	0,8
HMMCImp:	HMMCI4	0,LMMCImp
HMMCImpW:	HMMCI4	32,LMMCImpW
HMMCImpP:	HMMCI4	64,LMMCImpP




;	CNOP	0,8
;HMMC:
;	MOVE.W	$1C(A4),CHAPUZ
;	MOVE.B	DVDPCL(A3),D5
;	MOVE.W	$20(A4),D0
;	ROL.B	D0,D5
;	MOVE.B	D5,DVDPCL(A3)
;LMMC:
;	BSET	#0,DVDPS2(A3)		; Ejecuci�n no terminada.
;
;	TST.W	CONTA2C(A3)
;	BNE.S	LMMCCON2
;
;	CLR.W	DVDPSX2(A3)
;	MOVE.W	DVDPNX2(A3),CONTA2CX(A3)
;	BNE.S	LMMCDESBX
;	MOVE.W	$0C(A4),CONTA2CX(A3)
;LMMCDESBX:
;	MOVE.W	DVDPNY2(A3),CONTA2C(A3)
;	BNE.S	LMMCCON2
;	MOVE.W	$0E(A4),CONTA2C(A3)
;
;LMMCCON2:
;	MOVE.W	#1,DVDPNX2(A3)
;	MOVE.W	#1,DVDPNY2(A3)
;	BSR	CALCULAR
;
;	BTST	#2,DVDPARG(A3)
;	BEQ.S	LMMCDESX
;	SUBQ.W	#1,DVDPDX2(A3)
;	BRA.S	LMMCDESXB
;	CNOP	0,8
;LMMCDESX:
;	ADDQ.W	#1,DVDPDX2(A3)
;LMMCDESXB:
;	SUBQ.W	#1,CONTA2CX(A3)
;	BNE.S	LMMCCON0
;
;	SUBQ.W	#1,CONTA2C(A3)
;	BNE.S	LMMCCON1
;	BCLR	#0,DVDPS2(A3)		; Ejecuci�n terminada.
;LMMCCON1:
;
;	BTST	#3,DVDPARG(A3)
;	BEQ.S	LMMCDESY
;	SUBQ.W	#1,DVDPDY2(A3)
;	BRA.S	LMMCDESYB
;	CNOP	0,8
;LMMCDESY:
;	ADDQ.W	#1,DVDPDY2(A3)
;LMMCDESYB:
;
;	MOVE.W	DVDPDX(A3),DVDPDX2(A3)
;	MOVE.W	DVDPNX(A3),CONTA2CX(A3)
;	BNE.S	LMMCCON0
;	MOVE.W	$0C(A4),CONTA2CX(A3)
;LMMCCON0:
;
;	OR.W	#$03CA,D0
;	AND.W	#$0FFF,D1
;	AND.W	#$000F,D2
;	JMP	([OPERACIONES.W,PC,D2.W*4])
;
;	CNOP	0,8
;CHAPUZ:	DC.W	0,0

; ------------------------------------------------

	CNOP	0,8
HMMM:
	AND.W	#$FFFE,DVDPNX2(A3)		; Mascara de X dots.
	AND.W	#$FFFE,DVDPSX2(A3)		; Mascara de X dots.
	AND.W	#$FFFE,DVDPDX2(A3)		; Mascara de X dots.
	BTST	#2,DVDPARG(A3)
	BEQ.S	NoHMMMMaskX
	OR.W	#$0001,DVDPSX2(A3)		; Mascara de X dots.
	OR.W	#$0001,DVDPDX2(A3)		; Mascara de X dots.
NoHMMMMaskX:

LMMM:
	MOVE.L	(A7)+,RetOut(A3)
	BSR	CALCULAR
	MOVE.L	RetOut(A3),-(A7)

	OR.W	#$0FCA,D0

	AND.W	#$000F,D2
	JMP	([OPERACIONES.W,PC,D2.W*4])

; ------------------------------------------------

	CNOP	0,8
V2EMAL:
	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc
	SWAP	D2
	RTS

; ------------------------------------------------

	CNOP	0,8
OPERACIONES:
	DC.L	IMP	; 0
	DC.L	AND	; 1
	DC.L	OR	; 2
	DC.L	XOR	; 3
	DC.L	NOT	; 4
	DC.L	V2EMAL	; 5
	DC.L	V2EMAL	; 6
	DC.L	V2EMAL	; 7
	DC.L	TIMP	; 8
	DC.L	TAND	; 9
	DC.L	TOR	; A
	DC.L	TXOR	; B
	DC.L	TNOT	; C
	DC.L	V2EMAL	; D
	DC.L	V2EMAL	; E
	DC.L	V2EMAL	; F


; ------------------------------------------------

	CNOP	0,8
CALCULAR:
	BTST	#2,DVDPARG(A3)
	BEQ.S	NODESBORX

	MOVE.W	DVDPNX2(A3),D0
	BNE.S	V2ENOES0DESX
	MOVE.W	$0C(A4),D0
V2ENOES0DESX:
	SUBQ.W	#1,D0
	SUB.W	D0,DVDPSX2(A3)
	SUB.W	D0,DVDPDX2(A3)
	BCC.S	NODESBORX
	MOVE.W	DVDPDX2(A3),D1
	CLR.W	DVDPDX2(A3)
	NEG.W	D1
	SUB.W	D1,D0
	MOVE.W	D0,DVDPNX2(A3)
NODESBORX:

	MOVE.W	$0C(A4),D1
	SUB.W	DVDPDX2(A3),D1
	MOVE.W	DVDPNX2(A3),D0
	BNE.S	V2ENOES0DESX2
	MOVE.W	$0C(A4),D0
V2ENOES0DESX2:
	SUB.W	D0,D1
	BCC.S	NODESBORX2
	NEG.W	D1
	SUB.W	D1,D0
	MOVE.W	D0,DVDPNX2(A3)
NODESBORX2:

	MOVE.L	$12(A4),A0		; Source X,Y
	MOVE.L	A0,A1			; Destino X,Y
	MOVEQ	#0,D0
	MOVE.W	DVDPSY2(A3),D0
	TST.W	$3C(A4)			; (4.0) Wide layouts: the line's
	BEQ.S	CalcSyN			; offset (PLROWOFF: no stack here).
	PLROWOFF	D0
	BRA.S	CalcSyW
CalcSyN:
	MOVE.W	$08(A4),D3		; Y * Size lado.
	LSL.W	D3,D0
CalcSyW:
	ADD.L	D0,A0
	MOVEQ	#0,D0
	MOVE.W	DVDPSX2(A3),D0
	DIVU	#16,D0
	ADD.W	D0,A0
	ADD.W	D0,A0
	SWAP	D0

	MOVEQ	#0,D1
	MOVE.W	DVDPDY2(A3),D1
	TST.W	$3C(A4)
	BEQ.S	CalcDyN
	PLROWOFF	D1
	BRA.S	CalcDyW
CalcDyN:
	MOVE.W	$08(A4),D3	; Y * Size lado.
	LSL.W	D3,D1
CalcDyW:
	ADD.L	D1,A1
	MOVEQ	#0,D1
	MOVE.W	DVDPDX2(A3),D1
	DIVU	#16,D1
	ADD.W	D1,A1
	ADD.W	D1,A1
	SWAP	D1

	MOVE.W	$0A(A4),D3		; Size de X
	LSR.W	#1,D3
	MOVE.W	DVDPNX2(A3),D4
	BNE.S	V2ENOES0X
	MOVE.W	$0C(A4),D4
V2ENOES0X:

	CMP.W	D1,D0
	BGT	MODODES

	MOVE.W	D4,D6			; Calcula Mascara.
	ADD.W	DVDPDX2(A3),D6
	SUBQ.W	#1,D6
	NOT.W	D6
	AND.W	#$000F,D6
	MOVEQ	#-1,D5
	LSR.L	D1,D5
	LSL.W	D6,D5


	ADD.W	D1,D4
	MOVE.W	D4,D6
	LSR.W	#4,D4
	AND.W	#$000F,D6
	BEQ.S	V2ESCEPX
	ADDQ.W	#1,D4
V2ESCEPX:
	SUB.W	D4,D3			; Modulo.
	LSL.W	#1,D3

	MOVE.W	D4,D6
	LSL.W	#1,D6

	ROR.L	#6,D4
	MOVE.W	DVDPNY2(A3),D4		; Size de Y
	BNE.S	V2ENOES0Y
	MOVE.W	$0E(A4),D4
V2ENOES0Y:
; -----------------------------
	MOVE.W	D4,D7		; Prepara tabla para SPR.
	SWAP	D7
	MOVE.W	DVDPDY2(A3),D7
	TST.W	$1E(A4)
	BEQ.S	TABSPRCON
	LSR.W	#1,D7
	BCC.S	TABSPRCONQ1
	SWAP	D7
	ADDQ.W	#2,D7
	LSR.W	#1,D7
	SWAP	D7
	BRA.S	TABSPRCON
TABSPRCONQ1:
	SWAP	D7
	ADDQ.W	#1,D7
	LSR.W	#1,D7
	SWAP	D7
TABSPRCON:
	LEA	(TABSPR.L,D7.W),A5
	SWAP	D7
	BTST	#3,DVDPARG(A3)
	BEQ.S	TABSPRCON0
	SUB.W	D7,A5
	ADDQ	#1,A5
TABSPRCON0:
	SUBQ.W	#1,D7
	BPL.S	TABSPRBUC
	MOVEQ	#0,D7
TABSPRBUC:
	ST	(A5)+
	DBF	D7,TABSPRBUC
; -----------------------------
	SUB.W	D0,D1

	BTST	#3,DVDPARG(A3)
	BEQ.S	NODESBORY

	MOVE.W	D6,D3
	ADD.W	$0A(A4),D3		; ** Size 1 linea.
	NEG.W	D3
	TST.W	$3C(A4)			; (4.0) Wide layouts, DIY up: start at
	BEQ.S	NODESBORY		; the row's copy (the half-rows walk
	ADDA.W	$0A(A4),A0		; down in memory).
	ADDA.W	$0A(A4),A1

NODESBORY:
	TST.W	$3C(A4)			; (4.0) Wide layouts: twice the rows
	BEQ.S	CalcHN			; (the row and its copy).
	ADD.W	D4,D4
CalcHN:
	ROL.L	#6,D4

	ROR.W	#4,D1
	AND.W	#$F000,D1
	CLR.W	D0
	RTS

	CNOP	0,8
MODODES:
	MOVE.W	D4,D6			; Calcula Mascara.
	ADD.W	DVDPSX2(A3),D6
	SUBQ.W	#1,D6
	NOT.W	D6
	AND.W	#$000F,D6
	MOVEQ	#-1,D5
	LSR.L	D0,D5
	LSL.W	D6,D5


	ADD.W	D0,D4
	MOVE.W	D4,D6
	LSR.W	#4,D4
	AND.W	#$000F,D6
	BEQ.S	V2ESCEPXD
	ADDQ.W	#1,D4
V2ESCEPXD:
	SUB.W	D4,D3			; Modulo.
	LSL.W	#1,D3

	MOVE.W	D4,D6
	LSL.W	#1,D6

	ROR.L	#6,D4
	MOVE.W	DVDPNY2(A3),D4		; Size de Y
	BNE.S	V2ENOES0YD
	MOVE.W	$0E(A4),D4
V2ENOES0YD:
; -----------------------------
	MOVE.W	D4,D7		; Prepara tabla para SPR.
	SWAP	D7
	MOVE.W	DVDPDY2(A3),D7
	TST.W	$1E(A4)
	BEQ.S	TABSPRCOND
	LSR.W	#1,D7
	BCC.S	TABSPRCONQ2
	SWAP	D7
	ADDQ.W	#2,D7
	LSR.W	#1,D7
	SWAP	D7
	BRA.S	TABSPRCOND
TABSPRCONQ2:
	SWAP	D7
	ADDQ.W	#1,D7
	LSR.W	#1,D7
	SWAP	D7
TABSPRCOND:
	LEA	(TABSPR.L,D7.W),A5
	SWAP	D7
	BTST	#3,DVDPARG(A3)
	BEQ.S	TABSPRCON0D
	SUB.W	D7,A5
	ADDQ	#1,A5
TABSPRCON0D:
	SUBQ.W	#1,D7
	BPL.S	TABSPRBUCD
	MOVEQ	#0,D7
TABSPRBUCD:
	ST	(A5)+
	DBF	D7,TABSPRBUCD
; -----------------------------
	SUB.W	D0,D1
	NEG.W	D1

	LEA	-2(A0,D6.W),A0
	LEA	-2(A1,D6.W),A1

	BTST	#3,DVDPARG(A3)
	BNE.S	MdDesUp

	MOVE.W	D6,D3
	ADD.W	$0A(A4),D3		; ** Size 1 linea.
	NEG.W	D3
	BRA.S	NODESBORYD
MdDesUp:
	TST.W	$3C(A4)			; (4.0) Wide layouts, DIY up: start at
	BEQ.S	NODESBORYD		; the row's copy.
	ADDA.W	$0A(A4),A0
	ADDA.W	$0A(A4),A1

NODESBORYD:
	TST.W	$3C(A4)			; (4.0) Twice the rows.
	BEQ.S	MdDesHN
	ADD.W	D4,D4
MdDesHN:
	ROL.L	#6,D4

	SWAP	D5

	ROR.W	#4,D1
	AND.W	#$F000,D1
	MOVE.W	D1,D0
	BSET	#1,D1
	RTS


; ------------------------------------------------

	CNOP	0,8
TIMP:
	MOVE.B	#$CA,D0
	BRA.S	TIMPES
	CNOP	0,8
TAND:
	MOVE.B	#$8A,D0	; (4.3) A ? B AND C : C (was $80: cleared outside the mask)
	BRA.S	TIMPES
	CNOP	0,8
TOR:
	MOVE.B	#$EA,D0
	BRA.S	TIMPES
	CNOP	0,8
TXOR:
	MOVE.B	#$6A,D0	; (4.3) C XOR (A AND B) (was $5A: ignored the colour)
	BRA.S	TIMPES
	CNOP	0,8
TNOT:
	MOVE.B	#$3A,D0	; (4.3) A ? NOT B : C (was $CA, the same as IMP)
	BRA.S	TIMPES

	CNOP	0,8
TIMPES:
	BTST	#$E,(A2)
	BNE.S	TIMPES

	MOVE.W	D3,$64-2(A2)	; A	Mascara.
	MOVE.W	D3,$66-2(A2)	; D	Destino!
	MOVE.W	D3,$60-2(A2)	; C	(mask OR passes)

	MOVE.B	DVDPCL(A3),D6
	AND.B	$22(A4),D6
	SNE	D6
	EXT.W	D6

; Transparent logical ops (TIMP, TAND...): the destination pixel is kept
; where the SOURCE pixel is colour 0, as on the V9938 and in openMSX. The
; mask M is the OR of the source's mask plane and all its colour planes
; (A0 points at the mask plane, planes follow), pre-shifted to the
; destination when COPIA does not shift its A channel (ascending), into
; TMASK (A0 - plane size); COPIA then blits (M&B)|(!M&C) per plane.
; v3.1 used source plane 0 alone as M (unshifted copies or descending:
; plane 0 itself), so even colours were transparent: Lilly's Saga text.
	MOVE.L	#-1,$44-2(A2)	; No first/last word masks here.
	MOVE.W	D1,D7
	AND.W	#$0002,D7		; BLTCON1: only DESC.
	MOVE.W	D7,$42-2(A2)
	MOVE.W	D1,D7
	AND.W	#$F000,D7		; ASH = BSH, unless COPIA shifts
	MOVE.W	D0,D2			; A itself (descending copies:
	AND.W	#$F000,D2		; MODODES sets D0 = BSH).
	BEQ.S	TIMPSH
	MOVEQ	#0,D7
TIMPSH:
	MOVE.W	D7,D2
	OR.W	#$09F0,D7		; A,D:   D = A
	OR.W	#$0BFA,D2		; A,C,D: D = A | C
	MOVE.L	A0,A6
	MOVE.L	A0,A5
	SUB.L	$16(A4),A5		; M: same offset in the mask plane.
	MOVE.W	D7,$40-2(A2)
	MOVE.L	A6,$50-2(A2)	; A = source plane 0
	MOVE.L	A5,$54-2(A2)	; D = M
	BLTSZ	D4		; Size
	MOVE.W	$10(A4),D7
	SUBQ.W	#1,D7			; Then OR in every colour plane.
TIMPOR:
	ADD.L	$16(A4),A6
	BTST	#$E,(A2)		; (4.0) a dummy read: BBUSY may show a
				; cycle after BLTSIZE (fast CPUs)
	BTST	#$E,(A2)		; (5.6) and a second: one was not
				; enough on the PiStorm (SymbOS desktop
				; fill lost a plane, RTG)
	BLTCHK	D4
TIMPB:
	BTST	#$E,(A2)
	BNE.S	TIMPB
	MOVE.W	D2,$40-2(A2)
	MOVE.L	A6,$50-2(A2)	; A = next source plane
	MOVE.L	A5,$48-2(A2)	; C = M
	MOVE.L	A5,$54-2(A2)	; D = M
	BLTSZ	D4		; Size
	DBF	D7,TIMPOR
TIMPB2:
	BTST	#$E,(A2)
	BNE.S	TIMPB2

	BRA	COPIA

; ------------------------------------------------

	CNOP	0,8
IMP:
	MOVE.B	#$CA,D0
	BRA.S	IMPES
	CNOP	0,8
AND:
	MOVE.B	#$8A,D0	; (4.3) A ? B AND C : C (was $80: cleared outside the mask)
	BRA.S	IMPES
	CNOP	0,8
OR:
	MOVE.B	#$EA,D0
	BRA.S	IMPES
	CNOP	0,8
XOR:
	MOVE.B	#$6A,D0	; (4.3) C XOR (A AND B) (was $5A: ignored the colour)
	BRA.S	IMPES
	CNOP	0,8
NOT:
	MOVE.B	#$3A,D0	; (4.3) A ? NOT B : C (was $CA, the same as IMP)
	BRA.S	IMPES

	CNOP	0,8
IMPES:
	BTST	#$E,(A2)
	BNE.S	IMPES

	NEG.W	D6
	MOVE.W	D6,$64-2(A2)	; A	Mascara.
	MOVE.L	#MASKFF,A5
	MOVE.W	D3,$66-2(A2)	; D	Destino!
	MOVEQ	#-1,D6

COPIA:
	MOVE.W	D0,$40-2(A2)
	MOVE.W	D1,$42-2(A2)

	MOVE.L	D5,$44-2(A2)	; A (Mascara)

	MOVE.W	D3,$62-2(A2)	; B	Origen.
	MOVE.W	D3,$60-2(A2)	; C	Destino.

	MOVE.B	DVDPCL(A3),D5
	AND.B	$22(A4),D5
	SNE	D7
	EXT.W	D7
	MOVE.W	$10(A4),D0
	MOVE.W	D6,$74-2(A2)	; A DAT
V2EBUCLE:
	MOVE.W	D7,$72-2(A2)	; B DAT

	MOVE.L	A5,$50-2(A2)	; A
	MOVE.L	A0,$4C-2(A2)	; B
	MOVE.L	A1,$48-2(A2)	; C
	MOVE.L	A1,$54-2(A2)	; D
	BLTSZ	D4		; Size

	LSR.B	#1,D5
	ROXR.B	D7
	ASR.B	#7,D7
	EXT.W	D7

	ADD.L	$16(A4),A0		; Suma Size de 1 plano
	ADD.L	$16(A4),A1		; Suma Size de 1 plano
	BTST	#$E,(A2)		; (4.0) a dummy read: BBUSY may show a
				; cycle after BLTSIZE (fast CPUs)
	BTST	#$E,(A2)		; (5.6) and a second: one was not
				; enough on the PiStorm (SymbOS desktop
				; fill lost a plane, RTG)
	BLTCHK	D4
ESPBLTMQB:BTST	#$E,(A2)
	BNE.S	ESPBLTMQB

	DBF	D0,V2EBUCLE

;	TST.W	CHAPUZ(PC)
;	BEQ.S	NOCHAPUZ
;	SUBQ.W	#1,CHAPUZ
;	BEQ.S	NOCHAPUZ
;	MOVE.B	DVDPCL(A3),D5
;	MOVE.W	$20(A4),D0
;	ROL.B	D0,D5
;	MOVE.B	D5,DVDPCL(A3)
;	BRA	LMMCCON2
;NOCHAPUZ:

	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc

	SWAP	D2
	RTS
; <=---------------------------------------------------------=>


; (4.4) V8Fast: V8L0/V8L10 (IMP rightwards, from VRAM or the colour) for a
; rectangle that doesn't wrap past the end of VRAM. Each row is two runs,
; one per bank (VMAP), and a row down is 128 bytes on in both banks, so the
; runs' addresses and the TAB98 marks are stepped instead of worked out per
; row (Uridium 2's 176-row copies and column fills every frame). The marks
; are V8RMK's: TAB98 over the row's logical bytes, VBlk5 at both ends.
; D0 = NX-1, D1 = rows-1, D5/D7 = the destination/source row (logical),
; A1 = +-256, D3 = the colour. A0/A2 source runs, A6/A4 destination runs,
; A5 TAB98, D7 the runs' step (+-128).
V8Fast:	TST.B	V8FCol
	BNE.S	V8FnS
	MOVE.L	D7,D6
	VMAP	D6
	LEA	(DIRVRAM.L,D6.L),A0
	MOVE.L	D7,D6
	ADDQ.L	#1,D6
	VMAP	D6
	LEA	(DIRVRAM.L,D6.L),A2
V8FnS:	MOVE.L	D5,D6
	VMAP	D6
	LEA	(DIRVRAM.L,D6.L),A6
	MOVE.L	D5,D6
	ADDQ.L	#1,D6
	VMAP	D6
	LEA	(DIRVRAM.L,D6.L),A4
	MOVE.L	A1,V8FStp
	MOVE.L	A1,D7
	ASR.L	#3,D7
	MOVE.L	D7,V8FtS		; TAB98: +-32 a row,
	MOVE.L	A1,D7
	ASR.L	#1,D7			; the runs: +-128.
	MOVE.W	D0,D2			; Even offsets: (NX + 1) / 2 bytes,
	ADDQ.W	#2,D2
	LSR.W	#1,D2
	MOVE.W	D2,D4			; copied as longs (the 68020 takes
	LSR.W	#2,D4			; them unaligned), then bytes.
	SUBQ.W	#1,D4
	MOVE.W	D4,V8FL1
	AND.W	#3,D2
	SUBQ.W	#1,D2
	MOVE.W	D2,V8FB1
	MOVE.W	D0,D2			; Odd offsets: NX / 2.
	ADDQ.W	#1,D2
	LSR.W	#1,D2
	MOVE.W	D2,D4
	LSR.W	#2,D4
	SUBQ.W	#1,D4
	MOVE.W	D4,V8FL2
	AND.W	#3,D2
	SUBQ.W	#1,D2
	MOVE.W	D2,V8FB2
	AND.L	#$FF,D3			; The colour in all four bytes.
	MOVE.L	D3,D2
	LSL.L	#8,D2
	OR.L	D2,D3
	MOVE.L	D3,D2
	SWAP	D2
	OR.L	D2,D3
	MOVE.L	D5,D2			; Does a row run into the next one
	AND.L	#$FF,D2			; (NX past the edge)? Then its end
	ADD.L	D0,D2			; gets its own marks.
	CMP.L	#$FF,D2
	SHI	V8F2M
	MOVE.L	D5,D6
	LSR.L	#3,D6
	LEA	(TAB98.L,D6.L),A5
	MOVE.L	D5,D2
	ADD.L	D0,D2
	LSR.L	#3,D2
	SUB.L	D6,D2
	MOVE.W	D2,V8Ftg
V8FRow:	MOVEQ	#0,D6
	TST.B	V8FCol
	BNE.S	V8FC1
	MOVE.W	V8FL1,D4		; Run 1 (from VRAM),
	BMI.S	V8FM1b
V8FM1:	MOVE.L	(A0,D6.W),(A6,D6.W)
	ADDQ.W	#4,D6
	DBF	D4,V8FM1
V8FM1b:	MOVE.W	V8FB1,D4
	BMI.S	V8FM2a
V8FM1c:	MOVE.B	(A0,D6.W),(A6,D6.W)
	ADDQ.W	#1,D6
	DBF	D4,V8FM1c
V8FM2a:	MOVEQ	#0,D6			; run 2.
	MOVE.W	V8FL2,D4
	BMI.S	V8FM2b
V8FM2:	MOVE.L	(A2,D6.W),(A4,D6.W)
	ADDQ.W	#4,D6
	DBF	D4,V8FM2
V8FM2b:	MOVE.W	V8FB2,D4
	BMI.S	V8FMk
V8FM2c:	MOVE.B	(A2,D6.W),(A4,D6.W)
	ADDQ.W	#1,D6
	DBF	D4,V8FM2c
	BRA.S	V8FMk
V8FC1:	MOVE.W	V8FL1,D4		; Run 1 (the colour),
	BMI.S	V8FC1b
V8FC1a:	MOVE.L	D3,(A6,D6.W)
	ADDQ.W	#4,D6
	DBF	D4,V8FC1a
V8FC1b:	MOVE.W	V8FB1,D4
	BMI.S	V8FC2a
V8FC1c:	MOVE.B	D3,(A6,D6.W)
	ADDQ.W	#1,D6
	DBF	D4,V8FC1c
V8FC2a:	MOVEQ	#0,D6			; run 2.
	MOVE.W	V8FL2,D4
	BMI.S	V8FC2b
V8FC2:	MOVE.L	D3,(A4,D6.W)
	ADDQ.W	#4,D6
	DBF	D4,V8FC2
V8FC2b:	MOVE.W	V8FB2,D4
	BMI.S	V8FMk
V8FC2c:	MOVE.B	D3,(A4,D6.W)
	ADDQ.W	#1,D6
	DBF	D4,V8FC2c
V8FMk:	MOVE.L	A5,A1
	MOVE.W	V8Ftg,D4
V8FT:	ST	(A1)+
	DBF	D4,V8FT
	ADDA.L	V8FtS,A5
	MOVE.L	D5,D6
	LSR.L	#8,D6
	LSR.L	#2,D6
	ST	(SprStale.L,D6.L)
	LSR.L	#1,D6
	ST	(VBlk5.L,D6.L)
	ST	(VBlk5+64,D6.L)
	TST.B	V8F2M			; (Its end: in the same row, so the same
	BEQ.S	V8FNx			; blocks, unless NX runs past the edge.)
	MOVE.L	D5,D6
	ADD.L	D0,D6
	LSR.L	#8,D6
	LSR.L	#2,D6
	ST	(SprStale.L,D6.L)
	LSR.L	#1,D6
	ST	(VBlk5.L,D6.L)
	ST	(VBlk5+64,D6.L)
V8FNx:	ADD.L	V8FStp,D5
	ADDA.L	D7,A0
	ADDA.L	D7,A2
	ADDA.L	D7,A4
	ADDA.L	D7,A6
	DBF	D1,V8FRow
	JMP	V8Done
V8FStp:	DC.L	0
V8FtS:	DC.L	0
V8FL1:	DC.W	0
V8FB1:	DC.W	0
V8FL2:	DC.W	0
V8FB2:	DC.W	0
V8Ftg:	DC.W	0
V8FCol:	DC.B	0
V8F2M:	DC.B	0
	EVEN

; (4.4) PSET, YMMM, LINE, HMMC and LMMC in SCREEN 8 draw in VRAM too,
; through VMAP (before 4.4 they drew in the planes only, which the next
; conversion from VRAM undid). The dirty flags as V8RMK, per row or dot.
; The registers are left as they were (DY, NY: as the plane commands).
	CNOP	0,8
YMMM8:	BCLR	#0,DVDPS2(A3)
	MOVE.W	DVDPSY(A3),D7		; Source: (DX, SY), IMP.
	MULU	#256,D7
	ADD.W	DVDPDX(A3),D7
	MOVEQ	#0,D6
	MOVEQ	#0,D3
	JMP	V8Go
PSET8:	BCLR	#0,DVDPS2(A3)
	MOVEQ	#4,D6			; The colour, with the op.
	MOVE.B	DVDPREG(A3),D3
	AND.W	#$000F,D3
	JMP	V8Go

; LINE as openMSX's: NX the long side, NY the short one, NX+1 dots, ends
; early if X leaves the line. D0 NX, D1 NY, D2 dots done, D4 the error
; (ASX), D5 X, D6 Y, D7 the colour; A0/A1 the X/Y steps.
	CNOP	0,8
LINE8:	BCLR	#0,DVDPS2(A3)
	MOVE.B	DVDPCL(A3),D7		; The colour,
	MOVE.B	DVDPREG(A3),D3
	AND.W	#$000F,D3		; the op.
	BCLR	#3,D3			; T: colour 0 draws nothing.
	BEQ.S	L8NT
	TST.B	D7
	BEQ	L8End
L8NT:	CMP.W	#5,D3
	BCS.S	L8Op
	MOVEQ	#0,D3
L8Op:	CMP.W	#4,D3			; NOT: write the inverse.
	BNE.S	L8Op2
	NOT.B	D7
	MOVEQ	#0,D3
L8Op2:	BTST	#0,DVDPARG(A3)		; MAJ: Y the long side.
	BEQ.S	L8Mj
	ADDQ.W	#4,D3
L8Mj:	MOVE.L	(L8Loops.L,D3.W*4),A2
	MOVE.W	DVDPNX(A3),D0
	AND.W	#$03FF,D0
	MOVE.W	DVDPNY(A3),D1
	AND.W	#$03FF,D1
	MOVE.W	D0,D4			; ASX = (NX - 1) / 2.
	SUBQ.W	#1,D4
	LSR.W	#1,D4
	MOVE.W	DVDPDX(A3),D5
	MOVE.W	DVDPDY(A3),D6
	MOVE.W	#1,A0
	BTST	#2,DVDPARG(A3)
	BEQ.S	L8TX
	MOVE.W	#-1,A0
L8TX:	MOVE.W	#1,A1
	BTST	#3,DVDPARG(A3)
	BEQ.S	L8TY
	MOVE.W	#-1,A1
L8TY:	MOVEQ	#0,D2
	JMP	(A2)

; One dot at (D5, D6) with the op \1 (0 IMP, 1 AND, 2 OR, 3 XOR); \2 = 1:
; Y the long side. Uses D3, A5.
L8LP:	MACRO
\@l:	MOVEQ	#0,D3
	MOVE.W	D6,D3
	AND.W	#$01FF,D3
	LSL.L	#8,D3
	MOVE.B	D5,D3
	MOVE.L	D3,A5
	LSR.L	#3,D3
	ST	(TAB98.L,D3.L)
	LSR.L	#7,D3
	ST	(SprStale.L,D3.L)
	LSR.L	#1,D3
	ST	(VBlk5.L,D3.L)
	ST	(VBlk5+64,D3.L)
	MOVE.L	A5,D3
	VMAP	D3
	IFEQ	\1
	MOVE.B	D7,(DIRVRAM.L,D3.L)
	ENDC
	IFEQ	\1-1
	AND.B	D7,(DIRVRAM.L,D3.L)
	ENDC
	IFEQ	\1-2
	OR.B	D7,(DIRVRAM.L,D3.L)
	ENDC
	IFEQ	\1-3
	EOR.B	D7,(DIRVRAM.L,D3.L)
	ENDC
	IFEQ	\2
	ADD.W	A0,D5			; The long side's step each dot,
	ELSE
	ADD.W	A1,D6
	ENDC
	CMP.W	D1,D4			; the short side's when ASX < NY.
	BCC.S	\@n
	ADD.W	D0,D4
	IFEQ	\2
	ADD.W	A1,D6
	ELSE
	ADD.W	A0,D5
	ENDC
\@n:	SUB.W	D1,D4
	AND.W	#$03FF,D4
	CMP.W	D0,D2			; NX+1 dots, or X past the edge.
	BEQ.S	\@x
	ADDQ.W	#1,D2
	BTST	#8,D5
	BEQ	\@l
\@x:	BRA	L8End
	ENDM

	CNOP	0,4
L8Loops:DC.L	L8L0,L8L1,L8L2,L8L3,L8L4,L8L5,L8L6,L8L7
L8L0:	L8LP	0,0
L8L1:	L8LP	1,0
L8L2:	L8LP	2,0
L8L3:	L8LP	3,0
L8L4:	L8LP	0,1
L8L5:	L8LP	1,1
L8L6:	L8LP	2,1
L8L7:	L8LP	3,1
L8End:	JMP	V8Done

; HMMC/LMMC: the first byte (R#44) now, the others as the CPU writes R#44
; (VDP2C: C8In while V8CAct). NX clipped at the edge as openMSX does
; (0: 256), NY 0 = 1024; ends after NY rows or at row -1 (DIY).
	CNOP	0,8
CPU8:	MOVE.B	DVDPREG(A3),D3		; LMMC: the op; HMMC: IMP.
	AND.W	#$000F,D3
	CMP.B	#$0F,D2
	BNE.S	C8Op
	MOVEQ	#0,D3
C8Op:	MOVE.W	D3,V8COp
	MOVE.W	DVDPDX(A3),D0
	AND.W	#$00FF,D0
	MOVE.W	D0,V8CDX
	MOVE.W	D0,V8CX
	MOVE.W	DVDPDY(A3),D1
	AND.W	#$03FF,D1
	MOVE.W	D1,V8CY
	MOVE.W	DVDPNX(A3),D1
	AND.W	#$01FF,D1
	BNE.S	C8NX
	MOVE.W	#$100,D1
C8NX:	BTST	#2,DVDPARG(A3)		; At most to the edge.
	BEQ.S	C8NR
	ADDQ.W	#1,D0			; DIX: DX+1 dots.
	BRA.S	C8NC
C8NR:	NEG.W	D0
	ADD.W	#$100,D0		; 256-DX dots.
C8NC:	CMP.W	D0,D1
	BLS.S	C8NOk
	MOVE.W	D0,D1
C8NOk:	MOVE.W	D1,V8CNX
	MOVE.W	D1,V8CN
	MOVE.W	DVDPNY(A3),D1
	AND.W	#$03FF,D1
	BNE.S	C8NY
	MOVE.W	#$400,D1
C8NY:	MOVE.W	D1,V8CNY
	BSET	#7,DVDPS2(A3)		; (5.3) TR 1: ready for a byte.
	BSET	#0,DVDPS2(A3)		; Busy until the last byte.
	ST	V8CAct
	MOVE.B	DVDPCL(A3),D7
	BRA.S	C8Byte
C8In:	MOVE.B	DVDPCL(A3),D7		; (VDP2C) The next byte.
C8Byte:	MOVE.W	V8COp,D3
	BCLR	#3,D3			; T: colour 0 leaves the dot.
	BEQ.S	C8NT
	TST.B	D7
	BEQ.S	C8Next
C8NT:	MOVEQ	#0,D5
	MOVE.W	V8CY,D5
	AND.W	#$01FF,D5
	LSL.L	#8,D5
	MOVE.B	V8CX+1,D5
	MOVE.L	D5,D6			; Dirty: TAB98, SprStale, VBlk5 (both
	LSR.L	#3,D6			; banks).
	ST	(TAB98.L,D6.L)
	LSR.L	#7,D6
	ST	(SprStale.L,D6.L)
	LSR.L	#1,D6
	ST	(VBlk5.L,D6.L)
	ST	(VBlk5+64,D6.L)
	VMAP	D5
	LEA	(DIRVRAM.L,D5.L),A0
	CMP.W	#1,D3
	BEQ.S	C8And
	CMP.W	#2,D3
	BEQ.S	C8Or
	CMP.W	#3,D3
	BEQ.S	C8Eor
	CMP.W	#4,D3
	BNE.S	C8Imp
	NOT.B	D7
C8Imp:	MOVE.B	D7,(A0)
	BRA.S	C8Next
C8And:	AND.B	D7,(A0)
	BRA.S	C8Next
C8Or:	OR.B	D7,(A0)
	BRA.S	C8Next
C8Eor:	EOR.B	D7,(A0)
C8Next:	MOVEQ	#1,D0
	BTST	#2,DVDPARG(A3)
	BEQ.S	C8TX
	MOVEQ	#-1,D0
C8TX:	ADD.W	D0,V8CX
	SUBQ.W	#1,V8CN
	BNE.S	C8Ret
	MOVE.W	V8CDX,V8CX		; The next row.
	MOVE.W	V8CNX,V8CN
	MOVEQ	#1,D0
	BTST	#3,DVDPARG(A3)
	BEQ.S	C8TY
	MOVEQ	#-1,D0
C8TY:	ADD.W	D0,V8CY
	SUBQ.W	#1,V8CNY
	BEQ.S	C8End
	TST.W	V8CY
	BPL.S	C8Ret
C8End:	BCLR	#0,DVDPS2(A3)
	SF	V8CAct
C8Ret:	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc
	SWAP	D2
	RTS
V8CAct:	DC.B	0		; HMMC/LMMC running in SCREEN 8 (CPU8).
	EVEN
V8COp:	DC.W	0		; Its op (HMMC: 0), X, start X, Y, dots
V8CX:	DC.W	0		; left in the row, dots a row, rows left.
V8CDX:	DC.W	0
V8CY:	DC.W	0
V8CN:	DC.W	0
V8CNX:	DC.W	0
V8CNY:	DC.W	0

; (4.4) HMMV's fill (IMPES and COPIA with HVPDat as each plane's B data).
	CNOP	0,8
HVPAT:	MOVE.B	#$CA,D0
HVPW:	BTST	#$E,(A2)
	BNE.S	HVPW
	NEG.W	D6
	MOVE.W	D6,$64-2(A2)	; A	Mascara.
	MOVE.L	#MASKFF,A5
	MOVE.W	D3,$66-2(A2)	; D	Destino!
	MOVEQ	#-1,D6
	MOVE.W	D0,$40-2(A2)
	MOVE.W	D1,$42-2(A2)
	MOVE.L	D5,$44-2(A2)	; A (Mascara)
	MOVE.W	D3,$62-2(A2)	; B	Origen.
	MOVE.W	D3,$60-2(A2)	; C	Destino.
	MOVE.W	$10(A4),D0
	MOVE.W	D6,$74-2(A2)	; A DAT
	LEA	HVPDat,A6
HVPLp:	MOVE.W	(A6)+,$72-2(A2)	; B DAT: this plane's dots.
	MOVE.L	A5,$50-2(A2)	; A
	MOVE.L	A0,$4C-2(A2)	; B
	MOVE.L	A1,$48-2(A2)	; C
	MOVE.L	A1,$54-2(A2)	; D
	BLTSZ	D4		; Size
	ADD.L	$16(A4),A0
	ADD.L	$16(A4),A1
	BTST	#$E,(A2)		; (a dummy read, as in COPIA)
	BTST	#$E,(A2)		; (5.6) and a second: one was not
				; enough on the PiStorm (SymbOS desktop
				; fill lost a plane, RTG)
	BLTCHK	D4
HVPB:	BTST	#$E,(A2)
	BNE.S	HVPB
	DBF	D0,HVPLp
	MOVEM.L	BUFER(A3),D0-D7/A0-A6
	FInsBuc
	SWAP	D2
	RTS
HVPDat:	DS.W	16

	CNOP	0,8
LINE:
	MOVE.W	DVDPDX2(A3),D0	; Pasa datos VDP-MSX a Blitter-Amiga.
	MOVE.W	DVDPDY2(A3),D1
	MOVE.W	DVDPNX(A3),D4		; (5.3) The long and short sides as
	AND.W	#$3FF,D4		; written (10 bits), not NX2/NY2 under the
	MOVE.W	DVDPNY(A3),D5		; mode's size mask (NX 256 was 0: one
	AND.W	#$3FF,D5		; dot). CARALARGA ends it at the side.
	MOVE.W	D0,D2
	MOVE.W	D1,D3
	BTST	#0,DVDPARG(A3)
	BEQ.S	CARALARGA
	EXG.L	D4,D5
CARALARGA:
; (5.3) The VDP ends a LINE when X leaves the screen (0 to the mode's width-1):
; the dots past the side are not drawn and it doesn't wrap to the other side.
; Here the end was masked, so a line running off the right edge wrapped and
; was drawn back across the row (F-1 Spirit 3D Special's road shapes, page 1,
; drawn at course load with lines to the right edge: the far road copied
; from them showed as a flat slab). Y wraps on the VDP and still does here.
; D4 = X delta, D5 = Y delta; the major axis keeps the VDP's minor-axis steps:
; after i dots, floor((i*minor - (major-1)/2 + major-1) / major) of them.
	MOVE.W	$04(A4),D6		; D6 = dots X can still move (DIX: to
	SUB.W	D0,D6			; the left side, else to the right).
	BTST	#2,DVDPARG(A3)
	BEQ.S	LnClR
	MOVE.W	D0,D6
LnClR:	CMP.W	D6,D4
	BLS.S	LnClX			; Within the screen: as it is.
	BTST	#0,DVDPARG(A3)
	BNE.S	LnClY
	MULU	D6,D5			; X major (major D4): ends after D6 dots;
	MOVEQ	#0,D7			; the minor delta there.
	MOVE.W	D4,D7
	ADD.L	D7,D5
	SUBQ.L	#1,D5
	SUBQ.W	#1,D7
	LSR.W	#1,D7
	SUB.L	D7,D5
	DIVU	D4,D5
	MOVE.W	D6,D4
	BRA.S	LnClX
LnClY:	MOVEQ	#0,D7			; Y major (major D5, minor D4 > D6):
	MOVE.W	D5,D7			; the last dot before X's step out,
	SUBQ.W	#1,D7			; floor((D6*major + (major-1)/2) /
	LSR.W	#1,D7			; minor), X there D6.
	MULU	D6,D5
	ADD.L	D7,D5
	DIVU	D4,D5
	MOVE.W	D6,D4
LnClX:
	BTST	#2,DVDPARG(A3)
	BEQ.S	MAJCON0
	NEG.W	D4
MAJCON0:ADD.W	D4,D2
	BTST	#3,DVDPARG(A3)
	BEQ.S	MINCON0
	NEG.W	D5
MINCON0:ADD.W	D5,D3

	AND.W	$04(A4),D0
	AND.W	$06(A4),D1
	AND.W	$04(A4),D2
	AND.W	$06(A4),D3

	MOVEQ	#$0F,D6			; (4.1.2) The logical op (R#46 low
	AND.B	DVDPREG(A3),D6		; nibble) as the blitter minterm: the
	BCLR	#3,D6			; line used to be drawn as IMP whatever
	BEQ.S	LineOpN			; the op (BASIC's LINE ...,B,XOR box
	MOVE.B	DVDPCL(A3),D7		; erase in Gradius III Legends' power
	AND.B	$22(A4),D7		; meter select). T-ops with colour 0
	BEQ	V2EMAL			; leave every dot: nothing to draw.
LineOpN:
	MOVE.B	LineMtTab(PC,D6.W),LineMint+1
	BRA.S	LineOpX
LineMtTab:			; A = the line's dot, B = the colour bit (BLTBDAT), C = the dot
	DC.B	$CA,$8A,$EA,$6A	; IMP: B. AND: B&C. OR: B|C. XOR: B^C.
	DC.B	$3A,$CA,$CA,$CA	; NOT: ~B. 5-7: undefined, as IMP.
LineOpX:
	MOVE.L	$12(A4),A0
	LEA	$DFF002,A6
	SF	LineTwin		; (4.0) Wide layouts: drawn twice, the
	MOVEM.L	D0-D3/A0,LineSv		; second time into the rows' copies.
LineGo:
	MOVE.W	$38(A4),D6

*************************************************************************
*                           RUTINA DE LINEAS                            *
*************************************************************************
;Needs:
; 	a0    	planept		d5 y d6 se modifican.
; 	a6    	$dff002
; 	d0/d1 	x,y start pos
; 	d2/d3 	x,y end   pos
; 	d6    	Width of plane
;	d7	0=Borra. 1=Escribe.
DL_MInterns = $Ca
DrawLine:	
;Registros para dibujado de lineas
	move.w	d6,d4
	cmp.w	d1,d3			;   drawing only from top to bottom is
	bge.s	y1ly2			;   necessary for:
	exg	d0,d2			;   a: up-down differences (same koords)
	exg	d1,d3			;   b: blitter invert bit (only at top of line)
y1ly2:	sub.w	d1,d3			;d3:yd
; here we could do an optimization with special shifts
; depending on the DL_Width value ... i know it, but please, let it be.
	TST.W	$3C(A4)			; (4.0) Wide layouts: PLROWOFF (no stack).
	BEQ.S	LineYN
	AND.L	#$3FF,D1
	PLROWOFF	D1
	BRA.S	LineYW
LineYN:
	mulu	d4,d1			;   use muls for neg y-vals
LineYW:
	add.l	d1,a0		        ;   please don't use add.w here!
	moveq	#0,d1			;d1:quant-counter
	sub.w	d0,d2			;d2:xd
	bge.s	.xdpos
	addq.w	#2,d1			;   set bit 1 of quant-counter (here it could be a moveq)
	neg.w	d2
.xdpos:	moveq	#$f,d4			;   d4 full cleaned (for later oktants move.b)
	and.w	d0,d4
	lsr.w	#3,d0	         	;   yeah, on byte (necessary for bchg) ....
	add.w	d0,a0			;   ... blitter ands automagically
	ror.w	#4,d4			;d4:shift
	or.w	LineMint,d4		;   bltcon0-codes ($B00 + the op's minterm)
	swap	d4
	cmp.w	d2,d3			;   which delta is the biggest?
	bge.w	.dygdx
	addq.w	#1,d1			;   set bit 0 of quant-counter
	exg	d2,d3			;   exchange xd with yd
.dygdx:
	add.w	d2,d2			;d2:xd*2
	move.w	d2,d0			;d0:save for $52(a6)
	sub.w	d3,d0			;d0:xd*2-yd
	addx.w	d1,d1			;Bit0:sign-bit
	move.b	oktants(pc,d1.w),d4	;   in low byte of d4 (upper byte cleaned above)
	swap	d2
	move.w	d0,d2
	sub.w	d3,d2			;d2:2*(xd-yd)
	moveq	#6,d1			;d1:shiftval(not necessary) + testval for the blitter
	lsl.w	d1,d3			;d3:BLTSIZE
	add.w	#$42,d3
.wb:
	btst	d1,(a6)			;   waiting for the blitter ...
	bne.s	.wb
	move.w	d6,$60-2(a6)
	move.w	d6,$66-2(a6)
	move.w	#$8000,$74-2(a6)
	move.w	#$ffff,$44-2(a6)
	move.l	d4,$40-2(a6)		;   writing to the blitter regs as fast as possible.
	move.l	d2,$62-2(a6)
	move.w	d0,$52-2(a6)

	MOVE.W	$10(A4),D6			; Numero de bit-planos.
	MOVE.B	DVDPCL(A3),D5
	SNE	D7
	EXT.W	D7
LINEBUC:
	move.l	d4,$40-2(a6)		;   writing to the blitter regs as fast as possible.
	move.w	d0,$52-2(a6)
	move.w	d7,$72-2(a6)
	move.l	a0,$48-2(a6)
	move.l	a0,$54-2(a6)		;   shit-word buffer pt.
	move.w	d3,$58-2(a6)

	LSR.B	#1,D5
	ROXR.B	D7
	ASR.B	#7,D7
	EXT.W	D7
	ADD.L	$16(A4),A0		; Suma Size de 1 plano
ESPBLTMLI:
	BTST	d1,(A6)
	BNE.S	ESPBLTMLI
	DBF	D6,LINEBUC
	TST.B	LineTwin		; (4.0) Wide layouts: once more into
	BNE	V2EMAL			; the rows' copies.
	TST.W	$3A(A4)
	BEQ	V2EMAL
	ST	LineTwin
	MOVEM.L	LineSv,D0-D3/A0
	ADDA.W	$3A(A4),A0
	BRA	LineGo
LineTwin:	DC.B	0
	EVEN
LineMint:	DC.W	$0B00+DL_MInterns	; (4.1.2) USEA/B/C/D + the op's minterm.
LineSv:		DS.L	5
; ------------- oktant-table --------------------------------------------
SML=0
	CNOP	0,8
oktants:
	dc.b	SML+1,SML+1+$40
	dc.b	SML+17,SML+17+$40
	dc.b	SML+9,SML+9+$40
	dc.b	SML+21,SML+21+$40
*********************************************


; <=---------------------------------------------------------=>

	CNOP	0,8
MODO7DATS:
	DC.L	0		;
	DC.W	$01FF		; $04  Size X. Mask
	DC.W	$01FF		; $06  Size Y. Mask
	DC.W	$6		; $08  Bits a rotar.
	DC.W	64		; $0A  Size X.
	DC.W	512		; $0C  Max copy X
	DC.W	512		; $0E  Max copy Y
	DC.W	4		; $10  N�mero de planos
	DC.L	SCR0-(64*512)	; $12  Inicio plano Mascara.
	DC.L	(64*512)	; $16  Size de 1 plano
	DC.W	$FFFE		; $1A  Mascara para X dots
	DC.W	2		; $1C  N�mero de dots en Byte.
	DC.W	0		; $1E  Rotaci�n para TABSPR.
	DC.W	4		; $20  Rotaci�n para CPU Copy.
	DC.B	$0F		; $22  Mascara color.
	DC.B	0		; $23  
	DC.L	POINTA		; $24  Rutina  IN A,(98)
	DC.W	$0001		; $28  Mascara Dot Point.
	DC.W	512/2		; $2A  X Bytes en VRAM.
	DC.L	SCR0+(64*512*3)	; $2C  Ultimo plano.
	DC.W	4		; $30  Rotar bits en LMMC
	DC.W	512		; $32  (4.0) Row stride in bits (LMMC).
	DC.L	LMMCPunteros	; $34  LMMC/HMMC routines.
	DC.W	64		; $38  LINE row stride (bytes).
	DC.W	0		; $3A  LINE twin offset (0: none).
	DC.W	0		; $3C  Half-row doubled layout (PlMode 1/2).


	CNOP	0,8
MODO5DATS:
	DC.L	0		;
	DC.W	$00FF		; $04  Size X. Mask
	DC.W	$03FF		; $06  Size Y. Mask
	DC.W	$5		; $08  Bits a rotar.
	DC.W	32		; $0A  Size X.
	DC.W	256		; $0C  Max copy X
	DC.W	1024		; $0E  Max copy Y
	DC.W	4		; $10  N�mero de planos
	DC.L	SCR0-(64*512)	; $12  Inicio plano Mascara.
	DC.L	(64*512)	; $16  Size de 1 plano
	DC.W	$FFFE		; $1A  Mascara para X dots
	DC.W	2		; $1C  N�mero de dots en Byte.
	DC.W	1		; $1E  Rotaci�n para TABSPR.
	DC.W	4		; $20  Rotaci�n para CPU Copy.
	DC.B	$0F		; $22  Mascara color.
	DC.B	0		; $23  
	DC.L	POINTA		; $24  Rutina  IN A,(98)
	DC.W	$0001		; $28  Mascara Dot Point.
	DC.W	256/2		; $2A  X Bytes en VRAM.
	DC.L	SCR0+(32*1024*3); $2C  Ultimo plano.
	DC.W	4		; $30  Rotar bits en LMMC
	DC.W	256		; $32  (4.0) Row stride in bits (LMMC).
	DC.L	LMMCPunteros	; $34  LMMC/HMMC routines.
	DC.W	32		; $38  LINE row stride (bytes).
	DC.W	0		; $3A  LINE twin offset (0: none).
	DC.W	0		; $3C  Half-row doubled layout (PlMode 1/2).


	CNOP	0,8
MODO5WDATS:				; (4.0) SCREEN 5, layout 1: 64-byte rows,
	DC.L	0		;	the row then its copy (PlMode 1).
	DC.W	$00FF		; $04  Size X. Mask
	DC.W	$03FF		; $06  Size Y. Mask
	DC.W	$6		; $08  Bits a rotar (unused: PlRowOff).
	DC.W	32		; $0A  Size X: the blitter half-row.
	DC.W	256		; $0C  Max copy X
	DC.W	1024		; $0E  Max copy Y
	DC.W	4		; $10  N�mero de planos
	DC.L	SCR0-PLSZW	; $12  Inicio plano Mascara.
	DC.L	PLSZW		; $16  Size de 1 plano
	DC.W	$FFFE		; $1A  Mascara para X dots
	DC.W	2		; $1C  N�mero de dots en Byte.
	DC.W	1		; $1E  Rotaci�n para TABSPR.
	DC.W	4		; $20  Rotaci�n para CPU Copy.
	DC.B	$0F		; $22  Mascara color.
	DC.B	0		; $23  
	DC.L	POINTW		; $24  Rutina  IN A,(98)
	DC.W	$0001		; $28  Mascara Dot Point.
	DC.W	256/2		; $2A  X Bytes en VRAM.
	DC.L	SCR0+(PLSZW*3)	; $2C  Ultimo plano.
	DC.W	4		; $30  Rotar bits en LMMC
	DC.W	512		; $32  Row stride in bits (LMMC).
	DC.L	LMMCPunterosW	; $34  LMMC/HMMC routines (copy at +32).
	DC.W	64		; $38  LINE row stride.
	DC.W	32		; $3A  LINE twin offset.
	DC.W	1		; $3C  Half-row doubled layout.

	CNOP	0,8
MODO5PDATS:				; (4.0) SCREEN 5, layout 2: 128-byte
	DC.L	0		;	page-pair rows, even|odd|even|odd (SP2).
	DC.W	$00FF		; $04  Size X. Mask
	DC.W	$03FF		; $06  Size Y. Mask
	DC.W	$7		; $08  Bits a rotar (unused: PlRowOff).
	DC.W	64		; $0A  Size X: the blitter half-row.
	DC.W	256		; $0C  Max copy X
	DC.W	1024		; $0E  Max copy Y
	DC.W	4		; $10  N�mero de planos
	DC.L	SCR0-PLSZW	; $12  Inicio plano Mascara.
	DC.L	PLSZW		; $16  Size de 1 plano
	DC.W	$FFFE		; $1A  Mascara para X dots
	DC.W	2		; $1C  N�mero de dots en Byte.
	DC.W	1		; $1E  Rotaci�n para TABSPR.
	DC.W	4		; $20  Rotaci�n para CPU Copy.
	DC.B	$0F		; $22  Mascara color.
	DC.B	0		; $23  
	DC.L	POINTP		; $24  Rutina  IN A,(98)
	DC.W	$0001		; $28  Mascara Dot Point.
	DC.W	256/2		; $2A  X Bytes en VRAM.
	DC.L	SCR0+(PLSZW*3)	; $2C  Ultimo plano.
	DC.W	4		; $30  Rotar bits en LMMC
	DC.W	1024		; $32  Row stride in bits (LMMC).
	DC.L	LMMCPunterosP	; $34  LMMC/HMMC routines (copy at +64).
	DC.W	128		; $38  LINE row stride.
	DC.W	64		; $3A  LINE twin offset.
	DC.W	1		; $3C  Half-row doubled layout.

	CNOP	0,8
MODO6DATS:
	DC.L	0		;
	DC.W	$01FF		; $04  Size X. Mask
	DC.W	$03FF		; $06  Size Y. Mask
	DC.W	$6		; $08  Bits a rotar.
	DC.W	64		; $0A  Size X.
	DC.W	512		; $0C  Max copy X
	DC.W	1024		; $0E  Max copy Y
	DC.W	2		; $10  N�mero de planos
	DC.L	SCR0-(64*1024)	; $12  Inicio plano Mascara.
	DC.L	(64*1024)	; $16  Size de 1 plano
	DC.W	$FFFC		; $1A  Mascara para X dots
	DC.W	4		; $1C  N�mero de dots en Byte.
	DC.W	1		; $1E  Rotaci�n para TABSPR.
	DC.W	2		; $20  Rotaci�n para CPU Copy.
	DC.B	$03		; $22  Mascara color.
	DC.B	0		; $23  
	DC.L	POINTC		; $24  Rutina  IN A,(98)
	DC.W	$0003		; $28  Mascara Dot Point.
	DC.W	512/4		; $2A  X Bytes en VRAM.
	DC.L	SCR0+(64*1024*1); $2C  Ultimo plano.
	DC.W	6		; $30  Rotar bits en LMMC
	DC.W	512		; $32  (4.0) Row stride in bits (LMMC).
	DC.L	LMMCPunteros	; $34  LMMC/HMMC routines.
	DC.W	64		; $38  LINE row stride (bytes).
	DC.W	0		; $3A  LINE twin offset (0: none).
	DC.W	0		; $3C  Half-row doubled layout (PlMode 1/2).


	CNOP	0,8
MODO8DATS:
	DC.L	0		;
	DC.W	$00FF		; $04  Size X. Mask
	DC.W	$01FF		; $06  Size Y. Mask
	DC.W	$5		; $08  Bits a rotar.
	DC.W	32		; $0A  Size X.
	DC.W	256		; $0C  Max copy X
	DC.W	512		; $0E  Max copy Y
	DC.W	8		; $10  N�mero de planos
	DC.L	SCR0-(32*512)	; $12  Inicio plano Mascara.
	DC.L	(32*512)	; $16  Size de 1 plano
	DC.W	$FFFF		; $1A  Mascara para X dots
	DC.W	1		; $1C  N�mero de dots en Byte.
	DC.W	0		; $1E  Rotaci�n para TABSPR.
	DC.W	0		; $20  Rotaci�n para CPU Copy.
	DC.B	$FF		; $22  Mascara color.
	DC.B	0		; $23  
	DC.L	POINTB		; $24  Rutina  IN A,(98)
	DC.W	$0000		; $28  Mascara Dot Point.
	DC.W	256/1		; $2A  X Bytes en VRAM.
	DC.L	SCR0+(32*512*7)	; $2C  Ultimo plano.
	DC.W	0		; $30  Rotar bits en LMMC
	DC.W	256		; $32  (4.0) Row stride in bits (LMMC).
	DC.L	LMMCPunteros	; $34  LMMC/HMMC routines.
	DC.W	32		; $38  LINE row stride (bytes).
	DC.W	0		; $3A  LINE twin offset (0: none).
	DC.W	0		; $3C  Half-row doubled layout (PlMode 1/2).




;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------



;	 -------------------------------------
;	- Rutinas Amiga (Intertupci�n VBlank) -
;	 -------------------------------------


; -------------------------------------> Interrupcion de Vblank de Amiga.
	CNOP	0,8
Inter:
	MOVE.W	#$2700,SR
	IFD	HANGCHK
	MOVE.L	D0,-(SP)		; (HANGCHK: SR at 4(SP), PC at 6(SP).)
	MOVE.W	TrvFrame,D0
	CMP.W	HangLastF,D0
	BEQ.S	HangSame
	MOVE.W	D0,HangLastF
	CLR.W	HangCnt
	BRA.S	HangDone
HangSame:
	ADDQ.W	#1,HangCnt
	CMP.W	#150,HangCnt		; No MSX frame for 3 s:
	BNE.S	HangDone
	MOVE.L	6(SP),HangPC		; note where it was and go to HangGo.
	MOVE.W	4(SP),HangSR
	MOVE.L	#HangGo,6(SP)
	IFD	EXCALL
	ST	HangHit			; (5.0, debug) for ExcReport: the
	MOVEM.L	D1-D7/A0-A6,ExcRegs+4	; registers of the code it stopped
	MOVE.L	(SP),ExcRegs		; (D0 on the stack) and USP
	MOVE.L	A0,-(SP)
	MOVE.L	USP,A0
	MOVE.L	A0,ExcRegs+60
	MOVE.L	(A0),ExcUspW
	MOVE.L	-4(A0),ExcUspW+4
	MOVE.L	(SP)+,A0
	ENDC
HangDone:
	MOVE.L	(SP)+,D0
	ENDC
	BTST	#5,$DFF01F
	BEQ	VDP_Emul
	MOVE.W	#$0020,$DFF09C
	ADDQ.W	#1,FMXVbl		; (4.0) FMX: Amiga frames.
	SF	CopIntDone		; (4.0) a new frame: the copper runs
	IFD	PERF
	ADDQ.L	#1,PerfTick		; VBlank (line 0): speed counter clock.
	MOVE.L	D0,-(SP)
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	PerfIntMax,D0		; Latency check: lines past 0.
	BLS.S	PerfIntNoMax
	MOVE.W	D0,PerfIntMax
PerfIntNoMax:
	MOVE.L	(SP)+,D0
	ENDC
	IFD	PERF
	IFND	CENSUS
	MOVE.L	A0,-(SP)		; PC sample (profile): the interrupted
	MOVE.L	PerfPCPtr,A0		; PC, 2 bytes into the exception frame.
	MOVE.L	4+2(SP),(A0)+
	CMP.L	#PerfPCEnd,A0
	BCS.S	PerfPCv
	LEA	PerfPCBuf,A0
PerfPCv:	MOVE.L	A0,PerfPCPtr
	ADDQ.L	#1,PerfPCCnt
	MOVE.L	(SP)+,A0
	ENDC
	ENDC
	IFD	PERFTICKS
	CMP.L	#PERFTICKS,PerfTick	; Optional escape after n VBlanks, even if
	BNE.S	PerfNoEsc		; the emulation hangs: RTE into SALIR (back
	MOVE.W	(SP),DIRCONTI		; to the menu, which writes perf.bin),
	MOVE.L	2(SP),DIRCONTI+2	; as the Ctrl+Alt exit (SISALIR2) does.
	CLR.W	(SP)
	MOVE.L	#SALIR,2(SP)
	SF	DERSTACK
PerfNoEsc:
	ENDC
	IFD	AHI
	TST.B	AhiPlay			; (AHI) exec's soft interrupts and task
	BEQ.S	InterAh0		; switch at the exit (DESIGN.md 2.3)
	MOVE.W	#$8004,$DFF09C
InterAh0:
	ENDC
	NOP
	RTE

; -------------------------------------> Interrupcion de Copper.
	CNOP	0,8
VDP_Emul:
	MOVE.L	A3,-(SP)
	IFD	PERF
	IFND	CENSUS
	MOVE.L	A0,-(SP)		; PC sample (profile): the interrupted
	MOVE.L	PerfPCPtr,A0		; PC, 2 bytes into the exception frame.
	MOVE.L	8+2(SP),(A0)+
	CMP.L	#PerfPCEnd,A0
	BCS.S	PerfPCc
	LEA	PerfPCBuf,A0
PerfPCc:	MOVE.L	A0,PerfPCPtr
	ADDQ.L	#1,PerfPCCnt
	MOVE.L	(SP)+,A0
	ENDC
	ENDC


	MOVE.L	NextCopp,$dff084
	ST	CopIntDone		; (4.0) the copper is done with this frame


	LEA	Regs,A3
; ---
	BTST	#3,DVDP9(A3)
	BEQ.S	NoEntrelaz
	BCLR	#5,DVDP2(A3)
	BCLR	#1,DVDPS2(A3)
	TST.B	$DFF004
	BPL.S	NoEntrelaz
	BSET	#5,DVDP2(A3)
	BSET	#1,DVDPS2(A3)
NoEntrelaz:

	LEA	Regs(PC),A3
; ------------------------------>
	SUBQ.B	#1,fps60Dat(A3)
	BCC.S	fps60NoDes
	SF	fps60Dat(A3)
fps60NoDes:
	IFD	W60LOG
	JSR	W60Tick			; (debug) the frame-end log
	ENDC
; ------------------------------<

	MOVE.L	(SP)+,A3

	MOVE.W	#$0010,$DFF09C
	IFD	AHI
	TST.B	AhiPlay			; (AHI) as the VBlank exit
	BEQ.S	VdpAh0
	MOVE.W	#$8004,$DFF09C
VdpAh0:
	ENDC
	NOP
	RTE







;	--------------------------
;	Rutina para reset y salir.
;	--------------------------

; -------------------------------------> Exit, Reset y Hard Reset.
	CNOP	0,8
Mira_Teclas:

; (4.0, as v3.2: the Contador2 anti-crack stack trick is gone. This
; routine is not called.)

	BTST	#2,KEY+14(A3)		; Help
	BNE	NOSALIR

	TST.B	MULTEC(A3)		; (Modo Multi-key)
	BNE.S	SISALIR2

	BTST	#1,KEY+6(A3)		; Ctrl
	BNE.S	SISALIR

	BTST	#2,KEY+6(A3)		; Alt Izdo.
	BNE.S	SISALIR

	MOVE.L	VBRPun,A0
	MOVE.L	#INTER,$6C(A0)
	CLR.W	DIRCONTI
	MOVE.L	#BUCLE,DIRCONTI+2
	CLR.W	(SP)
	MOVE.L	#HARDRESET,2(SP)
	MOVE.W	#$7FFF,$DFF09A
	MOVE.W	#$0070,$DFF09C
	NOP
	RTE
;	----------------
	CNOP	0,8
SISALIR:
	BTST	#1,KEY+6(A3)		; Ctrl
	BEQ.S	NOSALIR

	BTST	#2,KEY+6(A3)		; Alt Izdo.
	BEQ.S	NOSALIR
SISALIR2:
	MOVE.W	(SP),DIRCONTI
	MOVE.L	2(SP),DIRCONTI+2
	CLR.W	(SP)
	MOVE.L	#SALIR,2(SP)
	SF	DERSTACK
	MOVE.W	#$0070,$DFF09C
	NOP
	RTE
;	----------------
	CNOP	0,8
NOSALIR:
	SUBQ	#4,SP
	RTS
; -------------------------------------<


; -------------------------------------> Chequea Desbordamiento de SP.
;	MOVEQ	#0,D1
;	MOVE.W	D0,D1
;	CogePagE D1,A4
;	CMP.L	A6,A4
;	BEQ.S	NODESSP
;
;	MOVE.L	A4,A6
;	MOVE.W	(SP),DIRCONTI
;	MOVE.L	2(SP),DIRCONTI+2
;	CLR.W	(SP)
;	MOVE.L	#SALIR,2(SP)
;	ST	DERSTACK
;	MOVE.W	#$0070,$DFF09C
;	NOP
;	RTE
;	CNOP	0,8
;NODESSP:
; -------------------------------------<


;	----------------
BUCINF:	BRA.S	BUCINF
	CNOP	0,8
Pausa_Dat:DC.L	BUCINF
Pet_Inter:DC.W	0,0
;	----------------

; -------------------------------------<


;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------


; -------------------------------------> Actualiza MSX2 Hardware.
	CNOP	0,8
Act_Hardware:
	BSR.S	ActBorder
	BRA.S	ActHwMot
; -------------------------------------> Actualiza Color de borde.
; (4.7) Also before an early Smooth Display render (E1FEarDb). Uses D1.
ActBorder:
	MOVE.W	#$1A0,D1
	BTST	#5,DVDP8(A3)
	BNE.S	COLORBCON
	CLR.W	D1
	MOVE.B	MCAGA+10,D1
	LSL.W	#1,D1
	ADD.W	#$180,D1
COLORBCON:
	MOVE.W	D1,COLBORDE
	MOVE.W	([COL00]),COLBORDE+2	;	 Color del Borde.
	RTS
; -------------------------------------<
ActHwMot:

; -------------------------------------> Apaga Motor de Disquetera.
	TST.B	CONTASEC
	BMI.S	CONTASECON
	SUBQ.B	#1,CONTASEC
	BCC.S	CONTASECON
	OR.B	#$F8,$BFD100
	MOVE.W	#6,D0
	JSR	RETARDO
	AND.B	#$87,$BFD100
	MOVE.W	#6,D0
	JSR	RETARDO
	OR.B	#$F8,$BFD100
	NOP
CONTASECON:
; -------------------------------------<

; -------------------------------------> Actualiza mantisa del teclado.
	TST.B	CapsLock(A3)
	BEQ.S	NoCapsLock
	SUBQ.B	#1,CapsLock(A3)
	BNE.S	NoCapsLock
	BSET	#3,KEY+6(A3)
NoCapsLock:
	IFND	NO_LATEREAD		; (4.7) Keyboard and joysticks: here, or
	TST.B	LateRd			; later in LrRead (AGA live drawing).
	BNE.S	ActKJSk
	BSR.S	ActKeyJoy
ActKJSk:
	BRA.S	ActKJEnd
ActKeyJoy:
	ENDC
 	TST.B	$BFEC01
	BEQ.S	INTERCON
	JSR	MTECLADO
	NOP
	NOP
	TST.B	$BFEC01
	BEQ.S	INTERCON
	BSR	MTECLADO
INTERCON:
; -------------------------------------<

; -------------------------------------> Actualiza estado de JoySticks.
	BSR	TESTEAJOY
	IFND	NO_LATEREAD
	RTS
ActKJEnd:
	ENDC
; -------------------------------------<

; -------------------------------------> Emulaci�n de Sonido.
	MOVE.B	SFXCHIP,D0
	BEQ.S	EsPSG
	CMPI.B	#3,D0
	BEQ.S	EsFMPak
	IFD	SCCMIX
	TST.B	FMXMixOn		; (SCCMIX) SCC with the Sound mix: FMXFrame.
	BNE.S	EsPsx
	ENDC
	JSR	TocaSCC
	BRA	SfxFin
EsFMPak:BSR	TocaFMPak
	BRA	SfxFin
EsPSG:	TST.B	FMXMixOn		; (4.7) Sound mix: the PSG is FMX's.
	BNE.S	EsPsx
	BSR	TocaPSG
	TST.B	FMXOn			; (4.0) MSX-Music (FMX).
	BEQ	SfxFin
EsPsx:
	PERFMARK
	JSR	FMXFrame
	PERFSUB	7			; 7: FMX
SfxFin:

; -------------------------------------<

; -------------------------------------> Retardo de la emulaci�n.
;	MOVE.W	VELOCID,D0		; Retardo.
;	SUBQ.W	#1,D0
;	BMI.S	NOVELOCID
;	LSL.W	#2,D0
;	JSR	RETARDO
;;;;	MOVE.W	#$0070,$DFF09C
;NOVELOCID:
; -------------------------------------<
	RTS
; -------------------------------------<

;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------

;   ---------------------------------------------------------------------



;	 --------------------------
;	- Emulaci�n de teclado MSX -	Por Juan Antonio G�mez.
;	 --------------------------

	CNOP	0,8
CapsON:
	BTST	#6,PAA(A3)
	BEQ.S	CapsRet
	MOVE.B	#5,CapsLock(A3)
	BCLR	#3,KEY+6(A3)
CapsRet:RTS

	CNOP	0,8
CapsOFF:
	BTST	#6,PAA(A3)
	BNE.S	CapsRet
	MOVE.B	#5,CapsLock(A3)
	BCLR	#3,KEY+6(A3)
	RTS

	CNOP	0,8
MTECLADO:
	MOVEQ	#0,D0
	MOVE.B	$BFEC01,D0
	NOP
	NOP
	SF	$BFEC01
	NOP
	NOP
	MOVE.W	#4,D2
	OR.B	#$40,$BFEE01		; CIAA Libre
TRETARDO:
	MOVE.B	$DFF006,D1
TRETARDOB:
	CMP.B	$DFF006,D1
	BEQ.S	TRETARDOB
	DBF	D2,TRETARDO
	AND.B	#$BF,$BFEE01		; CIAA Libre
	IFND	PERFLOCAL		; (Measure builds: the keyboard stays
	TST.L	KeyScrPtr		; live, Help included.) Scripted test
	BNE.S	MTESAL			; run: only the key script types
	ENDC				; (handshake done, matrix untouched).
; (4.3) MTECRAW: D0.L = a key byte as the keyboard sends it (the raw code
; shifted left, bit 0 = released, inverted). The key script's AKEY records
; come in here too, so the mapping test runs this exact translation.
MTECRAW:
	MOVEQ	#0,D2
	NOT.B	D0
	LSR.B	#$01,D0
	BCS.S	NOTECLA
	MOVE.B	TECLADO(PC,D0.W*2),D2
	MOVE.B	TECLADO+1(PC,D0.W*2),D0
	BMI	CapsON
	BCLR	D2,KEY(A3,D0.W)
	RTS
	CNOP	0,8
NOTECLA:
	MOVE.B	TECLADO(PC,D0.W*2),D2
	MOVE.B	TECLADO+1(PC,D0.W*2),D0
	BMI	CapsOFF
	TST.B	MULTEC(A3)
	BNE.S	MTESAL
	BSET	D2,KEY(A3,D0.W)
MTESAL:	RTS

	CNOP	0,8
TECLADO:
	DC.B	7,01,1,00,2,00,3,00,4,00,5,00,6,00,7,00	; 00 - BIT , POS
	DC.B	0,01,1,01,0,00,2,01,3,01,4,01,0,00,3,09	; 08
	DC.B	6,04,4,05,2,03,7,04,1,05,6,05,2,05,6,03	; 10
	DC.B	4,04,5,04,5,01,6,01,0,00,4,09,5,09,6,09	; 18
	DC.B	6,02,0,05,1,03,3,03,4,03,5,03,7,03,0,04	; 20
	DC.B	1,04,1,02,0,02,5,02,0,00,7,09,0,10,1,10	; 28
	DC.B	3,06,7,05,5,05,0,03,3,05,7,02,3,04,2,04	; 30
	DC.B	2,02,3,02,4,02,0,00,7,10,2,10,3,10,4,10	; 38
	DC.B	0,08,5,07,3,07,7,07,7,07,2,07,3,08,0,00	; 40
	DC.B	0,00,0,00,5,10,0,00,5,08,6,08,7,08,4,08	; 48
	DC.B	5,06,6,06,7,06,0,07,1,07,6,07,4,07,1,08	; 50
	DC.B	2,08,3,08,3,06,5,02,2,09,0,09,1,09,2,14	; 58
	DC.B	0,06,0,06,0,-1,1,06,2,06,4,06,0,14,1,14	; 60
	DC.B	0,00,0,00,0,00,0,00,0,00,0,00,0,00,0,00	; 68
	DC.B	0,00,0,00,0,00,0,00,0,00,0,00,0,00,0,00	; 70
	DC.B	0,00,0,00,0,00,0,00,0,00,0,00,0,00,0,00	; 78

	DS.W	$80	<-- Seguridad.

; -----------------------------<


;	 --------------------------------
;	- Lee puertos 0 y 1 del JoyStick -
;	 --------------------------------

	CNOP	0,8
TesteaJoy:
	BSR.S	TesteaJoyRut
	TST.B	SwapJoyD
	BEQ.S	TesteaJoyRet
	MOVE.B	DATOJOY1(A3),D1
	MOVE.B	DATOJOY2(A3),DATOJOY1(A3)
	MOVE.B	D1,DATOJOY2(A3)
TesteaJoyRet:
; (4.0, as Juan's v3.2) The v3.1 anti-crack counter is gone: with prefs
; byte $7F >= $20 it overflowed and copied the JP nn handler over CALL nn.
	CLR.W	PMPort			; (5.4) Joystick as Mouse: the mouse is in
	TST.B	PrefAmiM		; the MSX port the joystick port feeds
	BNE.S	TJoyAm			; (PMPort 1 or 2; PMPin = its pin 8 in
	SF	AMInit			; R#15). A new frame: the next pin 8
	TST.B	PrefPadM		; edge starts a read.
	BEQ.S	TJoyPmX
	MOVE.W	#$0110,PMPort
	TST.B	SwapJoyD
	BEQ.S	TJoyPmN
	MOVE.W	#$0220,PMPort
	BRA.S	TJoyPmN
TJoyAm:	MOVE.W	#$0110,PMPort		; (5.5) Mouse as MSX Mouse: the mouse is
	TST.B	SwapJoyD		; in MSX port 1, where an MSX mouse goes,
	BEQ.S	TJoyPmN			; and the joystick in port 2 (swapped: the
	MOVE.W	#$0220,PMPort		; other way). It wins over Joystick as Mouse.
TJoyPmN:ST	PMNew
TJoyPmX:
	RTS

; CD32KEY button,row,bit: an MSX key follows a CD32 pad button. D2 = the
; buttons (0 = pressed), D0 = those that changed this frame. The key is
; pressed in the matrix with the button and released with it.
CD32KEY:	MACRO
	BTST	#\1,D0
	BEQ.S	\@n
	BTST	#\1,D2
	BNE.S	\@u
	BCLR	#\3,KEY+\2(A3)
	BRA.S	\@n
\@u:	BSET	#\3,KEY+\2(A3)
\@n:
	ENDM

	CNOP	0,8
TesteaJoyRut:
	LEA	REGS,A3
	IFND	PERFLOCAL		; (Measure builds: the joystick stays live.)
	TST.L	KeyScrPtr		; Scripted test run: no host joystick or
	BEQ.S	TJoyHost		; mouse (moving the mouse over WinUAE
	IFD	AMTEST			; (5.5 test builds) keypad 8/2/4/6 move the
	BRA	AMTKeys			; Amiga mouse, 5 is its left button: Mouse
	ENDC				; as MSX Mouse on.
	IFD	PMTEST			; (5.4 test builds) keypad 8/2/4/6 are the
	BRA	PMTKeys			; pad's directions, 5 fire 1: Joystick as
	ENDC				; Mouse on.
	IFD	JKTEST			; (5.0 test builds) a scripted run holds
	MOVEQ	#JKTEST,D1		; these joystick bits (1 = pressed: 0 up,
	ST	PrefJoyK		; 1 down, 2 left, 3 right, 4/5 fire) with
	BRA	JKKeys			; Joystick as Cursor Keys on.
	ENDC
	ST	DATOJOY1(A3)		; read as MSX joystick 2).
	ST	DATOJOY2(A3)
	RTS
	ENDC
TJoyHost:

	IFEQ	Key_ON
	MOVE.L	([KeyBase],$08.w),A0
	JMP	(A0)				; Salto a Key
	ELSEIF

	MOVE.W	$DFF00C,D0		; Puerto B.
	BSR	LEEJOY

	MOVE.B	D2,D1
	BTST	#7,$BFE001
	BNE.S	NOB1_E
	BSET	#4,D1
NOB1_E:
	MOVE.W	#$FF00,$DFF034
	NOP
	BTST	#4,$DFF016
	BNE.S	NOB2C_E
	BSET	#5,D1
NOB2C_E:
	MOVE.W	#$FF00,$DFF034
	NOP
	BTST	#6,$DFF016
	BNE.S	NOB2_E
	BSET	#5,D1
NOB2_E:
	BTST	#0,KEY+$E(A3)
	BNE.S	NOB2B_E
	BSET	#5,D1
NOB2B_E:

; ---- (4.1.1) CD32 pads: a menu option per port (PrefCD32 = the joystick
; port, Amiga port 2; PrefCD32M = the mouse port, Amiga port 1), saved
; with the prefs and per game. No auto-detection (4.0's ID check failed
; on real pads and adapters: KTRL CD32, Mega Multi): a port set to CD32
; pad is read with the CD32 protocol every frame and its bits are taken
; as they come. With pin 5 (POTGO DATxX) driven low the pad latches its
; buttons and shows them on pin 9 (POTGOR DATxY), one per clock pulse on
; pin 6 (CIA-A PRA bit 7 for port 2, bit 6 for port 1, as outputs):
; blue, red, yellow, green, right shoulder, left shoulder, play; 0 =
; pressed. The waits are CIA reads (an E cycle each, ~1.4 us, on any
; CPU): pin 5 needs a few lines to fall (the pot capacitor; WinUAE
; models it so too). Pin 6 is driven high BEFORE pin 5 goes low: in
; plain mode a held red button pulls pin 6 low, and the pad's shift
; register (a 4021: parallel load while pin 5 is high, shift on a
; rising clock edge once it is low) would see the line's rise as a
; clock pulse and shift a bit early. Held high first, the line can't
; move while the pad switches modes. Both ports are latched and clocked
; together (one wait, ~300 us a frame). Red = MSX trigger A, blue =
; trigger B (as the plain read's pins 6 and 9, which stay in use: a
; pad that doesn't answer still works as a two-button joystick; port
; 1's red and blue go into its own read, below, through CD32Btn1);
; yellow = Space, green = M, play = F1 (CD32KEY). A port on Standard
; is never driven: the plain read is all it gets.
	IFND	NO_CD32KIT
; (CD32 kit 2) The CD32 kit's reader (emu-dev-docs kits/cd32pad, cd32read, kit 2:
; FAmiga 1.00's, Afrotechmods; MIT), inline: no stack here. Each port has
; its own clock, from the menu: CD32 Pad (PrefCD32/PrefCD32M = FFh) clocks
; pin 6 from high (it idles high, each pulse goes low, then high again);
; KTRL CD32+ (CD32KTRL) from low (it idles low, each pulse goes high, then
; low: the low clock, for pads that miss or mix up buttons on the other).
; The image clock: pin 6 is written from a copy of CIA-A PRA taken once,
; never with EOR on the port (an emulated pad sees only written edges).
; Pin 6 goes to its idle level and becomes an output before pin 5 falls.
; Latch wait 35 CIA reads (~50 us), 3 per clock half. Nine bits come back:
; the seven buttons (as before), then the pad's two ID bits (bits 7-8; a
; CD32 pad gives 1 then 0, 0 = pressed as the buttons). All seven buttons
; at once is a plain joystick (or an adapter in its standard mode): no pad.
	MOVE.L	D3,CD32SvD3		; (No stack: the frame interrupt runs on the
	MOVE.L	D4,CD32SvD4		; Z80 core's A7, the Restas table.)
	MOVE.L	D5,CD32SvD5
	MOVE.L	D6,CD32SvD6
	IFD	PADFORCE		; (Test builds: port 2 forced to CD32 Pad
	IFEQ	PADFORCE-1		; (1) or KTRL CD32+ (2), whatever the
	ST	PrefCD32		; menu says.)
	ELSE
	MOVE.B	#CD32KTRL,PrefCD32
	ENDC
	ENDC
	MOVEQ	#0,D3			; D3 = CIA-A PRA bits: the pin 6 lines to clock,
	MOVEQ	#0,D6			; D6 = those on the low clock.
	MOVE.W	#$FF00,D0		; D0 = POTGO: pin 5 low on each CD32 port.
	MOVE.B	PrefCD32,D5
	BEQ.S	CKNoP2
	MOVE.B	#$80,D3
	AND.W	#$6FFF,D0		; Port 2: DATRX=0 (pin 5 low), OUTRY=0 (pin 9 an input).
	CMP.B	#CD32KTRL,D5
	BNE.S	CKNoP2
	MOVE.B	#$80,D6
CKNoP2:	MOVE.B	PrefCD32M,D5
	BEQ.S	CKNoP1
	OR.B	#$40,D3
	AND.W	#$F6FF,D0		; Port 1: DATLX=0, OUTLY=0.
	CMP.B	#CD32KTRL,D5
	BNE.S	CKNoP1
	OR.B	#$40,D6
CKNoP1:	MOVEQ	#-1,D2			; No pad read: port 2's buttons all
	MOVEQ	#-1,D4			; released, and port 1's.
	TST.B	D3
	BEQ	CKDone
	MOVE.B	$BFE001,D5		; D5 = the port's byte as it is: the image.
	OR.B	D3,D5			; Every clocked pin 6 high...
	EOR.B	D6,D5			; ...and the low clock's back to low.
	MOVE.B	D5,$BFE001		; Pin 6 at its idle level, then an output,
	OR.B	D3,$BFE201		; held there while pin 5 falls (no clock edge),
	MOVE.B	D5,$BFE001		; once more as an output (UAE's first level).
	MOVE.W	D0,$DFF034		; Pin 5 low: the pad latches its buttons.
	MOVEQ	#35-1,D0
CKLat:	TST.B	$BFE001
	DBF	D0,CKLat
	MOVEQ	#0,D2			; Port 2's bits, bit 0 = the first out
	MOVEQ	#0,D4			; (blue); port 1's.
	MOVEQ	#9-1,D0			; Seven buttons, two ID bits.
CKBit:	LSR.W	#1,D2
	BTST	#6,$DFF016		; Port 2 pin 9: the button (1 = released).
	BEQ.S	CKLo2
	BSET	#8,D2
CKLo2:	LSR.W	#1,D4
	BTST	#2,$DFF016		; Port 1 pin 9.
	BEQ.S	CKLo1
	BSET	#8,D4
CKLo1:	EOR.B	D3,D5			; The pulse's first half, from the image...
	MOVE.B	D5,$BFE001
	TST.B	$BFE001
	TST.B	$BFE001
	TST.B	$BFE001
	EOR.B	D3,D5			; ...and back to idle: the next bit.
	MOVE.B	D5,$BFE001
	TST.B	$BFE001
	TST.B	$BFE001
	TST.B	$BFE001
	DBF	D0,CKBit
	MOVE.W	#$FF00,$DFF034		; Pin 5 high: plain joystick mode again,
	MOVE.B	D3,D5			; pin 6 an input again.
	NOT.B	D5
	AND.B	D5,$BFE201
	BTST	#7,D3			; A port not read: no buttons.
	BNE.S	CKP2
	MOVEQ	#-1,D2
CKP2:	BTST	#6,D3
	BNE.S	CKP1
	MOVEQ	#-1,D4
CKP1:	MOVE.B	D2,D0			; All seven pressed: a plain joystick
	AND.B	#$7F,D0			; (fire 2 held) or an adapter in its
	BNE.S	CKOk2			; standard mode, not a pad. The plain
	MOVEQ	#-1,D2			; read still gives fire 1/2.
CKOk2:	MOVE.B	D4,D0
	AND.B	#$7F,D0
	BNE.S	CKDone
	MOVEQ	#-1,D4
CKDone:	MOVE.L	CD32SvD5,D5
	MOVE.L	CD32SvD6,D6
	ELSE
	MOVE.L	D3,CD32SvD3		; (No stack: the frame interrupt runs on the
	MOVE.L	D4,CD32SvD4		; Z80 core's A7, the Restas table.)
	MOVEQ	#0,D3			; D3 = CIA-A PRA bits: the pin 6 lines to clock.
	MOVE.W	#$FF00,D0		; D0 = POTGO: pin 5 low on each CD32 port.
	TST.B	PrefCD32
	BEQ.S	CD32NoP2
	MOVE.B	#$80,D3
	AND.W	#$6FFF,D0		; Port 2: DATRX=0 (pin 5 low), OUTRY=0 (pin 9 an input).
CD32NoP2:
	TST.B	PrefCD32M
	BEQ.S	CD32NoP1
	OR.B	#$40,D3
	AND.W	#$F6FF,D0		; Port 1: DATLX=0, OUTLY=0.
CD32NoP1:
	MOVEQ	#-1,D2			; No pad read: port 2's buttons all
	MOVEQ	#-1,D4			; released, and port 1's.
	TST.B	D3
	BEQ	CD32None
	OR.B	D3,$BFE001		; Pin 6: an output, high, held so
	OR.B	D3,$BFE201		; while pin 5 falls (no clock edge).
	MOVE.W	D0,$DFF034		; Pin 5 low (the other pins high): latch.
	MOVE.W	#200-1,D0
CD32Lat:
	TST.B	$BFE001			; Pin 5 has the pot capacitor (47 nF)
	DBF	D0,CD32Lat		; on it: ~300 us (4-5 lines) to fall.
	MOVEQ	#0,D2			; Port 2's buttons, bit 0 = the first
	MOVEQ	#0,D4			; out (blue); bit 7 stays 0. Port 1's.
	MOVEQ	#7-1,D0
CD32Bit:
	LSR.B	#1,D2
	BTST	#6,$DFF016		; Port 2 pin 9: the button (1 = released).
	BEQ.S	CD32Lo2
	BSET	#6,D2
CD32Lo2:
	LSR.B	#1,D4
	BTST	#2,$DFF016		; Port 1 pin 9.
	BEQ.S	CD32Lo1
	BSET	#6,D4
CD32Lo1:
	EOR.B	D3,$BFE001		; Clock low...
	TST.B	$BFE001
	TST.B	$BFE001
	TST.B	$BFE001
	EOR.B	D3,$BFE001		; ...and high: the next button.
	TST.B	$BFE001
	TST.B	$BFE001
	TST.B	$BFE001
	DBF	D0,CD32Bit
	MOVE.W	#$FF00,$DFF034		; Pin 5 high: plain joystick mode
	NOT.B	D3			; (clock edges ignored), pin 6 an
	AND.B	D3,$BFE201		; input again.
	TST.B	PrefCD32		; A port on Standard was clocked
	BNE.S	CD32P2			; along (one loop for both): its
	MOVEQ	#-1,D2			; bits are a plain joystick's pin 9,
CD32P2:	TST.B	PrefCD32M		; not buttons.
	BNE.S	CD32None
	MOVEQ	#-1,D4
; A port set to CD32 pad with a plain pad (or an adapter in its standard
; mode) answers every clock with the same pin 9 level: all seven 'buttons'
; pressed whenever its fire 2 is. A CD32 pad can't show that, so treat it as
; no pad: the plain read still gives fire 1/2, and no Space/M/F1 (pause).
	MOVE.B	D2,D0
	AND.B	#$7F,D0
	BNE.S	CD32Ok2
	MOVEQ	#-1,D2
CD32Ok2:
	MOVE.B	D4,D0
	AND.B	#$7F,D0
	BNE.S	CD32Ok1
	MOVEQ	#-1,D4
CD32Ok1:
	ENDC
CD32None:
	MOVE.B	D4,CD32Btn1		; Port 1's red and blue: its read below.
	IFD	CD32TEST		; (Test builds, for tests/jtest: F5, row
	BSET	#1,KEY+7(A3)		; 7 bit 1, pressed while port 2 is set
	TST.B	PrefCD32		; to CD32 pad; ESC, row 7 bit 2, while
	BEQ.S	CD32TNo2		; port 1 is. Row 10 = port 2's raw bits.)
	BCLR	#1,KEY+7(A3)
CD32TNo2:
	BSET	#2,KEY+7(A3)
	TST.B	PrefCD32M
	BEQ.S	CD32TNo1
	BCLR	#2,KEY+7(A3)
CD32TNo1:
	MOVE.B	D2,KEY+10(A3)
	IFND	NO_CD32KIT		; (Kit: bit 7 = the pad's second ID bit,
	MOVE.W	D2,D0			; 0 when a CD32 pad answered.)
	LSR.W	#1,D0
	AND.B	#$80,D0
	AND.B	#$7F,KEY+10(A3)
	OR.B	D0,KEY+10(A3)
	ENDC
	ENDC
	BTST	#1,D2			; Red = MSX trigger A.
	BNE.S	CD32NoRed
	BSET	#4,D1
CD32NoRed:
	BTST	#0,D2			; Blue = trigger B.
	BNE.S	CD32NoBlue
	BSET	#5,D1
CD32NoBlue:
	MOVE.B	CD32Old,D0
	MOVE.B	D2,CD32Old
	EOR.B	D2,D0			; The buttons that changed.
	CD32KEY	2,8,0			; Yellow = Space.
	CD32KEY	3,4,2			; Green = M.
	CD32KEY	6,6,5			; Play = F1.
	MOVE.B	D4,D2			; Port 1's pad: the same keys.
	MOVE.B	CD32Old1,D0
	MOVE.B	D2,CD32Old1
	EOR.B	D2,D0
	CD32KEY	2,8,0
	CD32KEY	3,4,2
	CD32KEY	6,6,5
	MOVE.L	CD32SvD3,D3
	MOVE.L	CD32SvD4,D4
CD32Done:
; (5.0) Joystick as Cursor Keys (Input menu, PrefJoyK): the joystick port
; presses the MSX keys, for games that only read the keyboard (S.T.G.):
; directions = the cursor keys, fire 1 = Space, fire 2 = M. Edges only, as
; CD32KEY, so the real keyboard still works; turned off, the held keys go
; up (everything reads as released).
JKKeys:	MOVEQ	#-1,D2
	TST.B	PrefJoyK
	BEQ.S	JKOff
	MOVE.B	D1,D2
	NOT.B	D2			; 0 = pressed, as CD32KEY wants.
JKOff:	MOVE.B	JKOld,D0
	MOVE.B	D2,JKOld
	EOR.B	D2,D0			; The ones that changed.
	BEQ	JKDone
	CD32KEY	0,8,5			; Up.
	CD32KEY	1,8,6			; Down.
	CD32KEY	2,8,4			; Left.
	CD32KEY	3,8,7			; Right.
	CD32KEY	4,8,0			; Fire 1 = Space.
	CD32KEY	5,4,2			; Fire 2 = M.
JKDone:
	TST.B	PrefAmiM		; (5.5) Mouse as MSX Mouse wins: the pad
	BNE.S	JMDone			; stays a joystick.
	TST.B	PrefPadM		; (5.4) Joystick as Mouse: the directions
	BEQ.S	JMDone			; move the mouse, fire 1 and 2 are its
	BSR	PadMouse		; buttons.
JMDone:
	IFD	JKTEST
	TST.L	KeyScrPtr
	BEQ.S	JKTHost
	ST	DATOJOY1(A3)
	ST	DATOJOY2(A3)
	RTS
JKTHost:
	ENDC
; ----

	TST.B	PrefAmiM		; (5.5) Mouse as MSX Mouse.
	BNE	AMMouse
	TST.B	LEEJOY2(A3)
	BNE	ESMOUSE

	NOT.B	D1
	MOVE.B	D1,DATOJOY1(A3)

; -----

	MOVE.W	$DFF00A,D0		; Puerto A.
	BSR	LEEJOY
	MOVE.B	D2,D1

	BTST	#6,$BFE001
	BNE.S	NOB1_F
	BSET	#4,D1
NOB1_F:
	MOVE.W	#$FF00,$DFF034
	NOP
	BTST	#0,$DFF016
	BNE.S	NOB2_F
	BSET	#5,D1
NOB2_F:
	MOVE.W	#$FF00,$DFF034
	NOP
	BTST	#2,$DFF016
	BNE.S	NOB2C_F
	BSET	#5,D1
NOB2C_F:
	BTST	#1,KEY+$E(A3)
	BNE.S	NOB2B_F
	BSET	#5,D1
NOB2B_F:
	MOVE.B	CD32Btn1,D0		; (4.1.1) A CD32 pad in the mouse port:
	BTST	#1,D0			; red = trigger A...
	BNE.S	NOCDR_F
	BSET	#4,D1
NOCDR_F:
	BTST	#0,D0			; ...blue = trigger B.
	BNE.S	NOCDB_F
	BSET	#5,D1
NOCDB_F:
	NOT.B	D1
	MOVE.B	D1,DATOJOY2(A3)
	RTS

	CNOP	0,8
ESMOUSE:
	BTST	#6,$BFE001
	BNE.S	NOB1_FB
	BSET	#4,D1
NOB1_FB:
	MOVE.W	#$FF00,$DFF034
	NOP
	BTST	#0,$DFF016
	BNE.S	NOB2_FB
	BSET	#5,D1
NOB2_FB:
	MOVE.W	#$FF00,$DFF034
	NOP
	BTST	#2,$DFF016
	BNE.S	NOB2C_FB
	BSET	#5,D1
NOB2C_FB:
	BTST	#1,KEY+$E(A3)
	BNE.S	NOB2B_FB
	BSET	#5,D1
NOB2B_FB:
	MOVE.B	CD32Btn1,D0		; (4.1.1) A CD32 pad in the mouse port:
	BTST	#1,D0			; red = trigger A...
	BNE.S	NOCDR_FB
	BSET	#4,D1
NOCDR_FB:
	BTST	#0,D0			; ...blue = trigger B.
	BNE.S	NOCDB_FB
	BSET	#5,D1
NOCDB_FB:
	NOT.B	D1
	MOVE.B	D1,DATOJOY1(A3)
	ST	DATOJOY2(A3)
	RTS

; (5.5) Mouse as MSX Mouse (Input menu, PrefAmiM): the Amiga mouse in the
; mouse port is an MSX mouse in MSX port 1 and the joystick port feeds MSX
; port 2 (Swap Joystick Ports: the other way; PMPort). Its
; counters' moves since the last frame go into the mouse's count, as the
; pad's do (PMStrobe hands them to the game); left button = pin 6, right =
; pin 7, as a joystick's triggers. The first frame only takes the counters.
; In: D1 = the joystick port, which goes to DATOJOY2. Uses D0, D1, D2.
	CNOP	0,4
AMMouse:
	NOT.B	D1
	MOVE.B	D1,DATOJOY2(A3)
	IFND	AMTEST
	MOVE.W	$DFF00A,D0		; JOY0DAT: Y counter high, X low.
	ELSE
	MOVE.W	AMFake,D0
	ENDC
	MOVE.W	AMOld,D2
	MOVE.W	D0,AMOld
	TST.B	AMInit
	BEQ.S	AMFirst
	MOVE.B	D0,D1
	SUB.B	D2,D1			; X move (8 bits, wraps).
	EXT.W	D1
	SUB.W	D1,PMAccX		; The count goes up to the left and up.
	LSR.W	#8,D0
	LSR.W	#8,D2
	SUB.B	D2,D0			; Y move.
	EXT.W	D0
	SUB.W	D0,PMAccY
	MOVE.W	PMAccX,D0
	BSR	PMClamp
	MOVE.W	D0,PMAccX
	MOVE.W	PMAccY,D0
	BSR	PMClamp
	MOVE.W	D0,PMAccY
	BRA.S	AMBtn
AMFirst:ST	AMInit
AMBtn:	MOVEQ	#0,D1
	BTST	#6,$BFE001		; Left button.
	BNE.S	AMnL
	BSET	#4,D1
AMnL:	MOVE.W	#$FF00,$DFF034
	NOP
	BTST	#2,$DFF016		; Right button.
	BNE.S	AMnR
	BSET	#5,D1
AMnR:
	IFD	AMTEST
	OR.B	AMFakeB,D1
	ENDC
	NOT.B	D1
	MOVE.B	D1,DATOJOY1(A3)		; The mouse's buttons.
	RTS

	IFD	AMTEST
; (5.5 test builds) A scripted run: the keypad moves a made-up JOY0DAT (3
; counts a frame: keypad 6 right, 4 left, 2 down, 8 up; 5 = left button),
; Mouse as MSX Mouse on, the joystick port idle.
AMTKeys:ST	PrefAmiM
	SF	AMFakeB
	MOVE.B	KEY+10(A3),D0
	NOT.B	D0
	BTST	#3,D0
	BEQ.S	AMTk1
	SUB.W	#$0300,AMFake		; 8: up.
AMTk1:	BTST	#1,D0
	BEQ.S	AMTk2
	ADDQ.B	#3,AMFake+1		; 6: right.
AMTk2:	BTST	#0,D0
	BEQ.S	AMTk3
	MOVE.B	#$10,AMFakeB		; 5: left button.
AMTk3:	MOVE.B	KEY+9(A3),D0
	NOT.B	D0
	BTST	#5,D0
	BEQ.S	AMTk4
	ADD.W	#$0300,AMFake		; 2: down.
AMTk4:	BTST	#7,D0
	BEQ.S	AMTk5
	SUBQ.B	#3,AMFake+1		; 4: left.
AMTk5:	MOVEQ	#0,D1
	BRA	AMMouse
	CNOP	0,2
AMFake:	DC.W	$1234
AMFakeB:DC.B	0
	EVEN
	ENDC

; (5.4) Joystick as Mouse (Input menu, PrefPadM): the pad's directions move
; an MSX mouse, for games that want one (MSX Legends). One pixel a frame
; at first, for fine pointing; held, it speeds up to 6 (PMRAMP frames).
; In: D1 = the pad (1 = pressed: 0 up, 1 down, 2 left, 3 right, 4/5 fire).
; Out: D1 without the directions (fire 1 and 2 are the mouse's left and
; right buttons, pins 6 and 7 as a joystick's triggers). Uses D0, D2.
PMRAMP=40
	CNOP	0,4
PadMouse:
	MOVE.B	D1,D0
	AND.B	#$0F,D0
	BNE.S	PMHeld
	CLR.W	PMHold			; Let go: slow again, no part pixel.
	CLR.L	PMQX
	RTS
PMHeld:	MOVE.W	PMHold,D2
	CMP.W	#PMRAMP,D2
	BCC.S	PMFull
	ADDQ.W	#1,PMHold
PMFull:	LSR.W	#1,D2
	ADDQ.W	#4,D2			; Quarter pixels this frame (4-24).
	BTST	#3,D1
	BEQ.S	PMnR
	ADD.W	D2,PMQX			; Right.
PMnR:	BTST	#2,D1
	BEQ.S	PMnL
	SUB.W	D2,PMQX			; Left.
PMnL:	BTST	#1,D1
	BEQ.S	PMnD
	ADD.W	D2,PMQY			; Down.
PMnD:	BTST	#0,D1
	BEQ.S	PMnU
	SUB.W	D2,PMQY			; Up.
PMnU:	MOVE.W	PMQX,D0			; Whole pixels into the mouse's count,
	ASR.W	#2,D0			; which goes up to the left and up (as
	MOVE.W	D0,D2			; an MSX mouse's); the part pixel stays.
	LSL.W	#2,D2
	SUB.W	D2,PMQX
	SUB.W	D0,PMAccX
	MOVE.W	PMQY,D0
	ASR.W	#2,D0
	MOVE.W	D0,D2
	LSL.W	#2,D2
	SUB.W	D2,PMQY
	SUB.W	D0,PMAccY
	MOVE.W	PMAccX,D0		; At most 64 waiting (a game that doesn't
	BSR.S	PMClamp			; read the mouse for a while).
	MOVE.W	D0,PMAccX
	MOVE.W	PMAccY,D0
	BSR.S	PMClamp
	MOVE.W	D0,PMAccY
	AND.B	#$F0,D1
	RTS
PMClamp:CMP.W	#64,D0
	BLE.S	PMClLo
	MOVEQ	#64,D0
PMClLo:	CMP.W	#-64,D0
	BGE.S	PMClX
	MOVEQ	#-64,D0
PMClX:	RTS

; The mouse's side of R#15 (SOUND15): each edge on its port's pin 8 puts
; the next nibble on pins 1-4 (R#14 bits 0-3): X high, X low, Y high, Y
; low, of the count since the last read (8 bits, two's complement). The
; first edge of a read takes the count. A read starts after 4 edges, a
; pause of PMGAP lines (the mouse's time-out) or a new frame. In: D2.b =
; R#15. Uses D1, A4. SOUND15 BRAs here and it BRAs back (a port
; handler: no BSR, A7 is the Restas table).
PMGAP=8
	CNOP	0,4
PMStrobe:
	MOVE.B	D2,D1
	AND.B	PMPin,D1
	CMP.B	PMLast,D1
	BEQ	PMStX			; Pin 8 didn't move.
	MOVE.B	D1,PMLast
	MOVE.B	CurLine+1(A3),D1	; Lines since the last edge.
	SUB.B	PMLine,D1
	MOVE.B	CurLine+1(A3),PMLine
	CMP.B	#PMGAP,D1
	BCC.S	PMStL
	TST.B	PMNew
	BNE.S	PMStL
	MOVE.B	PMPhase,D1
	BEQ.S	PMStL
	CMP.B	#4,D1
	BCC.S	PMStL
	ADDQ.B	#1,D1
	BRA.S	PMStN
PMStL:	SF	PMNew			; A new read: the count is taken.
	MOVE.B	PMAccX+1,PMLX
	MOVE.B	PMAccY+1,PMLY
	CLR.L	PMAccX
	MOVEQ	#1,D1
PMStN:	MOVE.B	D1,PMPhase
	LEA	PMLX,A4
	CMP.B	#3,D1
	BCS.S	PMStXY
	ADDQ.L	#1,A4			; (Edges 3 and 4: Y.)
PMStXY:	BTST	#0,D1
	BEQ.S	PMStLo
	MOVE.B	(A4),D1			; Edges 1 and 3: the high nibble.
	LSR.B	#4,D1
	BRA.S	PMStNb
PMStLo:	MOVE.B	(A4),D1
	AND.B	#$0F,D1
PMStNb:	MOVE.B	D1,PMNib
PMStX:	BRA	SND15J			; (Back to SOUND15.)

	IFD	PMTEST
; (5.4 test builds) A scripted run: the keypad is the pad (keypad 8 up,
; 2 down, 4 left, 6 right, 5 fire 1), Joystick as Mouse on, port 2 idle.
PMTKeys:ST	PrefPadM
	MOVEQ	#0,D1
	MOVE.B	KEY+10(A3),D0
	NOT.B	D0			; (1 = pressed)
	BTST	#3,D0
	BEQ.S	PMTk1
	BSET	#0,D1			; 8: up.
PMTk1:	BTST	#1,D0
	BEQ.S	PMTk2
	BSET	#3,D1			; 6: right.
PMTk2:	BTST	#0,D0
	BEQ.S	PMTk3
	BSET	#4,D1			; 5: fire 1.
PMTk3:	MOVE.B	KEY+9(A3),D0
	NOT.B	D0
	BTST	#5,D0
	BEQ.S	PMTk4
	BSET	#1,D1			; 2: down.
PMTk4:	BTST	#7,D0
	BEQ.S	PMTk5
	BSET	#2,D1			; 4: left.
PMTk5:	BSR	PadMouse
	NOT.B	D1
	MOVE.B	D1,DATOJOY1(A3)
	ST	DATOJOY2(A3)
	RTS
	ENDC

; -------------------------------
;	Lectura del Joystick.

;	Resultado en D2.b de la siguiente forma:
;	Bit 0=Derecha.
;	Bit 1=Izquierda.
;	Bit 2=Abajo.
;	Bit 3=Arriba.

	CNOP	0,8
LEEJOY:
	MOVE.W	D0,D1
	LSL.B	#2,D1
	AND.B	#$08,D1
	MOVE.B	D1,D2		; Derecha.

	LSR.W	#7,D1
	AND.B	#$04,D1
	OR.B	D1,D2		; Izquierda.

	MOVE.W	D0,D1
	LSR.W	#1,D1
	EOR.W	D1,D0

	MOVE.W	D0,D1
	LSL.B	#1,D1
	AND.B	#$02,D1
	OR.B	D1,D2		; Abajo.

	LSR.W	#8,D0
	AND.B	#$01,D0
	OR.B	D0,D2		; Arriba.
	RTS

	ENDC

; ***********************************************************



;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------


;	-------------------------
;	Emulaci�n de MSX2 Sprits.
;	-------------------------


SIZSPR=(8)
;NEXSPR=(8*256*2)+32
LINSPR=8*2


SPR2PMAC:MACRO
	ADD.W	D5,A3			; Siguiente l�nea Y de Pantalla.
	DBF	D1,SPR2PBUC0		; Siguiente l�nea Y de Sprit.
	DBF	D0,SPR2PBUC		; Siguiente Sprit.
	MOVE.L	SPR2_Pila(PC),SP
	RTS
	CNOP	0,8
	ENDM


	CNOP	0,8
IMPSPR2:
;;	LEA	BUFERSPR2(PC),A5
;;	LEA	SPRIT0+16,A6

	IFD	TURBOR
	TST.B	MCBOn			; (turbo R) A SCREEN 4/5/3 frame: the
	BEQ.S	IMPSPR2o		; lines above the SCREEN 3 band only.
	JMP	MCBSp2
IMPSPR2o:
	ENDC
	TST.B	BandOn			; Multiplexed sprites: by bands.
	BEQ.S	IMPSPR2n
	TST.W	BandN
	BEQ.S	IMPSPR2n
	JMP	IMPSPR2B
IMPSPR2n:
	SF	BandPass
IMPSPR2m:				; (MCBSp2: BandPass set.)
	LEA	SPR2TABLA(PC),A1
	LEA	REGS,A3
; ---
	MOVE.W	DVDP5(A3),D1		; Coordenadas Sprites.
	TST.B	DirPrefs+$64
	BEQ.S	NoBase20
	MOVE.W	AntVDP5(PC),D1		; *.*
NoBase20:
	AND.W	#$03FC,D1
	MULU	#$80,D1
	MOVE.L	SprVB,A4		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	D1,A4
	LEA	-512(A4),A0
IMPSPR2c:				; (IMPSPR2B: A4/A0 = a band snapshot.)
	MOVE.L	A4,A3
; ---
	MOVE.B	#216,D6
	MOVEQ	#32-1,D5		; 32 Sprits a imprimir.
SPR2PBUC1:
	CMP.B	(A3),D6
	ADDQ	#4,A3
	DBEQ	D5,SPR2PBUC1
; ---
	MOVEQ	#32-2,D0		; 32 Sprits a imprimir.
	SUB.W	D5,D0
	MOVE.W	D0,([NUMSPR2])
	BMI	SPR2RET
; ---
	MOVE.B	REGS+VDPLINY,D7
	TST.B	DirPrefs+$64
	BEQ.S	NoBase21
	MOVE.B	AntLinY(PC),D7		; *.*
NoBase21:
	TST.B	BandPass		; By bands: the band's own R#23.
	BEQ.S	NoBandLinY
	MOVE.B	BandLinYCur,D7
NoBandLinY:
; ---
	MOVE.L	REGS+PVDP6,D6
	TST.B	DirPrefs+$64
	BEQ.S	NoBase22
	MOVE.L	AntPVDP6(PC),D6		; *.*
NoBase22:
	TST.B	BandPass		; (5.2) By bands: the band's R#6.
	BEQ.S	NoBandPat
	MOVE.L	BandPatCur,D6
NoBandPat:
	ADD.L	SprVB,D6		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	#16,D6			; Sprites en formato Amiga.
; ---
	MOVE.W	#LINSPR,D5

	MOVEQ	#0,D2
	MOVEQ	#0,D4

	SF	MagPass
	BTST	#0,REGS+DVDP1		; (4.6) R#1 MAG: cut into 16x16 sprites.
	BNE	SprMagGo
	MOVE.L	SP,SPR2_Pila

; ---------------------------------------
	LEA	SPR2_16b(PC),SP
	TST.B	BandPass
	BEQ.S	SprBandN16
	LEA	SPR2_16Xb(PC),SP	; (Bands: lines clipped to the band.)
SprBandN16:
	CLR.W	SprECOff		; First colour line: (A0)...
	MOVE.W	#16,SprNL
	BTST	#1,REGS+DVDP1		; Mira si es imprimir spr de 8*8 o 16*16
	BEQ.S	SprBandSiz
	TST.B	BandLater		; (Buffer flag: first band only.)
	BNE.S	EsModoSPR16
	SF	-4(A5)			; 16*16.
	BRA.S	EsModoSPR16
SprBandSiz:
	TST.B	BandLater
	BNE.S	SprBandS8
	ST	-4(A5)			; Datos de bufer para 8*8 o 16*16
SprBandS8:
	LEA	SPR2_8b(PC),SP
	TST.B	BandPass
	BEQ.S	SprBandN8
	LEA	SPR2_8Xb(PC),SP
SprBandN8:
	SUB.L	#16,D6			; Sprites en formato Amiga.
	SUBQ.W	#8,A0
	MOVE.W	#8,SprECOff		; ...or 8(A0) with 8*8 sprites.
	MOVE.W	#8,SprNL
EsModoSPR16:
; ---------------------------------------

;;	MOVEQ	#32-1,D0		; 32 Sprits a imprimir.
SPR2PBUC:
	MOVE.L	A6,A3
	MOVEQ	#15,D1
	ADD.B	(A4)+,D1

	SUB.B	D7,D1

	CMP.W	#224+15,D1	; (Sin Oversan es '212+15')
	BLT.S	SPRPCON1
SPR2Skip:
	ADDQ.W	#3,A4
	ADD.W	#16,A0
	SUBQ.W	#1,([NUMSPR2])
	DBF	D0,SPR2PBUC		; Siguiente Sprit.
	MOVE.L	SPR2_Pila(PC),SP
	RTS

	CNOP	0,8
SPRPCON1:
	TST.B	BandPass		; Band: only sprites with lines in
	BEQ.S	SprBandOK		; [BandLo, BandHi), clipped by the
	MOVE.W	D1,D3			; X line loops (SprD1Hi/Lo: values
	SUB.W	#14,D3			; of the line counter D1 to draw).
	CMP.W	BandHi(PC),D3		; First line >= the band's end.
	BGE.S	SPR2Skip
	ADD.W	SprNL(PC),D3
	CMP.W	BandLo(PC),D3		; Last line < the band's start.
	BLE.S	SPR2Skip
	MOVE.W	D3,D2
	SUBQ.W	#1,D2
	SUB.W	BandLo(PC),D2
	MOVE.W	D2,SprD1Hi
	SUB.W	BandHi(PC),D3
	MOVE.W	D3,SprD1Lo
	MOVEQ	#0,D2
SprBandOK:
	LSL.W	#4,D1		; Coordenada Y.
	ADD.W	D1,A3


	MOVE.B	(A4)+,D4	; Coordenada X.
	MOVE.W	SprECOff(PC),D1
	BTST	#7,(A0,D1.W)		; EC: X - 32.
	BNE	SprECFst
SprECx:
	LEA	(TABCORX.W,PC,D4.W*8),A2
	MOVE.L	(A2)+,A1
	ADD.W	(A2)+,A3
	MOVE.W	(A2)+,D4
SprECd:
	MOVE.L	A1,(A5)+	; Tabla de punteros a usar.
	MOVE.L	A3,(A5)+	; Dir. Chip a copiar Gfx.


;	MOVE.L	GFXSPR,A2	; Sprites en formato Amiga.
;	MOVE.B	(A4)+,D1
;	AND.W	#$00FC,D1
;	MULU	#(18),D1
;	ADD.L	D1,A2
;
;	TST.B	-3(A2)
;	BEQ.S	SPRNOSUM
;	ADD.W	#$1200,A2
;SPRNOSUM:

	JMP	SPR2_16-SPR2_16b(A7)	; Sprits de 16*16 o 8*8.
; ---
; (4.6) One X per sprite here, so EC comes from the first line with dots, not
; the first line: a blank line's EC moves nothing (DEVA's hero has colour FFh
; on the empty rows over his head). A sprite that mixes EC on lines with dots
; is still drawn whole at one X.
SprECFst:
	LEA	(A0,D1.W),A1		; The colour lines.
	MOVEQ	#0,D3
	MOVE.B	(A4),D3			; Pattern.
	MOVE.L	D6,A2
	CMP.W	#16,SprNL
	BNE.S	SprEF8
	TST.B	MagPass			; (4.6) A slot number here (SprMagBuild).
	BEQ.S	SprEFn
	MOVE.W	(A4),D3
	LSL.W	#5,D3
	BRA.S	SprEFa
SprEFn:	AND.W	#$FC,D3
	LSL.W	#3,D3
SprEFa:	ADD.W	D3,A2
	MOVEQ	#16-1,D3
SprEF16:
	MOVE.B	-16(A2),D1
	OR.B	(A2)+,D1
	BNE.S	SprEFd
	ADDQ.W	#1,A1
	DBF	D3,SprEF16
	BRA.S	SprEC
SprEF8:	LSL.W	#3,D3
	ADD.W	D3,A2
	MOVEQ	#8-1,D3
SprEF8L:
	TST.B	(A2)+
	BNE.S	SprEFd
	ADDQ.W	#1,A1
	DBF	D3,SprEF8L
	BRA.S	SprEC
SprEFd:	TST.B	(A1)
	BPL	SprECx
SprEC:	SUB.W	#32,D4
	BCC.S	SprECx			; X 32-255: X - 32 as usual.
	CMP.W	#-16,D4			; Off the left edge: not drawn
	BLE.S	SprECskip		; (Lilly's Saga's curtains).
	LEA	TABCORX(PC),A2		; Partly: at X=0, pattern shifted
	MOVE.L	(A2)+,A1		; left by the rest.
	ADD.W	(A2)+,A3
	MOVEQ	#16,D1
	SUB.W	D4,D1
	MOVE.W	D1,D4
	BRA.S	SprECd
SprECskip:
	MOVEQ	#0,D4
	ADDQ.W	#2,A4			; Pattern, unused byte.
	ADD.W	#16,A0			; Its colour lines.
	SUBQ.W	#1,([NUMSPR2])
	DBF	D0,SPR2PBUC		; Siguiente Sprit.
	MOVE.L	SPR2_Pila(PC),SP
	RTS
SprECOff:	DC.W	0
		CNOP	0,4
SprLastP6:	DC.L	-1		; R#6 table last converted (TRANSSPR).
; ---
	CNOP	0,8
SPR2PBUC0:
	JMP	(A7)
; ---
	CNOP	0,8
SPR2_16:
	MOVE.L	D6,A2			; Sprits en VRAM
	MOVE.B	(A4)+,D1
	AND.W	#$00FC,D1
	LSL.W	#3,D1
	ADD.W	D1,A2

	ADDQ	#1,A4

	NOP

	MOVEQ	#16-1,D1		; 16 Lineas Y de 1 sprit a imprimir.
SPR2_16b:
	MOVEQ	#0,D3
	MOVE.W	-16(A2),D3		; 1 linea GFX sprit.
	MOVE.B	(A2)+,D3		; 1 linea GFX sprit.
	LSL.L	D4,D3			; Rota a su coordenada X.
	MOVE.B	(A0)+,D2		; N� de color.
	MOVE.B	D2,(A5)+
	JMP	([A1,D2.W*4])		; Salto a impresi�n.
; ---
	CNOP	0,8
SPR2RET:RTS

; ---
	CNOP	0,8
SPR2_8:
	MOVE.L	D6,A2			; Sprits en VRAM
	MOVE.B	(A4)+,D1
	AND.W	#$00FF,D1
	LSL.W	#3,D1
	ADD.W	D1,A2

	ADDQ	#1,A4

	ADDQ	#8,A0

	MOVEQ	#8-1,D1			; 8 Lineas Y de 1 sprit a imprimir.
SPR2_8b:
	MOVEQ	#0,D3
	MOVE.B	(A2)+,D3
	LSL.W	#8,D3
	LSL.L	D4,D3			; Rota a su coordenada X.
	MOVE.B	(A0)+,D2		; N� de color.
	MOVE.B	D2,(A5)+
	JMP	([A1,D2.W*4])		; Salto a impresi�n.
; --------------------------------------------
; Band copies (IMPSPR2B): lines outside the band get colour 0 (nothing drawn,
; nothing for CLEARSPR2 to clear).
	CNOP	0,8
SPR2_16X:
	MOVE.L	D6,A2
	MOVE.B	(A4)+,D1
	AND.W	#$00FC,D1
	LSL.W	#3,D1
	ADD.W	D1,A2

	ADDQ	#1,A4

	NOP

	MOVEQ	#16-1,D1
SPR2_16Xb:
	MOVEQ	#0,D3
	MOVE.W	-16(A2),D3
	MOVE.B	(A2)+,D3
	LSL.L	D4,D3
	MOVE.B	(A0)+,D2
	CMP.W	SprD1Hi(PC),D1
	BGT.S	SPR2_16Xz
	CMP.W	SprD1Lo(PC),D1
	BGE.S	SPR2_16Xd
SPR2_16Xz:
	MOVEQ	#0,D2
SPR2_16Xd:
	MOVE.B	D2,(A5)+
	JMP	([A1,D2.W*4])
	CNOP	0,8
SPR2_8X:
	MOVE.L	D6,A2
	MOVE.B	(A4)+,D1
	AND.W	#$00FF,D1
	LSL.W	#3,D1
	ADD.W	D1,A2

	ADDQ	#1,A4

	ADDQ	#8,A0

	MOVEQ	#8-1,D1
SPR2_8Xb:
	MOVEQ	#0,D3
	MOVE.B	(A2)+,D3
	LSL.W	#8,D3
	LSL.L	D4,D3
	MOVE.B	(A0)+,D2
	CMP.W	SprD1Hi(PC),D1
	BGT.S	SPR2_8Xz
	CMP.W	SprD1Lo(PC),D1
	BGE.S	SPR2_8Xd
SPR2_8Xz:
	MOVEQ	#0,D2
SPR2_8Xd:
	MOVE.B	D2,(A5)+
	JMP	([A1,D2.W*4])
	IFNE	(SPR2_16X-SPR2_16Xb)-(SPR2_16-SPR2_16b)
	FAIL	"SPR2_16X entry"
	ENDC
	IFNE	(SPR2_8X-SPR2_8Xb)-(SPR2_8-SPR2_8b)
	FAIL	"SPR2_8X entry"
	ENDC
	IFNE	(SPR2_8-SPR2_8b)-(SPR2_16-SPR2_16b)
	FAIL	"SPR2_8 entry"
	ENDC
; (4.6) R#1 MAG in sprite mode 2: SprMagBuild cuts each sprite into 16x16 ones
; whose last two attribute bytes hold a slot of MagPat, so these two read that
; instead of a pattern number.
	CNOP	0,8
SPR2_M16:
	MOVE.L	D6,A2
	MOVE.W	(A4)+,D1
	LSL.W	#5,D1
	ADD.W	D1,A2
	NOP
	NOP
	NOP
	NOP
	MOVEQ	#16-1,D1
SPR2_M16b:
	MOVEQ	#0,D3
	MOVE.W	-16(A2),D3
	MOVE.B	(A2)+,D3
	LSL.L	D4,D3
	MOVE.B	(A0)+,D2
	MOVE.B	D2,(A5)+
	JMP	([A1,D2.W*4])
	CNOP	0,8
SPR2_M16X:
	MOVE.L	D6,A2
	MOVE.W	(A4)+,D1
	LSL.W	#5,D1
	ADD.W	D1,A2
	NOP
	NOP
	NOP
	NOP
	MOVEQ	#16-1,D1
SPR2_M16Xb:
	MOVEQ	#0,D3
	MOVE.W	-16(A2),D3
	MOVE.B	(A2)+,D3
	LSL.L	D4,D3
	MOVE.B	(A0)+,D2
	CMP.W	SprD1Hi(PC),D1
	BGT.S	SPR2_M16Xz
	CMP.W	SprD1Lo(PC),D1
	BGE.S	SPR2_M16Xd
SPR2_M16Xz:
	MOVEQ	#0,D2
SPR2_M16Xd:
	MOVE.B	D2,(A5)+
	JMP	([A1,D2.W*4])
	IFNE	(SPR2_M16-SPR2_M16b)-(SPR2_16-SPR2_16b)
	FAIL	"SPR2_M16 entry"
	ENDC
	IFNE	(SPR2_M16X-SPR2_M16Xb)-(SPR2_16-SPR2_16b)
	FAIL	"SPR2_M16X entry"
	ENDC

; The tables are in place for IMPSPR2's loop: every record of CLEARSPR2's list
; is a 16-line one here (8 + 16 bytes), with either sprite size.
SprMagGo:
	JSR	SprMagBuild
	MOVE.W	D0,([NUMSPR2])
	BMI	SPR2RET
	ST	MagPass
	MOVE.L	SP,SPR2_Pila
	LEA	SPR2_M16b(PC),SP
	TST.B	BandPass
	BEQ.S	SprMagN
	LEA	SPR2_M16Xb(PC),SP
SprMagN:
	CLR.W	SprECOff
	MOVE.W	#16,SprNL
	TST.B	BandLater
	BNE	SPR2PBUC
	SF	-4(A5)
	BRA	SPR2PBUC

; The overlay core draws 16 dots by 16 lines a sprite, so a magnified sprite is
; drawn as 16x16 sprites made here: four for a 16x16 sprite (32x32 on screen), in
; the order top left, top right, bottom left, bottom right, one for an 8x8 sprite
; (16x16 on screen). Each has its own attributes (Y, X, slot word), 16 colour
; lines and a 32-byte slot of doubled dots; a quarter with no dots is left out.
; In: A4 attributes, A0 colours, D6 pattern table + 16, D0 sprites - 1, A5 list.
; Out: A4/A0/D6 = the new tables, D0 = their sprites - 1. Keeps all but
; D0-D3. The new ones never exceed what the list has room for.
SprMagBuild:
	MOVEM.L	D4-D5/D7/A1-A3/A5-A6,-(SP)
	MOVE.L	A5,D1
	SUB.L	#BUFERSPR2,D1		; Records already in this list...
	CMP.L	#SPRBUFN*24,D1
	BCS.S	SMBList
	SUB.L	#BUFERSPR2b-BUFERSPR2,D1
SMBList:
	NEG.L	D1
	ADD.L	#SPRBUFN*24,D1
	DIVU	#24,D1			; ...and the room left.
	CMP.W	#MAGMAX,D1
	BLS.S	SMBRoom
	MOVE.W	#MAGMAX,D1
SMBRoom:
	MOVE.W	D1,MagRoom
	MOVEQ	#0,D7			; New sprites so far.
	MOVE.W	D0,D5
	SUB.L	#16,D6
	LEA	MagAttr,A1
	LEA	MagCol,A2
	LEA	MagPat,A3
SMBSpr:
	MOVEQ	#0,D1
	MOVE.B	2(A4),D1
	BTST	#1,REGS+DVDP1
	BEQ.S	SMBPat
	AND.W	#$FC,D1
SMBPat:	LSL.W	#3,D1
	MOVE.L	D6,A6
	ADD.W	D1,A6
	MOVE.L	A0,A5
	MOVE.B	(A4),D2			; Y
	MOVEQ	#0,D3
	MOVE.B	1(A4),D3		; X
	BSR.S	SMBQuad
	BTST	#1,REGS+DVDP1
	BEQ.S	SMBNext
	ADD.W	#16,A6			; Top right: the right column of dots.
	ADD.W	#16,D3
	BSR.S	SMBQuad
	SUB.W	#16-8,A6		; Bottom left.
	ADDQ.W	#8,A5
	ADD.B	#16,D2
	SUB.W	#16,D3
	BSR.S	SMBQuad
	ADD.W	#16,A6			; Bottom right.
	ADD.W	#16,D3
	BSR.S	SMBQuad
SMBNext:
	ADDQ.W	#4,A4
	ADD.W	#16,A0
	DBF	D5,SMBSpr
	MOVE.W	D7,D0
	SUBQ.W	#1,D0
	MOVEM.L	(SP)+,D4-D5/D7/A1-A3/A5-A6
	LEA	MagAttr,A4
	LEA	MagCol,A0
	MOVE.L	#MagPat+16,D6
	RTS
; One new sprite: A6 = 8 pattern bytes, A5 = 8 colour lines, D2 = Y, D3.W = X
; (256-271 for the right half of a sprite at X 240-255). A1-A3 and D7 move on.
SMBQuad:
	CMP.W	MagRoom,D7
	BCC.S	SMBQx
	MOVE.L	(A6),D1
	OR.L	4(A6),D1
	BEQ.S	SMBQx
	MOVEQ	#-1,D4			; Colour mask.
	MOVE.W	D3,D0
	CMP.W	#256,D0
	BCS.S	SMBQa
	MOVEQ	#-1,D1			; Off the right edge, unless EC: the
SMBQe:	ADDQ.W	#1,D1			; first line with dots tells (as
	TST.B	(A6,D1.W)		; IMPSPR2), and X then has room for it.
	BEQ.S	SMBQe
	TST.B	(A5,D1.W)
	BPL.S	SMBQx
	SUB.W	#32,D0
	MOVEQ	#$7F,D4
SMBQa:	MOVE.B	D2,(A1)+
	MOVE.B	D0,(A1)+
	MOVE.W	D7,(A1)+
	ADDQ.W	#1,D7
	MOVEQ	#8-1,D0
SMBQc:	MOVE.B	(A5)+,D1
	AND.B	D4,D1
	TST.B	(A6)+			; A line with no dots: nothing to draw or
	BNE.S	SMBQd			; clear (chip RAM time), only its EC stays.
	AND.B	#$80,D1
SMBQd:	MOVE.B	D1,(A2)+
	MOVE.B	D1,(A2)+
	DBF	D0,SMBQc
	SUBQ.W	#8,A5
	SUBQ.W	#8,A6
	MOVEQ	#8-1,D0
SMBQp:	MOVEQ	#0,D1
	MOVE.B	(A6)+,D1
	MOVE.W	(SCDbl.L,D1.W*2),D1
	MOVE.B	D1,16(A3)		; Right column: two lines...
	MOVE.B	D1,17(A3)
	LSR.W	#8,D1
	MOVE.B	D1,(A3)+		; ...and the left one.
	MOVE.B	D1,(A3)+
	DBF	D0,SMBQp
	SUBQ.W	#8,A6
	ADD.W	#16,A3
SMBQx:	RTS

MagRoom:	DC.W	0
MagPass:	DC.B	0		; Drawing from SprMagBuild's tables.
		EVEN
SprNL:		DC.W	16		; Lines of a sprite (16 or 8).
SprD1Hi:	DC.W	0
SprD1Lo:	DC.W	0
BandLo:		DC.W	0		; Band being drawn (IMPSPR2B).
BandHi:		DC.W	0
; --------------------------------------------

; --------------------------------------------
	CNOP	0,8
CreaCoorSprits:
	MOVE.W	#INISPR2*$100+$50,Sprit0
	MOVE.W	#FINSPR2*$100+$02,Sprit0+8

	MOVE.W	#INISPR2*$100+$50,Sprit1
	MOVE.W	#FINSPR2*$100+$82,Sprit1+8

	MOVE.W	#INISPR2*$100+$70,Sprit2
	MOVE.W	#FINSPR2*$100+$02,Sprit2+8

	MOVE.W	#INISPR2*$100+$70,Sprit3
	MOVE.W	#FINSPR2*$100+$82,Sprit3+8

	MOVE.W	#INISPR2*$100+$90,Sprit4
	MOVE.W	#FINSPR2*$100+$02,Sprit4+8

	MOVE.W	#INISPR2*$100+$90,Sprit5
	MOVE.W	#FINSPR2*$100+$82,Sprit5+8

	MOVE.W	#INISPR2*$100+$B0,Sprit6
	MOVE.W	#FINSPR2*$100+$02,Sprit6+8

	MOVE.W	#INISPR2*$100+$B0,Sprit7
	MOVE.W	#FINSPR2*$100+$82,Sprit7+8


	MOVE.W	#INISPR2*$100+$50,Sprit0b
	MOVE.W	#FINSPR2*$100+$02,Sprit0b+8

	MOVE.W	#INISPR2*$100+$50,Sprit1b
	MOVE.W	#FINSPR2*$100+$82,Sprit1b+8

	MOVE.W	#INISPR2*$100+$70,Sprit2b
	MOVE.W	#FINSPR2*$100+$02,Sprit2b+8

	MOVE.W	#INISPR2*$100+$70,Sprit3b
	MOVE.W	#FINSPR2*$100+$82,Sprit3b+8

	MOVE.W	#INISPR2*$100+$90,Sprit4b
	MOVE.W	#FINSPR2*$100+$02,Sprit4b+8

	MOVE.W	#INISPR2*$100+$90,Sprit5b
	MOVE.W	#FINSPR2*$100+$82,Sprit5b+8

	MOVE.W	#INISPR2*$100+$B0,Sprit6b
	MOVE.W	#FINSPR2*$100+$02,Sprit6b+8

	MOVE.W	#INISPR2*$100+$B0,Sprit7b
	MOVE.W	#FINSPR2*$100+$82,Sprit7b+8
	RTS
; --------------------------------------------

; --------------------------------------------
	CNOP	0,8
CREATABCORX:
	LEA	TABCORX,A5
	MOVEQ	#0,D0
	MOVE.W	#256-1,D7
CRTACORXBUC:
	MOVE.L	D0,D4
	DIVU	#64,D4
	MOVE.W	D4,D6
	MULU	#OTRSPR,D6

	LEA	SPR2TABLA(PC),A1
	CLR.W	D4
	SWAP	D4
	CMP.W	#48,D4
	BLT.S	SPRCON0
	LEA	SPR2TABLA2(PC),A1
SPRCON0:
	MOVE.L	A1,(A5)+
	DIVU	#16,D4
	LSL.W	#1,D4
	ADD.W	D4,D6
	MOVE.W	D6,(A5)+
	SWAP	D4
	MOVE.W	#16,D1
	SUB.W	D4,D1
	MOVE.W	D1,(A5)+

	ADDQ.B	#1,D0
	DBF	D7,CRTACORXBUC
	RTS
; ---
	CNOP	0,8
AntVDP5:	DC.W	0	; Coordenadas de los Sprites.
AntPVDP6:	DC.L	0	; Gr�ficos de los Sprites.
AntLinY:	DC.B	0	; Scroll por Hardware.
; ---
	CNOP	0,8
SPRA0:
SPRB0:
SPRC0:
SPRD0:
	SPR2PMAC
SPRA1:
	OR.L	D3,(A3)
	NOT.L	D3
	AND.L	D3,(SIZSPR)(A3)
	AND.L	D3,(NEXSPR)(A3)
	AND.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRA2:
	OR.L	D3,(SIZSPR)(A3)
	NOT.L	D3
	AND.L	D3,(A3)
	AND.L	D3,(NEXSPR)(A3)
	AND.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRA3:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(A3)
	NOT.L	D3
	AND.L	D3,(NEXSPR)(A3)
	AND.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRA4:
	OR.L	D3,(NEXSPR)(A3)
	NOT.L	D3
	AND.L	D3,(A3)
	AND.L	D3,(SIZSPR)(A3)
	AND.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRA5:
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(A3)
	NOT.L	D3
	AND.L	D3,(SIZSPR)(A3)
	AND.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRA6:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR)(A3)
	NOT.L	D3
	AND.L	D3,(A3)
	AND.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRA7:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(A3)
	NOT.L	D3
	AND.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRA8:
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	NOT.L	D3
	AND.L	D3,(A3)
	AND.L	D3,(SIZSPR)(A3)
	AND.L	D3,(NEXSPR)(A3)
	SPR2PMAC
SPRA9:
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	OR.L	D3,(A3)
	NOT.L	D3
	AND.L	D3,(SIZSPR)(A3)
	AND.L	D3,(NEXSPR)(A3)
	SPR2PMAC
SPRAA:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	NOT.L	D3
	AND.L	D3,(A3)
	AND.L	D3,(NEXSPR)(A3)
	SPR2PMAC
SPRAB:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	OR.L	D3,(A3)
	NOT.L	D3
	AND.L	D3,(NEXSPR)(A3)
	SPR2PMAC
SPRAC:
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	NOT.L	D3
	AND.L	D3,(A3)
	AND.L	D3,(SIZSPR)(A3)
	SPR2PMAC
SPRAD:
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	OR.L	D3,(A3)
	NOT.L	D3
	AND.L	D3,(SIZSPR)(A3)
	SPR2PMAC
SPRAE:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	NOT.L	D3
	AND.L	D3,(A3)
	SPR2PMAC
SPRAF:
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(A3)
	SPR2PMAC
; ---
SPRB1:
	OR.L	D3,(A3)
	SPR2PMAC
SPRB2:
	OR.L	D3,(SIZSPR)(A3)
	SPR2PMAC
SPRB3:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(A3)
	SPR2PMAC
SPRB4:
	OR.L	D3,(NEXSPR)(A3)
	SPR2PMAC
SPRB5:
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(A3)
	SPR2PMAC
SPRB6:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR)(A3)
	SPR2PMAC
SPRB7:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(A3)
	SPR2PMAC
SPRB8:
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRB9:
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	OR.L	D3,(A3)
	SPR2PMAC
SPRBA:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRBB:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	OR.L	D3,(A3)
	SPR2PMAC
SPRBC:
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRBD:
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	OR.L	D3,(A3)
	SPR2PMAC
SPRBE:
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	SPR2PMAC
SPRBF:
	OR.L	D3,(NEXSPR+SIZSPR)(A3)
	OR.L	D3,(NEXSPR)(A3)
	OR.L	D3,(SIZSPR)(A3)
	OR.L	D3,(A3)
	SPR2PMAC
; ---

; ---
SPRC1:
	SWAP	D3
	OR.W	D3,(A3)
	NOT.W	D3
	AND.W	D3,(SIZSPR)(A3)
	AND.W	D3,(NEXSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(SIZSPR)+(RESSPR)(A3)
	AND.W	D3,(NEXSPR)+(RESSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRC2:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	NOT.W	D3
	AND.W	D3,(A3)
	AND.W	D3,(NEXSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(RESSPR)(A3)
	AND.W	D3,(NEXSPR)+(RESSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRC3:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(A3)
	NOT.W	D3
	AND.W	D3,(NEXSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(NEXSPR)+(RESSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRC4:
	SWAP	D3
	OR.W	D3,(NEXSPR)(A3)
	NOT.W	D3
	AND.W	D3,(A3)
	AND.W	D3,(SIZSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(RESSPR)(A3)
	AND.W	D3,(SIZSPR)+(RESSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRC5:
	SWAP	D3
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(A3)
	NOT.W	D3
	AND.W	D3,(SIZSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(SIZSPR)+(RESSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRC6:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR)(A3)
	NOT.W	D3
	AND.W	D3,(A3)
	AND.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(RESSPR)(A3)
	AND.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRC7:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(A3)
	NOT.W	D3
	AND.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRC8:
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	NOT.W	D3
	AND.W	D3,(A3)
	AND.W	D3,(SIZSPR)(A3)
	AND.W	D3,(NEXSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(RESSPR)(A3)
	AND.W	D3,(SIZSPR)+(RESSPR)(A3)
	AND.W	D3,(NEXSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRC9:
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	OR.W	D3,(A3)
	NOT.W	D3
	AND.W	D3,(SIZSPR)(A3)
	AND.W	D3,(NEXSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(SIZSPR)+(RESSPR)(A3)
	AND.W	D3,(NEXSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRCA:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	NOT.W	D3
	AND.W	D3,(A3)
	AND.W	D3,(NEXSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(RESSPR)(A3)
	AND.W	D3,(NEXSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRCB:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	OR.W	D3,(A3)
	NOT.W	D3
	AND.W	D3,(NEXSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(NEXSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRCC:
	SWAP	D3
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	NOT.W	D3
	AND.W	D3,(A3)
	AND.W	D3,(SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(RESSPR)(A3)
	AND.W	D3,(SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRCD:
	SWAP	D3
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	OR.W	D3,(A3)
	NOT.W	D3
	AND.W	D3,(SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRCE:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	NOT.W	D3
	AND.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	NOT.W	D3
	AND.W	D3,(RESSPR)(A3)
	SPR2PMAC
SPRCF:
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
; ---
SPRD1:
	SWAP	D3
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
SPRD2:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRD3:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
SPRD4:
	SWAP	D3
	OR.W	D3,(NEXSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRD5:
	SWAP	D3
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
SPRD6:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRD7:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
SPRD8:
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRD9:
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
SPRDA:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRDB:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
SPRDC:
	SWAP	D3
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRDD:
	SWAP	D3
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
SPRDE:
	SWAP	D3
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	SWAP	D3
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPR2PMAC
SPRDF:
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)(A3)
	OR.W	D3,(NEXSPR)(A3)
	OR.W	D3,(SIZSPR)(A3)
	OR.W	D3,(A3)
	SWAP	D3
	OR.W	D3,(NEXSPR+SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(NEXSPR)+(RESSPR)(A3)
	OR.W	D3,(SIZSPR)+(RESSPR)(A3)
	OR.W	D3,(RESSPR)(A3)
	SPR2PMAC
; ---



	CNOP	0,8
SPR2TABLA:
	REPT	8+8
	DC.L	SPRB0,SPRB1,SPRB2,SPRB3,SPRB4,SPRB5,SPRB6,SPRB7
	DC.L	SPRB8,SPRB9,SPRBA,SPRBB,SPRBC,SPRBD,SPRBE,SPRBF
	ENDR
;	REPT	8
;	DC.L	SPRA0,SPRA1,SPRA2,SPRA3,SPRA4,SPRA5,SPRA6,SPRA7
;	DC.L	SPRA8,SPRA9,SPRAA,SPRAB,SPRAC,SPRAD,SPRAE,SPRAF
;	ENDR
SPC2TABLA:
	REPT	16
	DC.L	SPCA0,SPCA1,SPCA2,SPCA3,SPCA4,SPCA5,SPCA6,SPCA7
	DC.L	SPCA8,SPCA9,SPCAA,SPCAB,SPCAC,SPCAD,SPCAE,SPCAF
	ENDR

; ---

SPR2TABLA2:
	REPT	8+8
	DC.L	SPRD0,SPRD1,SPRD2,SPRD3,SPRD4,SPRD5,SPRD6,SPRD7
	DC.L	SPRD8,SPRD9,SPRDA,SPRDB,SPRDC,SPRDD,SPRDE,SPRDF
	ENDR
;	REPT	8
;	DC.L	SPRC0,SPRC1,SPRC2,SPRC3,SPRC4,SPRC5,SPRC6,SPRC7
;	DC.L	SPRC8,SPRC9,SPRCA,SPRCB,SPRCC,SPRCD,SPRCE,SPRCF
;	ENDR
SPC2TABLA2:
	REPT	16
	DC.L	SPCB0,SPCB1,SPCB2,SPCB3,SPCB4,SPCB5,SPCB6,SPCB7
	DC.L	SPCB8,SPCB9,SPCBA,SPCBB,SPCBC,SPCBD,SPCBE,SPCBF
	ENDR


	CNOP	0,8
SPR2_Pila:DC.L	0
	CNOP	0,8
TABCORX:
	DS.B	(260*8)
	DC.L	0

;  *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*


;	-----------------------
;	Borrado de MSX2 Sprits.
;	-----------------------

SPC2PMAC:MACRO
	ADD.W	D5,A3			; Siguiente l�nea Y de Pantalla.
	DBF	D1,SPC2PBUC0		; Siguiente l�nea Y de Sprit.
	DBF	D0,SPC2PBUC		; Siguiente Sprit.
	RTS
	CNOP	0,8
	ENDM


	CNOP	0,8
CLEARSPR2:
;;	LEA	BUFERSPR2-2(PC),A0

	MOVE.W	#LINSPR,D5
	MOVE.W	#$0100,D2

;;	MOVEQ	#32-1,D0		; 32 Sprits a imprimir.
	MOVE.W	(A0),D0
	BMI.S	SPC2RET
	MOVE.W	#-1,(A0)+
; ---------------------------------
	MOVEQ	#16-1,D7
	TST.B	-4(A0)
	BEQ.S	SPC2PBUC
	MOVEQ	#8-1,D7
; ---------------------------------
SPC2PBUC:
	MOVEM.L	(A0)+,A2/A3
	MOVE.W	D7,D1			; 16 o 8 Lineas Y de 1 sprit a imprimir.
SPC2PBUC0:
	MOVE.B	(A0)+,D2		; N� de color.
	JMP	([A2,D2.W*4])		; Salto a impresi�n.
SPC2RET:RTS
	CNOP	0,8
SPCA0:
SPCB0:
	SPC2PMAC
SPCA1:
	CLR.L	(A3)
	SPC2PMAC
SPCA2:
	CLR.L	(SIZSPR)(A3)
	SPC2PMAC
SPCA3:
	CLR.L	(A3)
	CLR.L	(SIZSPR)(A3)
	SPC2PMAC
SPCA4:
	CLR.L	(NEXSPR)(A3)
	SPC2PMAC
SPCA5:
	CLR.L	(A3)
	CLR.L	(NEXSPR)(A3)
	SPC2PMAC
SPCA6:
	CLR.L	(SIZSPR)(A3)
	CLR.L	(NEXSPR)(A3)
	SPC2PMAC
SPCA7:
	CLR.L	(A3)
	CLR.L	(SIZSPR)(A3)
	CLR.L	(NEXSPR)(A3)
	SPC2PMAC
SPCA8:
	CLR.L	(NEXSPR+SIZSPR)(A3)
	SPC2PMAC
SPCA9:
	CLR.L	(A3)
	CLR.L	(NEXSPR+SIZSPR)(A3)
	SPC2PMAC
SPCAA:
	CLR.L	(SIZSPR)(A3)
	CLR.L	(NEXSPR+SIZSPR)(A3)
	SPC2PMAC
SPCAB:
	CLR.L	(A3)
	CLR.L	(SIZSPR)(A3)
	CLR.L	(NEXSPR+SIZSPR)(A3)
	SPC2PMAC
SPCAC:
	CLR.L	(NEXSPR)(A3)
	CLR.L	(NEXSPR+SIZSPR)(A3)
	SPC2PMAC
SPCAD:
	CLR.L	(A3)
	CLR.L	(NEXSPR)(A3)
	CLR.L	(NEXSPR+SIZSPR)(A3)
	SPC2PMAC
SPCAE:
	CLR.L	(SIZSPR)(A3)
	CLR.L	(NEXSPR)(A3)
	CLR.L	(NEXSPR+SIZSPR)(A3)
	SPC2PMAC
SPCAF:
	CLR.L	(A3)
	CLR.L	(SIZSPR)(A3)
	CLR.L	(NEXSPR)(A3)
	CLR.L	(NEXSPR+SIZSPR)(A3)
	SPC2PMAC

; ---

SPCB1:
	CLR.W	(A3)
	CLR.W	(RESSPR)(A3)
	SPC2PMAC
SPCB2:
	CLR.W	(SIZSPR)(A3)
	CLR.W	(SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCB3:
	CLR.W	(A3)
	CLR.W	(SIZSPR)(A3)
	CLR.W	(RESSPR)(A3)
	CLR.W	(SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCB4:
	CLR.W	(NEXSPR)(A3)
	CLR.W	(NEXSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCB5:
	CLR.W	(A3)
	CLR.W	(NEXSPR)(A3)
	CLR.W	(RESSPR)(A3)
	CLR.W	(NEXSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCB6:
	CLR.W	(SIZSPR)(A3)
	CLR.W	(NEXSPR)(A3)
	CLR.W	(SIZSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCB7:
	CLR.W	(A3)
	CLR.W	(SIZSPR)(A3)
	CLR.W	(NEXSPR)(A3)
	CLR.W	(RESSPR)(A3)
	CLR.W	(SIZSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCB8:
	CLR.W	(NEXSPR+SIZSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCB9:
	CLR.W	(A3)
	CLR.W	(NEXSPR+SIZSPR)(A3)
	CLR.W	(RESSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCBA:
	CLR.W	(SIZSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)(A3)
	CLR.W	(RESSPR)+(SIZSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCBB:
	CLR.W	(A3)
	CLR.W	(SIZSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)(A3)
	CLR.W	(RESSPR)(A3)
	CLR.W	(SIZSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCBC:
	CLR.W	(NEXSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)(A3)
	CLR.W	(NEXSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCBD:
	CLR.W	(A3)
	CLR.W	(NEXSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)(A3)
	CLR.W	(RESSPR)(A3)
	CLR.W	(NEXSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCBE:
	CLR.W	(SIZSPR)(A3)
	CLR.W	(NEXSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)(A3)
	CLR.W	(SIZSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPC2PMAC
SPCBF:
	CLR.W	(A3)
	CLR.W	(SIZSPR)(A3)
	CLR.W	(NEXSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)(A3)
	CLR.W	(RESSPR)(A3)
	CLR.W	(SIZSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR)+(RESSPR)(A3)
	CLR.W	(NEXSPR+SIZSPR)+(RESSPR)(A3)
	SPC2PMAC



	CNOP	0,8
NUMSPR2:DC.L	0

;  *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
;  *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------


;	 ----------------------------------
;	- Emulaci�n de Disquetera MSX v1.0 -	Por Juan Antonio G�mez.
;	 ----------------------------------

MIRAUNI:MACRO
	MOVE.L	#DISKIOREQ0,BDISKIOREQ
	AND.W	#$0001,\1
	TST.B	(UNIDADES.W,PC,\1.W)
	BNE.S	\@H
	TST.W	\1			; (5.8) No drive B but a drive A: B: is the
	BEQ	ERNODISCO		; phantom drive, the same physical drive as
	TST.B	UNIDADES		; A: (as a real one-drive MSX, where DRIVES
	BEQ	ERNODISCO		; counts it too); its calls go to drive A
	BRA.S	\@			; (no "insert disk for B:" prompt).
\@H:
	LSR.B	#1,\1
	BCC.S	\@
	MOVE.L	#DISKIOREQ1,BDISKIOREQ
\@:
	ENDM

ED10:				; DRIVES  $????
; (5.8) As the real disk ROMs: one physical drive is two logical
; drives (A: and the phantom B:), one only with CTRL held (KEY row 6
; bit 1 low). F-Nano 2 v1.03 maps page 1 with the drive count _SELDSK
; returns (2 on the FS-A1GT); AmiMSX said 1.
	SF	D4
	CMP.W	#4,UNIDADA
	BEQ.S	NOMASDR0
	ADDQ.B	#1,D4
NOMASDR0:
	BTST	#1,KEY+6(A3)
	BEQ.S	NOMASDR
	TST.B	D4
	BEQ.S	NOMASDR
	ADDQ.B	#1,D4
NOMASDR:
	Otra2

; -==================================================================-

; (5.8) DSKIO's page 1: a transfer to 4000h-7FFFh goes to the RAM DOS
; keeps in RAMAD1 (F342h), as a real driver does it (ENASLT RAMAD1 + XFER),
; not to what the primary slot shows in page 1 during the call. In the
; normal build slot 3 (the RAM) never holds the disk ROM, so its page 1
; rows were the RAM; on the turbo R the GT's disk ROM is 3-2, slot 3's
; page 1 is that ROM during DSKIO and the sectors were lost (R2_io: DOS1
; loads the 33 KB IO.COM through 4000h-7FFFh). Sets PagRead/PagWrite of
; 4000h-7FFFh; trashes D1/D2/A0/A1/A4 (turbo R build), no stack.
DSKP1:	MACRO
	IFND	TURBOR
	MOVE.L	SLOT3+(1*8)+0,PagRead+(2*4)(A3)
	MOVE.L	SubSLOT3+(1*8)+0,PagRead+(3*4)(A3)
	MOVE.L	SLOT3+(1*8)+4,PagWrite+(2*4)(A3)
	MOVE.L	SubSLOT3+(1*8)+4,PagWrite+(3*4)(A3)
	ELSE
	LEA	SLOT3+(1*8),A0
	LEA	SubSLOT3+(1*8),A1
	TST.B	TRHw
	BEQ.S	\@X
	MOVE.L	PagRead+(7*4)(A3),A4
	ADD.L	#$F342,A4
	MOVEQ	#0,D1
	MOVE.B	(A4),D1			; RAMAD1: E000SSPP
	MOVE.W	D1,D2
	AND.W	#3,D2			; primary slot
	CMP.W	#3,D2
	BEQ.S	\@E3
	TST.W	D2
	BNE.S	\@P
	TST.B	ExpSlot0
	BEQ.S	\@P
	LEA	ExpA+(1*8),A0		; slot 0 expanded: its sub-slot's rows
	BRA.S	\@S
\@E3:	LEA	ExpA+128+(1*8),A0	; slot 3: its sub-slot's rows
\@S:	AND.W	#$0C,D1
	LSL.W	#3,D1			; sub-slot * 32
	ADD.W	D1,A0
	LEA	ExpB-ExpA(A0),A1
	BRA.S	\@X
\@P:	LSL.W	#5,D2			; not expanded: the primary slot's rows
	LEA	SLOTS+8(A3),A0
	ADD.W	D2,A0
	LEA	SUBSLOTS-SLOTS(A0),A1
\@X:	MOVE.L	(A0),PagRead+(2*4)(A3)
	MOVE.L	(A1),PagRead+(3*4)(A3)
	MOVE.L	4(A0),PagWrite+(2*4)(A3)
	MOVE.L	4(A1),PagWrite+(3*4)(A3)
	ENDC
	ENDM

ED11:				; DSKIO   $4010
;	ST	ACTUPANT
;	BRA.S	ESPCONTA
;	CNOP	0,8
;	DC.L	"JAGG"
;ESPCONTA:
;	TST.B	ACTUPANT
;	BNE.S	ESPCONTA
	NOINT


	LEA	UNIDADA(PC),A4
	MOVE.B	D7,D1
	AND.W	#$0001,D1
	CMP.W	#5,(A4,D1.W*2)
	BNE	ED11DRV


; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
	VDTST
	BNE.S	rSIDISCO
	MOVE.B	#2,D7
	BSET	#0,D3
	SIINT
	Otra2

	CNOP	0,8
rSIDISCO:
	TST.L	KeyScrPtr		; (4.6) Not in a key-script run: the test
	BNE.S	rSIDLed			; harness takes a lit power LED for a SNAP
	BCLR	#1,$BFE001			; Filtro ON
rSIDLed:				; freeze (Gradius III Legends: shots shifted).
	MOVEM.L	D0-D4/A0-A2,BUFER(A3)

	MOVE.L	PagRead+(2*4)(A3),PUNTER
	MOVE.L	PagRead+(3*4)(A3),PUNTER+4
	MOVE.L	PagWrite+(2*4)(A3),TIPOST
	MOVE.L	PagWrite+(3*4)(A3),TIPOST+4
	DSKP1

	BTST	#0,D3
	BNE	rGRABAR		; ES GRABAR.

	MOVEQ	#0,D2
	MOVE.W	D6,D2

	MOVE.W	D5,D3
	LSR.W	#8,D3
	SUBQ.W	#1,D3
	BMI	rERDISCO

	VDPTR	A0
	DSKLIM	A0			; (6.2)
	BMI	rERSECT
	MULU	#$200,D2
	ADD.L	D2,A0

rBUCOPYDS:
	MOVE.W	#$200-1,D0
rBUCOPYDS2:
	CogePagE D4,A4
	MOVE.B	(A0)+,(A4)+
	ADDQ.W	#1,D4
	DBF	D0,rBUCOPYDS2
	DBF	D3,rBUCOPYDS

	TST.W	DskShort		; (6.2) some were past the end
	BNE	rERSECT
	MOVE.L	PUNTER+0,PagRead+(2*4)(A3)
	MOVE.L	PUNTER+4,PagRead+(3*4)(A3)
	MOVE.L	TIPOST+0,PagWrite+(2*4)(A3)
	MOVE.L	TIPOST+4,PagWrite+(3*4)(A3)

	MOVEM.L	BUFER(A3),D0-D4/A0-A2
	FILTOFF			; Filtro OFF
	BCLR	#0,D3
	SIINT
	Otra2
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	CNOP	0,8
rERDISCO:
	MOVE.L	PUNTER+0,PagRead+(2*4)(A3)
	MOVE.L	PUNTER+4,PagRead+(3*4)(A3)
	MOVE.L	TIPOST+0,PagWrite+(2*4)(A3)
	MOVE.L	TIPOST+4,PagWrite+(3*4)(A3)

	MOVEM.L	BUFER(A3),D0-D4/A0-A2
	FILTOFF			; Filtro OFF
	BSET	#0,D3
	MOVE.B	#6,D7
	SIINT
	Otra2
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
; (6.2) Sectors past the end of the image: "record not found" (8), as the disk
; BIOS says when the drive doesn't find them, B = the sectors not done.
	CNOP	0,8
rERSECT:
	MOVE.L	PUNTER+0,PagRead+(2*4)(A3)
	MOVE.L	PUNTER+4,PagRead+(3*4)(A3)
	MOVE.L	TIPOST+0,PagWrite+(2*4)(A3)
	MOVE.L	TIPOST+4,PagWrite+(3*4)(A3)

	MOVEM.L	BUFER(A3),D0-D4/A0-A2
	FILTOFF			; Filtro OFF
	ROR.W	#8,D5
	MOVE.B	DskShort+1,D5
	ROR.W	#8,D5
	BSET	#0,D3
	MOVE.B	#8,D7
	SIINT
	Otra2
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
rGRABAR:
	TST.B	MVDPROT(PC)
	BEQ.S	rGRABARCON

	MOVE.L	PUNTER+0,PagRead+(2*4)(A3)
	MOVE.L	PUNTER+4,PagRead+(3*4)(A3)
	MOVE.L	TIPOST+0,PagWrite+(2*4)(A3)
	MOVE.L	TIPOST+4,PagWrite+(3*4)(A3)

	MOVEM.L	BUFER(A3),D0-D4/A0-A2
	FILTOFF			; Filtro OFF

	TST.B	DirPrefs+$78
	BEQ.S	rGraModNorm

	ST	ProtectDat
	JMP	ZALI		; Avisar al intentar grabar en PROT.

rGraModNorm:
	BSET	#0,D3
	MOVE.B	#0,D7
	SIINT
	Otra2


rGRABARCON:
	MOVEQ	#0,D2
	MOVE.W	D6,D2

	MOVE.W	D5,D3
	LSR.W	#8,D3
	SUBQ.W	#1,D3
	BMI	rERDISCO

	VDPTR	A0
	DSKLIM	A0			; (6.2)
	BMI	rERSECT
	MULU	#$200,D2
	ADD.L	D2,A0
rgBUCOPYDS:
	MOVE.W	#$200-1,D0
rgBUCOPYDS2:
	CogePag	D4,A4
	MOVE.B	(A4)+,(A0)+
	ADDQ.W	#1,D4
	DBF	D0,rgBUCOPYDS2
	DBF	D3,rgBUCOPYDS

	MOVE.L	PUNTER+0,PagRead+(2*4)(A3)
	MOVE.L	PUNTER+4,PagRead+(3*4)(A3)
	MOVE.L	TIPOST+0,PagWrite+(2*4)(A3)
	MOVE.L	TIPOST+4,PagWrite+(3*4)(A3)

	VDPTR	A1			; (4.0) Which image: drive B's own
	CMPA.L	DIRFILEB,A1		; is saved on the way back to the
	BNE.S	rgDirtyA		; menu (DiskBSave); drive A's is the
	ST	DskDirtyB		; MVD (quit requester).
	BRA.S	rgDirtyX
rgDirtyA:
	ST	MVDMODIFI			; MVD se ha modificado!
rgDirtyX:
	TST.W	DskShort		; (6.2) some were past the end
	BNE	rERSECT

	MOVEM.L	BUFER(A3),D0-D4/A0-A2
	FILTOFF			; Filtro OFF
	BCLR	#0,D3
	SIINT
	Otra2
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)

ED11DRV:
	MOVE.L	SP,PILADIS
	MOVE.L	PILA,SP
	MOVEM.L	D0-D7/A0-A6,-(SP)
	BSR	WBON
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	MOVEM.L	(SP),D0-D7/A0-A6

	MIRAUNI	D7

	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#12,28(A1)		; Comando REMOVE.
	MOVE.L	#0,36(A1)		; Sectores a leer.
	MOVE.L	#0,44(A1)		; Sector inicial.
	MOVE.L	#0,40(A1)		; Bufer de memoria.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Mira ni no hay disco.

	MOVEM.L	(SP),D0-D7/A0-A6
	BTST	#0,D3
	BNE	GRABAR		; ES GRABAR.

	MOVEQ	#0,D2
	MOVE.W	D6,D2

	MOVE.W	D5,D3
	LSR.W	#8,D3
	SUBQ.W	#1,D3
	BMI	ERDISCO

;;	MOVE.W	D5,D6
;;	MOVE.W	#18,D5
;;	CMP.B	#$F8,D6
;;	BEQ.S	BUCOPYDS
;;	MOVE.W	#9,D5
BUCOPYDS:
	MOVEM.L	D2-D5/A4,-(SP)
	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#2,28(A1)		; Comando Read.
	MOVE.L	#1*$200,36(A1)		; Sectores a leer.

;;	MOVEQ	#0,D6
;;	MOVE.W	D2,D6
;;	DIVU	#9,D6
;;	SWAP	D6
;;	MOVE.W	D6,D7
;;	SWAP	D6
;;	MULU	D5,D6
;;	ADD.W	D7,D6

	MOVE.L	D2,D6		; Solo quitar esta.

	LSL.L	#6,D6
	LSL.L	#3,D6

	MOVE.L	D6,44(A1)		; Sector inicial.
	MOVE.L	#BUFERSEC,40(A1)	; Bufer de memoria.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Lee Sectores.
	MOVEM.L	(SP)+,D2-D5/A4
	TST.L	D0
	BNE	ERLEERDISCO

	LEA	BUFERSEC(PC),A0
	LEA	REGS,A3
	MOVE.W	#$200-1,D0
BUCOPYDS2:
	CogePagE D4,A4
	MOVE.B	(A0)+,(A4)+
	ADDQ.W	#1,D4
	DBF	D0,BUCOPYDS2
	ADDQ.W	#1,D2
	DBF	D3,BUCOPYDS

	MOVEM.L	(SP)+,D0-D7/A0-A6
	BCLR	#0,D3
	BRA	FINED11
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	CNOP	0,8
ERLEERDISCO:
	MOVEM.L	(SP)+,D0-D7/A0-A6
	BSET	#0,D3
	MOVE.B	#4,D7
	BRA.S	FINED11
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	CNOP	0,8
ERDISCO:
	MOVEM.L	(SP)+,D0-D7/A0-A6
	BSET	#0,D3
	MOVE.B	#6,D7
	BRA.S	FINED11
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	CNOP	0,8
FINED11:
	MOVE.B	#(1*56),CONTASEC	; Motor OFF.
	BSR	WBOFF
	MOVE.L	PILADIS,SP
	MOVE.W	#$86E0,$DFF096		; Bpl off
	MOVE.W	INTENA2,$DFF09A
	SIINT
	Otra2
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-* -------------------=> GRABAR.
GRABAR:
	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#15,28(A1)
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)
	MOVE.L	BDISKIOREQ,A1
	TST.L	32(A1)
	BNE	ERDISCOPROT

	MOVEM.L	(SP),D0-D7/A0-A6
	MOVEQ	#0,D2
	MOVE.W	D6,D2

	MOVE.W	D5,D3
	LSR.W	#8,D3
	SUBQ.W	#1,D3
	BMI	ERNODISCO

;;	MOVE.W	D5,D6
;;	MOVE.W	#18,D5
;;	CMP.B	#$F8,D6
;;	BEQ.S	GBUCOPYDS
;;	MOVE.W	#9,D5
GBUCOPYDS:
	LEA	BUFERSEC(PC),A0
	LEA	REGS,A3
	MOVE.W	#$200-1,D0
GBUCOPYDS2:
	CogePag	D4,A4
	MOVE.B	(A4)+,(A0)+
	ADDQ.W	#1,D4
	DBF	D0,GBUCOPYDS2

	MOVEM.L	D2-D5/A4,-(SP)
	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#3,28(A1)		; Comando Write.
	MOVE.L	#1*$200,36(A1)		; Sectores a leer.

;;	MOVEQ	#0,D6
;;	MOVE.W	D2,D6
;;	DIVU	#9,D6
;;	SWAP	D6
;;	MOVE.W	D6,D7
;;	SWAP	D6
;;	MULU	D5,D6
;;	ADD.W	D7,D6

	MOVE.L	D2,D6		; Solo quitar esta.

	LSL.L	#6,D6
	LSL.L	#3,D6

	MOVE.L	D6,44(A1)		; Sector inicial.
	MOVE.L	#BUFERSEC,40(A1)	; Bufer de memoria.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Salva Sectores.
	MOVEM.L	(SP)+,D2-D5/A4
	TST.L	D0
	BNE	ERLEERDISCO
	ADDQ.W	#1,D2
	DBF	D3,GBUCOPYDS

	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#4,28(A1)		; Comando UpDate.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Actualiza Sectores.

	MOVEM.L	(SP)+,D0-D7/A0-A6
	BCLR	#0,D3
	BRA	FINED11
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	CNOP	0,8
ERDISCOPROT:
	MOVEM.L	(SP)+,D0-D7/A0-A6
	BSET	#0,D3
	MOVE.B	#0,D7
	BRA	FINED11
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*

; -==================================================================-

ED12:				; DSKCHG  $4013
;	ST	ACTUPANT
;	BRA.S	ESPCONTA2
;	CNOP	0,8
;	DC.L	"JAGG"
;ESPCONTA2:
;	TST.B	ACTUPANT
;	BNE.S	ESPCONTA2
	NOINT


	LEA	UNIDADA(PC),A4
	MOVE.B	D7,D1
	AND.W	#$0001,D1
	CMP.W	#5,(A4,D1.W*2)
	BNE	ED12DRV


; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
	VDTST
	BNE.S	rSIDISCO2
	MOVE.B	#2,D7
	BSET	#0,D3
	SIINT
	Otra2

	CNOP	0,8
rSIDISCO2:
	BCLR	#0,D3
	AND.W	#$00FF,D5
	bra	ed13
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)

ED12DRV:
	MOVE.L	SP,PILADIS
	MOVE.L	PILA,SP
	MOVEM.L	D0-D7/A0-A6,-(SP)
	BSR	WBON
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	CMP.B	ULTDIS,D7
	BEQ.S	QNODRIVES2
	TST.B	UNIDADES
	BEQ.S	QNODRIVES1
	LEA	DISKIOREQ0,A1
	MOVE.W	#$9,28(A1)
	MOVE.L	#$0,36(A1)
	MOVE.L	$4,A6
	JSR	-$1C8(A6)		; Motor OFF.
QNODRIVES1:
	TST.B	UNIDADES+1
	BEQ.S	QNODRIVES2
	LEA	DISKIOREQ1,A1
	MOVE.W	#$9,28(A1)
	MOVE.L	#$0,36(A1)
	MOVE.L	$4,A6
	JSR	-$1C8(A6)		; Motor OFF.
QNODRIVES2:
	MOVEM.L	(SP),D0-D7/A0-A6
	MOVE.B	D7,ULTDIS
	MIRAUNI	D7

	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#12,28(A1)		; Comando REMOVE.
	MOVE.L	#0,36(A1)		; Sectores a leer.
	MOVE.L	#0,44(A1)		; Sector inicial.
	MOVE.L	#0,40(A1)		; Bufer de memoria.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Mira ni no hay disco.

	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#14,28(A1)
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)
	MOVE.L	BDISKIOREQ,A1
	TST.L	32(A1)
	BEQ	SIDISCO2
ERNODISCO:
	MOVE.B	#(1*56),CONTASEC	; Motor OFF.
	MOVEM.L	(SP)+,D0-D7/A0-A6
	MOVE.B	#2,D7
	BSET	#0,D3
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	BSR	WBOFF
	MOVE.L	PILADIS,SP
	MOVE.W	#$86E0,$DFF096		; Bpl off
	MOVE.W	INTENA2,$DFF09A
	SIINT
	Otra2
SIDISCO2:
	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#5,28(A1)		; Comando Clear.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Borra bufer.

	MOVE.B	#(1*56),CONTASEC	; Motor OFF.
	MOVEM.L	(SP)+,D0-D7/A0-A6
	BCLR	#0,D3
	AND.W	#$00FF,D5
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	BSR	WBOFF
	MOVE.L	PILADIS,SP
	MOVE.W	#$86E0,$DFF096		; Bpl off
	MOVE.W	INTENA2,$DFF09A
; -==================================================================-
ED13:				; GETDPB  $4016
	BCLR	#0,D3			; no error (carry clear), as the FS-A1GT's own
				; driver: the DOS 2.31 kernel checks it
	MOVE.W	D5,D1
	LSR.W	#8,D1
	CMP.B	#$F8,D1
	BEQ.S	ESUNACARA
	CogePag	D4,A4
	ADDQ.W	#1,A4
	MOVE.L	DPBBUFER+$00,(A4)+
	MOVE.L	DPBBUFER+$04,(A4)+
	MOVE.L	DPBBUFER+$08,(A4)+
	MOVE.L	DPBBUFER+$0C,(A4)+
	MOVE.W	DPBBUFER+$10,(A4)+
	SIINT
	Otra2
ESUNACARA:
	CogePag	D4,A4
	ADDQ.W	#1,A4
	MOVE.L	DPBBUFER2+$00,(A4)+
	MOVE.L	DPBBUFER2+$04,(A4)+
	MOVE.L	DPBBUFER2+$08,(A4)+
	MOVE.L	DPBBUFER2+$0C,(A4)+
	MOVE.W	DPBBUFER2+$10,(A4)+
	SIINT
	Otra2

; -==================================================================-
ED14:				; CHOICE  $4019
	CLR.W	D4
	Otra2
; -==================================================================-

ED15:				; DSKFMT  $401C
;	ST	ACTUPANT
;	BRA.S	ESPCONTA3
;	CNOP	0,8
;	DC.L	"JAGG"
;ESPCONTA3:
;	TST.B	ACTUPANT
;	BNE.S	ESPCONTA3
	NOINT


	LEA	UNIDADA(PC),A4
	MOVE.B	D7,D1
	AND.W	#$0001,D1
	CMP.W	#5,(A4,D1.W*2)
	BNE	ED15DRV

; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
	BSET	#0,D3
	MOVE.B	#4,D7
	SIINT
	Otra2
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)
; -(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)-(*)

ED15DRV:
	MOVE.L	SP,PILADIS
	MOVE.L	PILA,SP
	MOVEM.L	D0-D7/A0-A6,-(SP)
	BSR	WBON
; *-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*-*
	MOVEM.L	(SP),D0-D7/A0-A6

	LSR.W	#8,D6
	MIRAUNI	D6

	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#12,28(A1)		; Comando REMOVE.
	MOVE.L	#0,36(A1)		; Sectores a leer.
	MOVE.L	#0,44(A1)		; Sector inicial.
	MOVE.L	#0,40(A1)		; Bufer de memoria.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Mira ni no hay disco.

	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#14,28(A1)
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)
	MOVE.L	BDISKIOREQ,A1
	TST.L	32(A1)
	BNE	ERNODISCO

	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#15,28(A1)
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)
	MOVE.L	BDISKIOREQ,A1
	TST.L	32(A1)
	BNE	ERDISCOPROT

	MOVEQ	#0,D2
	MOVEM.L	D2-D3,-(SP)
	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#11,28(A1)		; Comando Format.
	MOVE.L	#9*$200,36(A1)		; Sectores a leer.
	MOVE.L	D2,44(A1)		; Sector inicial.
	MOVE.L	#PISTA0,40(A1)		; Bufer de memoria.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Salva Sectores.
	MOVEM.L	(SP)+,D2-D3
	TST.L	D0
	BNE	ERLEERDISCO

	ADD.L	#($200*9),D2
	MOVE.W	#(80*2)-2,D3
FORBUC:
	MOVEM.L	D2-D3,-(SP)
	MOVE.L	BDISKIOREQ,A1
	MOVE.W	#11,28(A1)		; Comando Format.
	MOVE.L	#9*$200,36(A1)		; Sectores a leer.
	MOVE.L	D2,44(A1)		; Sector inicial.
	MOVE.L	#PISTA1,40(A1)		; Bufer de memoria.
	MOVE.L	$4.w,A6
	JSR	-$1C8(A6)		; Salva Sectores.
	MOVEM.L	(SP)+,D2-D3
	TST.L	D0
	BNE	ERLEERDISCO
	ADD.L	#($200*9),D2
	DBF	D3,FORBUC

	MOVEM.L	(SP)+,D0-D7/A0-A6
	BCLR	#0,D3
	BRA	FINED11

; -==================================================================-

	CNOP	0,8
; ------------------------------=>
WBON:
	MOVE.L	PagRead+(2*4)(A3),PUNTER
	MOVE.L	PagRead+(3*4)(A3),PUNTER+4
	MOVE.L	PagWrite+(2*4)(A3),TIPOST
	MOVE.L	PagWrite+(3*4)(A3),TIPOST+4
	DSKP1

	MOVE.W	#$01A0,Int_VDN
	MOVE.W	#$01A0,Int_VD0
	MOVE.W	#$01A0,Int_VD9
	MOVE.W	#$01A0,Int_VD2
	MOVE.W	#$01A0,Int_VD2B
	MOVE.W	#$01A0,Int_VD4
	MOVE.W	#$01A0,Int_VD5
	MOVE.W	#$01A0,Int_VD8
	MOVE.W	#$01A0,Int_CL0
	MOVE.W	#$01A0,Int_CL1

	MOVE.L	NEXTCOPP,D1
	MOVE.W	D1,MCSALTO1+2
	SWAP	D1
	MOVE.W	D1,MCSALTO0+2
	MOVEQ	#0,D1
	ST	INTWB
	TST.B	MULTEC(A3)
	BNE.S	NOBORTEC
	MOVEQ	#-1,D0
	MOVE.L	D0,KEY+0(A3)
	MOVE.L	D0,KEY+4(A3)
	MOVE.L	D0,KEY+8(A3)
	MOVE.L	D0,KEY+12(A3)
NOBORTEC:
	IFD	AHI
	JSR	AhiDiskOn		; (AHI) silence after the queued blocks
	ENDC
	MOVE.W	$DFF01C,INTENA2
	OR.W	#$8000,INTENA2
	AND.W	#$FBFF,INTENA2		; (4.0) not AUD3: the OS's level-4 vector
					; is back; FMXFrame re-arms it after.
	IFD	AHI
	MOVE.W	AhiIEClr,$DFF09A	; (AHI: INTEN, EXTER kept)
	ELSE
	MOVE.W	#$7FFF,$DFF09A
	ENDC
	OR.W	#$8000,DMACON
	MOVE.W	DMACON,D1
	NOT.W	D1
	MOVE.W	D1,$DFF096
	IFD	AHI
	MOVE.W	AhiIRClr,$DFF09C
	ELSE
	MOVE.W	#$7FFF,$DFF09C
	ENDC
	OR.W	#$8000,INTENA
	OR.W	#$8000,INTREQ

	MOVE.L	vBlank,([VBRPun],$6C.W)
	MOVE.L	vAudio,([VBRPun],$70.W)	; (4.0) the OS's audio vector

	MOVE.W	#$0020,$DFF09C
ESPERAF:BTST	#$05,$DFF01F
	BEQ.S	ESPERAF
	MOVE.W	#$0084,MCSALTO0
	MOVE.W	#$0086,MCSALTO1
	IFD	AHI
	MOVE.W	AhiIRClr,$DFF09C
	ELSE
	MOVE.W	#$7FFF,$DFF09C
	ENDC
	MOVE.W	DMACON,$DFF096
	MOVE.W	INTREQ,$DFF09C
	MOVE.W	INTENA,$DFF09A
	RTS
; ------------------------------=>
	CNOP	0,8
WBOFF:
	MOVE.L	PUNTER+0,PagRead+(2*4)(A3)
	MOVE.L	PUNTER+4,PagRead+(3*4)(A3)
	MOVE.L	TIPOST+0,PagWrite+(2*4)(A3)
	MOVE.L	TIPOST+4,PagWrite+(3*4)(A3)

	MOVE.W	#$009C,Int_VDN
	MOVE.W	#$009C,Int_VD0
	MOVE.W	#$009C,Int_VD9
	MOVE.W	#$009C,Int_VD2
	MOVE.W	#$009C,Int_VD2B
	MOVE.W	#$009C,Int_VD4
	MOVE.W	#$009C,Int_VD5
	MOVE.W	#$009C,Int_VD8
	MOVE.W	#$009C,Int_CL0
	MOVE.W	#$009C,Int_CL1

	MOVE.W	$DFF01C,INTENA
	IFD	AHI
	MOVE.W	AhiIEClr,$DFF09A	; (AHI: INTEN, EXTER kept; the callers'
	ELSE				; INTENA2 is the thawed mask)
	MOVE.W	#$7FFF,$DFF09A
	ENDC
	MOVE.W	$DFF01E,INTREQ
	IFD	AHI
	MOVE.W	AhiIRClr,$DFF09C
	ELSE
	MOVE.W	#$7FFF,$DFF09C
	ENDC
;;	MOVE.W	$DFF002,DMACON

	MOVE.L	#Inter,([VBRPun],$6C.W)

	MOVE.W	#$0020,$DFF09C
ESPERAG:BTST	#$05,$DFF01F
	BEQ.S	ESPERAG
	MOVE.W	#$01A0,MCSALTO0
	MOVE.W	#$01A0,MCSALTO1
	MOVE.W	#$8640,$DFF096
ESPBLIF:BTST	#$06,$DFF002
	BNE.S	ESPBLIF
	JSR	DATOSINIT
	IFD	AHI
	JSR	AhiDiskOff		; (AHI) the underruns while the OS had it
	ENDC
	SF	INTWB
	RTS
; ------------------------------=>

	CNOP	0,8
DPBBUFER:
	DC.B	$F9		; Media Descriptor.
	DC.B	$00,$02		; Sector Size (2^n)
	DC.B	(512/32)-1	; (Sector Size/32)-1
	DC.B	4		; Numero bits ???
	DC.B	2-1		; (Sectores por Cluster)-1
	DC.B	1+1		; (Numero de un bits en CLUSMSK)+1
	DC.B	1,0		; Primer sector del Fat.
	DC.B	2		; Numero de FATs
	DC.B	$70		; Numero de entradas de directorios (Max.254)
	DC.B	$0E,$00		; Numero de primer sector de datos.
	DC.B	$CA,$02		; (Numero de Clusters)+1
	DC.B	3
	DC.B	$07,$00
	CNOP	0,8
DPBBUFER2:
	DC.B	$F8		; Media Descriptor.
	DC.B	$00,$02		; Sector Size (2^n)
	DC.B	(512/32)-1	; (Sector Size/32)-1
	DC.B	4		; Numero bits ???
	DC.B	2-1		; (Sectores por Cluster)-1
	DC.B	1+1		; (Numero de un bits en CLUSMSK)+1
	DC.B	1,0		; Primer sector del Fat.
	DC.B	2		; Numero de FATs
	DC.B	$70		; Numero de entradas de directorios (Max.254)
	DC.B	$0C,$00		; Numero de primer sector de datos.
	DC.B	$63,$01		; (Numero de Clusters)+1
	DC.B	2
	DC.B	$05,$00
	CNOP	0,8
CONTASEC:	DC.B	0
ACTUPANT:	DC.B	0
INTWB:		DC.B	0
ULTDIS:		DC.B	0
	CNOP	0,8
PILADIS:	DC.L	0
PUNTER:		DC.L	0,0
TIPOST:		DC.L	0,0

	CNOP	0,8
UNIDADA:	DC.W	0
UNIDADB:	DC.W	0
UNIDADES:	DC.B	0,0
BDISKIOREQ:	DC.L	DISKIOREQ0

	CNOP	0,8
MFMDISK:DC.B	"mfm.device",0,0
	CNOP	0,8
RADDISK:DC.B	"statram.device",0,0
	CNOP	0,8
DISKIOREQ0:	DS.L	20+2
	CNOP	0,8
DISKPORT0:	DS.L	8+2

	CNOP	0,8
DISKIOREQ1:	DS.L	20+2
	CNOP	0,8
DISKPORT1:	DS.L	8+2

	CNOP	0,8
BUFERSEC:	DS.B	512
		DS.B	20

	CNOP	0,8
PISTA0:
	DC.L	$EBFE9041,$4D494741,$0,$2020100,$27000A0,$5F90300
	DC.L	$9000200,$D0ED,$5359C032,$D0C03656,$2336C031
	DC.L	$1FF511AB,$C00E0FCD,$7DF33CCA,$63C01100,$10E1ACD
	DC.L	$7DF32101,$22B9C0,$21003F11,$ABC00E27,$CD7DF3C3
	DC.L	$158C0,$CD000079,$E6FEFE02,$C26AC03A,$D0C0A7CA
	DC.L	$22401185,$C0CD77C0,$E07CD7D,$F318B41A,$B7C8D55F
	DC.L	$E06CD7D,$F3D11318,$F2426F6F,$74206572,$726F720D
	DC.L	$A507265,$73732061,$6E79206B,$65792066,$6F722072
	DC.L	$65747279,$D0A0000,$4D535844,$4F532020,$53595300,$0
	DCB.L	$3F,$0
	DCB.L	$12,$0
	DC.L	$F9FFFF00
	DS.B	$5FC
	DC.L	$F9FFFF00
	DS.B	$9FC
	CNOP	0,8
PISTA1:	DS.B	512*9
	CNOP	0,8


;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------


;	 --------------------------------
;	- Emulaci�n de la Impresora v1.0 - Por Sergi Mart�nez.
;	 --------------------------------

	CNOP	0,8
OUT90:
	BTST	#0,D1			; Mandar dato cuando "strobe"
	BNE.S	OU90C
	MOVE.B	PRINTER(A3),$BFE101
OU90C:	RTS

OUT91:
	MOVE.B	D1,PRINTER(A3)		; Dato a la impresora.
	RTS

IN90:
	BTST	#0,$BFD000		; Se�al "busy"
	BEQ.S	IN90C
	MOVE.B	#$92,D1
	RTS
	CNOP	0,8
IN90C:
	MOVE.B	#$90,D1
	RTS


;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------


;	 ------------------------
;	- Emulaci�n del PSG v2.0 -	Base por Sergi Mart�nez.
;	 ------------------------	Actualizaci�n por Juan Antonio G�mez.

; (4.0) PSG volume 0-15 -> Paula volume: 3 dB a step from 30 at 15, as the
; YM2149 (measured in openMSX: -3.0 dB a step). It was 2 x volume (linear),
; so quiet notes, fades and echoes were far too loud.
PSGVolTab:	DC.B	0,1,1,1,1,1,1,2,3,4,5,8,11,15,21,30
		EVEN

FREC:	MACRO
	MOVE.W	PSG+\1(A3),D1
	ROR.W	#8,D1
	LSL.W	#4,D1
	BNE.S	\@SOBU
	MOVEQ	#16,D1
\@SOBU:	MOVE.W	D1,\2
	RTS
	ENDM


CANAL:	MACRO
	MOVEQ	#0,D1
	LSR.B	#1,D2
	BCS.S	\@NOVOL
	MOVE.B	PSG+8+\1(A3),D1
	BTST	#4,D1
	BEQ.S	\@ESOND
	MOVE.B	OndaVol+1(PC),D1
	LSR.B	#1,D1
\@ESOND:AND.W	#$000F,D1
	MOVE.B	(PSGVolTab.L,D1.W),D1	; (4.0: 3 dB a step, not linear)
\@NOVOL:MOVE.W	D1,\2
	ENDM


VOLUM:	MACRO
	BTST	#4,D2
	BEQ.S	\@ONDA
	MOVE.B	OndaVol+1(PC),D2
	LSR.B	#1,D2
\@ONDA:	MOVE.B	D2,D1
	MOVE.B	PSG+7(A3),D2
	BTST	#\1,D2
	BNE.S	\@NOSA
	AND.W	#$000F,D1
	MOVE.B	(PSGVolTab.L,D1.W),D1	; (4.0: 3 dB a step, not linear)
	MOVE.W	D1,\2
\@NOSA:	BTST	#\1+3,D2
	BEQ.S	HAYRUID
	RTS
	ENDM



	CNOP	0,8
SOUND0:
SOUND1:	FREC	0,$DFF0A6
SOUND2:
SOUND3:	FREC	2,$DFF0B6
SOUND4:
SOUND5:	FREC	4,$DFF0C6

SOUND6:
	MOVE.B	D2,D1
	MOVE.B	PSG+7(A3),D2
	AND.B	#%00111000,D2
	EOR.B	#%00111000,D2
	BEQ.S	NOSOU6
	AND.W	#$3F,D1
	LSL.B	#2,D1
	ADD.W	#128,D1
	TST.B	FMXOn			; (4.0) channel 3 is FMX's.
	BNE.S	NOSOU6
	MOVE.W	D1,$DFF0D6
NOSOU6:	RTS

	
	CNOP	0,8
SOUND7:
	CANAL	0,$DFF0A8
	CANAL	1,$DFF0B8
	CANAL	2,$DFF0C8
	TST.B	FMXOn			; (4.0) channel 3 is FMX's.
	BNE	NOSOU6

	MOVE.B	PSG+7(A3),D2
	MOVE.B	D2,D1
	AND.B	#%00111000,D1
	EOR.B	#%00111000,D1
	BNE.S	SIHAYRUID
	MOVE.L	#ONDA1,$DFF0D0	; ** Cuando no hay ruido **
	MOVE.W	#1,$DFF0D4
	MOVE.W	#1,$DFF0D6
	MOVE.W	#0,$DFF0D8
	RTS
SIHAYRUID:
	MOVE.L	#RUIDO,$DFF0D0	; ** Cuando SI hay ruido **
	MOVE.W	#5000,$DFF0D4	; Size.
	BRA	HAYRUID


SOUND8:	VOLUM	0,$DFF0A8
SOUND9:	VOLUM	1,$DFF0B8
SOUND10:VOLUM	2,$DFF0C8

	CNOP	0,8
HAYRUID:
	TST.B	FMXOn			; (4.0) channel 3 is FMX's.
	BNE	NORUC5
	MOVE.B	D2,D1
	LSL.W	#8,D1
	SF	D2
	BTST	#3+8,D1
	BNE.S	NORUC1
	MOVE.B	PSG+8(A3),D1
	LSL.B	#4,D1

	BCC.S	NORUC1b
	MOVE.B	OndaVol+1(PC),D1
	LSL.B	#3,D1
NORUC1b:
	MOVE.B	D1,D2
NORUC1:	BTST	#4+8,D1
	BNE.S	NORUC2
	MOVE.B	PSG+9(A3),D1
	LSL.B	#4,D1

	BCC.S	NORUC2b
	MOVE.B	OndaVol+1(PC),D1
	LSL.B	#3,D1
NORUC2b:
	CMP.B	D1,D2
	BHI.S	NORUC2
	MOVE.B	D1,D2
NORUC2:	BTST	#5+8,D1
	BNE.S	NORUC3
	MOVE.B	PSG+10(A3),D1
	LSL.B	#4,D1

	BCC.S	NORUC3b
	MOVE.B	OndaVol+1(PC),D1
	LSL.B	#3,D1
NORUC3b:
	CMP.B	D1,D2
	BHI.S	NORUC3
	MOVE.B	D1,D2
NORUC3:	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSR.W	#3,D1
	SUBQ.W	#7,D1
	BCS.S	NORUC4
	MOVE.W	D1,$DFF0D8
	RTS
NORUC4:	CLR.W	$DFF0D8
NORUC5:	RTS


SOUND11:RTS
SOUND12:RTS
SOUND13:
	MOVE.W	#31,OndaVol
	RTS

SOUND14:RTS

SOUND15:TST.B	PMPort			; (5.4) Joystick as Mouse: pin 8 clocks
	BEQ.S	SND15J			; the mouse (there and back by BRA: no
	BRA	PMStrobe		; BSR in a port handler, A7 is the
SND15J:	BTST	#6,D2			; Restas table).
	BNE.S	ES_PORT2
	MOVE.B	DATOJOY1(A3),PSG+$E(A3)
	RTS
ES_PORT2:
	MOVE.B	DATOJOY2(A3),PSG+$E(A3)
	RTS


	CNOP	0,8
TocaPSG:
	MOVEM.W	D1-D2,-(SP)
	MOVE.B	PSG+7(A3),D1

	TST.W	OndaVol(PC)
	BEQ.S	NoOnda
	SUBQ.W	#4,OndaVol
	BCC.S	NoOnda
	CLR.W	OndaVol
NoOnda:
	BTST	#0,D1
	BNE.S	NoOnda0
	BTST	#4,PSG+8(A3)
	BEQ.S	NoOnda0
	MOVE.W	OndaVol(PC),$DFF0A8
NoOnda0:
	BTST	#1,D1
	BNE.S	NoOnda1
	BTST	#4,PSG+9(A3)
	BEQ.S	NoOnda1
	MOVE.W	OndaVol(PC),$DFF0B8
NoOnda1:
	BTST	#2,D1
	BNE.S	NoOnda2
	BTST	#4,PSG+10(A3)
	BEQ.S	NoOnda2
	MOVE.W	OndaVol(PC),$DFF0C8
NoOnda2:

	LSL.W	#8,D1
	SF	D2
	BTST	#3+8,D1
	BNE.S	tNORUC1
	MOVE.B	PSG+8(A3),D1
	LSL.B	#4,D1

	BCC.S	tNORUC1b
	MOVE.B	OndaVol+1(PC),D1
	LSL.B	#3,D1
tNORUC1b:
	MOVE.B	D1,D2
tNORUC1:
	BTST	#4+8,D1
	BNE.S	tNORUC2
	MOVE.B	PSG+9(A3),D1
	LSL.B	#4,D1

	BCC.S	tNORUC2b
	MOVE.B	OndaVol+1(PC),D1
	LSL.B	#3,D1
tNORUC2b:
	CMP.B	D1,D2
	BHI.S	tNORUC2
	MOVE.B	D1,D2
tNORUC2:
	BTST	#5+8,D1
	BNE.S	tNORUC3
	MOVE.B	PSG+10(A3),D1
	LSL.B	#4,D1

	BCC.S	tNORUC3b
	MOVE.B	OndaVol+1(PC),D1
	LSL.B	#3,D1
tNORUC3b:
	CMP.B	D1,D2
	BHI.S	tNORUC3
	MOVE.B	D1,D2
tNORUC3:
	MOVEQ	#0,D1
	MOVE.B	D2,D1
	LSR.W	#3,D1
	SUBQ.W	#7,D1
	BCC.S	tNORUC4
	MOVEQ	#0,D1
tNORUC4:
	TST.B	FMXOn			; (4.0) channel 3 is FMX's.
	BNE.S	tNORUC5
	MOVE.W	D1,$DFF0D8
tNORUC5:
	MOVEM.W	(SP)+,D1-D2
	RTS

	CNOP	0,8
OndaVol:DC.W	0,0

; ----------------------------------------------<


;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------


;	 ----------------------------
;	- Emulaci�n del FM-Pack v0.1 -	Por Juan Antonio G�mez.
;	 ----------------------------


MFMPak:	MACRO
	MOVE.L	#ONDA,\2	; Onda
	MOVE.W	#01,\2+$4	; Size

	MOVE.B	$30+\1(A0),D0
	NOT.W	D0
	AND.W	#$000F,D0

	BTST	#4,$20+\1(A0)	; On/Off
	BNE.S	\@EsOn
	MOVEQ	#$0,D0
\@EsOn:
	MOVE.W	D0,\2+$8	; Volum

	MOVE.B	\1(A0),D2
	AND.W	#$000F,D2

	MOVE.B	$20+\1(A0),D1
	LSR.W	#1,D1
	AND.W	#$0007,D1
	MOVE.W	$20+\1(A0),D0
	MOVE.B	$10+\1(A0),D0
	NOT.W	D0
	AND.W	#$01FF,D0
	MOVE.W	(TABFRE,PC,D0.W*2),D0
\@TT:
	LSL.W	D1,D0
	MOVE.W	D0,\2+$6	; Frec.
	ENDM



	CNOP	0,8
TocaFMPak:
	MOVEM.L	D0-D2/A0,-(SP)
	LEA	TABLA7C,A0


	MFMPak	4,$DFF0A0
	MFMPak	0,$DFF0B0
	MFMPak	1,$DFF0C0
	MFMPak	2,$DFF0D0


; ---
	MOVEM.L	(SP)+,D0-D2/A0
	RTS

TABFRE:
	DCB.W	$AD-$00,212
	DCB.W	$B7-$AD,200
	DCB.W	$C2-$B7,189
	DCB.W	$CD-$C2,178
	DCB.W	$D9-$CD,168
	DCB.W	$E6-$D9,159
	DCB.W	$F4-$E6,150
	DCB.W	$103-$F4,141
	DCB.W	$112-$103,133
	DCB.W	$122-$112,252*2
	DCB.W	$134-$122,208*2
	DCB.W	$146-$134,224*2

	DCB.W	$220-$146,224*2

	INCLUDE	"AmiMSX_FM_v4.asm"	; (4.0) MSX-Music by wavetables.
	IFD	FMACC
	INCLUDE	"AmiMSX_Fma_v6.asm"	; (6.x) Accurate FM: emu2413's YM2413 per sample.
	ENDC



;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------


;	 ------------------------
;	- Emulaci�n del SCC v1.0 -	Por Juan Antonio G�mez.
;	 ------------------------

	CNOP	0,8
TocaSCC:
	SUBQ.B	#1,D0
	BNE	EsSCCPlus


MSCC:	MACRO
	LEA	\2,A1
	MOVEQ	#0,D2
	LSR.B	#1,D1
	BCC.S	\@SCCOFF

	MOVE.W	$80+(\1*2)(A0),D0
	ROR.W	#8,D0
	AND.W	#$0FFF,D0

	MOVE.B	$8A+\1(A0),D2
	AND.W	#$000F,D2
	LSL.W	#2,D2

	MOVE.L	#SCONDA0+(\1*$20),(A1)
	MOVE.W	#16,4(A1)
	CMP.W	#128,D0
	BGE.S	\@SFRC
	SUB.B	$8A+\1(A0),D2
	MOVE.L	#SONDA\1,(A1)
	MOVE.W	#8,4(A1)
	LSL.W	#1,D0
	BNE.S	\@SFRC
	MOVEQ	#2,D0
\@SFRC:	MOVE.W	D0,6(A1)
\@SCCOFF:
	MOVE.W	D2,8(A1)
	ENDM


MSCC2:	MACRO
	LEA	\2,A1
	MOVEQ	#0,D2
	LSR.B	#1,D1
	BCS.S	\@SCCON
\@SCCOFF:
	MOVE.W	$80+(4*2)(A0),D0
	ROR.W	#8,D0
	AND.W	#$0FFF,D0

	MOVE.B	$8A+4(A0),D2
	AND.W	#$000F,D2
	LSL.W	#2,D2

	MOVE.L	#SCONDA0+(3*$20),(A1)
	MOVE.W	#16,4(A1)
	CMP.W	#128,D0
	BGE.S	\@SFRC2
	SUB.B	$8A+4(A0),D2
	MOVE.L	#SONDA3,(A1)
	MOVE.W	#8,4(A1)
	LSL.W	#1,D0
	BNE.S	\@SFRC2
	MOVEQ	#2,D0
\@SFRC2:MOVE.W	D0,6(A1)
	MOVE.W	D2,8(A1)

	BRA	\3
	CNOP	0,8
\@SCCON:
	MOVE.W	$80+(\1*2)(A0),D0
	ROR.W	#8,D0
	AND.W	#$0FFF,D0

	MOVE.B	$8A+\1(A0),D2
	AND.W	#$000F,D2
	BEQ	\@SCCOFF
	LSL.W	#2,D2

	MOVE.L	#SCONDA0+(\1*$20),(A1)
	MOVE.W	#16,4(A1)
	CMP.W	#128,D0
	BGE.S	\@SFRC
	SUB.B	$8A+\1(A0),D2
	MOVE.L	#SONDA\1,(A1)
	MOVE.W	#8,4(A1)
	LSL.W	#1,D0
	BNE.S	\@SFRC
	MOVEQ	#2,D0
\@SFRC:	MOVE.W	D0,6(A1)
	MOVE.W	D2,8(A1)

\@SCCFIN:
	ENDM


	MOVEM.L	D3-D7/A0-A1,-(SP)

	LEA	SCCKO+$1800,A0
	LEA	SCONDA0,A1

	TST.B	Modo060(A3)		; Mira si es un 060.
	BNE.S	EsSCC060

	MOVEP	00+32*0(A0),D0
	MOVEP	08+32*0(A0),D1
	MOVEP	16+32*0(A0),D2
	MOVEP	24+32*0(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*0)(A1)
	MOVEP	00+32*1(A0),D0
	MOVEP	08+32*1(A0),D1
	MOVEP	16+32*1(A0),D2
	MOVEP	24+32*1(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*1)(A1)
	MOVEP	00+32*2(A0),D0
	MOVEP	08+32*2(A0),D1
	MOVEP	16+32*2(A0),D2
	MOVEP	24+32*2(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*2)(A1)
	MOVEP	00+32*3(A0),D0
	MOVEP	08+32*3(A0),D1
	MOVEP	16+32*3(A0),D2
	MOVEP	24+32*3(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*3)(A1)

	BRA	EsSCCCont
	CNOP	0,8
EsSCC060:

SCC060:	MACRO
	MOVE.W	(A0)+,\1
	MOVE.B	(A0)+,\1
	ADDQ.W	#1,A0
	SWAP	\1
	MOVE.W	(A0)+,\1
	MOVE.B	(A0)+,\1
	ADDQ.W	#1,A0
	ENDM

	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*0)(A1)
	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*1)(A1)
	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*2)(A1)
	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*3)(A1)

	LEA	SCCKO+$1800,A0
EsSCCCont:

	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(A1)
	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(32*1)(A1)
	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(32*2)(A1)
	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(32*3)(A1)

	LEA	SCCKO+$1800,A0
	MOVE.B	$8F(A0),D1
	BTST	#4,D1
	BEQ	NOSCC4

	MSCC2	0,$DFF0A0,SCC0
	MSCC2	1,$DFF0B0,SCC1
	MSCC2	2,$DFF0C0,SCC2
	MSCC2	3,$DFF0D0,SCC3
	MOVEM.L	(SP)+,D3-D7/A0-A1
	RTS
	CNOP	0,8
NOSCC4:
	MSCC	0,$DFF0A0
SCC0:	MSCC	1,$DFF0B0
SCC1:	MSCC	2,$DFF0C0
SCC2:	MSCC	3,$DFF0D0
SCC3:	MOVEM.L	(SP)+,D3-D7/A0-A1
	RTS


;	----
;	SCC+
;	----

MSCCP:	MACRO
	LEA	\2,A1
	MOVEQ	#0,D2
	LSR.B	#1,D1
	BCC.S	\@SCCOFF

	MOVE.W	$A0+(\1*2)(A0),D0
	ROR.W	#8,D0
	AND.W	#$0FFF,D0

	MOVE.B	$AA+\1(A0),D2
	AND.W	#$000F,D2
	LSL.W	#2,D2

	MOVE.L	#SCONDA0+(\1*$20),(A1)
	MOVE.W	#16,4(A1)
	CMP.W	#128,D0
	BGE.S	\@SFRC
	SUB.B	$AA+\1(A0),D2
	MOVE.L	#SONDA\1,(A1)
	MOVE.W	#8,4(A1)
	LSL.W	#1,D0
	BNE.S	\@SFRC
	MOVEQ	#2,D0
\@SFRC:	MOVE.W	D0,6(A1)
\@SCCOFF:
	MOVE.W	D2,8(A1)
	ENDM


MSCCP2:	MACRO
	LEA	\2,A1
	MOVEQ	#0,D2
	LSR.B	#1,D1
	BCS.S	\@SCCON
\@SCCOFF:
	MOVE.W	$A0+(4*2)(A0),D0
	ROR.W	#8,D0
	AND.W	#$0FFF,D0

	MOVE.B	$AA+4(A0),D2
	AND.W	#$000F,D2
	LSL.W	#2,D2

	MOVE.L	#SCONDA0+(4*$20),(A1)
	MOVE.W	#16,4(A1)
	CMP.W	#128,D0
	BGE.S	\@SFRC2
	SUB.B	$AA+4(A0),D2
	MOVE.L	#SONDA4,(A1)
	MOVE.W	#8,4(A1)
	LSL.W	#1,D0
	BNE.S	\@SFRC2
	MOVEQ	#2,D0
\@SFRC2:MOVE.W	D0,6(A1)
	MOVE.W	D2,8(A1)

	BRA	\3
	CNOP	0,8
\@SCCON:
	MOVE.W	$A0+(\1*2)(A0),D0
	ROR.W	#8,D0
	AND.W	#$0FFF,D0

	MOVE.B	$AA+\1(A0),D2
	AND.W	#$000F,D2
	BEQ	\@SCCOFF
	LSL.W	#2,D2

	MOVE.L	#SCONDA0+(\1*$20),(A1)
	MOVE.W	#16,4(A1)
	CMP.W	#128,D0
	BGE.S	\@SFRC
	SUB.B	$AA+\1(A0),D2
	MOVE.L	#SONDA\1,(A1)
	MOVE.W	#8,4(A1)
	LSL.W	#1,D0
	BNE.S	\@SFRC
	MOVEQ	#2,D0
\@SFRC:	MOVE.W	D0,6(A1)
	MOVE.W	D2,8(A1)

\@SCCFIN:
	ENDM



	CNOP	0,8
EsSCCPlus:
	MOVEM.L	D3-D7/A0-A1,-(SP)

	LEA	SCCKO+$3800,A0
	LEA	SCONDA0,A1

	TST.B	Modo060(A3)		; Mira si es un 060.
	BNE.S	EsSCCP060

	MOVEP	00+32*0(A0),D0
	MOVEP	08+32*0(A0),D1
	MOVEP	16+32*0(A0),D2
	MOVEP	24+32*0(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*0)(A1)
	MOVEP	00+32*1(A0),D0
	MOVEP	08+32*1(A0),D1
	MOVEP	16+32*1(A0),D2
	MOVEP	24+32*1(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*1)(A1)
	MOVEP	00+32*2(A0),D0
	MOVEP	08+32*2(A0),D1
	MOVEP	16+32*2(A0),D2
	MOVEP	24+32*2(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*2)(A1)
	MOVEP	00+32*3(A0),D0
	MOVEP	08+32*3(A0),D1
	MOVEP	16+32*3(A0),D2
	MOVEP	24+32*3(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*3)(A1)
	MOVEP	00+32*4(A0),D0
	MOVEP	08+32*4(A0),D1
	MOVEP	16+32*4(A0),D2
	MOVEP	24+32*4(A0),D3
	MOVEM.L	D0-D3,(32*5)+(16*4)(A1)

	BRA	EsSCCPCont
	CNOP	0,8
EsSCCP060:
	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*0)(A1)
	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*1)(A1)
	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*2)(A1)
	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*3)(A1)
	SCC060	D0
	SCC060	D1
	SCC060	D2
	SCC060	D3
	MOVEM.L	D0-D3,(32*5)+(16*4)(A1)

	LEA	SCCKO+$3800,A0
EsSCCPCont:

	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(A1)
	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(32*1)(A1)
	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(32*2)(A1)
	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(32*3)(A1)
	MOVEM.L	(A0)+,D0-D7
	MOVEM.L	D0-D7,(32*4)(A1)

	LEA	SCCKO+$3800,A0
	MOVE.B	$AF(A0),D1
	BTST	#4,D1
	BEQ	NOSCCP4

	MSCCP2	0,$DFF0A0,SCCP0
	MSCCP2	1,$DFF0B0,SCCP1
	MSCCP2	2,$DFF0C0,SCCP2
	MSCCP2	3,$DFF0D0,SCCP3
	MOVEM.L	(SP)+,D3-D7/A0-A1
	RTS
	CNOP	0,8
NOSCCP4:
	MSCCP	0,$DFF0A0
SCCP0:	MSCCP	1,$DFF0B0
SCCP1:	MSCCP	2,$DFF0C0
SCCP2:	MSCCP	3,$DFF0D0
SCCP3:	MOVEM.L	(SP)+,D3-D7/A0-A1
	RTS



;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------




; -----------------------------------------------------------------
; =================================================================
; *****************************************************************
; ***								***
; ***            Rutinas para manejar CopperLine		***
; ***								***
; *****************************************************************
; =================================================================
; -----------------------------------------------------------------


	CNOP	0,8
ActCopperLine:
	LEA	Regs,A3
	IFD	EDGELOG
	JSR	EdgeL		; (debug) Lilly edge log
	ENDC
	IFD	PERF
	ADDQ.L	#1,AclN			; (perf.bin) rebuilds, and those begun
	MOVE.L	$DFF004,D0		; while the copper may be running the
	LSR.L	#8,D0			; list (the beam inside the display).
	AND.W	#$1FF,D0
	SUB.W	#IniPant,D0
	BCS.S	AclOut
	CMP.W	#212,D0
	BCC.S	AclOut
	ADDQ.L	#1,AclLate
AclOut:
	ENDC
; ----------------------------------=> Pone datos de posible desbordamiento de BG.
	MOVE.W	DesLinY(A3),D1
	OR.B	#$01,(TabRasCMDS.L,D1.W)
	ST	DesLinY+1(A3)
; ----------------------------------<=


; ----------------------------------=> Borra CopperLine de frame anterior.
	MOVE.L	TabRasRESTdos,A0
	MOVE.W	(A0),D0
	BMI.S	AcCoCon0
	MOVE.W	#-1,(A0)+
AcCoBuc0:
	MOVE.W	#$009C,([A0])
	ADDQ.W	#4,A0
	DBF	D0,AcCoBuc0
AcCoCon0:
; ----------------------------------<=

; ----------------------------------=> CopperLine Base.
	MOVE.L	TabRasRESTDos,A2	; Guarda punteros para Borrar CopperLine usados.
	ADDQ.W	#2,A2
	MOVE.L	CopperOptsDos,A3	; Puntero a ChipMen para Rutinas.
	MOVE.L	CopperLineDos,A5	; Puntero a CopperLine actual.

	LEA	TabRasCMDS,A6
	MOVE.W	#(212)-1,D6
	MOVEQ	#0,D7
AcCoBuc:
	TST.B	(A6)+
	BNE	AcCoRut
AcCoRet:
	ADDQ.B	#1,D7
	DBF	D6,AcCoBuc
	JSR	EEPass			; (5.2) SP2 even|even lines' rows.
; ----------------------------------<=




; ----------------------------------=> Intercambia Base de Tablas dobles.
;	MOVE.L	TabRasRESTDos,A0
;	MOVE.L	TabRasRESTUno,TabRasRESTDos
;	MOVE.L	A0,TabRasRESTUno
;
;	MOVE.L	CopperOptsDos,A0
;	MOVE.L	CopperOptsUno,CopperOptsDos
;	MOVE.L	A0,CopperOptsUno
;
;	MOVE.L	CopperLineDos,A0
;	MOVE.L	CopperLineUno,CopperLineDos
;	MOVE.L	A0,CopperLineUno
; ----------------------------------<=
	RTS

; ----------------------------------=>
	CNOP	0,8
AcCoRut:
	MOVE.B	-(A6),D5
	SF	(A6)+

	MOVE.W	D7,D1

	MULU	#(CoppLineSize),D1
	LEA	$0A(A5,D1.W),A4

	MOVE.L	A3,D3
	MOVE.W	D3,(A4)+
	SWAP	D3
	MOVE.W	D3,-6(A4)

	LEA	(CoppLineSize)(A5,D1.W),A4
	MOVE.L	A4,-(SP)

	SUBQ.W	#4,A4
	MOVE.W	#$008A,(A4)

	MOVE.L	A4,(A2)+
	ADDQ.W	#1,([TabRasRESTDos])

	IFEQ	ColorDebug			;*;
	MOVE.L	#$01800A00,(A3)+		;*;
	ENDC					;*;



	BTST	#1,D5			; (4.0) An adjust event here: its R#18,
	BEQ.S	AcCoNoAdj		; R#27 and R#26 are the state the pointer
	MOVE.L	(TabRasDATA.L,D7.W*8),AdjCur	; events from this line on use
	MOVE.L	(TabRasDATA+4.L,D7.W*8),AdjCur+4	; (AcCoRutGBY5, Adj5Calc).
AcCoNoAdj:

	TST.W	D7			; (4.1.2) Line 0: where its plane
	BNE.S	AcCoNoL0		; pointers go (L0Prep, the R#2 flip in
	MOVE.L	A3,L0Blk		; the border shown at once: VDP2L0).
	SF	L0Split
	BRA.S	AcCoL0c
AcCoNoL0:
	BTST	#0,D5			; A pointer event below line 0 (a split).
	BEQ.S	AcCoL0c
	ST	L0Split
AcCoL0c:
	BTST	#0,D5			; (4.6) The last pointer event's line, for
	BEQ.S	AcCoNoGbL		; a SCREEN 8 display-on (AcCoRutBlank).
	MOVE.W	D7,BlGbyLn
AcCoNoGbL:
	LSR.B	#1,D5
	CALLCS	AcCoRutGBY
	TST.W	D7
	BNE.S	AcCoNoL0b
	BSR	L0Prep
AcCoNoL0b:

	LSR.B	#1,D5
	CALLCS	AcCoRutAdjust

	LSR.B	#1,D5
	CALLCS	AcCoRutPal

	LSR.B	#1,D5
	CALLCS	AcCoRutBlank



	IFEQ	ColorDebug			;*;
	MOVE.W	#$0180,(A3)+			;*;
	MOVE.W	ColBorde+2,(A3)+		;*;
	ENDC					;*;


	MOVE.L	(SP)+,D3

	MOVE.W	#$0086,(A3)+
	MOVE.W	D3,(A3)+
	MOVE.W	#$0084,(A3)+		; Retorno Copper 
	SWAP	D3
	MOVE.W	D3,(A3)+

	MOVE.L	#$008A0000,(A3)+

	BRA	AcCoRet
; ----------------------------------<=

; Palette for line D7 (line 0: PalTop, else its OUT9Ab event): one MOVE per
; COLORMSX2 entry (its register; entry k = MSX colour k EOR MCAGA+10), not
; the border's $180 (COLBORDE).
AcCoRutPal:
	TST.B	BMSOn			; (4.0) SCREEN 8 above a pair split: its
	BEQ.S	ACPalDo			; colours are its list's, not the MSX
	CMP.B	#$07,BMSTop		; palette's (nor the blank bank: AcCoBMSw
	BNE.S	ACPalDo			; fills it at the split).
	CMP.W	BMSLine,D7
	BCS.W	ACPalNone
ACPalDo:
	MOVEM.L	D1-D2/D4/A0-A1,-(SP)
	LEA	PalTop,A0
	TST.W	D7
	BEQ.S	ACPalGo
	MOVE.W	PalEvN,D1
ACPalFind:
	SUBQ.W	#1,D1
	BMI.W	ACPalFin
	CMP.W	(PalEvLines.L,D1.W*2),D7
	BNE.S	ACPalFind
	LSL.W	#5,D1
	LEA	(PalEvBuf.L,D1.W),A0
ACPalGo:
	MOVEQ	#0,D4
	MOVE.B	MCAGA+10,D4
	LEA	COLORMSX2,A1
	MOVEQ	#0,D1
ACPalBuc:
	MOVE.W	(A1),D2
	CMP.W	#$0180,D2
	BEQ.S	ACPalNx
	MOVE.W	D2,(A3)+
	MOVE.W	D1,D2
	EOR.B	D4,D2
	AND.W	#$0F,D2
	BNE.S	ACPalCol
	BTST	#5,REGS+DVDP8		; MSX colour 0 with TP off: transparent,
	BNE.S	ACPalCol		; so the border colour (COLBORDE does
	MOVE.W	D4,D2			; the same for the frame; palette[0] here
	AND.W	#$0F,D2			; showed Lilly's yellow colour 0).
ACPalCol:
	MOVE.W	(A0,D2.W*2),(A3)+
ACPalNx:
	ADDQ.W	#4,A1
	ADDQ.W	#1,D1
	CMP.W	#16,D1
	BCS.S	ACPalBuc
	TST.W	D7			; Line 0 on AGA (not SCREEN 8): the blank
	BNE.S	ACPalFin		; bank, colours 32-47, all the border
	CMP.W	#$01FC,MCAGA		; colour (BPLCON3 bank 1, then back).
	BNE.S	ACPalFin
	CMP.B	#$07,REGS+ScrModo
	BEQ.S	ACPalFin
	MOVE.L	#$01062C40,(A3)+
	MOVE.W	#$0180,D1
ACPalBk:
	MOVE.W	D1,(A3)+
	MOVE.W	ColBorde+2,(A3)+
	ADDQ.W	#2,D1
	CMP.W	#$01A0,D1
	BCS.S	ACPalBk
	MOVE.L	#$01060C40,(A3)+
ACPalFin:
	MOVEM.L	(SP)+,D1-D2/D4/A0-A1
ACPalNone:
	RTS

; Display disabled from line D7 (R#1 BL, BlankTab 1): every COLORMSX2
; register to the border colour (bitplane DMA stays on, so the planes' line
; pointers keep moving). Enabled again (BlankTab 2): the palette in effect at
; that line (the last palette event at or above it, else PalTop).
; (4.6) SCREEN 8 on AGA (no pair split) uses all 256 colours, so 16 colours
; left the picture showing (Manbow 2's dim logo copy below its title split):
; there BPLCON0 drops to no planes (COLOR00, SCREEN 8's black, as the
; border) and back to 8 planes. Without planes the bitplane DMA stops, so at
; display on the pointers are set again for this line from the last pointer
; event above it (BlGbyLn: its R#2/R#23, this line's offset), unless the
; line has its own event. One MOVE to blank, 17 at most to show again.
AcCoRutBlank:
	MOVEM.L	D1-D2/D4/A0-A1,-(SP)
	MOVE.B	(BlankTab.L,D7.W),D1
	CLR.B	(BlankTab.L,D7.W)
	CMP.W	#$01FC,MCAGA		; AGA, not SCREEN 8: switch the planes to
	BNE.S	ACBlEcs			; the blank bank (colours 32-47, filled
	CMP.B	#$07,REGS+ScrModo	; at line 0 by AcCoRutPal) and back: one
	BEQ.W	ACBl8			; MOVE each, so it fits in the blanking.
	MOVE.W	#$010C,(A3)+		; BPLCON4 as MASTERCOPPER has it (its
	MOVE.W	MCAGA+10,D2		; BPLAM is R#7's colour: the hardware
	CMP.B	#1,D1			; does the colour EOR), and to blank,
	BNE.S	ACBlOn4			; with the bank bit too (32-47).
	EOR.W	#$2000,D2
ACBlOn4:
	MOVE.W	D2,(A3)+
	BRA.W	ACBlFin
ACBlEcs:
	LEA	COLORMSX2,A1
	MOVEQ	#0,D2
	CMP.B	#1,D1
	BNE.S	ACBlOn
ACBlBuc:
	MOVE.W	(A1),D1
	CMP.W	#$0180,D1
	BEQ.S	ACBlNx
	MOVE.W	D1,(A3)+
	MOVE.W	ColBorde+2,(A3)+
ACBlNx:
	ADDQ.W	#4,A1
	ADDQ.W	#1,D2
	CMP.W	#16,D2
	BCS.S	ACBlBuc
	BRA.S	ACBlFin
ACBlOn:
	CMP.B	#2,D1
	BNE.S	ACBlFin
	LEA	PalTop,A0
	MOVEQ	#0,D1
ACBlEv:
	CMP.W	PalEvN,D1
	BCC.S	ACBlGo
	CMP.W	(PalEvLines.L,D1.W*2),D7
	BCS.S	ACBlGo
	MOVE.W	D1,D4
	LSL.W	#5,D4
	LEA	(PalEvBuf.L,D4.W),A0
	ADDQ.W	#1,D1
	BRA.S	ACBlEv
ACBlGo:
	MOVEQ	#0,D4
	MOVE.B	MCAGA+10,D4
ACBlPal:
	MOVE.W	(A1),D1
	CMP.W	#$0180,D1
	BEQ.S	ACBlPNx
	MOVE.W	D1,(A3)+
	MOVE.W	D2,D1
	EOR.B	D4,D1
	AND.W	#$0F,D1
	BNE.S	ACBlCol
	BTST	#5,REGS+DVDP8		; Colour 0, TP off: the border colour.
	BNE.S	ACBlCol
	MOVE.W	D4,D1
	AND.W	#$0F,D1
ACBlCol:
	MOVE.W	(A0,D1.W*2),(A3)+
ACBlPNx:
	ADDQ.W	#4,A1
	ADDQ.W	#1,D2
	CMP.W	#16,D2
	BCS.S	ACBlPal
ACBlFin:
	MOVEM.L	(SP)+,D1-D2/D4/A0-A1
	RTS
ACBl8:
	TST.B	BMSOn			; (Pair split: colours as before.)
	BNE.W	ACBlEcs
	CMP.B	#1,D1
	BNE.S	ACBl8On
	MOVE.L	#$01000000,(A3)+	; BPLCON0: no planes.
	BRA.S	ACBlFin
ACBl8On:
	CMP.B	#2,D1
	BNE.S	ACBlFin
	MOVE.L	#$01000010,(A3)+	; BPLCON0: 8 planes (as NPLA8).
	CMP.W	BlGbyLn,D7		; Pointers set on this line already.
	BEQ.S	ACBlFin
	MOVE.W	BlGbyLn,D1
	LEA	(TabRasDATA.L,D1.W*8),A0
	BSR	AcCoRutGBY8		; (D1, A0 and A3 only)
	BRA.S	ACBlFin
BlGbyLn:	DC.W	0		; Line of the last pointer event (AcCoRut).

AcCoRutAdjust:
	IFD	EDGELOG
	JSR	EdgeJ		; (debug) Lilly edge log
	ENDC

;	CMP.B	#$07,Regs+ScrModo	; �Es Screen 8?
;	BEQ.S	AcCoAdjRet

	LEA	(TabRasDATA.L,D7.W*8),A0

	MOVE.B	3(A0),D1		; VDP ($12)
	AND.W	#$000F,D1
	BTST	#3,6(A0)		; (5.8.2) R#25 YJK: AdjustBuf's second half,
	BEQ.S	ACAdjNY			; R#18's shift + 4 (YJKADJ); D1 bit 4
	ADD.W	#16,D1			; for ACAdj27.
ACAdjNY:
	MOVE.W	#$0102,(A3)+
	TST.B	V9Fm32			; (4.0) SCREEN 5 on the V9958 scrolling with
	BNE.S	ACAdj5			; R#26: the 32-bit fetch (Adj5Calc).
	MOVEQ	#7,D4			; (4.0) V9958 R#27 shifts the picture
	AND.B	5(A0),D4		; right (openMSX): D lores dots after
	BNE.S	ACAdj27			; the window start = 32 + R#18 shift +
	MOVE.W	(AdjustBuf.W,PC,D1.W*4),(A3)+	; R#27 (AdjustBuf: R#27 = 0).
	BRA.S	ACAdjW
ACAdj5:
	MOVEM.L	D1-D2/D5,-(SP)
	IFD	TURBOR
	TST.B	BMSWide			; (5.8.1) A wide SCREEN 8 top (ACAdj5T).
	BNE	ACAdj5T
ACAdj5n:
	ENDC
	BSR	Adj5Calc		; D1 = delay (1-63)
	MOVE.W	D1,D5
	BSR	AdjCon1
	MOVE.W	D4,(A3)+
	MOVEM.L	(SP)+,D1-D2/D5
	BRA.S	ACAdjW
ACAdj27:
	MOVEM.L	D2/D5,-(SP)
	MOVEQ	#15,D5			; R#18 low nibble: 0 = 0, 1-7 = -1..-7,
	AND.W	D1,D5
	BEQ.S	ACAdjS0			; 8-15 = +8..+1.
	CMP.W	#8,D5
	BCC.S	ACAdjSP
	NEG.W	D5
	BRA.S	ACAdjS0
ACAdjSP:NEG.W	D5
	ADD.W	#16,D5
ACAdjS0:ADD.W	#32,D5
	BTST	#4,D1			; (5.8.2) YJK: + 4.
	BEQ.S	ACAdjS1
	ADDQ.W	#4,D5
ACAdjS1:
	ADD.W	D4,D5			; D (25-51)
	BSR	AdjCon1
	MOVE.W	D4,(A3)+
	MOVEM.L	(SP)+,D2/D5
ACAdjW:

	MOVE.W	VERPAN+2,D4
	MOVE.B	(AdjustBuf+2.w,PC,D1.W*4),D4
	BTST	#1,6(A0)		; (4.0) R#25 MSK: the left 8 dots are
	BEQ.S	ACAdjM0			; border (where R#27 brings in what the
	TST.B	MaskL			; Amiga fetched before the line), always
	BNE.S	ACAdjM0			; (4.2; the mask option's 8 or 16 dots
	ADD.B	#EDGEL0+8,D4		; cover them too).
	BRA.S	ACAdjM1
ACAdjM0:
	ADD.B	MaskL,D4		; (Mask screen edges, as Act_Adjust.)
ACAdjM1:
	MOVE.W	#$008E,(A3)+
	MOVE.W	D4,(A3)+

	MOVE.W	VERPAN+6,D4
	MOVE.B	(AdjustBuf+2.w,PC,D1.W*4),D4
	SUB.B	MaskR,D4
	MOVE.W	#$0090,(A3)+
	MOVE.W	D4,(A3)+
AcCoAdjRet:
	RTS

	CNOP	0,8
; R#18's horizontal adjust (low nibble): BPLCON1, then the window's
; horizontal start (DIWSTRT/DIWSTOP low byte); index 0-15 = the nibble,
; 16-31 = the nibble with YJK on (below).
AdjustBuf:
	DC.W	$8800,$A100	;  0
	DC.W	$44FF,$A000	; -1
	DC.W	$44EE,$9F00	; -2
	DC.W	$44DD,$9E00	; -3
	DC.W	$44CC,$9D00	; -4
	DC.W	$44BB,$9C00	; -5
	DC.W	$44AA,$9B00	; -6
	DC.W	$4499,$9A00	; -7
	DC.W	$8888,$A900	;  8
	DC.W	$8877,$A800	;  7
	DC.W	$8866,$A700	;  6
	DC.W	$8855,$A600	;  5
	DC.W	$8844,$A500	;  4
	DC.W	$8833,$A400	;  3
	DC.W	$8822,$A300	;  2
	DC.W	$8811,$A200	;  1
; (5.8.2) YJK (R#25 bit 3): the V9958 delays the picture 4 dots, so
; R#18's shift + 4 (openMSX VDP::execHorAdjust; YJKADJ). Index 16 + the
; nibble; BPLCON1 for a delay of 32 + shift, the window from $A1 + shift.
	DC.W	$8844,$A500	;  0: 0 + 4 = +4
	DC.W	$8833,$A400	;  1: -1 + 4 = +3
	DC.W	$8822,$A300	;  2: -2 + 4 = +2
	DC.W	$8811,$A200	;  3: -3 + 4 = +1
	DC.W	$8800,$A100	;  4: -4 + 4 = 0
	DC.W	$44FF,$A000	;  5: -5 + 4 = -1
	DC.W	$44EE,$9F00	;  6: -6 + 4 = -2
	DC.W	$44DD,$9E00	;  7: -7 + 4 = -3
	DC.W	$88CC,$AD00	;  8: +8 + 4 = +12
	DC.W	$88BB,$AC00	;  9: +7 + 4 = +11
	DC.W	$88AA,$AB00	; 10: +6 + 4 = +10
	DC.W	$8899,$AA00	; 11: +5 + 4 = +9
	DC.W	$8888,$A900	; 12: +4 + 4 = +8
	DC.W	$8877,$A800	; 13: +3 + 4 = +7
	DC.W	$8866,$A700	; 14: +2 + 4 = +6
	DC.W	$8855,$A600	; 15: +1 + 4 = +5

AdjustBuf2:
	DC.W	$CC77,$78B8	;  0
	DC.W	$CC66,$77B7	; -1
	DC.W	$CC55,$76B6	; -2
	DC.W	$CC44,$75B5	; -3
	DC.W	$CC33,$74B4	; -4
	DC.W	$CC22,$73B3	; -5
	DC.W	$CC11,$72B2	; -6
	DC.W	$CC00,$71B1	; -7
	DC.W	$CCFF,$80C0	;  8
	DC.W	$CCEE,$7FBF	;  7
	DC.W	$CCDD,$7EBE	;  6
	DC.W	$CCCC,$7DBD	;  5
	DC.W	$CCBB,$7CBC	;  4
	DC.W	$CCAA,$7BBB	;  3
	DC.W	$CC99,$7ABA	;  2
	DC.W	$CC88,$79B9	;  1

	IFD	TURBOR
; (5.8.1) A wide SCREEN 8 top's line (BMSWide, above BMSLine): its own step
; and delay (Adj8TCalc), and its pointers again when R#26/R#27 changed on a
; line without a pointer event (from the last one's R#23).
ACAdj5T:
	CMP.W	BMSLine,D7
	BCC	ACAdj5n
	BSR	Adj8TCalc
	MOVE.W	D1,D5
	BSR	AdjCon1
	MOVE.W	D4,(A3)+
	CMP.W	BlGbyLn,D7
	BEQ.S	ACAdj5w
	MOVE.L	A0,-(SP)
	MOVE.W	BlGbyLn,D1
	LEA	(TabRasDATA.L,D1.W*8),A0
	BSR	AcCoGBY8W
	MOVE.L	(SP)+,A0
ACAdj5w:
	MOVEM.L	(SP)+,D1-D2/D5
	BRA	ACAdjW
	ENDC

; (4.0) BPLCON1 for a delay of D5.W lores dots (0-63), both playfields:
; bits 0-3 of D in PFxH2-5, bit 4 in PFxH6, bit 5 in PFxH7. Out: D4.W.
; Uses D2.
AdjCon1:
	MOVE.W	D5,D2
	AND.W	#15,D2
	MOVE.W	D2,D4
	LSL.W	#4,D4
	OR.W	D2,D4
	BTST	#4,D5
	BEQ.S	AdjCon1b6
	OR.W	#$4400,D4
AdjCon1b6:
	BTST	#5,D5
	BEQ.S	AdjCon1b7
	OR.W	#$8800,D4
AdjCon1b7:
	RTS

; (4.0) SCREEN 5 on the V9958 (32-bit fetch, FMODE $D): the data offset at
; the window's left edge is W = (8*(R#26 & 31) - R#27 - s18) & 255 (s18 is
; R#18's shift, + 4 with YJK, which also moves the window), from AdjCur (the
; adjust event in effect: +3 R#18, +5 R#27, +6 R#25, +7 R#26). Out: D1.W =
; BPLCON1 delay, D2.W = bytes to add to the plane pointers (0, 4, .., 28;
; SP2 .., 60). Uses D1, D2.
; (4.1.2) The 32-bit fetch runs from DDFSTRT $38 (DdfSync), aligned to its
; 16-cycle unit, so the hardware delay is BPLCON1 & 31 (AGA takes it modulo
; the fetch width) and the window's left edge shows fetched dot 32 - delay.
; (At DDFSTRT $40, 8 cycles into a unit, it was (BPLCON1 + 16) & 31: delays
; 1..15 put the picture 32 dots right, a column of the copy at the left.)
; So f = ((W - 1) & 31) + 1 (1..32), k = (W - f) >> 5, delay 32 - f (0..31):
; the window shows fetched dots f..f+255, inside the 36 fetched bytes.
; With 32-byte plane rows (PlMode 0) the dots past the row show the next
; row's start; the 64-byte rows (1) and the pair rows (2) make that the
; wrap (Docs/msx2plus_phase2.md, section 3).
Adj5Calc:
	MOVEQ	#0,D2
	MOVE.B	AdjCur+7,D2		; R#26
	AND.W	#31,D2
	TST.B	Adj5EE			; (5.2) An SP2 even|even line: 32.
	BNE.S	Adj5Nn
	CMP.B	#2,PlMode		; (4.0) SP2 (layout 2): 64 steps over
	BNE.S	Adj5Nn			; the 512-dot pair row.
	MOVE.B	AdjCur+7,D2
	AND.W	#63,D2
Adj5Nn:	LSL.W	#3,D2			; 8n
	MOVEQ	#7,D1
	AND.B	AdjCur+5,D1		; R#27
	SUB.W	D1,D2
	MOVEQ	#15,D1
	AND.B	AdjCur+3,D1		; R#18 low nibble -> s18
	BEQ.S	Adj5S0
	CMP.W	#8,D1
	BCC.S	Adj5SP
	NEG.W	D1			; 1-7: -1..-7
	BRA.S	Adj5S0
Adj5SP:	NEG.W	D1
	ADD.W	#16,D1			; 8-15: +8..+1
Adj5S0:	BTST	#3,AdjCur+6		; (5.8.2) R#25 YJK: the V9958 delays the
	BEQ.S	Adj5Y0			; picture 4 dots: s18 + 4 (YJKADJ).
	ADDQ.W	#4,D1
Adj5Y0:	SUB.W	D1,D2
	MOVE.W	#255,D1			; The line's dots less one: 255, or 511
	TST.B	Adj5EE			; for SP2 (5.2: not an even|even line).
	BNE.S	Adj5Mk
	CMP.B	#2,PlMode
	BNE.S	Adj5Mk
	MOVE.W	#511,D1
Adj5Mk:	SUBQ.W	#1,D2			; (W - 1) & mask: W = 0 takes the last
	AND.W	D1,D2			; step and the row's copy.
	MOVEQ	#31,D1
	AND.W	D2,D1			; f - 1 (0..31)
	SUB.W	D1,D2			; 32k
	LSR.W	#3,D2			; 4k bytes
	NEG.W	D1
	ADD.W	#31,D1			; delay 32 - f (0..31)
	RTS

; (4.0) Mode5Mod: D0.W = the per-line BPLxMOD of the SCREEN 5 copper
; (TabCop5 and C5AGA; COPPER6 shares TabCop5): -8 with the 64-bit fetch,
; 32-W5FETCH with the 32-bit one (ModoGfx5). Written only when it changes,
; so never on ECS (its tables hold 0 and it never asks for another value).
; Uses D0, D1, A0.
Mode5Mod:
	CMP.W	Mod5Cur,D0
	BEQ.S	Mode5ModX
	MOVE.W	D0,Mod5Cur
	MOVE.W	D0,C5AGA+2
	MOVE.W	D0,C5AGA+6
	LEA	TabCop5+6,A0
	MOVE.W	#(212+1)-1,D1
Mode5ModB:
	MOVE.W	D0,(A0)
	MOVE.W	D0,4(A0)
	ADD.W	#TabCop5Add,A0
	DBF	D1,Mode5ModB
Mode5ModX:
	RTS

	INCLUDE	"AmiMSX_V9958_v4.asm"	; (4.0) MSX2+ phase 2: wide SCREEN 5 layouts.
	INCLUDE	"AmiMSX_Yjk_v5.asm"	; (5.2) YJK (SCREEN 10-12) on SCREEN 8.
	INCLUDE	"AmiMSX_Asx_v5.asm"	; (5.2) ASCII16-X cartridges.
	INCLUDE	"AmiMSX_Neo_v5.asm"	; (5.4) NEO-16 cartridges.
	INCLUDE	"AmiMSX_Sram_v6.asm"	; (6.2) cartridge SRAM
	INCLUDE	"AmiMSX_Scc_v6.asm"	; (6.3) The SCC read back.
	IFND	NO_PACSRAM
	INCLUDE	"AmiMSX_Pac_v5.asm"	; (5.3) The FM-PAC's SRAM.
	ENDC
	IFND	NOFDC
	INCLUDE	"AmiMSX_Fdc_v5.asm"	; (5.6) WD2793 floppy controller.
	ENDC

; ----------------------------------<=



	CNOP	0,8
AcCoRutGBY:
	LEA	(TabRasDATA.L,D7.W*8),A0
	TST.B	BMSOn			; (4.0) Pair split: the top from SCREENP;
	BNE.S	AcCoGBYbm		; at the split line the bottom's state.
AcCoGBYm:
	MOVEQ	#0,D1
	MOVE.B	Regs+ScrModo,D1
	JMP	([TabScrBGY.W,PC,D1.W*4])
AcCoGBYbm:
	CMP.W	BMSLine,D7
	BCC.S	AcCoGBYbb
	MOVEQ	#0,D1
	MOVE.B	BMSTop,D1
	JMP	([TabScrBGYT.W,PC,D1.W*4])
AcCoGBYbb:
	BNE.S	AcCoGBYm
	BRA	AcCoBMSw		; (it emits the bottom's pointers too)
ActCopRet:
	RTS

; (4.1.2) A page flip (R#2) written in the border, before the display, is
; shown from that display's first line on a real MSX. AmiMSX shows the copper
; list built after the frame (ActCopperLine) while the Z80 runs the next one,
; but VRAM writes and VDP commands land in the planes at once: a game that
; flips in the border and then restores (or redraws) the page it just hid
; (Barbarian: triple-buffered pages, HMMM restores the old page at line 29)
; showed that page half-erased for an Amiga frame whenever the Z80 got there
; before the beam (PiStorm: the fighters flickered, see-through). Here line
; 0's pointer block (L0Blk, in the list just built) is computed for each
; page with the line's R#23 (L0Tab); VDP2L0 copies the new page's block over
; it when R#2 is written in the border. Bitmap modes only, no pair split.
; With a slow CPU the beam is usually past line 0 by then: no change.
L0Prep:
	SF	L0Arm
	IFD	NOL0			; (debug: the 4.1.2 behaviour)
	RTS
	ENDC
	IFD	TURBOR			; (turbo R) Line 0 from SCREENP (G3TPrep,
	TST.B	G3TOn			; MCBDraw's band at the top): not a
	BNE	L0PrX			; page's block.
	TST.B	MCBOn
	BEQ.S	L0PrT
	TST.W	MCBLo
	BEQ	L0PrX
L0PrT:
	ENDC
	TST.B	BMSOn
	BNE	L0PrX
	MOVE.B	Regs+ScrModo,D1		; SCREEN 5, 6, 7, 8 (TabScrBGY 3, 4, 5, 7).
	CMP.B	#3,D1
	BCS	L0PrX
	CMP.B	#7,D1
	BHI	L0PrX
	CMP.B	#6,D1
	BEQ	L0PrX
	MOVE.B	D1,L0Mode
	MOVE.L	A3,D1
	SUB.L	L0Blk,D1
	BEQ	L0PrX
	CMP.L	#L0TABSZ,D1
	BHI	L0PrX
	LSR.W	#2,D1
	SUBQ.W	#1,D1
	MOVE.W	D1,L0Len		; Longs - 1.
	MOVEM.L	D0-D2/D5/A0/A3,-(SP)
	ST	EENoTrk			; (5.2) (EEGby5: no runs from these)
	MOVE.B	TabRasDATA+1,D5
	MOVE.B	TabRasDATA+4,L0R23
	LEA	L0Tab,A3
	MOVEQ	#0,D0
L0PrL:	MOVE.B	D5,D1
	AND.B	#$9F,D1
	OR.B	D0,D1
	MOVE.B	D1,TabRasDATA+1
	MOVE.L	A3,-(SP)
	BSR	AcCoRutGBY
	MOVE.L	(SP)+,A3
	LEA	L0TABSZ(A3),A3
	ADD.B	#$20,D0
	CMP.B	#$80,D0
	BNE.S	L0PrL
	MOVE.B	D5,TabRasDATA+1
	AND.B	#$60,D5
	MOVE.B	D5,L0Page
	MOVE.B	L0R23,D0		; One line's step: page 0 with R#23 = 0
	CLR.B	TabRasDATA+4		; and 1 (the first plane's pointer).
	AND.B	#$9F,TabRasDATA+1
	CMP.B	#2,PlMode		; (5.2) SP2 layout: page 1's pair rows
	BNE.S	L0PrS1			; (page 0's lines are EEBuf's, one per
	OR.B	#$20,TabRasDATA+1	; display line whatever R#23).
L0PrS1:
	LEA	L0Tmp,A3
	BSR	AcCoRutGBY
	MOVE.B	#1,TabRasDATA+4
	LEA	L0Tmp+L0TABSZ,A3
	BSR	AcCoRutGBY
	MOVE.B	D0,TabRasDATA+4
	MOVE.B	D5,TabRasDATA+1
	MOVE.W	L0Tmp+L0TABSZ+6,D0	; (Block: MOVE lo at +0/+2, MOVE hi at
	SWAP	D0			; +4/+6.)
	MOVE.W	L0Tmp+L0TABSZ+2,D0
	MOVE.W	L0Tmp+6,D1
	SWAP	D1
	MOVE.W	L0Tmp+2,D1
	SUB.L	D1,D0
	MOVE.W	D0,L0Strd
	SF	EENoTrk
	MOVEM.L	(SP)+,D0-D2/D5/A0/A3
	MOVE.L	A5,L0Lines		; The list on screen next (CopperLineDos)
	MOVE.L	TabRasRESTDos,L0Rest	; and its slot-restore table.
	MOVE.W	#-1,L0LateLn
	ST	L0Arm
L0PrX:	RTS

L0TABSZ=64
L0Blk:	DC.L	0			; Line 0's pointer MOVEs in the list.
L0Len:	DC.W	0			; Their size in longs - 1.
L0Arm:	DC.B	0			; FFh: from the list's build to the next
					; display start (MiraInter0).
L0Mode:	DC.B	0			; ScrModo it was built for.
L0R23:	DC.B	0			; R#23 it was built with.
L0Page:	DC.B	0			; and R#2's page bits.
L0Split:	DC.B	0		; FFh: the list has pointer events below line 0.
	EVEN
L0Strd:	DC.W	0			; One MSX line's pointer step.
L0Lines:	DC.L	0		; CopperLine list and TabRasREST table
L0Rest:	DC.L	0			; of the list just built.
L0LateLn:	DC.W	-1		; L0Late's line this border (-1: none).
L0LateNew:	DC.B	0
	EVEN
L0Sv:	DS.L	8
	CNOP	0,4
L0Tab:	DS.B	4*L0TABSZ		; Line 0's block for page 0, 1, 2, 3.
L0Tmp:	DS.B	2*L0TABSZ

; From VDP2 (a Z80 handler: no stack), L0Arm set, D2 = R#2. Ends at
; VDP2NoL0 (D1 free).
VDP2L0:
	MOVE.B	Regs+ScrModo,D1
	CMP.B	L0Mode,D1
	BNE	VDP2L0X
	MOVE.B	VDPLinY(A3),D1		; (R#23 changed in the border too: the
	CMP.B	L0R23,D1		; table is stale, leave it.)
	BNE	VDP2L0X
	MOVEM.L	D0-D4/A0-A2,L0Sv
	MOVEQ	#$60,D0
	AND.B	D2,D0
	ADD.W	D0,D0			; Page * 64 (L0TABSZ).
	LEA	L0Tab,A0
	ADD.W	D0,A0
	MOVE.L	A0,A2
	MOVE.L	L0Blk,A1
	MOVE.W	L0Len,D0
VDP2L0L:
	MOVE.L	(A0)+,(A1)+
	DBF	D0,VDP2L0L
; The beam already inside the display (a slower CPU, or a long render): line
; 0's block has run for this Amiga frame. A pointer event a few lines below
; the beam (L0Late, chip RAM; its slot is restored by the next build as any
; other) shows the new page from there on. Only where the line list has no
; event of its own there and the page doesn't wrap (R#23 + line < 256).
	MOVE.W	L0LateLn,D1		; Again in the same border: refill it.
	BPL.S	VDP2L0R
	MOVEQ	#$60,D0			; The page the list shows already: no
	AND.B	D2,D0			; change.
	CMP.B	L0Page,D0
	BEQ	VDP2L0Y
	TST.B	L0Split			; Only in a list with no pointer event
	BNE	VDP2L0Y			; below line 0: a split's page stays.
	MOVE.L	$DFF004,D1
	LSR.L	#8,D1
	AND.W	#$1FF,D1
	SUB.W	#IniPant,D1		; Display line (about).
	BMI	VDP2L0Y			; Before the display: line 0 still to come.
	ADDQ.W	#4,D1			; (margin: the copper may be ahead)
	CMP.W	#200,D1
	BCC	VDP2L0Y			; At the bottom: next frame has line 0.
	MOVEQ	#0,D3
	MOVE.B	L0R23,D3
	ADD.W	D1,D3
	CMP.W	#256,D3
	BCC	VDP2L0Y
	MOVE.W	D1,D3
	LSL.W	#4,D3			; CoppLineSize
	MOVE.L	L0Lines,A1
	ADD.W	D3,A1			; The slot.
	CMP.W	#$009C,$0C(A1)		; An event of its own: leave it.
	BNE	VDP2L0Y
	MOVE.W	D1,L0LateLn
	BSET	#0,L0LateNew		; (register the slot below)
VDP2L0R:
	MOVE.W	D1,D3
	LSL.W	#4,D3
	MOVE.L	L0Lines,A1
	ADD.W	D3,A1
	MOVE.W	L0Strd,D3
	MULS	D1,D3			; Pointer step to that line.
	LEA	L0Late,A0
	MOVE.W	L0Len,D0
	ADDQ.W	#1,D0
	LSR.W	#1,D0
	SUBQ.W	#1,D0			; Planes - 1 (MOVE lo, MOVE hi pairs).
VDP2L0P:
	MOVE.W	6(A2),D4		; hi
	SWAP	D4
	MOVE.W	2(A2),D4		; lo
	ADD.L	D3,D4
	MOVE.W	(A2),(A0)+
	MOVE.W	D4,(A0)+
	SWAP	D4
	MOVE.W	4(A2),(A0)+
	MOVE.W	D4,(A0)+
	ADDQ.W	#8,A2
	DBF	D0,VDP2L0P
	IFD	L0DEBUG			; (debug: a red border from that line)
	MOVE.L	#$01800F00,(A0)+
	ENDC
	LEA	CoppLineSize(A1),A2	; Back to the next slot (as AcCoRut).
	MOVE.L	A2,D3
	MOVE.W	#$0086,(A0)+
	MOVE.W	D3,(A0)+
	SWAP	D3
	MOVE.W	#$0084,(A0)+
	MOVE.W	D3,(A0)+
	MOVE.L	#$008A0000,(A0)+
	BCLR	#0,L0LateNew
	BEQ.S	VDP2L0Y			; (A refill: the slot is set already.)
	MOVE.L	#L0Late,D3		; The slot jumps to it.
	MOVE.W	D3,$0A(A1)
	SWAP	D3
	MOVE.W	D3,$06(A1)
	MOVE.W	#$008A,$0C(A1)
	LEA	$0C(A1),A1		; For the next build's restore.
	MOVE.L	L0Rest,A0
	ADDQ.W	#1,(A0)
	MOVE.W	(A0),D3
	MOVE.L	A1,2(A0,D3.W*4)
	IFD	PERF
	ADDQ.L	#1,L0LateN
	ENDC
VDP2L0Y:
	MOVEM.L	L0Sv,D0-D4/A0-A2
VDP2L0X:
	JMP	VDP2NoL0
	IFD	PERF
L0LateN:	DC.L	0
	ENDC


	CNOP	0,4
	IFD	TURBOR
; (turbo R) A line of a character band in a SCREEN 5 render (G3TPrep's
; SCREEN 4 top, MCBDraw's SCREEN 3 bottom): its row in the band planes (planes
; 0/1 from G3TPB, 2/3 from G3TPB+4, G3TPD apart), with the R#26/R#27 step as
; below.
AcCoG3T:
	MOVEM.L	D0/D2,-(SP)
	MOVEQ	#0,D0
	MOVE.W	D7,D0
	MULU	PlStrideW,D0
	TST.B	V9Fm32
	BEQ.S	AcCoG3Tn
	BSR	Adj5Calc
	ADD.L	D2,D0
AcCoG3Tn:
	MOVE.L	D0,D1
	ADD.L	G3TPB,D1
	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	G3TPD,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	MOVE.L	D0,D1
	MOVEM.L	(SP)+,D0/D2
	ADD.L	G3TPB+4,D1
	MOVE.W	#$00EA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	G3TPD,D1
	MOVE.W	#$00EE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00EC,(A3)+
	MOVE.W	D1,(A3)+
	RTS
	ENDC
AcCoRutGBY5:
	IFD	TURBOR
	TST.B	G3TOn
	BEQ.S	AcCoG5N
	CMP.W	G3TLine,D7
	BCS	AcCoG3T
AcCoG5N:
	TST.B	MCBOn			; The SCREEN 3 band's lines (MCBDraw,
	BEQ.S	AcCoG5M			; MCBLo to MCBHi - 1): SCREENP too.
	CMP.W	MCBLo,D7
	BCS.S	AcCoG5M
	CMP.W	MCBHi,D7
	BCS	AcCoG3T
AcCoG5M:
	ENDC
	MOVE.B	1(A0),D1	; VDP (2)
	AND.W	#$0060,D1
	LSL.W	#3,D1
	MOVE.B	4(A0),D1	; VDP ($17)
	ADD.B	D7,D1

	MOVEM.L	D0/D2,-(SP)		; (4.0) Layouts: the line's offset
	MOVEQ	#0,D0			; (Pl5DispOff: 32- or 64-byte rows, or
	MOVE.W	D1,D0			; the SP2 pair row), and with V9958 R#26
	JSR	EEGby5			; (5.2) (an SP2 even|even line: EEBuf)
	BNE	AcCoGBY5E
	JSR	Pl5DispOff		; the pointers step by the adjust state
	ADD.L	#SCR0,D0		; in effect (AdjCur, Adj5Calc).
	TST.B	V9Fm32			; (4.1.2: only with the 32-bit fetch.)
	BEQ.S	AcCoGBY5n
	BSR	Adj5Calc
	ADD.L	D2,D0			; (5.2: a long add, D2 is 0-60)
AcCoGBY5n:
	MOVE.L	D0,D1
	MOVEM.L	(SP)+,D0/D2

NexBpl5=(32*1024)

	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	PlSizeL,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	PlSizeL,D1
	MOVE.W	#$00EA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	PlSizeL,D1
	MOVE.W	#$00EE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00EC,(A3)+
	MOVE.W	D1,(A3)+
	RTS
AcCoGBY5E:				; (5.2) EEBuf: planes 0 and 1 64 bytes
	MOVE.L	D0,D1			; apart in EEBufA, 2 and 3 in EEBufB.
	MOVEM.L	(SP)+,D0/D2
	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#64,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#EEBufB-EEBufA-64,D1
	MOVE.W	#$00EA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#64,D1
	MOVE.W	#$00EE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00EC,(A3)+
	MOVE.W	D1,(A3)+
	RTS


	CNOP	0,4
AcCoRutGBY6:
	MOVE.B	1(A0),D1	; VDP (2)
	AND.W	#$0060,D1
	LSL.W	#3,D1
	MOVE.B	4(A0),D1	; VDP ($17)
	ADD.B	D7,D1

	MULU	#64,D1
	ADD.L	#SCR0,D1

NexBpl6=(64*1024)

	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl6,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	RTS


	CNOP	0,4
AcCoRutGBY7:
	MOVE.B	1(A0),D1	; VDP (2)
	AND.W	#$0020,D1
	LSL.W	#3,D1
	MOVE.B	4(A0),D1	; VDP ($17)
	ADD.B	D7,D1

	MULU	#64,D1
	ADD.L	#SCR0,D1

NexBpl7=(64*512)

	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl7,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl7,D1
	MOVE.W	#$00EA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl7,D1
	MOVE.W	#$00EE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00EC,(A3)+
	MOVE.W	D1,(A3)+
	RTS


	CNOP	0,4
AcCoRutGBY8:
	MOVE.B	1(A0),D1	; VDP (2)
	AND.W	#$0020,D1
	LSL.W	#3,D1
	MOVE.B	4(A0),D1	; VDP ($17)
	ADD.B	D7,D1

	MULU	#32,D1
	ADD.L	#SCR0,D1

NexBpl8=(32*512)

	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl8,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl8,D1
	MOVE.W	#$00EA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl8,D1
	MOVE.W	#$00EE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00EC,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl8,D1
	MOVE.W	#$00F2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00F0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl8,D1
	MOVE.W	#$00F6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00F4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl8,D1
	MOVE.W	#$00FA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00F8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl8,D1
	MOVE.W	#$00FE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00FC,(A3)+
	MOVE.W	D1,(A3)+
	RTS


; (4.0) Pair split: the lines above the split come from SCREENP (the top
; page as BMSConv8 / BMSConv5 convert it: 256 lines of 32 bytes a plane,
; BMSPAGE apart, no page bits), with the line's R#23.
	CNOP	0,4
AcCoRutGBY5T:
	MOVEQ	#0,D1
	MOVE.B	4(A0),D1	; VDP ($17)
	ADD.B	D7,D1
	LSL.W	#5,D1
	ADD.L	#SCREENP,D1
	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00EA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00EE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00EC,(A3)+
	MOVE.W	D1,(A3)+
	RTS
	CNOP	0,4
AcCoRutGBY8T:
	IFD	TURBOR
	TST.B	BMSWide			; (5.8.1) Scrolled with R#26/R#27.
	BNE	AcCoGBY8W
	ENDC
	MOVEQ	#0,D1
	MOVE.B	4(A0),D1	; VDP ($17)
	ADD.B	D7,D1
	LSL.W	#5,D1
	ADD.L	#SCREENP,D1
	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00EA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00EE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00EC,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00F2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00F0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00F6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00F4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00FA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00F8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	MOVE.W	#$00FE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00FC,(A3)+
	MOVE.W	D1,(A3)+
	RTS

	IFD	TURBOR
; (5.8.1) A SCREEN 8 (YJK) top above a V9958 SCREEN 5 bottom that scrolls
; with R#26 (BMSWide). The V9958 scrolls SCREEN 8 as SCREEN 5: the line
; shows dots W..W+255 of the row, wrapped, with W = (8*(R#26 & 31) - R#27 -
; s18) & 255 (Adj8TCalc). The frame runs the bottom's 32-bit fetch from
; DDFSTRT $38 (BMSPost, DdfSync), so the pointers step 4 bytes into the
; 64-byte row (BMSConv8: each row twice) and BPLCON1 does the rest, as for
; SCREEN 5's layout 1. Before, the top took Adj5Calc's delay (AcCoRutAdjust
; with V9Fm32) without the step, the wrap or that window: Criterion's
; rotating planet above its title logo (vblank R#26/R#27 = 1Fh/06h, one dot
; every 8 frames) stopped short on the right and jumped back every 32 dots.
; SP2 (R#25 bit 0) is not modelled here: one page, R#26 & 31.
; In: A0 = the line's events (R#23 at 4), D7 = the line. Uses D1.
	CNOP	0,4
AcCoGBY8W:
	MOVE.L	D2,-(SP)
	BSR.S	Adj8TCalc		; D2 = bytes into the row.
	MOVEQ	#0,D1
	MOVE.B	4(A0),D1		; VDP ($17)
	ADD.B	D7,D1
	LSL.L	#6,D1
	ADD.W	D2,D1
	ADD.L	#SCREENP,D1
	MOVE.W	#$00E0,D2
AcCoG8WL:
	MOVE.W	D2,(A3)+
	SWAP	D1
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADDQ.W	#2,D2
	MOVE.W	D2,(A3)+
	MOVE.W	D1,(A3)+
	ADDQ.W	#2,D2
	ADD.L	#2*BMSPAGE,D1
	CMP.W	#$0100,D2
	BNE.S	AcCoG8WL
	MOVE.L	(SP)+,D2
	RTS
; (5.8.1) Adj8TCalc: Adj5Calc for the wide SCREEN 8 top (one 256-dot page,
; whatever the bottom's layout): from AdjCur, D1.W = BPLCON1 delay (0-31),
; D2.W = bytes to add to the plane pointers (0, 4, .., 28).
Adj8TCalc:
	MOVEQ	#31,D2
	AND.B	AdjCur+7,D2		; R#26
	LSL.W	#3,D2
	MOVEQ	#7,D1
	AND.B	AdjCur+5,D1		; R#27
	SUB.W	D1,D2
	MOVEQ	#15,D1
	AND.B	AdjCur+3,D1		; R#18 low nibble -> s18
	BEQ.S	Adj8TS0
	CMP.W	#8,D1
	BCC.S	Adj8TSP
	NEG.W	D1			; 1-7: -1..-7
	BRA.S	Adj8TS0
Adj8TSP:NEG.W	D1
	ADD.W	#16,D1			; 8-15: +8..+1
Adj8TS0:BTST	#3,AdjCur+6		; (5.8.2) R#25 YJK: the V9958 delays the
	BEQ.S	Adj8TY0		; picture 4 dots: s18 + 4 (YJKADJ).
	ADDQ.W	#4,D1
Adj8TY0:SUB.W	D1,D2
	SUBQ.W	#1,D2			; (W - 1) & 255: W = 0 takes the last
	AND.W	#255,D2			; step and the row's copy.
	MOVEQ	#31,D1
	AND.W	D2,D1			; f - 1 (0..31)
	SUB.W	D1,D2			; 32k
	LSR.W	#3,D2			; 4k bytes
	NEG.W	D1
	ADD.W	#31,D1			; delay 32 - f (0..31)
	RTS
	ENDC

; (4.0) Pair split, at the split line and before the bottom's plane
; pointers: the bottom mode's state, since the frame runs the top mode's
; list. SCREEN 5 below SCREEN 8: 4 planes, SCREEN 5's BPLCON4, then the
; colours SCREEN 8's 256 took: the 16 of the palette in effect at this
; line (PalTop or the last palette event above), the sprites' 16 (16-31,
; as MASTERCOPPER) and the blank bank (32-47, the border colour; first
; when this line is blanked by R#1 BL). SCREEN 8 below SCREEN 5: 8
; planes, its BPLCON4 and its colours 0-47 back from Scr8Pal (MSX2 only:
; the fetch is 64-bit and the modulo -8 on both sides there). About 60
; MOVEs: the first part of the split
; line can show them arriving.
	CNOP	0,4
AcCoBMSw:
	MOVEM.L	D1-D2/D4/A0-A1,-(SP)
	CMP.B	#$07,BMSBot
	BEQ	ACBMSw8
	MOVE.L	#$01004000,(A3)+	; BPLCON0: 4 planes.
	MOVE.W	#$01FC,(A3)+		; FMODE and the modulo of SCREEN 5's
	MOVE.W	#$000F,(A3)+		; fetch: 64-bit and -8, or on the V9958
	MOVE.W	#$0108,(A3)+		; (V9Scr5) 32-bit and Mod5Cur (MSX2+
	MOVE.W	#-8,(A3)+		; step 2).
	MOVE.W	#$010A,(A3)+
	MOVE.W	#-8,(A3)+
	TST.B	V9Scr5
	BEQ.S	ACBMSwFmX
	MOVE.W	Mod5Cur,-6(A3)		; (the layout's modulo for either fetch)
	MOVE.W	Mod5Cur,-2(A3)
	TST.B	V9Fm32			; (4.1.2: 32-bit only once R#26 scrolls)
	BEQ.S	ACBMSwFmX
	MOVE.W	#$000D,-10(A3)
	MOVE.L	#$00920038,(A3)+	; (5.8) and its window, DDFSTRT $38 to
	MOVE.L	#$009400B0,(A3)+	; $B0 (DdfSync): the top's list ran $40,
					; where the AGA delay is (BPLCON1 + 16) & 31
					; and Adj5Calc's lines show 32 dots right
					; (Criterion's title: SCREEN 12 above 5).
					; MASTERCOPPER sets the top's ($40) again.
ACBMSwFmX:
	MOVE.W	#$010C,(A3)+		; BPLCON4 as MASTERCOPPER.
	MOVE.W	MCAGA+10,(A3)+
	BSR	ACBMSwPtr		; the bottom's plane pointers before the
	CMP.B	#1,(BlankTab.L,D7.W)	; colours (review R2 2)
	BNE.S	ACBMSwPal
	BSR.W	ACBMSwBlank
ACBMSwPal:
	LEA	PalTop,A0		; The palette in effect at this line.
	MOVEQ	#0,D1
ACBMSwEv:
	CMP.W	PalEvN,D1
	BCC.S	ACBMSwGo
	CMP.W	(PalEvLines.L,D1.W*2),D7
	BCS.S	ACBMSwGo
	MOVE.W	D1,D4
	LSL.W	#5,D4
	LEA	(PalEvBuf.L,D4.W),A0
	ADDQ.W	#1,D1
	BRA.S	ACBMSwEv
ACBMSwGo:
	MOVEQ	#0,D4
	MOVE.B	MCAGA+10,D4
	LEA	COLORMSX2,A1
	MOVEQ	#0,D2
ACBMSwC:
	MOVE.W	(A1),D1
	CMP.W	#$0180,D1
	BEQ.S	ACBMSwCn
	MOVE.W	D1,(A3)+
	MOVE.W	D2,D1
	EOR.B	D4,D1
	AND.W	#$0F,D1
	BNE.S	ACBMSwCc
	BTST	#5,REGS+DVDP8		; Colour 0, TP off: the border colour.
	BNE.S	ACBMSwCc
	MOVE.W	D4,D1
	AND.W	#$0F,D1
ACBMSwCc:
	MOVE.W	(A0,D1.W*2),(A3)+
ACBMSwCn:
	ADDQ.W	#4,A1
	ADDQ.W	#1,D2
	CMP.W	#16,D2
	BCS.S	ACBMSwC
	LEA	COLORSPR2,A1		; The sprites' colours as MASTERCOPPER.
	MOVEQ	#16-1,D1
ACBMSwS:
	MOVE.L	(A1)+,(A3)+
	DBF	D1,ACBMSwS
	CMP.B	#1,(BlankTab.L,D7.W)
	BEQ.S	ACBMSwFin
	BSR.W	ACBMSwBlank
ACBMSwFin:
	MOVEM.L	(SP)+,D1-D2/D4/A0-A1
	RTS
; (4.0) The bottom mode's plane pointers for the split line, emitted right
; after its BPLCON0/BPLCON4 so that they land before the line's fetch (about
; 50 colour MOVEs follow). The mode's GBY routine returns here.
ACBMSwPtr:
	MOVEM.L	D0-D6/A0-A2/A4-A6,-(SP)
	LEA	(TabRasDATA.L,D7.W*8),A0
	BSR	AcCoGBYm
	MOVEM.L	(SP)+,D0-D6/A0-A2/A4-A6
	RTS
ACBMSwBlank:				; Colours 32-47: the border colour.
	MOVE.L	#$01062C40,(A3)+
	MOVE.W	#$0180,D1
ACBMSwBk:
	MOVE.W	D1,(A3)+
	MOVE.W	ColBorde+2,(A3)+
	ADDQ.W	#2,D1
	CMP.W	#$01A0,D1
	BCS.S	ACBMSwBk
	MOVE.L	#$01060C40,(A3)+
	RTS
ACBMSw8:
	MOVE.L	#$01000010,(A3)+	; BPLCON0: 8 planes.
	MOVE.L	#$010C0022,(A3)+	; BPLCON4 as COPPER8.
	BSR	ACBMSwPtr		; pointers before the colours (review R2 2)
	LEA	Scr8Pal,A0		; Its colours 0-31 (bank 0)...
	MOVEQ	#32-1,D1
ACBMSw8a:
	MOVE.L	(A0)+,(A3)+
	DBF	D1,ACBMSw8a
	MOVE.L	(A0)+,(A3)+		; ...bank 1 and its 32-47...
	MOVEQ	#17-1,D1		; (header + 32-47 = 17 longs; review R2)
ACBMSw8b:
	MOVE.L	(A0)+,(A3)+
	DBF	D1,ACBMSw8b
	MOVE.L	#$01060C40,(A3)+	; ...and bank 0 again.
	BRA.W	ACBMSwFin

	CNOP	0,4
AcCoRutGBY4:
	TST.B	MSplitOn5		; Above a SCREEN 5 / 4 split: SCREENT.
	BEQ.S	AcCoGBY4t
	CMP.W	MSplitL,D7
	BCC.S	AcCoGBY4t
	MOVE.W	D7,D1
	MULU	#(32*4),D1
	ADD.L	DbScrT,D1		; (4.0: the back one when double)
	BRA.S	AcCoGBY4w
AcCoGBY4t:
	MOVE.W	TSplit,D1		; Below a table split: SCREENB,
	BEQ.S	AcCoGBY4n		; drawn in display order (HUDSplit4).
	CMP.W	D1,D7
	BCS.S	AcCoGBY4n
	NEG.W	D1
	ADD.W	D7,D1
	MULU	#(32*4),D1
	ADD.L	DbHudB,D1		; (4.0: the back HUD buffer when double)
	BRA.S	AcCoGBY4w
AcCoGBY4n:
	MOVEQ	#0,D1
	MOVE.B	4(A0),D1	; VDP ($17)
	ADD.B	D7,D1

	MULU	#(32*4),D1
	ADD.L	DbScr,D1		; (4.0: the back buffer when double)
AcCoGBY4w:

NexBpl4=(32)

	MOVE.W	#$00E2,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E0,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl4,D1
	MOVE.W	#$00E6,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E4,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl4,D1
	MOVE.W	#$00EA,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00E8,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	ADD.L	#NexBpl4,D1
	MOVE.W	#$00EE,(A3)+
	MOVE.W	D1,(A3)+
	SWAP	D1
	MOVE.W	#$00EC,(A3)+
	MOVE.W	D1,(A3)+
	RTS





	CNOP	0,8
TabScrBGY:
	DC.L	ActCopRet	; 1 1G	00 000
	DC.L	ActCopRet	; 2 2G	00 001
	DC.L	AcCoRutGBY4	; 4 3G	00 010
	DC.L	AcCoRutGBY5	; 5 4G	00 011
	DC.L	AcCoRutGBY6	; 6 5G	00 100
	DC.L	AcCoRutGBY7	; 7 6G	00 101
	DC.L	ActCopRet	;	00 110
	DC.L	AcCoRutGBY8	; 8 7G	00 111
	DC.L	ActCopRet	; 3 M	01 000  (Modo MULTI)
	REPT	7
	DC.L	ActCopRet
	ENDR
	DC.L	ActCopRet	; 0 1T	10 000  (Modo 40 columnas)
	DC.L	ActCopRet
	DC.L	ActCopRet	; 1 2T	10 010  (Modo 80 columnas)
	REPT	5+8
	DC.L	ActCopRet
	ENDR

	CNOP	0,4
; (4.0) Pair split: the top mode's per-line pointers (SCREENP).
TabScrBGYT:
	DC.L	ActCopRet,ActCopRet,ActCopRet,AcCoRutGBY5T
	DC.L	ActCopRet,ActCopRet,ActCopRet,AcCoRutGBY8T
	REPT	24
	DC.L	ActCopRet
	ENDR

; ------------------------------ ;
		CNOP	0,8
CopperOptsUno:	DC.L	CopperOpts1
CopperOptsDos:	DC.L	CopperOpts0

CopperLineUno:	DC.L	CopperLine1
CopperLineDos:	DC.L	CopperLine0

TabRasRESTUno:	DC.L	TabRasREST1-2
TabRasRESTDos:	DC.L	TabRasREST0-2

TabRasCMDS:	DS.B	260
BlankTab:	DS.B	260		; Per line: 1 display off, 2 on (R#1 BL).
		EVEN
TabRasDATA:	DS.L	260*2

		DC.L	-1	<=- No Quitar.
TabRasREST0:	DS.L	260	--------------
		DC.L	-1	<=- No Quitar.
TabRasREST1:	DS.L	260	--------------
		DC.L	0

; ------------------------------ ;




;   ---------------------------------------------------------------------
;  -=====================================================================-
; <***********************************************************************>
;  -=====================================================================-
;   ---------------------------------------------------------------------



;	 -----------------
;	- Datos y rutinas -
;	 -----------------

	CNOP	0,8
PMPort:		DC.B	0		; (5.4) Joystick as Mouse: the MSX port
PMPin:		DC.B	0		; with the mouse (0 none, 1, 2); its pin 8
					; in R#15 ($10, $20). (A word: PMPort.)
PMLast:		DC.B	0		; Pin 8 at the last R#15 write.
PMLine:		DC.B	0		; Line of the last edge.
PMNew:		DC.B	0		; A frame since then: the next edge reads.
PMPhase:	DC.B	0		; Edges in this read (1-4; 0 none yet).
PMNib:		DC.B	0		; What pins 1-4 show now.
PMLX:		DC.B	0		; The count taken for this read: X, Y
PMLY:		DC.B	0		; (PMLY follows PMLX).
		DC.B	0
AMOld:		DC.W	0		; (5.5) Mouse as MSX Mouse: JOY0DAT last frame,
AMInit:		DC.B	0		; and FFh once it has been read.
		DC.B	0
PMHold:		DC.W	0		; Frames the pad has been held.
PMQX:		DC.W	0		; Quarter pixels left over: X, Y (one
PMQY:		DC.W	0		; CLR.L).
PMAccX:		DC.W	0		; The mouse's count since the last read:
PMAccY:		DC.W	0		; X, Y (left and up count up; one CLR.L).
		DC.W	0

	CNOP	0,8
CEROS:	DS.L	20

	CNOP	0,8
CREATAB7E:
	LEA	TABLAND,A0
	LEA	TABLA7E,A1
	MOVEQ	#0,D4
	MOVE.W	#256-1,D5
CET7EB0:
	MOVEQ	#0,D6
	MOVEQ	#$10-1,D2
CET7EB1:
	MOVEQ	#0,D7
	MOVEQ	#$10-1,D3
CET7EB2:
	MOVE.L	D4,D0
	MOVE.L	D4,D1
	NOT.L	D1
	AND.L	(A0,D6.W*4),D0
	AND.L	(A0,D7.W*4),D1
	OR.L	D1,D0

;;	MOVE.L	D0,(A1)+

	MOVE.B	D0,(A1)
	LSR.W	#8,D0
	MOVE.B	D0,1(A1)
	SWAP	D0
	MOVE.B	D0,2(A1)
	LSR.W	#8,D0
	MOVE.B	D0,3(A1)
	ADDQ.W	#4,A1

	ADDQ.W	#1,D7
	DBF	D3,CET7EB2
	ADDQ.W	#1,D6
	DBF	D2,CET7EB1
	ADD.L	#$01010101,D4
	DBF	D5,CET7EB0
	RTS

TABLAND:
	DC.L	$00000000,$000000FF,$0000FF00,$0000FFFF
	DC.L	$00FF0000,$00FF00FF,$00FFFF00,$00FFFFFF
	DC.L	$FF000000,$FF0000FF,$FF00FF00,$FF00FFFF
	DC.L	$FFFF0000,$FFFF00FF,$FFFFFF00,$FFFFFFFF

;	-----

	CNOP	0,8
CalCheck:
	LEA	ROM10,A0
	MOVEQ	#0,D0
	MOVE.W	#(CheckSumBuc/16)-1,D1
BUCCALCHEC:
	ADD.L	(A0)+,D0
	ADD.L	(A0)+,D0
	ADD.L	(A0)+,D0
	ADD.L	(A0)+,D0
	DBF	D1,BUCCALCHEC
	RTS

;	-----

	CNOP	0,8
PRINT:
	LEA	TEXTO0+((40*1)+10)+$284,A0
	MOVE.L	#$12175357,D7
	MOVE.L	#("JUAN"+$12175357)*-1,D0
	MOVE.L	#(" ANT"+$12175357)*-1,D1
	NEG.L	D0
	SUB.L	D7,D0
	MOVE.L	#("ONIO"+$12175357)*-1,D2
	MOVE.L	#(" GOM"+$12175357)*-1,D3
	NEG.L	D1
	SUB.L	D7,D1
	MOVE.L	#("EZ G"+$12175357)*-1,D4
	NEG.L	D2
	SUB.L	D7,D2
	MOVE.L	#("ALVE"+$12175357)*-1,D5
	NEG.L	D3
	SUB.L	D7,D3
	MOVE.L	#("Z * "+$12175357)*-1,D6
	NEG.L	D4
	SUB.L	D7,D4
	NEG.L	D5
	SUB.L	D7,D5
	NEG.L	D6
	SUB.L	D7,D6
	MOVEM.L	D0-D6,-$284(A0)
	SUB.W	#$284+((40*1)+10),A0
	MOVE.L	A0,A4
	LEA	PANT+(40*2),A1
	MOVEQ	#(2)-1,D5
BUCPRI3:
	MOVEQ	#(40)-1,D4
BUCPRI2:
	MOVE.B	(A4)+,D6
	BEQ.S	PRIRET
	MOVE.L	A1,-(SP)
	BSR	PRINTCA
	MOVE.L	(SP)+,A1
	ADD.W	#1,A1
	DBF	D4,BUCPRI2
	ADD.W	#(40*11),A1
	DBF	D5,BUCPRI3
	RTS
;	D6=ASCII.	A1=Destino.  (Letra 8*8)
PRINTCA:
	LEA	FONT,A0
	SUB.B	#$20,D6
	BCS	PRIRET
	AND.L	#$00FF,D6
	DIVU	#40,D6		; Letras por linea
	MOVE.W	D6,D7
	SWAP	D6
	MULU	#40*8,D7	; Size 1 linea de letras.
	ADD.W	D7,A0
	ADD.W	D6,A0
	MOVE.L	A0,A2
	ADD.W	#(40*16),A2
	SUB.W	#1,D2
PRINTCAC:
	MOVE.L	A1,A3
	ADD.W	#(40*24),A3
	MOVE.W	#8-1,D7	; Size Y de 1 letra.
	MOVE.W	#40,D6
PRINTCAB:
	MOVE.B	(A0),(A1)
	MOVE.B	(A2),(A3)
	ADD.W	D6,A0		; 1 linea Tabla Font
	ADD.W	D6,A1		; 1 linea Pant.
	ADD.W	D6,A2		; 1 linea Tabla Font
	ADD.W	D6,A3		; 1 linea Pant.
	DBF	D7,PRINTCAB
PRIRET:	RTS
		CNOP	0,8
;;			|----------------------------------------|
TEXTO0:		DC.B	"      *  AMIMSX2 EMULATOR  V4.0  *      "
		DC.B	"  *  BY:  JUAN ANTONIO GOMEZ GALVEZ  *  "
;;			|----------------------------------------|
	EVEN
********************************************************

	CNOP	0,8
; ------------------------------->   Congela/Descongela Input.device
CONGELA:
	MOVE.L	4.W,A6
	JSR	-$29A(A6)		; CreateMsgPort
	MOVE.L	D0,MSGPORT
	BEQ	CERROR
	MOVE.L	D0,A0
	MOVE.L	#$30,D0
	JSR	-$28E(A6)		; CreateIORequest
	MOVE.L	D0,IOREQ
	BEQ	CERROR
	LEA	TIMERNOM,A0
	MOVE.L	D0,A1
	MOVEQ	#0,D0
	MOVEQ	#0,D1
	JSR	-$1BC(A6)		; OpenDevice
	TST.L	D0
	BNE	CERROR
	MOVE.L	IOREQ,A1
	MOVE.W	#9,$1C(A1)
	LEA	BUFCEROS,A2
	MOVE.L	A2,$28(A1)
	MOVE.L	#INTEXTO,$A(A2)
	MOVE.B	#$7F,$9(A2)
	MOVE.L	#INPRG,$12(A2)
	JSR	-$1C8(A6)		; DoIO
	MOVEQ	#0,D0
	RTS
; -----------------------------------------

; -----------------------------------------
	IFEQ	Key_ON
Cambio:
	MOVEQ	#0,D0
	ADDQ.W	#2,A0
	MOVEQ	#0,D1
CambioBuc:
	MOVE.B	(A0)+,D0
	BEQ.S	CambioRet
	MOVE.L	(A2,D0.W*8),D2
	MOVE.B	(A0)+,D1
	MOVE.L	(A2,D1.W*8),D3
	MOVE.L	D3,(A2,D0.W*8)
	MOVE.L	D2,(A2,D1.W*8)
	BRA.S	CambioBuc
CambioRet:
	RTS
	ENDC
; -----------------------------------------

; -----------------------------------------
	CNOP	0,8
DESCONGELA:
	IFEQ	Key_ON
	LEA	Instr+4,A2
	MOVE.L	([A0,$738.W],$30.W),A0
	BSR	Cambio
	ENDC

	TST.L	IOREQ
	BEQ.S	INRETS

	ST	INDATO
	NOP
	NOP
INBUCT2:
	TST.B	INDATO
	BEQ.S	INBUCT2

	MOVE.L	4.W,A6
	MOVE.L	IOREQ,A1
	MOVE.W	#$A,$1C(A1)
	JSR	-$1C8(A6)
	MOVE.L	IOREQ,A1		; (4.0) input.device was never closed.
	JSR	-$1C2(A6)		; CloseDevice
	MOVE.L	IOREQ,A0
	JSR	-$294(A6)
	CLR.L	IOREQ
	MOVE.L	MSGPORT,A0
	JSR	-$2A0(A6)
	CLR.L	MSGPORT
	MOVEQ	#0,D0
INRETS:	RTS

	CNOP	0,8
INPRG:
	ST	INDATO
INBUCT:
	CMPI.B	#1,4(A0)
	BNE.S	INCONT
	SF	INDATO
INCONT:
	MOVE.L	(A0),D0
	MOVE.L	D0,A0
	BNE.S	INBUCT
	MOVEQ	#0,D0
	RTS

	CNOP	0,8
CERROR:	MOVE.L	4.W,A6			; (4.0) Undo what was made: no device
	MOVE.L	IOREQ,D0		; open here (OpenDevice failed or not
	BEQ.S	CERR1			; reached).
	MOVE.L	D0,A0
	JSR	-$294(A6)		; DeleteIORequest
	CLR.L	IOREQ
CERR1:	MOVE.L	MSGPORT,D0
	BEQ.S	CERR2
	MOVE.L	D0,A0
	JSR	-$2A0(A6)		; DeleteMsgPort
	CLR.L	MSGPORT
CERR2:	MOVEQ	#-1,D0
	RTS

	CNOP	0,8
MSGPORT:	DC.L	0
IOREQ:		DC.L	0
TIMERNOM:	DC.B	"input.device",0,0
INTEXTO:	DC.B	"MSX Emulator matando input.device!!!",0,0
INDATO:		DC.B	0,0
	CNOP	0,8
BUFCEROS:	DS.L	$20
		DC.L	0
	CNOP	0,8
; --------------------------------<


; -------------------------------------------------------------------
; *******************************************************************
; -------------------------------------------------------------------


	CNOP	0,8
DP0=$8000	; 00(A0): Direccion Copper.   08(A0): Bytes de 1 Plano.
DP1=$C000	; 04(A0): Direccion Pant.     0C(A0): Bit-Planos. (DP0,1)
CREAPLANOS:
	MOVE.W	#$E0,D3
CRPBUC00:
	TST.L	(A0)
	BEQ	CRPRET
	MOVE.L	(A0)+,A1
	MOVEM.L	(A0)+,D0-D2
	TST.W	D2
	SUB.W	#1,D2
	BPL.S	CRPCON00
	BTST	#$E,D2
	BEQ.S	CRPCON01
	ADD.W	#4,D3
CRPCON01:
	AND.W	#$3FFF,D2
	BSR	HACEPLANOS2
	BRA.S	CREAPLANOS
CRPCON00:
	BSR	HACEPLANOS
	BRA.S	CREAPLANOS
HACEPLANOS:			; A1=COPPER.   D0=Direccion. D1=PLANOSIZE.
	SWAP	D0		; D2=Planos-1. D3=DIRBPLH/L
	MOVE.W	D3,(A1)+
	MOVE.W	D0,(A1)+
	ADD.W	#2,D3
	SWAP	D0
	MOVE.W	D3,(A1)+
	MOVE.W	D0,(A1)+
	ADD.W	#2,D3
	ADD.L	D1,D0
	DBF	D2,HACEPLANOS
CRPRET:	RTS
HACEPLANOS2:			; Igual que antes pero Dual Playfield.
	SWAP	D0
	MOVE.W	D3,(A1)+
	MOVE.W	D0,(A1)+
	ADD.W	#2,D3
	SWAP	D0
	MOVE.W	D3,(A1)+
	MOVE.W	D0,(A1)+
	ADD.W	#2,D3
	ADD.L	D1,D0
	ADD.W	#4,D3
	DBF	D2,HACEPLANOS2
	RTS
CREASALTO:			; A0=COPPER-List.   D0=Direccion
	MOVE.W	D0,$6(A0)
	SWAP	D0
	MOVE.W	D0,$2(A0)
	RTS
;	00(A0): Direccion de Copper.	08(A0): Numero Colores. (DP0,1)
;	04(A0): Direccion de Colores.	(Todos en x.L)
CREACOLORES:
	MOVE.W	#$180,D1
CRCBUC00:
	TST.L	(A0)
	BEQ	CRPRET
	MOVEM.L	(A0)+,A1-A2
	MOVE.L	(A0)+,D0
	SUB.W	#1,D0
	TST.W	D0
	BPL.S	CRCBUC01
	MOVE.W	#$190,D1
	BTST	#$E,D0
	BEQ.S	CRCBUC01A
	MOVE.W	#$1A0,D1
CRCBUC01A:
	AND.W	#$3FFF,D0
CRCBUC01:
	MOVE.W	D1,(A1)+
	MOVE.W	(A2)+,(A1)+
	ADD.W	#$02,D1
	DBF	D0,CRCBUC01
	BRA.S	CREACOLORES	
;	00(A0): Direccion del Copper.	08(A0): Numero Sprit (0-7)
;	04(A0): Direccion GFX Sprit.	(Todos en x.L)
CREASPRITES:
	TST.L	(A0)
	BEQ	CRPRET
	MOVE.W	#$120,D2
	MOVE.L	(A0)+,A1
	MOVEM.L	(A0)+,D0-D1
	LSL.W	#2,D1
	ADD.L	D1,D2	
	MOVE.W	D2,(A1)+
	SWAP	D0
	MOVE.W	D0,(A1)+
	ADD.L	#2,D2
	MOVE.W	D2,(A1)+
	SWAP	D0
	MOVE.W	D0,(A1)+
	BRA.S	CREASPRITES
;	00(A0): Direccion del Copper.	08(A0): Dir. Salto.
CREASALTOS:
	TST.L	(A0)
	BEQ	CRPRET
	MOVE.L	(A0)+,A1
	MOVE.L	(A0)+,D0
	MOVE.W	D0,$6(A1)
	SWAP	D0
	MOVE.W	D0,$2(A1)
	BRA.S	CREASALTOS	
RETARDO:			; D0=Retardo.
	MOVE.W	D0,-(SP)
	MOVE.B	$DFF006,D0
RETARDOB:
	CMP.B	$DFF006,D0
	BEQ.S	RETARDOB
	MOVE.W	(SP)+,D0
	DBF	D0,RETARDO
	RTS
; -----**************()**************-----
	CNOP	0,8
DIRPLANOS:
	DC.L	PLANO,PANT,(40*24),2
	DC.L	PLANO0,SCREEN,192,1
	DC.L	PLANO9,SCREEN,(80*27*8),2
	DC.L	PLANO4,SCREEN,(32),4
	DC.L	PLANO4b,SCREEN,(32),4
	DC.L	PLANO2,SCREEN,(32),4
	DC.L	PLANO2B,SCREEN,(32),4
	DC.L	PLANO5,SCR0,(64*512),4
;;;	DC.L	PLANO5B,SCR0,(64*512),4
	DC.L	PLANO7,SCR0,(64*512),4
	DC.L	PLANO6,SCR0,(64*1024),2
	DC.L	PLANO8,SCR0,(32*512),8
	DC.L	PLANO8E,SCR0,(32*512),5
	DC.L	PLANO5P,SCREENP,BMSPAGE,4
	DC.L	0
DIRCOLORES:
	DC.L	COLORMSX2,MSX1PAL,16
	DC.L	COLORSPR2,MSX1PAL,16+DP1
	DC.L	0
DIRSPRITES2:
	DC.L	DIRSPRIT0,SPRIT0,0
	DC.L	DIRSPRIT1,SPRIT1,1
	DC.L	DIRSPRIT2,SPRIT2,2
	DC.L	DIRSPRIT3,SPRIT3,3
	DC.L	DIRSPRIT4,SPRIT4,4
	DC.L	DIRSPRIT5,SPRIT5,5
	DC.L	DIRSPRIT6,SPRIT6,6
	DC.L	DIRSPRIT7,SPRIT7,7
	DC.L	0
DIRSPRITES2b:
	DC.L	DIRSPRIT0,SPRIT0b,0
	DC.L	DIRSPRIT1,SPRIT1b,1
	DC.L	DIRSPRIT2,SPRIT2b,2
	DC.L	DIRSPRIT3,SPRIT3b,3
	DC.L	DIRSPRIT4,SPRIT4b,4
	DC.L	DIRSPRIT5,SPRIT5b,5
	DC.L	DIRSPRIT6,SPRIT6b,6
	DC.L	DIRSPRIT7,SPRIT7b,7
	DC.L	0
DIRSPRITES:
	DC.L	DIRSPRIT0,NOSPRIT,0
	DC.L	DIRSPRIT1,NOSPRIT,1
	DC.L	DIRSPRIT2,NOSPRIT,2
	DC.L	DIRSPRIT3,NOSPRIT,3
	DC.L	DIRSPRIT4,NOSPRIT,4
	DC.L	DIRSPRIT5,NOSPRIT,5
	DC.L	DIRSPRIT6,NOSPRIT,6
	DC.L	DIRSPRIT7,NOSPRIT,7
	DC.L	0
DIRSALTOS:
	DC.L	SALTO4,SALTO5
	DC.L	SALTO5,MASTERCOPPER
	DC.L	SALTO6,SALTO5
	DC.L	SALTO7,SALTO5
	DC.L	SALTO8,SALTO5
	DC.L	SALTO8E,SALTO5
	DC.L	SALTO8P,SALTO5

	DC.L	ZALTO4,CopperLine0
	DC.L	ZALTO5,CopperLine0
	DC.L	ZALTO6,CopperLine0
	DC.L	ZALTO7,CopperLine0
	DC.L	ZALTO8,CopperLine0
	DC.L	ZALTO8P,CopperLine0

	DC.L	ScrModeCopp,CopperRet
	DC.L	0



	CNOP	0,8
PaletaG7:
	DC.W	$0000,$0005,$0009,$000F,$0300,$0305,$0309,$030F
	DC.W	$0500,$0505,$0509,$050F,$0700,$0705,$0709,$070F
	DC.W	$0900,$0905,$0909,$090F,$0B00,$0B05,$0B09,$0B0F
	DC.W	$0D00,$0D05,$0D09,$0D0F,$0F00,$0F05,$0F09,$0F0F
	DC.W	$0030,$0035,$0039,$003F,$0330,$0335,$0339,$033F
	DC.W	$0530,$0535,$0539,$053F,$0730,$0735,$0739,$073F
	DC.W	$0930,$0935,$0939,$093F,$0B30,$0B35,$0B39,$0B3F
	DC.W	$0D30,$0D35,$0D39,$0D3F,$0F30,$0F35,$0F39,$0F3F
	DC.W	$0050,$0055,$0059,$005F,$0350,$0355,$0359,$035F
	DC.W	$0550,$0555,$0559,$055F,$0750,$0755,$0759,$075F
	DC.W	$0950,$0955,$0959,$095F,$0B50,$0B55,$0B59,$0B5F
	DC.W	$0D50,$0D55,$0D59,$0D5F,$0F50,$0F55,$0F59,$0F5F
	DC.W	$0070,$0075,$0079,$007F,$0370,$0375,$0379,$037F
	DC.W	$0570,$0575,$0579,$057F,$0770,$0775,$0779,$077F
	DC.W	$0970,$0975,$0979,$097F,$0B70,$0B75,$0B79,$0B7F
	DC.W	$0D70,$0D75,$0D79,$0D7F,$0F70,$0F75,$0F79,$0F7F
	DC.W	$0090,$0095,$0099,$009F,$0390,$0395,$0399,$039F
	DC.W	$0590,$0595,$0599,$059F,$0790,$0795,$0799,$079F
	DC.W	$0990,$0995,$0999,$099F,$0B90,$0B95,$0B99,$0B9F
	DC.W	$0D90,$0D95,$0D99,$0D9F,$0F90,$0F95,$0F99,$0F9F
	DC.W	$00B0,$00B5,$00B9,$00BF,$03B0,$03B5,$03B9,$03BF
	DC.W	$05B0,$05B5,$05B9,$05BF,$07B0,$07B5,$07B9,$07BF
	DC.W	$09B0,$09B5,$09B9,$09BF,$0BB0,$0BB5,$0BB9,$0BBF
	DC.W	$0DB0,$0DB5,$0DB9,$0DBF,$0FB0,$0FB5,$0FB9,$0FBF
	DC.W	$00D0,$00D5,$00D9,$00DF,$03D0,$03D5,$03D9,$03DF
	DC.W	$05D0,$05D5,$05D9,$05DF,$07D0,$07D5,$07D9,$07DF
	DC.W	$09D0,$09D5,$09D9,$09DF,$0BD0,$0BD5,$0BD9,$0BDF
	DC.W	$0DD0,$0DD5,$0DD9,$0DDF,$0FD0,$0FD5,$0FD9,$0FDF
	DC.W	$00F0,$00F5,$00F9,$00FF,$03F0,$03F5,$03F9,$03FF
	DC.W	$05F0,$05F5,$05F9,$05FF,$07F0,$07F5,$07F9,$07FF
	DC.W	$09F0,$09F5,$09F9,$09FF,$0BF0,$0BF5,$0BF9,$0BFF
	DC.W	$0DF0,$0DF5,$0DF9,$0DFF,$0FF0,$0FF5,$0FF9,$0FFF



	CNOP	0,8
	IFEQ	TOTAL
MULTIKEY:	DC.B	0
SCRFRECD:	DC.B	0
LEEJOY2D:	DC.B	0
MVDPROT:	DC.B	0
FILTRO:		DC.B	0
DIRVD0:		DC.L	0
DIRVD1:		DC.L	0		; (4.0) drive B's virtual disk
DskSwHeld:	DC.B	0		; (4.0) Left Amiga held (swap once)
DskSwLed:	DC.B	0		; (4.0) frames of LED after a swap
	EVEN
DskSwT:		DC.L	0
DskShort:	DC.W	0		; (6.2) DSKLIM
		DC.W	0
DskDirtyB:	DC.B	0		; (4.0) drive B's own image written
	EVEN
DMACON:		DC.W	0
INTENA:		DC.W	0
INTENA2:	DC.W	0
IntenaTr:	DC.W	0
INTREQ:		DC.W	0
vBlank:		DC.L	0
vAudio:		DC.L	0
WBCOPP:		DC.L	0
	ENDC
ActDosROM:	DC.L	0
DERSTACK:	DC.B	0
SwapJoyD:	DC.B	0
CD32Old:	DC.B	-1		; (4.1.1) The port 2 pad's buttons last
CD32Old1:	DC.B	-1		; frame (0 = pressed); the port 1 pad's.
JKOld:		DC.B	-1		; (5.0) Joystick as Cursor Keys: last frame.
		DC.B	0		; (keeps what follows word-aligned)
CD32Btn1:	DC.B	-1		; The port 1 pad's buttons this frame.
		DC.B	0		; (pad: keeps the data below aligned)
		DC.W	0
VBRPun:		DC.L	0
NEXTCOPP:	DC.L	COPPERN
CHECKSUM:	DC.L	0
VELOCID:	DC.W	0
DIRCONTI:	DC.W	0
		DC.L	BUCLE
PILA:		DC.L	0
AMITECLAS:	DS.B	20
DEBUG:		DS.L	16
SFXCHIP:	DC.B	0
PAGIND:		DC.B	0
OverDat:	DC.B	0,0

		DS.L	10	; Seguridad.

; ---------------------------------------=> Sprite snapshots and split.
; Kept after the original code so that its layout stays as it was.

; Sprite snapshots at display lines SNAPTOP and SNAPLIN (JumpCurLine), in
; sprite mode 1 only (see SNAPSPR): the attribute table as the beam saw it.
; IMPSPR draws from SprSnap instead of VRAM at the end of the frame (Chikubi
; Ninja ends the list with Y=216 under its HUD and in VBlank); SprSnapT is
; the table above a mid-frame R#5/R#6 split (Uridium's HUD: SprSplit,
; IMPSPR, SprSlotsT).
; Scanline handlers may only change D1: the rest is the Z80 core's.
	CNOP	0,4
MiraInterSnapT:
	IFD	TRACE
	TRVLOG	$F8,DVDP5+1(A3)
	ENDC
	SNAPSPR	SprSnapT,SnapTOK,SnapT6
	JMP	MiraInterBuc
	CNOP	0,4
MiraInterSnap:
	IFD	TRACE
	TRVLOG	$F9,DVDP5+1(A3)
	ENDC
	MIDSAMPLE
	BANDSHOT
	SNAPSPR	SprSnap,SnapOK,SnapM6
	JMP	MiraInterBuc
	CNOP	0,4
MiraInterBand:
	MIDSAMPLE
	BANDSHOT
	JMP	MiraInterBuc
	CNOP	0,4
MiraInterBSplit:			; (Before CurLine moves on: the band
	ADDQ.B	#1,CurLine+1(A3)	; starts at the next line.)
	BANDSHOT
	SUBQ.B	#1,CurLine+1(A3)
	JMP	MiraInterBRet


; Line 0: new frame for the sprite snapshots, then MiraInter0.
	CNOP	0,4
MiraInter0S:
	MOVE.B	PrefMask,D1		; (4.2) Mask screen edges: Off, 8 or 16
	BEQ.S	MaskSet			; dots each side (an older prefs file's
	CMP.B	#16,D1			; FFh = 8). MaskL/MaskR: how far the
	BEQ.S	Mask16			; window edges move in (Act_Adjust,
	MOVE.B	#8,D1			; AcCoRutAdjust, Ver2). No automatic
Mask16:	ADD.B	#EDGEL0,D1		; mask any more (4.0-4.1's Auto mask
MaskSet:				; cropped Uridium 2's HUD).
	MOVE.B	D1,MaskL
	BEQ.S	MaskSetR
	ADD.B	#EDGER0-EDGEL0,D1
MaskSetR:
	MOVE.B	D1,MaskR
	CLR.W	TSplit			; Table split: new frame.
	CLR.W	SegStart		; Register split segments too.
	CLR.W	SegBest
	SF	SegSeen
	CLR.W	MSplitL			; Mode split too (regime: MSplitSeen).
	IFD	TURBOR
	CLR.W	MSplitL2		; (turbo R) And the second one.
	ENDC
	MOVE.B	#$A1,D1			; SCREEN 1-3 window: masked edges or not.
	ADD.B	MaskL,D1
	MOVE.B	D1,Ver2+3
	MOVE.B	#$A1,D1
	SUB.B	MaskR,D1
	MOVE.B	D1,Ver2+7
FrMaskNo:
	MOVE.W	Ver2+2,Ver2B+2
	MOVE.W	Ver2+6,Ver2B+6
	MOVE.L	MSX2Pal+0,PalTop+0	; Palette at the frame's top (AcCoRutPal).
	MOVE.L	MSX2Pal+4,PalTop+4
	MOVE.L	MSX2Pal+8,PalTop+8
	MOVE.L	MSX2Pal+12,PalTop+12
	MOVE.L	MSX2Pal+16,PalTop+16
	MOVE.L	MSX2Pal+20,PalTop+20
	MOVE.L	MSX2Pal+24,PalTop+24
	MOVE.L	MSX2Pal+28,PalTop+28
	CLR.W	PalEvN
	TST.B	PalSplitSeen
	BEQ.S	PalS0None
	SUBQ.B	#1,PalSplitSeen
	OR.B	#$04,TabRasCMDS		; Line 0: the top palette.
PalS0None:
	TST.B	MSplitSeen
	BEQ.S	MS0None
	SUBQ.B	#1,MSplitSeen
MS0None:
	MIDSAMPLE			; (Lilly's Saga: sprites off and adjust 0
					; for its HUD at line ~173.)
	SF	BandSprOn		; (4.0) No band with sprites on yet.
	CLR.W	BandN			; Sprite bands: on with line interrupts
	MOVE.B	DVDP0(A3),D1		; in sprite mode 2 (SCREEN 4-8).
	AND.B	#$1C,D1
	CMP.B	#$10,D1
	SHI	BandOn
	BANDSHOT
	IFD	PERFSTOP
	ADDQ.L	#1,PerfStopN
	CMP.L	#PERFSTOP,PerfStopN
	BNE.S	PerfGo
	JMP	ZALI
PerfStopN:	DC.L	0
PerfGo:
	ENDC
	IFD	TRACE
	TRVLOG	$FF,SnapTOK
	ADDQ.W	#1,TrvFrame
	IFD	CRASHTEST		; (5.0, debug) a Line-F at this MSX
	CMP.W	#CRASHTEST,TrvFrame	; frame (checks EXCALL's report)
	BNE.S	TrvNoCT
	DC.W	$F800			; (coprocessor 4: Line-F on every CPU)
TrvNoCT:
	ENDC
	IFD	TRVSTOP
	CMP.W	#TRVSTOP,TrvFrame	; Optional trigger: N frames.
	BNE.S	TrvGo
	JMP	TraceFreeze
TrvGo:
	ENDC
	IFD	TRVLMMC
	TST.B	TrvLmmcDone		; Optional trigger: the frame after an
	BEQ.S	TrvGo2			; LMMC TRVLMMC dots wide finished.
	JMP	TraceFreeze
TrvGo2:
	ENDC
	ENDC
	SF	SnapOK			; Sprite snapshots: new frame.
	SF	SnapTOK
	CLR.W	SprSplit
	JMP	MiraInter0

; SCREEN 2/4 character cache: two banks (GFXCA/TAB98, GFXCA2/TAB98B), each
; for one table set (colour base, pattern base, R#3, R#4), decided here at
; render time. The set last drawn: nothing to do. The other bank's set: use
; that bank, no conversion; SCREEN 2 has a screen per bank and only copies
; changed names, SCREEN 4 copies the whole screen (BankSw). A new set: it
; takes the other bank, full conversion (ACTODOB). A full redraw asked for
; elsewhere (screen mode change) keeps the bank and forgets the other one.
; Uridium flips two fixed sets every frame; Lilly's Saga switches tables for
; its HUD (PRINT4S draws the playfield's). Sets A3 = REGS. Uses D0/D1/A0.
	CNOP	0,4
RendTabCheck:
	LEA	REGS,A3
	SF	BankSw
	MOVE.W	BankAct(PC),D0		; D0 = bank in use * 12.
	LEA	BankKeys(PC),A0
	TST.B	ACTODOB(A3)
	BEQ	RTCChk
	MOVEQ	#12,D1			; Full redraw anyway: the other bank
	SUB.W	D0,D1			; is forgotten, this one gets the set.
	MOVE.L	#-1,(A0,D1.W)
	BRA	RTCSet
RTCChk:	BSR	RTCSame
	BEQ	RTCFin			; Same set as last drawn.
	MOVEQ	#12,D0
	SUB.W	BankAct(PC),D0		; The other bank...
	BSR	RTCSame
	BEQ	RTCOther
	ST	ACTODOB(A3)		; ...gets the new set: full conversion.
	BRA	RTCSet
RTCOther:
	ST	BankSw			; ...has it: copy the screen.
RTCSet:	MOVE.L	PVDP3B(A3),(A0,D0.W)
	MOVE.L	PVDP4B(A3),4(A0,D0.W)
	MOVE.B	DVDP3+1(A3),8(A0,D0.W)
	MOVE.B	DVDP4+1(A3),9(A0,D0.W)
	MOVE.W	D0,BankAct
	MOVE.L	GfxCaAdr,GfxCaPtr	; (4.4: GFXCAF with CpuTiles)
	MOVE.L	#TAB98,TabFlagPtr
	MOVE.L	DbScr,ScreenPtr		; (4.0: the back buffer when double)
	MOVE.L	#TXT2,Txt2Ptr
	TST.W	D0
	BEQ	RTCFin
	MOVE.L	GfxCaAdr+4,GfxCaPtr
	MOVE.L	#TAB98B,TabFlagPtr
	CMP.B	#1,ScrModo(A3)		; SCREEN 2: the bank has its own screen
	BNE	RTCFin			; and name shadow (Planos2).
	MOVE.L	#SCREEN2B,ScreenPtr
	MOVE.L	#TXT2B,Txt2Ptr
RTCFin:	RTS
RTCSame:				; Z: bank D0 holds the current set.
	MOVE.L	PVDP3B(A3),D1
	CMP.L	(A0,D0.W),D1
	BNE.S	RTCSNo
	MOVE.L	PVDP4B(A3),D1
	CMP.L	4(A0,D0.W),D1
	BNE.S	RTCSNo
	MOVE.B	DVDP3+1(A3),D1
	CMP.B	8(A0,D0.W),D1
	BNE.S	RTCSNo
	MOVE.B	DVDP4+1(A3),D1
	CMP.B	9(A0,D0.W),D1
RTCSNo:	RTS
		CNOP	0,4
BankKeys:	DC.L	-1,-1,0		; Per bank: colour, pattern base, R#3/R#4.
		DC.L	-1,-1,0
BankAct:	DC.W	0		; Bank in use * 12.
TXT2B:		DS.B	80*30		; Name shadow of bank 2 (SCREEN 2).
		EVEN
BankSw:		DC.B	0		; Switched to the other bank this frame.
		EVEN
GfxCaPtr:	DC.L	GFXCA		; Cache bank in use,
GfxCaAdr:	DC.L	GFXCA,GFXCA2	; (4.4) the two banks (GFXCAF/GFXCA2F: CpuTiles)
TabFlagPtr:	DC.L	TAB98		; its dirty flags,
ScreenPtr:	DC.L	SCREEN		; screen
Txt2Ptr:	DC.L	TXT2		; and name shadow (SCREEN 2 only).

; SCREEN 2: bitplanes of both copper lists on the bank's screen.
	CNOP	0,4
Planos2:
	MOVE.L	ScreenPtr,D0
	LEA	PLANO2+2,A0
	BSR.S	Planos2Set
	LEA	PLANO2B+2,A0
Planos2Set:
	MOVEQ	#4-1,D1
	MOVE.L	D0,-(SP)
Planos2Buc:
	MOVE.W	D0,4(A0)
	SWAP	D0
	MOVE.W	D0,(A0)
	SWAP	D0
	ADD.L	#32,D0
	ADDQ.W	#8,A0
	DBF	D1,Planos2Buc
	MOVE.L	(SP)+,D0
	RTS

; SCREEN 4 with a table split (TSplit, see TSPLITCHK). Lilly's Saga: at line
; ~174 its HUD switches to R#2=$26, R#4=$13, R#10=$02 and R#23=$4F, and back
; in VBlank. Here (line 192) the registers hold the HUD set: the playfield is
; drawn by PRINT4 with the set saved at the split (the cache, dirty flags and
; RendTabCheck stay on it), then HUDSplit4 draws the lines below the split.
	CNOP	0,4
PRINT4S:
	JSR	DbPre			; (4.0) double buffer: start/stop, catch-up
	BSR	MSplitFill		; SCREEN 5 above a mode split (after
					; DbPre's wait: the back SCREENT may be
					; on screen until then).
	TST.W	TSplit
	BNE.S	PRINT4Sp
	JSR	PRINT4
	JMP	DbPost			; (4.0) snapshot for the next frame start
PRINT4Sp:
	LEA	REGS,A3
	MOVE.B	DVDP2(A3),TB_DVDP2	; Keep the HUD set...
	MOVE.B	VDPLinY(A3),TB_LinY
	MOVE.W	DVDP3(A3),TB_DVDP3
	MOVE.W	DVDP4(A3),TB_DVDP4
	MOVE.L	PVDP2(A3),TB_PVDP2
	MOVE.L	PVDP3(A3),TB_PVDP3
	MOVE.L	PVDP3B(A3),TB_PVDP3B
	MOVE.L	PVDP4(A3),TB_PVDP4
	MOVE.L	PVDP4B(A3),TB_PVDP4B
	MOVE.B	TA_DVDP2,DVDP2(A3)	; ...draw with the playfield set...
	MOVE.B	TA_LinY,VDPLinY(A3)
	MOVE.W	TA_DVDP3,DVDP3(A3)
	MOVE.W	TA_DVDP4,DVDP4(A3)
	MOVE.L	TA_PVDP2,PVDP2(A3)
	MOVE.L	TA_PVDP3,PVDP3(A3)
	MOVE.L	TA_PVDP3B,PVDP3B(A3)
	MOVE.L	TA_PVDP4,PVDP4(A3)
	MOVE.L	TA_PVDP4B,PVDP4B(A3)
	JSR	PRINT4
	LEA	REGS,A3
	MOVE.B	TB_DVDP2,DVDP2(A3)	; ...and back to the HUD set.
	MOVE.B	TB_LinY,VDPLinY(A3)
	MOVE.W	TB_DVDP3,DVDP3(A3)
	MOVE.W	TB_DVDP4,DVDP4(A3)
	MOVE.L	TB_PVDP2,PVDP2(A3)
	MOVE.L	TB_PVDP3,PVDP3(A3)
	MOVE.L	TB_PVDP3B,PVDP3B(A3)
	MOVE.L	TB_PVDP4,PVDP4(A3)
	MOVE.L	TB_PVDP4B,PVDP4B(A3)
	BSR	HUDSplit4
	JSR	DbPost			; (4.0) snapshot for the next frame start
	LEA	REGS,A3
	RTS

; SCREEN 5 above a mode split (MODESW): display lines 0..MSplitL-1 from the
; SCR0 planes (VRAM line page*256 + (y + R#23) & 255, 32 bytes a plane) into
; SCREENT in SCREEN 4's layout (4 interleaved planes of 32 bytes a line).
	CNOP	0,4
MSplitFill:
	SF	MSplitOn5
	TST.W	MSplitL
	BEQ	MSFRet
	CMP.B	#3,MSplitTop
	BNE	MSFRet
	TST.B	DirPrefs+$6B		; (Planes kept: Refresh 100% Graphics.)
	BEQ	MSFRet
	ST	MSplitOn5
	MOVEM.L	D0-D7/A0-A2,-(SP)
	MOVE.W	MSplitL,D0		; Key: split line, R#2, R#23.
	SWAP	D0
	MOVE.B	MS_DVDP2,D0
	LSL.W	#8,D0
	MOVE.B	MS_LinY,D0
	TST.B	DbOn			; (4.0) Double buffer: per buffer.
	BNE	MSFDb
	TST.B	SCRTDirty		; SCREENT still valid: no copy (chip
	BNE.S	MSFCopy			; to chip is slow).
	CMP.L	MSFKey,D0
	BEQ	MSFDone
MSFCopy:
	SF	SCRTDirty
	MOVE.L	D0,MSFKey
MSFGo:
	MOVEQ	#0,D0			; This page's VRAM range and blocks.
	MOVE.B	MS_DVDP2,D0
	AND.W	#$60,D0
	LSR.W	#5,D0
	MOVE.W	D0,D1
	LSL.W	#5,D1			; 32 blocks of 1 KB a page.
	MOVE.W	D1,SCRTBLo
	ADD.W	#32,D1
	MOVE.W	D1,SCRTBHi
	MOVEQ	#15,D1
	LSL.L	D1,D0			; 32 KB a page.
	MOVE.L	D0,SCRTLo
	ADD.L	#$8000,D0
	MOVE.L	D0,SCRTHi
	MOVEQ	#0,D0
	MOVE.B	MS_DVDP2,D0
	AND.W	#$60,D0
	LSL.W	#3,D0			; Page * 256 lines.
	MOVEQ	#0,D6
	MOVE.B	MS_LinY,D6
	MOVE.L	DbScrT,A1		; (4.0: the back one when double)
	MOVE.W	MSplitL,D7
	SUBQ.W	#1,D7
	MOVEQ	#0,D5
MSFLin:
	MOVE.W	D5,D1
	ADD.W	D6,D1
	AND.W	#$FF,D1
	ADD.W	D0,D1
	MOVE.L	D0,-(SP)		; (4.0) Layouts: the line's offset.
	MOVEQ	#0,D0
	MOVE.W	D1,D0
	JSR	PlRowOff
	LEA	(SCR0.L,D0.L),A0
	MOVE.L	(SP)+,D0
	MOVEQ	#4-1,D4
MSFPla:
	MOVE.L	A0,A2
	MOVE.L	(A2)+,(A1)+
	MOVE.L	(A2)+,(A1)+
	MOVE.L	(A2)+,(A1)+
	MOVE.L	(A2)+,(A1)+
	MOVE.L	(A2)+,(A1)+
	MOVE.L	(A2)+,(A1)+
	MOVE.L	(A2)+,(A1)+
	MOVE.L	(A2)+,(A1)+
	ADDA.L	PlSizeL,A0		; Next plane.
	DBF	D4,MSFPla
	ADDQ.W	#1,D5
	DBF	D7,MSFLin
MSFDone:
	MOVEM.L	(SP)+,D0-D7/A0-A2
MSFRet:	RTS
; (4.0) Double buffer: each SCREENT buffer takes every change once (a write
; to the page marks both), or a new key (split line, R#2, R#23).
MSFDb:	TST.B	SCRTDirty
	BEQ.S	MSFDb1
	SF	SCRTDirty
	ST	DbTD
	ST	DbTD+1
MSFDb1:	MOVEQ	#0,D1
	MOVE.B	DbB,D1
	LEA	DbTD,A0
	TST.B	(A0,D1.W)
	BNE.S	MSFDbC
	LEA	DbTKey,A0
	CMP.L	(A0,D1.W*4),D0
	BEQ	MSFDone
MSFDbC:	LEA	DbTD,A0
	SF	(A0,D1.W)
	LEA	DbTKey,A0
	MOVE.L	D0,(A0,D1.W*4)
	BRA	MSFGo

	IFD	TURBOR
; (turbo R) SCREEN 4 above a SCREEN 5 frame: MODESW's split with SCREEN 4
; on top (S.T.G.: its status band, lines 0-31, over the SCREEN 5 playfield,
; switched by a line interrupt every frame and back in the vertical blank).
; The frame renders in SCREEN 5, so the top lines showed VRAM page 0 as
; SCREEN 5 dots (the pattern table). Before the copper build (AGA; RTG
; frames don't come here), G3TPrep draws the band's tiles from VRAM (the
; split's R#2 and R#23, the frame's R#3/R#4/R#10: a SCREEN 5 game leaves
; them alone) into SCREENP: 4 planes G3TPL apart, rows PlStrideW apart in
; SCR0's layout (the row, then its copies), so the SCREEN 5 list, modulo and
; R#26/R#27 step show it as they show SCR0. AcCoG3T points the lines above
; the split there and L0Prep stands aside. SCREENP is the bitmap-pair
; split's buffer: the two never run in one frame, and BMSKey is cleared so
; a pair split after this converts its page in full. Every frame: the
; band changes as the score does (32 tiles a line, ~1000 for S.T.G.).
G3TPL=16384
G3TMAX=128				; Lines (4 planes of G3TMAX 128-byte rows).
	CNOP	0,4
G3TPrep:
	SF	G3TOn
	TST.B	TRHw			; (5.0) with the turbo R hardware only
	BEQ	G3TPRet
	TST.W	MSplitL
	BEQ	G3TPRet
	CMP.B	#2,MSplitTop		; SCREEN 4 above...
	BNE	G3TPRet
	CMP.B	#3,REGS+ScrModo		; ...a SCREEN 5 frame.
	BNE	G3TPRet
	CMP.W	#$01FC,MCAGA		; AGA only.
	BNE	G3TPRet
	CMP.W	#G3TMAX,MSplitL
	BHI	G3TPRet
	MOVEM.L	D0-D7/A0-A6,-(SP)
	ST	G3TOn
	MOVE.W	MSplitL,G3TLine
	MOVE.L	#-1,BMSKey
	OR.B	#$01,TabRasCMDS		; A pointer event at line 0.
	TST.B	G3TRepOK		; G3TRep: each byte in a long's four.
	BNE.S	G3TRpD
	LEA	G3TRep,A0
	MOVEQ	#0,D0
G3TRpB:	MOVE.L	D0,(A0)+
	ADD.L	#$01010101,D0
	BCC.S	G3TRpB
	ST	G3TRepOK
G3TRpD:
	LEA	REGS,A3
	MOVE.L	PVDP4(A3),D3
	MOVE.L	PVDP3(A3),D4
	MOVE.W	TSplit,D0		; A table split at or below the band's
	BEQ.S	G3TTab			; end (F-Nano 2 sets R#4 at its SCREEN 5
	CMP.W	G3TLine,D0		; split): the band's tables are the ones
	BCS.S	G3TTab			; before it.
	MOVE.L	TA_PVDP4,D3
	MOVE.L	TA_PVDP3,D4
G3TTab:
	OR.W	#$07FF,D3		; Pattern mask (R#4).
	OR.W	#$003F,D4		; Colour mask (R#3, R#10).
	MOVEQ	#0,D0
	MOVE.B	MS_DVDP2,D0
	AND.B	#$7F,D0
	MOVEQ	#10,D1
	LSL.L	D1,D0
	MOVE.L	D0,G3TNt		; Name table (the split's R#2).
	BSR	CharSp2			; (SP2: the line's left half, G3TBd)
	MOVE.L	D0,G3TNt
	LEA	DIRVRAM,A4
	LEA	G3TExp(PC),A5
	LEA	G3TRep,A6
	MOVE.L	#SCREENP,G3TPB		; The band planes: SCREENP, G3TPL apart
	MOVE.L	#SCREENP+2*G3TPL,G3TPB+4	; (S.T.G.), or in a SCREEN 4/5/3
	MOVE.L	#G3TPL,G3TPD		; frame (MCBSet) the 212-row set
	TST.B	MCBOn			; MCBDraw shares.
	BEQ.S	G3TPBs
	BSR	MCBBase
G3TPBs:	MOVE.L	G3TPB,A0		; Planes 0 and 1 (A0, +A3),
	MOVE.L	G3TPB+4,A1		; 2 and 3 (A1, +A3).
	MOVE.L	G3TPD,A3
	MOVEQ	#0,D7			; Display line.
G3TLin:
	MOVE.B	MS_LinY,D5		; VRAM line (R#23 + line) & 255:
	ADD.B	D7,D5
	AND.W	#$FF,D5
	MOVE.W	D5,D1
	LSR.W	#3,D1
	LSL.W	#5,D1			; its name row,
	MOVE.L	G3TNt,A2
	ADDA.L	A4,A2
	ADDA.W	D1,A2
	MOVE.W	D5,D1
	AND.W	#$C0,D1
	LSL.W	#5,D1			; its third (bits 11-12)
	AND.W	#7,D5
	OR.W	D1,D5			; and line in the tile.
	MOVEQ	#32-1,D6
	CMP.W	#128,PlStrideW		; (Layout 2, SP2: the 512-dot pair row,
	BNE.S	G3TCol			; both halves' names.)
	MOVEQ	#64-1,D6
G3TCol:
	MOVEQ	#0,D2
	MOVE.B	(A2)+,D2
	LSL.W	#3,D2
	OR.W	D5,D2			; Table index, with every bit above
	OR.L	#$FFFFE000,D2		; 12 set (the masks keep R#3/R#4's).
	MOVE.L	D2,D1
	AND.L	D4,D1
	MOVE.B	(A4,D1.L),D1		; Colour byte,
	AND.L	D3,D2
	MOVEQ	#0,D0
	MOVE.B	(A4,D2.L),D0		; pattern byte.
	MOVE.L	(A6,D0.W*4),D0
	MOVEQ	#$0F,D2
	AND.B	D1,D2
	MOVE.L	(A5,D2.W*4),D2		; B: the background's planes,
	LSR.B	#4,D1
	AND.W	#$0F,D1
	MOVE.L	(A5,D1.W*4),D1		; the foreground's,
	EOR.L	D2,D1
	AND.L	D1,D0
	EOR.L	D2,D0			; B ^ (pattern & (F ^ B)).
	MOVE.B	D0,(A0)
	LSR.L	#8,D0
	MOVE.B	D0,(A0,A3.L)
	LSR.L	#8,D0
	MOVE.B	D0,(A1)
	LSR.L	#8,D0
	MOVE.B	D0,(A1,A3.L)
	ADDQ.W	#1,A0
	ADDQ.W	#1,A1
	CMP.W	#32,D6			; (Pair row: the right half's names.)
	BNE.S	G3TCnx
	SUBA.W	#32,A2
	ADDA.L	G3TBd,A2
G3TCnx:	DBF	D6,G3TCol
	BSR	G3TWid
	BEQ.S	G3TNoCp			; The row's copies (layouts 1, 2).
	MOVE.W	D1,D2
	LSR.W	#2,D2
	SUBQ.W	#1,D2
	MOVE.L	A0,A2
	BSR.S	G3TCpy
	LEA	(A0,A3.L),A2
	BSR.S	G3TCpy
	MOVE.L	A1,A2
	BSR.S	G3TCpy
	LEA	(A1,A3.L),A2
	BSR.S	G3TCpy
	ADDA.W	D1,A0
	ADDA.W	D1,A1
G3TNoCp:
	TST.B	MCBOn			; (Band rows in EEBuf: that line's
	BEQ.S	G3TNoEE			; even|even copy is gone.)
	MOVE.L	#-1,(EEKey.L,D7.W*4)
G3TNoEE:
	ADDQ.W	#1,D7
	CMP.W	G3TLine,D7
	BCS	G3TLin
	MOVEM.L	(SP)+,D0-D7/A0-A6
G3TPRet:
	RTS
; A2 = a plane's row + G3TW, D2 = longs - 1: the row again from there (the
; source trails by G3TW bytes, so it repeats). Uses D0, A2, A3.
G3TCpy:
	MOVE.L	A3,-(SP)
	MOVE.W	D2,D0
	MOVE.L	A2,A3
	SUBA.W	G3TW,A3
G3TCpL:	MOVE.L	(A3)+,(A2)+
	DBF	D0,G3TCpL
	MOVE.L	(SP)+,A3
	RTS
	CNOP	0,4
G3TExp:					; Colour n: byte k (from the low) FFh
	DC.L	$00000000,$000000FF,$0000FF00,$0000FFFF	; when bit k is set.
	DC.L	$00FF0000,$00FF00FF,$00FFFF00,$00FFFFFF
	DC.L	$FF000000,$FF0000FF,$FF00FF00,$FF00FFFF
	DC.L	$FFFF0000,$FFFF00FF,$FFFFFF00,$FFFFFFFF
; G3TWid (after a row's columns): G3TW = the bytes drawn (32, or 64 for a
; layout 2 pair row), D1.W = PlStrideW less that (Z: no copies), D2.W = its
; longs - 1.
G3TWid:
	MOVEQ	#32,D1
	CMP.W	#128,PlStrideW
	BNE.S	G3TWd1
	MOVEQ	#64,D1
G3TWd1:	MOVE.W	D1,G3TW
	NEG.W	D1
	ADD.W	PlStrideW,D1
	MOVE.W	D1,D2
	LSR.W	#2,D2
	SUBQ.W	#1,D2
	TST.W	D1
	RTS
; CharSp2: D0.L = a character mode's name table (R#2 << 10). With SP2 (R#25
; bit 0) its address bit 15 is R#2's AND the R#26 page bit (openMSX
; VDP::updateNameBase, CharacterConverter::getNamePtr): dots 0-255 of the
; 512-dot line (R#26 page 0) from the table with bit 15 clear, 256-511 from
; R#2's. D0 = the left half's table, G3TBd = right minus left (0, $8000).
CharSp2:
	CLR.L	G3TBd
	BTST	#0,V9R25
	BEQ.S	CharSp2x
	BCLR	#15,D0
	BEQ.S	CharSp2x
	MOVE.L	#$8000,G3TBd
CharSp2x:
	RTS
G3TBd:		DC.L	0		; CharSp2: right half's table - left's.
G3TPB:		DC.L	SCREENP,SCREENP+2*G3TPL	; Band planes 0 and 2,
G3TPD:		DC.L	G3TPL		; and the distance to 1 and 3.
G3TW:		DC.W	32		; G3TWid: a row's bytes drawn.
G3TNt:		DC.L	0
G3TLine:	DC.W	0		; First line below the band.
G3TOn:		DC.B	0		; This copper build has the band.
G3TRepOK:	DC.B	0
	CNOP	0,4
G3TRep:		DS.L	256

; (turbo R) SCREEN 4, SCREEN 5 and SCREEN 3 in one frame. F-Nano 2's race: the
; HUD in SCREEN 4 (set in the vertical blank), a line interrupt at line 29
; switches to SCREEN 5 for the scenery band (R#4 and R#26/R#27 too), another
; at line 81 to SCREEN 3 (multicolour, via SCREEN 1: R#0 then R#1) for the
; road, with R#23 = ACh and sprite mode 1 (openMSX FS-A1GT, VDP write log in
; build/trtri2/om/fnw150). The VDP shows each line in the mode set at that
; line. The frame ends in SCREEN 3, so it rendered all of it as SCREEN 3
; (PRINT3: no R#23, the HUD and the scenery gone). MODESW keeps the second
; split (MSplitL2, MS2Top). Such a frame (SCREEN 4 top, SCREEN 5 middle,
; SCREEN 3 at the end; AGA) renders as SCREEN 5: ScrModo reads 3 from here to
; the render's end (MCBEnd), with SCREEN 5's V9958 fetch state; PRINT3 goes to
; PRINT5, G3TPrep draws the SCREEN 4 band and MCBDraw the SCREEN 3 lines into
; SCREENP at their display lines; the copper points both there (AcCoG3T).
; The sprites are drawn once for the frame, in SCREEN 3's mode 1 (PR5MCSp):
; the bottom band's mode, the longest one (the road and the cars).
	CNOP	0,4
MCBSet:
	SF	MCBOn
	TST.B	TRHw			; With the turbo R hardware only (G3TPrep).
	BEQ	MCBSTx
	CMP.W	#$01FC,MCAGA		; AGA only.
	BNE	MCBSTx
	TST.W	MSplitL2
	BEQ	MCBSt1
	CMP.B	#2,MSplitTop		; SCREEN 4 on top,
	BNE	MCBSTx
	CMP.B	#3,MS2Top		; SCREEN 5 in the middle,
	BNE	MCBSTx
	CMP.B	#8,REGS+ScrModo		; SCREEN 3 at the end.
	BNE	MCBSTx
	CMP.W	#G3TMAX,MSplitL		; (G3TPrep's band)
	BHI	MCBSTx
	CMP.W	#128,PlStrideW		; 212 rows in an MCBPL plane.
	BHI	MCBSTx
	ST	MCBOn
	MOVE.W	MSplitL2,MCBLo		; The SCREEN 3 band: to the bottom.
	MOVE.W	#256,MCBHi
	MOVE.B	#8,MCBMode
	MOVE.B	#3,REGS+ScrModo
	MOVE.B	V9Scr5,MCBSv		; SCREEN 5's fetch state, as ModoGfx5 and
	MOVE.B	V9Fm32Ok,MCBSv+1	; Mode5Fetch set it (MODESW cleared it at
	MOVE.B	V9Fm32,MCBSv+2		; the second split).
	MOVE.B	V9958On,V9Scr5
	ST	V9Fm32Ok
	SF	V9Fm32
	TST.B	V9Scr5
	BEQ	MCBSRet
	MOVE.B	V9R26Used,V9Fm32
	RTS
; One split, SCREEN 3 above a SCREEN 5 frame (PapaZeroR: the 3D view, a
; line interrupt at line 159 to SCREEN 5 for the HUD, back in the vertical
; blank). The frame renders as SCREEN 5 already (its mode and fetch state
; stay); MCBDraw draws the SCREEN 3 lines 0 to MSplitL - 1 into the band
; planes, the copper points them there (AcCoG3T), the sprites: mode 1 on
; the band (MCBSpr), mode 2 below it (MCBSp2).
MCBSt1:	CMP.B	#8,MSplitTop		; SCREEN 3 on top,
	BNE.S	MCBSTx
	CMP.B	#3,REGS+ScrModo		; SCREEN 5 below.
	BNE.S	MCBSTx
	CMP.W	#128,PlStrideW		; 212 rows in an MCBPL plane.
	BHI.S	MCBSTx
	ST	MCBOn
	CLR.W	MCBLo
	MOVE.W	MSplitL,MCBHi
	MOVE.B	#3,MCBMode
	MOVE.B	V9Scr5,MCBSv
	MOVE.B	V9Fm32Ok,MCBSv+1
	MOVE.B	V9Fm32,MCBSv+2
	RTS
MCBSTx:					; Another frame: a text-mode render in
	CMP.W	#$000D,MCAGA+2		; a split regime gets its own fetch back
	BNE.S	MCBSRet			; (ModoTxt kept the 32-bit one).
	CMP.B	#2,REGS+ScrModo		; (SCREEN 1, 2: ModoTxt's modes,
	BCS.S	MCBSTt
	CMP.B	#8,REGS+ScrModo		; SCREEN 3 and the text modes.)
	BCS.S	MCBSRet
MCBSTt:	MOVE.W	#$0003,MCAGA+2
MCBSRet:
	RTS

; After the render (E1FTail, RefrCon): the frame's mode and fetch state back.
MCBEnd:
	TST.B	MCBOn
	BEQ.S	MCBERet
	SF	MCBOn
	MOVE.B	MCBMode,REGS+ScrModo
	MOVE.B	MCBSv,V9Scr5
	MOVE.B	MCBSv+1,V9Fm32Ok
	MOVE.B	MCBSv+2,V9Fm32
MCBERet:
	RTS

; The band planes of a SCREEN 4/5/3 frame (G3TPrep, MCBDraw, AcCoG3T): 4
; planes of 212 rows of up to 128 bytes at their display lines, planes 0/1
; in EEBufA/EEBufB (the SP2 even|even rows of the SCREEN 5 lines between,
; so never these rows: their EEKey keys are cleared), 2/3 in SCREENP (the
; bitmap-pair split's, BMSKey cleared as G3TPrep does). No chip of its own.
MCBBase:
	MOVE.L	#EEBufA,G3TPB
	MOVE.L	#SCREENP,G3TPB+4
	MOVE.L	#MCBPL,G3TPD
	MOVE.L	#-1,BMSKey
	RTS

; PRINT5 of a SCREEN 4/5/3 frame: the SCREEN 4 and SCREEN 5 bands' sprites
; (mode 2) as Amiga sprites, as a SCREEN 5 frame's (SPRMODE5), with R#1 as
; it was above the second split and IMPSPR2's pass clipped to the lines above
; it (MCBSp2); the SCREEN 3 band's (mode 1) in its rows (MCBSpr). (Not
; TRANSSPR/IMPSPR: IMPSPR ends by setting NEXTCOPP to its COPPER2/COPPER2B,
; the character-mode list with the sprite colour slots, and the frame showed
; the SCREEN buffer, not the bands.)
PR5MCSp:
	MOVE.B	REGS+DVDP1,MCBR1s
	TST.W	MCBLo			; (SCREEN 3 at the top: the mode 2
	BEQ.S	PR5MC1			; lines are below it, R#1 as now.)
	MOVE.B	MS2R1,REGS+DVDP1
PR5MC1:	JSR	SPRMODE5
	MOVE.B	MCBR1s,REGS+DVDP1
	JMP	MCBSpr

; MCBSp2 (IMPSPR2 in an MCBOn frame): one band pass (IMPSPR2B's clipping),
; display lines 0 to MSplitL2 - 1, the attribute table at R#5 as IMPSPR2n,
; R#23 as it was at the split (TabRasDATA, MODESW), the patterns at R#6.
MCBSp2:
	ST	BandPass
	SF	BandLater
	CLR.W	BandLo
	MOVE.W	MCBLo,D0		; Above the SCREEN 3 band (F-Nano 2),
	MOVE.W	D0,BandHi		; or (band at the top, PapaZeroR) below
	BNE.S	MCBS2a			; it to the bottom, R#23 as it was at
	MOVE.W	#256,BandHi		; the split.
	MOVE.W	MCBHi,D0
	MOVE.W	D0,BandLo
MCBS2a:	MOVE.B	(TabRasDATA+4.L,D0.W*8),BandLinYCur
	MOVE.L	REGS+PVDP6,BandPatCur
	JSR	IMPSPR2m
	SF	BandPass
	RTS

; MCBSpr: sprite mode 1 on the SCREEN 3 band's lines, drawn into the band rows
; MCBDraw has just redrawn. The attribute table at PVDP5 (R#5 << 7), the
; patterns at PVDP6: up to 32 entries, the list ends at Y = 208; colour =
; attribute & 15 (0: transparent), EC (bit 7) 32 dots left; R#1 SI 16x16,
; MAG doubled. Sprite row r is VRAM line (Y + 1 + r) & 255, shown at display
; line (that - R#23) & 255 (the V9938's sprites scroll with R#23). The first
; four sprites on a line only (the VDP stops there), a lower number in front
; (drawn last). Screen dot x is band row dot x + 8 R#26 - R#27 (the adjust
; state of the band's last event, AdjCur, as AcCoG3T's Adj5Calc steps the
; pointers; R#18 moves both), wrapping in the row, in both copies.
MCBSpr:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	REGS,A3
	LEA	MCBCnt,A0
	MOVEQ	#212/4-1,D0
MCBSc:	CLR.L	(A0)+
	DBF	D0,MCBSc
	MOVEQ	#0,D0			; Row dots (256, 512 in layout 2), the
	MOVE.W	#256,D1			; copy at +row dots (layouts 1, 2), the
	MOVE.W	PlStrideW,D2		; shift.
	CMP.W	#32,D2
	BEQ.S	MCBSl
	CMP.W	#128,D2
	BNE.S	MCBSl
	MOVE.W	#512,D1
MCBSl:	MOVE.W	D1,MCBRD
	TST.B	V9Fm32
	BEQ.S	MCBSs
	MOVEQ	#31,D0
	CMP.W	#512,D1
	BNE.S	MCBSs1
	MOVEQ	#63,D0
MCBSs1:	AND.B	AdjCur+7,D0		; R#26
	LSL.W	#3,D0
	MOVEQ	#7,D2
	AND.B	AdjCur+5,D2		; R#27
	SUB.W	D2,D0
MCBSs:	MOVE.W	D0,MCBSh
	LEA	DIRVRAM,A4
	MOVE.L	A4,A5
	ADD.L	PVDP5(A3),A4		; Attributes,
	ADD.L	PVDP6(A3),A5		; patterns.
	MOVEQ	#8,D6			; Lines a sprite covers.
	BTST	#1,DVDP1(A3)
	BEQ.S	MCBSi
	MOVEQ	#16,D6
MCBSi:	BTST	#0,DVDP1(A3)
	BEQ.S	MCBSg
	ADD.W	D6,D6
MCBSg:	MOVEQ	#0,D5
	MOVE.B	MCBR23,D5
; Pass 1, in order: each sprite's rows on the band's lines, four a line.
	LEA	MCBVis,A1
	LEA	MCBCnt,A2
	MOVEQ	#0,D7
MCBS1:	MOVE.B	(A4,D7.W*4),D0
	CMP.B	#208,D0
	BEQ.S	MCBS1e
	MOVEQ	#0,D3
	MOVEQ	#0,D1
	MOVE.B	D0,D1
	ADDQ.W	#1,D1
	SUB.W	D5,D1			; Row 0's display line.
	MOVEQ	#0,D2
MCBS1r:	MOVE.W	D1,D4
	ADD.W	D2,D4
	AND.W	#$FF,D4
	CMP.W	MCBLo,D4
	BCS.S	MCBS1n
	CMP.W	MCBEndL,D4
	BCC.S	MCBS1n
	CMP.B	#4,(A2,D4.W)
	BCC.S	MCBS1n
	ADDQ.B	#1,(A2,D4.W)
	BSET	D2,D3
MCBS1n:	ADDQ.W	#1,D2
	CMP.W	D6,D2
	BCS.S	MCBS1r
	MOVE.L	D3,(A1,D7.W*4)
	ADDQ.W	#1,D7
	CMP.W	#32,D7
	BCS.S	MCBS1
MCBS1e:
; Pass 2, from the last: their rows.
MCBS2:	SUBQ.W	#1,D7
	BMI	MCBSend
	MOVE.L	(A1,D7.W*4),D3
	BEQ.S	MCBS2
	LEA	(A4,D7.W*4),A0
	MOVEQ	#$0F,D0
	AND.B	3(A0),D0
	BEQ.S	MCBS2			; Colour 0: transparent.
	MOVE.W	D0,MCBSCo
	MOVEQ	#0,D0
	MOVE.B	1(A0),D0
	BTST	#7,3(A0)		; EC
	BEQ.S	MCBSec
	SUB.W	#32,D0
MCBSec:	MOVE.W	D0,MCBSXp
	MOVEQ	#0,D0
	MOVE.B	2(A0),D0
	BTST	#1,DVDP1(A3)
	BEQ.S	MCBSp
	AND.B	#$FC,D0
MCBSp:	LSL.W	#3,D0
	LEA	(A5,D0.W),A6		; Its pattern.
	MOVEQ	#0,D1
	MOVE.B	(A4,D7.W*4),D1
	ADDQ.W	#1,D1
	SUB.W	D5,D1
	MOVE.W	D1,MCBSY		; Row 0's display line.
	MOVEQ	#0,D2			; Row.
MCBS2r:	BTST	D2,D3
	BEQ	MCBS2n
	MOVE.W	D2,D4			; Pattern row: r, r / 2 with MAG.
	BTST	#0,DVDP1(A3)
	BEQ.S	MCBS2m
	LSR.W	#1,D4
MCBS2m:	MOVEQ	#0,D0
	MOVE.B	(A6,D4.W),D0		; Left 8 dots,
	MOVEQ	#8,D1
	BTST	#1,DVDP1(A3)
	BEQ.S	MCBS2s
	LSL.W	#8,D0
	MOVE.B	16(A6,D4.W),D0		; and the right 8 (16x16).
	MOVEQ	#16,D1
MCBS2s:	BTST	#0,DVDP1(A3)
	BEQ.S	MCBS2d
	CMP.W	#16,D1			; MAG: each bit twice.
	BEQ.S	MCBS2w
	MOVE.W	(SCDbl.L,D0.W*2),D0
	BRA.S	MCBS2v
MCBS2w:	MOVE.W	D0,-(SP)
	AND.W	#$FF,D0
	MOVE.W	(SCDbl.L,D0.W*2),D0
	SWAP	D0
	CLR.W	D0
	MOVE.W	(SP)+,D4
	LSR.W	#8,D4
	MOVE.W	(SCDbl.L,D4.W*2),D4
	SWAP	D0
	SWAP	D4
	CLR.W	D4
	OR.L	D4,D0			; (the left byte's dots high)
MCBS2v:	ADD.W	D1,D1
MCBS2d:	MOVEQ	#32,D4			; Left-justified: bit 31 the first dot.
	SUB.W	D1,D4
	LSL.L	D4,D0
	MOVE.W	MCBSY,D4
	ADD.W	D2,D4
	AND.W	#$FF,D4			; Display line.
	BSR	MCBSRow
MCBS2n:	ADDQ.W	#1,D2
	CMP.W	D6,D2
	BCS	MCBS2r
	BRA	MCBS2
MCBSend:
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; MCBSRow: D0.L = the dots (bit 31 first), D1.W = their count (8-32), D4.W =
; display line; MCBSXp, MCBSCo. Clipped to screen dots 0-255, then into the
; band row at (x + MCBSh) mod MCBRD, wrapping, in both copies. Keeps D2, D3,
; D5-D7, A0-A6.
MCBSRow:
	MOVEM.L	D2-D3/D5-D7/A0-A2,-(SP)
	MOVE.W	MCBSXp,D2
	BPL.S	MCBRl
	NEG.W	D2			; Left of dot 0: drop those.
	CMP.W	D1,D2
	BCC	MCBRx
	LSL.L	D2,D0
	SUB.W	D2,D1
	MOVEQ	#0,D2
MCBRl:	MOVE.W	#256,D3			; Right of 255: drop those.
	SUB.W	D2,D3
	BLE	MCBRx
	CMP.W	D3,D1
	BLS.S	MCBRr
	MOVE.W	D3,D1
MCBRr:	ADD.W	MCBSh,D2
	MOVE.W	MCBRD,D3
	SUBQ.W	#1,D3
	AND.W	D3,D2			; Row dot.
	MOVEQ	#0,D3			; Row base: D3.L = line * stride.
	MOVE.W	D4,D3
	MULU	PlStrideW,D3
	MOVE.L	G3TPB,A0
	ADDA.L	D3,A0			; Planes 0 (A0) and 1 (A0 + A2),
	MOVE.L	G3TPB+4,A1
	ADDA.L	D3,A1			; 2 (A1) and 3 (A1 + A2).
	MOVE.L	G3TPD,A2
	MOVE.W	MCBRD,D3		; First part: up to the row's end,
	SUB.W	D2,D3
	CMP.W	D1,D3
	BCC.S	MCBR1
	MOVE.L	D0,-(SP)
	MOVE.W	D1,-(SP)
	MOVE.W	D3,D1
	BSR.S	MCBRSeg
	MOVE.W	(SP)+,D1
	MOVE.L	(SP)+,D0
	LSL.L	D3,D0			; then the rest from dot 0.
	SUB.W	D3,D1
	MOVEQ	#0,D2
MCBR1:	BSR.S	MCBRSeg
MCBRx:	MOVEM.L	(SP)+,D2-D3/D5-D7/A0-A2
	RTS
; D0.L dots (bit 31 first), D1.W count (1-32), D2.W row dot: each plane's
; bits (colour bit set: OR, clear: AND NOT), in the row and its copy.
MCBRSeg:
	MOVEM.L	D0-D7,-(SP)
	MOVE.W	D1,D5			; (BF width 32: 0)
	AND.W	#31,D5
	MOVEQ	#32,D6
	SUB.W	D1,D6
	LSR.L	D6,D0			; Right-justified, D1 bits.
	MOVE.W	MCBSCo,D7
	MOVEQ	#0,D4
	MOVE.W	D2,D4
	BSR.S	MCBRPl			; The row,
	CMP.W	#32,PlStrideW
	BEQ.S	MCBRS1
	ADD.W	MCBRD,D4		; its copy.
	BSR.S	MCBRPl
MCBRS1:	MOVEM.L	(SP)+,D0-D7
	RTS
; D4.L = bit offset, D5 = width, D0 = bits, D7 = colour: the 4 planes.
MCBRPl:
	BFEXTU	(A0){D4:D5},D1
	BSR.S	MCBRb
	BFINS	D1,(A0){D4:D5}
	LSR.W	#1,D7
	BFEXTU	(A0,A2.L){D4:D5},D1
	BSR.S	MCBRb
	BFINS	D1,(A0,A2.L){D4:D5}
	LSR.W	#1,D7
	BFEXTU	(A1){D4:D5},D1
	BSR.S	MCBRb
	BFINS	D1,(A1){D4:D5}
	LSR.W	#1,D7
	BFEXTU	(A1,A2.L){D4:D5},D1
	BSR.S	MCBRb
	BFINS	D1,(A1,A2.L){D4:D5}
	MOVE.W	MCBSCo,D7
	RTS
MCBRb:	BTST	#0,D7
	BEQ.S	MCBRb0
	OR.L	D0,D1
	RTS
MCBRb0:	MOVE.L	D0,D3
	NOT.L	D3
	AND.L	D3,D1
	RTS

; The SCREEN 3 (multicolour) lines MCBLo to MCBHi - 1 (MCBSet: MSplitL2 to
; the display's end, or 0 to MSplitL - 1 with SCREEN 3 on top), from VRAM
; with the frame's R#2, R#4 and R#23 (written for them: the render comes
; after the split) into SCREENP at their display lines, rows PlStrideW apart
; (MCBP: G3TPrep's layout and row copies in a buffer of its own, as SP2's
; 128-byte rows take 27 KB a plane). VRAM line v = (line + R#23) & 255: name
; R#2 table + (v / 8) * 32 + column; its pattern byte at the R#4 table +
; name * 8 + (v / 4) & 7; high nibble the left 4 dots' colour, low the right.
MCBDraw:
	TST.B	MCBOn
	BEQ	MCBDRet
	MOVEM.L	D0-D7/A0-A6,-(SP)
	TST.B	MCBTabOK		; MCBTab: a pattern byte's 4 plane bytes
	BNE.S	MCBTbD			; (plane 0 in the low byte, as G3TPrep).
	LEA	MCBTab,A0
	MOVEQ	#0,D0
MCBTbB:	MOVEQ	#0,D1
	MOVEQ	#3,D2
MCBTbP:	LSL.L	#8,D1
	MOVE.W	D2,D3
	ADDQ.W	#4,D3
	BTST	D3,D0
	BEQ.S	MCBTb1
	OR.B	#$F0,D1
MCBTb1:	BTST	D2,D0
	BEQ.S	MCBTb2
	OR.B	#$0F,D1
MCBTb2:	DBF	D2,MCBTbP
	MOVE.L	D1,(A0)+
	ADDQ.W	#1,D0
	CMP.W	#256,D0
	BCS.S	MCBTbB
	ST	MCBTabOK
MCBTbD:
	LEA	REGS,A3
	LEA	DIRVRAM,A4
	MOVE.L	PVDP4(A3),D0		; Pattern table (a band above a table
	MOVE.W	TSplit,D1		; split: the one before it).
	BEQ.S	MCBPt
	CMP.W	MCBHi,D1
	BCS.S	MCBPt
	MOVE.L	TA_PVDP4,D0
MCBPt:	ADD.L	D0,A4
	LEA	MCBTab,A6
	MOVE.W	MCBLo,D7		; R#2 and R#23 at the band's first line
	MOVE.B	(TabRasDATA+1.L,D7.W*8),MCBR2	; (MODESW), then at each
	MOVE.B	(TabRasDATA+4.L,D7.W*8),MCBR23	; pointer event below.
	MOVE.W	#192,D6
	BTST	#7,DVDP9(A3)		; LN: 212 lines.
	BEQ.S	MCBN
	MOVE.W	#212,D6
MCBN:	CMP.W	MCBHi,D6
	BLS.S	MCBN1
	MOVE.W	MCBHi,D6
MCBN1:	MOVE.W	D6,MCBEndL		; (MCBSpr: the band's end)
	BSR	MCBBase
	MOVE.L	G3TPD,A3		; (A3: plane 0 to 1, 2 to 3)
	MOVE.W	MCBLo,D7
	CMP.W	D6,D7
	BCC	MCBDEnd
MCBLn:
	BTST	#0,(TabRasCMDS.L,D7.W)
	BEQ.S	MCBLe
	MOVE.B	(TabRasDATA+1.L,D7.W*8),MCBR2
	MOVE.B	(TabRasDATA+4.L,D7.W*8),MCBR23
MCBLe:	MOVEQ	#0,D0
	MOVE.B	MCBR2,D0
	AND.B	#$7F,D0
	MOVEQ	#10,D1
	LSL.L	D1,D0
	BSR	CharSp2			; (SP2: the left half, G3TBd)
	LEA	DIRVRAM,A5
	ADDA.L	D0,A5			; Name table.
	MOVEQ	#0,D4
	MOVE.B	MCBR23,D4		; R#23.
	MOVEQ	#0,D0
	MOVE.W	D7,D0
	MULU	PlStrideW,D0
	MOVE.L	G3TPB,A0
	ADDA.L	D0,A0			; Planes 0 and 1 (A0, +A3),
	MOVE.L	G3TPB+4,A1		; 2 and 3 (A1, +A3).
	ADDA.L	D0,A1
	MOVE.L	#-1,(EEKey.L,D7.W*4)	; (EEBuf's row: its key gone)
	MOVE.W	D7,D5
	ADD.W	D4,D5
	AND.W	#$FF,D5			; v
	MOVE.W	D5,D1
	LSR.W	#3,D1
	LSL.W	#5,D1
	LEA	(A5,D1.W),A2		; its name row,
	MOVE.W	D5,D3
	LSR.W	#2,D3
	AND.W	#7,D3			; its byte in a pattern.
	MOVEQ	#32-1,D2
	CMP.W	#128,PlStrideW		; (Layout 2: the pair row, as G3TPrep.)
	BNE.S	MCBCol
	MOVEQ	#64-1,D2
MCBCol:
	MOVEQ	#0,D0
	MOVE.B	(A2)+,D0
	LSL.W	#3,D0
	OR.W	D3,D0
	MOVEQ	#0,D1
	MOVE.B	(A4,D0.W),D1
	MOVE.L	(A6,D1.W*4),D0
	MOVE.B	D0,(A0)
	LSR.L	#8,D0
	MOVE.B	D0,(A0,A3.L)
	LSR.L	#8,D0
	MOVE.B	D0,(A1)
	LSR.L	#8,D0
	MOVE.B	D0,(A1,A3.L)
	ADDQ.W	#1,A0
	ADDQ.W	#1,A1
	CMP.W	#32,D2
	BNE.S	MCBCnx
	SUBA.W	#32,A2
	ADDA.L	G3TBd,A2
MCBCnx:	DBF	D2,MCBCol
	BSR	G3TWid
	BEQ.S	MCBNoCp			; The row's copies (layouts 1, 2).
	MOVE.L	A0,A2
	BSR	G3TCpy
	LEA	(A0,A3.L),A2
	BSR	G3TCpy
	MOVE.L	A1,A2
	BSR	G3TCpy
	LEA	(A1,A3.L),A2
	BSR	G3TCpy
MCBNoCp:
	ADDQ.W	#1,D7
	CMP.W	D6,D7
	BCS	MCBLn
MCBDEnd:
	MOVEM.L	(SP)+,D0-D7/A0-A6
MCBDRet:
	RTS
MSplitL2:	DC.W	0		; Second mode split's line, 0: none.
MCBLo:		DC.W	0		; MCBSet: the SCREEN 3 band's lines,
MCBHi:		DC.W	0		; MCBLo to MCBHi - 1.
MS2Top:		DC.B	0		; The mode above it.
MS2R1:		DC.B	0		; R#1 above it (MODESW), PR5MCSp.
MCBR1s:		DC.B	0		; PR5MCSp: R#1 at the render.
MCBOn:		DC.B	0		; This frame: SCREEN 4/5/3 or 3/5 as SCREEN 5.
MCBMode:	DC.B	0		; Its ScrModo (MCBEnd).
MCBR2:		DC.B	0		; MCBDraw: the line's R#2 and R#23.
MCBR23:		DC.B	0
	CNOP	0,4
MCBEndL:	DC.W	212		; MCBDraw: the display's last line + 1.
MCBRD:		DC.W	256		; MCBSpr: row dots, the shift, a sprite's
MCBSh:		DC.W	0		; x, colour and row 0's line.
MCBSXp:		DC.W	0
MCBSCo:		DC.W	0
MCBSY:		DC.W	0
	CNOP	0,4
MCBCnt:		DS.B	212		; Sprites on each line (four at most).
	CNOP	0,4
MCBVis:		DS.L	32		; Each sprite's rows shown (bit r).
MCBTabOK:	DC.B	0
MCBSv:		DS.B	4		; V9Scr5, V9Fm32Ok, V9Fm32.
	CNOP	0,4
MCBTab:		DS.L	256
MCBPL=212*128				; A band plane (MCBBase): 212 rows of up to 128 bytes.
	ENDC
MsNewW:		DC.W	0
MSplitL:	DC.W	0		; First line in the new mode, 0: none.
MsOld:		DC.B	0
MSplitTop:	DC.B	0		; Mode above the split.
MS_DVDP2:	DC.B	0		; R#2 / R#23 there.
MS_LinY:	DC.B	0
MSplitSeen:	DC.B	0		; Frames left in the split regime.
; LMMC state: D1/D4/D5/D6/A5, 20 bytes. It used to be CPUCopyBufer(A3), a
; 4-byte slot at REGS+$6F0, so every LMMC overwrote DatDAA (DAA) and DVDP4
; (R#4: TBloque then took block 3's patterns from block 0, BUN-GA-RUA's HUD).
CPUCopyBuf:	DS.L	5
MSplitOn5:	DC.B	0		; SCREENT shown this render.
		EVEN
PalDbgBlk:
PalSplitSeen:	DC.B	0		; Frames left with mid-frame palettes.
		EVEN
PALEVMAX=6
PalEvN:		DC.W	0		; Palette events this frame (OUT9Ab).
PalEvTmp:	DC.W	0
PalEvLast:	DC.W	0		; Line of the last event's first write.
PalEvLines:	DS.W	PALEVMAX	; Line each event applies from.
PalEvBuf:	DS.B	32*PALEVMAX	; Its 16 colours (as MSX2Pal).
PalTop:		DS.W	16		; Palette at the frame's top.
PalDbgEnd:
SCRTDirty:	DC.B	$FF		; SCREEN 5/7 planes written since the copy.
		EVEN
MSFKey:		DC.L	-1		; Split line, R#2, R#23 of the copy.
SCRTLo:		DC.L	0		; VRAM range of the page copied,
SCRTHi:		DC.L	$20000
SCRTBLo:	DC.W	0		; and its 1 KB blocks.
SCRTBHi:	DC.W	128
LastRend:	DC.B	$FF		; Mode of the last render.
M5Tracked:	DC.B	0		; This SCREEN 5 stay marks the SCREEN 4 cache.
		EVEN

; ---------------------------------------------------------------------
; (4.0) Bitmap-pair mode split (Docs/bitmap_mode_split.md): SCREEN 8 over
; SCREEN 5 (Manbow 2's title) or 5 over 8. The frame renders in the mode
; at its end (the bottom: SCR0, its PRINT routine, its R#23), the lines
; above the split come from SCREENP, the top page converted on its own,
; through the top mode's copper list (its palette loads in the vertical
; blank) and a switch event at the split line (AcCoBMSw). Entering the
; mode that doesn't own SCR0 keeps SCR0 (ModoGfx8/5: BMSK8/BMSK5) and
; writes VRAM and the dirty flags only (OUT98XM), which BMSConv8/5 read.
; Before the copper build: is this render a pair split (MODESW's split,
; the mode now the other one of the pair)? Then the bottom's registers go
; to the split line's event and its page wrap, the top page is converted
; (all of it when the page, the pair or a VDP command changed, else the
; bytes written since) and BMSList is the top mode's copper list.
	CNOP	0,4
BMSPrep:
	CMP.B	#2,REGS+ScrModo	; (5.0) A SCREEN 4 frame with the 32-bit
	BNE.S	BMSFmOk			; fetch a split regime kept (ModoTxt4,
	CMP.W	#$000D,MCAGA+2		; ModoGfx5): its own 64-bit one.
	BNE.S	BMSFmOk
	MOVE.W	#$000F,MCAGA+2
BMSFmOk:
	IFD	TURBOR
	JSR	MCBSet			; (turbo R) SCREEN 4, 5 and 3 in a frame.
	JSR	G3TPrep			; (turbo R) SCREEN 4 above SCREEN 5.
	JSR	MCBDraw			; (turbo R) SCREEN 3 below SCREEN 5.
	ENDC
	SF	BMSOn
	IFD	TURBOR
	SF	BMSWide
	ENDC
	TST.W	MSplitL
	BEQ	BMSPRet
	TST.B	BMSPair
	BEQ	BMSPRet
	TST.B	DirPrefs+$6B		; (Planes kept: Refresh 100% Graphics.)
	BEQ	BMSPRet
	CMP.W	#$01FC,MCAGA		; AGA only.
	BNE	BMSPRet
	MOVEM.L	D0-D7/A0-A3,-(SP)
	LEA	REGS,A3
	MOVE.B	MSplitTop,D0
	MOVE.B	ScrModo(A3),D1
	MOVE.B	D0,D2
	EOR.B	D1,D2
	CMP.B	#4,D2			; Still the pair's other mode at the end.
	BNE	BMSPFin
	CMP.B	#$07,D0			; A SCREEN 5 top on the MSX2+ machine: not
	BEQ.S	BMSPTopOK		; yet (SCREENP has 32-byte rows and the
	TST.B	V9958On			; 64-bit fetch; the V9958 SCREEN 5 path
	BNE	BMSPFin			; has 32-bit fetch and the R#26 step).
BMSPTopOK:
	MOVE.B	D0,BMSTop
	MOVE.B	D1,BMSBot
	MOVE.W	MSplitL,BMSLine
	MOVE.L	#COPPER8,BMSList
	CMP.B	#$07,D0
	BEQ.S	BMSPL8
	MOVE.L	#COPPER8P,BMSList
BMSPL8:
	ST	BMSOn
	IFD	TURBOR			; (5.8.1) SCREEN 8 (or YJK) above a V9958
	CMP.B	#$07,BMSTop		; SCREEN 5 that scrolls with R#26 (V9Fm32,
	BNE.S	BMSPNw			; the 32-bit fetch for the frame): the top
	TST.B	V9Fm32			; scrolls with R#26/R#27 too, from 64-byte
	BEQ.S	BMSPNw			; rows (BMSWide: BMSConv8, AcCoGBY8W).
	ST	BMSWide
BMSPNw:
	ENDC
; The bottom's registers at the split line: its pointers and R#18.
	MOVE.W	MSplitL,D0
	LEA	(TabRasDATA.L,D0.W*8),A0
	MOVE.B	DVDP2(A3),1(A0)
	MOVE.B	VDPAdjust(A3),3(A0)
	MOVE.B	VDPLinY(A3),4(A0)
	MOVE.B	V9R27,5(A0)
	MOVE.B	V9R25,6(A0)
	MOVE.B	V9R26,7(A0)		; (MSX2+ step 2: R#26 too.)
	OR.B	#$03,(TabRasCMDS.L,D0.W)
; Its page wrap (line 256 - R#23) below the split: pointers again. The
; top's (DesLinY, MiraInter0) below the split would set the top's
; registers there: the bottom's instead.
	MOVEQ	#0,D1
	SUB.B	VDPLinY(A3),D1
	BSR.S	BMSPWrap
	MOVE.W	DesLinY(A3),D1
	BSR.S	BMSPWrap
; The top page into SCREENP.
	MOVEQ	#$60,D3			; Its page bits: R#2 bits 5-6 (SCREEN 5)...
	CMP.B	#$07,BMSTop
	BNE.S	BMSPPg
	MOVEQ	#$20,D3			; ...or bit 5 (SCREEN 8).
BMSPPg:
	AND.B	MS_DVDP2,D3
	MOVE.W	D3,D2
	LSL.W	#8,D2
	MOVE.B	BMSTop,D2
	SWAP	D2
	MOVE.B	BMSBot,D2
	IFD	TURBOR
	TST.B	BMSWide			; (5.8.1) The rows' layout too.
	BEQ.S	BMSPKy
	OR.B	#$80,D2
BMSPKy:
	ENDC
	TST.B	BMSCmd
	BNE.S	BMSPFull
	CMP.L	BMSKey,D2
	BEQ.S	BMSPInc
BMSPFull:
	ST	BMSFull
BMSPInc:
	MOVE.L	D2,BMSKey
	SF	BMSCmd
	CMP.B	#$07,BMSTop
	BNE.S	BMSPTop5
	BSR	BMSConv8
	BRA.S	BMSPFin
BMSPTop5:
	BSR	BMSConv5
BMSPFin:
	MOVEM.L	(SP)+,D0-D7/A0-A3
BMSPRet:
	RTS
; D1.W = a line: below the split (and in the display), the bottom's
; registers (A0) and a pointer event there.
BMSPWrap:
	CMP.W	D0,D1
	BLS.S	BMSPWrapN
	CMP.W	#212,D1
	BCC.S	BMSPWrapN
	LEA	(TabRasDATA.L,D1.W*8),A1
	MOVE.L	(A0),(A1)
	MOVE.L	4(A0),4(A1)
	OR.B	#$01,(TabRasCMDS.L,D1.W)
BMSPWrapN:
	RTS

; After the render, SCREEN 5 above SCREEN 8: COPPER8P's SCREEN 5 colours
; (the sprites' and the palette's, as MASTERCOPPER loads them), its blank
; bank (the border colour) and its line-0 plane pointers. (The copper may
; (5.1.1) BMSEnd5 (PRINT5, each SCREEN 5 render): SCREEN 5 entered during a
; pair-split regime (BMSK5: SCR0 kept as SCREEN 8's planes, port 98h on
; OUT98XM) whose splits have stopped, the game staying in SCREEN 5 (F-1
; Spirit 3D Special: its YJK picture, then SCREEN 5 from a mid-display
; switch, never entered again). SCR0 is AmiMSX's own cache (the VDP shows
; VRAM in the current mode): rebuild it for SCREEN 5 as a plain entry
; does (ModoGfx5's M5Planes path): layout, handlers, fetch, all of VRAM.
; Without this, SCREEN 8's planes showed as SCREEN 5 (sheared rows).
	CNOP	0,4
BMSEnd5:
; (5.8) The V9958 path's own fetch once a pair regime is over. SCREEN 5
; entered while a pair split's regime still ran (BMSPair, MSplitSeen) left
; V9Fm32Ok clear (ModoGfx5: the regime's FMODE is BMSPost's and AcCoBMSw's),
; and nothing set it when the splits stopped, so a game staying in SCREEN 5
; kept the 64-bit fetch under the 32-bit pointers and modulo of its R#26
; scroll (V9Fm32): rows sheared 4 bytes a line, 32-dot jumps (Criterion's
; stage after its SCREEN 12 / 5 title). Mode5Fetch (Pl5Frame) then writes
; FMODE $D and DdfSync the window, as for a plain SCREEN 5 entry.
	TST.B	V9Scr5
	BEQ.S	BMSE5Fk
	TST.B	V9Fm32Ok
	BNE.S	BMSE5Fk
	TST.B	BMSOn
	BNE.S	BMSE5Fk
	TST.B	MSplitSeen
	BNE.S	BMSE5Fk
	ST	V9Fm32Ok
BMSE5Fk:
	TST.B	BMSK5
	BEQ	BMSE5Ret
	TST.B	BMSOn			; Still a pair split this render...
	BNE	BMSE5Ret
	TST.B	MSplitSeen		; ...or the regime still on.
	BNE	BMSE5Ret
	MOVEM.L	D0-D7/A0-A2/A4-A6,-(SP)
	LEA	BUFER(A3),A0		; ActPlanos5 saves its registers in
	LEA	PlBufSv,A1		; BUFER, which holds the Z80's here (as
	MOVEQ	#16-1,D1		; Pl5Frame).
BMSE5Sv:
	MOVE.L	(A0)+,(A1)+
	DBF	D1,BMSE5Sv
	SF	BMSK5
	ST	SCRTDirty		; (As M5Planes with no split regime.)
	SF	M5Tracked
	TST.B	V9Scr5			; The V9958 path's own FMODE again (M5Fm).
	BEQ.S	BMSE5Fm
	ST	V9Fm32Ok
BMSE5Fm:
	JSR	Pl5Want			; The layout this frame asks for.
	MOVE.B	D0,PlWant
	CLR.B	Sp2Cnt
	JSR	PlSet
	JSR	Mode5Layout		; Descriptor, port 98h handlers, fetch.
	ST	V5All			; SCR0 held SCREEN 8: all of VRAM.
	JSR	ActPlanos5
	MOVE.L	#ModoChg5a0,DirModoChg(A3)
	LEA	PlBufSv,A0
	LEA	BUFER(A3),A1
	MOVEQ	#16-1,D1
BMSE5Rs:
	MOVE.L	(A0)+,(A1)+
	DBF	D1,BMSE5Rs
	MOVEM.L	(SP)+,D0-D7/A0-A2/A4-A6
BMSE5Ret:
	RTS

; (5.2) BMSEnd8 (PRINT8, each SCREEN 8 render): the mirror case. SCREEN 8
; entered during a pair-split regime (BMSK8: SCR0 kept as SCREEN 5's planes
; and layout, FMODE from BMSPost, port 98h on OUT98XM8) whose splits have
; stopped, the game staying in SCREEN 8 (F-1 Spirit 3D Special's second
; YJK picture: SCREEN 5 -> 8 at line 51 of one frame, then no more mode
; writes). Finish the entry as a plain one (ModoGfx8 without a regime):
; the 32-byte row layout, FMODE, port 98h handlers, and every 32-byte run
; converted again (SCR0 held SCREEN 5's planes). Without this, the picture
; showed through SCREEN 5's layout (striped).
	CNOP	0,4
BMSEnd8:
	TST.B	BMSK8
	BEQ	BMSE8Ret
	IFD	VWLOG
	MOVE.L	D0,-(SP)
	MOVEQ	#0,D0
	TST.B	BMSOn
	BEQ.S	.vb
	ADDQ.B	#2,D0
.vb:	TST.B	MSplitSeen
	BEQ.S	.vm
	ADDQ.B	#1,D0
.vm:	VWLX	$F8,D0
	MOVE.L	(SP)+,D0
	ENDC
	TST.B	BMSOn			; Still a pair split this render...
	BNE.S	BMSE8Ret
	TST.B	MSplitSeen		; ...or the regime still on.
	BNE.S	BMSE8Ret
	MOVEM.L	D0-D1/A0,-(SP)
	SF	BMSK8
	SF	P8All			; (Converted here: P8AllChk has nothing.)
	ST	V5All			; (SCR0 reused: SCREEN 5/7 planes gone.)
	MOVE.W	#$000F,MCAGA+2
	MOVEQ	#0,D0			; Planes in 32-byte rows.
	JSR	PlSet
	MOVE.L	#IN98B,DREGIN98(A3)
	MOVE.L	#OUT98B,DREGOUT98(A3)
	P8INV
	LEA	TAB98,A0		; Every run converted again.
	MOVE.W	#4096-1,D1
	MOVEQ	#-1,D0
BMSE8F:	MOVE.L	D0,(A0)+
	DBF	D1,BMSE8F
	MOVEM.L	(SP)+,D0-D1/A0
BMSE8Ret:
	RTS

; (5.2) P8AllChk (PRINT8, after BMSEnd8): the first SCREEN 8 render after
; another mode's (E1FTail sets P8All). SCR0 held that mode's planes, and
; VRAM written meanwhile is not in TAB98 (SCREEN 5's port 98h writes the
; planes directly, OUT98A), so every 32-byte run is converted again, as
; BMSEnd8 does after a pair regime. F-1 Spirit 3D Special's third YJK
; picture: loaded in SCREEN 5, then SCREEN 8 + YJK from line 255 (no
; split, no regime); YjkSt saw no change (the second picture had left
; YJK on), and the picture showed through SCREEN 5's planes (striped).
; Waits while the pair regime keeps SCR0 as SCREEN 5's (BMSK8: BMSEnd8
; converts all at its end).
	CNOP	0,4
P8AllChk:
	TST.B	P8All
	BEQ.S	P8AChX
	TST.B	BMSK8
	BNE.S	P8AChX
	SF	P8All
	MOVEM.L	D0-D1/A0,-(SP)
	P8INV
	LEA	TAB98,A0
	MOVE.W	#4096-1,D1
	MOVEQ	#-1,D0
P8AChF:	MOVE.L	D0,(A0)+
	DBF	D1,P8AChF
	MOVEM.L	(SP)+,D0-D1/A0
P8AChX:	RTS
P8All:	DC.B	0			; (5.2) The render mode became SCREEN 8.
	EVEN

	IFD	VWLOG
; (debug) VWLOGM's body: A0 = where to go back to (VwlA0 holds A0), A7 the
; Restas table (no stack).
	CNOP	0,4
VwlSub:	MOVE.L	A0,VwlRet
	MOVE.L	D0,VwlD0
	MOVE.L	VwlPtr,D0
	BNE.S	.p
	MOVE.L	#VwlBuf,D0
.p:	MOVE.L	D0,A0
	MOVE.W	KeyFrN+2,(A0)+
	MOVE.W	REGS+CurLine,(A0)+
	MOVE.B	D1,(A0)+
	MOVE.B	D2,(A0)+
	MOVE.W	A5,D0
	SUB.W	(A7),D0
	MOVE.W	D0,(A0)+
	CMP.L	#VwlEnd,A0
	BCS.S	.w
	LEA	VwlBuf,A0
.w:	MOVE.L	A0,VwlPtr
	ADDQ.L	#1,VwlN
	MOVE.L	VwlD0,D0
	MOVE.L	VwlA0,A0
	JMP	([VwlRet])
	ENDC

; be reading them in a vertical blank: one frame with half a palette at
; worst, when the colours change.)
	CNOP	0,4
BMSPost:
	IFD	TURBOR
; (5.8.1) A wide SCREEN 8 top (BMSWide): the 32-bit fetch from the frame's
; start ($000D: DdfSync then sets DDFSTRT $38, where the delay is BPLCON1 &
; 31, as Adj8TCalc counts) and COPPER8's modulo for 64-byte rows less the
; 36 bytes fetched. Else that list's -8 (32-byte rows, 64-bit fetch).
	MOVE.W	#-8,C8AGA+2
	MOVE.W	#-8,C8AGA+6
	TST.B	BMSWide
	BEQ.S	BMSPoNw
	MOVE.W	#64-W5FETCH,C8AGA+2
	MOVE.W	#64-W5FETCH,C8AGA+6
	MOVE.W	#$000D,MCAGA+2
	RTS
BMSPoNw:
	ENDC
	TST.B	BMSOn
	BEQ.S	BMSPoRet
	MOVE.W	#$000F,MCAGA+2		; The top's fetch: 64-bit (SCREEN 8, or
	CMP.B	#$07,BMSTop		; SCREEN 5 on MSX2). ModoGfx5/8 leave it.
	BEQ.S	BMSPoRet
	MOVEM.L	D0-D1/A0-A1,-(SP)
	LEA	COLORSPR2,A0		; (COLORMSX2 follows it.)
	LEA	C8PCol,A1
	MOVEQ	#32-1,D0
BMSPoC:	MOVE.L	(A0)+,(A1)+
	DBF	D0,BMSPoC
	LEA	C8PBlank+2,A1
	MOVE.W	ColBorde+2,D1
	MOVEQ	#16-1,D0
BMSPoB:	MOVE.W	D1,(A1)
	ADDQ.W	#4,A1
	DBF	D0,BMSPoB
	MOVEQ	#0,D1			; The top's planes at line 0 (R#23 there).
	MOVE.B	TabRasDATA+4,D1
	LSL.W	#5,D1
	ADD.L	#SCREENP,D1
	LEA	PLANO5P+2,A1
	MOVEQ	#4-1,D0
BMSPoP:	MOVE.W	D1,4(A1)
	SWAP	D1
	MOVE.W	D1,(A1)
	SWAP	D1
	ADD.L	#BMSPAGE,D1
	ADDQ.W	#8,A1
	DBF	D0,BMSPoP
	MOVEM.L	(SP)+,D0-D1/A0-A1
BMSPoRet:
	RTS

; The SCREEN 8 top page (R#2 bit 5, 64 KB) into SCREENP, as PasaPun8Bpl
; does into SCR0: the 32-byte runs with a dirty flag (TAB98, cleared: the
; SCREEN 5 bottom writes its planes itself), or all of them (BMSFull).
	CNOP	0,4
BMSConv8:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	P8INV
	MOVEQ	#0,D0
	MOVE.B	MS_DVDP2,D0
	AND.W	#$20,D0
	LSL.W	#8,D0			; The page's TAB98 bytes: 0 or 8192.
	LEA	Tab98,A4
	ADD.W	D0,A4
	JSR	YjkBms			; (5.2) YJK: the page's state.
	TST.B	BMSFull
	BEQ.S	BMSC8Inc
	SF	BMSFull
	MOVE.L	A4,A0			; All of it: every flag set.
	MOVE.W	#(8192/4)-1,D1
	MOVEQ	#-1,D2
BMSC8All:
	MOVE.L	D2,(A0)+
	DBF	D1,BMSC8All
BMSC8Inc:
	LEA	DirVRAM,A6
	MOVEQ	#0,D1
	MOVE.W	D0,D1
	LSL.L	#2,D1			; (4.3) Its VRAM: logical 0 or 64 KB, bank 0
	ADD.L	D1,A6			; at 0 or 32 KB (even bytes), bank 1
	LEA	($10000,A6),A3		; (odd) in A3 (VMAP).
	LEA	SCREENP,A0
	LEA	PasPun8Fast,A2
	LEA	TablaPun8Bpl,A5
	MOVE.W	#BMSPAGE,D2
	IFD	TURBOR
	TST.B	BMSWide			; (5.8.1) 64-byte rows: planes 16 KB apart.
	BEQ.S	BMSC8Pw
	MOVE.W	#2*BMSPAGE,D2
BMSC8Pw:
	ENDC
	MOVEQ	#(8*4),D3
	MOVE.W	#$0100,D6
	MOVE.W	#(8192/4)-1,D5		; Flag longs: 32 VRAM bytes each.
BMSC8Buc1:
	TST.L	(A4)+
	BNE.S	BMSC8Rut
	ADDQ	#4,A0
	LEA	16(A6),A6		; (4.3) 16 bytes a bank.
	LEA	16(A3),A3
	DBF	D5,BMSC8Buc1
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
	CNOP	0,4
BMSC8Rut:
	CLR.L	-4(A4)
	IFD	TURBOR
	TST.B	BMSWide			; (5.8.1) Wide rows: the run's place, row
	BEQ.S	BMSC8Nw			; * 64 + column * 4 (8 runs a row).
	MOVE.W	#(8192/4)-1,D0
	SUB.W	D5,D0
	MOVEQ	#7,D1
	AND.W	D0,D1
	LSR.W	#3,D0
	LSL.W	#4,D0
	ADD.W	D1,D0
	LSL.W	#2,D0
	LEA	SCREENP,A0
	ADD.W	D0,A0
BMSC8Nw:
	ENDC
	TST.B	YjkOn8			; (5.2) YJK: the block converted first.
	BEQ.S	BMSYjN
	JSR	YjkBlk8
BMSYjN:
	MOVE.W	#(4)-1,D4
	MOVEQ	#0,D7
BMSC8Buc:
	MOVE.B	(A6)+,D7
	MOVE.L	(A5,D7.W*8),D0
	MOVE.L	4(A5,D7.W*8),D1
	PaPuMa8	A3			; (4.3) Odd bytes from bank 1, even
	PaPuMa8	A6			; from bank 0.
	PaPuMa8	A3
	PaPuMa8	A6
	PaPuMa8	A3
	PaPuMa8	A6
	PaPuMa8	A3
	MOVEQ	#0,D7
	MOVE.B	D0,(A2)+
	LSR.W	#8,D0
	MOVE.B	D0,4-1(A2)
	SWAP	D0
	MOVE.B	D0,8-1(A2)
	LSR.W	#8,D0
	MOVE.B	D0,12-1(A2)
	MOVE.B	D1,16-1(A2)
	LSR.W	#8,D1
	MOVE.B	D1,20-1(A2)
	SWAP	D1
	MOVE.B	D1,24-1(A2)
	LSR.W	#8,D1
	MOVE.B	D1,28-1(A2)
	DBF	D4,BMSC8Buc
	TST.B	YjkOn8
	BEQ.S	BMSYjM
	MOVE.L	YjkSv6,A6
	MOVE.L	YjkSv3,A3
BMSYjM:
	MOVE.L	-4(A2),(A0)+
	LEA	-4(A0,D2.W),A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	ADD.W	D2,A1
	MOVE.L	(A2)+,(A1)
	IFD	TURBOR
	TST.B	BMSWide			; (5.8.1) And again 32 bytes on: each row
	BEQ.S	BMSC8Nc			; twice, so the scrolled fetch wraps to
	LEA	-4(A0),A1		; the row's start (as SCREEN 5's layout 1).
	MOVEQ	#8-1,D0
BMSC8Cp:
	MOVE.L	(A1),32(A1)
	ADD.W	D2,A1
	DBF	D0,BMSC8Cp
BMSC8Nc:
	ENDC
	SUB.W	D3,A2
	DBF	D5,BMSC8Buc1
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

; The SCREEN 5 top page (R#2 bits 5-6, 32 KB) into SCREENP, 4 planes, with
; PU4_BUC (8 VRAM bytes, 16 pixels, to 2 bytes a plane): the 8-byte runs
; with a dirty flag (TAB98, kept: PasaPun8Bpl clears them for the
; SCREEN 8 bottom), or all of them (BMSFull).
	CNOP	0,4
BMSConv5:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	MOVEQ	#0,D0
	MOVE.B	MS_DVDP2,D0
	AND.W	#$60,D0
	LSR.W	#5,D0			; Page 0-3...
	MOVE.W	D0,D1
	LSL.W	#8,D1
	LSL.W	#4,D1			; ...4096 TAB98 bytes...
	LEA	Tab98,A3
	ADD.W	D1,A3
	MOVEQ	#15,D1
	LSL.L	D1,D0			; ...32 KB of VRAM.
	LEA	DirVRAM,A4
	ADD.L	D0,A4
	LEA	SCREENP,A0
	LEA	SCREENP+BMSPAGE,A1
	LEA	SCREENP+(2*BMSPAGE),A2
	LEA	SCREENP+(3*BMSPAGE),A5
	TST.B	BMSFull
	BEQ.S	BMSC5Inc
	SF	BMSFull
	MOVE.W	#4096-1,D7
	MOVE.L	#BMSC5Done,ActPRet
	JMP	PU4_BUC
BMSC5Inc:
	MOVE.W	#4096-1,BMSC5Cnt
	MOVE.L	#BMSC5Next,ActPRet
BMSC5Loop:
	TST.B	(A3)+
	BNE.S	BMSC5Go
	ADDQ.W	#8,A4
	ADDQ.W	#2,A0
	ADDQ.W	#2,A1
	ADDQ.W	#2,A2
	ADDQ.W	#2,A5
BMSC5Next:
	SUBQ.W	#1,BMSC5Cnt
	BCC.S	BMSC5Loop
	BRA.S	BMSC5Done
BMSC5Go:
	MOVEQ	#0,D7			; One run, back at BMSC5Next.
	JMP	PU4_BUC
BMSC5Done:
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

BMSPair:	DC.B	0		; MODESW: the split's modes are a pair (5, 8).
BMSOn:		DC.B	0		; This render shows a pair split.
BMSTop:		DC.B	0		; Mode above the split (3: SCREEN 5, 7: 8)...
BMSBot:		DC.B	0		; ...and below it (the render's).
BMSCmd:		DC.B	0		; A VDP command ran since the last render.
BMSFull:	DC.B	0		; Convert the whole top page.
BMSK8:		DC.B	0		; SCREEN 8 entered with SCR0 kept for SCREEN 5,
BMSK5:		DC.B	0		; SCREEN 5 entered with SCR0 kept for SCREEN 8.
	IFD	TURBOR
BMSWide:	DC.B	0		; (5.8.1) SCREEN 8 top in 64-byte rows (BMSPrep).
	ENDC
		EVEN
BMSLine:	DC.W	0		; First line below the split.
BMSC5Cnt:	DC.W	0
BMSKey:		DC.L	-1		; Top mode, page, bottom mode in SCREENP.
BMSList:	DC.L	COPPER8		; The frame's copper list (PRINT5/8).
; ---------------------------------------------------------------------

	IFD	LAGLOG
; ---------------------------------------=> Lag test build (4.7).
; Per MSX frame (LagRec, 16 bytes): KeyFrN; VBlank count and beam line at the
; end of the emulated frame (pass entry); the same after the wait and the
; input read (sample); the same when the render is done (-1: not rendered).
; LagSum: a sum of the 128 KB VRAM at the render. LagT1 (12 bytes): frame an
; input change was sampled, frame and line the Z80 first read it (keyboard
; row at port A9, or PSG R#14), 0 keyboard / 1 joystick. Into perf.bin.
LAGRN=4096
	CNOP	0,4
LagBeam:
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	RTS
LagEntry:
	MOVE.L	D0,-(SP)
	BSR	LagBeam
	MOVE.W	D0,LagEL
	MOVE.W	FMXVbl,LagEV
	MOVE.L	(SP)+,D0
	RTS
LagSample:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	MOVE.L	LagN,D0
	AND.L	#LAGRN-1,D0
	LSL.L	#4,D0
	LEA	LagRec,A0
	ADD.L	D0,A0
	MOVE.L	KeyFrN,(A0)+
	MOVE.W	LagEV,(A0)+
	MOVE.W	LagEL,(A0)+
	MOVE.W	FMXVbl,(A0)+
	BSR	LagBeam
	MOVE.W	D0,(A0)+
	MOVE.L	#-1,(A0)
	MOVE.L	A0,LagRPtr
	LEA	KEY(A3),A0
	LEA	LagKPrev,A1
	MOVEQ	#0,D1
LagSmK:	MOVE.B	(A0,D1.W),D0
	MOVE.B	(A1,D1.W),D2
	MOVE.B	D0,(A1,D1.W)
	EOR.B	D0,D2
	BEQ.S	LagSmK2
	TST.B	LagKArm
	BNE.S	LagSmK2
	MOVE.B	D1,LagKRow
	ST	LagKArm
	MOVE.L	KeyFrN,LagKFr
LagSmK2:
	ADDQ.W	#1,D1
	CMP.W	#11,D1
	BNE.S	LagSmK
	MOVE.B	DATOJOY1(A3),D0
	CMP.B	LagJPrev,D0
	BEQ.S	LagSmJ
	MOVE.B	D0,LagJPrev
	ST	LagJArm
	MOVE.L	KeyFrN,LagJFr
LagSmJ:	ADDQ.L	#1,LagN
	TST.B	RtgNow			; (an RTG frame: perf_rtg.bin)
	BEQ.S	LagSmR
	ST	LagRtgSeen
LagSmR:
	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
LagRender:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	MOVE.L	LagRPtr,A0
	MOVE.W	FMXVbl,(A0)+
	BSR	LagBeam
	MOVE.W	D0,(A0)
	LEA	DIRVRAM,A1
	MOVE.L	#(128*1024)/4-1,D1
	MOVEQ	#0,D0
LagRS:	ADD.L	(A1)+,D0
	ROL.L	#1,D0
	SUBQ.L	#1,D1
	BPL.S	LagRS
	MOVE.L	LagN,D1
	SUBQ.L	#1,D1
	AND.L	#LAGRN-1,D1
	LSL.L	#2,D1
	LEA	LagSum,A1
	MOVE.L	D0,(A1,D1.L)
	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS
LagT1K:	SF	LagKArm
	MOVEM.L	D0-D1/A0,-(SP)
	MOVE.L	LagKFr,D1
	CLR.W	LagT1Ty
	BRA.S	LagT1
LagT1J:	SF	LagJArm
	MOVEM.L	D0-D1/A0,-(SP)
	MOVE.L	LagJFr,D1
	MOVE.W	#1,LagT1Ty
LagT1:	MOVE.L	LagT1N,D0
	CMP.L	#64,D0
	BCC.S	LagT1x
	ADDQ.L	#1,LagT1N
	MULU.W	#12,D0
	LEA	LagT1Buf,A0
	ADD.L	D0,A0
	MOVE.L	D1,(A0)+
	MOVE.L	KeyFrN,(A0)+
	MOVE.W	CurLine(A3),(A0)+
	MOVE.W	LagT1Ty,(A0)
LagT1x:	MOVEM.L	(SP)+,D0-D1/A0
	RTS
LagEV:		DC.W	0
LagEL:		DC.W	0
LagRPtr:	DC.L	LagDummy
LagDummy:	DC.L	0
LagKPrev:	DCB.B	16,$FF
LagKRow:	DC.B	0
LagKArm:	DC.B	0
LagJPrev:	DC.B	$FF
LagJArm:	DC.B	0
LagRtgSeen:	DC.B	0
		EVEN
LagKFr:		DC.L	0
LagJFr:		DC.L	0
LagT1Ty:	DC.W	0
	ENDC
; ---------------------------------------=> Key script (CLI test hook).
; Records of 8 bytes: frame (MSX frames since power on), keyboard matrix
; row, key mask, hold frames; frame -1 ends the list. A key is down (its
; matrix bits 0) during [frame, frame + hold) and released once after.
; The keys stay usable from the Amiga keyboard otherwise.
	CNOP	0,4
KeyScrRun:
	MOVEM.L	D0-D3/A0-A1,-(SP)
	ADDQ.L	#1,KeyFrN
	MOVE.L	KeyFrN,D3
	MOVE.L	KeyScrPtr,A0
	LEA	KEY(A3),A1
KeyScrBuc:
	MOVE.L	(A0)+,D0		; Frame.
	CMP.L	#-1,D0
	BEQ.S	KeyScrFin
	MOVEQ	#0,D1
	MOVE.B	(A0)+,D1		; Row.
	MOVE.B	(A0)+,D2		; Mask.
	ADDQ.W	#2,A0			; (Hold: read below.)
	CMP.B	#$FF,D1			; Row $FF: snapshot marker.
	BEQ.S	KeyScrSnap
	CMP.B	#$FE,D1			; Row $FE: option (applied at load).
	BEQ.S	KeyScrNx
	CMP.B	#$FC,D1			; Row $FC: state dump (STATEDUMP).
	BEQ.S	KeyScrDump
	CMP.B	#$FB,D1			; (4.3) Row $FB: an Amiga raw key (AKEY).
	BEQ	KeyScrAKey
	CMP.L	D0,D3			; Not yet.
	BCS.S	KeyScrBuc
	SUB.L	D0,D3			; Frames since the press...
	MOVEQ	#0,D0
	MOVE.W	-2(A0),D0
	CMP.L	D0,D3
	BCS.S	KeyScrDn		; ...while held,
	BEQ.S	KeyScrUp		; released just once.
	BRA.S	KeyScrNx
KeyScrDn:
	NOT.B	D2
	AND.B	D2,(A1,D1.W)
	BRA.S	KeyScrNx
KeyScrUp:
	OR.B	D2,(A1,D1.W)
KeyScrNx:
	MOVE.L	KeyFrN,D3
	BRA.S	KeyScrBuc
KeyScrFin:
	MOVEM.L	(SP)+,D0-D3/A0-A1
	RTS
; SNAP: at its frame, hold the emulation for 'hold' Amiga frames with the
; power LED on (CIA-A PRA bit 1 low), so the harness captures exactly this
; MSX frame (it watches the LED in WinUAE's status bar).
KeyScrSnap:
	CMP.L	D0,D3
	BNE.S	KeyScrNx
	IFD	SNAPLIVE
	MOVE.W	-2(A0),SnapLvN		; (debug) Freeze at the next display start.
	ELSE
	MOVE.W	-2(A0),SnapPend		; Freeze after this frame's render.
	ENDC
	BRA.S	KeyScrNx
KeyScrDump:
	CMP.L	D0,D3
	BNE.S	KeyScrNx
	ST	DumpPend		; Copy the state after the key script.
	BRA.S	KeyScrNx
; (4.3) AKEY: press the Amiga raw key D2 at its frame and release it after
; 'hold' frames, through MTECRAW (the Amiga-to-MSX keyboard table).
KeyScrAKey:
	MOVE.L	D3,D1
	SUB.L	D0,D1			; Frames since the press.
	BEQ.S	KeyScrAKDn
	MOVEQ	#0,D0
	MOVE.W	-2(A0),D0
	CMP.L	D0,D1
	BNE	KeyScrNx
	MOVEQ	#1,D1			; Released: bit 0 set.
	BRA.S	KeyScrAKGo
KeyScrAKDn:
	MOVEQ	#0,D1
KeyScrAKGo:
	MOVEQ	#0,D0
	MOVE.B	D2,D0
	ADD.B	D0,D0
	OR.B	D1,D0
	NOT.B	D0			; As the keyboard sends it.
	JSR	MTECRAW
	BRA	KeyScrNx
; SNAP freeze, after the render: hold the finished frame for SnapPend Amiga
; frames with the power LED on (CIA-A PRA bit 1 low), so the harness captures
; exactly this MSX frame (it watches the LED in WinUAE's status bar).
KeySnapDo:
	JSR	DbCommit		; (4.0) the frame just drawn, if double
	MOVEM.L	D0/D2,-(SP)
	MOVE.B	$BFE001,-(SP)
	BSET	#1,$BFE201		; (DDRA: LED bit an output.)
	BCLR	#1,$BFE001		; LED on.
	MOVE.W	SnapPend,D2
	MOVE.W	D2,SnapHold
	CLR.W	SnapPend
	SUBQ.W	#1,D2
KeySnapF:
	MOVE.L	$DFF004,D0		; Wait for a new Amiga frame: past line 20,
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#20,D0
	BCS.S	KeySnapF
KeySnapG:
	MOVE.L	$DFF004,D0		; then back to the top.
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#20,D0
	BCC.S	KeySnapG
	DBF	D2,KeySnapF
	MOVE.B	(SP)+,D0
	AND.B	#$02,D0			; LED back as it was.
	BCLR	#1,$BFE001
	OR.B	D0,$BFE001
	MOVE.W	SnapHold,D2		; Still frozen as long again with the LED
	SUBQ.W	#1,D2			; dark, so the capture sees each SNAP end
KeySnapH:				; even when the next one is a frame away
	MOVE.L	$DFF004,D0		; (consecutive-frame bursts; WinUAE warp
	LSR.L	#8,D0			; mode makes Amiga frames short).
	AND.W	#$1FF,D0
	CMP.W	#20,D0
	BCS.S	KeySnapH
KeySnapI:
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#20,D0
	BCC.S	KeySnapI
	DBF	D2,KeySnapH
	MOVEM.L	(SP)+,D0/D2
	RTS
SnapPend:	DC.W	0
SnapHold:	DC.W	0
DumpPend:	DC.B	0
		EVEN
	IFD	SNAPLIVE
; (4.1.2, debug) -DSNAPLIVE=1: a SNAP freezes at the next display start
; (MiraInter0) instead of after the render: the Amiga shows the copper list
; of the snapped frame with the planes as the next frame's border left them,
; which is what a very fast CPU shows from the top of the screen down (the
; Z80 runs the border before the beam gets there). No stack (Z80 handler).
SnapLiveDo:
	MOVEM.L	D0/D2,SnapLvSv
	MOVE.B	$BFE001,SnapLvLed
	BSET	#1,$BFE201
	BCLR	#1,$BFE001		; LED on.
	MOVE.W	SnapLvN,D2
	MOVE.W	D2,SnapLvH
	CLR.W	SnapLvN
	SUBQ.W	#1,D2
SnapLvF:
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#20,D0
	BCS.S	SnapLvF
SnapLvG:
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#20,D0
	BCC.S	SnapLvG
	DBF	D2,SnapLvF
	MOVE.B	SnapLvLed,D0
	AND.B	#$02,D0
	BCLR	#1,$BFE001
	OR.B	D0,$BFE001		; LED back as it was; then as long again
	MOVE.W	SnapLvH,D2		; with the LED dark, as KeySnapDo.
	SUBQ.W	#1,D2
SnapLvH1:
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#20,D0
	BCS.S	SnapLvH1
SnapLvI:
	MOVE.L	$DFF004,D0
	LSR.L	#8,D0
	AND.W	#$1FF,D0
	CMP.W	#20,D0
	BCC.S	SnapLvI
	DBF	D2,SnapLvH1
	MOVEM.L	SnapLvSv,D0/D2
	JMP	MI0NoLive
SnapLvN:	DC.W	0
SnapLvH:	DC.W	0
SnapLvSv:	DS.L	2
SnapLvLed:	DC.B	0
		EVEN
	ENDC
	IFD	STATEDUMP
; STATEDUMP (PERF builds, debug): a key-script DUMP copies the MSX state into
; StDump (up to 4: MSX frame, MSX RAM RAM00-$100.., VRAM, REGS-$400..+$800);
; PerfDump writes StDumpN and StDump. To find where two runs diverge.
	IFD	STDPLANES
; (4.3 debug) STDPLANES: each dump also holds SCR0 (256 KB) and SCREENP.
STDSIZE=4+(8*($4000+$100))+(128*1024)+$C00+(1024*256)+(8*BMSPAGE)+260+(260*8)+16+32+(2*CoppLineSize*215)+(2*2*1024*8)+8+(4*BANDMAX)
	ELSE
STDSIZE=4+(8*($4000+$100))+(128*1024)+$C00
	ENDC
StDumpGo:
	SF	DumpPend
	MOVEM.L	D0/A0-A1,StDSv
	MOVE.L	StDumpN,D0
	CMP.L	#4,D0
	BCC	StDX
	MULU.L	#STDSIZE,D0
	LEA	StDump,A1
	ADD.L	D0,A1
	MOVE.L	KeyFrN,(A1)+
	LEA	RAM00-$100,A0
	MOVE.L	#(8*($4000+$100))/4-1,D0
StDR:	MOVE.L	(A0)+,(A1)+
	SUBQ.L	#1,D0
	BPL.S	StDR
	LEA	DIRVRAM,A0
	MOVE.L	#(128*1024)/4-1,D0
StDV:	MOVE.L	(A0)+,(A1)+
	SUBQ.L	#1,D0
	BPL.S	StDV
	LEA	REGS-$400,A0
	MOVE.L	#$C00/4-1,D0
StDG:	MOVE.L	(A0)+,(A1)+
	SUBQ.L	#1,D0
	BPL.S	StDG
	IFD	STDPLANES
	LEA	SCR0,A0
	MOVE.L	#(1024*256)/4-1,D0
StDP:	MOVE.L	(A0)+,(A1)+
	SUBQ.L	#1,D0
	BPL.S	StDP
	LEA	SCREENP,A0
	MOVE.L	#(8*BMSPAGE)/4-1,D0
StDQ:	MOVE.L	(A0)+,(A1)+
	SUBQ.L	#1,D0
	BPL.S	StDQ
	LEA	TabRasCMDS,A0		; (and the line events, the split state)
	MOVE.W	#260-1,D0
StDT:	MOVE.B	(A0)+,(A1)+
	DBF	D0,StDT
	LEA	TabRasDATA,A0
	MOVE.W	#260*8-1,D0
StDU:	MOVE.B	(A0)+,(A1)+
	DBF	D0,StDU
	MOVE.B	BMSOn,(A1)+
	MOVE.B	BMSTop,(A1)+
	MOVE.B	BMSBot,(A1)+
	MOVE.B	BMSPair,(A1)+
	MOVE.W	BMSLine,(A1)+
	MOVE.W	MSplitL,(A1)+
	MOVE.W	REGS+CurLine,(A1)+
	MOVE.B	REGS+ScrModo,(A1)+
	MOVE.B	REGS+DVDP2,(A1)+
	MOVE.B	REGS+VDPLinY,(A1)+
	MOVE.B	MS_DVDP2,(A1)+
	MOVE.W	REGS+DesLinY,(A1)+
	MOVE.L	CopperLineDos,(A1)+	; (copper: pointers, addresses, buffers)
	MOVE.L	CopperLineUno,(A1)+
	MOVE.L	CopperOptsDos,(A1)+
	MOVE.L	CopperOptsUno,(A1)+
	MOVE.L	#CopperLine0,(A1)+
	MOVE.L	#CopperLine1,(A1)+
	MOVE.L	#CopperOpts0,(A1)+
	MOVE.L	#CopperOpts1,(A1)+
	LEA	CopperLine0,A0
	MOVE.W	#(CoppLineSize*215)/2-1,D0
StDW:	MOVE.W	(A0)+,(A1)+
	DBF	D0,StDW
	LEA	CopperLine1,A0
	MOVE.W	#(CoppLineSize*215)/2-1,D0
StDW1:	MOVE.W	(A0)+,(A1)+
	DBF	D0,StDW1
	LEA	CopperOpts0,A0
	MOVE.W	#(1024*8)-1,D0
StDO:	MOVE.W	(A0)+,(A1)+
	DBF	D0,StDO
	LEA	CopperOpts1,A0
	MOVE.W	#(1024*8)-1,D0
StDO1:	MOVE.W	(A0)+,(A1)+
	DBF	D0,StDO1
	MOVE.B	TopR8,(A1)+		; (bands)
	MOVE.B	MidLinY,(A1)+
	MOVE.B	BandOn,(A1)+
	MOVE.B	BandSprOn,(A1)+
	MOVE.W	BandN,(A1)+
	MOVE.W	SegBest,(A1)+
	LEA	BandLine,A0
	MOVE.W	#BANDMAX-1,D0
StDB1:	MOVE.W	(A0)+,(A1)+
	DBF	D0,StDB1
	LEA	BandR8,A0
	MOVE.W	#BANDMAX-1,D0
StDB2:	MOVE.B	(A0)+,(A1)+
	DBF	D0,StDB2
	LEA	BandLinY,A0
	MOVE.W	#BANDMAX-1,D0
StDB3:	MOVE.B	(A0)+,(A1)+
	DBF	D0,StDB3
	ENDC
	ADDQ.L	#1,StDumpN
StDX:	MOVEM.L	StDSv,D0/A0-A1
	RTS
	ENDC

CD32SvD3:	DC.L	0		; (4.1.1) D3/D4 kept here during the CD32 read.
CD32SvD4:	DC.L	0
	IFND	NO_CD32KIT
CD32SvD5:	DC.L	0		; (Kit 2) and D5/D6 (the kit's reader).
CD32SvD6:	DC.L	0
	ENDC
KeyScrPtr:	DC.L	0		; Loaded script (Menu), 0: none.
KeyFrN:		DC.L	0		; MSX frames since power on.
KEYSCRMAX=256
KeyScr:		DS.B	KEYSCRMAX*8
		DC.L	-1		; (Guard.)
KEYNOM:		DS.B	256		; CLI key script file name.
DISKBNOM:	DS.B	256		; (4.0) CLI 'B=' disk image for drive B.
ROM2NOM:	DS.B	256		; (4.5) CLI 'R2=' second cartridge (test).
ROMS2NOM:	DS.B	256		; (4.5) CLI 'S2=' Slot 2 cartridge (test).
		EVEN

	INCLUDE	"AmiMSX_Dbuf_v4.asm"	; (4.0) double-buffered SCREEN 4
	CNOP	0,4
	INCLUDE	"AmiMSX_Rtg_v4.asm"	; (4.5) RTG display (SCREEN 1, 2, 4)
	IFND	NO_BIGMENU
	INCLUDE	"AmiMSX_BigMenu_v5.asm"	; (5.7) the big RTG menu (1080p)
	ENDC

; Display lines TSplit..191 (211 in 212-line mode) from the current tables (R#2, R#3/R#10, R#4,
; R#23), straight from VRAM into SCREENB (128 bytes a line, 4 interleaved
; planes of 32 bytes, as SCREEN), line TSplit first. No cache: meant for a
; HUD of a few lines. TABLA7E gives the 4 plane bytes of a pattern/colour
; pair, plane 0 in the high byte (as TRASF).
; (4.0) Space Manbow draws its whole playfield (lines 81-211) this way, which
; cost over half the frame: 16,800 byte writes to chip RAM. Each line is now
; built in fast RAM (HudLine), compared with a fast copy of SCREENB
; (HudShadow: only this routine writes SCREENB) and only the changed longs
; are written to chip RAM.
	CNOP	0,4
HUDSplit4:
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	REGS,A3
	MOVE.L	DbHudB,A1		; (4.0: the back HUD buffer when double)
	LEA	TABLA7E,A2
	MOVE.W	TSplit,D7		; Display line.
	MOVE.W	#192,D6			; Last display line + 1: 212 with LN
	BTST	#7,DVDP9(A3)		; (R#9 bit 7). Space Manbow's ground
	BEQ.S	HUDS4N192		; strip is lines 196-211, below a table
	MOVE.W	#212,D6			; split at line 81.
HUDS4N192:
HUDS4Lin:
	IFD	HUDSTAT
	ADDQ.L	#1,PerfRec+32
	ENDC
	MOVEQ	#0,D0
	MOVE.B	VDPLinY(A3),D0		; VRAM line = display line + R#23.
	ADD.W	D7,D0
	AND.W	#$FF,D0
	MOVE.W	D0,D1
	LSR.W	#3,D1			; Name row 0-31.
	AND.W	#7,D0			; Line in the character.
	JSR	NtSrc			; (4.0) The names (R#26: rotated).
	MOVE.L	A0,A4
	MOVE.W	D1,D2
	LSL.W	#5,D2
	ADD.W	D2,A4			; This row's names.
	LSR.W	#3,D1			; Block 0-3 (TBloque's masks).
	MOVEQ	#11,D4
	MOVEQ	#0,D3
	MOVE.B	DVDP4+1(A3),D3		; Pattern: PVDP4B + ((t & R#4) << 11).
	AND.W	D1,D3
	AND.W	#3,D3
	LSL.L	D4,D3
	ADD.L	PVDP4B(A3),D3
	LEA	DIRVRAM,A5
	ADD.L	D3,A5
	ADD.W	D0,A5
	MOVEQ	#0,D3
	MOVE.B	DVDP3+1(A3),D3		; Colour: PVDP3B + ((t & (R#3>>5)) << 11).
	LSR.B	#5,D3
	AND.W	D1,D3
	AND.W	#3,D3
	LSL.L	D4,D3
	ADD.L	PVDP3B(A3),D3
	LEA	DIRVRAM,A6
	ADD.L	D3,A6
	ADD.W	D0,A6
	IFND	NO_HUDKEY
; (4.8) A row's picture depends only on its 32 pattern/colour pairs
; (TABLA7E is fixed), so each buffer row keeps the pairs it was last built
; from (HudKey/HudKey1, 64 bytes a row; HudKV/HudKV1: the row's keys are
; valid). A row whose pairs all match is already in the buffer and its
; shadow: skipped. Otherwise the new pairs are stored and the line is
; built from them. Space Manbow: about half its 131 playfield rows a frame.
	MOVE.L	A1,D0
	SUB.L	DbHudB,D0
	LSR.L	#7,D0			; Buffer row.
	MOVE.L	D0,D3
	LSL.L	#6,D3
	LEA	HudKV,A0
	ADD.L	#HudKey,D3
	CMP.L	#HudShadow1,DbHudSh
	BNE.S	HUDKb0
	LEA	HudKV1,A0
	ADD.L	#HudKey1-HudKey,D3
HUDKb0:	ADD.W	D0,A0
	MOVEQ	#32,D5			; (keys not valid: store all 32)
	TST.B	(A0)
	ST	(A0)			; (valid once this row is done)
	MOVE.L	D3,A0			; This row's keys.
	BEQ.S	HUDKSt2
	MOVEQ	#32-1,D5
HUDKScan:
	MOVEQ	#0,D1
	MOVE.B	(A4)+,D1
	LSL.W	#3,D1			; Name * 8.
	MOVE.B	(A5,D1.W),D2		; Pattern byte...
	LSL.W	#8,D2
	MOVE.B	(A6,D1.W),D2		; ...and colour byte.
	CMP.W	(A0)+,D2
	DBNE	D5,HUDKScan
	BNE.S	HUDKDif
	LEA	128(A1),A1		; All the same: as built.
	BRA	HUDS4Nxt
HUDKDif:
	MOVE.W	D2,-2(A0)		; D5 characters left: store theirs.
	BRA.S	HUDKSt2
HUDKSt:
	MOVEQ	#0,D1
	MOVE.B	(A4)+,D1
	LSL.W	#3,D1
	MOVE.B	(A5,D1.W),D2
	LSL.W	#8,D2
	MOVE.B	(A6,D1.W),D2
	MOVE.W	D2,(A0)+
HUDKSt2:
	DBF	D5,HUDKSt
	LEA	-64(A0),A0		; The line from the keys,
	LEA	HudLine,A4		; built in fast RAM.
	MOVEQ	#0,D2
	MOVEQ	#32-1,D5
HUDS4Col:
	MOVE.W	(A0)+,D2
	MOVE.L	(A2,D2.L*4),D3
	MOVE.B	D3,96(A4)		; Plane 3.
	LSR.L	#8,D3
	MOVE.B	D3,64(A4)		; Plane 2.
	LSR.L	#8,D3
	MOVE.B	D3,32(A4)		; Plane 1.
	LSR.W	#8,D3
	MOVE.B	D3,(A4)+		; Plane 0.
	DBF	D5,HUDS4Col
	ELSE
	LEA	HudLine,A0		; (built in fast RAM)
	MOVEQ	#32-1,D5
HUDS4Col:
	MOVEQ	#0,D1
	MOVE.B	(A4)+,D1
	LSL.W	#3,D1			; Name * 8.
	MOVEQ	#0,D2
	MOVE.B	(A5,D1.W),D2		; Pattern byte...
	LSL.W	#8,D2
	MOVE.B	(A6,D1.W),D2		; ...and colour byte.
	MOVE.L	(A2,D2.L*4),D3
	MOVE.B	D3,96(A0)		; Plane 3.
	LSR.L	#8,D3
	MOVE.B	D3,64(A0)		; Plane 2.
	LSR.L	#8,D3
	MOVE.B	D3,32(A0)		; Plane 1.
	LSR.W	#8,D3
	MOVE.B	D3,(A0)+		; Plane 0.
	DBF	D5,HUDS4Col
	ENDC
	LEA	HudLine,A0		; Changed longs only to chip RAM.
	MOVE.L	A1,D1
	SUB.L	DbHudB,D1
	MOVE.L	DbHudSh,A4		; (and its shadow)
	ADD.L	D1,A4
	MOVEQ	#32-1,D5
	IFD	HUDSTAT
	MOVEQ	#0,D4
	ENDC
HUDS4Cmp:
	MOVE.L	(A0)+,D3
	CMP.L	(A4)+,D3
	BEQ.S	HUDS4Same
	MOVE.L	D3,-4(A4)
	MOVE.L	D3,(A1)
	IFD	HUDSTAT
	ADDQ.L	#1,D4
	ENDC
HUDS4Same:
	ADDQ.L	#4,A1
	DBF	D5,HUDS4Cmp
HUDS4Nxt:
	IFD	HUDSTAT
	ADD.L	D4,PerfRec+40
	TST.L	D4
	BNE.S	HUDS4Wr
	ADDQ.L	#1,PerfRec+36
HUDS4Wr:
	ENDC
	ADDQ.W	#1,D7
	CMP.W	D6,D7
	BCS	HUDS4Lin
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

		CNOP	0,4
SegSeen:	DC.B	0		; Register split this frame (RSPLITCHK),
SegR8:		DC.B	0		; and the longest segment's R#8,
SegAdj:		DC.B	0		; R#18,
SegLinY:	DC.B	0		; R#23,
SegStart:	DC.W	0		; current segment's first line,
SegBest:	DC.W	0		; longest segment's length.
SegSv:		DC.L	0
TSplit:		DC.W	0		; First line with the new tables, 0: none.
TA_DVDP2:	DC.B	0		; Tables above the split (playfield)...
TA_LinY:	DC.B	0
TA_DVDP3:	DC.W	0
TA_DVDP4:	DC.W	0
TA_PVDP2:	DC.L	0
TA_PVDP3:	DC.L	0
TA_PVDP3B:	DC.L	0
TA_PVDP4:	DC.L	0
TA_PVDP4B:	DC.L	0
TB_DVDP2:	DC.B	0		; ...and below it (PRINT4S).
TB_LinY:	DC.B	0
TB_DVDP3:	DC.W	0
TB_DVDP4:	DC.W	0
TB_PVDP2:	DC.L	0
TB_PVDP3:	DC.L	0
TB_PVDP3B:	DC.L	0
TB_PVDP4:	DC.L	0
TB_PVDP4B:	DC.L	0

; Sprite mode 2 by bands: BandBuf holds the sprite tables as they were at
; lines 0, 16, ... (BANDSHOT); each is drawn by the IMPSPR2 core for its 16
; lines only (the last one down to the bottom). The buffer for CLEARSPR2 is
; filled by all passes and its count is their total.
	CNOP	0,4
IMPSPR2B:
	MOVE.L	NUMSPR2,BandReal	; The real count word...
	MOVE.L	#BandCnt,NUMSPR2	; ...and one per pass.
	CLR.W	BandTotal
	CLR.W	BandK
	SF	BandLater
	ST	BandPass
; (5.8) The list's record size for the whole frame (CLEARSPR2 reads 16
; or 8 colour lines a record from the byte before the count word). The
; passes set it in their first band only, and a first band with no
; sprites (its table ends at once: SPR2RET) left the flag of the frame
; this list was drawn for before. ZeroNoHoukouR (turbo R): 8x8 sprites
; on its title and STAGE card, 16x16 in play; the first band in play had
; none, the later ones drew 16-line records under the 8-line flag, and
; the next CLEARSPR2 took colour bytes for its pointers (a jump to 6).
	SF	-4(A5)			; 16 lines: SI (16x16) or MAG (cut into
	MOVE.B	REGS+DVDP1,D0		; 16x16 sprites by SprMagBuild)...
	AND.B	#3,D0
	BNE.S	IMPS2BBuc
	ST	-4(A5)			; ...8 with 8x8 sprites.
IMPS2BBuc:
	MOVE.W	BandK,D0
	CMP.W	BandN,D0
	BCC	IMPS2BFin
	LEA	BandLine,A1		; From its first line...
	MOVE.W	(A1,D0.W*2),BandLo
	ADDQ.W	#1,D0
	MOVE.W	#256,D1			; ...to the next band's (the last
	CMP.W	BandN,D0		; one to the bottom).
	BCC.S	IMPS2BHi
	MOVE.W	(A1,D0.W*2),D1
IMPS2BHi:
	MOVE.W	D1,BandHi
	SUBQ.W	#1,D0
	MULU	#640,D0
	LEA	BandBuf+512,A4
	ADD.L	D0,A4
	LEA	-512(A4),A0
	MOVE.W	BandK,D0
	LEA	BandR8,A1		; Sprites off on this band's lines:
	BTST	#1,(A1,D0.W)		; nothing to draw.
	BNE.S	IMPS2BSkip
	LEA	BandLinY,A1
	MOVE.B	(A1,D0.W),BandLinYCur
	LEA	BandPat,A1		; (5.2) and its R#6.
	MOVE.L	(A1,D0.W*4),BandPatCur
	LEA	SPR2TABLA(PC),A1
	JSR	IMPSPR2c		; (A5 moves on through all passes.)
	MOVE.W	BandCnt,D0
	ADDQ.W	#1,D0
	ADD.W	D0,BandTotal
	ST	BandLater
IMPS2BSkip:
	ADDQ.W	#1,BandK
	BRA	IMPS2BBuc
IMPS2BFin:
	MOVE.L	BandReal,A0
	MOVE.W	BandTotal,D0
	SUBQ.W	#1,D0
	MOVE.W	D0,(A0)
	MOVE.L	A0,NUMSPR2
	SF	BandPass
	SF	BandLater
	RTS

BANDMAX=24				; 12 steps of 16 lines + splits.
TopR8:		DC.B	0		; Playfield R#8 (sprites on/off, SPD),
MidAdj:		DC.B	0		; R#18,
MidLinY:	DC.B	0		; R#23 (MIDSAMPLE).
MidR25:		DC.B	0		; (5.8.2) R#25 with them (YJK: R#18 + 4),
SegR25:		DC.B	0		; the longest segment's (SEGEND).
		DS.B	3
		EVEN
BandOn:		DC.B	0		; Bands this frame (MiraInter0S).
BandSprOn:	DC.B	0		; (4.0) A band with sprites on (BANDSHOT).
BandPass:	DC.B	0		; Drawing by bands (IMPSPR2B).
BandLater:	DC.B	0		; Not the first band.
		EVEN
BandN:		DC.W	0		; Snapshots taken.
BandK:		DC.W	0
BandCnt:	DC.W	0
BandTotal:	DC.W	0
BandReal:	DC.L	0
BandLinY:	DS.B	BANDMAX		; R#23 at each band snapshot.
		EVEN
BandLine:	DS.W	BANDMAX		; First line of each band.
BandSplitP:	DC.B	0		; Band asked for at the next line.
		EVEN
EIForce:	DC.B	0		; (4.1.2) EI with an interrupt pending:
		EVEN			; the line-end check is forced after the
EISave:		DC.W	0		; next instruction (MiraInterEI); the
					; line's remaining cycles meanwhile.
BandLinYCur:	DC.B	0
BandR8:		DS.B	BANDMAX		; R#8 at each band snapshot.
		EVEN
BandPat:	DS.L	BANDMAX		; (5.2) R#6 (PVDP6) at each snapshot.
BandPatCur:	DC.L	0
BCSySP:		DC.L	0		; (5.2) BANDSHOT's A7 (the Restas table)
BCSyStk:	DS.B	1024		; while BandColSync runs on this stack.
BCSyStkE:

	IFD	PERF
; Time stamp in PAL colour clocks: (VBlank interrupts (PerfTick) * 313 +
; VPOSR line) * 227 + horizontal position. Keeps every register.
PerfStamp:
	MOVEM.L	D0-D1,-(SP)
PerfStBuc:
	MOVE.L	PerfTick,D1
	MOVE.L	$DFF004,D0		; V8 (bit 16), V7-V0 (bits 15-8).
	CMP.L	PerfTick,D1
	BNE.S	PerfStBuc
	MOVE.L	D0,-(SP)
	LSR.L	#8,D0
	AND.L	#$1FF,D0
	CMP.W	PerfVMax,D0
	BLS.S	PerfStPos
	MOVE.W	D0,PerfVMax		; Longest frame seen.
PerfStPos:
	MULU.L	#313,D1
	ADD.L	D1,D0
	MULU.L	#227,D0			; Colour clocks per line.
	MOVE.L	(SP)+,D1
	AND.L	#$FF,D1
	ADD.L	D1,D0
	MOVE.L	D0,PerfNow
	MOVEM.L	(SP)+,D0-D1
	RTS

; Accumulate one frame: core = A - last D, wait = B - A, other = C - B,
; render = D - C. Every PERFWIN frames a record goes to PerfRing.
	IFND	PERFWIN			; (-DPERFWIN=50: one-second records)
PERFWIN=250
	ENDC
	IFND	PERFRECS		; Records in the ring.
PERFRECS=128
	ENDC
PerfFrame:
	MOVEM.L	D0-D1/A0-A1,-(SP)
	LEA	PerfRec,A0
	TST.L	PerfLast
	BEQ.S	PerfFrNoCore		; First frame: no core time yet.
	MOVE.L	PerfA,D0
	SUB.L	PerfLast,D0
	ADD.L	D0,8(A0)		; core
	TST.L	4(A0)
	BNE.S	PerfFrNoCore
	MOVE.L	PerfLast,PerfWin0	; Window starts at the last D.
	MOVE.L	PerfTick,PerfTick0
PerfFrNoCore:
	MOVE.L	PerfB,D0
	SUB.L	PerfA,D0
	ADD.L	D0,12(A0)		; wait
	MOVE.L	PerfC,D0
	SUB.L	PerfB,D0
	ADD.L	D0,16(A0)		; other
	MOVE.L	PerfD,D0
	SUB.L	PerfC,D0
	ADD.L	D0,20(A0)		; render
	MOVE.L	PerfD,PerfLast
	TST.L	PerfWin0
	BEQ.S	PerfFrFin
	ADDQ.L	#1,4(A0)		; frames
	CMP.L	#PERFWIN,4(A0)
	BCS.S	PerfFrFin
	MOVE.L	PerfD,D0		; Window done: elapsed, ticks.
	SUB.L	PerfWin0,D0
	MOVE.L	D0,(A0)
	MOVE.L	PerfTick,D0
	SUB.L	PerfTick0,D0
	MOVE.L	D0,28(A0)
	MOVE.L	PerfPtr,A1
	MOVEQ	#16-1,D0
PerfFrCop:
	MOVE.L	(A0),(A1)+
	CLR.L	(A0)+
	DBF	D0,PerfFrCop
	CMP.L	#PerfRingEnd,A1
	BCS.S	PerfFrRing
	LEA	PerfRing,A1
PerfFrRing:
	MOVE.L	A1,PerfPtr
	ADDQ.L	#1,PerfCount
	CLR.L	PerfWin0
PerfFrFin:
	MOVEM.L	(SP)+,D0-D1/A0-A1
	RTS

		CNOP	0,4
PerfNow:	DC.L	0
PerfA:		DC.L	0
PerfB:		DC.L	0
PerfC:		DC.L	0
PerfD:		DC.L	0
PerfLast:	DC.L	0
PerfWin0:	DC.L	0
PerfTick0:	DC.L	0
PerfRec:	DS.L	16			; elapsed, frames, core, wait, other,
						; render, renders, VBlank ints,
						; PERFSUB 0-7 (colour clocks)
PerfSubT:	DC.L	0
PerfSv:		DS.L	4		; PERFSTAMPI / PERFSUB register saves.
PerfHdr:	DC.L	"APRF"
PerfCount:	DC.L	0			; Records written.
PerfPtr:	DC.L	PerfRing
PerfTick:	DC.L	0			; VBlank interrupts (Inter).
PerfVMax:	DC.W	0			; Highest VPOSR line seen.
PerfIntMin:	DC.W	0			; ScrModo, R#0 of the last render.
PerfIntMax:	DC.W	0			; Latest VBlank int line.
PerfCPU:	DC.W	0			; AttnFlags, Modo060.
PerfRing:	DS.L	16*PERFRECS
PerfRingEnd:
PerfPCBase:	DC.L	Emula1Frame	; Profile: anchor for the listing,
PerfPCCnt:	DC.L	0		; samples taken,
PerfPCPtr:	DC.L	PerfPCBuf	; next slot,
PerfPCEnd0:
	ENDC

	CNOP	0,4
TRANSSPR16S:
	JSR	TRANSSPR16
; Split (see IMPSPR): pattern slots used only by sprites above the split
; are converted from the top snapshot's pattern table into GFXSPR, and back
; from R#6's table once that is over. Uridium: HUD patterns 128-236 from
; R#6=$03 above line 63, ship and bullets from R#6=$07 below. Slots used
; on both sides go to a free slot for the top sprites (remap). Also sets
; SplitOK for IMPSPR.
SprSlotsT:
	LEA	REGS(PC),A3
	SF	SplitOK
	TST.W	SprSplit
	BEQ.S	SpSlNoSplit
	TST.B	SnapTOK
	BEQ.S	SpSlNoSplit
	TST.B	SnapOK
	BEQ.S	SpSlNoSplit
	ST	SplitOK
SpSlNoSplit:
	TST.B	SprTInit		; GFXSPRT: 8x8 buffer + 96, if all of
	BNE.S	SpSlTOK			; it shares GFXSPR's 64 KB bank (the
	ST	SprTInit		; copper only sets sprite pointers' low
	MOVE.L	GFXSPR8,D0		; words).
	ADD.L	#24*4,D0
	MOVE.L	D0,D1
	SUB.L	#18*4,D1
	MOVE.L	D0,D2
	ADD.L	#$1200+(64*18*4),D2
	MOVE.L	GFXSPR,D3
	SWAP	D1
	SWAP	D2
	SWAP	D3
	CMP.W	D3,D1
	BNE.S	SpSlTOK
	CMP.W	D3,D2
	BNE.S	SpSlTOK
	MOVE.L	D0,GFXSPRT
	MOVE.L	GFXSPR8,A1		; Empty sprite before the slots (the
	MOVEQ	#(24)-1,D1		; transparent-colour sprites use it).
SpSlTClr:
	CLR.L	(A1)+
	DBF	D1,SpSlTClr
SpSlTOK:
	LEA	SlotMark,A0		; 0 none, 1 top only, 2 below (wins)
	MOVEQ	#(64/4)-1,D0
SpSlClr:CLR.L	(A0)+
	DBF	D0,SpSlClr
	TST.B	SplitOK
	BEQ	SpSlConv
	LEA	SlotMark,A0
	MOVE.W	SprSplit,D2
	ADD.W	#14,D2			; Top pass: Y+15 < split+14.
	LEA	SprSnapT+512,A1
	MOVEQ	#32-1,D0
SpSlTop:MOVEQ	#0,D1
	MOVE.B	(A1),D1
	CMP.B	#208,D1
	BEQ.S	SpSlTopF
	ADD.B	#15,D1
	CMP.W	D2,D1
	BCC.S	SpSlTopN
	MOVEQ	#0,D3
	MOVE.B	2(A1),D3
	LSR.B	#2,D3
	TST.B	(A0,D3.W)
	BNE.S	SpSlTopN
	MOVE.B	#1,(A0,D3.W)
SpSlTopN:
	ADDQ.W	#4,A1
	DBF	D0,SpSlTop
SpSlTopF:
	MOVE.W	SprSplit,D2		; Main pass: Y+15 >= split.
	LEA	SprSnap+512,A1
	MOVEQ	#32-1,D0
SpSlBot:MOVEQ	#0,D1
	MOVE.B	(A1),D1
	CMP.B	#208,D1
	BEQ	SpSlBotF		; (End of the list: on to the top fix-ups.)
	ADD.B	#15,D1
	CMP.W	D2,D1
	BCS.S	SpSlBotN
	MOVEQ	#0,D3
	MOVE.B	2(A1),D3
	LSR.B	#2,D3
	MOVE.B	#2,(A0,D3.W)
SpSlBotN:
	ADDQ.W	#4,A1
	DBF	D0,SpSlBot
SpSlBotF:
	TST.L	GFXSPRT
	BNE	SpSlOwn
; Top sprites on a slot the bottom ones use (mark 2): a free slot (mark 0,
; from 63 down) gets their pattern (mark 3, SlotSrc = their slot), and the
; pattern number in SprSnapT is changed to it. One per conflicting slot.
	LEA	SlotRemap,A2
	MOVEQ	#(64/4)-1,D0
SpSlRClr:
	CLR.L	(A2)+
	DBF	D0,SpSlRClr
	LEA	SlotRemap,A2
	MOVE.W	SprSplit,D2
	ADD.W	#14,D2
	LEA	SprSnapT+512,A1
	MOVEQ	#32-1,D0
SpSlRem:MOVEQ	#0,D1
	MOVE.B	(A1),D1
	CMP.B	#208,D1
	BEQ.S	SpSlConv
	ADD.B	#15,D1
	CMP.W	D2,D1			; Top sprites only.
	BCC.S	SpSlRemN
	MOVEQ	#0,D3
	MOVE.B	2(A1),D3
	LSR.B	#2,D3
	CMP.B	#2,(A0,D3.W)		; Slot taken by the bottom table?
	BNE.S	SpSlRemN
	MOVEQ	#0,D4
	MOVE.B	(A2,D3.W),D4		; Already remapped this frame?
	BNE.S	SpSlRemP
	MOVEQ	#64-1,D4		; Free slot.
SpSlFree:
	TST.B	(A0,D4.W)
	BEQ.S	SpSlGot
	DBF	D4,SpSlFree
	BRA.S	SpSlRemN		; None free: as before.
SpSlGot:
	MOVE.B	#3,(A0,D4.W)
	MOVE.L	A0,-(SP)
	LEA	SlotSrc,A0
	MOVE.B	D3,(A0,D4.W)
	MOVE.L	(SP)+,A0
	ADDQ.W	#1,D4
	MOVE.B	D4,(A2,D3.W)
SpSlRemP:
	SUBQ.W	#1,D4
	LSL.B	#2,D4
	AND.B	#$03,2(A1)		; New pattern number (16x16: slot * 4).
	OR.B	D4,2(A1)
SpSlRemN:
	ADDQ.W	#4,A1
	DBF	D0,SpSlRem
SpSlConv:
	LEA	SlotMark,A0
	LEA	SlotFromT,A2
	MOVE.L	GFXSPR,A1
	MOVEQ	#0,D3			; Slot.
SpSlBuc:
	MOVE.W	D3,D2			; Source slot: this one...
	CMP.B	#1,(A0,D3.W)
	BEQ.S	SpSlTopT
	CMP.B	#3,(A0,D3.W)
	BNE.S	SpSlNoT
	MOVE.L	A0,-(SP)		; ...or a remapped top pattern.
	LEA	SlotSrc,A0
	MOVE.B	(A0,D3.W),D2
	MOVE.L	(SP)+,A0
SpSlTopT:
	MOVE.L	SnapT6,D1		; Top only: from the top table.
	ST	(A2,D3.W)
	BRA.S	SpSlDo
SpSlNoT:
	TST.B	(A2,D3.W)
	BEQ	SpSlSig
	SF	(A2,D3.W)		; Was from the top table: back.
	MOVE.L	PVDP6(A3),D1
SpSlDo:	MOVEM.L	D3/A0-A2,-(SP)
	MOVE.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	D1,A0
	MOVE.W	D2,D1
	LSL.W	#5,D1
	ADD.W	D1,A0			; 32 bytes per 16x16 pattern.
	MULU	#(18*4),D3
	ADD.L	D3,A1			; 72 bytes per GFXSPR slot.
	MOVE.L	A1,A4
	NOT.B	-3(A1)
	BEQ.S	SpSlNoS
	ADD.W	#$1200,A4
SpSlNoS:
	MOVEM.L	(A0)+,D4-D7
	PONSPR	D4,00
	PONSPR	D5,16
	PONSPR	D6,32
	PONSPR	D7,48
	MOVEM.L	(A0)+,D4-D7
	PONSPR	D4,01
	PONSPR	D5,17
	PONSPR	D6,33
	PONSPR	D7,49
	MOVEM.L	(SP)+,D3/A0-A2
SpSlSig:
	ADDQ.W	#1,D3
	CMP.W	#64,D3
	BCS	SpSlBuc
	RTS

; Split with GFXSPRT: each slot a top sprite uses is converted there from the
; top table (SnapT6), once per frame; GFXSPR keeps R#6's patterns. Then the
; slot loop only puts back slots an earlier fallback frame borrowed.
SpSlOwn:
	LEA	SlotTDone,A2
	MOVEQ	#(64/4)-1,D0
SpSlOClr:
	CLR.L	(A2)+
	DBF	D0,SpSlOClr
	LEA	SlotTDone,A2
	MOVE.W	SprSplit,D2
	ADD.W	#14,D2
	LEA	SprSnapT+512,A1
	MOVEQ	#32-1,D0
SpSlOBuc:
	MOVEQ	#0,D1
	MOVE.B	(A1),D1
	CMP.B	#208,D1
	BEQ	SpSlOFin
	ADD.B	#15,D1
	CMP.W	D2,D1			; Top sprites only.
	BCC	SpSlONxt
	MOVEQ	#0,D3
	MOVE.B	2(A1),D3
	LSR.B	#2,D3
	TST.B	(A2,D3.W)
	BNE	SpSlONxt
	ST	(A2,D3.W)
	MOVEM.L	D0/D2/A1-A2,-(SP)
	MOVE.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	SnapT6,A0
	MOVE.W	D3,D1
	LSL.W	#5,D1
	ADD.W	D1,A0			; 32 bytes per 16x16 pattern.
	MOVE.L	GFXSPRT,A1
	MULU	#(18*4),D3
	ADD.L	D3,A1			; 72 bytes per slot.
	MOVE.L	A1,A4
	NOT.B	-3(A1)
	BEQ.S	SpSlONoS
	ADD.W	#$1200,A4
SpSlONoS:
	MOVEM.L	(A0)+,D4-D7
	PONSPR	D4,00
	PONSPR	D5,16
	PONSPR	D6,32
	PONSPR	D7,48
	MOVEM.L	(A0)+,D4-D7
	PONSPR	D4,01
	PONSPR	D5,17
	PONSPR	D6,33
	PONSPR	D7,49
	MOVEM.L	(SP)+,D0/D2/A1-A2
SpSlONxt:
	ADDQ.W	#4,A1
	DBF	D0,SpSlOBuc
SpSlOFin:
	LEA	SlotMark,A0		; Nothing for GFXSPR but restores.
	MOVEQ	#(64/4)-1,D0
SpSlOClr2:
	CLR.L	(A0)+
	DBF	D0,SpSlOClr2
	BRA	SpSlConv

; ---------------------------------------=> Magnified sprites (4.1.2).
; R#1 MAG (bit 0) in sprite mode 1 (SCREEN 1-3): every sprite is shown twice
; as wide and twice as tall (16x16 on screen from an 8x8 pattern, 32x32 from
; a 16x16 one). Bit Logic's intro draws its hero as two magnified 16x16
; sprites 32 lines apart; drawn unmagnified (SPR16 only looked at SI) they
; were two 16-line pieces with a gap between them.
; An Amiga hardware sprite is 16 dots wide, so a magnified 16x16 pattern
; takes two of them side by side (left and right halves, 32 rows each), a
; magnified 8x8 pattern one of 16 rows. Their data (each row twice, its bits
; doubled with SCDbl) lives in a chip bank of its own, MagBank (allocated at
; start, within one 64 KB: the copper only sets the pointers' low words),
; laid out as NOSPRIT: the arming sprite at 0, an empty sprite at 24 (colour
; 0: transparent), the slots from MAGLEAD, with an alternate copy of every
; slot as TRANSSPR16's (SPRCOPIA), the copy written last noted per slot in
; MagCopy (fast RAM: nothing in the words the sprite DMA reads): 16x16
; slots of MAGSLOT bytes (left half, right half), 8x8 patterns of 68. While
; MagOn, SpMPtrs points the frame's sprite pointers (DIRSPRITx in
; MASTERCOPPER) at it, and back at NOSPRIT's bank after.
; SPRMAG replaces SPR16/SPR8's loop: for each MSX sprite one or two free
; Amiga sprites over its lines (TABLASPRM, its own table, sprites H+2 lines
; apart as SPR16's), a copper line entry per Amiga sprite (TABLASPR2's four
; per line, the line before as a fallback, as SPR16) and the entry's four
; MOVEs (POS, CTL, PTL and the colour register, SpMRegs; odd Amiga sprites
; take plane B with the pointer 2 bytes before the data, as SPR16). No split
; pass: the table at A0 is drawn as one. Sprites partly above the top line
; (Y 224-239) are not shown, as SPR16's Y=240.
; Entry from IMPSPR: A0 = attribute table (VRAM or the line-96 snapshot),
; A2 = this frame's copper line list, A5 = its restore list.
MAGLEAD=160				; 8 arming, 136 empty (32 rows), 16 spare.
MAGSLOT=264				; 16x16: 2 * (32 rows * 4 + end).
MAGSIZE=MAGLEAD+$8800			; 64*MAGSLOT*2 = $8400, 256*68*2 = $8800.
MAGTAB=32+192+16
	CNOP	0,4
SPRMAG:
	LEA	TABLASPRM-4,A1		; The table and its padding long.
	MOVE.W	#(MAGTAB*8/4),D0
SpMClr:	CLR.L	(A1)+
	DBF	D0,SpMClr
	LEA	REGS(PC),A3
	MOVEQ	#16,D6			; Height on screen and Amiga sprites
	MOVEQ	#1,D7			; per MSX sprite: 8x8 patterns...
	BTST	#1,DVDP1(A3)
	BEQ.S	SpMSz
	MOVEQ	#32,D6			; ...or 16x16.
	MOVEQ	#2,D7
SpMSz:	MOVE.W	D6,SpMH
	MOVE.W	D7,SpMN
	MOVE.W	#32-1,SpMCnt
SpMBuc:
	MOVEQ	#0,D0
	MOVE.B	(A0)+,D0		; MSX Y.
	CMP.B	#208,D0
	BEQ	SpMEnd
	ADD.B	#15,D0			; Y+15 (Y=255: 14), as SPR16.
	CMP.W	#192+15,D0
	BGE	SpMHid			; Below the screen (or above its top).
	MOVE.W	D0,D5			; The copper entry's line (TABLASPR2).
	ADD.W	#INIPANT-14,D0		; Amiga VSTART = Y+1+INIPANT.
	MOVE.W	D0,D1
	ADD.W	SpMH,D1			; VSTOP, at most 255 (as SPR16).
	CMP.W	#255,D1
	BLS.S	SpMVOk
	MOVE.W	#255,D1
SpMVOk:	LSL.W	#8,D0
	LSL.W	#8,D1
	MOVEQ	#0,D2
	MOVE.B	(A0)+,D2		; MSX X: HSTART = $A0+X (SPR16 puts
	TST.B	1(A0)			; $50+X/2 in POS), -32 with EC.
	BPL.S	SpMNoEc
	SUB.W	#32,D2
SpMNoEc:
	ADD.W	#$A0,D2
	MOVE.W	D2,D3
	LSR.W	#1,D2
	MOVE.B	D2,D0			; POS: VSTART, HSTART bits 8-1.
	AND.W	#1,D3
	OR.W	D3,D1			; CTL: VSTOP, HSTART bit 0.
	MOVE.W	D0,SpMPos
	MOVE.W	D1,SpMCtl
	MOVEQ	#0,D3
	MOVE.B	(A0)+,D3		; Pattern number.
	MOVEQ	#0,D2
	MOVE.B	(A0)+,D2
	AND.W	#$0F,D2			; Colour.
	LEA	MSX2Pal,A1
	MOVE.W	(A1,D2.W*2),SpMCol
	MOVE.L	MagBank,A1
	ADD.W	#24,A1			; Transparent: the empty sprite.
	TST.W	D2
	BEQ.S	SpMPtrOk
	MOVE.L	MagBank,A1
	ADD.W	#MAGLEAD,A1
	LEA	MagCopy,A4		; The copy TRANSSPR16M/8M wrote last:
	CMP.W	#2,SpMN
	BEQ.S	SpMP16
	TST.B	(A4,D3.W)		; 8x8: 16 rows and the end per pattern,
	SNE	D4			; its alternate copy $4400 on.
	MULU	#68,D3
	MOVE.W	#$4400,D2
	BRA.S	SpMPAlt
SpMP16:	AND.W	#$FC,D3			; 16x16: MAGSLOT per slot (pattern/4),
	TST.B	(A4,D3.W)		; the copies $4200 apart.
	SNE	D4
	MULU	#MAGSLOT/4,D3
	MOVE.W	#$4200,D2
SpMPAlt:
	ADD.L	D3,A1
	TST.B	D4
	BEQ.S	SpMPtrOk
	ADD.W	D2,A1
SpMPtrOk:
	MOVE.L	A1,SpMPtr
; Free Amiga sprites over lines Y+14..Y+15+H: the first SpMN of them.
	MOVE.W	SpMH,D4
	SUBQ.W	#2,D4			; Offset of the last long checked.
	LEA	TABLASPRM,A6
	LEA	-1(A6,D5.W),A4		; Sprite 0's bytes from line Y+14.
	MOVEQ	#0,D6			; Amiga sprite,
	MOVEQ	#0,D7			; found.
SpMFree:
	TST.L	(A4)
	BNE.S	SpMBusy
	TST.L	(A4,D4.W)
	BNE.S	SpMBusy
	LEA	SpMSlot,A1
	MOVE.B	D6,(A1,D7.W)
	ADDQ.W	#1,D7
	CMP.W	SpMN,D7
	BEQ.S	SpMGot
SpMBusy:
	ADD.W	#MAGTAB,A4
	ADDQ.W	#1,D6
	CMP.W	#8,D6
	BCS.S	SpMFree
	BRA	SpMNext			; Not enough: the sprite is not drawn.
SpMGot:
	LEA	TABLASPR2,A1		; Copper entries left on its line and
	ADD.W	D5,A1			; the one before: enough for it?
	MOVEQ	#0,D0
	MOVE.B	(A1),D0
	ADD.B	-1(A1),D0
	CMP.W	SpMN,D0
	BCS	SpMNext
	MOVEQ	#0,D7			; Half (16x16) or the one Amiga sprite.
SpMHalf:
	LEA	SpMSlot,A1
	MOVEQ	#0,D6
	MOVE.B	(A1,D7.W),D6		; Its Amiga sprite.
	MOVE.W	D6,D0
	MULU	#MAGTAB,D0
	LEA	TABLASPRM,A4
	ADD.L	D0,A4
	LEA	-1(A4,D5.W),A4		; Its lines Y+14..Y+15+H: taken.
	MOVE.W	SpMH,D0
	ADDQ.W	#1,D0
SpMMark:
	ST	(A4)+
	DBF	D0,SpMMark
	LEA	TABLASPR2,A3		; The copper entry: this line's, or
	ADD.W	D5,A3			; the line before's.
	MOVE.W	D5,D4
	TST.B	(A3)
	BNE.S	SpMEnt
	SUBQ.W	#1,A3
	SUBQ.W	#1,D4
SpMEnt:	SUBQ.B	#1,(A3)
	MULU	#SPRADD,D4
	LEA	(A2,D4.L),A4
	MOVEQ	#0,D0
	MOVE.B	(A3),D0
	LSL.W	#4,D0
	ADD.W	D0,A4			; 16 bytes per start in the entry.
	MOVE.L	A4,(A5)+		; For the restore pass (SPRTABBUC3).
	LEA	SpMRegs,A1
	LSL.W	#3,D6
	ADD.W	D6,A1			; The Amiga sprite's four registers.
	MOVE.W	(A1)+,(A4)+		; SPRxPOS: the right half 16 dots on.
	MOVE.W	SpMPos,D0
	TST.W	D7
	BEQ.S	SpMPosL
	ADDQ.W	#8,D0
SpMPosL:
	MOVE.W	D0,(A4)+
	MOVE.W	(A1)+,(A4)+		; SPRxCTL
	MOVE.W	SpMCtl,(A4)+
	MOVE.W	(A1)+,(A4)+		; SPRxPTL: the half's data; odd sprites
	MOVE.L	SpMPtr,D0		; 2 bytes before it (plane B, as SPR16).
	MOVE.W	D7,D1
	MULU	#MAGSLOT/2,D1
	ADD.L	D1,D0
	BTST	#3,D6
	BEQ.S	SpMEven
	SUBQ.L	#2,D0
SpMEven:
	MOVE.W	D0,(A4)+
	MOVE.W	(A1)+,(A4)+		; COLORxx
	MOVE.W	SpMCol,(A4)+
	ADDQ.W	#1,D7
	CMP.W	SpMN,D7
	BCS	SpMHalf
SpMNext:
	SUBQ.W	#1,SpMCnt
	BPL	SpMBuc
	BRA.S	SpMEnd
SpMHid:	ADDQ.W	#3,A0
	BRA.S	SpMNext
SpMEnd:
	JMP	FinSpr16b

SpMRegs:				; Per Amiga sprite: POS, CTL, PTL, colour
	DC.W	$0140,$0142,$0122,$01A2	; (COLOR17/18, 21/22, 25/26, 29/30:
	DC.W	$0148,$014A,$0126,$01A4	; plane A for even sprites, B for odd).
	DC.W	$0150,$0152,$012A,$01AA
	DC.W	$0158,$015A,$012E,$01AC
	DC.W	$0160,$0162,$0132,$01B2
	DC.W	$0168,$016A,$0136,$01B4
	DC.W	$0170,$0172,$013A,$01BA
	DC.W	$0178,$017A,$013E,$01BC

; The frame's sprite pointers (MASTERCOPPER, DIRSPRITx: high and low words):
; the magnified bank while MagOn (every frame: a mode change may have put
; NOSPRIT's back, CREASPRITES), NOSPRIT's bank again once it is off. Called
; after the sprite pass (FinSpr16b, FINSPR8). Uses D0-D1/A1.
SpMPtrs:
	MOVE.L	MagBank,D0
	TST.B	MagOn
	BNE.S	SpMPtrW
	TST.B	MagLast
	BEQ.S	SpMPtrR
	MOVE.L	DIRSPRITES+4,D0
SpMPtrW:
	LEA	DIRSPRIT0,A1
	MOVEQ	#8-1,D1
SpMPtrL:
	MOVE.W	D0,6(A1)
	SWAP	D0
	MOVE.W	D0,2(A1)
	SWAP	D0
	ADDQ.W	#8,A1
	DBF	D1,SpMPtrL
SpMPtrR:
	MOVE.B	MagOn,MagLast
	RTS

; Magnified 16x16 patterns into MagBank (TRANSSPR): per slot the left half
; (32 rows: each pattern row twice, its 8 bits doubled) and its end long,
; then the right half. Changed patterns only (TAB98), all with ACTSPR.
TRANSSPR16M:
	MOVE.L	MagBank,A1
	ADD.W	#MAGLEAD,A1
	MOVE.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	PVDP6(A3),A0
	MOVEM.L	A5-A6,-(SP)
	LEA	SCDbl,A5
	LEA	MagCopy,A6		; The slots' copy bytes (4 apart).
	LEA	TAB98,A2
	MOVE.L	PVDP6(A3),D2
	LSR.L	#3,D2
	ADD.W	D2,A2
	MOVE.W	#64-1,D0
	TST.B	ACTSPR(A3)
	BNE.S	SpM16All
SpM16Chk:
	TST.L	(A2)+
	BNE.S	SpM16Conv
	ADD.W	#32,A0
	ADD.W	#MAGSLOT,A1
	ADDQ.W	#4,A6
	DBF	D0,SpM16Chk
	BRA.S	SpM16Fin
SpM16Conv:
	BSR.S	SpM16Slot
	DBF	D0,SpM16Chk
	BRA.S	SpM16Fin
SpM16All:
	BSR.S	SpM16Slot
	DBF	D0,SpM16All
	SF	ACTSPR(A3)
SpM16Fin:
	MOVEM.L	(SP)+,A5-A6
	RTS
; One slot: A0 = its 32 pattern bytes (left column, then the right one),
; A1 = the slot, A5 = SCDbl, A6 = its MagCopy byte; A0, A1 and A6 move on.
; Uses D1-D2/A4.
SpM16Slot:
	MOVE.L	A1,A4
	NOT.B	(A6)			; The other copy (SPRCOPIA).
	BEQ.S	SpM16C0
	ADD.W	#$4200,A4
SpM16C0:
	ADDQ.W	#4,A6
	MOVEQ	#16-1,D1
SpM16Row:
	MOVEQ	#0,D2
	MOVE.B	(A0),D2			; Left column: rows 2r and 2r+1.
	MOVE.W	(A5,D2.W*2),D2
	MOVE.W	D2,(A4)
	MOVE.W	D2,4(A4)
	MOVEQ	#0,D2
	MOVE.B	16(A0),D2		; Right column, in the right half.
	MOVE.W	(A5,D2.W*2),D2
	MOVE.W	D2,MAGSLOT/2(A4)
	MOVE.W	D2,MAGSLOT/2+4(A4)
	ADDQ.W	#1,A0
	ADDQ.W	#8,A4
	DBF	D1,SpM16Row
	ADD.W	#16,A0
	ADD.W	#MAGSLOT,A1
	RTS

; Magnified 8x8 patterns: 16 rows and the end long per pattern (68 bytes),
; four patterns per TAB98 long.
TRANSSPR8M:
	MOVE.L	MagBank,A1
	ADD.W	#MAGLEAD,A1
	MOVE.L	SprVB,A0		; (4.3) VRAM, or SPRSH in SCREEN 7/8.
	ADD.L	PVDP6(A3),A0
	MOVEM.L	A5-A6,-(SP)
	LEA	SCDbl,A5
	LEA	MagCopy,A6		; The patterns' copy bytes.
	LEA	TAB98,A2
	MOVE.L	PVDP6(A3),D2
	LSR.L	#3,D2
	ADD.W	D2,A2
	MOVE.W	#64-1,D0
	TST.B	ACTSPR(A3)
	BNE.S	SpM8All
SpM8Chk:
	TST.L	(A2)+
	BNE.S	SpM8Conv
	ADD.W	#32,A0
	ADD.W	#68*4,A1
	ADDQ.W	#4,A6
	DBF	D0,SpM8Chk
	BRA.S	SpM8Fin
SpM8Conv:
	BSR.S	SpM8Four
	DBF	D0,SpM8Chk
	BRA.S	SpM8Fin
SpM8All:
	BSR.S	SpM8Four
	DBF	D0,SpM8All
	SF	ACTSPR(A3)
SpM8Fin:
	MOVEM.L	(SP)+,A5-A6
	RTS
SpM8Four:
	MOVEQ	#4-1,D3
SpM8Pat:
	MOVE.L	A1,A4
	NOT.B	(A6)+
	BEQ.S	SpM8C0
	ADD.W	#$4400,A4
SpM8C0:	MOVEQ	#8-1,D1
SpM8Row:
	MOVEQ	#0,D2
	MOVE.B	(A0)+,D2
	MOVE.W	(A5,D2.W*2),D2
	MOVE.W	D2,(A4)
	MOVE.W	D2,4(A4)
	ADDQ.W	#8,A4
	DBF	D1,SpM8Row
	ADD.W	#68,A1
	DBF	D3,SpM8Pat
	RTS
; ---------------------------------------<=
; ---------------------------------------<=



; --------------------------------
CodeHi:
	SECTION	BPL,DATA_C
; --------------------------------

	CNOP	0,8
ONDA:	DC.B	127,-128
ONDA1:	DC.B	127,127
	CNOP	0,8
SCONDA0:DS.B	32
SCONDA1:DS.B	32
SCONDA2:DS.B	32
SCONDA3:DS.B	32
SCONDA4:DS.B	32
SONDA0:	DS.B	16
SONDA1:	DS.B	16
SONDA2:	DS.B	16
SONDA3:	DS.B	16
SONDA4:	DS.B	16

	CNOP	0,8
RUIDO:	INCBIN	"Gfx/Sample-ruido.raw"

	CNOP	0,8
	DCB.B	80,$FF
MASKFF:	DCB.B	80,$FF

	IFEQ	MENU
	CNOP	0,8
MSXPIC:	INCBIN	"Gfx/AmiMSX_Logo.raw"	; 351*45
	CNOP	0,8
MatraPic:INCBIN	"Gfx/MatraLogo.raw"	; 360*201
	CNOP	0,8
BUSYGFX:dc.w	$0000,$0000
	dc.w	$0400,$07C0
	dc.w	$0000,$07C0
	dc.w	$0100,$0380
	dc.w	$0000,$07E0
	dc.w	$07C0,$1FF8
	dc.w	$1FF0,$3FEC
	dc.w	$3FF8,$7FDE
	dc.w	$3FF8,$7FBE
	dc.w	$7FFC,$FF7F
	dc.w	$7EFC,$FFFF
	dc.w	$7FFC,$FFFF
	dc.w	$3FF8,$7FFE
	dc.w	$3FF8,$7FFE
	dc.w	$1FF0,$3FFC
	dc.w	$07C0,$1FF8
	dc.w	$0000,$07E0
	dc.w	$0000,$0000
	dc.w	$0000,$0000
	dc.w	$0000,$0000
	ENDC


	CNOP	0,8
MASTERCOPPER:
	DC.W	$0100,0
MCAGA:
	DC.W	$01FC,$000F
	DC.W	$0106,$0C40
	DC.W	$010C,$0011
; -------------------------------------------
DIRSPRIT0:	DS.W	4
DIRSPRIT1:	DS.W	4
DIRSPRIT2:	DS.W	4
DIRSPRIT3:	DS.W	4
DIRSPRIT4:	DS.W	4
DIRSPRIT5:	DS.W	4
DIRSPRIT6:	DS.W	4
DIRSPRIT7:	DS.W	4
MCOPP96:	DC.W	$0096,$0000
; -------------------------------------------
		DC.W	$1401,$FFFE
COLORSPR2:	DS.W	16*2
COLORMSX2:	DS.W	16*2
COLBORDE:	DC.W	$0180,0
; -------------------------------------------
		DC.W	$1801,$FFFE
MCSALTO0:	DC.W	$01A0,0
MCSALTO1:	DC.W	$01A0,0
; -------------------------------------------
VerPan:		DC.W	$8E,(INIPANT*$100)+$99,$90,(((INIPANT+212)&$FF)*$100)+$A1
AdjustX:	DC.W	$0092,$0040,$0094,$00B8,$0102,$8800
		DC.W	$0104,$003F		; Spr sobre Bpl.
; -------------------------------------------
		DC.W	$1A51,$FFFE
		DC.W	$008A,$0000
		DC.L	$FFFFFFFE

ScrModeCopp:	DC.W	$0084,0,$0086,0


; -------------------------------------------
	CNOP	0,8
COPPERN:
	DC.W	$0108,-MOD,$010A,-MOD
CNXOR:	DC.W	$010C,$0011

	DC.W	$0096,$0020		; Sprites OFF

	DC.W	$0100,$0000,$0102,$0000
	DC.W	$0092,$0038,$0094,$00D0
	DC.W	$008E,$2B31,$0090,$2BC9

	DC.W	$0180,$0000,$0182,$0ECA
	DC.W	$0184,$0962,$0186,$0642
; -=-=-
	DC.W	$B021,$FFFE
	DC.W	$0096,$8020		; Sprites ON

	DC.W	$C021,$FFFE
Int_VDN:DC.W	$009C,$8010		; Emulaci�n del VDP
	DC.L	$FFFFFFFE
	DC.L	$FFFFFFFE


PLANO:	DS.W	2*4 
	DC.W	$8121,$FFFE,$0180,$0B6E
	DC.W	$8221,$FFFE,$0180,$0518
	DC.W	$8401,$FFFE,$0096,$8100,$0100,$2200
	DC.W	$9B01,$FFFE,$0096,$0100,$0100,$0000
	DC.W	$9C21,$FFFE,$0180,$0518
	DC.W	$9E21,$FFFE,$0180,$0B6E
	DC.W	$9F21,$FFFE,$0180,$0000


	CNOP	0,8
FONT:	DCB.L	$8,$0
	DC.L	$3C000000,$0,$C3624,$1C22000E,$2200000,$0
	DC.L	$C043C3C,$243C3C3E,$3C3C0000,$78,$3C3E3C
	DC.L	$383C3C3C,$8245A,$2056000C,$4101200,$2,$120C4446
	DC.L	$6660600E,$66661818,$400108C,$24666466,$64606060
	DC.L	$80024,$182C0004,$C180C08,$4,$3F1C080C,$663C7C1E
	DC.L	$3C3E1010,$83C0808,$76667A60,$66707060,$80024
	DC.L	$C1A0008,$C180C1C,$1C0008,$3F0C1006,$3E06663C
	DC.L	$66060000,$10000430,$6E7E6460,$66606064,$5A
	DC.L	$2350000,$4101208,$C001810,$120C2046,$6066678
	DC.L	$66661818,$83C0800,$66666666,$64606066,$80024
	DC.L	$1C220000,$2200000,$8001000,$C0C7E3C,$43C3C30
	DC.L	$3C3C1000,$4001020,$22243C3C,$383C203C,$0,$0,$0
	DC.L	$8000000,$0,$0,$0,$0,$0,$0,$0,$0,$0,$0,$0,$0,$0
	DCB.L	$3,$0
	DC.L	$243C3C22,$2041443C,$3C3C3C5C,$3C242422,$22243E08
	DC.L	$101010,$0,$0,$0,$0,$66180664,$60636666,$66666620
	DC.L	$1866666B,$14660410,$20080000,$0,$0,$0,$0
	DC.L	$66180678,$607F7666,$6666647A,$1866666B,$1C240810
	DC.L	$10081818,$0,$0,$0,$0,$7E180678,$606B6E66
	DC.L	$7C627A0C,$1866247F,$1C181010,$8081020,$0,$0,$0
	DC.L	$0,$66182464,$60636666,$606C640C,$18661863
	DC.L	$14182010,$4081062,$0,$0,$0,$0,$243C1822
	DC.L	$3C22223C,$202C263A,$103C0041,$22107C08,$10103C
	DCB.L	$F,$0
	DC.L	$8000000,$0,$0,$0,$0,$0,$0,$42000000,$0,$0
	DC.L	$22510000,$4100000,$3,$12080042,$42424240
	DC.L	$42420000,$84,$424042,$44424242,$41224,$8000002
	DC.L	$8081E08,$5,$21102220,$8,$0,$8002040,$52000200
	DC.L	$2000000,$40000,$20500002,$1200,$A,$8200402
	DC.L	$420212,$42400808,$10421014,$8000600,$80800
	DC.L	$40000,$2050004,$1222,$220014,$4000800,$40000024
	DC.L	$0,$20000808,$10000200,$2,$24,$8000000,$8081E00
	DC.L	$28,$21001020,$48,$0,$10421000,$8000000,$2000000
	DC.L	$40000,$22450000,$4100008,$4000830,$12120042
	DC.L	$2424250,$42420808,$8002010,$44424242,$44424042
	DC.L	$0,$8000000,$0,$C000000,$0,$0,$10,$0,$0,$0,$0,$0
	DCB.L	$8,$0
	DC.L	$42424244,$40222242,$42424262,$42424241,$55424014
	DC.L	$60280808,$0,$0,$0,$0,$8,$141000,$40,$0,$2A000A00
	DC.L	$50000000,$0,$0,$0,$0,$0,$800,$246,$14,$5A1400
	DC.L	$28000020,$0,$0,$0,$0,$0,$141000,$204060A,$5A00
	DC.L	$242800,$14000850,$0,$0,$0,$0,$4208,$80800,$6020A
	DC.L	$2414,$2A005000,$A000804,$0,$0,$0,$0,$42422444
	DC.L	$42414442,$40584046,$8421822,$55080214,$6280842
	DCB.L	$E,$0

	CNOP	0,8
PANT:	DS.B	40*24*2
	DS.L	10
	EVEN
; *****************************************************************

MOD=8

	CNOP	0,8
COPPER0:
	DC.W	$0092,$0028,$0094,$00C0,$0102,$CCFF
	DC.W	$0108,-MOD,$010A,-MOD
C0XOR:	DC.W	$010C,$0011
	DC.W	$0104,$0000
Ver0:	DC.W	$008E,(INIPANT*$100)+$80,$0090,(((INIPANT+192)&$FF)*$100)+$C0
COLOR0:	DC.W	$180,0,$0182,$0
PLANO0:	DS.W	1*4

PANPOS:	SET	INIPANT
	DC.W	(PANPOS*$100)+$01,$FFFE,$0100,$1200
ModSC0:
	REPT	24
	DC.W	(PANPOS*$100)+$21,$FFFE
	DC.W	$0108,(040*23)-MOD
PANPOS:	SET	PANPOS+7
	IFNE	PANPOS>$FF
	DC.W	$FFDF,$FFFE
PANPOS:	SET	(PANPOS&$FF)
	ENDC
	DC.W	(PANPOS*$100)+$21,$FFFE
	DC.W	$0108,(-40*24*7)-MOD
PANPOS:	SET	PANPOS+1
	IFNE	PANPOS>$FF
	DC.W	$FFDF,$FFFE
PANPOS:	SET	(PANPOS&$FF)
	ENDC
	ENDR
Int_VD0:DC.W	$009C,$8010		; Emulaci�n del VDP
	DC.L	$FFFFFFFE
; ------------------------------------------------ ;
	CNOP	0,8
COPPER9:
	DC.W	$0092,$0028,$0094,$00C0,$0102,$CCFF
	DC.W	$0108,-MOD,$010A,-MOD
C9XOR:	DC.W	$010C,$0011
	DC.W	$0104,$0000
Ver9:	DC.W	$008E,(INIPANT*$100)+$80,$0090,(((INIPANT+192)&$FF)*$100)+$C0
COLOR9:	DC.W	$180,0,$182,0,$184,0,$186,0
PLANO9:	DS.W	2*4

PANPOS:	SET	INIPANT
NBIT9:	DC.W	(PANPOS*$100)+$01,$FFFE,$0100,$9200
ModSC9:
	REPT	27
	DC.W	(PANPOS*$100)+$21,$FFFE
	DC.W	$0108,(080*26)-MOD,$010A,(-80)-MOD
PANPOS:	SET	PANPOS+7
	IFNE	PANPOS>$FF
	DC.W	$FFDF,$FFFE
PANPOS:	SET	(PANPOS&$FF)
	ENDC
	DC.W	(PANPOS*$100)+$21,$FFFE
	DC.W	$0108,(-80*27*7)-MOD,$010A,(0)-MOD
PANPOS:	SET	PANPOS+1
	IFNE	PANPOS>$FF
	DC.W	$FFDF,$FFFE
PANPOS:	SET	(PANPOS&$FF)
	ENDC
	ENDR
Int_VD9:DC.W	$009C,$8010		; Emulaci�n del VDP
	DC.L	$FFFFFFFE

; ------------------------------------------------ ;

	CNOP	0,8
COPPER4:
C4AGA:	DC.W	$0108,(32*3)-MOD,$010A,(32*3)-MOD

COLOR4:	DC.W	$0180,0

PLANO4:	DS.W	4*4

PANPOS:	SET	INIPANT-16

	DC.W	((PANPOS-1)*$100)+$D1,$FFFE,$0100,$4200


ZALTO4:	DC.W	$0084,0,$0086,0		; Salto a CopperLine0/CopperLine1
	DC.W	$008A,0


;;	DC.W	((IniPant+24)*$100)+$D9,$FFFE
Int_H4:	DC.W	$009C,$0000					; $0C


	DC.W	$FED9,$FFFE
Plano4b:DS.W	4*4


	DC.W	$FFD9,$FFFE
Int_VD4:DC.W	$009C,$8010		; Emulaci�n del VDP
	DC.L	$FFFFFFFE


SALTO4:	DC.W	$0080,0,$0082,0
	DC.W	$0088,0
	DC.L	$FFFFFFFE
; ------------------------------------------------ ;

COLSPR:	MACRO
	DC.W	((PANPOS-1)*$100)+$DF,$FFFE			; $00
	DC.W	$01A0,$0000,$01A0,$0000,$01A0,$0000,$01A0,$0000	; $04
	DC.W	$01A0,$0000,$01A0,$0000,$01A0,$0000,$01A0,$0000	; $14
	DC.W	$01A0,$0000,$01A0,$0000,$01A0,$0000,$01A0,$0000	; $24
	DC.W	$01A0,$0000,$01A0,$0000,$01A0,$0000,$01A0,$0000	; $34
PANPOS:	SET	(PANPOS+1)&$FF					; $44
	ENDM


	CNOP	0,8
COPPER2:
	DC.W	$0102,$8800
	DC.W	$0104,$003F
Ver2:	DC.W	$008E,(INIPANT*$100)+$A1,$0090,(((INIPANT+192)&$FF)*$100)+$A1
C2AGA:	DC.W	$0108,(32*3)-MOD,$010A,(32*3)-MOD
COLOR2:	DC.W	$0180,0
PLANO2:	DS.W	4*4

PANPOS:	SET	INIPANT-16

	DC.W	((PANPOS-1)*$100)+$D1,$FFFE,$0100,$4200
ICOPSPR2:
COPSPR2=ICOPSPR2+4+SPRADD
	REPT	(26*8)
	COLSPR
	ENDR
Int_VD2:DC.W	$009C,$8010		; Emulaci�n del VDP
	DC.L	$FFFFFFFE

	DS.B	32*SPRADD	; Seguridad para colores sprites.
	DS.B	1024		; Seguridad.


; Doble copper:

	CNOP	0,8
COPPER2B:
	DC.W	$0102,$8800
	DC.W	$0104,$003F
Ver2B:	DC.W	$008E,(INIPANT*$100)+$A1,$0090,(((INIPANT+192)&$FF)*$100)+$A1
C2BAGA:	DC.W	$0108,(32*3)-MOD,$010A,(32*3)-MOD
COLOR2B:DC.W	$0180,0
PLANO2B:DS.W	4*4

PANPOS:	SET	INIPANT-16

	DC.W	((PANPOS-1)*$100)+$D1,$FFFE,$0100,$4200
ICOPSPR2B:
COPSPR2B=ICOPSPR2B+4+SPRADD
	REPT	(26*8)
	COLSPR
	ENDR
Int_VD2B:DC.W	$009C,$8010		; Emulaci�n del VDP
	DC.L	$FFFFFFFE

	DS.B	32*SPRADD	; Seguridad para colores sprites.
	DS.B	1024		; Seguridad.

; -------------------------------------------------

COLSPR2:MACRO
	DC.W	((PANPOS-1)*$100)+$D1,$FFFE			; $00
	DC.W	$01A0,$0000,$01A0,$0000,$01A0,$0000		; $04
	DC.W	$01A0,$0000,$01A0,$0000,$01A0,$0000		; $10
	DC.W	$01A0,$0000,$01A0,$0000,$01A0,$0000		; $1C
	DC.W	$01A0,$0000,$01A0,$0000,$01A0,$0000		; $28
	DC.W	$01A2,$0000,$01A4,$0000,$01AA,$0000,$01AC,$0000	; $34
	DC.W	$01B2,$0000,$01B4,$0000,$01BA,$0000,$01BC,$0000	; $44
	DC.W	$0108,-MOD,$010A,-MOD				; $54
;;;	DC.W	$009C,$0000					; $5C
PANPOS:	SET	(PANPOS+1)&$FF					; $60
	ENDM


PANPOS:	SET	INIPANT

	CNOP	0,8
COPPER5:
C5AGA:	DC.W	$0108,-MOD,$010A,-MOD

NPLA5:	DC.W	((PANPOS-17)*$100)+$D1,$FFFE,$0100,$4000

	DC.W	((PANPOS-1)*$100)+$61,$FFFE
Plano5:	DS.W	4*4


ZALTO5:	DC.W	$0084,0,$0086,0		; Salto a CopperLine0/CopperLine1
	DC.W	$008A,0


Salto5:	DC.W	$0080,0,$0082,0

TabCop5Add=$10

TabCop5:
	REPT	212+1
	DC.W	((PANPOS-1)*$100)+$D9,$FFFE			; $00
	DC.W	$0108,(-8),$010A,(-8)				; $04
	DC.W	$009C,$0000					; $0C
PANPOS:	SET	(PANPOS+1)&$FF					; $10
	ENDR

Int_VD5:DC.W	$009C,$8010					; $5C

	DC.W	$01A0,0,$01A0,0
	DC.W	$01A0,0

	DC.L	$FFFFFFFE

	DS.B	$10*56



;	DC.W	$01A0,0
;COOR5:	DC.W	$5051,$FFFE
;	DC.W	$0108,(-32*256),$010A,(-32*256)
;COOR5B:	DC.W	$5151,$FFFE,$0108,0,$010A,0
;
;
;	DC.L	$FFFFFFFE
;
;
;ICOPSPR5:
;COPSPR5=ICOPSPR5+4+SPR2ADD
;	REPT	(212+16)
;	COLSPR2
;	ENDR
;
;	DC.L	$FFFFFFFE
;
;	DS.B	44*SPR2ADD	; Seguridad para colores sprites.
;	DS.B	1024		; Seguridad.
;
;
;PANPOS:	SET	INIPANT-16
;
;	CNOP	0,8
;COPPER5B:
;	DC.W	$0092,$0048,$0094,$00C0,$0102,$0000
;	DC.W	$0104,$003F
;C5AGAB:
;	DC.W	$0108,0,$010A,0
;	DC.W	((PANPOS-2)*$100)+$21,$FFFE
;PLANO5B:DS.W	4*4
;	DC.W	((PANPOS-1)*$100)+$D1,$FFFE,$0100,$4000
;ICOPSPR5B:
;COPSPR5B=ICOPSPR5B+4+SPR2ADD
;	REPT	(212+16)
;	COLSPR2
;	ENDR
;
;	DC.L	$FFFFFFFE
;
;	DS.B	44*SPR2ADD	; Seguridad para colores sprites.
;	DS.B	1024		; Seguridad.
;
;ICOP5BUB=ICOPSPR5B-ICOPSPR5
;
;	DC.W	$8051,$FFFE
;	DC.W	$009C,$8010
;

; ------------------

PANPOS:	SET	INIPANT-16

	CNOP	0,8

COPPER7:
	DC.W	$01A0,0,$01A0,0

C7AGA:	DC.W	$0108,-MOD,$010A,-MOD

NPLA7:	DC.W	((PANPOS-17)*$100)+$D1,$FFFE,$0100,$C000

	DC.W	((PANPOS-1)*$100)+$61,$FFFE
PLANO7:	DS.W	4*4


ZALTO7:	DC.W	$0084,0,$0086,0		; Salto a CopperLine0/CopperLine1
	DC.W	$008A,0

SALTO7:	DC.W	$0080,0,$0082,0
	DC.W	$0088,0



	DC.W	$01A0,0
COOR7:	DC.W	$5051,$FFFE
	DC.W	$0108,(-64*256),$010A,(-64*256)
COOR7B:	DC.W	$5151,$FFFE,$0108,0,$010A,0

	DC.L	$FFFFFFFE

; ------------------

PANPOS:	SET	INIPANT-16

	CNOP	0,8
COPPER6:
	DC.W	$01A0,0,$01A0,0

C6AGA:	DC.W	$0108,-MOD,$010A,-MOD

NPLA6:	DC.W	((PANPOS-17)*$100)+$D1,$FFFE,$0100,$A000

	DC.W	((PANPOS-1)*$100)+$61,$FFFE
PLANO6:	DS.W	2*4


ZALTO6:	DC.W	$0084,0,$0086,0		; Salto a CopperLine0/CopperLine1
	DC.W	$008A,0


SALTO6:	DC.W	$0080,0,$0082,0
	DC.W	$0088,0

	DC.W	$01A0,0
COOR6:	DC.W	$5051,$FFFE
	DC.W	$0108,(-64*256),$010A,(-64*256)
COOR6B:	DC.W	$5151,$FFFE,$0108,0,$010A,0
	DC.L	$FFFFFFFE

; ------------------------------------------------ ;

PANPOS:	SET	INIPANT-16

	CNOP	0,8
COPPER8:
C8XOR:	DC.W	$010C,$0022


	dc.l	$01060c40
Scr8Pal:
	dc.l	$01800000,$01820004,$01840009,$0186000e
	dc.l	$01880200,$018a0204,$018c0209,$018e020e
	dc.l	$01900400,$01920404,$01940409,$0196040e
	dc.l	$01980600,$019a0604,$019c0609,$019e060e
	dc.l	$01a00800,$01a20804,$01a40809,$01a6080e
	dc.l	$01a80a00,$01aa0a04,$01ac0a09,$01ae0a0e
	dc.l	$01b00c00,$01b20c04,$01b40c09,$01b60c0e
	dc.l	$01b80e00,$01ba0e04,$01bc0e09,$01be0e0e
	dc.l	$01062c40
	dc.l	$01800020,$01820024,$01840029,$0186002e
	dc.l	$01880220,$018a0224,$018c0229,$018e022e
	dc.l	$01900420,$01920424,$01940429,$0196042e
	dc.l	$01980620,$019a0624,$019c0629,$019e062e
	dc.l	$01a00820,$01a20824,$01a40829,$01a6082e
	dc.l	$01a80a20,$01aa0a24,$01ac0a29,$01ae0a2e
	dc.l	$01b00c20,$01b20c24,$01b40c29,$01b60c2e
	dc.l	$01b80e20,$01ba0e24,$01bc0e29,$01be0e2e
	dc.l	$01064c40
	dc.l	$01800040,$01820044,$01840049,$0186004e
	dc.l	$01880240,$018a0244,$018c0249,$018e024e
	dc.l	$01900440,$01920444,$01940449,$0196044e
	dc.l	$01980640,$019a0644,$019c0649,$019e064e
	dc.l	$01a00840,$01a20844,$01a40849,$01a6084e
	dc.l	$01a80a40,$01aa0a44,$01ac0a49,$01ae0a4e
	dc.l	$01b00c40,$01b20c44,$01b40c49,$01b60c4e
	dc.l	$01b80e40,$01ba0e44,$01bc0e49,$01be0e4e
	dc.l	$01066c40
	dc.l	$01800060,$01820064,$01840069,$0186006e
	dc.l	$01880260,$018a0264,$018c0269,$018e026e
	dc.l	$01900460,$01920464,$01940469,$0196046e
	dc.l	$01980660,$019a0664,$019c0669,$019e066e
	dc.l	$01a00860,$01a20864,$01a40869,$01a6086e
	dc.l	$01a80a60,$01aa0a64,$01ac0a69,$01ae0a6e
	dc.l	$01b00c60,$01b20c64,$01b40c69,$01b60c6e
	dc.l	$01b80e60,$01ba0e64,$01bc0e69,$01be0e6e
	dc.l	$01068c40
	dc.l	$01800080,$01820084,$01840089,$0186008e
	dc.l	$01880280,$018a0284,$018c0289,$018e028e
	dc.l	$01900480,$01920484,$01940489,$0196048e
	dc.l	$01980680,$019a0684,$019c0689,$019e068e
	dc.l	$01a00880,$01a20884,$01a40889,$01a6088e
	dc.l	$01a80a80,$01aa0a84,$01ac0a89,$01ae0a8e
	dc.l	$01b00c80,$01b20c84,$01b40c89,$01b60c8e
	dc.l	$01b80e80,$01ba0e84,$01bc0e89,$01be0e8e
	dc.l	$0106ac40
	dc.l	$018000a0,$018200a4,$018400a9,$018600ae
	dc.l	$018802a0,$018a02a4,$018c02a9,$018e02ae
	dc.l	$019004a0,$019204a4,$019404a9,$019604ae
	dc.l	$019806a0,$019a06a4,$019c06a9,$019e06ae
	dc.l	$01a008a0,$01a208a4,$01a408a9,$01a608ae
	dc.l	$01a80aa0,$01aa0aa4,$01ac0aa9,$01ae0aae
	dc.l	$01b00ca0,$01b20ca4,$01b40ca9,$01b60cae
	dc.l	$01b80ea0,$01ba0ea4,$01bc0ea9,$01be0eae
	dc.l	$0106cc40
	dc.l	$018000c0,$018200c4,$018400c9,$018600ce
	dc.l	$018802c0,$018a02c4,$018c02c9,$018e02ce
	dc.l	$019004c0,$019204c4,$019404c9,$019604ce
	dc.l	$019806c0,$019a06c4,$019c06c9,$019e06ce
	dc.l	$01a008c0,$01a208c4,$01a408c9,$01a608ce
	dc.l	$01a80ac0,$01aa0ac4,$01ac0ac9,$01ae0ace
	dc.l	$01b00cc0,$01b20cc4,$01b40cc9,$01b60cce
	dc.l	$01b80ec0,$01ba0ec4,$01bc0ec9,$01be0ece
	dc.l	$0106ec40
	dc.l	$018000e0,$018200e4,$018400e9,$018600ee
	dc.l	$018802e0,$018a02e4,$018c02e9,$018e02ee
	dc.l	$019004e0,$019204e4,$019404e9,$019604ee
	dc.l	$019806e0,$019a06e4,$019c06e9,$019e06ee
	dc.l	$01a008e0,$01a208e4,$01a408e9,$01a608ee
	dc.l	$01a80ae0,$01aa0ae4,$01ac0ae9,$01ae0aee
	dc.l	$01b00ce0,$01b20ce4,$01b40ce9,$01b60cee
	dc.l	$01b80ee0,$01ba0ee4,$01bc0ee9,$01be0eee
	dc.l	$01060c40

C8AGA:	DC.W	$0108,-8,$010A,-8

NPLA8:	DC.W	((PANPOS-17)*$100)+$D1,$FFFE,$0100,$0010

	DC.W	((PANPOS-1)*$100)+$21,$FFFE
PLANO8:	DS.W	8*4


ZALTO8:	DC.W	$0084,0,$0086,0		; Salto a CopperLine0/CopperLine1
	DC.W	$008A,0


SALTO8:	DC.W	$0080,0,$0082,0
	DC.W	$0088,0

; (4.0) SCREEN 5 above SCREEN 8 (pair split, Docs/bitmap_mode_split.md):
; SCREEN 8's list with its 256 colours, then SCREEN 5's state for the top:
; its 16 colours and the sprites' (C8PCol, from MASTERCOPPER by BMSPost),
; the blank bank (C8PBlank, the border colour), BPLCON4 and 4 planes.
; AcCoBMSw switches to SCREEN 8 at the split line.
PANPOS:	SET	INIPANT-16

	CNOP	0,8
COPPER8P:
C8XORP:	DC.W	$010C,$0022
	DC.L	$01060C40
Scr8PalP:
	DCB.L	8*33,$01A00000		; (ArreglaScr8Pal copies Scr8Pal here.)
C8PCol:	DCB.L	32,$01A00000		; COLORSPR2, COLORMSX2 (BMSPost).
	DC.L	$01062C40
C8PBlank:
C8PBK	SET	$0180
	REPT	16
	DC.W	C8PBK,0
C8PBK	SET	C8PBK+2
	ENDR
	DC.L	$01060C40
C8AGAP:	DC.W	$0108,-MOD,$010A,-MOD
	DC.W	$010C,$0011

NPLA8P:	DC.W	((PANPOS-17)*$100)+$D1,$FFFE,$0100,$4000

	DC.W	((PANPOS-1)*$100)+$21,$FFFE
PLANO5P:	DS.W	4*4

ZALTO8P:	DC.W	$0084,0,$0086,0		; Salto a CopperLine0
	DC.W	$008A,0

SALTO8P:	DC.W	$0080,0,$0082,0
	DC.W	$0088,0


; ------------------------------------------------ ;

PANPOS:	SET	INIPANT-16

	CNOP	0,8
COPPER8E:
	dc.l	$01800000,$0182000f,$01840500,$0186050f
	dc.l	$01880a00,$018a0a0f,$018c0f00,$018e0f0f
	dc.l	$01900050,$0192005f,$01940550,$0196055f
	dc.l	$01980a50,$019a0a5f,$019c0f50,$019e0f5f
	dc.l	$01a000a0,$01a200af,$01a405a0,$01a605af
	dc.l	$01a80aa0,$01aa0aaf,$01ac0fa0,$01ae0faf
	dc.l	$01b000f0,$01b200ff,$01b405f0,$01b605ff
	dc.l	$01b80af0,$01ba0aff,$01bc0ff0,$01be0fff

	DC.W	$0108,0,$010A,0

	DC.W	((PANPOS-17)*$100)+$D1,$FFFE,$0100,$5000

	DC.W	((PANPOS-1)*$100)+$21,$FFFE
PLANO8E:DS.W	5*4

	DC.W	$01A0,0
COOR8E:	DC.W	$5051,$FFFE
	DC.W	$0108,(-32*256),$010A,(-32*256)
COOR8BE:DC.W	$5151,$FFFE,$0108,0,$010A,0

Int_VD8:DC.W	$009C,$8010					; $5C

	DC.L	$FFFFFFFE

SALTO8E:DC.W	$0080,0,$0082,0
	DC.W	$0088,0



; ================================================================

;		DC.W	$3AB1,$FFFE
;CopperLineJmp:	DC.W	$0084,0,$0086,0		; Salto a CopperLine0/CopperLine1
;		DC.W	$008A,0

; (4.1.2) A page flip in the border after the beam passed line 0 (VDP2L0).
	CNOP	0,8
L0Late:	DS.B	L0TABSZ+16
; -----------------------------=> Los DOS CopperLine en ChipMem.
	CNOP	0,8
CopperLine0:	DCB.L	(CoppLineSize/4)*215,$009C0000

	DC.W	$FC01,$FFFE		; \
Int_CL0:DC.W	$009C,$8010		;  - Actualiza VDP

	DC.L	$FFFFFFFE
; ------------------------
	CNOP	0,8
CopperLine1:	DCB.L	(CoppLineSize/4)*215,$009C0000

	DC.W	$FC01,$FFFE		; \
Int_CL1:DC.W	$009C,$8010		;  - Actualiza VDP
CopperRet:
	DC.L	$FFFFFFFE
; ----------------------------<=

; =----------------------------------------=> Copper Optiones de Linea.
	CNOP	0,8
CopperOpts0:	DS.W	1024*8
CopperOpts1:	DS.W	1024*8
; =----------------------------------------<=

; ================================================================


	CNOP	0,8
	DS.L	8		; Seguridad.


; -=--------------------------------------------------=-

; ------------------------------------------------ ;


; --------------------------------
	SECTION	Sprites,BSS_C
; --------------------------------

	CNOP	0,8
	DS.L	8
	CNOP	0,8
SPRIT0:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT1:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT2:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT3:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT4:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT5:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT6:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT7:
	DS.L	4
	DS.B	8*256*2
	DS.L	4

	DS.B	(8*260*2)*2

	CNOP	0,8
SPRIT0b:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT1b:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT2b:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT3b:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT4b:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT5b:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT6b:
	DS.L	4
	DS.B	8*256*2
	DS.L	4
SPRIT7b:
	DS.L	4
	DS.B	8*256*2
	DS.L	4

	DS.B	(8*260*2)*2

	DS.L	1024

NEXSPR=SPRIT1-SPRIT0
OTRSPR=SPRIT2-SPRIT0
RESSPR=(SPRIT2-SPRIT0)-6
BLOSPR=SPRIT0b-SPRIT0

; ------------------------------------------------ ;


; ------------------------------------------------ ;


; --------------------------------
	SECTION	SLOTS,BSS
; --------------------------------

	CNOP	0,8
	DS.B	$100
DirROM:	DS.B	4*($4100)
DirDOS:	DS.B	4*($4000)+$100
NOMEM:	DS.B	(16*1024)
	DS.B	$100
MMusic:	DS.B	(16*1024)		; (4.6) The user's MSXMUSIC.ROM (MMusLoad).
	DS.B	$100
SramRaw:	DS.B	$2000		; (4.4) Cartridge SRAM (2 or 8 KB),
SramView:	DS.B	$4180		; and its 16 KB page (see Mapper4S).
	IFND	NO_PACSRAM
	CNOP	0,4
PacSram:	DS.B	$2000		; (5.3) FM-PAC: the SRAM's page (AmiMSX_Pac_v5.asm),
	DS.B	$100
PacSaved:	DS.B	$2000		; what FMPAC.PAC holds,
PacRomB:	DS.B	$2000		; the ROM's 6000h-7FFFh with 7FF6h/7FF7h,
	DS.B	$100
PacFFB:		DS.B	$2000		; the same with the SRAM in (FFh).
	DS.B	$100
	ENDC
	IFD	TURBOR
TRRom:	DS.B	11*$4100	; (turbo R) FS-A1GT firmware banks (TRLoad)
ExpEmpty:	DS.B	$4000+$10	; (turbo R) empty sub-slots, see ExpInit
TRSCTab:	DS.B	256		; (turbo R) lines with a sprite collision
	IFD	PERF
TRPcRing:	DS.L	4096		; (debug) PC ring: PC.W, R800Mode, A8
TRPcEnd:
TRDkBuf:	DS.B	16*1024		; (debug) disk trap log (TRDkLog)
TRDkEnd:
	ENDC
	ENDC
ESROM=NOMEM+1

ROM10=DirROM
ROM11=DirROM+(1*$4100)

ROM20=DirROM
ROM21=DirROM+(1*$4100)
ROM22=DirROM+(2*$4100)

ROM30=DirROM
ROM31=DirROM+(1*$4100)
ROM32=DirROM+(2*$4100)
ROM33=DirROM+(3*$4100)

Disk1=DirDOS
Disk2=DirDOS

CheckSumBuc=(NOMEM-ROM10)


	IFEQ	FM_Pak_ROM
; --------------------------------
	SECTION	FM Pak,DATA
; --------------------------------

FMPak0:	INCBIN	"MSX_Amiga/FMPak.0"
	DS.B	$100
FMPak1:	INCBIN	"MSX_Amiga/FMPak.1"
	DS.B	$100
FMPak2:	INCBIN	"MSX_Amiga/FMPak.2"
	DS.B	$100
FMPak3:	INCBIN	"MSX_Amiga/FMPak.3"
	DS.B	$100
	ENDC


; --------------------------------
	SECTION	RAM,BSS
; --------------------------------
	CNOP	0,8
	DS.B	$100
RAM00:	DS.B	(16*1024)
	DS.B	$100
RAM01:	DS.B	(16*1024)
	DS.B	$100
RAM02:	DS.B	(16*1024)
	DS.B	$100
RAM03:	DS.B	(16*1024)
	DS.B	$100
RAM10:	DS.B	(16*1024)
	DS.B	$100
RAM11:	DS.B	(16*1024)
	DS.B	$100
RAM12:	DS.B	(16*1024)
	DS.B	$100
RAM13:	DS.B	(16*1024)
	DS.B	$100


; --------------------------------
	SECTION	VRAM,BSS
; --------------------------------
	CNOP	0,8
DIRVRAM:DS.B	(1024*128)
	DS.B	$20
	CNOP	0,8
SPRSH:	DS.B	(1024*128)		; (4.3) G6/G7: VRAM's logical view (VMAP).
	DS.B	$20

	CNOP	0,8
NORAM:	DS.B	(16*1024)-$1700
	CNOP	0,8
SCCKO:	DS.B	(16*1024)
	DS.B	$20


; --------------------------------
	SECTION	GFX,BSS_C
; --------------------------------
	DS.L	10
	CNOP	0,8
TMASK:	DS.B	(1024*64)
MASK:	DS.B	(1024*64)
SCR0:	DS.B	(1024*256)	; (4.0) 256 KB: the wide SCREEN 5 layouts (PlMode).
	DS.L	10
	CNOP	0,8
SCREEN:	DS.B	(32*32*8*4)
	DS.B	12*8
; -------------------------
	CNOP	0,8
BLTBUF:	DS.W	36
; -------------------------
	DS.B	12*8
NOSPRIT:
	DS.B	(5*1024*2)
	DS.B	12*8
NOSPRIT8:
	DS.B	(5*1024*4)
	DS.B	2*1024
NOSPRIT2:
	DS.B	(5*1024*2)
	DS.B	12*8
NOSPRIT28:
	DS.B	(5*1024*4)
	DS.B	2*1024
; --------------------------
GFXCA:	DS.B	64*1024
	DS.L	10
; --------------------------

; --------------------------------
	SECTION	TAB7E,BSS
; --------------------------------
	CNOP	0,8
TABLA7E:	DS.B	256*1024

; ***************************************************

; --------------------------------
	SECTION	SPLIT,BSS_C
; --------------------------------
	CNOP	0,8
SCREENB:	DS.B	(212*32*4)	; Lines below a SCREEN 4 table split.
SCREENT:	DS.B	(212*32*4)	; Lines above a SCREEN 5 / 4 mode split.

; --------------------------------
	SECTION	EEBUF,BSS_C
; --------------------------------
	CNOP	0,8
EEBufA:	DS.B	212*128		; (5.2) SP2 even|even display lines
EEBufB:	DS.B	212*128		; (AmiMSX_V9958_v4.asm, EEPass).

; --------------------------------
; --------------------------------
	SECTION	BMSPLIT,BSS_C
; --------------------------------
	CNOP	0,8
	IFD	TURBOR
SCREENP:	DS.B	16*BMSPAGE	; (5.8.1: 64-byte rows for BMSWide)
	ELSE
SCREENP:	DS.B	8*BMSPAGE	; (4.0) The page above a bitmap-pair mode
	ENDC
					; split (BMSConv8/5): 8 planes of 256 lines.
	DS.B	12*8

; --------------------------------
	SECTION	BANDS,BSS
; --------------------------------
BandBuf:	DS.B	640*BANDMAX	; Sprite mode 2 band snapshots.
SPRBUFN=200				; (34; sprite bands draw a sprite once per band,
					; MAG sprites are up to four.)
MAGMAX=32*4				; SprMagBuild: new sprites a pass.
	DS.L	1
	DS.W	2			; (The count word is at BUFERSPR2-2.)
BUFERSPR2:	DS.B	24*SPRBUFN	; CLEARSPR2's lists, one per overlay buffer.
	DS.L	1
	DS.W	2
BUFERSPR2b:	DS.B	24*SPRBUFN
MagAttr:	DS.L	MAGMAX
MagCol:		DS.B	16*MAGMAX
MagPat:		DS.B	32*MAGMAX

	IFD	PERF
; --------------------------------
	SECTION	PROFILE,BSS
; --------------------------------
PerfPCBuf:	DS.L	16384		; Interrupted PCs (PERF profile).
	IFD	ZPCHIST
ZPHSave:	DS.L	1
	ENDC
PerfPCEnd:
	ENDC

; --------------------------------
	SECTION	CACHEF,BSS		; (4.4) the caches in fast RAM (CpuTiles)
; --------------------------------
	CNOP	0,8
GFXCAF:		DS.B	64*1024
GFXCA2F:	DS.B	64*1024
	DS.L	10

; --------------------------------
	SECTION	CACHE2,BSS_C
; --------------------------------
	CNOP	0,8
GFXCA2:	DS.B	64*1024		; Character cache bank 2 (RendTabCheck).
	DS.L	10

; --------------------------------
	SECTION	SCREEN2B,BSS_C
; --------------------------------
	CNOP	0,8
SCREEN2B:	DS.B	(32*32*8*4)	; SCREEN 2 screen of cache bank 2.
	DS.B	12*8

; --------------------------------
	SECTION	SPRCOL,BSS
; --------------------------------
	CNOP	0,4
; Sprite collision tables (SCCalc).
SCSave:		DS.L	15
SCDbl:		DS.W	256		; Byte with every bit doubled.
SCN:		DS.W	1		; Sprites collected.
SCHi:		DS.W	1
SCCutOK:	DS.B	1		; SCCut built this check.
		EVEN
SCCutSv:	DS.L	3
SCM:		DS.W	1		; Sprites that can collide.
SCRk:		DS.B	1		; Later sprite of the pair (SCSpr number).
		EVEN
SCSpr:		DS.B	32*16		; Top.W, X.W, pattern.L, colours.L
SCList:		DS.B	32*32		; Can collide, by top: top.W, bottom.W,
					; X.W, SCSpr number.W, pattern.L, colours.L,
					; columns from.W, to.W (one past; EC included)
SCCnt:		DS.B	256		; Sprites on each line so far,
SCCut:		DS.B	256		; first one not shown there ($FF: none).

; --------------------------------
	SECTION	FMXD,DATA		; (4.0) FMX tables and variables
; --------------------------------
	CNOP	0,4
FMXDat:	INCBIN	"Sound/fmx.dat"
	CNOP	0,4
FMXSave:	DS.L	15
FMXK:		DS.L	1		; phase step factor
FMXStep:	DS.L	1
FMXTabNew:	DS.L	1
FMXPm:		DS.L	1		; (5.4) vibrato LFO, phase x 65536
FMXPmPh:	DS.W	1		; this frame's phase (0-7)
FMXLvl:		DS.W	1		; the voice's band-limit level (0: none)
FMXLvNx:	DS.W	1		; the next cache slot to use
	IFD	SCCMIX
SccPhase:	DS.L	5		; (SCCMIX) SCC voices: phases,
SccTab:		DS.W	5*32		; this frame's tables
	IFD	MIX48
SccKH:		DS.L	1		; (MIX48) K for the rate: >> 16,
SccKL:		DS.L	1		; & $FFFF (SccKRate)
	ENDC
	ENDC
FMXN:		DS.W	1		; samples a frame (227 or 313)
FMXPer:		DS.W	1		; Paula period (313 or 227)
FMXQsz:		DS.W	4		; samples in each quarter frame
FMXNnom:	DS.W	1		; nominal N (even) for the frame length
FMXPlay:	DS.W	1		; ring block Paula plays
FMXQueued:	DS.W	1		; ring block queued after it
FMXWrite:	DS.W	1		; next ring block FMXFrame writes
FMXLen:		DS.W	8		; samples in each ring block
FMXUnder:	DS.W	1		; blocks repeated (emulation late)
FMXOver:	DS.W	1		; frames dropped (ring full)
FMXAgcK:	DS.W	1		; (4.7) automatic gain: table 0-4
FMXAgcN:	DS.W	1		; frames counted towards a step up
FMXQ:		DS.W	1
FMXMaxV:	DS.W	1		; voices mixed: 9, or 4 (lite)
FMXSel:		DS.W	1		; this frame's voices (bit per channel)
	IFD	MIX48
FMXRate:	DS.L	1		; (MIX48) the mix's rate (Hz)
FMXNfix:	DS.L	1		; nominal N, 16.16
FMXNacc:	DS.L	1		; its fraction carried
FMXPmK:		DS.L	1		; vibrato phase x 2^24 a sample
PsxTN:		DS.L	1		; the Nfix and lines PsxT was made for
PsxTV:		DS.W	1
PsxHpSh:	DS.W	1		; the high-pass shift for the rate
FMXJit:		DS.W	1		; (MIX48JIT) the N offset's turn
	ENDC
FMXSelG:	DS.W	9		; (FMXSelect)
FMXInst:	DS.W	1
FMXFn:		DS.W	1
FMXBlk:		DS.W	1
FMXG0:		DS.W	1
FMXG1:		DS.W	1
FMXSm:		DS.W	1
FMXSc:		DS.W	1
FMXTl2:		DS.W	1
FMXFb:		DS.W	1
FMXAttM:	DS.W	1
FMXVolP:	DS.L	1		; (5.4) volume tables in use (drums: x2)
FMXDrLev:	DS.L	1		; (5.4) rhythm: noise drums' levels,
FMXBdRow:	DS.L	1		; the beater's rows for this rate,
FMXBdBase:	DS.L	1		; the bass drum's table,
FMXDrPh:	DS.L	3		; hi-hat, snare, cymbal phase,
FMXNoise:	DS.L	1		; noise register,
FMXChans:	DS.W	1		; channels that are instruments (9 or 6),
FMXDrGI:	DS.W	5		; BD HH SD TOM CYM: gain index,
FMXDrG0:	DS.W	5		; and last frame's,
FMXDrQg:	DS.W	3		; this quarter's gains,
FMXDrLut:	DS.W	8		; and the three noise drums' sums.
FMXDrLutE:
FMXVbl:		DS.W	1		; vertical blanks (Inter)
FMXVbl0:	DS.W	1
FMXLines:	DS.W	1		; frame length at the last resync (313/262)
FMXBeam:	DS.W	1		; BEAMCON0 last written by R#9 (60/50 Hz)
FMXOn:		DS.B	1		; sound chip 3
FMXMixOn:	DS.B	1		; (4.7) Sound mix: 0 Classic, 1 Mono, 2 Stereo
FMXMixRun:	DS.B	1		; (4.7) the mix since Power ON / Reset
FMXMixNew:	DS.B	1		; (4.7) set: FMXInit picks it from PrefMix
PsxStereo:	DS.B	1		; FFh: Stereo
PsxTabOK:	DS.B	1		; noise and bit-count tables built
PsxEhold:	DS.B	1		; envelope: hold,
PsxEalt:	DS.B	1		; alternate,
PsxEheld:	DS.B	1		; holding (no more steps)
FMXFast:	DS.B	1		; 313 samples a frame
FMXHQ:		DS.B	2		; (5.4) 2x interpolated mix (68040/060)
FMXDrKey:	DS.B	1		; (5.4) the drums' keys,
FMXDrHit:	DS.B	1		; their key-ons,
FMXDrOn:	DS.B	1		; one is heard this frame
FMXPsg:		DS.B	1		; (5.4) Sound PSG through the mix (no FM)
FMXVolOK:	DS.B	1
FMXPDirty:	DS.B	1
FMXSync:	DS.B	1
FMXR20:		DS.B	1
FMXUserG:	DS.B	1
FMXWsM:		DS.B	1
FMXWsC:		DS.B	1
FMXMLT:		DC.B	1,2,4,6,8,10,12,14,16,18,20,20,24,24,30,30
FMXXO0:		DC.B	0,0,0,0		; gain index offsets by quarter:
FMXXOOld:	DC.B	3,8,16,63	; cross-fade, old table out,
FMXXONew:	DC.B	16,8,3,0	; new table in
FMXDrT:		DC.B	6,0,$10,$36	; (5.4) drums: channel, slot (1 = modulator,
		DC.B	7,1,$01,$37	; whose volume is the high nibble), key
		DC.B	7,0,$08,$37	; bit, volume register.
		DC.B	8,1,$04,$38
		DC.B	8,0,$02,$38
	EVEN
	IFD	MIX48
	CNOP	0,4
FMX48Dat:	INCBIN	"Sound/fmx48k.dat"	; (MIX48) the rate's rhythm rows
	ENDC
; --------------------------------
	SECTION	FMXB,BSS
; --------------------------------
FMXVolD:	DS.W	8*256		; (5.4) drums' first 8 steps (x2); the rest
FMXVol:		DS.W	64*256		; volume tables (gain index, sample)
FMXUser:	DS.B	8*256		; custom instrument tables
FMXLvTab:	DS.B	FMX_LVN*256	; (5.4) band-limited tables (FMXLevel),
FMXLvOwn:	DS.W	FMX_LVN		; whose each is, and
FMXLvDir:	DS.B	FMX_LVDSZ	; where each table and level is kept.
	IFD	MIX48
FMXMix:		DS.W	FMXMAXN+2	; (MIX48: any N to FMXMAXN)
	ELSE
FMXMix:		DS.W	320
	ENDC
FMXMix2H:	DS.W	6		; (5.4) the 2x mix's last 6 samples, then
FMXMix2:	DS.W	2*320		; the 2x mix (FMXPassH, FMXDown)
FMXCh:		DS.B	9*CH_SIZE
; (4.7) Sound mix (AmiMSX_Psx_v4.asm)
	CNOP	0,4
PsxR:		DS.B	16		; its copy of the PSG registers
PsxClk:		DS.L	1		; (6.3) the key click's level (0 or PSX_CLICK)
PsxCh:		DS.B	3*PX_SIZE	; tone channels
PsxNpos:	DS.L	1		; noise bit position, 18.14
PsxNdn:		DS.L	1		; noise bits a sample, 18.14
PsxEper:	DS.L	1		; envelope step period, 18.14
PsxEcnt:	DS.L	1
PsxT:		DS.L	1		; tone ticks a sample, 16.16
PsxXL:		DS.L	1		; high-pass: last input,
PsxXR:		DS.L	1
PsxYL:		DS.L	1		; output x 256
PsxYR:		DS.L	1
PsxBlk:		DS.L	1		; this frame's ring block offset
FMXRingR:	DS.L	1		; right side rings (high, low)
FMXRingRL:	DS.L	1
PsxEstep:	DS.W	1
PsxEatt:	DS.W	1
PsxEv:		DS.W	1		; envelope level this sample
PsxInvT:	DS.W	1		; 2^32 / T
PsxMxK:		DS.W	1		; automatic gain: step 0-16,
PsxMxN:		DS.W	1		; frames towards a step up
PsxRmpG:	DS.L	1		; (5.4) this frame's gain: start,
PsxRmpD:	DS.L	1		; step a sample (16.16),
PsxRmpT:	DS.L	1		; end,
PsxRmpN:	DS.W	1		; and samples to get there
PsxVP:		DS.W	1		; MSX frame lines (313/262)
PsgLogN:	DS.W	1		; bytes in PsgLog
PsgLog:		DS.B	8*(PSGLOGMAX+1)	; register, value, CurLine, cycles, sample
	IFD	MIX48
PsxBufL:	DS.W	FMXMAXN		; (MIX48: then the output words)
PsxBufR:	DS.W	FMXMAXN
	ELSE
PsxBufL:	DS.W	320
PsxBufR:	DS.W	320
	ENDC
PsxNoiseTab:	DS.B	16400		; the LFSR's bits (131071 + 32)
PsxPop:		DS.B	256		; ones in a byte
	IFD	TURBOR
PcmLog:		DS.B	8*(PCMLOGMAX+1)	; 0, value, CurLine, cycles, sample
	ENDC
; --------------------------------
	SECTION	FMXC,BSS_C
; --------------------------------
FMXBuf:		DS.B	FMXBUFSZ	; Paula channel 3 (two halves)
FMXBufLL:	DS.B	FMXBUFSZ	; (4.7) Sound mix: channel 0 (left, low),
FMXBufHR:	DS.B	FMXBUFSZ	; 2 (right, high, Stereo),
FMXBufLR:	DS.B	FMXBUFSZ	; 1 (right, low, Stereo)
	IFD	FMXREC
	IFD	MIX48
FMXRECOSZ=4194304		; (MIX48: N and N words a frame)
	ELSE
FMXRECOSZ=1048576
	ENDC
; --------------------------------
	SECTION	FMXR,BSS
; --------------------------------
FMXRecWP:	DS.L	1
FMXRecOP:	DS.L	1
FMXFrN:		DS.W	1
FMXRecIn:	DS.B	1
	EVEN
FMXRecInit:	DS.B	64
FMXRecW:	DS.B	65536
FMXRecWEnd:
FMXRecO:	DS.B	FMXRECOSZ
FMXRecOEnd:
	ENDC
	IFND	PSXRECSZ
PSXRECSZ=4194304		; (-DPSXRECSZ=n: a longer recording)
	ENDC
	IFD	PSXREC
	IFD	SCCMIX
SccRecP:	DS.L	1		; (SCCMIX check build) frames: FMXFrN.W,
SccRec:		DS.B	1048576		; N.W, 5 phases.L, registers 00h-AFh
SccRecEnd:
	ENDC
PsxRecInit:	DS.B	16		; (Sound mix check build) PSG registers,
PsxRecEP:	DS.L	1		; pointers,
PsxRecOP:	DS.L	1
PsxRecE:	DS.B	262144		; writes (frame.W, sample.W, reg, value, 0.W),
PsxRecEEnd:
PsxRecO:	DS.B	PSXRECSZ		; output (N.W, then FM, PSG, out words a side)
PsxRecOEnd:
	ENDC

	IFD	FMACC
; --------------------------------
	SECTION	FMAB,BSS		; (Accurate FM) AmiMSX_Fma_v6.asm
; --------------------------------
FmaSave:	DS.L	15
FmaTab:		DS.L	1		; the FIR table (0: none yet)
FmaS:		DS.L	1		; step, 16.16 chip samples an output
FmaP:		DS.L	1		; the next output's position in FmaBuf
FmaP0:		DS.L	1		; (this frame's, for the record)
FmaM:		DS.L	1		; chip samples this frame
FmaK:		DS.L	1		; chip samples made so far
FmaOut:		DS.L	1
FmaLp:		DS.L	1
FmaWrP:		DS.L	1
FmaClk:		DS.L	1
FmaT0:		DS.L	1
FmaLines:	DS.L	1		; (check build) lines the last frame took
FmaWrF:		DS.B	64		; register written since the chip's reset
FmaD2:		DS.L	1		; (FmaO7D: D2 kept)
FmaT:		DS.W	1		; taps
FmaLc:		DS.W	1
FmaVP:		DS.W	1
FmaLn:		DS.W	1
FmaFlags:	DS.W	1
FmaLogN:	DS.W	1		; bytes in FmaLog
FmaOn:		DS.B	1		; Accurate FM playing
FmaTabOK:	DS.B	1		; OpllInit's tables made
FmaTitled:	DS.B	1		; FmaTitle changed the window's title
	CNOP	0,4
FmaTitleBuf:	DS.B	160		; the window's title with "FM: Accurate"
FmaLog:		DS.B	8*(FMALOGMAX+1)	; register, value, CurLine, cycles, sample
FmaWr:		DS.L	FMALOGMAX+64	; the writes made (sample, register, value)
FmaWrEnd:
FmaBuf:		DS.W	FMAHIST+FMAMAXM	; history, then the frame's chip samples
FmaState:	DS.L	(OP_SIZE+3)/4	; the engine (Sound/opll.s)
	IFD	FMAREC
FmaRecP:	DS.L	1		; (check build) next byte of FmaRecB
FmaRecTl:	DS.L	2		; bytes, "FMAR" (perf.bin's last 8)
FmaRecB:		DS.B	FMARECSZ
FmaRecBEnd:
	ENDC
	ENDC

; --------------------------------
	SECTION	DBUFC,BSS_C		; (4.0) double-buffered SCREEN 4 (Dbuf)
; --------------------------------
	CNOP	0,8
SCREEN4D:	DS.B	(32*32*8*4)
	DS.B	12*8
	CNOP	0,8
SCREENB1:	DS.B	(212*32*4)
	CNOP	0,8
SCREENT1:	DS.B	(212*32*4)
	CNOP	0,8
DBCOP4LEN=((SALTO4+12-COPPER4)+1)&-2
DBMASLEN=((ScrModeCopp+8-MASTERCOPPER)+1)&-2
COPPER4D0:	DS.B	DBCOP4LEN
	CNOP	0,8
COPPER4D1:	DS.B	DBCOP4LEN
	CNOP	0,8
MASTERD0:	DS.B	DBMASLEN
	CNOP	0,8
MASTERD1:	DS.B	DBMASLEN

; --------------------------------
	SECTION	DBUFF,BSS
; --------------------------------
	CNOP	0,4
HudShadow1:	DS.B	(212*32*4)

; --------------------------------
	SECTION	HUDFAST,BSS		; (4.0) HUDSplit4: line build and SCREENB copy
; --------------------------------
	CNOP	0,8
HudLine:	DS.B	32*4
HudShadow:	DS.B	(212*32*4)
	IFND	NO_HUDKEY
HudKey:		DS.B	212*64		; (4.8) HUDSplit4's row keys, buffer 0
HudKey1:	DS.B	212*64		; and 1,
HudKV:		DS.B	212		; and their valid flags.
HudKV1:		DS.B	212
	ENDC
	IFND	NO_P8SKIP
P8Copy0:	DS.B	$10000		; (4.8) PasaPun8Bpl: bank 0 bytes converted,
P8Copy1:	DS.B	$10000		; bank 1,
P8Gen:		DS.B	4096		; and each block's stamp (by D5).
	ENDC

	IFD	PERF
; --------------------------------
	SECTION	DISPLOG,BSS		; (4.0) display timing log (PERF builds)
; --------------------------------
DispLast:	DS.L	1
DispN:		DS.L	1
DispLog:	DS.B	4096		; Amiga frames since the MSX frame before
DispLine:	DS.B	4096		; beam line / 2 when each frame ended
SprHwHdr:	DS.L	1		; (4.4) "SPRL" (set by PerfDump), then
DispTick:	DS.B	4096		; PerfTick (low byte) when each frame ended,
	IFD	LAGLOG
	CNOP	0,4
LagHdr:		DC.B	"LAGL"
LagN:		DC.L	0
LagT1N:		DC.L	0
LagRec:		DS.B	16*LAGRN
LagSum:		DS.L	LAGRN
LagT1Buf:	DS.B	12*64
LagEnd:
	ENDC
SprTick:	DS.B	4096		; and when its sprite pass ended (SPRLOG),
SprLine:	DS.B	4096		; with the beam line / 2.
AclN:		DS.L	1		; ActCopperLine runs, and those begun
AclLate:	DS.L	1		; with the beam inside the display.
	IFD	STATEDUMP
StDSv:		DS.L	3
StDumpN:	DS.L	1
StDump:		DS.B	4*STDSIZE
	ENDC
	IFD	VWLOG
VwlA0:		DS.L	1
VwlRet:		DS.L	1
VwlD0:		DS.L	1
VwlPtr:		DS.L	1		; (0 until the first write: set below)
VwlHdr:		DS.L	1		; "VWLG" (PerfDump)
VwlN:		DS.L	1
VwlBuf:		DS.B	8*16384
VwlEnd:
	ENDC
	IFD	BANDCHK
BcSv:		DS.L	3
BcSv2:		DS.L	3
BcA4:		DS.L	1
BcSum:		DS.L	1
BcSum0:		DS.L	1
BcBad:		DS.L	1
BcPtr:		DS.L	1
BcRing:		DS.B	4096
BcMk:		DS.B	1
BcFrz:		DS.B	1
BcFrzN:		DS.B	1
		DS.B	1
	ENDC
	ENDC

	IFD	R8SITE
; (turbo R) Otra's R800 costs (generated: tools/r8map.py) and the costs
; the sites read, set by R8CostSet.
	SECTION	R8OR,DATA
	INCLUDE	"r800cost.i"
R8NOT=R8NO
R8NHT=R8NH
	IFNE	R8NO-R8OGEN
	FAIL	r800cost.i does not match the Otra sites: run tools/r8map.py
	ENDC
	SECTION	R8C,BSS
R8CostO:	DS.W	R8NO
R8CostH:	DS.W	R8NH
	ENDC
	IFD	AHI
	INCLUDE	"AmiMSX_Ahi_v5.asm"	; (AHI step 2) the RTG AHI program's sound
	ENDC
	IFD	W60LOG
	INCLUDE	"AmiMSX_W60Log_v5.asm"	; (debug) the frame-end log
	ENDC

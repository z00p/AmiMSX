;	 --------------------------------------------
;	- Cartridge battery SRAM: ASCII8, ASCII16 (4.4) -
;	 --------------------------------------------
; (6.2) Its own file (it was in Main): OUTS must stay near MOUTC.

; (4.4) Cartridge SRAM: the ASCII8/ASCII16 SRAM types (openMSX ASCII8SRAM2/8,
; ASCII16SRAM2/8: RomAscii8_8, RomAscii16_2). Mapper3S/Mapper4S replace the
; Slot 1 tables when SramKind is set (SramLoad, from the ROM database).
; SramRaw holds the SRAM (2 or 8 KB, saved to <cartridge>.sram); SramView is
; a 16 KB page laid out as the ROM's ($80 after each 8 KB) with SramRaw
; mirrored in it, for the read pointers. ASCII16: bank value 10h selects it
; (page 1 read only, page 2 read and write). ASCII8: the bit above the 8 KB
; bank number (SramBit) selects it, writable at 8000h-BFFFh only. SramR:
; SRAM in 4000h, 6000h, 8000h, A000h.
; (6.2) With the SRAM in 8000h-BFFFh the page's write pointers are SramView
; too, so every kind of store lands in it (LDIR, PUSH, LD (nn),HL... are not
; hooked: only LD (HL),A, LD (HL),n and LD (nn),A used to reach the SRAM).
; 8 KB: each 8 KB half of a page is SramView's first 8 KB, no mirrors. 2 KB:
; the hooked writes (SramW8/SramWA) and the block copies (SrLDIR... below)
; keep the mirrors as well; after another store they differ until the menu.
; Back in the menu SramSync brings SramRaw up to date (AmiMSX_Saves_v4.asm).
	CNOP	0,8
Mapper3S:				; ASCII 1 + SRAM
	DC.L	OtraInstr,OtraInstr,OtraInstr,Asc16S
	DC.L	SramW8,SramWA,OtraInstr,OtraInstr
Mapper4S:				; ASCII 2 + SRAM
	DC.L	OtraInstr,OtraInstr,OtraInstr,Asc26S
	DC.L	SramW8,SramWA,OtraInstr,OtraInstr
Mapper3T:				; (6.2) ASCII 1 + 8 KB SRAM
	DC.L	OtraInstr,OtraInstr,OtraInstr,Asc16S
	DC.L	OtraInstr,OtraInstr,OtraInstr,OtraInstr
Mapper4T:				; (6.2) ASCII 2 + 8 KB SRAM
	DC.L	OtraInstr,OtraInstr,OtraInstr,Asc26S
	DC.L	OtraInstr,OtraInstr,OtraInstr,OtraInstr

; (6.2) SramWP2/SramWP3: the write pointer (D1) of 8000h-9FFFh / A000h-BFFFh
; of Slot 1: in its rows, and in the page if page 2 shows Slot 1 now (a write
; in page 1 can switch it while page 2 is RAM). D1 kept.
SramWP2:MACRO
	MOVE.L	D1,SLOTS+(32*1)+20(A3)
	BTST	#5,DA8(A3)
	BNE.S	\@N
	BTST	#4,DA8(A3)
	BEQ.S	\@N
	MOVE.L	D1,PagWrite+16(A3)
\@N:
	ENDM
SramWP3:MACRO
	MOVE.L	D1,SubSLOTS+(32*1)+20(A3)
	BTST	#5,DA8(A3)
	BNE.S	\@N
	BTST	#4,DA8(A3)
	BEQ.S	\@N
	MOVE.L	D1,PagWrite+20(A3)
\@N:
	ENDM
; (6.2) An 8 KB half reads SramView's first 8 KB: \1 its Z80 address, \2
; its slot row, \3 PagRead + this, \4 its Resta, \5 its Resta row.
SramHlf:MACRO
	MOVE.L	#SramView+$80-\1,D1
	MOVE.L	D1,PagRead+\3(A3)
	MOVE.L	D1,\2(A3)
	MOVE.W	D1,\4(A3)
	MOVE.W	D1,\5(A3)
	ADD.L	#\1+1,D1
	MOVE.L	D1,\4+Desbor+0(A3)
	ADD.L	#$1FFF,D1
	MOVE.L	D1,\4+Desbor+4(A3)
	ENDM

Asc26S:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1
	AND.W	#$1000,D1
	BNE	Asc26S2
	CMP.B	#$10,(A4)		; Page 1: SRAM, read only.
	SEQ	SramR+0
	SEQ	SramR+1
	BEQ.S	Asc26S1
	JMP	Asc26
Asc26S1:
	SUB.W	(A7),A5
	BTST	#1,SramKind
	BNE.S	Asc26S8
	MOVE.L	#SramView+$80-$4000,D1
	JMP	Asc26J
Asc26S8:SramHlf	$4000,SLOTS+(32*1)+8,8,Resta1+0,SLOTSR+(8*1)+2
	SramHlf	$6000,SubSLOTS+(32*1)+8,12,Resta1+8,SubSLOTSR+(8*1)+2
	BRA	SramPC
Asc26S2:CMP.B	#$10,(A4)		; Page 2: SRAM, read and write.
	SEQ	SramR+2
	SEQ	SramR+3
	BEQ.S	Asc26SW
	MOVE.L	#SCCKO-$8000,D1		; ROM: writes to the spare page again.
	SramWP2
	SramWP3
	JMP	KON18
Asc26SW:SUB.W	(A7),A5
	MOVE.L	#SramView+$80-$8000,D1
	SramWP2
	BTST	#1,SramKind
	BNE.S	Asc26SX
	ADD.L	#$80,D1
	SramWP3
	SUB.L	#$80,D1
	JMP	KON18J
Asc26SX:SUB.L	#$2000,D1
	SramWP3
	SramHlf	$8000,SLOTS+(32*1)+16,16,Resta2+0,SLOTSR+(8*1)+4
	SramHlf	$A000,SubSLOTS+(32*1)+16,20,Resta2+8,SubSLOTSR+(8*1)+4
SramPC:	MOVEQ	#0,D1
	MOVE.W	A5,D1
	CogePag	D1,A5
	Otra2

Asc16S:
	MOVE.L	A4,D1
	SUB.L	PagWrite+12(A3),D1
	LSR.W	#8,D1
	LSR.W	#3,D1
	AND.W	#3,D1			; 0-3: 4000h, 6000h, 8000h, A000h.
	MOVE.L	D3,SramSv		; (no stack: A7 is the Restas table)
	MOVE.B	SramBit,D3
	BTST	D3,(A4)
	MOVEM.L	SramSv,D3		; (MOVEM keeps the flags)
	SNE	(SramR.L,D1.W)
	BNE.S	Asc16SI
	SUBQ.W	#2,D1			; ROM: writes to the spare page again.
	BPL.S	Asc16SP
	JMP	Asc16
Asc16SP:TST.W	D1
	BNE.S	Asc16SO
	MOVE.L	#SCCKO-$8000,D1
	SramWP2
	JMP	Asc16
Asc16SO:MOVE.L	#SCCKO-$8000,D1
	SramWP3
	JMP	Asc16
Asc16SI:SUB.W	(A7),A5
	TST.W	D1
	BEQ.S	Asc16S0
	SUBQ.W	#1,D1
	BEQ.S	Asc16S1
	SUBQ.W	#1,D1
	BEQ.S	Asc16S2
	MOVE.L	#SramView+$80-$A000,D1
	SramWP3
	JMP	Pag3J
Asc16S0:MOVE.L	#SramView+$80-$4000,D1
	JMP	Pag0J
Asc16S1:MOVE.L	#SramView+$80-$6000,D1
	JMP	Pag1J
Asc16S2:MOVE.L	#SramView+$80-$8000,D1
	SramWP2
	JMP	Pag2J

SramW8:	TST.B	SramR+2
	BNE.S	SramW8a
	Otra2
SramW8a:MOVE.L	A4,D1
	SUB.L	PagWrite+16(A3),D1
	BRA.S	SramW
SramWA:	TST.B	SramR+3
	BNE.S	SramWAa
	Otra2
SramWAa:MOVE.L	A4,D1
	SUB.L	PagWrite+20(A3),D1
SramW:	MOVEM.L	D3-D5/A0,SramSv		; D1 = the Z80 address, (A4) = the byte.
	MOVE.B	(A4),D3
	MOVE.W	SramMask,D4
	AND.W	D1,D4			; Its SRAM offset.
	LEA	SramRaw,A0
	CMP.B	(A0,D4.W),D3
	BEQ.S	SramWm0
	MOVE.B	D3,(A0,D4.W)
	ST	SramDirty
SramWm0:				; (6.2) (a mirror may differ: see above)
	LEA	SramView+$80,A0
	MOVE.W	D4,D5			; Every mirror in the page (16 KB for
SramWm:	MOVE.W	D5,D1			; ASCII16, 8 KB for ASCII8).
	CMP.W	#$2000,D1
	BCS.S	SramW1
	ADD.W	#$80,D1
SramW1:	MOVE.B	D3,(A0,D1.W)
	ADD.W	SramSize,D5
	CMP.W	SramSpan,D5
	BCS.S	SramWm
	MOVEM.L	SramSv,D3-D5/A0
	MOVEQ	#0,D1
	Otra2

; (6.2) LDI, LDD, LDIR, LDDR with a 2 KB SRAM cartridge in Slot 1 (SrBlkOn
; puts them in INSED): a byte stored in the SRAM goes to all its mirrors, a
; step at a time as on the MSX. Deep Dungeon clears A000h-A9FFh with LDIR and
; then copies its save to A000h with another: the zeros left in the mirror at
; A800h went over the save in SramSync. Anywhere else: the usual handler.

; SrInV: D1 = the store's host address (A4) - SramView; carry clear if it is
; not in the page.
SrInV:	MACRO
	CogePagE D6,A4
	MOVE.L	A4,D1
	SUB.L	#SramView,D1
	CMP.L	#$4180,D1
	ENDM
; SrStep: (HL) to (DE) in every mirror, HL, DE \1 1, BC - 1 (its Z). D1, D2,
; A4 (D2 bits 8-15 and D1's high word stay zero).
SrStep:	MACRO
	CogePag	D4,A4
	MOVE.B	(A4),D2
	MOVEQ	#0,D1
	MOVE.W	SramMask,D1
	AND.W	D6,D1			; Its SRAM offset.
	LEA	SramRaw,A4
	CMP.B	(A4,D1.W),D2
	BEQ.S	\@s
	MOVE.B	D2,(A4,D1.W)
	ST	SramDirty
\@s:	LEA	SramView+$80,A4		; (both 8 KB halves: ASCII8 shows only
\@m:	MOVE.B	D2,(A4,D1.W)		; the first)
	MOVE.B	D2,($2080,A4,D1.W)
	ADD.W	SramSize,D1
	CMP.W	#$2000,D1
	BCS.S	\@m
	\1.W	#1,D4
	\1.W	#1,D6
	SUBQ.W	#1,D5
	ENDM

	CNOP	0,4
SrLDI:	SrInV
	BCC	SrLDIx
	SrStep	ADDQ
	OtraV	16
SrLDIx:	MOVEQ	#0,D1
	JMP	LDI
	CNOP	0,4
SrLDD:	SrInV
	BCC	SrLDDx
	SrStep	SUBQ
	OtraV	16
SrLDDx:	MOVEQ	#0,D1
	JMP	LDD

; (the cycles: as LDIR's, a step 23, the last 18, a line end between steps)
	CNOP	0,4
SrLDIR:	SrInV
	BCC	SrLIRx
SrLIR1:	SrStep	ADDQ
	BEQ	SrLIRF
	BLKSTEP	SrLIR2,SrLIRY,7
SrLIRY:	OR.B	#$02,D3			; P/V: BC != 0
	BLKYLD
SrLIR2:	SrInV				; (DE may have left the SRAM: the ED again)
	BCS	SrLIR1
	MOVEQ	#0,D1
	OR.B	#$02,D3
	BLKREF
SrLIRF:	AND.B	#$FD,D3			; P/V: BC = 0
	Otra	16,7
SrLIRx:	MOVEQ	#0,D1
	JMP	LDIR

	CNOP	0,4
SrLDDR:	SrInV
	BCC	SrLDRx
SrLDR1:	SrStep	SUBQ
	BEQ	SrLDRF
	BLKSTEP	SrLDR2,SrLDRY,7
SrLDRY:	OR.B	#$02,D3			; P/V: BC != 0
	BLKYLD
SrLDR2:	SrInV				; (DE may have left the SRAM: the ED again)
	BCS	SrLDR1
	MOVEQ	#0,D1
	OR.B	#$02,D3
	BLKREF
SrLDRF:	AND.B	#$FD,D3			; P/V: BC = 0
	Otra	16,7
SrLDRx:	MOVEQ	#0,D1
	JMP	LDDR

; SrBlkOn: the block copies for the cartridges in INSED: 2 KB SRAM in Slot 1
; (SramKind), a Konami SCC in either slot (6.3: its hooks in 8000h-9FFFh,
; $660/$680(A3)), else the usual ones.
SrBlkOn:
	MOVEM.L	D0/A0-A1,-(SP)
	LEA	SrBlkT,A0
	MOVE.B	SramKind,D0
	AND.B	#3,D0
	CMP.B	#1,D0			; 2 KB
	BEQ.S	SrBlk1
	LEA	SrBlkT+32,A0
	MOVE.L	REGS+$660+16,D0
	CMP.L	#SCC18,D0
	BEQ.S	SrBlk1
	CMP.L	#SCC28,D0
	BEQ.S	SrBlk1
	MOVE.L	REGS+$680+16,D0
	CMP.L	#SCC18b,D0
	BEQ.S	SrBlk1
	CMP.L	#SCC28b,D0
	BEQ.S	SrBlk1
	LEA	SrBlkT+16,A0
SrBlk1:	LEA	INSED,A1
	MOVE.L	(A0)+,$A0*4(A1)
	MOVE.L	(A0)+,$A8*4(A1)
	MOVE.L	(A0)+,$B0*4(A1)
	MOVE.L	(A0)+,$B8*4(A1)
	MOVEM.L	(SP)+,D0/A0-A1
	RTS
SrBlkT:	DC.L	SrLDI,SrLDD,SrLDIR,SrLDDR
	DC.L	LDI,LDD,LDIR,LDDR
	DC.L	SccLDI,SccLDD,SccLDIR,SccLDDR

SramSv:		DS.L	4
SramR:		DC.B	0,0,0,0		; SRAM in 4000h, 6000h, 8000h, A000h
SramKind:	DC.B	0		; 0: none; bits 0-1 size (1: 2 KB, 2: 8 KB), bit 2 ASCII16
SramBit:	DC.B	0		; ASCII8: the bank bit that selects it
SramDirty:	DC.B	0		; changed since the last save
	EVEN
SramMask:	DC.W	0		; size - 1
SramSize:	DC.W	0
SramSpan:	DC.W	0		; the mirrored page: $4000 (ASCII16), $2000
	CNOP	0,8

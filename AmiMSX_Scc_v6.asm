;	 ----------------------------------
;	- Konami SCC: reading it back (6.3) -
;	 ----------------------------------
; Bank 3Fh in 9000h of a Konami SCC cartridge puts the SCC at 9800h-9FFFh
; (openMSX RomKonamiSCC, SCC.cc: 98xxh repeated 8 times): xx00h-xx7Fh read
; its wave memory, xx80h-xxFFh (periods, volumes, enable: write only) FFh.
; Before 6.3 those reads gave the ROM bank. Bun Ga Rua stops its music with
; LD (9800h),0 and LDIR 9800h -> 9801h: on the MSX that is a flat wave, here
; it copied ROM into the waves and periods (a 72.7 Hz drone until the next
; tune).
; The writes have always gone to SCCKO, the spare page of 8000h-BFFFh, where
; the sound code reads the SCC (SCCKO+$1800). So with bank 3Fh in, the read
; page is SCCKO as well: the waves are live for every kind of read, at no
; cost. The bank's 8000h-97FFh is copied in below them, once a bank (SccSrc:
; the read pointer it came from); a store there puts the ROM's byte back.
; Not modelled: a plain read of 9880h-988Fh gives the value last written, not
; FFh (LDI, LDD, LDIR, LDDR do give FFh: SccLDI... below); writes to the
; mirrors 9900h-9FFFh, and with the SCC switched out; two SCC cartridges at
; once share the one SCC, as before.

SCCRP=SCCKO-$8000		; the page's pointer, write and (SCC in) read

; SccCpy: 8000h-97FFh of the bank with read pointer D1 into SCCKO, the rest
; of the registers' 256 bytes and the mirrors FFh. No stack. D1 kept.
SccCpy:	MACRO
	MOVEM.L	D0/A0-A1,SccSv
	MOVE.L	D1,SccSrc
	MOVE.L	D1,A0
	ADD.L	#$8000,A0
	LEA	SCCKO,A1
	MOVE.W	#$1800/16-1,D0
\@c:	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	MOVE.L	(A0)+,(A1)+
	DBF	D0,\@c
	LEA	SCCKO+$1890,A1
	MOVE.W	#($2000-$1890)/4-1,D0
\@f:	MOVE.L	#-1,(A1)+
	DBF	D0,\@f
	MOVEM.L	SccSv,D0/A0-A1
	ENDM

; SccSel: a bank number at (A4) for 8000h-9FFFh, D1 = its read pointer: the
; ROM's, or SCCRP for the SCC. Uses A4.
SccSel:	MACRO
	MOVE.L	D1,SccNew
	MOVE.B	(A4),SccVal
	MOVE.L	SccSrc,D1		; The copy's own byte back (the bank
	BEQ.S	\@n			; number went over it).
	SUB.L	#SCCRP,D1
	MOVE.B	(A4,D1.L),(A4)
\@n:	MOVEQ	#$3F,D1
	AND.B	SccVal,D1
	CMP.B	#$3F,D1
	BEQ.S	\@s
	MOVE.L	SccNew,D1
	BRA.S	\@x
\@s:	MOVE.L	SccNew,D1
	CMP.L	SccSrc,D1
	BEQ.S	\@m
	SccCpy
\@m:	MOVE.L	#SCCRP,D1
\@x:
	ENDM

; SccPon: power on, or another cartridge in Slot 1: no copy (another ROM may
; come), the waves FFh (as openMSX). Real stack here.
SccPon:	MOVEM.L	D0/A0,-(SP)
	CLR.L	SccSrc
	LEA	SCCKO+$1800,A0
	MOVEQ	#$80/4-1,D0
SccPo1:	MOVE.L	#-1,(A0)+
	DBF	D0,SccPo1
	MOVEM.L	(SP)+,D0/A0
	RTS

	CNOP	0,8
Pag2SC:	SUB.W	(A7),A5			; Slot 1 (as Pag2S1)
	BankNum	MaskROM,NumROM
	MULU	#$2080,D1
	ADD.L	MapROMBase1(A3),D1
	SUB.L	#$8000,D1
	SccSel
	JMP	Pag2J
	CNOP	0,8
Pag2SCb:SUB.W	(A7),A5			; Slot 2 (as Pag2S1b)
	BankNum	MaskROM3,NumROM3
	MULU	#$2080,D1
	ADD.L	MapROMBase2(A3),D1
	SUB.L	#$8000,D1
	SccSel
	JMP	Pag2Jb

; SccStr: another hooked store in 8000h-9FFFh ((A4), the write page SCCKO):
; in 8000h-97FFh it is ROM, so the copy's byte goes back. Uses D1.
	CNOP	0,8
SccStr:	MOVE.L	A4,D1
	SUB.L	#SCCKO,D1
	CMP.L	#$1800,D1
	BCC.S	SccStX
	MOVE.L	SccSrc,D1
	BEQ.S	SccStX
	SUB.L	#SCCRP,D1
	MOVE.B	(A4,D1.L),(A4)
SccStX:	MOVEQ	#0,D1
	Otra2

; SccEra: the flash chip erased a sector (FlashS5): the copy again. Uses D1,
; D4 (saved by FlashW).
SccEra:	MOVE.L	SccSrc,D4
	BEQ.S	SccErX
	MOVE.L	D1,SccNew
	MOVE.L	D4,D1
	SccCpy
	MOVE.L	SccNew,D1
SccErX:	JMP	FlashRs

; LDI, LDD, LDIR, LDDR with an SCC cartridge (SrBlkOn puts them in INSED):
; from the SCC a step at a time, waves and FFh as the chip gives them. From
; anywhere else the usual handler.

; SccInV: D1 = (HL)'s host address (A4) - 9800h's; carry clear if it is not
; in the SCC.
SccInV:	MACRO
	CogePag	D4,A4
	MOVE.L	A4,D1
	SUB.L	#SCCKO+$1800,D1
	CMP.L	#$800,D1
	ENDM
; SccStep: (HL) to (DE), HL, DE \1 1, BC - 1 (its Z). D1, D2, A4 (D2 bits
; 8-15 and D1's high word stay zero).
SccStep:MACRO
	TST.B	D1
	BMI.S	\@f
	AND.W	#$7F,D1
	LEA	SCCKO+$1800,A4
	MOVE.B	(A4,D1.W),D2
	BRA.S	\@w
\@f:	MOVE.B	#$FF,D2
	MOVEQ	#0,D1
\@w:	CogePagE D6,A4
	MOVE.B	D2,(A4)
	\1.W	#1,D4
	\1.W	#1,D6
	SUBQ.W	#1,D5
	ENDM

	CNOP	0,4
SccLDI:	SccInV
	BCC	SccLIx
	SccStep	ADDQ
	OtraV	16
SccLIx:	MOVEQ	#0,D1
	JMP	LDI
	CNOP	0,4
SccLDD:	SccInV
	BCC	SccLDx
	SccStep	SUBQ
	OtraV	16
SccLDx:	MOVEQ	#0,D1
	JMP	LDD

; (the cycles: as SrLDIR's)
	CNOP	0,4
SccLDIR:SccInV
	BCC	SccIRx
SccIR1:	SccStep	ADDQ
	BEQ	SccIRF
	BLKSTEP	SccIR2,SccIRY,7
SccIRY:	OR.B	#$02,D3			; P/V: BC != 0
	BLKYLD
SccIR2:	SccInV				; (HL may have left the SCC: the ED again)
	BCS	SccIR1
	MOVEQ	#0,D1
	OR.B	#$02,D3
	BLKREF
SccIRF:	AND.B	#$FD,D3			; P/V: BC = 0
	Otra	16,7
SccIRx:	MOVEQ	#0,D1
	JMP	LDIR

	CNOP	0,4
SccLDDR:SccInV
	BCC	SccDRx
SccDR1:	SccStep	SUBQ
	BEQ	SccDRF
	BLKSTEP	SccDR2,SccDRY,7
SccDRY:	OR.B	#$02,D3			; P/V: BC != 0
	BLKYLD
SccDR2:	SccInV				; (HL may have left the SCC: the ED again)
	BCS	SccDR1
	MOVEQ	#0,D1
	OR.B	#$02,D3
	BLKREF
SccDRF:	AND.B	#$FD,D3			; P/V: BC = 0
	Otra	16,7
SccDRx:	MOVEQ	#0,D1
	JMP	LDDR

	CNOP	0,4
SccSrc:	DC.L	0		; the bank in SCCKO: its read pointer (0: none)
SccNew:	DC.L	0
SccSv:	DS.L	3
SccVal:	DC.B	0
	EVEN
	CNOP	0,8

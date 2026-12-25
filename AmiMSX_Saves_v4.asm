;	 ------------------------------------------------------
;	- Saving flash cartridges and drive B (4.0) -
;	 ------------------------------------------------------
;
; Flash Konami SCC cartridges (Pampas & Selene): the emulation marks the
; 64 KB sectors a game erases or programs (FlSect, a bit per sector, and
; FlDirty). Back in the menu, FlashSave writes those sectors to
; "<cartridge>.flash" next to the ROM (the ROM file is never changed);
; inserting the cartridge in Slot 1 again (FlashLoad) reads them back in.
; File: "AMXF", count.W, 0.W, then per sector: number.W, 0.W, 64 KB.
; (5.3) ASCII16-X cartridges (Illusion City, 4 MB) save the same way: their
; flash chip (AxFlash, AmiMSX_Asx_v5.asm) marks FlSect too; (5.4) 128 sectors
; of 64 KB cover the chip's 8 MB.
;
; Drive B's virtual disk: written back to its image file when a game has
; written to it, on the way back to the menu (as a real disk keeps what was
; written to it). Drive A keeps its own rules (MVD: the quit requester).

	CNOP	0,4
FlashLoad:				; (InsertSl1, after the load)
	MOVEM.L	D0-D7/A0-A6,-(SP)
	CLR.L	FlSect
	CLR.L	FlSect+4
	CLR.L	FlSect+8		; (5.4) 128 sectors, 8 MB
	CLR.L	FlSect+12
	SF	FlDirty
	CLR.B	CartPathS1
	TST.B	CartLoadOK
	BEQ	FlLdX
	LEA	FILENOM,A0		; The cartridge's file, for FlashSave.
	LEA	CartPathS1,A1
	MOVE.W	#250-1,D0
FlLdCp:	MOVE.B	(A0)+,(A1)+
	DBEQ	D0,FlLdCp
	CLR.B	(A1)
	MOVE.W	PagCartS1,D0		; Flash cartridges only (over 512 KB:
					; Konami SCC flash, (5.3) ASCII16-X).
	ADD.W	D0,D0
	MOVE.W	D0,FlBanks
	CMP.W	#64,D0
	BLS	FlLdX
	BSR	FlName
	MOVE.L	#FlNameBuf,D1
	MOVE.L	#$3ED,D2
	JSR	OPENFILE
	BEQ	FlLdX
	MOVE.L	#FlHdr,D2
	MOVEQ	#8,D3
	JSR	READFILE
	BNE	FlLdC
	CMP.L	#"AMXF",FlHdr
	BNE	FlLdC
	MOVE.W	FlHdr+4,D7		; sectors
	BRA	FlLdS2
FlLdS1:	MOVE.L	#FlHdr,D2
	MOVEQ	#4,D3
	JSR	READFILE
	BNE	FlLdC
	MOVEQ	#0,D6
	MOVE.W	FlHdr,D6		; sector
	MOVE.W	D6,D0
	ADDQ.W	#1,D0
	LSL.W	#3,D0
	CMP.W	FlBanks,D0
	BHI	FlLdC
	MOVEQ	#0,D5			; bank of the sector
FlLdB:	MOVE.L	D6,D0
	LSL.L	#3,D0
	ADD.L	D5,D0
	MULU.L	#$2080,D0
	ADD.L	DirCartS1,D0
	ADD.L	#$80,D0
	MOVE.L	D0,D2
	MOVE.L	#$2000,D3
	JSR	READFILE
	BNE	FlLdC
	ADDQ.W	#1,D5
	CMP.W	#8,D5
	BNE.S	FlLdB
	BFSET	FlSect{D6:1}		; (saved again with later changes)
FlLdS2:	DBF	D7,FlLdS1
FlLdC:	JSR	CLOSEFILE
FlLdX:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

	CNOP	0,4
FlashSave:				; (back from the emulation)
	TST.B	FlDirty
	BEQ	FlSvR
	TST.B	CartPathS1
	BEQ	FlSvR
	TST.L	DirCartS1		; (6.2) ejected with a save still unwritten
	BEQ	FlSvR
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	FlDirty
	MOVEQ	#0,D6			; Count the marked sectors.
	MOVEQ	#0,D7
FlSvC:	BFTST	FlSect{D6:1}
	BEQ.S	FlSvC1
	ADDQ.W	#1,D7
FlSvC1:	ADDQ.W	#1,D6
	CMP.W	#128,D6		; (5.4) 8 MB
	BNE.S	FlSvC
	TST.W	D7
	BEQ	FlSvX
	BSR	FlName
	MOVE.L	#FlNameBuf,D1
	MOVE.L	D7,D3			; 8 + 64 KB + 4 a sector
	MULU.L	#$10004,D3
	ADDQ.L	#8,D3
	BSR	SvOpen
	BEQ	FlSvE
	MOVE.L	#"AMXF",FlHdr
	MOVE.W	D7,FlHdr+4
	CLR.W	FlHdr+6
	MOVE.L	#FlHdr,D2
	MOVEQ	#8,D3
	JSR	WRITEFILE
	BNE	FlSvE
	MOVEQ	#0,D6
FlSvS:	BFTST	FlSect{D6:1}
	BEQ.S	FlSvS2
	MOVE.W	D6,FlHdr
	CLR.W	FlHdr+2
	MOVE.L	#FlHdr,D2
	MOVEQ	#4,D3
	JSR	WRITEFILE
	BNE.S	FlSvE
	MOVEQ	#0,D5
FlSvB:	MOVE.L	D6,D0
	LSL.L	#3,D0
	ADD.L	D5,D0
	MULU.L	#$2080,D0
	ADD.L	DirCartS1,D0
	ADD.L	#$80,D0
	MOVE.L	D0,D2
	MOVE.L	#$2000,D3
	JSR	WRITEFILE
	BNE.S	FlSvE
	ADDQ.W	#1,D5
	CMP.W	#8,D5
	BNE.S	FlSvB
FlSvS2:	ADDQ.W	#1,D6
	CMP.W	#128,D6
	BNE	FlSvS
	JSR	CLOSEFILE
FlSvX:	MOVEM.L	(SP)+,D0-D7/A0-A6
FlSvR:	RTS
FlSvE:	JSR	CLOSEFILE		; (6.2) not written: tried again on the
	ST	FlDirty			; next way back to the menu.
	BSET	#0,SvErrs
	BRA.S	FlSvX

; (6.2) SvOpen: D1 = the save file's name, D3 = the bytes to come: opened for
; writing, Z if it can't be. A file that is there already is written over in
; place, not emptied first: it needs no new room, so a full disk can't cost
; the save it holds. New, longer than D3 or empty: MODE_NEWFILE. A file
; protected against writing is an error (writing in place needn't check it).
SvOpen:	MOVE.L	D1,SvName
	MOVE.L	D3,-(SP)
	JSR	LONGFILE		; (0: no such file)
	MOVE.L	(SP)+,D3
	TST.L	D0
	BEQ.S	SvOpNew
	BTST	#2,EXAMINE+$77		; fib_Protection, FIBB_WRITE
	BNE.S	SvOpNo
	CMP.L	D3,D0
	BHI.S	SvOpNew
	MOVE.L	SvName,D1
	MOVE.L	#$3ED,D2
	JMP	OPENFILE
SvOpNew:MOVE.L	SvName,D1
	MOVE.L	#$3EE,D2
	JMP	OPENFILE
SvOpNo:	MOVEQ	#0,D0
	RTS

; (6.2) SaveReport: back in the menu, a message for each save that failed.
SaveReport:
	BCLR	#0,SvErrs
	BEQ.S	SvRp1
	LEA	TSvCart,A0
	JSR	IMPERROR
SvRp1:	BCLR	#1,SvErrs
	BEQ.S	SvRp2
	LEA	TSvPac,A0
	JSR	IMPERROR
SvRp2:	BCLR	#2,SvErrs
	BEQ.S	SvRp3
	LEA	TSvDskB,A0
	JSR	IMPERROR
SvRp3:	RTS

; FlNameBuf = CartPathS1 + ".flash"
FlName:	LEA	CartPathS1,A0
	LEA	FlNameBuf,A1
FlNm1:	MOVE.B	(A0)+,(A1)+
	BNE.S	FlNm1
	SUBQ.L	#1,A1
	LEA	FlExt,A0
FlNm2:	MOVE.B	(A0)+,(A1)+
	BNE.S	FlNm2
	RTS

; Cartridge SRAM (4.4): ASCII8/ASCII16 SRAM cartridges (the ROM database's
; flags, RomDbSram) keep it in "<cartridge>.sram" next to the ROM: the raw
; 2 or 8 KB, as openMSX's .SRAM files. Read when the cartridge goes in Slot 1
; (blank: FFh), written back in the menu when a game has changed it.
	CNOP	0,4
SramLoad:				; (InsertSl1, after FlashLoad)
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	SramDirty
	CLR.B	SramKind
	TST.B	CartLoadOK
	BEQ	SrLdX
	TST.B	CartPathS1
	BEQ	SrLdX
	MOVE.B	RomDbSram,D0
	MOVEQ	#3,D1
	AND.B	D0,D1
	MOVE.W	#$800,D2		; 1: 2 KB
	CMP.B	#1,D1
	BEQ.S	SrLdSz
	MOVE.W	#$2000,D2		; 2: 8 KB
	CMP.B	#2,D1
	BNE	SrLdX
SrLdSz:	MOVE.W	D2,SramSize
	SUBQ.W	#1,D2
	MOVE.W	D2,SramMask
	MOVE.W	#$4000,SramSpan		; ASCII16: a 16 KB page,
	BTST	#2,D0
	BNE.S	SrLdOk
	MOVE.W	#$2000,SramSpan		; ASCII8: 8 KB, and the bit above the
	MOVE.W	PagCartS1,D1		; 8 KB bank number selects it.
	ADD.W	D1,D1
	SUBQ.W	#1,D1
	MOVEQ	#0,D3
SrLdB:	TST.W	D1
	BEQ.S	SrLdB2
	LSR.W	#1,D1
	ADDQ.W	#1,D3
	BRA.S	SrLdB
SrLdB2:	CMP.W	#7,D3
	BHI	SrLdX
	MOVE.B	D3,SramBit
SrLdOk:	AND.B	#7,D0
	MOVE.B	D0,SramKind
	LEA	SramRaw,A0		; Blank, then the file if there is one.
	MOVE.W	#$2000/4-1,D1
SrLdF:	MOVE.L	#-1,(A0)+
	DBF	D1,SrLdF
	BSR	SrName
	MOVE.L	#FlNameBuf,D1
	MOVE.L	#$3ED,D2
	JSR	OPENFILE
	BEQ.S	SrLdV
	MOVE.L	#SramRaw,D2
	MOVEQ	#0,D3
	MOVE.W	SramSize,D3
	JSR	READFILE
	JSR	CLOSEFILE
SrLdV:	LEA	SramView+$80,A1		; The page: SramRaw mirrored.
	LEA	SramRaw,A0
	MOVEQ	#0,D1
SrLdV1:	MOVE.W	D1,D2
	AND.W	SramMask,D2
	MOVE.B	(A0,D2.W),D3
	MOVE.W	D1,D2
	CMP.W	#$2000,D2
	BCS.S	SrLdV2
	ADD.W	#$80,D2
SrLdV2:	MOVE.B	D3,(A1,D2.W)
	ADDQ.W	#1,D1
	CMP.W	#$4000,D1
	BCS.S	SrLdV1
SrLdX:	JSR	SrBlkOn			; (6.2) 2 KB: LDIR... keep the mirrors.
	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS

	CNOP	0,4
SramSave:				; (back from the emulation)
	TST.B	SramKind
	BEQ.S	SrSvR
	BSR	SramSync
	TST.B	SramDirty
	BEQ.S	SrSvR
	TST.B	CartPathS1
	BEQ.S	SrSvR
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	SramDirty
	BSR	SrName
	MOVE.L	#FlNameBuf,D1
	MOVEQ	#0,D3
	MOVE.W	SramSize,D3
	BSR	SvOpen
	BEQ.S	SrSvE
	MOVE.L	#SramRaw,D2
	JSR	WRITEFILE
	BNE.S	SrSvE
	JSR	CLOSEFILE
SrSvX:	MOVEM.L	(SP)+,D0-D7/A0-A6
SrSvR:	RTS
SrSvE:	JSR	CLOSEFILE		; (6.2) as FlSvE
	ST	SramDirty
	BSET	#0,SvErrs
	BRA.S	SrSvX

; (6.2) SramSync: what the game stored in SramView goes to SramRaw, SramDirty
; set if it changed. 8 KB: SramView's first 8 KB. 2 KB: each byte's mirrors:
; one that isn't SramRaw's byte is newer; then all of them get it.
	CNOP	0,4
SramSync:
	MOVEM.L	D0-D5/A0-A1,-(SP)
	LEA	SramView+$80,A0
	LEA	SramRaw,A1
	BTST	#1,SramKind
	BEQ.S	SrSy2
	MOVE.W	#$2000/4-1,D0
SrSy1:	MOVE.L	(A0)+,D1
	CMP.L	(A1)+,D1
	BEQ.S	SrSy1N
	MOVE.L	D1,-4(A1)
	ST	SramDirty
SrSy1N:	DBF	D0,SrSy1
	BRA.S	SrSyX
SrSy2:	MOVEQ	#0,D0			; D0 = the SRAM offset
SrSy3:	MOVE.B	(A1,D0.W),D2
	MOVE.B	D2,D3
	MOVE.W	D0,D4
SrSy4:	MOVE.W	D4,D5
	CMP.W	#$2000,D5
	BCS.S	SrSy5
	ADD.W	#$80,D5
SrSy5:	CMP.B	(A0,D5.W),D2
	BEQ.S	SrSy6
	MOVE.B	(A0,D5.W),D3
SrSy6:	ADD.W	SramSize,D4
	CMP.W	SramSpan,D4
	BCS.S	SrSy4
	CMP.B	D2,D3
	BEQ.S	SrSy9
	MOVE.B	D3,(A1,D0.W)
	ST	SramDirty
	MOVE.W	D0,D4
SrSy7:	MOVE.W	D4,D5
	CMP.W	#$2000,D5
	BCS.S	SrSy8
	ADD.W	#$80,D5
SrSy8:	MOVE.B	D3,(A0,D5.W)
	ADD.W	SramSize,D4
	CMP.W	SramSpan,D4
	BCS.S	SrSy7
SrSy9:	ADDQ.W	#1,D0
	CMP.W	SramSize,D0
	BCS.S	SrSy3
SrSyX:	MOVEM.L	(SP)+,D0-D5/A0-A1
	RTS

; FlNameBuf = CartPathS1 + ".sram"
SrName:	LEA	CartPathS1,A0
	LEA	FlNameBuf,A1
SrNm1:	MOVE.B	(A0)+,(A1)+
	BNE.S	SrNm1
	SUBQ.L	#1,A1
	LEA	SrExt,A0
SrNm2:	MOVE.B	(A0)+,(A1)+
	BNE.S	SrNm2
	RTS

	CNOP	0,4
DiskBSave:				; (back from the emulation)
	TST.B	DskDirtyB
	BEQ.S	DkBSvR
	TST.L	DIRFILEB
	BEQ.S	DkBSvR
	TST.B	DISKBNOM
	BEQ.S	DkBSvR
	MOVEM.L	D0-D7/A0-A6,-(SP)
	SF	DskDirtyB
	MOVE.L	#DISKBNOM,D1
	MOVE.L	DskBSize,D3
	BSR	SvOpen
	BEQ.S	DkBSvE
	MOVE.L	DIRFILEB,D2
	JSR	WRITEFILE
	BNE.S	DkBSvE
	JSR	CLOSEFILE
DkBSvX:	MOVEM.L	(SP)+,D0-D7/A0-A6
DkBSvR:	RTS
DkBSvE:	JSR	CLOSEFILE		; (6.2) as FlSvE
	ST	DskDirtyB
	BSET	#2,SvErrs
	BRA.S	DkBSvX

	IFND	NO_PACSRAM
; FM-PAC SRAM (5.3): the battery SRAM of the FM-PAC that Sound PSG+FM puts in
; Slot 1 (AmiMSX_Pac_v5.asm). One for the program, as on a real machine:
; PROGDIR:FMPAC.PAC, openMSX's fmpac.pac (and the MSX tools' .PAC) format:
; "PAC2 BACKUP DATA", then the 8190 bytes at 4000h-5FFDh. Read once at start
; (no file: FFh; a file without the header is taken as the raw bytes),
; written back in the menu when the SRAM differs from what the file holds.
	CNOP	0,4
PacLoad:				; (LoadROMs, once)
	TST.B	PacTried
	BNE	PcLdR
	ST	PacTried
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	PacSram,A0		; Blank, then the file if there is one.
	MOVE.W	#$2000/4-1,D1
PcLdF:	MOVE.L	#-1,(A0)+
	DBF	D1,PcLdF
	MOVE.L	#PacName,D1
	MOVE.L	#$3ED,D2
	JSR	OPENFILE
	BEQ.S	PcLdS
	MOVE.L	#PacHdBuf,D2
	MOVEQ	#16,D3
	JSR	READFILE
	BNE.S	PcLdC			; (shorter than the header: blank)
	LEA	PacHdBuf,A0
	LEA	PacHdr,A1
	MOVEQ	#16-1,D1
PcLdH:	CMPM.B	(A0)+,(A1)+
	DBNE	D1,PcLdH
	BNE.S	PcLdW
	MOVE.L	#PacSram,D2		; The header: the SRAM after it.
	MOVE.L	#PACSZ,D3
	JSR	READFILE
	BRA.S	PcLdC
PcLdW:	LEA	PacHdBuf,A0		; No header: raw, from its first byte.
	LEA	PacSram,A1
	MOVEQ	#16-1,D1
PcLdW1:	MOVE.B	(A0)+,(A1)+
	DBF	D1,PcLdW1
	MOVE.L	#PacSram+16,D2
	MOVE.L	#PACSZ-16,D3
	JSR	READFILE
PcLdC:	JSR	CLOSEFILE
PcLdS:	BSR	PacKeep
	MOVEM.L	(SP)+,D0-D7/A0-A6
PcLdR:	RTS

	CNOP	0,4
PacSave:				; (back from the emulation)
	MOVEM.L	D0-D7/A0-A6,-(SP)
	LEA	PacSram,A0		; Changed since the file?
	LEA	PacSaved,A1
	MOVE.W	#PACSZ-1,D0
PcSvM:	CMPM.B	(A0)+,(A1)+
	DBNE	D0,PcSvM
	BEQ.S	PcSvX
	MOVE.L	#PacName,D1
	MOVE.L	#PACSZ+16,D3
	BSR	SvOpen
	BEQ.S	PcSvE
	MOVE.L	#PacHdr,D2
	MOVEQ	#16,D3
	JSR	WRITEFILE
	BNE.S	PcSvE
	MOVE.L	#PacSram,D2
	MOVE.L	#PACSZ,D3
	JSR	WRITEFILE
	BNE.S	PcSvE
	BSR	PacKeep
	JSR	CLOSEFILE
PcSvX:	MOVEM.L	(SP)+,D0-D7/A0-A6
	RTS
PcSvE:	JSR	CLOSEFILE		; (6.2) (PacSaved still differs: tried
	BSET	#1,SvErrs		; again next time)
	BRA.S	PcSvX

; PacSaved = PacSram (what the file holds).
PacKeep:LEA	PacSram,A0
	LEA	PacSaved,A1
	MOVE.W	#PACSZ-1,D0
PcKp1:	MOVE.B	(A0)+,(A1)+
	DBF	D0,PcKp1
	RTS

PACSZ	EQU	$1FFE			; 4000h-5FFDh
PacName:	DC.B	"PROGDIR:FMPAC.PAC",0
PacHdr:		DC.B	"PAC2 BACKUP DATA"
PacHdBuf:	DS.B	16
PacTried:	DC.B	0
	EVEN
	ENDC

	CNOP	0,4
FlHdr:		DS.L	2
DskBSize:	DC.L	0		; drive B's image size (LoadDiskB)
SvName:		DC.L	0
SvErrs:		DC.B	0		; saves that failed (SaveReport): bit 0 the
					; cartridge's, 1 the FM-PAC's, 2 drive B
SvBad:		DC.B	0
FlBanks:	DC.W	0
CartPathS1:	DS.B	256		; the Slot 1 cartridge's file
FlNameBuf:	DS.B	264
FlExt:		DC.B	".flash",0
SrExt:		DC.B	".sram",0
TSvCart:	DC.B	"Can't write the cartridge save",0
TSvPac:		DC.B	" Can't write the FM-PAC save. ",0
TSvDskB:	DC.B	"  Can't write drive B's disk. ",0
TSvDisk:	DC.B	"Disk not saved: write error.  ",0
TSvTape:	DC.B	"Tape not saved: write error.  ",0
	EVEN

; rtgmode.s - the user's choice of RTG mode, 68k asm (vasm, Devpac syntax). MIT, see ../LICENSE.
;
; The asm form of src/rtg_mode.c, taken from AmiPCEngine 2.1 (13 Nov 2026), for emulators with their own
; Picasso96 code (AmiPCEngine, AmiMSX). INCLUDE it in a code section. Picasso96 only (p96GetModeIDAttr).
;
; The emulator keeps one ModeID in its prefs, 0 meaning automatic (its own mode search). The user sets it
; with RTGMODE=AUTO | <w>x<h> | <ModeID in hex, $ or 0x> (ToolType or Shell word) or with the ASL screen
; mode requester (RmPick) from the menu; the menu gadget shows RmLabel's "RTG 960x540". At start:
;	parse the word (RmParse), then RmResolve gives the play ModeID (0 = automatic). When the chosen
;	mode does not open, open the automatic one instead.
;
; The caller fills in before the first call:
;	RmGfx	graphics.library base		RmP96	Picasso96API.library base
;	RmAsl	asl.library base (0: RmPick does nothing)
;	RmMinW, RmMinH, RmMaxW, RmMaxH		the mode sizes the emulator can use (words)
;	RmFmts	a table of the P96 RGBFB_* formats it can write: entries of RmFmtSz bytes, the format in the
;		first byte, ended by a 0 byte (AmiPCEngine and AmiMSX pass their RtgFmtTab, RmFmtSz 8)
; Every routine keeps all registers except the results named.
; INCLUDE "rtgmode.s" in a code section and "rtgmode_data.s" in a data section (the requester's tags and
; hook are written at run time: no writes into code, which Emu68's JIT would have to retranslate).

P96IDA_WIDTH_RM	= 0
P96IDA_HEIGHT_RM = 1
P96IDA_RGBFORMAT_RM = 5
P96IDA_ISP96_RM	= 6
RM_BAD		= 0	; RmParse results
RM_AUTO		= 1
RM_SIZE		= 2
RM_ID		= 3

; RmParse: A0 = the word's value (after "RTGMODE="), ended by 0, a blank or a quote -> D0 = RM_*,
; D1 = the ModeID (RM_ID) or width (RM_SIZE), D2 = the height (RM_SIZE). D1/D2 kept otherwise.
RmParse:
	MOVEM.L	D3-D5/A0,-(SP)
	MOVE.L	D1,D4
	MOVE.L	D2,D5
.sk:	CMP.B	#'"',(A0)
	BEQ.S	.sk1
	CMP.B	#" ",(A0)
	BNE.S	.sk2
.sk1:	ADDQ.L	#1,A0
	BRA.S	.sk
.sk2:	MOVE.B	(A0),D0			; AUTO
	OR.B	#32,D0
	CMP.B	#"a",D0
	BNE.S	.h
	MOVE.B	1(A0),D0
	OR.B	#32,D0
	CMP.B	#"u",D0
	BNE	.bad
	MOVE.B	2(A0),D0
	OR.B	#32,D0
	CMP.B	#"t",D0
	BNE	.bad
	MOVE.B	3(A0),D0
	OR.B	#32,D0
	CMP.B	#"o",D0
	BNE	.bad
	LEA	4(A0),A0
	BSR	RmEnd
	BNE	.bad
	MOVEQ	#RM_AUTO,D0
	BRA	.x
.h:	CMP.B	#"$",(A0)
	BNE.S	.h0
	ADDQ.L	#1,A0
	BRA.S	.hex
.h0:	CMP.B	#"0",(A0)
	BNE.S	.wh
	MOVE.B	1(A0),D0
	OR.B	#32,D0
	CMP.B	#"x",D0
	BNE.S	.wh
	ADDQ.L	#2,A0
.hex:	MOVEQ	#0,D1
	MOVEQ	#0,D3
.hl:	MOVE.B	(A0),D0
	CMP.B	#"0",D0
	BCS.S	.he
	CMP.B	#"9",D0
	BLS.S	.hd
	OR.B	#32,D0
	CMP.B	#"a",D0
	BCS.S	.he
	CMP.B	#"f",D0
	BHI.S	.he
	SUB.B	#39,D0			; a-f -> 10-15 with the "0" below
.hd:	SUB.B	#"0",D0
	AND.L	#15,D0
	LSL.L	#4,D1
	OR.L	D0,D1
	ADDQ.L	#1,A0
	ADDQ.W	#1,D3
	CMP.W	#9,D3
	BCC.S	.bad			; more than 8 digits
	BRA.S	.hl
.he:	TST.W	D3
	BEQ.S	.bad
	TST.L	D1			; 0 is "automatic" in the prefs, not a ModeID
	BEQ.S	.bad
	BSR	RmEnd
	BNE.S	.bad
	MOVE.L	D5,D2
	MOVEQ	#RM_ID,D0
	BRA.S	.x2
.wh:	BSR.S	RmDecIn
	TST.W	D3
	BEQ.S	.bad
	MOVE.L	D0,D1
	BEQ.S	.bad
	MOVE.B	(A0)+,D0
	OR.B	#32,D0
	CMP.B	#"x",D0
	BNE.S	.bad
	MOVE.L	D1,-(SP)
	BSR.S	RmDecIn
	MOVE.L	(SP)+,D1
	TST.W	D3
	BEQ.S	.bad
	MOVE.L	D0,D2
	BEQ.S	.bad
	BSR.S	RmEnd
	BNE.S	.bad
	MOVEQ	#RM_SIZE,D0
	BRA.S	.x2
.bad:	MOVEQ	#RM_BAD,D0
.x:	MOVE.L	D4,D1
	MOVE.L	D5,D2
.x2:	MOVEM.L	(SP)+,D3-D5/A0
	RTS

; RmEnd: Z set when (A0) ends the word (0, blank, tab, quote, newline). Keeps the registers.
RmEnd:
	TST.B	(A0)
	BEQ.S	.y
	CMP.B	#" ",(A0)
	BEQ.S	.y
	CMP.B	#9,(A0)
	BEQ.S	.y
	CMP.B	#'"',(A0)
	BEQ.S	.y
	CMP.B	#10,(A0)
.y:	RTS

; RmDecIn: decimal digits at (A0)+ (at most 5) -> D0, D3.W = how many; A0 on the first other character.
RmDecIn:
	MOVE.L	D1,-(SP)
	MOVEQ	#0,D0
	MOVEQ	#0,D3
.l:	MOVE.B	(A0),D1
	CMP.B	#"0",D1
	BCS.S	.x
	CMP.B	#"9",D1
	BHI.S	.x
	ADDQ.L	#1,A0
	AND.L	#15,D1
	MULU.W	#10,D0
	ADD.L	D1,D0
	ADDQ.W	#1,D3
	CMP.W	#5,D3
	BCS.S	.l
.x:	MOVE.L	(SP)+,D1
	RTS

; RmAttr: D0 = ModeID, D1 = P96IDA_* -> D0. Keeps the other registers.
RmAttr:
	MOVEM.L	D1/A0-A1/A6,-(SP)
	MOVE.L	RmP96,A6
	JSR	-84(A6)			; p96GetModeIDAttr
	MOVEM.L	(SP)+,D1/A0-A1/A6
	RTS

; RmOK: D0 = a ModeID -> D1 = 0 when the emulator can use it (a P96 mode that exists, a format of RmFmts,
; inside RmMinW..RmMaxW x RmMinH..RmMaxH), else -1. D0 kept.
RmOK:
	MOVEM.L	D0/D2/A0-A1/A6,-(SP)
	MOVE.L	D0,D2
	BEQ.S	.bad
	MOVE.L	RmGfx,A6
	JSR	-726(A6)		; FindDisplayInfo
	TST.L	D0
	BEQ.S	.bad
	MOVE.L	D2,D0
	MOVEQ	#P96IDA_ISP96_RM,D1
	BSR	RmAttr
	TST.L	D0
	BEQ.S	.bad
	MOVE.L	D2,D0
	MOVEQ	#P96IDA_WIDTH_RM,D1
	BSR	RmAttr
	CMP.W	RmMinW,D0
	BCS.S	.bad
	CMP.W	RmMaxW,D0
	BHI.S	.bad
	MOVE.L	D2,D0
	MOVEQ	#P96IDA_HEIGHT_RM,D1
	BSR	RmAttr
	CMP.W	RmMinH,D0
	BCS.S	.bad
	CMP.W	RmMaxH,D0
	BHI.S	.bad
	MOVE.L	D2,D0
	MOVEQ	#P96IDA_RGBFORMAT_RM,D1
	BSR	RmAttr
	MOVE.L	RmFmts,A0
.f:	MOVE.B	(A0),D1
	BEQ.S	.bad
	CMP.B	D1,D0
	BEQ.S	.ok
	ADD.W	RmFmtSz,A0
	BRA.S	.f
.ok:	MOVEQ	#0,D1
	BRA.S	.x
.bad:	MOVEQ	#-1,D1
.x:	MOVEM.L	(SP)+,D0/D2/A0-A1/A6
	RTS

; RmFindWH: D1 = width, D2 = height -> D0 = the first listed usable mode of that size, or 0.
RmFindWH:
	MOVEM.L	D1-D4/A0-A1/A6,-(SP)
	MOVE.L	D1,D3
	SWAP	D3
	MOVE.W	D2,D3			; D3 = width:height
	MOVEQ	#-1,D4			; NextDisplayInfo from INVALID_ID
.n:	MOVE.L	D4,D0
	MOVE.L	RmGfx,A6
	JSR	-732(A6)		; NextDisplayInfo
	MOVE.L	D0,D4
	CMP.L	#-1,D4
	BEQ.S	.no
	BSR	RmOK
	TST.L	D1
	BNE.S	.n
	MOVEQ	#P96IDA_WIDTH_RM,D1
	BSR	RmAttr
	MOVE.L	D3,D1
	SWAP	D1
	CMP.W	D1,D0
	BNE.S	.n
	MOVE.L	D4,D0
	MOVEQ	#P96IDA_HEIGHT_RM,D1
	BSR	RmAttr
	CMP.W	D3,D0
	BNE.S	.n
	MOVE.L	D4,D0
	BRA.S	.x
.no:	MOVEQ	#0,D0
.x:	MOVEM.L	(SP)+,D1-D4/A0-A1/A6
	RTS

; RmResolve: D0 = RmParse's result for the RTGMODE word (RM_BAD when there was none), D1/D2 as RmParse
; gave them, D3 = the ModeID in the prefs (0 = automatic) -> D0 = the play ModeID (0 = automatic),
; D1 = where it came from: 0 automatic, 1 the word, 2 the prefs. The word wins (AUTO = 0); a size or
; ModeID that is not usable here is passed over, as is a prefs mode that is gone (other monitor, board).
RmResolve:
	CMP.L	#RM_AUTO,D0
	BNE.S	.r1
	MOVEQ	#0,D0
	MOVEQ	#1,D1
	RTS
.r1:	CMP.L	#RM_SIZE,D0
	BNE.S	.r2
	BSR	RmFindWH
	BRA.S	.r3
.r2:	CMP.L	#RM_ID,D0
	BNE.S	.pr
	MOVE.L	D1,D0
.r3:	BSR	RmOK
	TST.L	D1
	BNE.S	.pr
	MOVEQ	#1,D1
	RTS
.pr:	MOVE.L	D3,D0
	BSR	RmOK
	TST.L	D1
	BNE.S	.au
	MOVEQ	#2,D1
	RTS
.au:	MOVEQ	#0,D0
	MOVEQ	#0,D1
	RTS

; RmLabel: D0 = a ModeID (0 = automatic), A0 = a buffer of 16 bytes -> "RTG 960x540" or "Automatic", ended
; by 0. Keeps the registers.
RmLabel:
	MOVEM.L	D0-D2/A0-A1,-(SP)
	TST.L	D0
	BNE.S	.m
	LEA	RmAutoTxt(PC),A1
.c:	MOVE.B	(A1)+,(A0)+
	BNE.S	.c
	BRA.S	.x
.m:	MOVE.L	D0,D2
	MOVE.B	#"R",(A0)+
	MOVE.B	#"T",(A0)+
	MOVE.B	#"G",(A0)+
	MOVE.B	#" ",(A0)+
	MOVEQ	#P96IDA_WIDTH_RM,D1
	BSR	RmAttr
	BSR.S	RmDec
	MOVE.B	#"x",(A0)+
	MOVE.L	D2,D0
	MOVEQ	#P96IDA_HEIGHT_RM,D1
	BSR	RmAttr
	BSR.S	RmDec
	CLR.B	(A0)
.x:	MOVEM.L	(SP)+,D0-D2/A0-A1
	RTS
RmAutoTxt:	DC.B	"Automatic",0
	EVEN

; RmDec: D0.L (below 65536) in decimal at (A0)+.
RmDec:
	MOVEM.L	D0-D2,-(SP)
	AND.L	#$FFFF,D0
	MOVEQ	#0,D2
.d:	DIVU.W	#10,D0
	SWAP	D0
	MOVE.W	D0,-(SP)
	CLR.W	D0
	SWAP	D0
	ADDQ.W	#1,D2
	TST.L	D0
	BNE.S	.d
.o:	MOVE.W	(SP)+,D1
	ADD.B	#"0",D1
	MOVE.B	D1,(A0)+
	SUBQ.W	#1,D2
	BNE.S	.o
	MOVEM.L	(SP)+,D0-D2
	RTS

; RmPick: A0 = the menu window (0: on the Workbench screen), A1 = the title, D0 = the mode to show selected
; (0: none) -> D0 = the picked usable ModeID, or 0 (cancelled, no asl.library 38, no memory). The window
; sleeps while the requester is up; only RmOK modes are listed.
RmPick:
	MOVEM.L	D1-D7/A0-A6,-(SP)
	MOVE.L	D0,D6
	MOVEQ	#0,D5			; the result
	MOVE.L	RmAsl,D0
	BEQ.S	.x
	MOVE.L	D0,A6
	CMP.W	#38,20(A6)		; lib_Version
	BCS.S	.x
	LEA	RmSmTags,A2
	MOVE.L	A0,4(A2)		; ASLSM_Window
	SNE	D0			; ASLSM_SleepWindow only with a window
	AND.L	#1,D0
	MOVE.L	D0,12(A2)
	MOVE.L	A1,20(A2)		; ASLSM_TitleText
	MOVE.L	D6,28(A2)		; ASLSM_InitialDisplayID
	MOVEQ	#2,D0			; ASL_ScreenModeRequest
	SUB.L	A0,A0
	JSR	-48(A6)			; AllocAslRequest
	MOVE.L	D0,D7
	BEQ.S	.x
	MOVE.L	D7,A0
	LEA	RmSmTags,A1
	JSR	-60(A6)			; AslRequest
	TST.L	D0
	BEQ.S	.f
	MOVE.L	D7,A0
	MOVE.L	(A0),D0			; sm_DisplayID
	BSR	RmOK
	TST.L	D1
	BNE.S	.f
	MOVE.L	D0,D5
.f:	MOVE.L	D7,A0
	MOVE.L	RmAsl,A6
	JSR	-54(A6)			; FreeAslRequest
.x:	MOVE.L	D5,D0
	MOVEM.L	(SP)+,D1-D7/A0-A6
	RTS

; RmFilter: the ASLSM_FilterFunc hook's entry, A1 = a ModeID -> D0 = 1 to list it.
RmFilter:
	MOVEM.L	D1-D7/A0-A6,-(SP)
	MOVE.L	A1,D0
	BSR	RmOK
	MOVEQ	#0,D0
	TST.L	D1
	BNE.S	.x
	MOVEQ	#1,D0
.x:	MOVEM.L	(SP)+,D1-D7/A0-A6
	RTS


; sndmode.s: the user's choice of AHI mode, as rtgmode.s is for RTG modes. MIT, see ../LICENSE.
;
; The emulator keeps one AHI audio mode ID in its prefs, 0 meaning AHI Prefs' default mode. The
; user sets it with the word AHIMODE=AUTO | <mode ID in hex, $ or 0x> (ToolType or Shell; the word
; wins over the prefs) or from the menu with AHI's own mode requester (SmPick). The menu shows
; SmLabel's "AHI: <mode name>". Order at start: the word, then the prefs ID if that mode still
; exists, then the default. When the chosen mode does not open (SaOpen fails), use Paula and say so.
;
; Needs ahi.device: SaLib (or SaOpen) first; the calls use SaAhi. INCLUDE after sndahi.s.
; Calls. Every register is kept except the results named.
;   SmParse   A0 = the word's value (after "AHIMODE="), ended by 0, a blank or a quote
;             -> D0 = SM_AUTO / SM_ID / SM_BAD, D1 = the ID (SM_ID; kept otherwise)
;   SmResolve D0-D1 from SmParse (SM_BAD = no word), D2 = the prefs ID
;             -> D0 = the mode ID to ask for (0 = the default), D1 = SM_FROM_*
;   SmOK      D0 = mode ID -> D1 = 0 the mode exists (0 always does), -1 not
;   SmPick    A0 = the menu window (0 = the default public screen), A1 = the title (0 = AHI's),
;             A2 = the font for its gadgets, a TextAttr (0 = the screen's font),
;             D0 = the mode to preselect (0 = the default mode's entry), D1 = the mix rate to
;             preselect (0 = none). With a window the requester opens centred on it, wide enough
;             for SM_COLS characters of its font and half the screen high (at least AHI's own
;             318 x 198, at most the screen); the caller refreshes its window afterwards.
;             -> D0 = the picked mode ID (0 = the default mode), -1 = cancelled or no requester;
;                D1 = the picked mix rate (the one given when the default mode is picked)
;   SmLabel   D0 = mode ID, A0 = SM_LABEL bytes -> "AHI: <mode name>" or "AHI default"
; Labels: Sm*, SM_*. Assemble with -devpac -nocase -m68020.
; API 2 (12 Dec 2026): SmPick always preselects (0 = AHI's "default mode" entry: without it the
; requester opened with nothing picked and the slider at 0 Hz), takes A2, and sizes the requester.
; 13 Dec 2026: the width comes from the font (SM_COLS), not a third of the screen, so the full
; mode names show ("... (low latency)" was cut off); the calls are unchanged.
; 14 Dec 2026: a TextAttr's width is its font's tf_XSize (OpenFont), not ta_YSize; the calls are
; unchanged.

SM_API		= 2
SM_BAD		= 0		; SmParse
SM_AUTO		= 1
SM_ID		= 2
SM_FROM_AUTO	= 0		; SmResolve: where the mode came from
SM_FROM_WORD	= 1
SM_FROM_PREFS	= 2
SM_LABEL	= 64		; SmLabel's buffer
	IFND	SM_COLS
SM_COLS		= 52		; SmPick's list width in characters (the longest Emu68 name is 50)
	ENDC
SM_FRAME	= 48		; the list's scroller and the requester's borders, in pixels

SmLVOGetAudioAttrsA = -108
SmLVOAllocAudioRequestA = -120
SmLVOAudioRequestA = -126
SmLVOFreeAudioRequest = -132
SM_AHIDB_AudioID = $80000064
SM_AHIDB_Name	= $8000806D
SM_AHIDB_BufferLen = $8000007A
SM_AHIR_Window	= $800000C8
SM_AHIR_TitleText = $800000DE
SM_AHIR_TextAttr = $800000DC
SM_AHIR_InitialLeftEdge = $800000F0
SM_AHIR_InitialTopEdge = $800000F1
SM_AHIR_InitialWidth = $800000F2
SM_AHIR_InitialHeight = $800000F3
SM_AHIR_InitialAudioID = $800000F4
SM_AHIR_InitialMixFreq = $800000F5
SM_AHIR_DoMixFreq = $80000104
SM_AHIR_DoDefaultMode = $80000105

	SECTION	SmCode,CODE

SmParse:
	MOVEM.L	D1-D2/A0,-(SP)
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
	MOVE.L	(A0),D0
	OR.L	#$20202020,D0
	CMP.L	#"auto",D0
	BNE.S	.bad
	ADDQ.L	#4,A0
	BSR.S	SmEnd
	BNE.S	.bad
	MOVEQ	#SM_AUTO,D0
	BRA.S	.x
.h:	CMP.B	#"$",(A0)
	BNE.S	.h0
	ADDQ.L	#1,A0
	BRA.S	.hex
.h0:	CMP.B	#"0",(A0)
	BNE.S	.hex
	MOVE.B	1(A0),D0
	OR.B	#32,D0
	CMP.B	#"x",D0
	BNE.S	.hex
	ADDQ.L	#2,A0
.hex:	MOVEQ	#0,D2
	MOVEQ	#0,D1			; digits read
.hl:	MOVE.B	(A0),D0
	SUB.B	#"0",D0
	CMP.B	#9,D0
	BLS.S	.dg
	MOVE.B	(A0),D0
	OR.B	#32,D0
	SUB.B	#"a",D0
	CMP.B	#5,D0
	BHI.S	.he
	ADD.B	#10,D0
.dg:	LSL.L	#4,D2
	AND.L	#15,D0
	OR.L	D0,D2
	ADDQ.L	#1,A0
	ADDQ.W	#1,D1
	CMP.W	#8,D1
	BLS.S	.hl
	BRA.S	.bad			; more than 8 digits
.he:	TST.W	D1
	BEQ.S	.bad
	BSR.S	SmEnd
	BNE.S	.bad
	MOVE.L	D2,(SP)			; the ID comes back in D1
	MOVEQ	#SM_ID,D0
	BRA.S	.x
.bad:	MOVEQ	#SM_BAD,D0
.x:	MOVEM.L	(SP)+,D1-D2/A0		; D1 kept when there is no ID
	RTS
; SmEnd: A0 at the end of the value? Z set when (A0) is 0, a blank or a quote.
SmEnd:	TST.B	(A0)
	BEQ.S	.y
	CMP.B	#" ",(A0)
	BEQ.S	.y
	CMP.B	#'"',(A0)
	BEQ.S	.y
	CMP.B	#10,(A0)
.y:	RTS

SmResolve:
	CMP.L	#SM_AUTO,D0
	BNE.S	.w
	MOVEQ	#0,D0
	MOVEQ	#SM_FROM_WORD,D1
	RTS
.w:	CMP.L	#SM_ID,D0
	BNE.S	.p
	MOVE.L	D1,D0
	BSR.S	SmOK
	TST.L	D1
	BNE.S	.p
	MOVEQ	#SM_FROM_WORD,D1
	RTS
.p:	MOVE.L	D2,D0			; the prefs, if the mode is still there
	BEQ.S	.a
	BSR.S	SmOK
	TST.L	D1
	BNE.S	.a
	MOVEQ	#SM_FROM_PREFS,D1
	RTS
.a:	MOVEQ	#0,D0
	MOVEQ	#SM_FROM_AUTO,D1
	RTS

SmOK:
	MOVEQ	#0,D1
	TST.L	D0
	BEQ.S	.x
	MOVEM.L	D0/A0-A2/A6,-(SP)
	CLR.L	SmGot
	LEA	SmOKTags,A1
	MOVE.L	#SmGot,4(A1)
	SUB.L	A2,A2
	MOVE.L	SaAhi,D1
	BEQ.S	.n
	MOVE.L	D1,A6
	JSR	SmLVOGetAudioAttrsA(A6)
	MOVEQ	#0,D1
	TST.L	D0
	BEQ.S	.n
	MOVE.L	SmGot,D0
	CMP.L	(SP),D0
	BEQ.S	.y
.n:	MOVEQ	#-1,D1
.y:	MOVEM.L	(SP)+,D0/A0-A2/A6
.x:	RTS

SmPick:
	MOVEM.L	D2-D3/A0-A3/A6,-(SP)
	MOVE.L	D0,D2
	MOVE.L	D1,D3
	MOVEQ	#-1,D0
	MOVE.L	SaAhi,D1
	BEQ	.x
	MOVE.L	D1,A6
	LEA	SmReqTags,A3		; written here: window, title, mode, rate, font, box (1 = TAG_IGNORE)
	MOVEQ	#1,D1
	MOVE.L	A0,D0
	BEQ.S	.t0
	MOVE.L	#SM_AHIR_Window,D1
.t0:	MOVE.L	D1,(A3)
	MOVE.L	A0,4(A3)
	MOVEQ	#1,D1
	MOVE.L	A1,D0
	BEQ.S	.t1
	MOVE.L	#SM_AHIR_TitleText,D1
.t1:	MOVE.L	D1,8(A3)
	MOVE.L	A1,12(A3)
	MOVE.L	D2,20(A3)		; AHIR_InitialAudioID, always (0 = the default mode's entry)
	MOVEQ	#1,D1
	TST.L	D3
	BEQ.S	.t3
	MOVE.L	#SM_AHIR_InitialMixFreq,D1
.t3:	MOVE.L	D1,24(A3)
	MOVE.L	D3,28(A3)
	MOVEQ	#1,D1
	MOVE.L	A2,D0
	BEQ.S	.t4
	MOVE.L	#SM_AHIR_TextAttr,D1
.t4:	MOVE.L	D1,32(A3)
	MOVE.L	A2,36(A3)
	BSR	SmBox
	MOVE.L	A3,A0
	JSR	SmLVOAllocAudioRequestA(A6)
	MOVE.L	D0,A2
	MOVEQ	#-1,D0
	MOVE.L	A2,D1
	BEQ.S	.x
	MOVE.L	A2,A0
	SUB.L	A1,A1
	JSR	SmLVOAudioRequestA(A6)
	MOVE.L	D0,D1
	MOVEQ	#-1,D2			; cancelled
	TST.L	D1
	BEQ.S	.f
	MOVE.L	(A2),D2			; ahiam_AudioID
	MOVE.L	4(A2),D3		; ahiam_MixFreq
.f:	MOVE.L	A2,A0
	JSR	SmLVOFreeAudioRequest(A6)
	MOVE.L	D2,D0
	MOVE.L	D3,D1
	MOVEM.L	(SP)+,D2-D3/A0-A3/A6
	RTS
.x:	MOVE.L	D3,D1
	MOVEM.L	(SP)+,D2-D3/A0-A3/A6
	RTS

; SmBox: A0 = the window or 0, A2 = the TextAttr or 0, A3 = SmReqTags -> the requester's box
; tags (ignored without a window): SM_COLS characters of the font wide (the screen font's width,
; or the TextAttr font's, SmFontW), half the screen high, at least 318 x 198 and at most the
; screen, centred on the window and kept on the screen.
SmBox:
	MOVEM.L	D0-D5/A1,-(SP)
	MOVEQ	#1,D0			; TAG_IGNORE
	MOVE.L	D0,40(A3)
	MOVE.L	D0,48(A3)
	MOVE.L	D0,56(A3)
	MOVE.L	D0,64(A3)
	MOVE.L	A0,D0
	BEQ	.x
	MOVE.L	46(A0),A1		; wd_WScreen
	MOVEQ	#0,D4
	MOVE.W	12(A1),D4		; sc_Width
	MOVEQ	#0,D5
	MOVE.W	14(A1),D5		; sc_Height
	MOVEQ	#0,D0			; width: SM_COLS characters of the font and the frame
	MOVE.W	84+60(A1),D0		; sc_RastPort.rp_TxWidth, the screen's font
	MOVE.L	A2,D1
	BEQ.S	.w2
	BSR	SmFontW			; a TextAttr: its font's own width
.w2:	MULU	#SM_COLS,D0
	ADD.L	#SM_FRAME,D0
	CMP.L	#318,D0
	BCC.S	.w0
	MOVE.L	#318,D0
.w0:	CMP.L	D4,D0
	BLS.S	.w1
	MOVE.L	D4,D0
.w1:	MOVE.L	D5,D1			; height
	LSR.L	#1,D1
	CMP.L	#198,D1
	BCC.S	.h0
	MOVE.L	#198,D1
.h0:	CMP.L	D5,D1
	BLS.S	.h1
	MOVE.L	D5,D1
.h1:	MOVE.W	8(A0),D2		; left = the window's middle - width / 2
	EXT.L	D2
	SUB.L	D0,D2
	ASR.L	#1,D2
	MOVE.W	4(A0),D3
	EXT.L	D3
	ADD.L	D3,D2
	SUB.L	D0,D4			; at most the screen width - width
	CMP.L	D4,D2
	BLE.S	.l0
	MOVE.L	D4,D2
.l0:	TST.L	D2
	BPL.S	.l1
	MOVEQ	#0,D2
.l1:	MOVE.W	10(A0),D3		; top, the same way
	EXT.L	D3
	SUB.L	D1,D3
	ASR.L	#1,D3
	MOVE.W	6(A0),D4
	EXT.L	D4
	ADD.L	D4,D3
	SUB.L	D1,D5
	CMP.L	D5,D3
	BLE.S	.p0
	MOVE.L	D5,D3
.p0:	TST.L	D3
	BPL.S	.p1
	MOVEQ	#0,D3
.p1:	MOVE.L	#SM_AHIR_InitialLeftEdge,40(A3)
	MOVE.L	D2,44(A3)
	MOVE.L	#SM_AHIR_InitialTopEdge,48(A3)
	MOVE.L	D3,52(A3)
	MOVE.L	#SM_AHIR_InitialWidth,56(A3)
	MOVE.L	D0,60(A3)
	MOVE.L	#SM_AHIR_InitialHeight,64(A3)
	MOVE.L	D1,68(A3)
.x:	MOVEM.L	(SP)+,D0-D5/A1
	RTS

; SmFontW: A2 = a TextAttr, A1 = the screen -> D0.L = its font's character width: tf_XSize of the
; font OpenFont finds (in memory: ROM fonts, or one the caller loaded or made) at the TextAttr's
; size. If there is none at that size, ta_YSize x the screen font's width / height. Other
; registers kept. (Up to 14 Dec 2026 SmBox took ta_YSize as the width: a tall, narrow menu font
; made the requester about twice too wide.)
SmFontW:
	MOVEM.L	D1-D3/A0-A1/A6,-(SP)
	MOVE.L	A1,D3			; the screen
	MOVEQ	#0,D2			; the width found (0 = none)
	MOVE.L	4.W,A6
	LEA	SmGfxNom(PC),A1
	MOVEQ	#33,D0
	JSR	-552(A6)		; OpenLibrary
	TST.L	D0
	BEQ.S	.est
	MOVE.L	D0,A6
	MOVE.L	A2,A0
	JSR	-72(A6)			; OpenFont
	TST.L	D0
	BEQ.S	.cl
	MOVE.L	D0,A1
	MOVE.W	20(A1),D1		; tf_YSize
	CMP.W	4(A2),D1
	BNE.S	.cf			; another size: not the font asked for
	MOVE.W	24(A1),D2		; tf_XSize
.cf:	JSR	-78(A6)			; CloseFont (A1)
.cl:	MOVE.L	A6,A1
	MOVE.L	4.W,A6
	JSR	-414(A6)		; CloseLibrary
.est:	MOVE.L	D2,D0
	BNE.S	.x
	MOVE.L	D3,A1
	MOVE.W	4(A2),D0		; ta_YSize x rp_TxWidth / rp_TxHeight of the screen font
	MULU	84+60(A1),D0
	MOVE.W	84+58(A1),D1
	BEQ.S	.h
	DIVU	D1,D0
	SWAP	D0
	CLR.W	D0
	SWAP	D0
	BRA.S	.x
.h:	MOVEQ	#0,D0
	MOVE.W	4(A2),D0		; (no screen font height: the height, as before)
.x:	MOVEM.L	(SP)+,D1-D3/A0-A1/A6
	RTS
SmGfxNom:	DC.B	"graphics.library",0
	EVEN

SmLabel:
	MOVEM.L	D0-D1/A0-A2/A6,-(SP)
	MOVE.L	A0,A2
	TST.L	D0
	BEQ.S	.d
	MOVE.L	SaAhi,D1
	BEQ.S	.d
	MOVE.L	D1,A6
	MOVE.L	#"AHI:",(A0)+
	MOVE.B	#" ",(A0)+
	CLR.B	(A0)
	LEA	SmNameTags,A1
	MOVE.L	A0,4(A1)
	SUB.L	A2,A2
	JSR	SmLVOGetAudioAttrsA(A6)
	TST.L	D0
	BNE.S	.x
	MOVE.L	8(SP),A2
.d:	LEA	SmDefault(PC),A0
.c:	MOVE.B	(A0)+,(A2)+
	BNE.S	.c
.x:	MOVEM.L	(SP)+,D0-D1/A0-A2/A6
	RTS

SmDefault:	DC.B	"AHI default",0
		EVEN

	SECTION	SmData,DATA	; written at run time
	CNOP	0,4
SmOKTags:	DC.L	SM_AHIDB_AudioID,0,0
SmNameTags:	DC.L	SM_AHIDB_Name,0
		DC.L	SM_AHIDB_BufferLen,SM_LABEL-5
		DC.L	0
SmReqTags:	DC.L	1,0		; AHIR_Window
		DC.L	1,0		; AHIR_TitleText
		DC.L	SM_AHIR_InitialAudioID,0
		DC.L	1,0		; AHIR_InitialMixFreq
		DC.L	1,0		; AHIR_TextAttr
		DC.L	1,0		; AHIR_InitialLeftEdge
		DC.L	1,0		; AHIR_InitialTopEdge
		DC.L	1,0		; AHIR_InitialWidth
		DC.L	1,0		; AHIR_InitialHeight
		DC.L	SM_AHIR_DoMixFreq,1
		DC.L	SM_AHIR_DoDefaultMode,1
		DC.L	0

	SECTION	SmBss,BSS
	CNOP	0,4
SmGot:		DS.L	1

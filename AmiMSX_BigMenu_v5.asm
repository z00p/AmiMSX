; AmiMSX_BigMenu_v5.asm - the big RTG menu (5.7; left out with -DNO_BIGMENU), as AmiGameBoy's,
; AmiMasterGear's and AmiPCEngine's: the GadToolsBox menu opened in the output-sized Picasso96
; mode, 1920x1080 (then 1280x720), with the shared kit rtgmenu.s (MIT, rtgmenu.LICENSE): the
; 640x212 layout in a 4:3 area (1440x1080 / 960x720) at the top, straight under the title bar,
; positions and sizes scaled by X 9/4, Y 9/2 at 1080 (X 3/2, Y 3 at 720); frames, bevels and text
; drawn at the screen's own size in the Pixel font (Gfx/rmfont_18x36 / rmfont_12x24,
; rtg-framework tools/menufont.py, z00p); the logo redrawn at that resolution
; (Gfx/hires_msxlogo_*.bin, tools/bigmenu_art.py). The menu's tick and Amiga key are drawn to the
; font's size; the selectors (cycle gadgets) are trimmed to the text's height (RmnTrimCycles).
; Intuition and GadTools still draw and run everything: before SETUPSCREEN this file makes the
; menu's numbers and font bigger (the screen tags, the window table, the NewGadget tables, the
; requesters' place, the font, the logo). The menu's drawing already goes through the RTG file's
; Tall* helpers (4.5's double-height menu): with the big menu on, TallBevel draws through bm_bevel
; (the bevel at its scaled place and size), TallIText through bm_itext (each IntuiText scaled the
; first time it is drawn) and the logo through bm_image; TallNG has nothing to do (the NewGadget
; tables are scaled here). Only the menu: the game keeps its own screen (AmiMSX_Rtg_v4.asm).
;
; Used where the menu would go on RTG (RtgInit, the RTG display wanted and its play mode found):
; instead of 4.5's tall menu. Settings in PROGDIR:AmiMSX.config (plain text, lines
; "Key = Value", any case):
;   Menu = Classic	the menu as before (the tall menu on a 424+ line mode, else 640x212)
; No 1920x1080 or 1280x720 P96 mode, or a screen of it that cannot open, or the menu's tables not
; as expected: the menu as before, untouched.
;
; Hooks: RtgInit calls bm_init (DOS is safe there: the Workbench start-up message was taken and
; the prefs read before it); TallBevel and TallIText branch here when bm_on; the logo's DrawImage
; goes through bm_image; QUITAR calls bm_exit after CLOSEDOWNSCREEN.
; -DBIGDBG (test): PROGDIR:bigmenu.log rewritten at each step (step, ModeID, width, height, depth,
; X and Y scales, font height): 0 entered, 1 config read, 2 libraries, 3 mode, 4 scales, 5 test
; screen, 7 font, 8 tables scaled, $10 first picture drawn, $20 Quit.
; -DBIG720 (test): the 720 fallback straight away.

BMSTEP	MACRO
	IFD	BIGDBG
	move.l	#\1,bm_dbg
	jsr	bm_dbgw
	ENDC
	ENDM

BM_LH		=212			; the layout's height for RmnSetup
BM_DBGN		=12			; BIGDBG: longs in the log line (5.7: + the RTG play mode)
BM_WINS		=(MatraHeight+2-MC68020Left)/8	; window Left/Top/Width/Height, contiguous
	IFNE	(MatraHeight+2-MC68020Left)-BM_WINS*8
	FAIL	"window table not contiguous"
	ENDC

	SECTION	BigMenuCode,CODE
bm_init:
	movem.l	d0-d7/a0-a6,-(sp)
	sf	bm_on
	BMSTEP	0
	bsr	bm_config		; "Menu = Classic"?
	BMSTEP	1
	tst.b	bm_classic
	bne	.x
	bsr	bm_tagsok		; the screen and window tags as expected?
	beq	.x
	move.l	4.w,a6
	lea	bm_gfxn(pc),a1
	moveq	#39,d0
	jsr	-552(a6)		; OpenLibrary
	move.l	d0,RmnGfx
	beq	.close
	lea	bm_intn(pc),a1
	moveq	#39,d0
	jsr	-552(a6)
	move.l	d0,RmnInt
	beq	.close
	lea	bm_p96n(pc),a1
	moveq	#2,d0
	jsr	-552(a6)
	move.l	d0,RmnP96
	beq	.close
	BMSTEP	2
	IFD	BIG720
	move.l	#720,d0			; test: the 720 fallback straight away
	ELSE
	move.l	#1080,d0
	ENDC
.trysz:	move.l	d0,bm_want		; 1080, then 720 when 1080 has no mode or no screen
	jsr	RmnFind			; d0 ModeID, d1/d2 size, d3 depth
	movem.l	d0-d3,bm_mode
	tst.l	d0
	beq	.nosize
	BMSTEP	3
	move.w	#640,d4
	move.w	#BM_LH,d5
	moveq	#2,d6			; the 4:3 area
	jsr	RmnSetup
	tst.l	d0
	beq	.nosize
	BMSTEP	4
	movem.l	bm_mode,d0-d3
	jsr	RmnTryOpen		; enough board memory?
	tst.l	d0
	bne	.nosize
	BMSTEP	5
	bsr	bm_font			; every topaz 8 of the menu is the Pixel font
	tst.l	d0
	beq	.close
	BMSTEP	7
; from here on the menu is big
	st	bm_on
	IFND	BM_NOTB			; (test: -DBM_NOTB, Intuition's own title gadgets)
	bsr	bm_tbinit		; the title bars' close and depth gadgets at the font's size
	ENDC
	bsr	bm_marks		; the menu's tick and Amiga key at the font's size
	move.w	RmnFontH,d0
	move.w	d0,bm_fy		; the font's height
	addq.w	#3,d0
	move.w	d0,RmnBar1		; window tops: under the big screen title bar
	move.w	#11,RmnBar0
	move.w	DriPens+6,RmnShine	; SHINEPEN, SHADOWPEN
	move.w	DriPens+8,RmnShadow
	movem.l	bm_mode,d0-d3		; the screen
	move.l	d1,ScreenTags+20	; SA_Width
	move.l	d2,ScreenTags+28	; SA_Height
	move.l	d3,ScreenTags+36	; SA_Depth
	move.l	d0,ScreenTags+68	; SA_DisplayID
	lea	MC68020Left,a0		; the windows
	moveq	#BM_WINS,d0
	moveq	#8,d1
	moveq	#1,d2
	jsr	RmnRects
	lea	bm_ngads(pc),a2		; the gadgets, and their selectors no taller than the text needs
.ng:	move.l	(a2)+,d0
	beq.s	.ngx
	move.l	d0,a0
	move.l	(a2)+,a1
	move.l	(a2)+,d0
	moveq	#30,d1
	moveq	#0,d2
	jsr	RmnRects
	jsr	RmnTrimCycles
	bra.s	.ng
.ngx:	lea	TAGS0,a0		; the file requesters (their tags)
	bsr	bm_asl
	lea	TAGS1,a0
	bsr	bm_asl
	lea	TAGS2,a0
	bsr	bm_asl
	lea	TAGS3,a0
	bsr	bm_asl
	lea	DATMSXPIC,a1		; the logo: the redrawn copy for this size, else blocks
	move.l	10(a1),a0		; (ig_ImageData)
	bsr	bm_hires
	bne.s	.imx
	moveq	#0,d0
	moveq	#0,d1
	moveq	#0,d2
	movem.w	4(a1),d0-d2		; width, height, depth
	jsr	RmnImage
.imx:	BMSTEP	8
	bra.s	.x
.nosize:
	cmp.l	#1080,bm_want
	bne.s	.close
	move.l	#720,d0
	bra	.trysz
.close:	bsr	bm_libs			; classic: nothing changed
.x:
	IFD	BIGDBG
	bsr	bm_dbgw
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- the screen tags where bm_init writes them -> NE: as expected
bm_tagsok:
	cmp.l	#$80000023,ScreenTags+16	; SA_Width
	bne.s	.no
	cmp.l	#$80000024,ScreenTags+24	; SA_Height
	bne.s	.no
	cmp.l	#$80000025,ScreenTags+32	; SA_Depth
	bne.s	.no
	cmp.l	#$80000032,ScreenTags+64	; SA_DisplayID
	bne.s	.no
	moveq	#1,d0
	rts
.no:	moveq	#0,d0
	rts

; ---- the menu's font (GadToolsBox's topaz8 TextAttr pointed at it) -> D0 = 1 done, 0 none (classic)
bm_font:
	movem.l	d1/a0-a2,-(sp)
	moveq	#8,d0			; the Pixel font made for this cell
	jsr	RmnScY
	lea	bm_pix24,a2
	cmp.w	#36,d0
	bcs.s	.p
	lea	bm_pix36,a2
.p:	lea	topaz8,a0
	lea	bm_pixn(pc),a1
	jsr	RmnFontBlob
	movem.l	(sp)+,d1/a0-a2
	rts

; ---- the menu's checkmark and Amiga-key images for the font's cell (RmnMarks), given to the
; main window (WA_Checkmark, WA_AmigaKey) and to LayoutMenus (GTMN_Checkmark, GTMN_AmigaKey) by a
; TAG_MORE in the two tag lists: the menus' ticks. Ink BARDETAILPEN, paper BARBLOCKPEN (the
; menu's DriPens). Anything unexpected: the system's.
bm_marks:
	movem.l	d0-d2/a0-a1,-(sp)
	cmp.l	#$80080031,MTags1	; GTMN_TextAttr, the LayoutMenus tags as built
	bne	.x
	cmp.l	#$80000093,MSX2SC+8	; WA_NewLookMenus, the main window's last tag
	bne	.x
	tst.l	MSX2SC+16
	bne	.x
	moveq	#8,d0
	jsr	RmnScY
	lea	bm_mk24,a0
	cmp.w	#36,d0
	bcs.s	.s
	lea	bm_mk36,a0
.s:	move.w	DriPens+18,d0		; BARDETAILPEN
	move.w	DriPens+20,d1		; BARBLOCKPEN
	lea	bm_mkbuf,a1
	move.w	#BMK_BUFSZ,d2
	jsr	RmnMarks
	tst.l	d0
	beq	.x
	move.l	MTags1+4,bm_mtags+4
	move.l	#2,MTags1		; TAG_MORE
	move.l	#bm_mtags,MTags1+4
	move.l	MSX2SC+12,bm_wtags+4
	move.l	#2,MSX2SC+8
	move.l	#bm_wtags,MSX2SC+12
.x:	movem.l	(sp)+,d0-d2/a0-a1
	rts

; ---- an ASL tag list of the menu's (A0): the left, top, width and height it gives, scaled as a
; window's (into the 4:3 area, the top under the big title bar)
bm_asl:	movem.l	d0-d1/a0,-(sp)
.t:	move.l	(a0)+,d1
	beq.s	.x
	move.l	(a0)+,d0
	cmp.l	#$80080003,d1		; ASLFR_InitialLeftEdge
	bne.s	.t1
	jsr	RmnScX
	add.w	RmnOX,d0
	bra.s	.put
.t1:	cmp.l	#$80080004,d1		; ASLFR_InitialTopEdge: under the bar as the windows
	bne.s	.t2
	sub.w	RmnBar0,d0
	bpl.s	.t1a
	moveq	#0,d0
.t1a:	jsr	RmnScY
	add.w	RmnBar1,d0
	add.w	RmnOY,d0
	bra.s	.put
.t2:	cmp.l	#$80080005,d1		; ASLFR_InitialWidth
	bne.s	.t3
	jsr	RmnScX
	bra.s	.put
.t3:	cmp.l	#$80080006,d1		; ASLFR_InitialHeight
	bne.s	.t
	jsr	RmnScY
.put:	move.l	d0,-4(a0)
	bra.s	.t
.x:	movem.l	(sp)+,d0-d1/a0
	rts

; ---- A0 = one of the menu's pictures (planar data) -> NE: its redrawn copy for this size is
; RmnDrawImage's (RmnImageUse); EQ: none (RmnImage then). Keeps every register.
bm_hires:
	movem.l	d0-d1/a0-a2,-(sp)
	moveq	#4,d1			; 1080: 2 x 4 blocks
	cmp.l	#$00020004,RmnBX	; RmnBX, RmnBY
	beq.s	.sz
	moveq	#8,d1			; 720: 1 x 2
	cmp.l	#$00010002,RmnBX
	bne.s	.no
.sz:	lea	bm_hrtab,a2
.f:	move.l	(a2),d0
	beq.s	.no
	cmp.l	a0,d0
	beq.s	.use
	lea	12(a2),a2
	bra.s	.f
.use:	move.l	(a2,d1.w),a1
	jsr	RmnImageUse
	tst.l	d0
	bra.s	.x
.no:	moveq	#0,d0
.x:	movem.l	(sp)+,d0-d1/a0-a2
	rts

; close the libraries (classic menu, or at the end)
bm_libs:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	4.w,a6
	lea	RmnGfx,a0
	moveq	#4-1,d1			; RmnGfx, RmnInt, RmnP96, RmnDisk
.l:	move.l	(a0),d0
	beq.s	.n
	clr.l	(a0)
	move.l	a0,-(sp)
	move.l	d0,a1
	jsr	-414(a6)		; CloseLibrary
	move.l	(sp)+,a0
.n:	addq.l	#4,a0
	dbf	d1,.l
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

; ---- TallBevel with the big menu on: a GadToolsBox bevel (A0 = RastPort, A1 = DrawBevelBoxA's
; tags, A6 = GadToolsBase, D0/D1 = layout x, y + the window border D4/D5, D2/D3 = layout w, h)
; drawn by GadTools at its scaled place and size (thin lines, the screen's own).
bm_bevel:
	movem.l	d0-d7/a0-a6,-(sp)
	move.w	d3,d7			; d7 = h
	move.w	d4,RmnBl		; the window's border
	move.w	d5,RmnBt
	sub.w	d4,d0			; d0 = x
	sub.w	d5,d1
	move.w	d1,d5			; d5 = y
	move.w	d2,d1
	jsr	RmnSpX
	move.w	d1,d2			; d2 = w'
	jsr	RmnScX
	add.w	RmnBl,d0
	move.w	d0,d4			; d4 = x'
	move.w	d5,d0
	move.w	d7,d1
	jsr	RmnSpY
	move.w	d1,d3			; d3 = h'
	jsr	RmnScY
	add.w	RmnBt,d0
	move.w	d0,d1			; d1 = y'
	move.w	d4,d0
	ext.l	d0
	ext.l	d1
	ext.l	d2
	ext.l	d3
	jsr	-120(a6)		; DrawBevelBoxA
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; ---- TallIText with the big menu on: PrintIText (A0 = RastPort, A1 = an IntuiText chain, D0/D1 =
; the window's border, A6 = Intuition). Each IntuiText's LeftEdge and TopEdge are scaled the first
; time it is drawn (RmnITexts remembers every one it has done), then the chain is printed as is.
bm_itext:
	movem.l	a0,-(sp)
	lea	bm_ithd,a0
	move.l	a1,(a0)
	jsr	RmnITexts
	movem.l	(sp)+,a0
	jmp	-216(a6)		; PrintIText

; ---- the logo's DrawImage (the menu's call: A6 = Intuition, A0 = RastPort, A1 = Image, D0 = x in
; the window, D1 = y in the window + the screen font's height). Big: the redrawn (or scaled) copy
; at the scaled place inside the window's border; the 4:3 side borders drawn again (cheap); the
; menu strip's labels in one column (RmnMenuAlign).
bm_image:
	tst.b	bm_on
	bne.s	.big
	jmp	-114(a6)		; DrawImage
.big:	movem.l	d0-d3/a0-a2,-(sp)
	move.l	MSX2Wnd,d0
	beq.s	.na
	move.l	d0,a0
	move.l	MSX2Menus,d0
	beq.s	.na
	move.l	d0,a1
	jsr	RmnMenuAlign
.na:	movem.l	(sp),d0-d3/a0-a2	; the arguments again
	IFD	BIGDBG
	cmp.l	#$10,bm_dbg
	bcc.s	.logd
	BMSTEP	$10
.logd:
	ENDC
	move.l	Scr,a0
	jsr	RmnBorders
	moveq	#0,d2
	move.b	36(a0),d2		; sc_WBorLeft = the window's BorderLeft
	moveq	#0,d3
	move.b	35(a0),d3		; sc_WBorTop
	add.w	bm_fy,d3
	addq.w	#1,d3			; the window's BorderTop (title bar)
	sub.w	d2,d0			; x inside the border
	sub.w	d3,d1			; y inside it: y + font = y + 8 at 1x, so y - 1 - WBorTop
	move.l	16(sp),a0		; the RastPort
	jsr	RmnDrawImage
	movem.l	(sp)+,d0-d3/a0-a2
	rts

; ---- The title bars' close and depth gadgets (5.7, as Arnold's big menu, 28 Nov 2026).
; Intuition's own (sysiclass) are as tall as the big font's title bar but keep their normal width:
; thin slivers. On the big screen the menu's windows open without them (bm_tbinit clears
; WFLG_CLOSEGADGET / WFLG_DEPTHGADGET in their tag lists) and get buttongclass gadgets of the
; system types instead (GA_SysGType, V39: Intuition treats them as the real close and depth), with
; an image of a class made here, drawn at the title bar's size: raised bevel, the close square, the
; depth pair; FILLPEN when the window is active, BACKGROUNDPEN when not. Width 1.25 x the title
; bar's height. Titles of windows with a close gadget get leading spaces to clear it.
BM_TBN		=6			; windows with our gadgets open at once
BM_TBSZ		=20			; a slot: window, close image, gadget, depth image, gadget
BM_TTLSZ	=768			; the spaced titles
BM_TSP		=3			; spaces: 1.25 x (font height + 3) / (font height / 2), +1, at 24 and 36

bm_tbinit:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	RmnInt,a6
	suba.l	a0,a0
	lea	bm_imgcn(pc),a1
	suba.l	a2,a2
	moveq	#4,d0			; instance: the image's kind (0 close, 1 depth)
	moveq	#0,d1
	jsr	-678(a6)		; MakeClass
	move.l	d0,bm_tbcls
	beq	.x			; none: Intuition's own gadgets, as before
	move.l	d0,a0
	move.l	#bm_tbdisp,8(a0)	; cl_Dispatcher.h_Entry
	lea	bm_wtl,a2
	lea	bm_wfl,a3
	lea	bm_ttl,a4
	lea	BM_TTLSZ(a4),a5
.w:	move.l	(a2)+,d0
	beq	.x
	move.l	d0,a0
	moveq	#0,d3			; WA_Flags' close and depth bits
.t:	move.l	(a0),d1
	beq.s	.tt
	cmp.l	#$8000006B,d1		; WA_Flags
	bne.s	.tn
	move.l	4(a0),d3
	and.l	#$0000000C,d3		; WFLG_DEPTHGADGET 4, WFLG_CLOSEGADGET 8
	and.l	#$FFFFFFF3,4(a0)
.tn:	addq.l	#8,a0
	bra.s	.t
.tt:	cmp.l	#MSX2WindowTags,-4(a2)
	bne.s	.tm
	bclr	#2,d3			; the main window is alone on its screen: no depth gadget
.tm:	move.b	d3,(a3)+
	btst	#3,d3
	beq.s	.w
	move.l	-4(a2),a0		; a close gadget: the title gets the spaces
.u:	move.l	(a0),d1
	beq.s	.w
	cmp.l	#$8000006E,d1		; WA_Title
	beq.s	.ut
	addq.l	#8,a0
	bra.s	.u
.ut:	move.l	4(a0),d0
	beq.s	.w
	move.l	d0,a1
	move.l	a4,d2			; the new title
	moveq	#BM_TSP-1,d1
.sp:	cmp.l	a5,a4
	bcc.s	.w			; pool full: the title as it was
	move.b	#' ',(a4)+
	dbf	d1,.sp
.cp:	cmp.l	a5,a4
	bcc.s	.w
	move.b	(a1)+,(a4)+
	bne.s	.cp
	move.l	d2,4(a0)
	bra	.w
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; TallOWin with the big menu on: OpenWindowTagList (A0 = 0, A1 = the window's tags, A6 = Intuition),
; then our close / depth gadgets for the windows that had Intuition's.
bm_owin:
	movem.l	d1-d7/a0-a6,-(sp)
	move.l	a1,a3
	jsr	-606(a6)		; OpenWindowTagList
	tst.l	d0
	beq.s	.x
	tst.l	bm_tbcls
	beq.s	.x
	lea	bm_wtl,a0
	moveq	#0,d1
.f:	move.l	(a0)+,d2
	beq.s	.x
	cmp.l	d2,a3
	beq.s	.h
	addq.w	#1,d1
	bra.s	.f
.h:	lea	bm_wfl,a0
	move.b	(a0,d1.w),d2
	beq.s	.x
	move.l	d0,a0
	bsr	bm_tbadd
.x:	movem.l	(sp)+,d1-d7/a0-a6
	rts

; TallCWin with the big menu on: CloseWindow (A0, A6 = Intuition), then our gadgets of that window.
bm_cwin:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	a0,d7
	jsr	-72(a6)			; CloseWindow
	tst.l	d7
	beq.s	.x
	lea	bm_tbs,a3
	moveq	#BM_TBN-1,d6
.s:	cmp.l	(a3),d7
	bne.s	.n
	clr.l	(a3)
	lea	4(a3),a2
	moveq	#4-1,d5			; gadgets first, then their images
	lea	bm_tbord(pc),a4
.d:	move.w	(a4)+,d0
	move.l	(a2,d0.w),d1
	beq.s	.dn
	clr.l	(a2,d0.w)
	move.l	d1,a0
	jsr	-642(a6)		; DisposeObject
.dn:	dbf	d5,.d
.n:	lea	BM_TBSZ(a3),a3
	dbf	d6,.s
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
bm_tbord:	dc.w	4,12,0,8	; close gadget, depth gadget, close image, depth image

; A0 = a window just opened, D2 = its WA_Flags close / depth bits, A6 = Intuition
bm_tbadd:
	movem.l	d0-d7/a0-a6,-(sp)
	move.l	a0,a4
	lea	bm_tbs,a3
	moveq	#BM_TBN-1,d7
.s:	tst.l	(a3)
	beq.s	.fr
	lea	BM_TBSZ(a3),a3
	dbf	d7,.s
	bra.s	.x			; no slot: no gadgets (never: at most 3 windows at once)
.fr:	moveq	#0,d5
	move.b	55(a4),d5		; h = the window's BorderTop (the title bar)
	move.l	d5,d4			; (whole longs: they go into the tags)
	lsr.w	#2,d4
	add.w	d5,d4			; w = 1.25 h
	moveq	#0,d6			; close
	btst	#3,d2
	beq.s	.dp
	bsr.s	bm_tbone
.dp:	moveq	#1,d6			; depth
	btst	#2,d2
	beq.s	.dn
	bsr.s	bm_tbone
.dn:	move.l	a4,(a3)
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts

; one gadget: D6 = 0 close / 1 depth, D4 = w, D5 = h, A4 = the window, A3 = its slot
bm_tbone:
	lea	-80(sp),sp
	move.l	sp,a2
	move.l	#$80020003,(a2)		; IA_Width
	move.l	d4,4(a2)
	move.l	#$80020004,8(a2)	; IA_Height
	move.l	d5,12(a2)
	clr.l	16(a2)
	move.l	bm_tbcls,a0
	suba.l	a1,a1
	jsr	-636(a6)		; NewObjectA
	tst.l	d0
	beq	.x
	move.w	d6,d3
	lsl.w	#3,d3
	move.l	d0,4(a3,d3.w)		; the image
	move.l	d0,a1
	move.l	bm_tbcls,a0
	move.w	32(a0),d1		; cl_InstOffset
	move.w	d6,(a1,d1.w)		; its kind
	move.l	sp,a2
	move.l	#$80030001,(a2)		; GA_Left 0 (close)
	moveq	#0,d1
	tst.w	d6
	beq.s	.l
	move.l	#$80030002,(a2)		; GA_RelRight -(w - 1) (depth)
	moveq	#1,d1
	sub.l	d4,d1
.l:	move.l	d1,4(a2)
	move.l	#$80030003,8(a2)	; GA_Top
	clr.l	12(a2)
	move.l	#$80030005,16(a2)	; GA_Width
	move.l	d4,20(a2)
	move.l	#$80030007,24(a2)	; GA_Height
	move.l	d5,28(a2)
	move.l	#$8003000A,32(a2)	; GA_Image
	move.l	d0,36(a2)
	move.l	#$8003001A,40(a2)	; GA_TopBorder
	moveq	#1,d1
	move.l	d1,44(a2)
	move.l	#$80030016,48(a2)	; GA_RelVerify
	move.l	d1,52(a2)
	move.l	#$8003001E,56(a2)	; GA_SysGType: GTYP_CLOSE $80 / GTYP_WDEPTH $40
	move.l	#$80,d1
	tst.w	d6
	beq.s	.g
	moveq	#$40,d1
.g:	move.l	d1,60(a2)
	clr.l	64(a2)
	suba.l	a0,a0
	lea	bm_btncn(pc),a1
	jsr	-636(a6)		; NewObjectA
	tst.l	d0
	bne.s	.ok
	move.l	4(a3,d3.w),a0		; no gadget: the image goes
	clr.l	4(a3,d3.w)
	jsr	-642(a6)		; DisposeObject
	bra.s	.x
.ok:	move.l	d0,8(a3,d3.w)
	move.l	d0,a1
	move.l	a4,a0
	moveq	#0,d0			; in front of the drag bar
	moveq	#1,d1
	suba.l	a2,a2
	jsr	-438(a6)		; AddGList
	move.l	8(a3,d3.w),a0
	move.l	a4,a1
	suba.l	a2,a2
	moveq	#1,d0
	jsr	-432(a6)		; RefreshGList
.x:	lea	80(sp),sp
	rts

; the image class's dispatcher (a Hook: A0 = the class, A2 = the object, A1 = the message).
; IM_DRAW / IM_DRAWFRAME drawn here, everything else by imageclass.
bm_tbdisp:
	move.l	(a1),d0
	cmp.l	#$202,d0		; IM_DRAW
	beq.s	.d
	cmp.l	#$206,d0		; IM_DRAWFRAME
	beq.s	.d
	move.l	24(a0),a0		; cl_Super
	move.l	8(a0),-(sp)		; its h_Entry, A1 / A2 as they are
	rts
.d:	bsr.s	bm_tbdraw
	moveq	#0,d0
	rts

; impDraw (A1): +4 RastPort, +8/+10 offset x/y, +12 state, +16 DrawInfo. Locals on the stack (A3):
; Intuition may draw border gadgets from the input task while the menu draws its own.
TBX0	=0
TBY0	=2
TBX1	=4
TBY1	=6
TBW	=8
TBH	=10
TBL	=12			; line width
TBBG	=14
TBINK	=16
TBHI	=18			; top / left edge (raised: shine)
TBLO	=20			; bottom / right edge (raised: shadow)
TBIN	=22			; inside the close square and the front window
TBCX	=24
TBCY	=26
TBBW	=28
TBBH	=30
TBAX	=32
TBAY	=34
TBOX	=36
TBOY	=38
TBLOC	=40
bm_tbdraw:
	movem.l	d0-d7/a0-a6,-(sp)
	lea	-TBLOC(sp),sp
	move.l	sp,a3
	move.l	16(a1),d0
	beq	.x
	move.l	d0,a0
	move.l	4(a0),a4		; dri_Pens
	move.l	4(a1),a5		; the RastPort
	move.l	RmnGfx,a6
	move.w	(a2),d0			; ig_LeftEdge + offset
	add.w	8(a1),d0
	move.w	d0,TBX0(a3)
	move.w	2(a2),d1
	add.w	10(a1),d1
	move.w	d1,TBY0(a3)
	move.w	4(a2),d2
	move.w	d2,TBW(a3)
	move.w	6(a2),d3
	move.w	d3,TBH(a3)
	add.w	d2,d0
	subq.w	#1,d0
	move.w	d0,TBX1(a3)
	add.w	d3,d1
	subq.w	#1,d1
	move.w	d1,TBY1(a3)
	move.w	d3,d0
	lsr.w	#4,d0			; lines: h / 16, at least 1
	bne.s	.l1
	moveq	#1,d0
.l1:	move.w	d0,TBL(a3)
	move.l	12(a1),d0		; state
	moveq	#0,d6			; selected
	cmp.l	#1,d0			; IDS_SELECTED
	beq.s	.sel
	cmp.l	#6,d0			; IDS_INACTIVESELECTED
	bne.s	.ns
.sel:	moveq	#1,d6
.ns:	move.w	10(a4),d1		; FILLPEN (active)
	cmp.l	#5,d0			; IDS_INACTIVENORMAL
	beq.s	.ia
	cmp.l	#6,d0
	bne.s	.ac
.ia:	move.w	14(a4),d1		; BACKGROUNDPEN
.ac:	move.w	d1,TBBG(a3)
	move.w	6(a4),d2		; SHINEPEN
	move.w	8(a4),d3		; SHADOWPEN
	tst.w	d6
	bne.s	.sd
	move.w	d3,TBINK(a3)
	move.w	d2,TBHI(a3)
	move.w	d3,TBLO(a3)
	move.w	d2,TBIN(a3)
	bra.s	.dr
.sd:	move.w	d2,TBINK(a3)		; pressed: sunk, the glyph light
	move.w	d3,TBHI(a3)
	move.w	d2,TBLO(a3)
	move.w	d1,TBIN(a3)
.dr:	move.w	TBBG(a3),d0		; the face
	movem.w	TBX0(a3),d1-d4		; x0 y0 x1 y1
	bsr	bm_tbr
	move.w	TBHI(a3),d0		; top edge
	move.w	d2,d4
	add.w	TBL(a3),d4
	subq.w	#1,d4
	bsr	bm_tbr
	move.w	TBY1(a3),d4		; left edge
	move.w	d1,d3
	add.w	TBL(a3),d3
	subq.w	#1,d3
	bsr	bm_tbr
	move.w	TBLO(a3),d0		; bottom edge
	movem.w	TBX0(a3),d1-d4
	move.w	d4,d2
	sub.w	TBL(a3),d2
	addq.w	#1,d2
	bsr	bm_tbr
	movem.w	TBX0(a3),d1-d4		; right edge
	move.w	d3,d1
	sub.w	TBL(a3),d1
	addq.w	#1,d1
	bsr	bm_tbr
	move.w	TBW(a3),d0		; the middle
	lsr.w	#1,d0
	add.w	TBX0(a3),d0
	move.w	d0,TBCX(a3)
	move.w	TBH(a3),d0
	lsr.w	#1,d0
	add.w	TBY0(a3),d0
	move.w	d0,TBCY(a3)
	move.w	TBL(a3),d7		; d7 = line width
	move.l	bm_tbcls,a0
	move.w	32(a0),d0
	tst.w	(a2,d0.w)
	bne.s	.depth
; close: a square 0.6 h across, dark frame, light inside
	moveq	#0,d5
	move.w	TBH(a3),d5
	mulu	#3,d5
	divu	#10,d5			; s
	move.w	TBCX(a3),d1
	sub.w	d5,d1
	move.w	TBCY(a3),d2
	sub.w	d5,d2
	move.w	TBCX(a3),d3
	add.w	d5,d3
	subq.w	#1,d3
	move.w	TBCY(a3),d4
	add.w	d5,d4
	subq.w	#1,d4
	move.w	TBINK(a3),d0
	bsr	bm_tbr
	add.w	d7,d1
	add.w	d7,d2
	sub.w	d7,d3
	sub.w	d7,d4
	move.w	TBIN(a3),d0
	bsr	bm_tbr
	bra	.x
; depth: a window behind (outline) and one in front (filled)
.depth:	moveq	#0,d0
	move.w	TBW(a3),d0
	add.w	d0,d0
	divu	#5,d0
	move.w	d0,TBBW(a3)		; bw = 2/5 w
	moveq	#0,d0
	move.w	TBH(a3),d0
	add.w	d0,d0
	divu	#5,d0
	move.w	d0,TBBH(a3)		; bh = 2/5 h
	move.w	TBW(a3),d0
	lsr.w	#3,d0
	move.w	d0,TBOX(a3)		; ox = w / 8
	move.w	TBH(a3),d0
	lsr.w	#3,d0
	move.w	d0,TBOY(a3)		; oy = h / 8
	move.w	TBCX(a3),d0		; ax = cx - bw/2 - ox/2 - l
	move.w	TBBW(a3),d1
	lsr.w	#1,d1
	sub.w	d1,d0
	move.w	TBOX(a3),d1
	lsr.w	#1,d1
	sub.w	d1,d0
	sub.w	d7,d0
	move.w	d0,TBAX(a3)
	move.w	TBCY(a3),d0		; ay = cy - bh/2 - oy/2 - l
	move.w	TBBH(a3),d1
	lsr.w	#1,d1
	sub.w	d1,d0
	move.w	TBOY(a3),d1
	lsr.w	#1,d1
	sub.w	d1,d0
	sub.w	d7,d0
	move.w	d0,TBAY(a3)
	move.w	TBBG(a3),d6		; behind: outline on the face
	bsr.s	.win
	move.w	TBOX(a3),d0		; in front: further right and down, filled light
	add.w	d7,d0
	add.w	d0,TBAX(a3)
	move.w	TBOY(a3),d0
	add.w	d7,d0
	add.w	d0,TBAY(a3)
	move.w	TBIN(a3),d6
	bsr.s	.win
.x:	lea	TBLOC(sp),sp
	movem.l	(sp)+,d0-d7/a0-a6
	rts
; a small window at TBAX/TBAY, bw x bh: frame in ink, inside d6
.win:	move.w	TBAX(a3),d1
	move.w	TBAY(a3),d2
	move.w	d1,d3
	add.w	TBBW(a3),d3
	subq.w	#1,d3
	move.w	d2,d4
	add.w	TBBH(a3),d4
	subq.w	#1,d4
	move.w	TBINK(a3),d0
	bsr.s	bm_tbr
	add.w	d7,d1
	add.w	d7,d2
	sub.w	d7,d3
	sub.w	d7,d4
	move.w	d6,d0
	bra	bm_tbr

; a filled box: D0 = pen, D1-D4 = x0 y0 x1 y1 (words), A5 = RastPort, A6 = graphics. Empty: nothing.
bm_tbr:
	movem.l	d0-d4/a0-a1,-(sp)
	cmp.w	d1,d3
	blt.s	.x
	cmp.w	d2,d4
	blt.s	.x
	move.l	a5,a1
	and.l	#$FFFF,d0
	jsr	-342(a6)		; SetAPen
	movem.l	4(sp),d1-d4
	move.l	a5,a1
	move.w	d1,d0
	ext.l	d0
	move.w	d2,d1
	ext.l	d1
	move.w	d3,d2
	ext.l	d2
	move.w	d4,d3
	ext.l	d3
	jsr	-306(a6)		; RectFill
.x:	movem.l	(sp)+,d0-d4/a0-a1
	rts

bm_imgcn:	dc.b	"imageclass",0
bm_btncn:	dc.b	"buttongclass",0
	even

; ---- after CLOSEDOWNSCREEN (hook in QUITAR): the pictures, the font, the libraries
bm_exit:
	tst.b	bm_on
	beq.s	.x
	BMSTEP	$20
	movem.l	d0-d1/a0-a1/a6,-(sp)
	move.l	bm_tbcls,d0		; the title gadgets' image class (its objects went with the windows)
	beq.s	.nc
	clr.l	bm_tbcls
	move.l	d0,a0
	move.l	RmnInt,a6
	jsr	-714(a6)		; FreeClass
.nc:	movem.l	(sp)+,d0-d1/a0-a1/a6
	jsr	RmnFreeAll
	bsr	bm_libs
	sf	bm_on
.x:	rts

; ---- PROGDIR:AmiMSX.config -> bm_classic ("Menu = Classic"). No file, no line: the big menu.
bm_config:
	movem.l	d0-d4/a0-a2/a6,-(sp)
	sf	bm_classic
	bsr	bm_cfgread		; d3 = bytes in bm_buf
	ble	.x
	lea	bm_buf,a0
	clr.b	(a0,d3.l)		; the end
.line:	move.b	(a0),d0			; a line: blanks, the key, blanks, "=", blanks, the value
	beq	.x
	cmp.b	#" ",d0
	beq.s	.sk
	cmp.b	#9,d0
	bne.s	.key
.sk:	addq.l	#1,a0
	bra.s	.line
.key:	lea	bm_kmenu(pc),a1
	bsr.s	.word
	beq.s	.next
	move.b	(a0),d0			; "Classic"
	or.b	#$20,d0
	cmp.b	#"c",d0
	bne.s	.next
	st	bm_classic
.next:	move.b	(a0)+,d0		; to the next line
	beq.s	.x
	cmp.b	#10,d0
	bne.s	.next
	bra.s	.line
.x:	movem.l	(sp)+,d0-d4/a0-a2/a6
	rts
; A0 at a line's first word, A1 = a key -> NE: it is the key, A0 after "=" and blanks
.word:	move.b	(a1)+,d1
	beq.s	.wend
	or.b	#$20,d1
	move.b	(a0),d0
	or.b	#$20,d0
	cmp.b	d1,d0
	bne.s	.wno
	addq.l	#1,a0
	bra.s	.word
.wend:	bsr.s	.blank
	cmp.b	#"=",(a0)
	bne.s	.wno
	addq.l	#1,a0
	bsr.s	.blank
	moveq	#1,d0
	rts
.wno:	moveq	#0,d0
	rts
.blank:	cmp.b	#" ",(a0)
	beq.s	.b1
	cmp.b	#9,(a0)
	bne.s	.b2
.b1:	addq.l	#1,a0
	bra.s	.blank
.b2:	rts

; the config file into bm_buf -> D3 = its bytes (0: none, empty, or unreadable; -1: too big).
; No requesters (pr_WindowPtr -1). Keeps D0-D2/A0-A6.
bm_cfgread:
	movem.l	d0-d2/d4-d5/a0-a1/a5-a6,-(sp)
	bsr	bm_noreq
	moveq	#0,d5
	move.l	_DOSBASE,d0
	beq.s	.x
	move.l	d0,a6
	move.l	#bm_cfgn,d1
	move.l	#1005,d2		; MODE_OLDFILE
	jsr	-30(a6)			; Open
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#bm_buf,d2
	move.l	#BM_BUFSZ,d3
	jsr	-42(a6)			; Read
	move.l	d0,d5
	move.l	d4,d1
	jsr	-36(a6)			; Close
	cmp.l	#BM_BUFSZ,d5		; full: maybe more, too big
	bcs.s	.x
	moveq	#-1,d5
.x:	bsr	bm_req
	move.l	d5,d3
	movem.l	(sp)+,d0-d2/d4-d5/a0-a1/a5-a6
	rts

; no DOS requesters while the config is read (pr_WindowPtr -1), then as it was
bm_noreq:
	movem.l	d0-d1/a0-a1/a6,-(sp)
	sub.l	a1,a1
	move.l	4.w,a6
	jsr	-294(a6)		; FindTask
	move.l	d0,a0
	move.l	$b8(a0),bm_winptr	; pr_WindowPtr
	moveq	#-1,d0
	move.l	d0,$b8(a0)
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts
bm_req:	movem.l	d0-d1/a0-a1/a6,-(sp)
	sub.l	a1,a1
	move.l	4.w,a6
	jsr	-294(a6)
	move.l	d0,a0
	move.l	bm_winptr,$b8(a0)
	movem.l	(sp)+,d0-d1/a0-a1/a6
	rts

	IFD	BIGDBG
; test: PROGDIR:bigmenu.log = step, ModeID, width, height, depth, X, Y, font height (hex)
bm_dbgw:
	movem.l	d0-d7/a0-a6,-(sp)
	movem.l	bm_mode,d0-d3
	movem.l	d0-d3,bm_dbg+4
	move.l	RmnSXn,bm_dbg+4*5	; SXn, SXd
	move.l	RmnSYn,bm_dbg+4*6	; SYn, SYd
	moveq	#0,d0
	move.w	RmnFontH,d0
	move.l	d0,bm_dbg+4*7
	move.l	RtgAutoID,bm_dbg+4*8	; (5.7) RtgFind's mode, the play mode, from where
	move.l	RtgModeID,bm_dbg+4*9
	moveq	#0,d0
	move.b	RtgMFrom,d0
	move.l	d0,bm_dbg+4*10
	move.l	PrefRtgMode,bm_dbg+4*11	; and the prefs' mode
	lea	bm_dbg,a0
	lea	bm_dbgt,a1
	moveq	#BM_DBGN-1,d2
.l:	move.l	(a0)+,d0
	moveq	#8-1,d1
.h:	rol.l	#4,d0
	move.b	d0,d3
	and.b	#15,d3
	add.b	#"0",d3
	cmp.b	#"9",d3
	bls.s	.d
	addq.b	#7,d3
.d:	move.b	d3,(a1)+
	dbf	d1,.h
	move.b	#" ",(a1)+
	dbf	d2,.l
	move.b	#10,-1(a1)
	move.l	_DOSBASE,a6
	move.l	#bm_dbgname,d1
	move.l	#1006,d2		; MODE_NEWFILE
	jsr	-30(a6)
	move.l	d0,d4
	beq.s	.x
	move.l	d4,d1
	move.l	#bm_dbgt,d2
	moveq	#BM_DBGN*9,d3
	jsr	-48(a6)			; Write
	move.l	d4,d1
	move.l	#RtgMLabel,d2		; (5.7) and the menu's mode line
	moveq	#RTGMLBL,d3
	jsr	-48(a6)
	move.l	d4,d1
	jsr	-36(a6)
.x:	movem.l	(sp)+,d0-d7/a0-a6
	rts
bm_dbgname:	dc.b	"PROGDIR:bigmenu.log",0
	even
	ENDC

bm_ngads:				; NewGadget table, its gadget kinds, how many
	dc.l	MC68020NGads,MC68020GTypes,MC68020_CNT
	dc.l	MSX2NGads,MSX2GTypes,MSX2_CNT
	dc.l	ErrormfmNGads,ErrormfmGTypes,Errormfm_CNT
	dc.l	ErrorNGads,ErrorGTypes,Error_CNT
	dc.l	QuitNGads,QuitGTypes,Quit_CNT
	dc.l	NOMEMNGads,NOMEMGTypes,NOMEM_CNT
	dc.l	REGONGads,REGOGTypes,REGO_CNT
	dc.l	MSXvirtualNGads,MSXvirtualGTypes,MSXvirtual_CNT
	dc.l	QuitMVDNGads,QuitMVDGTypes,QuitMVD_CNT
	dc.l	DelMVDNGads,DelMVDGTypes,DelMVD_CNT
	dc.l	AGAChipNGads,AGAChipGTypes,AGAChip_CNT
	dc.l	PokeNGads,PokeGTypes,Poke_CNT
	dc.l	CartNotIDNGads,CartNotIDGTypes,CartNotID_CNT
	dc.l	DebugNGads,DebugGTypes,Debug_CNT
	dc.l	OverwriteNGads,OverwriteGTypes,Overwrite_CNT
	dc.l	AddressesNGads,AddressesGTypes,Addresses_CNT
	dc.l	UnProtectNGads,UnProtectGTypes,UnProtect_CNT
	dc.l	AboutNGads,AboutGTypes,About_CNT
	dc.l	MatraNGads,MatraGTypes,Matra_CNT
	dc.l	0
bm_gfxn:	dc.b	"graphics.library",0
bm_intn:	dc.b	"intuition.library",0
bm_p96n:	dc.b	"Picasso96API.library",0
bm_pixn:	dc.b	"rmpixel.font",0	; the Pixel font, made at run time (never on disk)
bm_cfgn:	dc.b	"PROGDIR:AmiMSX.config",0
bm_kmenu:	dc.b	"Menu",0		; the config's word
	even
	include	"rtgmenu.s"

	SECTION	BigMenuData,DATA
bm_on:		dc.b	0		; the menu is big
bm_classic:	dc.b	0		; "Menu = Classic"
bm_fy:		dc.w	8		; the menu font's height
	cnop	0,4
bm_mode:	dc.l	0,0,0,0		; ModeID, width, height, depth
bm_want:	dc.l	0		; the height asked: 1080, then 720
bm_winptr:	dc.l	0
bm_ithd:	dc.l	0,0		; bm_itext: the chain for RmnITexts
	include	"rtgmenu_data.s"
	cnop	0,4
bm_pix36:	incbin	"Gfx/rmfont_18x36.bin"	; rtg-framework tools/menufont.py (z00p)
	cnop	0,4
bm_pix24:	incbin	"Gfx/rmfont_12x24.bin"
	cnop	0,4
bm_mk36:	incbin	"Gfx/rmmark_18x36.bin"	; the menu's tick and Amiga key (menufont.py)
	cnop	0,4
bm_mk24:	incbin	"Gfx/rmmark_12x24.bin"
bm_mtags:	dc.l	$80080031,0		; GTMN_TextAttr (the menu's)
	dc.l	$80080041,RmnChkImg	; GTMN_Checkmark
	dc.l	$80080042,RmnKeyImg	; GTMN_AmigaKey
	dc.l	0
bm_wtags:	dc.l	$80000093,0		; WA_NewLookMenus (the menu's)
	dc.l	$8000006D,RmnChkImg	; WA_Checkmark
	dc.l	$80000094,RmnKeyImg	; WA_AmigaKey
	dc.l	0
	cnop	0,4
bm_hrtab:				; the picture, its redraw at 1080, at 720
	dc.l	MSXPIC,bm_hlogo1,bm_hlogo7
	dc.l	0
	cnop	0,4			; tools/bigmenu_art.py
bm_hlogo1:	incbin	"Gfx/hires_msxlogo_1080.bin"
	cnop	0,4
bm_hlogo7:	incbin	"Gfx/hires_msxlogo_720.bin"
	even

bm_wtl:		dc.l	MC68020WindowTags,MSX2WindowTags,ErrormfmWindowTags,ErrorWindowTags
		dc.l	QuitWindowTags,NOMEMWindowTags,REGOWindowTags,LoaddecWindowTags
		dc.l	MSXvirtualWindowTags,QuitMVDWindowTags,DelMVDWindowTags,AGAChipWindowTags
		dc.l	PokeWindowTags,CartNotIDWindowTags,DebugWindowTags,OverwriteWindowTags
		dc.l	AddressesWindowTags,UnProtectWindowTags,AboutWindowTags,MatraWindowTags
		dc.l	0			; every GadToolsBox window (bm_tbinit, bm_owin)
BM_NWT		=(*-bm_wtl)/4-1
bm_tbcls:	dc.l	0		; the title gadgets' image class

	SECTION	BigMenuBss,BSS
bm_wfl:		ds.b	BM_NWT		; each window's WFLG_DEPTHGADGET / WFLG_CLOSEGADGET as it was
	even
bm_tbs:		ds.b	BM_TBN*BM_TBSZ	; windows with our title gadgets
bm_ttl:		ds.b	BM_TTLSZ	; titles with the spaces
	IFD	BIGDBG
bm_dbg:		ds.l	BM_DBGN
bm_dbgt:	ds.b	BM_DBGN*9
	ENDC
BM_BUFSZ	=2048
bm_buf:		ds.b	BM_BUFSZ+2
	SECTION	BigMenuChip,BSS_C
BMK_BUFSZ	=1024			; the tick and Amiga key, 2 planes each (720 bytes at 1080)
bm_mkbuf:	ds.b	BMK_BUFSZ
	SECTION	MSX2,CODE

# Display on AGA

*Reading notes.* The examples come from AmiMSX, which converts the MSX video chip (the VDP) into AGA bitplanes and builds a copper list for every frame. "Commit" references name the AmiMSX development repository. The public repository carries squashed commits, so there the build switch and the symbol name are the stable things to look up; the `Docs/agent_notes/` files are working notes kept in the development repository only. Lessons marked *4.2* are fixes made after the 4.1.2 release.

## Copper lists built per frame, and racing the beam on fast CPUs

### A page switch shown a frame late (Barbarian's fighters vanish every second frame)

**Problem.** In Barbarian (MSX2, SCREEN 5) the fighters were missing or see-through in every second Amiga frame on a PiStorm A1200. A normal WinUAE capture did not show it (chapter 06 explains why). In 12 consecutive live frames from the unfixed build, one fighter was missing in 7 of them.

**What the game does** (read from a reference-emulator log). The fighters are not sprites. They are drawn into a bitmap with triple-buffered pages 0 to 2; page 3 holds the clean arena. The game runs at 25 frames a second. In the frame where it flips, everything happens in the top border after the vertical blank. About line 22 it writes R#2 (the VDP's page register) to show the next page. About line 29 it copies the arena background over the page that was just on screen (HMMM, a VDP block copy). Then it draws the fighters into the third page with the CPU. On a real MSX the restore lands on a page that is no longer shown, so it is never visible.

**Why AmiMSX showed it.** AmiMSX runs one MSX frame, then builds the per-line copper list for that frame. The Amiga shows that list while the Z80 core runs the next MSX frame. The R#2 flip therefore reached the display one Amiga frame late. VRAM writes and VDP commands, however, go straight into the bitplanes. On a fast CPU the Z80 reaches line 29 before the beam has reached the fighters, so the Amiga frame showed the old page with its fighters just erased.

**Before** (`AmiMSX_Main_v3.1.asm`, the R#2 write handler, AmiMSX 4.1.1):

```
	AND.B	#$7F,D1
	MULU	#$400,D1
	MOVE.L	D1,PVDP2(A3)		; remember the page; the copper list
	MOVEQ	#$17,D1			; is rebuilt after the frame
	MOVE.B	VDPLinY(A3),D2
	JMP	([VDPPUNT.W,PC,D1.W*4])
```

*Source: AmiMSX 4.1.1, AmiMSX_Main_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**After** (commits 5d15cdf and 68acad3; trimmed):

```
	MOVE.L	D1,PVDP2(A3)
	TST.B	L0Arm			; armed from the list's build to the
	BEQ.S	VDP2NoL0		; next display start (MiraInter0)
	JMP	VDP2L0
VDP2NoL0:
	...
; VDP2L0 runs inside a Z80 handler, so it uses no stack.
	MOVEQ	#$60,D0
	AND.B	D2,D0			; page bits of R#2
	ADD.W	D0,D0			; page * 64 bytes
	LEA	L0Tab,A0		; line 0's pointer block for each page,
	ADD.W	D0,A0			; precomputed by L0Prep
	MOVE.L	L0Blk,A1		; line 0's block in the list ON SCREEN
	MOVE.W	L0Len,D0
VDP2L0L:
	MOVE.L	(A0)+,(A1)+		; patch it live
	DBF	D0,VDP2L0L
	...				; is the beam already in the picture?
	MOVE.L	$DFF004,D1
	LSR.L	#8,D1
	AND.W	#$1FF,D1		; beam line
	SUB.W	#IniPant,D1		; display line (about)
	BMI	VDP2L0Y			; still before the picture: done
	ADDQ.W	#4,D1			; margin: the copper may be ahead
	...				; else add a pointer event on that line
					; in a spare chip RAM slot (L0Late)
```

*Source: AmiMSX 4.1.2, AmiMSX_Main_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why.** The copper list is a program the copper runs once per frame. A change that happens after the list was built has to patch the list that is already on screen, or it arrives a frame late. `L0Prep` runs when the list is built and computes line 0's bitplane-pointer block for each of the four pages. `VDP2L0` copies the right block into the live list when R#2 is written in the border. If the beam is already inside the picture, line 0's block has run for this frame, so a second event a few lines below the beam switches the pointers there. The slot for that event is registered so that the next build clears it. The fix is skipped where it would be wrong: R#23 (vertical scroll) also changed in the border, the list already has a pointer event below line 0, or the page would wrap.

**Evidence.**
- Unfixed build, live-view capture: one fighter missing in 7 of 12 consecutive frames. Fixed build: both fighters in all 12.
- The late path fires on every flip on the 68030 configuration and in 4 of 12 frames on the WinUAE 68060 configuration (the beam is often already in the picture at the flip, even on a fast CPU). Both fighters were present in all 24 frames, and the picture below the event used the right pointers.
- Smoke regression: 15 of 15 titles, 45 of 45 captures identical to the baselines.
- Confirmed afterwards on the real PiStorm A1200: fighters and the goblin solid in play.

**Look up.** Commits c853172 (analysis), 5d15cdf, 68acad3, ed6e595, 5aa7633. Build switches `SNAPLIVE` (see chapter 06), `NOL0` (old behaviour), `L0DEBUG` (red border from the late event's line). Notes: `Docs/agent_notes/barbarian.md`. Known limits: R#23 changed in the border too, pointer splits below line 0, page wrap.

**Rule of thumb.** When the display is built from a snapshot of a finished frame but some state is written straight into the planes, a fast CPU can run ahead of the beam and mix the two. Decide for each kind of write whether it lands in the live display or in the next one, and make them agree.

### Scroll, edge sprites and tiles must change on the same Amiga frame (Lilly's Saga)

**Problem.** Lilly's Saga scrolls sideways 2 dots a frame with R#18 and hides the seam with solid sprites down both edges of the playfield, moved in step with R#18. Every fourth frame the game also shifts the tiles a whole column in VRAM. On AGA a tester saw a dark column come and go at both edges (6.0, 68030 and PiStorm). The first fix cured the edges but made the whole background jitter by a tile on a PiStorm (6.1 Test3). RTG was clean throughout: it draws the whole picture in one go.

**Before** (AmiMSX 6.0): the R#18 shift went into the copper list before the sprite pass, and the sprite pointers only after it. An Amiga frame that started in between showed the new scroll under the old sprites, so the cover slid off the seam.

**First fix** (6.1 Test3): hold the shift back and commit it with the sprite pointers, once the beam is clear of the top lines that read them (about line 45). The edges were right, but the tiles are drawn straight into the shown bitplanes. On a machine that keeps up, the render starts at the frame tick (about line 250 of 313), so the new tile column was on screen a frame before its shift: the background jumped back a tile on every coarse step.

**After** (AmiMSX 6.1, commit bf2e4a6; SCREEN 4 on AGA, sprites every frame, Smooth display off only):
```
Emula1Frame: ...  EsPass        ; before the frame wait, in idle time: the pending shift and
                                ; the sprite pass go into the hidden sprite buffer
E1FAcl:      ...  EsCommit      ; on time, after the tick, in the bottom border: the shift,
                                ; the sprite pointers and the line list switch together
RendDbOk:    ...  EsCommit      ; late frame: switch just before the tiles are drawn
```
*Source: AmiMSX 6.1, AmiMSX_Main_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission)*

**Why.** Three things make up one scrolled picture: the fine shift (BPLCON1 via the copper), the sprites covering the edges, and the tile column in the bitplanes. With single-buffered bitplanes the tiles show the moment they are drawn, so the other two must switch before the first tile row of that frame is drawn, not after. Committing in the bottom border, after the tick and before the render, puts all three in the same Amiga frame.

**Evidence.** A per-Amiga-frame log of when each part changed (debug switch EDGELOG), on a 68040 JIT rig at PAL that keeps up like a PiStorm (background a tile off % / edges out of step %): 6.0 14.9 / 99.5, Test3 22.7 / 0.6, fix 0.3 / 0.6. On the 68030/50 rig: 9.0 / 47.1, 0.5 / 2.1, 0.7 / 1.1. The tester confirmed the fix on the A1200 PiStorm.

**Look up.** AmiMSX commits eca889e (first fix) and bf2e4a6; notes `lilly-border/notes.md`. See also chapter 06, "A rig that runs late hides what an on-time machine shows".

## Bitplane fetch alignment: DDFSTRT, FMODE and the BPLCON1 delay

### The 32-bit fetch applies the scroll delay modulo 32, from the middle of a unit

**Problem.** Gradius III Legends on the MSX2+ machine (SCREEN 5, scrolled with the V9958's R#26 coarse and R#27 fine registers) showed the whole landscape 32 dots too far right for about half of every 32 dots of scroll. The wrapped part of each row appeared as a rock column at the left edge, then the picture jumped back by 32 dots. It happened in WinUAE and on the real A1200.

**Before** (`AmiMSX_Main_v3.1.asm`, `Adj5Calc`, AmiMSX 4.1.1). The data fetch started at DDFSTRT $40 for every FMODE:

```
Adj5Wrap:
	SUB.W	#32,D2
	AND.W	D1,D2			; V
	...				; delay 32k - V, 1..32
```

**After** (commit f651611; `AmiMSX_V9958_v4.asm` and `AmiMSX_Main_v3.1.asm`):

```
; DdfSync: once per rendered frame the fetch window follows FMODE.
DdfSync:
	CMP.W	#$000D,MCAGA+2		; 32-bit fetch?
	BNE.S	DdfSStd
	MOVE.W	#$0038,AdjustX+2	; DDFSTRT $38: on a unit boundary
	MOVE.W	#$00B0,AdjustX+6	; DDFSTOP $B0: still 9 units, 36 bytes
	RTS
DdfSStd:				; every other FMODE keeps $40 / $B8
	...

; Adj5Calc, tail: f = ((W-1) & 31) + 1, delay = 32 - f  (0..31)
	SUBQ.W	#1,D2
	AND.W	D1,D2
	MOVEQ	#31,D1
	AND.W	D2,D1			; f - 1
	SUB.W	D1,D2			; 32k
	LSR.W	#3,D2			; 4k bytes added to the plane pointers
	NEG.W	D1
	ADD.W	#31,D1			; delay 32 - f
	RTS
```

*Source: AmiMSX 4.1.1 and 4.1.2, AmiMSX_Main_v3.1.asm and AmiMSX_V9958_v4.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why.** With the 32-bit fetch (FMODE $D) AGA takes the BPLCON1 delay modulo the fetch width, 32 low-resolution dots, and counts it from the position of DDFSTRT inside the 16-colour-clock fetch unit. DDFSTRT $40 is 8 clocks into a unit, so the effective delay was (BPLCON1 + 16) and 31. Delays 16 to 32 behaved. Delays 1 to 15 acted as D + 16 instead of D - 16, which moves the picture 32 dots to the right. WinUAE models this (the same offset and mask), so the emulator matched the chips. At DDFSTRT $38, a unit boundary, the delay is simply BPLCON1 and 31, and all 32 offsets inside a 4-byte pointer step are reachable. The old special case for right shifts (delays 33 to 63) is gone, because delays above 31 do not exist with a 32-bit fetch. One formula now serves every plane layout, and it uses no stack.

**Evidence.** A burst of 120 consecutive frames (one MSX frame apart) of the same scene:
- Old build: 32-dot jumps, and the left column for about 55 of the 120 frames.
- New build: the rock moves 1 dot (2 capture pixels) every 3 to 4 frames through more than one full 32-dot cycle, with no jump and no column.
- Regression: of the three Gradius III Legends captures on the MSX2+ machine, two were identical and one changed, the one that had shown the bug. The 15-title smoke tier (45 captures, including Chikubi Ninja, which uses the V9958 mask and R#27) was identical to the baseline.

**Look up.** Commit f651611; `DdfSync`, `Adj5Calc`; notes `Docs/agent_notes/g3scroll.md`. Still open: the SCREEN 8 over SCREEN 5 pair split writes FMODE $D at the split under the frame's $40 window.

**Rule of thumb.** If a scroll delay jumps by exactly the fetch width, check where DDFSTRT falls inside the fetch unit for the FMODE you use, and align it to a unit boundary.

## The frame's DMACON word and the BL (blank) bit

### One frame-wide register written by every R#1 write

**Problem.** Manbow 2's title screen was completely black in WinUAE with the 68030 configuration (every capture from 12 to 36 s) and showed scattered fragments on a PiStorm. The reference emulator showed the logo.

**Before** (`AmiMSX_Main_v3.1.asm`, `VDP1`, the R#1 handler, AmiMSX 4.0):

```
VDP1NoBl:
	SF	S5Valid
	MOVE.W	#$0100,D1		; bitplane DMA off ...
	BTST	#6,D2
	BEQ.S	VDP1C0
	MOVE.W	#$8100,D1		; ... or on, from R#1 bit 6 (BL)
VDP1C0:
	MOVE.W	D1,MCOPP96+2		; the frame's DMACON word, read by the
					; copper at the TOP of the Amiga frame
	MOVE.B	D2,DVDP1(A3)
```

A BL change in the middle of the display took the same exit, after queueing a copper event.

**After** (commit 4c5ab70):

```
MiraInter0:				; the display starts
	MOVE.W	#$0100,D1		; the frame's bitplane DMA is R#1 BL
	BTST	#6,DVDP1(A3)		; as the display starts
	BEQ.S	MI0BlOff
	MOVE.W	#$8100,D1
MI0BlOff:
	MOVE.W	D1,MCOPP96+2
	...
VDP1BlOff:				; a BL change inside the display
	MOVE.B	#3,PalSplitSeen
	SF	S5Valid
	BRA.S	VDP1Set			; copper event only: MCOPP96 is not
					; touched, it keeps the state at line 0
```

*Source: AmiMSX 4.0 and 4.1, AmiMSX_Main_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why.** The title screen is a SCREEN 8 logo above line 141 and a SCREEN 5 band below it, with the display blanked around the split. Every frame the game writes R#1 like this: on in the vertical blank, off at line 141, on at 145, off at 181. AmiMSX stored the DMACON word (the master copper list's bitplane-enable word, read once at the top of the Amiga frame) on every R#1 write. The word therefore held the last write the emulated frame had made before the copper list was built, and that write was the "off" at line 181. The copper list is built at line 192, before the next vertical blank's "on", so the bitplane DMA was off for the whole Amiga frame. On the PiStorm the same word was read in the middle of a much shorter Z80 burst, which gave fragments. A mid-frame blank that only recolours (below) can never bring the planes back. Any game that blanks the bottom of its display and writes R#1 last in the frame is affected, not just this title.

**Evidence.** Before: black at every capture from 12 to 36 s on the 68030 configuration. After: the title frame is displayed (at first as scattered dots, which was the next bug, the bitmap-pair split below). A game that blanks its top band and shows the rest still shows the rest: a mid-frame "on" in a frame that started blank turns the DMA on and blanks from line 0 by colours.

**Look up.** Commit 4c5ab70; `MCOPP96`, `MiraInter0`, `VDP1`, `BlankTab`; `Docs/open_issues.md`, the Manbow 2 entry.

### Blanking a few lines in the middle of the picture

**Problem.** Lilly's Saga switches tables for two lines under its HUD with the display turned off (R#1 BL). AmiMSX ignored the mid-frame BL change, so the half-switched line showed as a dotted line at the HUD split, running into the right border.

**Fix.** Keep bitplane DMA on and recolour. A mid-frame BL change becomes an event in the per-line copper list (`AcCoRutBlank`). On AGA, outside SCREEN 8, the event is one write to BPLCON4 that selects a bank of 16 colours pre-filled with the border colour (colours 32 to 47), and one write to switch back. Elsewhere the event writes all 16 colour registers.

```
	CMP.W	#$01FC,MCAGA		; AGA, not SCREEN 8: switch the
	BNE.S	ACBlEcs			; planes to the blank bank and back
	...
	MOVE.W	#$010C,(A3)+		; BPLCON4 as the master list has it
	MOVE.W	MCAGA+10,D2
	CMP.B	#1,D1			; 1 = blank, 2 = display again
	BNE.S	ACBlOn4
	EOR.W	#$2000,D2		; bank bit: colours 32-47
ACBlOn4:
	MOVE.W	D2,(A3)+
```

*Source: AmiMSX 4.1.2, AmiMSX_Main_v3.1.asm, AcCoRutBlank (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why.** One copper MOVE per transition instead of sixteen leaves the copper time for the line's other events. **Evidence:** the stray line above the HUD is gone. Jailbreak and Zanac EX Enhanced, which blank lines at their splits, changed the same way. **Look up:** commit 756f842; `Docs/open_issues.md`, the Lilly's Saga HUD row.

## Mid-frame palette, mode and page splits

The per-line copper list (`ActCopperLine`) gives every display line that has an event a small routine: bitplane pointers for the line (page and vertical scroll), the horizontal adjust (R#18, R#25, R#27), palette changes and blanking. A page split is the Barbarian case above. Palette changes reach the screen at a frame start through the copper, so a frame is never shown with half of one palette and half of another. A mode split is harder, because the two parts need different plane layouts.

### Two bitmap modes in one frame (SCREEN 8 over SCREEN 5)

**Problem.** Manbow 2's title has a SCREEN 8 logo above display line 141 and a SCREEN 5 band below it, each with its own page and vertical scroll, switched by a line interrupt every frame. AmiMSX rendered a frame in one mode with one set of plane pointers, so the logo came out as scattered dots.

**Before.** One buffer (`SCR0`) holds the planes of the mode that rendered last. SCREEN 5 uses 4 planes of 32 KB, SCREEN 8 uses 8 planes of 16 KB, and the two layouts overlap everywhere in the buffer, so it cannot hold a SCREEN 8 page and a SCREEN 5 page at once. The mode that wins is the mode at the end of the emulated frame, which depends on when the last R#0 write lands.

**After** (4.1; design in `Docs/bitmap_mode_split.md`):
- The top page goes into its own 64 KB chip buffer (`SCREENP`: 8 planes of 256 lines of 32 bytes), converted before each render. The frame runs the top mode's copper list, and one copper event at the split line switches to the bottom mode: BPLCON0 (8 planes to 4), BPLCON4, the bottom's plane pointers and its colours.
- Entering the other mode during the split leaves the buffer alone. The game's SCREEN 8 writes made in the vertical blank flag VRAM and nothing else, so the SCREEN 5 planes survive.
- Review found that the first draft emitted the bottom's colours (about 50 MOVEs) before its plane pointers at the split line, so the pointers could arrive after the line's fetch started. The fix emits the pointers first:

```
ACBMSwFmX:
	MOVE.W	#$010C,(A3)+		; BPLCON4 as MASTERCOPPER.
	MOVE.W	MCAGA+10,(A3)+
	BSR	ACBMSwPtr		; the bottom's plane pointers before the
	CMP.B	#1,(BlankTab.L,D7.W)	; colours (review R2 2)
```

*Source: AmiMSX 4.1, AmiMSX_Main_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why.** A copper list runs in order at the beam's pace. What must be in place before the line's bitplane fetch (pointers, BPLCON0) goes first. Colours, which tolerate being a few pixels late, go after.

**Evidence.** After the DMACON fix and the split, the 68030 configuration shows the SCREEN 8 logo as a whole picture. Not solved in 4.1.2: the SCREEN 5 band below it (the START prompt) is missing. The cause is outside the display code. The V9938 interleaves SCREEN 7 and 8 across its two 64 KB banks: logical address A lives at physical (A shifted right by 1) OR ((A AND 1) shifted left by 16). AmiMSX stored VRAM linearly in those modes, so the game's SCREEN 8 copies into page 1 overwrote SCREEN 5 page 2. A second bug found on the way: VDP commands in SCREEN 5 and 7 draw only into the planes, and the flush back to VRAM on leaving the mode (`DirModoChg`) had been commented out in two mode-entry routines since the 3.1 import. That fix exists on a branch but was not merged, because on its own it made the title worse. Both are 4.2 items.

**Look up.** `Docs/bitmap_mode_split.md`; commits cbc978e, 22b4fbb, cde7b3a (unmerged flush); notes `Docs/agent_notes/manbow2.md` (branch only); `Docs/open_issues.md`, the Manbow 2 entry.

## Colour levels: mapping the source machine's palette to 12-bit and 24-bit AGA

### 3-bit levels to 4-bit nibbles: white was $EEE

**Problem.** Users saw AmiMSX's colours as brighter and whiter than the reference emulator (Barbarian's sky cream instead of salmon, Popolon's floor white). Two separate causes were found. This lesson is the one in AmiMSX. The other is the capture path (chapter 06).

**Before** (`OUT9Ab`, the palette port, AmiMSX 4.1.1):

```
	MOVE.B	D1,D2
	AND.B	#$07,D2
	LSL.B	#5,D2			; green level n -> 2n
	MOVE.W	DATPAL(A3),D1
	LSR.W	#3,D1
	LSR.B	#4,D1			; red and blue levels n -> 2n
```

The MSX palette has 3 bits per channel (levels 0 to 7). Level n became the 4-bit value 2n, so the top level was 14, white was $EEE, and every level was one step dark.

**After** (commit b43d386):

```
	MOVE.B	D1,D2
	AND.B	#$07,D2
	MOVE.B	(PalLvG-$100.L,D2.W),D2	; green: level -> $G0
	MOVEQ	#0,D1
	MOVE.B	DATPAL(A3),D1		; 0RRR0BBB
	MOVE.W	(PalLvRB.L,D1.W*2),D1	; red and blue -> $0R0B
	OR.B	D2,D1
	...
PalLvG:	DC.B	$00,$30,$50,$70,$90,$B0,$D0,$F0
```

The default tables (`MSX1PAL`, `MSX2Pal`), the SCREEN 8 fixed palette (`PaletaG7`) and the SCREEN 8 sprite palette were converted the same way. White is now $FFF.

*Source: AmiMSX 4.1.1 and 4.1.2, AmiMSX_Main_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why.** The reference emulator shows level n as 255 times (n/7) to the power 1/1.1, which is 0, 43, 81, 118, 153, 187, 221, 255. AGA (with LOCT zero) shows nibble times 17. The nearest nibble to each reference level is 0, 3, 5, 7, 9, 11, 13, 15, which shows as 0, 51, 85, 119, 153, 187, 221, 255: at most 8 of 255 away, at level 1. No extra copper writes are needed, because AGA keeps the high-colour bits at zero and the path is the one ECS uses. The table lookup also replaced a shift sequence whose low blue bit was taken from the next byte.

**Evidence.** Colour-bar ROM and game captures from WinUAE with GDI output (the exact Amiga register values), compared with the reference emulator:

| Colour | Reference | 4.1.1 | 4.1.2 |
|---|---|---|---|
| grey level 3 | 118 | 102 | 119 |
| grey level 7 (white) | 255 | 238 | 255 |
| Barbarian sky | 255,187,153 | 238,170,136 | 255,187,153 |
| Popolon floor (colour 14) | 187 | 170 | 187 |

In the 15-title smoke tier, 43 of 45 captures changed and 2 were identical (dark frames). For every pair, at least 99.8% of pixels mapped an old colour to the same new colour, and content and position did not change (`tools/colour_only.py`).

**Look up.** Commits 68ab159 to 7c9cc7f; `PalLvRB`, `PalLvG`; `tools/make_colour_test.py`, `tools/colour_bars.py`, `tools/colour_only.py`, `tools/pal_probe.py`; notes `Docs/agent_notes/colours.md`.

## Edge masks and the display window

### The window was exactly the picture, and the mask offsets hid 10 and 12 dots

*4.2 (after the 4.1.2 release).*

**Problem.** The "mask screen edges" option hides the columns that games redraw while scrolling sideways. It hid more than it said. In Uridium 2 it cut the HUD panel at both ends, because 4.0 also turned the mask on automatically when it saw R#18 change from frame to frame.

**Before** (`AmiMSX_Main_v3.1.asm`, 4.1.1):

```
EDGEL=10			; window edges moved in for "8 dots"
EDGER=12
...
	ADD.B	#EDGEL,VERPAN+3		; window start
	SUB.B	#EDGER,VERPAN+7		; window stop
```

**After** (branch agents412/mask, commits fbcce47 and 1667dc3):

```
EDGEL0=0			; the window IS the 256 picture dots
EDGER0=0
...
MiraInter0S:				; each frame start: Off, 8 or 16 dots
	MOVE.B	PrefMask,D1
	BEQ.S	MaskSet
	CMP.B	#16,D1
	BEQ.S	Mask16
	MOVE.B	#8,D1
Mask16:	ADD.B	#EDGEL0,D1
MaskSet:
	MOVE.B	D1,MaskL
	...
```

*Source: AmiMSX 4.1.1 and 4.2 development, AmiMSX_Main_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why.** The old constants came from a measurement in WinUAE that assumed the display window was 8 dots wider than the picture (3 on the left, 5 on the right). Measured against the reference emulator's picture, the window start and stop bytes already describe exactly the 256 picture dots, so "8 dots" moved the edges in by 8 plus the supposed margins. The automatic mode is gone too. The option is Off, 8 or 16 dots each side, saved in the preferences and per game, and the V9958's own mask bit (R#25 MSK) is always honoured.

**Evidence** (Uridium 2's HUD, at 2.125 capture pixels per dot):
- Off: the full panel, as in the reference emulator.
- 8 dots: with the margins of 3 and 5 it hid 10.8 and 13.2 dots; after the change 8.0 and 8.0.
- 16 dots: 16.0 and 16.5 after. The step from 8 to 16 dots was 17 pixels each side, exactly 8 dots, which is how the extra margin showed up.
- Lilly's Saga with 8 dots: the window was 232 dots wide with the margins (256 minus 24) and 240 dots after (256 minus 16), at both 30 and 45 s, with no redraw columns.

**Look up.** Branch agents412/mask; `EDGEL0`, `EDGER0`, `MaskL`, `MaskR`; notes `Docs/agent_notes/mask.md` (branch only). Not checked: the menu, and the 512-dot modes (the window bytes come from one table for all modes, in low-resolution units).

## Leaving the machine as you found it: PAL/NTSC beam timing on exit

### A 60 Hz game left the Amiga in NTSC timing after quitting

**Problem.** After an AmiMSX session that ran a 60 Hz MSX game, other programs opened PAL screens at 59.3 Hz and lost their bottom lines. Another emulator's per-frame logs on the same PiStorm A1200 showed 59.3 Hz instead of 50 Hz from the moment AmiMSX had run, and three of its games were cut off at the bottom until the machine was reset.

**Before** (`AmiMSX_Menu_v3.1.asm`, the quit path, AmiMSX 4.1.2):

```
	MOVE.B	DirPrefs+$7C(PC),D0	; Screen on Exit: 1 No Change, 2 PAL, 4 NTSC
	LSR.B	#1,D0
	BEQ.S	NoChangeCon		; 'No Change' (the default): nothing
	...				; Force PAL/NTSC: write BEAMCON0
NoChangeCon:
	JSR	CLOSEDOWNSCREEN
	MOVEQ	#0,D0
	RTS
```

*Source: AmiMSX 4.1.2, AmiMSX_Menu_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**After** (AmiMSX 4.2, commit 1d8babe):

```
NoChangeCon:
	MOVE.L	4.W,A0			; 'No Change' puts the system's own timing back:
	MOVEQ	#0,D1			; ExecBase->VBlankFrequency, 50 = PAL
	CMP.B	#50,$212(A0)
	BNE.S	SysNTSC
	MOVE.W	#$20,D1			; BEAMCON0 PAL bit
SysNTSC:MOVE.W	D1,$DFF1DC
ScrExitSet:
	JSR	CLOSEDOWNSCREEN
	MOVE.L	_INTUITIONBASE,A6	; rebuild the display for that timing
	JSR	-384(A6)		; RemakeDisplay
	MOVEQ	#0,D0
	RTS
```

*Source: AmiMSX 4.2, AmiMSX_Menu_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why.** The emulated VDP's 50/60 Hz bit (R#9) is mapped straight onto BEAMCON0's PAL bit while a game runs. BEAMCON0 is write-only, and AmigaOS does not rewrite it when the program quits or when the next program opens a native screen of the same family, so the last value stays. "No Change" was meant as "don't force anything", but in practice it meant "leave whatever the last game set". The system's own setting can be read back from ExecBase (VBlankFrequency, 50 or 60); writing that back and calling RemakeDisplay restores a clean state. Any program that touches BEAMCON0 (or other write-only display registers) should restore it on every exit path, error exits included.

**Evidence.** Reported from the other emulator's logs (59.3 Hz frame timing after AmiMSX, 50 Hz before) and reproduced in WinUAE by forcing NTSC timing. After the fix, on the PiStorm A1200: a 60 Hz game in AmiMSX, quit, then the other emulator's PAL screens run at 50 Hz with the full picture.

**Look up.** Commit 1d8babe; `NoChangeCon` / `ScrExitSet` in `AmiMSX_Menu_v3.1.asm`; Options > Screen on Exit in `AmiMSX.guide`.

### The other side: a PAL screen on a beam another program left at NTSC (Arnold)

**Problem.** On the PiStorm A1200 a PAL game screen sat low with its bottom 38 lines missing (the high-score table cut off, the copyright line gone), in every Arnold version tried after the tester had played a 60 Hz MSX game with AmiMSX. The log said "VBlank every 16.86 ms (not 50 Hz)" although the screen was PAL.

**Before** (`amiga_sys.c`, Arnold-m68k 0.9 candidate): open a 256-line PAL screen and trust the machine.

**After** (`amiga_sys.c`, commit 0671027, switch `NO_PALBEAM`):

    /* a PAL screen on a PAL machine whose beam measures 60 Hz */
    if (!Sys_Display50Hz() && (GfxBase->DisplayFlags & PAL) && (PAL or default monitor)) {
        custom.beamcon0 = DISPLAYPAL;                  /* put the PAL beam back */
        WaitTOF(); WaitTOF();
        ... measure 6 frames again ...
        Sys_Log("... PAL beam restored, VBlank now %lu us", Sys_DisplayFrameUs);
    }

*Source: Arnold-m68k 1.0, `arnold/src/amiga/amiga_sys.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** `BEAMCON0` is write-only. AmiMSX writes 0 (NTSC) for 60 Hz games and nothing writes the PAL bit back on exit; graphics.library never rewrites it for a PAL view on a PAL machine. A 256-line screen then sits in a 263-line frame and loses its bottom lines. Pacing still looked right, because Arnold falls back to the timer, so speed and sound hid the fault. Not done for an NTSC mode or an NTSC machine. (The cure is the lesson above: restore the register on every exit path.)

**Evidence.** Every Arnold log on the machine after the last 60 Hz MSX game showed 16.86 ms, against 20.03 ms before. WinUAE reproduced it: a script that writes `BEAMCON0` = 0 and then starts the old binary logs 16,849 microseconds and a picture that is low with the bottom cut; the new binary logs "PAL beam restored, VBlank now 20018 us"; the old binary run after it logs 20,023 and shows the full picture.

**Look up.** Commit 0671027; `Docs/agent_notes/release-0.9.md`; switch `NO_PALBEAM`. Check the measured VBlank time at start-up (log it) before blaming placement code.

## Intuition screens on OS 3.2: AllocScreenBuffer with Intuition's own bitmaps

### OS 3.2 refuses a screen buffer made from your own bitmap

**Problem.** Arnold wants three screen buffers that are taller than the screen, so that a display window can slide over them (next section). The natural way is to allocate three bitmaps and give them to `AllocScreenBuffer`. On OS 3.2.3 (WinUAE and the A1200 alike) the call refuses a caller-supplied bitmap, and the log reads "refused own bitmap, using the system's".

**Before** (`amiga_sys.c`, Arnold-m68k 0.7): ask `AllocScreenBuffer` to use our bitmap, fall back to the system's, and live with the system's size.

**After** (`amiga_sys.c`, commit 6203371): let Intuition allocate the three buffers, and aim the `BitMap` plane pointers of each into our own tall chip RAM area. Put the originals back before freeing:

    /* before FreeScreenBuffer */
    for (p = 0; p < 8; p++)
        sb[i]->sb_BitMap->Planes[p] = sb_planes0[i][p];   /* the pointers Intuition gave */
    FreeScreenBuffer(scr, sb[i]);

*Source: Arnold-m68k 1.0, `arnold/src/amiga/amiga_sys.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** `ChangeScreenBuffer` reads the `BitMap`'s plane pointers when it builds the display, so moving them moves the picture. Freeing a buffer while our pointers are in it would hand Intuition memory it did not allocate, so the originals go back first. We also show the screen's own bitmap (`SB_SCREEN_BITMAP`) once more before closing the screen.

**Evidence.** WinUAE, Sonic GX with the display audit on (chapter 06): 2250 frames, 0 bad rows; the hardware copper list's `BPL1PT` matched the shown buffer's plane pointer in 2250 of 2250 checks, which proves `ChangeScreenBuffer` really picks up the moved pointers.

**Look up.** Commit 6203371; `VSCROLL.md`; `sb_planes0`, `sb_scr`.

## Vertical-scroll display shift with a taller buffer

### When the picture moves up or down, move the window, not the pixels

**Problem.** Sonic GX springs and similar scrolls move the whole picture vertically. The shadow compare (chapter 01) finds almost every line changed, so about 24 KB of chip RAM is rewritten for a picture that only moved.

**Before.** Convert and write every changed long, as for any other frame. A model of the three buffers showed the average at about 20 KB a frame, and a line-by-line hash match finds little because sprites and rings cross most lines. Hashing each 32-pixel group instead finds the shift on spring frames, where writes fall from about 6.9K to 3.8K longs a frame (minus 45%).

**After** (`amiga_sys.c`, commit 6203371 and deaaec5, switch `NO_VSHIFT`, argument `NOVSHIFT`): each buffer is a window into a taller area (the shift range is 96 rows, the margin 128, so 448 rows for a 320-pixel screen). The offset d is found by voting: every row hash votes for the offset that would match it in the previous frame, using a hash table. Then the window's plane pointers move by d rows and the shadow, plane levels and row hashes are indexed by tall row, so only the rows that really changed are written:

    sb[b]->sb_BitMap->Planes[p] = t->Planes[p] + (LONG)r * t->BytesPerRow;

*Source: Arnold-m68k 1.0, `arnold/src/amiga/amiga_sys.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** Moving a pointer costs nothing, and the CPU is faster than the blitter at writing chip RAM (chapter 01), so shifting by copying never pays. A diagonal move gives no gain.

**Evidence** (A1200, Sonic GX, 2250 frames, spring frames 2198 to 2212): chip bytes 23.8 to 13.0 KB a frame, c2p 5.49 to 4.00 ms, work 23.0 to 20.9 ms. A first version that searched all offsets cost 267 microseconds a frame and made the whole run slower (48.3 against 49.3 frames a second); voting costs 88 microseconds. The whole run changes little (16.89 against 16.85 ms) because springs are rare. Spring frames are still late in this step because the core is slow there (the sprite work of chapter 10).

**Look up.** `VSCROLL.md`; the tall area has 128 spare rows above and below the screen (the margin); the shift range is 96 rows.

## NTSC 240-line and PAL 272-line (TALL) screens

### The game's picture is taller than the 256-line screen and the NTSC screen is 200 lines

**Problem.** On NTSC the game screen was 320 x 200 and cut the top and bottom of the picture. On PAL, Pinball Dreams draws rows 2 to 266 of the 272-row picture and the 256-line screen showed rows 8 to 263: the top row of the score and about three rows at the bottom were off screen.

**Before** (log, Arnold-m68k 0.6 on NTSC): `screen 320x200`; PAL: `PAL standard overscan 0,0-319,255, screen 320x256, YOFF 8`.

**After** (`amiga_sys.c`, commits 658691c for NTSC and d582b2e for TALL): when the mode's nominal height is under 256 the screen takes standard overscan horizontally and OSCAN_MAX vertically, at most 240 lines, centred. For PAL the `TALL` option (argument, ToolType, `tall=1` in the preferences, Display menu "Full height") does the same up to all 272 rows. Log lines:

    NTSC:  overscan (full height) 0,-23-319,216 screen 320x240
    TALL:  overscan 0,-10-319,261, screen 320x272

*Source: Arnold-m68k 1.0, `arnold/src/amiga/amiga_sys.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** The display clip decides how many lines the screen has, not the buffer. Asking for OSCAN_MAX gives the most the monitor mode can show; TALL is not the default, so existing setups look exactly as before.

**Evidence.** WinUAE: NTSC machine and PAL machine forced to NTSC both log 320x240; Pinball Dreams with TALL shows the complete score row (display audit over 9256 real-time frames: 0 bad rows). Do not confuse this with the cut caused by a 60 Hz beam (previous section).

### A menu that fits 200 lines

The settings menu (a GadTools window) had to fit a 200-line NTSC screen with nothing scrolling, so every vertical position is computed from the font height (topaz 8: gadgets 13 high, rows 15 apart) and the window ends on line 188 of 200. The tape row in 1.0 made the media group four rows high; the gaps below it were tightened by about a line each, so the window still ends on line 199. The key-map editor ends near line 175. Rule: design the menu for the shortest screen the program will open, not for the PAL one, and check it in an NTSC WinUAE configuration.

**Look up.** Commits 658691c, d582b2e, b73cec2; `DISPLAY-UI.md`, `UI-SPEC.md`, `KEYMAP.md`.

## Border colour as colour 0; cropping a 384-pixel picture to 320 lores

### A Plus picture is 384 pixels wide and the standard overscan shows 320

**Problem.** Sonic GX draws the full 384-pixel Plus overscan width with no CPC border at the sides, but a PAL standard-overscan lores screen is 320 pixels wide, so the 32 columns at each side were cut. On the HUD only the right sliver of the ring icon was visible, with a grey surround, and the tester thought the emulator had drawn it wrongly. The grey was not CPC border: the area around the picture is the Amiga's colour 0, painted with the CPC border colour. The core draws the whole ring (chunky x 14 to 36), but columns 0 to 31 were off screen.

**Before** (`amiga_sys.c`, `Sys_OpenDisplay`, Arnold-m68k 0.9): the window starts at column XOFF = (384 - 320) / 2 = 32, so columns 32 to 351 are shown.

**After** (`amiga_sys.c`, commits 053a58b and 2194d0a, switch `WIDE`, argument, ToolType, preferences, Display menu): the clip is the mode's whole OSCAN_MAX rectangle horizontally and the screen is the full 384 columns:

    rect.MinX = mx.MinX;       /* was: mx.MinX + cut, cut = (w - cw) / 2 */
    rect.MaxX = mx.MaxX;
    SW = (wide_max ? cw : rw < cw ? rw : cw) & ~31;   /* the whole picture, cropped by the window */

*Source: Arnold-m68k 1.0, `arnold/src/amiga/amiga_sys.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** On this PAL machine OSCAN_MAX is -36 to 325, only 362 lores pixels (hardware positions 93 to 455). A first try centred 384 columns on positions 97 to 481, and the picture came out as wide as promised on paper, but the hardware shows data only to about position 455, so the right 26 columns were lost. The screen (384) is wider than the clip, so Intuition gives it a left edge of -47 and centres the picture: columns 11 to 372 show. Fetch registers (`DDFSTRT` 0x18, `DDFSTOP` 0xd8, `BPLCON1`, `FMODE` 3) are left to graphics.library; the program does not set them.

**Evidence.** The log reads "overscan (wide) -36,0-325,255 screen 384x256", with the copper showing `DIWSTRT` at position 93 and `DIWSTOP` at 455. **A WinUAE trap:** WinUAE's own window shows only positions 119 to 457 (338 columns) whatever the `gfx_` options say, so on WinUAE the left 26 columns of a wide screen are cut by the window itself. We proved it with a ruler of stripes at every 16th column in a test binary: with the real clip the window starts at column 37 (11 + 26), with the clip and the screen moved 26 pixels it starts at column 11. Moving only the screen's left edge does not work, because Intuition keeps a screen that is wider than its clip covering the clip. Evidence for the HUD was therefore taken with a shifted test binary (never shipped): the ring icon, ring count, lives icon and "x3" were all whole.

**Look up.** Commits 053a58b, 2194d0a; `WIDE.md`; switch `WIDE`. Pinball Dreams' logo spans columns 24 to 349 and loses 8 pixels of the left wing in the standard window; WIDE shows it.

### Black pens must not share colour 0 when colour 0 is the border

**Problem.** On a tester's A1200, R-Type's Easter Egg logo screen (a grey border) lost the logo's black outline and the letters' shadows: those pixels came out grey. Copter 271 lost black detail the same way. The reference emulator showed them black.

**Before** (`render5.c`, `Palette_MatchColour`, Arnold-m68k 1.4): the matcher reuses any entry that already holds the pen's exact colour, entry 0 included:

    for (i=0; i<256; i++)
    {
            if (CPCPalette[i].Flags & PALETTE_ENTRY_USED)
            ...   /* same RGB: this pen gets entry i */

**After** (`render5.c`, commit 2646fc1, switch `NO_BLACK0_FIX`):

    #ifndef NO_BLACK0_FIX
            for (i=1; i<256; i++)      /* entry 0 is never matched to a pen */
    #else
            for (i=0; i<256; i++)
    #endif

*Source: Arnold-m68k 1.5, `arnold/src/cpc/render5.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** Two earlier decisions met. The host paints Amiga colour 0 with the CPC border colour, because colour 0 also fills everything outside the picture (the lesson above). And the core keeps its palette entry 0 black for blanking (commit a865618: after a palette reset a game's first colour took entry 0 and filled the surround). So entry 0 held an exact black, the matcher gave it to every black pen, and on the Amiga those pixels were shown in the border colour. On a black border nobody can see it; on a grey or blue one, black parts of the picture vanish. Black pens now get an entry of their own. The RGB picture does not change, only the palette numbering. The general rule: if the host gives a palette entry a second meaning, keep the emulated machine's pens out of it.

**Evidence.** The headless test host gained `AMIGACOL0=1`, which shows index 0 in the border colour as the Amiga does. With it, the logo frame had 974 pixels in the border colour before the fix and 0 after. The normal headless output (RGB) is unchanged at 57 of 57 checkpoints; with `AMIGACOL0=1` only Copter 271 changed in the test set, and its picture now equals the plain RGB picture. The tester confirmed the logo on the A1200.

**Look up.** Commits 2646fc1 (this fix), a865618 (entry 0 kept black); switch `NO_BLACK0_FIX`; headless `AMIGACOL0=1`.

## Monitor model: short lines and the horizontal flywheel (Arnold)

*Reading notes.* The CPC's video chip (the CRTC) does not draw a picture; it makes a stream of lines and sync pulses, and the emulator has to decide where a monitor would start a new line. Arnold keeps a small monitor model for that. The two lessons here are about games that change the line length every line.

### A line of 62 characters was refused, so two lines landed on one

**Problem.** In Pinball Dreams the "21st Century" eagle logo was squashed to about half its height: 106 lines tall on Arnold (rows 0 to 105) against 226 lines (rows 14 to 241) in the reference emulator, on a 6128 Plus and on a plain 6128 alike. The width was right.

**What the game does** (from a register-write trace). During the logo it writes CRTC R2 (the horizontal sync position) on every scan line, alternating &2D and &2F, with R0 = &3F. The sync therefore alternates between 45 and 47, and successive lines are 66 and 62 characters long. The reference emulator's write sequence was the same (about 284 writes in the frame), so the game was not at fault.

**Before** (`crtc.c`, Arnold-m68k 0.9, from Kevin Thacker's table "62 chars not ok"):

    if (CRTC_InternalState.Monitor_State.CharsAfterHsync >= 63) { ... new monitor line ... }

**After** (`crtc.c`, commit 9025212, switch `NO_MONLINE_FIX`):

    #ifdef NO_MONLINE_FIX
    #define MON_MIN_LINE 63
    #else
    #define MON_MIN_LINE 62
    #endif
    if (CRTC_InternalState.Monitor_State.CharsAfterHsync >= MON_MIN_LINE) { ... }

*Source: Arnold-m68k 1.0, `arnold/src/cpc/crtc.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** A 62-character line was refused as "too short to be a line", so the two CRTC lines of a 66 and 62 pair shared one monitor line. A trace showed pairs of raster lines (RA6 and RA7, RA0 and RA1, and so on) sharing one monitor line number.

**Evidence.** Headless, frame 1600: with 63 the logo spans rows 0 to 106 (107 rows); with 62 or 60, rows 15 to 242 (228 rows; the reference 16 to 242). 62 and 60 are pixel-identical at frame 1700, so 62 is the smallest tested value that works. No other game changed: the headless homebrew check (150 programs) 150 same, and whole-run frame checksums were identical for Sonic GX (2300 and 4400 frames), Ghouls'n Ghosts GX, Puzzle Bobble and Burnin' Rubber.

**Look up.** Commit 9025212; `LOGO21.md`; switch `NO_MONLINE_FIX`. Check any such threshold against the whole regression set: a limit like this may exist to stop another game's short-line trick from creating extra monitor lines.

### A monitor's line oscillator averages the sync; a model that restarts on every pulse shifts every other line

**Problem.** After the height fix, alternate lines of the logo were shifted sideways by about 12 pixels, so edges were doubled.

**Before.** The picture restarted at each line's sync pulse, so with lines of 66 and 62 characters the picture phase jumped by 2 characters every line.

**After** (`crtc.c`, commit 9916292, switch `NO_HFLYWHEEL`): a flywheel. A beam period `HFlyP` (a running average of the line length) and a phase `HFlyU` (beam start relative to the sync, in 1/16 character) follow the pulses with a limited correction per line; drawing moves by whole characters with hysteresis, so there is no jitter:

    HFlyP += (d + 4) >> 3;                 /* d = this line - average, 1/16 char */
    e = HFlyU + Lu - HFlyP;
    corr = e > 15 ? 5 : e > 5 ? 3 : e > 0 ? 1 : e < -15 ? -5 : e < -5 ? -3 : e < 0 ? -1 : 0;
    HFlyU = e - corr;
    if (d > 48 || d < -48) { /* not a steady length: lock straight to it */ }

*Source: Arnold-m68k 1.0, `arnold/src/cpc/crtc.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** A real monitor's line oscillator averages the sync timing over many lines. A steady sync gives a phase near 0 and no shift at all, which is exactly the old position, so ordinary games do not change. A line length more than 3 characters from the average locks directly (mode change, short-line tricks).

**Evidence.** Line-to-line shift of the logo, measured per row pair: before, plus and minus 12 pixels alternating; after, 0 or plus and minus 2 pixels, the same ripple as the reference emulator (plus and minus 2). The position is the mean of the two old line sets. Same regression results as above (150 same; the five whole-run checksums identical). Cost: a few integer operations per line, nothing per pixel.

**Look up.** Commit 9916292; `LOGO21.md`; `CRTC_HFlyLine`, `CRTC_HFlyApply`, `Render_HShiftLine`.

## Colour 0 and sprite priority from a tile machine (AmiPCEngine)

*AmiPCEngine.* The PC Engine draws a background (BG) of 8x8 tiles, each tile with one of 16 palettes, and up to 64 sprites. Its colour chip (the VCE) holds 512 colours. The AGA renderer keeps the BG in 8 bitplanes: planes 0-3 hold the pixel and planes 4-7 hold the tile's palette, so a pixel shows as index 16 x palette + pixel. Sprites are drawn into a fast-RAM buffer and shown through four strips of attached hardware sprites, with one palette for all of them. The RTG display has neither limit (chapter 12). Commits and `docs/agent_notes/` in this section belong to the AmiPCEngine development repository.

Both lessons here started as questions of cost. Neither fix needed a menu setting, and neither moved the A1200's AGA figures. The reference emulator in the AmiPCEngine sections is Mesen 2.

### A BG pixel of 0 made truly index 0: one copper MOVE a line follows the game's backdrop

**Problem.** HuZERO's road and Tongueman's Logic's gradient are not tiles. The games leave BG pixels at value 0 and rewrite VCE entry 0 on every line: 173 writes a frame in HuZERO (lines 51-223), 223 in Tongueman's Logic (lines 1-223), by a log in the reference emulator. AGA loaded the palette once a frame, so the road came out in one plain colour.

**Why it looked too dear.** The palette was part of every tile's planes, so a pixel of value 0 was index 16 x palette, not index 0. To make all those entries show colour 0, the renderer copied it to 16 slots across 8 banks. One backdrop change was then 16 colour MOVEs and 8 BPLCON3 bank MOVEs. A copper MOVE takes 4 colour clocks and the horizontal blank at this window is about 67, so about 11 to 16 MOVEs fit, less on a line that already has a scroll entry (a WAIT and 18 MOVEs). The options on paper, for HuZERO's 173 lines:

| Option | MOVEs a line | Extra copper list a frame | Result |
|---|---|---|---|
| All 16 palettes' slot 0 | 24 | 16.6 KB | does not fit the blank: the colour changes inside the picture, a seam on every line |
| Only the palettes in use | about 18 | about 12 KB | the same seam, and wrong the moment a palette appears mid-frame |
| A pixel of 0 is truly index 0 | 1 | about 1.4 KB | fits, exact colour, no seam |

**Before** (`src/VDP_AGA.asm`, `PrintGFX`, AmiPCEngine 1.0): the palette planes are the same constant on all 8 rows of a tile, set or not:

	add.l	a3,a4
	ADD.L	A3,A1
	move.b	d7,(a4)
	MOVE.B	D7,(A1)
	ROR.L	#8,D7
	...

**After** (commit 3f172b9, switch `NO_BGMASK`): the palette planes only where the row has a pixel. D4 replaces D7 in the writes above.

	; A pixel of value 0 is index 0 in every palette: the palette planes (D4) only
	; where this row has a pixel.
	MOVE.W	(A2),D4
	OR.W	16(A2),D4
	MOVE.B	D4,D5
	LSR.W	#8,D4
	OR.B	D4,D5
	...				; that byte in all four bytes of D4
	AND.L	D7,D4

Then the raster effect itself (switch `NO_BGLINE`). A write to VCE entry 0 goes into a table per frame, and the copper list gets one MOVE for each entry, last on a line with a scroll entry, otherwise after its own WAIT right of the window:

	.w:	move.l	#$FFE1FFFE,(a5)+	; WAIT at H $E0, right of the window
		move.b	d2,-4(a5)		; on this entry's line
		move.w	#$0180,(a5)+		; one MOVE to COLOR00
		move.w	2(a4),(a5)+

and the borders stay black when a frame is a raster effect, not a fade:

	moveq	#$0010,d1		; a raster effect on colour 0: black borders, not stripes
	move.w	#$1040,d0
	suba.l	BgLogNext,a4
	cmp.w	#4+(BGBORDER*4),a4
	bcs.s	.bord
	moveq	#$0011,d1		; ECSENA, which BRDRBLNK needs
	move.w	#$1060,d0		; BRDRBLNK
	.bord:	move.w	d0,BpCon3+2
		move.w	d1,CopTopWait+6

*Source: AmiPCEngine 1.1, src/VDP_AGA.asm and src/Main.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** Once every palette shares index 0, one write to COLOR00 reaches every BG pixel of value 0, and the slot copies can go, which pays part of the mask's cost back. The change lands in the left border of the next line, before the window opens, so there is no seam on the picture. A write on line N shows from line N+1, the same rule as a scroll write. The list starts with the colour the frame began with.

COLOR00 also fills the border, the trap of [the Arnold lesson above](#black-pens-must-not-share-colour-0-when-colour-0-is-the-border). Here it would turn the sides of the screen into stripes. BPLCON3's BRDRBLNK bit blanks the border to black, and it needs ECSENA in BPLCON0 (commit d080aa9). It is only set in a frame with 16 or more entries (`BGBORDER`), so a fade that writes a few entries keeps its border. Sprites whose palette sits in bank 0 must not take colour 0, so `PonePaleta_AGA` saves COLOR00 around that copy.

**Evidence.** A1200 (PiStorm), vblanks for the same frames, without and with the three switches of this section: Parodius 2628 and 2628, Soldier Blade 1634 and 1634, Parasol Stars in play 2489 and 2489, HuZERO in play 2695 and 2694, Street Fighter II' 2422 and 2422, memory guards clean. WinUAE AGA, all three on against all off, window grab at frame 900: 0 pixels differ on Soldier Blade, Bonk's Revenge, Parodius, Magical Chase and Ninja Spirit. HuZERO in play at frame 1600: band heights 5, 16, 18, 21 and 25 lines, as in the reference emulator. Photos of the A1200: the road bands, black borders and Tongueman's gradient are right. With all three switches = 1 the binary is the previous one byte for byte. The extra mask cost per tile row was estimated, not measured alone.

**Left as before.** Only entry 0 is followed. HuZERO's M logo stripes are per-line writes to another colour, so the logo stays plain white on AGA. Magical Chase (one BG entry on lines 96-144) and Nantettatte Engine are not followed either.

**Look up.** Commits 3f172b9, d080aa9; switches `NO_BGMASK`, `NO_BGLINE`; `BgColLog`, `CopColFlush`, `SetScrollCol`; notes `docs/agent_notes/night.md`, parts "2c" and "AGA backdrop built".

### Sprites behind the BG for a whole frame by BPLCON2, and why a mixed frame cannot use it

**Problem.** On AGA, Parasol Stars' title clouds were drawn over the letters. Each PC Engine sprite has a priority bit. The RTG renderer honours it pixel by pixel, but `PrintSprites_AGA` draws into a sprite buffer and nothing read the bit. A per-sprite mask from VRAM was estimated at about 3000 cycles for a 16x16 sprite on a 68030/50 (60 microseconds): 23 sprites, Soldier Blade's count, would be 1.4 ms, 8% of a frame. That was too dear for the low end.

**What the games do.** The reference emulator's sprite table at frame 1800, sprites flagged behind of those visible: ninjabutai 62 of 62, Populous 24 of 28, Blazing Lazers 29 of 46, Soldier Blade 23 of 33, Devil's Crush 6 of 50, HuZERO 4 of 40. Parasol's title at frame 520 has 7 visible sprites, all behind. So one common case is cheap: a frame where every visible sprite asks for the same thing.

**Before** (`src/Main.asm`, AmiPCEngine 1.0): a constant in the copper list.

	DC.W	$0104,$007F

**After** (`src/VDP_AGA.asm`, `PonePaleta_AGA`, commit 3f172b9, switch `NO_SPRBACK`). D7 collects, over the 64 sprites, bit 0 = one is in the window, bit 1 = one is over the BG:

	; Hardware sprites have one priority for the frame, so behind the BG only when
	; every visible sprite asks for it (title screens); a mixed frame stays over it.
		move.w	#$007F,D1
		cmp.b	#1,D7
		bne.s	.prio
		move.w	#$0040,D1	; PF2P 0: the BG over all sprites
	.prio:	move.w	D1,CopBplcon2+2

*Source: AmiPCEngine 1.1, src/Main.asm, src/VDP_AGA.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** A sprite behind the playfield shows only through pixels of index 0. That is why this step needed the lesson above first: before `NO_BGMASK`, a BG pixel of value 0 was not index 0, so it would have hidden the sprite too.

**Where it fails.** Tongueman's Logic's title transition, about frame 1380: 40 visible sprites, 36 behind the BG (the scenery, 38912 pixels of sprite area) and 4 in front (PUSH RUN, 2048 pixels). A mixed frame stays in front, so the scenery covers the BG's yellow triangle and panel. A test build forced to `$0040` had the right layout but lost PUSH RUN. A rule by area was rejected: a small player sprite among big sprites flagged behind would vanish. The real fix is a BG mask per sprite. The BG planes are in chip RAM, so that needs a mask table per tile in fast RAM. The project puts its effort into RTG, where the bit already works, so this stays a known AGA limit.

**Evidence.** Parasol Stars' clouds are behind the letters in WinUAE, as in the reference emulator, and in photos of the A1200, and its enemy sprites still show in play. Speed: the figures above. Tongueman's Logic on AGA on the A1200 runs 2400 frames in 2605 vblanks (0.92).

**Look up.** Commit 3f172b9; switch `NO_SPRBACK`; notes `docs/agent_notes/night.md`, part 2b item 5 and the last section.

## Redraw flags on a tile machine (AmiPCEngine)

*AmiPCEngine.* On AGA the PC Engine background is drawn cell by cell into planes in chip RAM, and a cell is drawn again only when it has to be. The test is two parts: its map (BAT) word changed, or its tile's flag in `TabRedef` is set. Every write to video RAM sets the flag of the tile it lands in (one byte per tile, 2048 tiles), and the flags are cleared after each frame. Both lessons below come from one fault. In Parodius, after the bell's screen-clearing flash bomb, the game dropped to 17 frames a second for good. It is in every earlier AGA build.

### A tile number past the end of the guest's memory read a flag nobody clears

**Problem.** The flash leaves 480 map cells, in a part of the map the game does not show, holding tile numbers $E00 to $FFF. The PC Engine has 64 KB of video RAM, room for tiles $000 to $7FF, so those numbers wrap. The AGA renderer used all 12 bits.

**Before** (`src/VDP_AGA.asm`, `PrintGFX`, AmiPCEngine 1.3):

	AND.W	#$0FFF,D0		; tile number from the BAT word
	LSL.W	#4,D0
	LEA	(A4,D0.L*2),A2		; its pixels: VRAM + tile * 32
	lsr.l	#4,d0
	lea	(TabRedef,D0.L),A1	; its redraw flag

**After** (commit 622e948, switch `NO_TILEWRAP`):

	AND.W	#$07FF,D0		; tile: 32K words of VRAM, 2048 redraw flags

*Source: AmiPCEngine 1.4 development, src/VDP_AGA.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** Tile $E00 read its flag 1.5 KB past the end of the 2048-byte table. That memory belongs to something else, is never cleared, and was not zero, so all 480 cells were "dirty" every frame. Their pixels came from past the end of video RAM too, but those cells were never on screen, so the picture looked right and only the speed showed it. The RTG renderer already masked with $7FF, which is why RTG was fine. Rule: mask a guest's index to the guest's own memory size before it indexes any host table, even where the guest "should" never use the high bits.

**Evidence.** Before, the probe row of the next section showed exactly 480 cells (01E0) redrawn every frame for a written tile. On the A1200, after the fix, Parodius keeps full speed after the flash. The WinUAE AGA regression (69 titles, 600 frames each) found more games doing the same thing. Meteor Blaster DX went from 1680 to 1166 vblanks, Gomola Speed from 1000 to 676 and The Legendary Axe from 1027 to 929. None got slower. Pictures with the switch on and off are the same: 16 RTG captures and six AGA title screens, pixel for pixel.

**Look up.** Commit 622e948; switch `NO_TILEWRAP`; `PrintGFX`, `PrintGFXchip`; notes `docs/agent_notes/lag.md`.

### A write that changes nothing should not ask for a redraw

**Problem.** The same Parodius scene also rewrote 17 tiles of graphics every frame (about 260 word writes), almost all with the value already there. Each write set its tile's flag, so every cell that used those tiles was drawn again.

**Before** (`src/IO.asm`, `writeVDP_02`, AmiPCEngine 1.3): store, then flag:

	MOVE.W	VDP_Regs+(2*2),D0
	MOVE.W	D0,(VRAM,D1.W*2)
	MOVE.W	D1,D0
	LSR.W	#4,D0
	ST	(TabRedef,D0.W)

**After** (commit faee2c7, switch `NO_VRAMSAME`), and the same in the two byte-write paths:

	MOVE.W	VDP_Regs+(2*2),D0
	CMP.W	(VRAM,D1.W*2),D0	; the same value: nothing to draw again
	BEQ.S	.vsame
	MOVE.W	D0,(VRAM,D1.W*2)
	MOVE.W	D1,D0
	LSR.W	#4,D0
	ST	(TabRedef,D0.W)
	.vsame:

*Source: AmiPCEngine 1.4 development, src/IO.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** On the real chip a rewrite costs the game nothing, so games do it freely: a routine that refreshes a whole sprite bank or a font every frame is common. For a renderer that caches its output, an unchanged write is pure cost. One compare on the write path is cheap next to redrawing every cell that uses the tile.

**Evidence.** In the Parodius scene the probe counted 0 to 24 bytes actually changed against about 260 words written, and the dirty tiles fell from 17 to 3-8 a frame. On its own this fix only took Parodius from 17 to 19 frames a second. The other lesson was the real cause, which is why it pays to count before you fix. Both together are behind the regression figures above.

**Look up.** Commit faee2c7; switch `NO_VRAMSAME`; `writeVDP_02`, `EscribeVRAM2`, `EscribeVRAM3`.

## The V9958's own position rules (AmiMSX)

### A YJK picture sits 4 dots right of the other modes

**Problem.** Criterion (an MSX turbo R game) draws a rotating planet band in SCREEN 12 above a SCREEN 5 title. On AGA and on RTG the band started 4 dots left of the title block under it and ended short on the right. PapaZero R's SCREEN 11 title had the same 4-dot error, but nothing under it showed it up.

**Before** (`AmiMSX_Main_v3.1.asm`, 5.8): the horizontal adjust (R#18) moved every line the same way, whatever its mode.

    Adj5S0: SUB.W   D1,D2           ; D1 = the dots R#18 shifts the picture

**After** (commit 7a73f70, 5.9): on a line with YJK on (R#25 bit 3) the shift is 4 dots more.

    Adj5S0: BTST    #3,AdjCur+6     ; R#25: YJK on this line?
            BEQ.S   Adj5Y0
            ADDQ.W  #4,D1           ; the V9958 shows a YJK line 4 dots later
    Adj5Y0: SUB.W   D1,D2

*Source: AmiMSX 5.9, AmiMSX_Main_v3.1.asm (freeware, used with permission).*

**Why.** At the same R#18 setting the V9958 shows a YJK line 4 dots to the right of a line in any other mode. openMSX models it as "horizontal adjust + 4 when R#25 bit 3 is set", taken up at the next line when either changes. Criterion sets R#18 to 4 on its band lines, which cancels the delay, so on the real chip the band lines up with the SCREEN 5 picture below. An emulator that applies R#18 alone puts the band 4 dots left. The extra 4 dots must go everywhere the shift is used: here the bitplane scroll, the 32-bit fetch window, a wide SCREEN 8 top, the sprites and the RTG blit.

**Evidence.** Criterion's band now spans exactly the title's columns on AGA and RTG, and PapaZero R's title sits 4 dots right of a SCREEN 5 picture, both as in openMSX. A real A1200 showed the band aligned. The 15-title smoke tests (normal and turbo R builds) did not change, because none of those titles uses YJK: a regression suite says nothing about a mode it never shows.

**Look up.** Commit 7a73f70; `YJKADJ` in `AmiMSX_Main_v3.1.asm`; `RtgPut` in `AmiMSX_Rtg_v4.asm`.

## Drawing a whole frame at once: when, and from which table (AmiMasterGear)

AmiMasterGear's AGA program draws a frame in one go: background, sprites and copper list from VRAM and the VDP registers as they are at one moment. The real console draws each line from the VDP as it is at that line. The two agree only if the game leaves the picture's data alone while the picture is on screen. Gunstar Heroes on the Game Gear does neither, and it showed two separate faults. The RTG program renders line by line and was already right, which made it the reference on the Amiga side.

### Draw at the end of the visible lines, not at the frame interrupt's line

**Problem.** Gunstar Heroes (Game Gear), AGA program, A1200 PiStorm and WinUAE: the intro's walking figure had extra legs made of blocks, a green X block appeared, and the heroes were garbled. RTG was correct.

**Before** (AmiMasterGear 2.1): the frame step (`Emula1Frame`: background, sprites, copper list, the copy to the screen) ran on line 193, the line where the Z80's frame interrupt flag is set.

**After** (commit 2b412ce, switch `AMG_AGALINE`; `AL22=1` builds without it): the frame step moves to the first line after the visible ones. On the Game Gear that is line 168 (184 in 224-line mode), because only lines 24-167 reach the LCD. On the Master System it is line 192 (224). The Z80 side stays where it was: the frame flag is still set on line 193.

	AmgAgaPatch:
		...
		MOVE.W	#192,D0			; Master System: the picture ends at 192 (224)
		TST.B	AmgM224On
		BEQ.S	.h
		MOVE.W	#224,D0
	.h:	MOVE.L	#AmgAgaVbl,4(A0,D0.W*4)	; line 193 (225): frame flag only, no draw
		TST.B	Regs+Consola
		BEQ.S	.ms
		MOVE.W	AmgGgLine,D0		; Game Gear: the LCD's last line + 1, 168 (184)
		ADD.W	#144,D0
	.ms:	MOVE.W	D0,AmgAgaLn
		MOVE.L	(A0,D0.W*4),AmgAgaNext
		MOVE.L	#AmgAgaGo,(A0,D0.W*4)	; the draw, then the line's own entry

*Source: AmiMasterGear 2.2 test build, src/AmgAgaLine.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** Gunstar blanks the display at line 168, where the Game Gear's window ends, and uploads the next frame's sprite patterns and sprite table in lines 168-192. A draw on line 193 mixes that next-frame data into this frame. The Game Gear's LCD shows only a window of the Master System's picture, so the "end of the picture" is earlier than the interrupt suggests. Three other games in the baseline write VRAM in those lines as well (Shining Force, Defenders of Oasis, GG Shinobi).

**Evidence.** The fault was confirmed before any code changed. A VRAM snapshot from Mesen taken at line 24 renders like Mesen, and one taken at line 193 renders exactly the AGA glitch. After the change the 115-game AGA baseline against Mesen did not change (NTSC 102 match / 9 close / 4 away; PAL 102 / 8 / 5). On a 68030/50 in WinUAE, Sonic and Micro Machines stayed inside the previous build's speed ranges. On the A1200 the tester saw the intro, HUD and player drawn right up to the first boss.

**Look up.** Switch `AMG_AGALINE`, commit 2b412ce; `docs/plan-2.2.md`.

### A sprite table switched in the middle of the picture: one sprite pass per segment

**Problem.** Gunstar Heroes in play, AGA program: the player vanished for the whole boss fight, the HUD digits were garbled and the weapon-menu icons became red squares. RTG was correct.

**Before** (AmiMasterGear 2.1): one sprite pass a frame, from the sprite table at the address in register 5 at the time of the draw.

**After** (commit 2b412ce, switch `AMG_AGALINE`): a register 5 write with a new value inside the picture starts a segment from the next line. The sprite pass runs once per segment, from that segment's table, and draws only into that segment's lines. With one segment, the old pass runs unchanged.

	AmgAgaR5:
		MOVE.B	VDPRegs+5,D1
		CMP.B	AmgAgaCur5,D1
		BNE.S	.chg			; same value: nothing to log
		...
	.chg:	MOVE.B	D1,AmgAgaCur5
		...
		MOVE.W	CurLine(A3),D1
		CMP.W	AmgAgaLn,D1
		BCC.S	.next			; after the draw: the next frame's first value
		ADDQ.W	#1,D1			; a new segment from the next line
		...

*Source: AmiMasterGear 2.2 test build, src/AmgAgaLine.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** Gunstar keeps two sprite tables. The status bar and menu icons use the table at $1F00 at the top of the screen; the player and enemies use the one at $3F00 from about line 100 down, and the split moves with the scene. A frame drawn from one table loses half the sprites. Before adding a log, check which registers games actually change in the picture. In the baseline, register 5 changed mid-picture only in Gunstar (plus one frame of another game with the display off). Register 6 (pattern base) changed in one frame of two games, and register 1's size bits only with the display off. So only register 5 got the log. It costs one compare per register 5 write.

**Evidence.** Per-line rendering of the same frames matches Mesen; single-table rendering matches the old glitch. After the change, the player, HUD and weapon icons are right on the A1200, Gunstar play runs at 118-122% on a 68030/50, and the 115-game baseline did not change. Not modelled: the 8-sprites-a-line limit. Gunstar puts up to 14 on a line, so where the console drops some, AmiMasterGear still draws them all.

**Look up.** `AmgAgaR5`, `AmgAgaSegs` in `src/AmgAgaLine.asm`; commit 2b412ce.

### Two renderers check each other

When one program has an RTG renderer that works line by line and an AGA renderer that works a frame at once, each is a reference for the other, with no PC emulator needed. In Back to the Future III (Master System), the RTG program splits the horse's back legs where the white track meets the sand. The AGA program draws them whole, which points to RTG's handling of a mid-picture scroll change. The title screen goes the other way: garbled beside BACK on AGA, right on RTG. Both are still open. The lesson so far: when a fault shows on only one display, photograph the same moment on the other before opening a reference emulator. It tells you which renderer to read, and it costs the tester one restart.

## A transfer read at the frame's end must use the registers its lines were shown with (AmiGameBoy)

### Super Game Boy palettes read through the wrong tile area

**Problem.** Arcade Classic No. 1 (Super Game Boy), AmiGameBoy 2.4 and 2.5: a black screen from the title on, with the game still running.

**Before.** A Super Game Boy VRAM transfer (PAL_TRN and its siblings) was read once, at line 144, using LCDC, the scroll registers and BGP as they were at that moment.

**After** (switch `HY_FIX251`, commit d1ace74): while a transfer waits, the line handler keeps LCDC, SCX, SCY and BGP as each of the transfer's 13 tile rows starts being shown. The read at the end of the frame takes each row with its own registers. Rows not shown since the command still use the values at line 144.

**Why.** The real Super Game Boy takes the transfer from the picture as it is sent out line by line. Arcade Classic sends its transfers twice. The second time, an LYC interrupt at line 72 switches LCDC bit 4 off, so by line 144 the tile data base is $8800 instead of $8000. Read from $8800, the palette block was almost all zero, and the palettes the game then chose were black. It's the same mistake as Gunstar Heroes above: a frame-end reader that takes mid-frame state from the frame's end.

**Evidence.** After the fix, the second PAL_TRN reads the same 4 KB as the first, and the title appears with its border. Paired runs with and without the fix, with snapshots every 100 frames to 2,400, were identical on 8 other SGB carts (the SGB test cart, Pokemon Red and Yellow, Link's Awakening DX and others).

**Look up.** Switch `HY_FIX251`; `sgb_hline`, `sgb_vrreg` in `src/hybrid/sgb.s`; notes `docs/sgb-log.md`.

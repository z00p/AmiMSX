;	 ------------------------------------------------------------
;	- Accurate FM: the YM2413 (OPLL) per sample, from emu2413 1.6.4 -
;	 ------------------------------------------------------------
;
; A 68k port of emu2413 1.6.4 (MIT licence, (C) Mitsutaka Okazaki;
; Docs/LICENSE.emu2413): the chip at its own rate, 3579545 / 72 = 49,716
; Hz, bit-exact with emu2413's update_output() at that rate and with its
; YM2413 ROM bank. The spec is emu2413 itself: tools/opll/opllref.c renders
; the same binary write log, and tools/opll_check.py compares all 14 channel
; outputs and the sum, sample by sample. Design notes: amimsx-plan
; fm-accurate-design.md.
;
; Self-contained, so the same source assembles into AmiMSX (-DFMACC), the
; CLI timing tool and the Linux test driver (tools/opll):
;  - all state in one block of OP_SIZE bytes (A6), the caller's memory;
;  - constant tables PC-relative (Sound/opll_tab.i, made from emu2413's
;    own tables by tools/opll/opll_mktab.c);
;  - no stack use beyond BSR/JSR return addresses.
;
; Entry points (A6 = the state block, all three):
;  OpllInit     builds the tables in the block and resets the chip.
;  OpllWrite    D0.B = register, D1.B = value (emu2413's OPLL_writeReg).
;               Uses D0-D5, A0-A2.
;  OpllRender   D7.L = samples (> 0), A4 = output: a word a sample, the
;               16-bit sum of the 14 channel outputs (emu2413's mix_output)
;               through the MSX's FM output filter (below; -DOPLLRAW: the
;               sum itself); with OPLLCHK also the 14 channel outputs after
;               it (15 words a sample). A4 ends past the output. Uses D0-D7,
;               A0-A5.
; Writes go between OpllRender calls: render up to a write's sample, write,
; render on.
;
; How it follows emu2413 (exactness first):
;  - one sample is update_output: the LFOs, the short noise from the last
;    sample's HH and CYM phases, the 18 slots (pending updates, envelope,
;    phase), the channels, the noise stepped 14, 2 and 2 times between
;    channels 7, 8 and 9. Each channel's two slots are updated just before
;    its output (no slot reads another's state in update_slots, apart from a
;    carrier's key-on resetting its modulator's phase after that has run);
;  - update_requests is kept (SL_UPD): a write marks the slot, the slot's
;    next update commits it. Bit UPD_PG is ours: the phase step, after a
;    write to F-number, block, ML or PM (calc_phase reads them live), and
;    every slot when the vibrato index (pm_phase >> 10) moves;
;  - the envelope's rate gives a shift, masks and a 16-byte step row
;    (OpAttT/OpDecT: lookup_attack/decay_step for each counter >> shift);
;  - the phase is held << 13, so its 19-bit wrap is the 32-bit wrap;
;  - exp and sign are one 16,384-word table (OP_LIN) on log-sine +
;    attenuation: the wave tables carry the sign in bit 13, not 15;
;  - the noise LFSR goes 7 or 8 steps at a time by table (OpNz*T);
;  - emu2413's quirks stay: in rhythm mode channels 7-9's last melody
;    outputs stay in the sum (and the drums' in melody mode), a negative
;    zero is -2, the sum wraps at 16 bits.
;
; Silent channels skipped (-DOPLLSKIP=1 or 2; the C reference has the same
; under -DOPLL_SKIP, tools/emu2413/emu2413.c): a melody channel or the bass
; drum whose carrier is silent (SUSTAIN or RELEASE above 123: it stays so
; until a write, its output 0) is marked after its sample, with the test
; register 0, and skipped from the next sample until any write:
;  1 (exact): only when both slots are fixed and silent (no update pending,
;    SUSTAIN or RELEASE above 123 at 127 or rate 0) and the modulator's
;    feedback history is 0; a skipped sample moves the phases only, so the
;    output is emu2413's, bit for bit. A vibrato step ends it.
;  2 (fast): both slots frozen (no envelope, phase or feedback history), so
;    the modulator's state at the next key-on differs from the chip's.
;
; The MSX's FM output filter (default; -DOPLLRAW leaves it out): the chip's
; sum through two one-pole low-passes at the chip rate, as the analogue stage
; after the chip (op-amp and RC) does, before any rate conversion:
;   x = sum << 14; y1 += (x - y1) * 5/16; y2 += (y1 - y2) * 35/64;
;   output y2 >> 14 (each product as arithmetic shifts, each rounded down:
;   d >> 2 + d >> 4, and d >> 1 + d >> 5 + d >> 6).
; About 2.97 kHz and 6.26 kHz as one-pole corners: -2.0 dB at 2 kHz, -5.8 at
; 4 kHz, -12.7 at 8 kHz, -17.9 at 12.5 kHz. Fitted to the 1992 Illusion City soundtrack CD
; (MSX2; its FM is cut so, its PSG not), not yet measured on hardware.
; tools/opll/opllref.c does the same (-r: without).

	INCLUDE	"Sound/opll_tab.i"
	EVEN

; Envelope states (emu2413's order)
OPS_ATT=0
OPS_DEC=1
OPS_SUS=2
OPS_REL=3
OPS_DAMP=4

; Pending updates (emu2413's, then ours)
UPD_WS=1
UPD_TLL=2
UPD_RKS=4
UPD_EG=8
UPD_PG=16
UPD_ALL=255

; Slot (emu2413's OPLL_SLOT, with the rate's derived values)
SL_PHASE=0		; L pg_phase << 13
SL_INC=4		; L phase step << 13 (calc_phase's, PM included)
SL_OUT0=8		; W output[0] (modulators: the feedback history)
SL_OUT1=10		; W output[1]
SL_PGOUT=12		; W pg_out (0-1023)
SL_EG=14		; W eg_out (0-127)
SL_TLL=16		; W tll
SL_DMASK=18		; W decay step when (counter & DMASK) = 0 (rate 0: $FFFF)
SL_AMASK=20		; W attack step when (counter & AMASK) = 0 (mask & ~3)
SL_MASK=22		; W (1 << eg_shift) - 1
SL_ATAB=24		; L attack step row (16 bytes)
SL_DTAB=28		; L decay step row
SL_PATCH=32		; L patch
SL_WAVE=36		; L wave table (OpWaveT: full or half)
SL_STATE=40		; B eg_state
SL_UPD=41		; B update_requests
SL_SHIFT=42		; B eg_shift
SL_RATEH=43		; B eg_rate_h
SL_RATEL=44		; B eg_rate_l
SL_RKS=45		; B rks
SL_TYPE=46		; B type (0 modulator, 1 carrier, 3 rhythm single slot)
SL_KEY=47		; B key_flag
SL_SUS=48		; B sus_flag
SL_KEEP=49		; B pg_keep
SL_BLK=50		; B blk
SL_NUM=51		; B number
SL_FNUM=52		; W fnum (9 bits)
SL_BLKF=54		; W blk_fnum
SL_VOL=56		; W volume
SL_SIZE=64

; Patch (emu2413's OPLL_PATCH, bytes, with derived values)
PA_TL=0
PA_FB=1
PA_EG=2
PA_ML=3
PA_AR=4
PA_DR=5
PA_SL=6
PA_RR=7
PA_KR=8
PA_KL=9
PA_PM=10
PA_WS=11
PA_AM=12
PA_FBSH=13		; B 9 - FB
PA_AMW=14		; W AM ? $FFFF : 0
PA_FBM=16		; W FB ? $3FF : 0
PA_SIZE=32

; The state block
OP_REG=0		; 64 registers
OP_PATNUM=64		; 9 patch numbers
OP_TEST=73		; B test_flag
OP_RHY=74		; B rhythm_mode
OP_SHORT=75		; B short_noise (0 / $FF)
OP_KEYST=76		; L slot_key_status
OP_EGCNT=80		; W eg_counter (its low 16 bits: calc_envelope's)
OP_AMSUB=82		; W am_phase & 63
OP_AMIDX=84		; W (am_phase >> 6) % 210
OP_LFOAM=86		; W lfo_am
OP_PMPH=88		; L pm_phase
OP_PMIDX=92		; W (pm_phase >> 10) & 7
OP_NOISE=96		; L noise
OP_CHOUT=100		; 14 W ch_out
	IFND	OPLLRAW
OP_LPF=128		; 2 L: the output filter's y1, y2 (<< 14)
OP_X=136
	ELSE
OP_X=128
	ENDC
	IFD	OPLLSKIP
OP_SKIP=OP_X		; 9 B: the channel is skipped (16 bytes)
OP_NULLP=OP_X+16	; the null patch (PA_SIZE)
	ELSE
OP_NULLP=OP_X		; the null patch (PA_SIZE)
	ENDC
OP_SLOT=OP_NULLP+PA_SIZE	; 18 slots
OP_PATCH=OP_SLOT+18*SL_SIZE	; 38 patches (19 x modulator, carrier)
OP_LIN=OP_PATCH+38*PA_SIZE	; 16,384 W: exp with sign
OP_SIZE=OP_LIN+32768

; -------------------------------------> OpllInit: A6 = the block.
	CNOP	0,4
OpllInit:
	LEA	OP_LIN(A6),A0		; lookup_exp_table for i = 0-8191 (sign
	LEA	OP_LIN+16384(A6),A1	; clear) and 8192-16383 (sign set):
	LEA	OpExpT(PC),A2		; t = exp[(i & 255) ^ 255] + 1024,
	MOVEQ	#0,D0			; res = t >> (i >> 8), out res << 1 or
OpInL:	MOVE.W	D0,D1			; ~res << 1.
	AND.W	#$FF,D1
	MOVE.W	(A2,D1.W*2),D2
	MOVE.W	D0,D1
	LSR.W	#8,D1
	LSR.W	D1,D2			; (counts 16-31 give 0, as in C)
	MOVE.W	D2,D3
	ADD.W	D3,D3
	MOVE.W	D3,(A0)+
	NOT.W	D2
	ADD.W	D2,D2
	MOVE.W	D2,(A1)+
	ADDQ.W	#1,D0
	CMP.W	#8192,D0
	BNE.S	OpInL
	LEA	OpRomT(PC),A0		; The ROM bank into patches 0-37
	LEA	OP_PATCH(A6),A1		; (OPLL_setPatch).
	MOVEQ	#19-1,D7
OpInP:	BSR	OplDump
	ADDQ.W	#8,A0
	LEA	2*PA_SIZE(A1),A1
	DBF	D7,OpInP
;	(falls into OpllReset)

; -------------------------------------> OpllReset: emu2413's OPLL_reset.
OpllReset:
	MOVE.L	A6,A0			; Registers and globals to 0.
	MOVE.W	#OP_SLOT/4-1,D0
OpRsC:	CLR.L	(A0)+
	DBF	D0,OpRsC
	MOVE.L	#1,OP_NOISE(A6)
	MOVE.B	#9,OP_NULLP+PA_FBSH(A6)
	LEA	OP_SLOT(A6),A0		; reset_slot
	MOVEQ	#0,D7
OpRsS:	MOVE.L	A0,A1
	MOVEQ	#SL_SIZE/4-1,D0
OpRsS1:	CLR.L	(A1)+
	DBF	D0,OpRsS1
	MOVE.B	D7,SL_NUM(A0)
	MOVE.B	D7,D0
	AND.B	#1,D0
	MOVE.B	D0,SL_TYPE(A0)
	LEA	OpWaveT(PC),A1
	MOVE.L	A1,SL_WAVE(A0)
	MOVE.B	#OPS_REL,SL_STATE(A0)
	MOVE.W	#127,SL_EG(A0)
	LEA	OP_NULLP(A6),A1
	MOVE.L	A1,SL_PATCH(A0)
	BSR	OplRate0		; (rate 0: the derived values)
	LEA	SL_SIZE(A0),A0
	ADDQ.W	#1,D7
	CMP.W	#18,D7
	BNE.S	OpRsS
	MOVEQ	#0,D7			; set_patch(ch, 0)
OpRsP:	MOVE.W	D7,D2
	MOVEQ	#0,D3
	BSR	OplSetPat
	ADDQ.W	#1,D7
	CMP.W	#9,D7
	BNE.S	OpRsP
	MOVEQ	#0,D7			; OPLL_writeReg(i, 0), i = 0-3Fh
OpRsW:	MOVE.W	D7,D0
	MOVEQ	#0,D1
	BSR	OpllWrite
	ADDQ.W	#1,D7
	CMP.W	#$40,D7
	BNE.S	OpRsW
	RTS

; A0 = 8 register bytes -> A1 = two patches (OPLL_dumpToPatch). Uses D0-D1.
OplDump:
	MOVE.B	(A0),D0			; AM PM EG KR ML
	MOVE.B	1(A0),D1
	BSR	OplDp01
	MOVE.B	2(A0),D0		; KL TL (modulator)
	MOVE.B	D0,D1
	LSR.B	#6,D1
	MOVE.B	D1,PA_KL(A1)
	AND.B	#63,D0
	MOVE.B	D0,PA_TL(A1)
	CLR.B	PA_TL+PA_SIZE(A1)
	MOVE.B	3(A0),D0		; KL(C) WS(C) WS(M) FB
	BSR	OplDp3
	MOVE.B	4(A0),D0		; AR DR
	MOVE.B	D0,D1
	LSR.B	#4,D1
	MOVE.B	D1,PA_AR(A1)
	AND.B	#15,D0
	MOVE.B	D0,PA_DR(A1)
	MOVE.B	5(A0),D0
	MOVE.B	D0,D1
	LSR.B	#4,D1
	MOVE.B	D1,PA_AR+PA_SIZE(A1)
	AND.B	#15,D0
	MOVE.B	D0,PA_DR+PA_SIZE(A1)
	MOVE.B	6(A0),D0		; SL RR
	MOVE.B	D0,D1
	LSR.B	#4,D1
	MOVE.B	D1,PA_SL(A1)
	AND.B	#15,D0
	MOVE.B	D0,PA_RR(A1)
	MOVE.B	7(A0),D0
	MOVE.B	D0,D1
	LSR.B	#4,D1
	MOVE.B	D1,PA_SL+PA_SIZE(A1)
	AND.B	#15,D0
	MOVE.B	D0,PA_RR+PA_SIZE(A1)
	RTS
OplDp01:
	BSR.S	OplAmPm
	MOVE.B	D1,D0
	LEA	PA_SIZE(A1),A1
	BSR.S	OplAmPm
	LEA	-PA_SIZE(A1),A1
	RTS
; D0.B = AM PM EG KR ML byte -> the patch at A1. Uses D2.
OplAmPm:
	BTST	#7,D0
	SNE	PA_AM(A1)
	SNE	PA_AMW(A1)
	SNE	PA_AMW+1(A1)
	AND.B	#1,PA_AM(A1)
	BTST	#6,D0
	SNE	PA_PM(A1)
	AND.B	#1,PA_PM(A1)
	BTST	#5,D0
	SNE	PA_EG(A1)
	AND.B	#1,PA_EG(A1)
	BTST	#4,D0
	SNE	PA_KR(A1)
	AND.B	#1,PA_KR(A1)
	MOVE.B	D0,D2
	AND.B	#15,D2
	MOVE.B	D2,PA_ML(A1)
	RTS
; D0.B = register 3 -> modulator (A1) WS FB, carrier KL WS.
OplDp3:
	MOVE.B	D0,D1
	LSR.B	#6,D1
	MOVE.B	D1,PA_KL+PA_SIZE(A1)
	BTST	#4,D0
	SNE	PA_WS+PA_SIZE(A1)
	AND.B	#1,PA_WS+PA_SIZE(A1)
	BTST	#3,D0
	SNE	PA_WS(A1)
	AND.B	#1,PA_WS(A1)
	AND.B	#7,D0
	MOVE.B	D0,PA_FB(A1)
	CLR.B	PA_FB+PA_SIZE(A1)
	MOVE.B	#9,PA_FBSH+PA_SIZE(A1)
	CLR.W	PA_FBM+PA_SIZE(A1)
; D0.B = FB -> the modulator's derived FBSH, FBM.
OplFb:	MOVEQ	#9,D1
	SUB.B	D0,D1
	MOVE.B	D1,PA_FBSH(A1)
	MOVEQ	#0,D1
	TST.B	D0
	BEQ.S	OpFb0
	MOVE.W	#$3FF,D1
OpFb0:	MOVE.W	D1,PA_FBM(A1)
	RTS

; -------------------------------------> OpllWrite: D0.B = register,
; D1.B = value (OPLL_writeReg). Uses D0-D5, A0-A2.
	CNOP	0,4
OpllWrite:
	AND.W	#$FF,D0
	AND.W	#$FF,D1
	CMP.W	#$40,D0
	BCC	OpWrX
	IFD	OPLLSKIP		; (any write ends the skips)
	CLR.L	OP_SKIP(A6)
	CLR.L	OP_SKIP+4(A6)
	CLR.B	OP_SKIP+8(A6)
	ENDC
	CMP.W	#$10,D0			; Mirrors: 19h-1Fh, 29h-2Fh, 39h-3Fh.
	BCS.S	OpWr1
	MOVE.W	D0,D2
	AND.W	#$0F,D2
	CMP.W	#9,D2
	BCS.S	OpWr1
	SUB.W	#9,D0
OpWr1:	MOVE.B	D1,OP_REG(A6,D0.W)
	CMP.W	#$08,D0
	BCS	OpWrPat
	CMP.W	#$0E,D0
	BEQ	OpWrE
	CMP.W	#$0F,D0
	BEQ	OpWrF
	CMP.W	#$10,D0
	BCS	OpWrX
	CMP.W	#$19,D0
	BCS	OpWr10
	CMP.W	#$20,D0
	BCS	OpWrX
	CMP.W	#$29,D0
	BCS	OpWr20
	CMP.W	#$30,D0
	BCS	OpWrX
	CMP.W	#$39,D0
	BCS	OpWr30
OpWrX:	RTS

OpWrF:	MOVE.B	D1,OP_TEST(A6)		; 0Fh: test
	RTS

OpWrE:	BSR	OplRhy			; 0Eh: rhythm mode, keys
	BRA	OplKeys

OpWr10:	SUB.W	#$10,D0			; 10h-18h: F-number low
	MOVE.W	D0,D2
	MOVEQ	#0,D3
	MOVE.B	OP_REG+$20(A6,D2.W),D3
	AND.W	#1,D3
	LSL.W	#8,D3
	ADD.W	D1,D3
	BRA	OplSetFn

OpWr20:	SUB.W	#$20,D0			; 20h-28h: sus, key, block, F-number 8
	MOVE.W	D0,D2
	MOVE.W	D1,D4
	MOVE.W	D1,D3
	AND.W	#1,D3
	LSL.W	#8,D3
	MOVE.B	OP_REG+$10(A6,D2.W),D3
	BSR	OplSetFn		; (keeps D2, D4)
	MOVE.W	D4,D3
	LSR.W	#1,D3
	AND.W	#7,D3
	BSR	OplSetBk
	MOVE.W	D4,D3			; set_sus_flag
	LSR.W	#5,D3
	AND.B	#1,D3
	BSR	OplSlots
	MOVE.B	D3,SL_SUS(A1)
	OR.B	#UPD_EG,SL_UPD(A1)
	BTST	#0,SL_TYPE(A0)
	BEQ.S	OpW20a
	MOVE.B	D3,SL_SUS(A0)
	OR.B	#UPD_EG,SL_UPD(A0)
OpW20a:	BRA	OplKeys

OpWr30:	SUB.W	#$30,D0			; 30h-38h: instrument, volume
	MOVE.W	D0,D2
	MOVE.W	D1,D4
	BTST	#5,OP_REG+$0E(A6)
	BEQ.S	OpW30p
	CMP.W	#6,D2
	BCS.S	OpW30p
	CMP.W	#7,D2			; (rhythm: 37h, 38h are the HH and
	BCS.S	OpW30v			; TOM volumes)
	MOVE.W	D1,D3
	LSR.W	#4,D3
	LSL.W	#2,D3
	BSR	OplSlots
	MOVE.W	D3,SL_VOL(A0)
	OR.B	#UPD_TLL,SL_UPD(A0)
	BRA.S	OpW30v
OpW30p:	MOVE.W	D1,D3
	LSR.W	#4,D3
	BSR	OplSetPat
OpW30v:	MOVE.W	D4,D3			; set_volume
	AND.W	#15,D3
	LSL.W	#2,D3
	BSR	OplSlots
	MOVE.W	D3,SL_VOL(A1)
	OR.B	#UPD_TLL,SL_UPD(A1)
	RTS

; 00h-07h: the custom instrument (patches 0 and 1); the slots of channels
; playing it get their updates.
OpWrPat:
	LEA	OP_PATCH(A6),A1
	MOVE.W	D0,D2
	MOVE.B	D1,D0
	JMP	OpWrPJ(PC,D2.W*4)
OpWrPJ:	BRA.W	OpWP0
	BRA.W	OpWP1
	BRA.W	OpWP2
	BRA.W	OpWP3
	BRA.W	OpWP4
	BRA.W	OpWP5
	BRA.W	OpWP6
	BRA.W	OpWP7
OpWP0:	BSR	OplAmPm
	MOVEQ	#UPD_RKS|UPD_EG|UPD_PG,D3
	MOVEQ	#0,D4
	BRA	OplReq0
OpWP1:	LEA	PA_SIZE(A1),A1
	BSR	OplAmPm
	MOVEQ	#0,D3
	MOVEQ	#UPD_RKS|UPD_EG|UPD_PG,D4
	BRA	OplReq0
OpWP2:	MOVE.B	D0,D1
	LSR.B	#6,D1
	MOVE.B	D1,PA_KL(A1)
	AND.B	#63,D0
	MOVE.B	D0,PA_TL(A1)
	MOVEQ	#UPD_TLL,D3
	MOVEQ	#0,D4
	BRA	OplReq0
OpWP3:	MOVE.B	D0,D1
	LSR.B	#6,D1
	MOVE.B	D1,PA_KL+PA_SIZE(A1)
	BTST	#4,D0
	SNE	PA_WS+PA_SIZE(A1)
	AND.B	#1,PA_WS+PA_SIZE(A1)
	BTST	#3,D0
	SNE	PA_WS(A1)
	AND.B	#1,PA_WS(A1)
	AND.B	#7,D0
	MOVE.B	D0,PA_FB(A1)
	BSR	OplFb
	MOVEQ	#UPD_WS,D3
	MOVEQ	#UPD_WS|UPD_TLL,D4
	BRA	OplReq0
OpWP5:	LEA	PA_SIZE(A1),A1
	MOVEQ	#0,D3
	MOVEQ	#UPD_EG,D4
	BRA.S	OpWPad
OpWP4:	MOVEQ	#UPD_EG,D3
	MOVEQ	#0,D4
OpWPad:	MOVE.B	D0,D1
	LSR.B	#4,D1
	MOVE.B	D1,PA_AR(A1)
	AND.B	#15,D0
	MOVE.B	D0,PA_DR(A1)
	BRA	OplReq0
OpWP7:	LEA	PA_SIZE(A1),A1
	MOVEQ	#0,D3
	MOVEQ	#UPD_EG,D4
	BRA.S	OpWPsr
OpWP6:	MOVEQ	#UPD_EG,D3
	MOVEQ	#0,D4
OpWPsr:	MOVE.B	D0,D1
	LSR.B	#4,D1
	MOVE.B	D1,PA_SL(A1)
	AND.B	#15,D0
	MOVE.B	D0,PA_RR(A1)
;	(falls into OplReq0)

; D3.B / D4.B: updates for the modulators / carriers of the channels on
; patch 0 (the custom instrument).
OplReq0:
	MOVEQ	#0,D2
OpRq0:	TST.B	OP_PATNUM(A6,D2.W)
	BNE.S	OpRq1
	BSR	OplSlots
	OR.B	D3,SL_UPD(A0)
	OR.B	D4,SL_UPD(A1)
OpRq1:	ADDQ.W	#1,D2
	CMP.W	#9,D2
	BNE.S	OpRq0
	RTS

; D2.W = channel -> A0 = its modulator slot, A1 = its carrier.
OplSlots:
	MOVE.W	D2,D5
	LSL.W	#7,D5
	LEA	OP_SLOT(A6,D5.W),A0
	LEA	SL_SIZE(A0),A1
	RTS

; set_patch: D2.W = channel, D3.W = patch number (0-18). Keeps D2-D4.
OplSetPat:
	MOVE.B	D3,OP_PATNUM(A6,D2.W)
	BSR	OplSlots
	MOVE.W	D3,D5
	LSL.W	#6,D5			; (2 x PA_SIZE)
	LEA	OP_PATCH(A6,D5.W),A2
	MOVE.L	A2,SL_PATCH(A0)
	LEA	PA_SIZE(A2),A2
	MOVE.L	A2,SL_PATCH(A1)
	ST	SL_UPD(A0)
	ST	SL_UPD(A1)
	RTS

; set_fnumber: D2.W = channel, D3.W = F-number (9 bits). Keeps D2-D4.
OplSetFn:
	BSR	OplSlots
	BSR.S	OpSFn1
	MOVE.L	A1,A0
OpSFn1:	MOVE.W	D3,SL_FNUM(A0)
	MOVE.W	SL_BLKF(A0),D5
	AND.W	#$E00,D5
	MOVE.W	D3,D1
	AND.W	#$1FF,D1
	OR.W	D1,D5
	MOVE.W	D5,SL_BLKF(A0)
	OR.B	#UPD_EG|UPD_RKS|UPD_TLL|UPD_PG,SL_UPD(A0)
	RTS

; set_block: D2.W = channel, D3.W = block. Keeps D2-D4.
OplSetBk:
	BSR	OplSlots
	BSR.S	OpSBk1
	MOVE.L	A1,A0
OpSBk1:	MOVE.B	D3,SL_BLK(A0)
	MOVE.W	SL_BLKF(A0),D5
	AND.W	#$1FF,D5
	MOVE.W	D3,D1
	AND.W	#7,D1
	LSL.W	#8,D1
	ADD.W	D1,D1
	OR.W	D1,D5
	MOVE.W	D5,SL_BLKF(A0)
	OR.B	#UPD_EG|UPD_RKS|UPD_TLL|UPD_PG,SL_UPD(A0)
	RTS

; update_rhythm_mode
OplRhy:
	MOVE.B	OP_REG+$0E(A6),D0
	LSR.B	#5,D0
	AND.B	#1,D0
	CMP.B	OP_RHY(A6),D0
	BEQ	OpRhX
	MOVE.B	D0,OP_RHY(A6)
	LEA	OP_SLOT+14*SL_SIZE(A6),A0
	TST.B	D0
	BEQ.S	OpRhOf
	MOVE.B	#3,SL_TYPE(A0)		; HH
	MOVE.B	#1,SL_KEEP(A0)
	MOVE.B	#3,SL_TYPE+SL_SIZE(A0)	; SD
	MOVE.B	#3,SL_TYPE+2*SL_SIZE(A0)	; TOM
	MOVE.B	#3,SL_TYPE+3*SL_SIZE(A0)	; CYM
	MOVE.B	#1,SL_KEEP+3*SL_SIZE(A0)
	MOVEQ	#6,D2
	MOVEQ	#16,D3
	BSR	OplSetPat
	MOVEQ	#7,D2
	MOVEQ	#17,D3
	BSR	OplSetPat
	MOVEQ	#8,D2
	MOVEQ	#18,D3
	BSR	OplSetPat
	LEA	OP_SLOT+14*SL_SIZE(A6),A0
	MOVE.B	OP_REG+$37(A6),D3	; set_slot_volume(HH), (TOM)
	BSR.S	OpRhVo
	LEA	OP_SLOT+16*SL_SIZE(A6),A0
	MOVE.B	OP_REG+$38(A6),D3
OpRhVo:	AND.W	#$F0,D3
	LSR.W	#2,D3
	MOVE.W	D3,SL_VOL(A0)
	OR.B	#UPD_TLL,SL_UPD(A0)
	RTS
OpRhOf:	CLR.B	SL_TYPE(A0)
	CLR.B	SL_KEEP(A0)
	MOVE.B	#1,SL_TYPE+SL_SIZE(A0)
	CLR.B	SL_TYPE+2*SL_SIZE(A0)
	MOVE.B	#1,SL_TYPE+3*SL_SIZE(A0)
	CLR.B	SL_KEEP+3*SL_SIZE(A0)
	MOVEQ	#6,D2
OpRhO1:	MOVEQ	#0,D3
	MOVE.B	OP_REG+$30(A6,D2.W),D3
	LSR.W	#4,D3
	BSR	OplSetPat
	ADDQ.W	#1,D2
	CMP.W	#9,D2
	BNE.S	OpRhO1
OpRhX:	RTS

; update_key_status
OplKeys:
	MOVEQ	#0,D1			; D1 = new key bits (slot i: bit i)
	MOVEQ	#0,D2
	MOVEQ	#3,D3
OpKy1:	BTST	#4,OP_REG+$20(A6,D2.W)
	BEQ.S	OpKy2
	OR.L	D3,D1
OpKy2:	LSL.L	#2,D3
	ADDQ.W	#1,D2
	CMP.W	#9,D2
	BNE.S	OpKy1
	MOVE.B	OP_REG+$0E(A6),D0
	BTST	#5,D0
	BEQ.S	OpKy3
	BTST	#4,D0			; BD
	BEQ.S	OpKyB
	OR.L	#3<<12,D1
OpKyB:	BTST	#0,D0			; HH
	BEQ.S	OpKyH
	BSET	#14,D1
OpKyH:	BTST	#3,D0			; SD
	BEQ.S	OpKyS
	BSET	#15,D1
OpKyS:	BTST	#2,D0			; TOM
	BEQ.S	OpKyT
	BSET	#16,D1
OpKyT:	BTST	#1,D0			; CYM
	BEQ.S	OpKy3
	BSET	#17,D1
OpKy3:	MOVE.L	OP_KEYST(A6),D2
	MOVE.L	D1,OP_KEYST(A6)
	EOR.L	D1,D2			; changed
	BEQ.S	OpKyX
	LEA	OP_SLOT(A6),A0
	MOVEQ	#0,D3
OpKy4:	BTST	D3,D2
	BEQ.S	OpKy6
	BTST	D3,D1
	BEQ.S	OpKy5
	MOVE.B	#1,SL_KEY(A0)		; slotOn
	MOVE.B	#OPS_DAMP,SL_STATE(A0)
	OR.B	#UPD_EG,SL_UPD(A0)
	BRA.S	OpKy6
OpKy5:	CLR.B	SL_KEY(A0)		; slotOff
	BTST	#0,SL_TYPE(A0)
	BEQ.S	OpKy6
	MOVE.B	#OPS_REL,SL_STATE(A0)
	OR.B	#UPD_EG,SL_UPD(A0)
OpKy6:	LEA	SL_SIZE(A0),A0
	ADDQ.W	#1,D3
	CMP.W	#18,D3
	BNE.S	OpKy4
OpKyX:	RTS

; -------------------------------------> commit_slot_update: A0 = slot.
; Uses D0-D4, A1-A2.
	CNOP	0,4
OplCommit:
	MOVE.B	SL_UPD(A0),D4
	CLR.B	SL_UPD(A0)
	MOVE.L	SL_PATCH(A0),A1
	BTST	#0,D4			; WS
	BEQ.S	OpCm1
	LEA	OpWaveT(PC),A2
	TST.B	PA_WS(A1)
	BEQ.S	OpCm0
	LEA	2048(A2),A2
OpCm0:	MOVE.L	A2,SL_WAVE(A0)
OpCm1:	BTST	#1,D4			; TLL
	BEQ.S	OpCm3
	MOVEQ	#0,D0
	BTST	#0,SL_TYPE(A0)
	BNE.S	OpCm2
	MOVE.B	PA_TL(A1),D0		; modulator: the patch's TL
	BRA.S	OpCm2a
OpCm2:	MOVE.W	SL_VOL(A0),D0		; carrier (or rhythm slot): volume
OpCm2a:	ADD.W	D0,D0
	MOVE.W	SL_BLKF(A0),D1
	LSR.W	#5,D1
	LSL.W	#2,D1
	MOVEQ	#0,D2
	MOVE.B	PA_KL(A1),D2
	ADD.W	D2,D1
	LEA	OpTllT(PC),A2
	ADD.W	(A2,D1.W*2),D0
	MOVE.W	D0,SL_TLL(A0)
OpCm3:	BTST	#2,D4			; RKS
	BEQ.S	OpCm4
	MOVE.W	SL_BLKF(A0),D0
	LSR.W	#8,D0			; KR: (block << 1) | fnum bit 8
	TST.B	PA_KR(A1)
	BNE.S	OpCm3a
	LSR.W	#2,D0			; else block >> 1
OpCm3a:	MOVE.B	D0,SL_RKS(A0)
OpCm4:	MOVE.B	D4,D0
	AND.B	#UPD_RKS|UPD_EG,D0
	BEQ.S	OpCm5
	BSR.S	OplRate
OpCm5:	BTST	#4,D4			; (ours) the phase step
	BEQ.S	OpCm6
	BRA	OplPgInc
OpCm6:	RTS

; The envelope rate (get_parameter_rate and the rest of the RKS|EG part
; of commit_slot_update) and its derived masks and step rows. A0 = slot,
; A1 = its patch. Uses D0-D3, A2.
OplRate:
	MOVEQ	#0,D0			; D0 = p_rate
	BTST	#0,SL_TYPE(A0)
	BNE.S	OpRt1
	TST.B	SL_KEY(A0)
	BEQ	OplRate0
OpRt1:	MOVE.B	SL_STATE(A0),D1
	BNE.S	OpRt2
	MOVE.B	PA_AR(A1),D0		; ATTACK
	BRA.S	OpRt9
OpRt2:	SUBQ.B	#1,D1
	BNE.S	OpRt3
	MOVE.B	PA_DR(A1),D0		; DECAY
	BRA.S	OpRt9
OpRt3:	SUBQ.B	#1,D1
	BNE.S	OpRt4
	TST.B	PA_EG(A1)		; SUSTAIN: EG ? 0 : RR
	BNE.S	OpRt9
	MOVE.B	PA_RR(A1),D0
	BRA.S	OpRt9
OpRt4:	SUBQ.B	#1,D1
	BNE.S	OpRt5
	MOVEQ	#5,D0			; RELEASE: sus ? 5 : EG ? RR : 7
	TST.B	SL_SUS(A0)
	BNE.S	OpRt9
	MOVEQ	#7,D0
	TST.B	PA_EG(A1)
	BEQ.S	OpRt9
	MOVE.B	PA_RR(A1),D0
	BRA.S	OpRt9
OpRt5:	SUBQ.B	#1,D1
	BNE.S	OpRt9
	MOVEQ	#12,D0			; DAMP: DAMPER_RATE
OpRt9:	TST.B	D0
	BEQ.S	OplRate0
	MOVEQ	#0,D1			; rate_h = min(15, p + (rks >> 2))
	MOVE.B	SL_RKS(A0),D1
	MOVE.W	D1,D2
	LSR.W	#2,D1
	ADD.W	D0,D1
	CMP.W	#15,D1
	BLS.S	OpRt10
	MOVEQ	#15,D1
OpRt10:	AND.W	#3,D2			; rate_l = rks & 3
	MOVE.B	D1,SL_RATEH(A0)
	MOVE.B	D2,SL_RATEL(A0)
	MOVEQ	#0,D3			; eg_shift
	TST.B	SL_STATE(A0)
	BNE.S	OpRt11
	CMP.W	#12,D1			; attack: 0 < h < 12 ? 13 - h : 0
	BCC.S	OpRt12
	MOVEQ	#13,D3
	SUB.W	D1,D3
	BRA.S	OpRt12
OpRt11:	CMP.W	#13,D1			; else: h < 13 ? 13 - h : 0
	BCC.S	OpRt12
	MOVEQ	#13,D3
	SUB.W	D1,D3
OpRt12:	MOVE.B	D3,SL_SHIFT(A0)
	MOVEQ	#1,D0
	LSL.W	D3,D0
	SUBQ.W	#1,D0
	MOVE.W	D0,SL_MASK(A0)
	MOVE.W	D0,SL_DMASK(A0)
	AND.W	#$FFFC,D0
	MOVE.W	D0,SL_AMASK(A0)
	LSL.W	#2,D1			; rows: (h x 4 + l) x 16
	ADD.W	D2,D1
	LSL.W	#4,D1
	LEA	OpAttT(PC),A2
	ADD.W	D1,A2
	MOVE.L	A2,SL_ATAB(A0)
	LEA	OpDecT(PC),A2
	ADD.W	D1,A2
	MOVE.L	A2,SL_DTAB(A0)
	RTS
; Rate 0: nothing moves. The step masks are $FFFF (a step there is a step
; of 0: the rows are all 0), the real mask 0 (DAMP's test). Uses A2.
OplRate0:
	CLR.B	SL_RATEH(A0)
	CLR.B	SL_RATEL(A0)
	CLR.B	SL_SHIFT(A0)
	CLR.W	SL_MASK(A0)
	MOVE.W	#$FFFF,SL_DMASK(A0)
	MOVE.W	#$FFFF,SL_AMASK(A0)
	LEA	OpAttT(PC),A2
	MOVE.L	A2,SL_ATAB(A0)
	LEA	OpDecT(PC),A2
	MOVE.L	A2,SL_DTAB(A0)
	RTS

; The phase step (calc_phase's): ((fnum x 2 + pm) x ML) << blk >> 2,
; 19 bits, held << 13. A0 = slot, A1 = its patch. Uses D0-D1, A2.
OplPgInc:
	MOVEQ	#0,D0
	MOVE.W	SL_FNUM(A0),D0
	AND.W	#$1FF,D0
	ADD.W	D0,D0
	TST.B	PA_PM(A1)
	BEQ.S	OpPg1
	MOVE.W	SL_FNUM(A0),D1
	LSR.W	#6,D1
	AND.W	#7,D1
	LSL.W	#3,D1
	ADD.W	OP_PMIDX(A6),D1
	LEA	OpPmT(PC),A2
	MOVE.B	(A2,D1.W),D1
	EXT.W	D1
	ADD.W	D1,D0
OpPg1:	MOVEQ	#0,D1
	MOVE.B	PA_ML(A1),D1
	LEA	OpMlT(PC),A2
	MOVE.B	(A2,D1.W),D1
	MULU.W	D1,D0
	MOVE.B	SL_BLK(A0),D1
	LSL.L	D1,D0
	LSR.L	#2,D0
	AND.L	#$7FFFF,D0
	MOVEQ	#13,D1
	LSL.L	D1,D0
	MOVE.L	D0,SL_INC(A0)
	RTS

; The vibrato index moved (pm_phase >> 10): every slot's phase step again.
OplPmNew:
	MOVE.L	OP_PMPH(A6),D0
	LSR.L	#8,D0
	LSR.W	#2,D0
	AND.W	#7,D0
	CMP.W	OP_PMIDX(A6),D0
	BEQ.S	OpPmX
	MOVE.W	D0,OP_PMIDX(A6)
	IFD	OPLLSKIP
	IFEQ	OPLLSKIP-1		; (exact: a normal sample takes the step)
	CLR.L	OP_SKIP(A6)
	CLR.L	OP_SKIP+4(A6)
	CLR.B	OP_SKIP+8(A6)
	ENDC
	ENDC
	LEA	OP_SLOT+SL_UPD(A6),A0
	MOVEQ	#18-1,D0
OpPm1:	OR.B	#UPD_PG,(A0)
	LEA	SL_SIZE(A0),A0
	DBF	D0,OpPm1
OpPmX:	RTS

; -------------------------------------> A slot's update (update_slots for
; one slot): pending updates, calc_envelope, calc_phase. A0 = slot,
; D6.W = eg_counter. Uses D0-D4, A1-A2.
;
; The decay-type step (eg_out in D1): when (counter & DMASK) = 0, the row's
; step for (counter >> shift) & 15, clamped to 127.
OPDSTEP	MACRO
	MOVE.W	D6,D2
	AND.W	SL_DMASK(A0),D2
	BNE.S	\@x
	MOVE.W	D6,D2
	MOVE.B	SL_SHIFT(A0),D3
	LSR.W	D3,D2
	AND.W	#15,D2
	MOVE.L	SL_DTAB(A0),A1
	MOVEQ	#0,D3
	MOVE.B	(A1,D2.W),D3
	BEQ.S	\@x
	ADD.W	D3,D1
	CMP.W	#127,D1
	BLS.S	\@s
	MOVEQ	#127,D1
\@s:	MOVE.W	D1,SL_EG(A0)
\@x:
	ENDM

; \1 = 0: the normal slot; 1: with the test register's bits 0 (envelope
; held at 0) and 2 (phase held at 0) - OpllRender picks it.
OPSLOT	MACRO
	TST.B	SL_UPD(A0)
	BEQ.S	\@n
	BSR	OplCommit
\@n:	MOVE.W	SL_EG(A0),D1
	MOVE.B	SL_STATE(A0),D0
	BEQ	\@att
	SUBQ.B	#1,D0
	BEQ	\@dec
	SUBQ.B	#2,D0
	BHI	\@dmp
	IFNE	\1			; SUSTAIN, RELEASE: nothing to do at a
	BTST	#0,OP_TEST(A6)		; fixed level (muted, or rate 0)
	BNE.S	\@sr
	ENDC
	CMP.W	#127,D1
	BCC	\@ph
	TST.B	SL_RATEH(A0)
	BEQ	\@ph
\@sr:	OPDSTEP
	BRA	\@end
\@att:	TST.W	D1			; ATTACK
	BEQ.S	\@a2
	MOVE.W	D6,D2
	AND.W	SL_AMASK(A0),D2
	BNE.S	\@a2
	MOVE.W	D6,D2
	MOVE.B	SL_SHIFT(A0),D3
	LSR.W	D3,D2
	AND.W	#15,D2
	MOVE.L	SL_ATAB(A0),A1
	MOVE.B	(A1,D2.W),D3
	BEQ.S	\@a2
	MOVE.W	D1,D2			; eg - (eg >> s) - 1, at least 0
	LSR.W	D3,D2
	SUB.W	D2,D1
	SUBQ.W	#1,D1
	BPL.S	\@a1
	MOVEQ	#0,D1
\@a1:	MOVE.W	D1,SL_EG(A0)
\@a2:	TST.W	D1
	BNE	\@end
	MOVE.B	#OPS_DEC,SL_STATE(A0)
	OR.B	#UPD_EG,SL_UPD(A0)
	BRA	\@end
\@dec:	OPDSTEP				; DECAY: to SUSTAIN at SL
	MOVE.W	D1,D2
	LSR.W	#3,D2
	MOVE.L	SL_PATCH(A0),A1
	CMP.B	PA_SL(A1),D2
	BNE	\@end
	MOVE.B	#OPS_SUS,SL_STATE(A0)
	OR.B	#UPD_EG,SL_UPD(A0)
	BRA	\@end
\@dmp:	OPDSTEP				; DAMP: to the attack at EG_MAX (123),
	CMP.W	#123,D1			; in step with the envelope's counter
	BCS	\@end
	MOVE.W	D6,D2
	AND.W	SL_MASK(A0),D2
	BNE	\@end
	MOVE.L	SL_PATCH(A0),A1		; start_envelope
	MOVE.B	SL_RKS(A0),D2
	LSR.B	#2,D2
	ADD.B	PA_AR(A1),D2
	CMP.B	#15,D2
	BCS.S	\@d1
	MOVE.B	#OPS_DEC,SL_STATE(A0)	; (AR + rks / 4 >= 15: no attack)
	CLR.W	SL_EG(A0)
	BRA.S	\@d2
\@d1:	MOVE.B	#OPS_ATT,SL_STATE(A0)
\@d2:	OR.B	#UPD_EG,SL_UPD(A0)
	BTST	#0,SL_TYPE(A0)		; a carrier (or rhythm slot) restarts its
	BEQ.S	\@end			; phase, and a carrier its modulator's
	TST.B	SL_KEEP(A0)
	BNE.S	\@d3
	CLR.L	SL_PHASE(A0)
\@d3:	CMP.B	#1,SL_TYPE(A0)
	BNE.S	\@end
	TST.B	SL_KEEP-SL_SIZE(A0)
	BNE.S	\@end
	CLR.L	SL_PHASE-SL_SIZE(A0)
\@end:
	IFNE	\1
	BTST	#0,OP_TEST(A6)
	BEQ.S	\@ph
	CLR.W	SL_EG(A0)
	ENDC
\@ph:					; calc_phase
	IFNE	\1
	BTST	#2,OP_TEST(A6)
	BEQ.S	\@p1
	CLR.L	SL_PHASE(A0)
\@p1:
	ENDC
	MOVE.L	SL_PHASE(A0),D0
	ADD.L	SL_INC(A0),D0
	MOVE.L	D0,SL_PHASE(A0)
	SWAP	D0
	LSR.W	#6,D0
	MOVE.W	D0,SL_PGOUT(A0)
	RTS
	ENDM

	CNOP	0,4
OplSlotN:
	OPSLOT	0
	CNOP	0,4
OplSlotT:
	OPSLOT	1

; -------------------------------------> Outputs. D5.W = lfo_am, A5 = OP_LIN.
; A melody channel or the bass drum: A0 = modulator, A2 = carrier -> D0 =
; calc_slot_car(calc_slot_mod). Uses D0-D2, A1.
	CNOP	0,4
OplPair:
	MOVE.L	SL_PATCH(A0),A1
	MOVE.W	SL_OUT0(A0),D0		; feedback: (output[1] + output[0])
	MOVE.W	SL_OUT1(A0),D1		; >> (9 - FB), none at FB 0
	MOVE.W	D0,SL_OUT1(A0)
	ADD.W	D1,D0
	MOVE.B	PA_FBSH(A1),D1
	ASR.W	D1,D0
	AND.W	PA_FBM(A1),D0
	MOVE.W	SL_EG(A0),D1
	CMP.W	#123,D1
	BHI.S	OpPaMm
	ADD.W	SL_PGOUT(A0),D0
	AND.W	#1023,D0
	ADD.W	SL_TLL(A0),D1		; attenuation: eg + tll + am, at most 127
	MOVE.W	PA_AMW(A1),D2
	AND.W	D5,D2
	ADD.W	D2,D1
	CMP.W	#127,D1
	BLS.S	OpPa1
	MOVEQ	#127,D1
OpPa1:	LSL.W	#4,D1
	MOVE.L	SL_WAVE(A0),A1
	ADD.W	D0,D0
	ADD.W	(A1,D0.W),D1
	MOVE.W	(A5,D1.W*2),D0
	MOVE.W	D0,SL_OUT0(A0)
	BRA.S	OpPaC
OpPaMm:	MOVEQ	#0,D0
	MOVE.W	D0,SL_OUT0(A0)
OpPaC:	AND.W	#$FFFE,D0		; carrier: phase + 2 x (fm >> 1)
	MOVE.W	SL_EG(A2),D1
	CMP.W	#123,D1
	BHI.S	OpPaCm
	ADD.W	SL_PGOUT(A2),D0
	AND.W	#1023,D0
	MOVE.L	SL_PATCH(A2),A1
	ADD.W	SL_TLL(A2),D1
	MOVE.W	PA_AMW(A1),D2
	AND.W	D5,D2
	ADD.W	D2,D1
	CMP.W	#127,D1
	BLS.S	OpPa2
	MOVEQ	#127,D1
OpPa2:	LSL.W	#4,D1
	MOVE.L	SL_WAVE(A2),A1
	ADD.W	D0,D0
	ADD.W	(A1,D0.W),D1
	MOVE.W	(A5,D1.W*2),D0
	RTS
OpPaCm:	MOVEQ	#0,D0
	RTS

	IFD	OPLLSKIP
; After a channel's sample, its carrier above 123: mark the channel skipped
; if it qualifies (see the top). A0 = modulator, A2 = carrier, D0.W = the
; channel. Uses D1.
OplSkChk:
	TST.B	OP_TEST(A6)
	BNE.S	OpSkX
	MOVE.B	SL_STATE(A2),D1		; SUSTAIN or RELEASE
	SUBQ.B	#OPS_SUS,D1
	CMP.B	#1,D1
	BHI.S	OpSkX
	IFEQ	OPLLSKIP-1
	TST.B	SL_UPD(A2)		; exact: the carrier fixed,
	BNE.S	OpSkX
	CMP.W	#127,SL_EG(A2)
	BCC.S	OpSk1
	TST.B	SL_RATEH(A2)
	BNE.S	OpSkX
OpSk1:	TST.B	SL_UPD(A0)		; the modulator fixed and silent,
	BNE.S	OpSkX
	MOVE.W	SL_EG(A0),D1
	CMP.W	#123,D1
	BLS.S	OpSkX
	CMP.W	#127,D1
	BCC.S	OpSk2
	TST.B	SL_RATEH(A0)
	BNE.S	OpSkX
OpSk2:	MOVE.B	SL_STATE(A0),D1
	SUBQ.B	#OPS_SUS,D1
	CMP.B	#1,D1
	BHI.S	OpSkX
	TST.L	SL_OUT0(A0)		; its history 0 (OUT0, OUT1)
	BNE.S	OpSkX
	ENDC
	ST	OP_SKIP(A6,D0.W)
OpSkX:	RTS
	ENDC

; A rhythm slot at a fixed phase, no AM: A0 = slot, D0.W = phase -> D0.
; Uses D1, A1.
OplLin0:
	MOVE.W	SL_EG(A0),D1
	CMP.W	#123,D1
	BHI.S	OpL0m
	ADD.W	SL_TLL(A0),D1
	CMP.W	#127,D1
	BLS.S	OpL01
	MOVEQ	#127,D1
OpL01:	LSL.W	#4,D1
	MOVE.L	SL_WAVE(A0),A1
	ADD.W	D0,D0
	ADD.W	(A1,D0.W),D1
	MOVE.W	(A5,D1.W*2),D0
	RTS
OpL0m:	MOVEQ	#0,D0
	RTS

; The noise LFSR, \1 x 7 steps (\2 = 7) or \1 x 8 (\2 = 8), then \3 x 2.
OPNOISE	MACRO
	MOVE.L	OP_NOISE(A6),D0
	REPT	\1
	MOVEQ	#(1<<\2)-1,D1
	AND.W	D0,D1
	LSR.L	#\2,D0
	MOVE.L	(OpNz\2T,PC,D1.W*4),D1
	EOR.L	D1,D0
	ENDR
	REPT	\3
	MOVEQ	#3,D1
	AND.W	D0,D1
	LSR.L	#2,D0
	MOVE.L	(OpNz2T,PC,D1.W*4),D1
	EOR.L	D1,D0
	ENDR
	MOVE.L	D0,OP_NOISE(A6)
	ENDM

; A skipped channel \1's sample: exact, its phases move (calc_phase, no
; update pending); fast, nothing. Its output stays 0.
OPSKPH	MACRO
	IFEQ	OPLLSKIP-1
	LEA	OP_SLOT+\1*2*SL_SIZE(A6),A0
	MOVE.L	SL_PHASE(A0),D0
	ADD.L	SL_INC(A0),D0
	MOVE.L	D0,SL_PHASE(A0)
	SWAP	D0
	LSR.W	#6,D0
	MOVE.W	D0,SL_PGOUT(A0)
	MOVE.L	SL_SIZE+SL_PHASE(A0),D0
	ADD.L	SL_SIZE+SL_INC(A0),D0
	MOVE.L	D0,SL_SIZE+SL_PHASE(A0)
	SWAP	D0
	LSR.W	#6,D0
	MOVE.W	D0,SL_SIZE+SL_PGOUT(A0)
	ENDC
	ENDM

; A melody channel \1 (0-8): its slots, then its output.
OPMEL	MACRO
	IFD	OPLLSKIP
	TST.B	OP_SKIP+\1(A6)
	BNE	\@sk
	ENDC
	LEA	OP_SLOT+\1*2*SL_SIZE(A6),A0
	JSR	(A3)
	LEA	OP_SLOT+(\1*2+1)*SL_SIZE(A6),A0
	JSR	(A3)
	LEA	OP_SLOT+\1*2*SL_SIZE(A6),A0
	LEA	SL_SIZE(A0),A2
	BSR	OplPair
	NEG.W	D0			; _MO(x) = -x >> 1
	ASR.W	#1,D0
	MOVE.W	D0,OP_CHOUT+\1*2(A6)
	IFD	OPLLSKIP
	CMP.W	#123,SL_EG(A2)
	BLS.S	\@nx
	IFEQ	OPLLSKIP-1		; (exact: the modulator silent too, first)
	CMP.W	#123,SL_EG(A0)
	BLS.S	\@nx
	ENDC
	MOVEQ	#\1,D0
	BSR	OplSkChk
	IFEQ	OPLLSKIP-1
	BRA.S	\@nx
	ENDC
\@sk:	OPSKPH	\1
\@nx:
	ENDC
	ENDM

; -------------------------------------> OpllRender: D7.L samples, A4 =
; output, A6 = the block.
	CNOP	0,4
OpllRender:
	LEA	OP_LIN(A6),A5
	MOVE.W	OP_EGCNT(A6),D6
	MOVE.W	OP_LFOAM(A6),D5
	LEA	OplSlotN(PC),A3		; (the test register's slot bits only
	MOVE.B	OP_TEST(A6),D0		; change at a write: between calls)
	AND.B	#5,D0
	BEQ.S	OpRLp
	LEA	OplSlotT(PC),A3
OpRLp:	TST.B	OP_TEST(A6)		; update_ampm
	BNE	OpLfoT
	ADDQ.L	#1,OP_PMPH(A6)
	MOVE.W	OP_PMPH+2(A6),D0
	AND.W	#$3FF,D0
	BNE.S	OpRL1
	BSR	OplPmNew
OpRL1:	MOVE.W	OP_AMSUB(A6),D0
	ADDQ.W	#1,D0
	CMP.W	#64,D0
	BCS.S	OpRL3
	MOVE.W	OP_AMIDX(A6),D0
	ADDQ.W	#1,D0
	CMP.W	#210,D0
	BCS.S	OpRL2
	MOVEQ	#0,D0
OpRL2:	MOVE.W	D0,OP_AMIDX(A6)
	MOVEQ	#0,D5
	MOVE.B	(OpAmT,PC,D0.W),D5
	MOVEQ	#0,D0
OpRL3:	MOVE.W	D0,OP_AMSUB(A6)
OpLfoE:
	TST.B	OP_RHY(A6)		; update_short_noise (rhythm only: it
	BEQ.S	OpRL4			; is only read there)
	MOVE.W	OP_SLOT+14*SL_SIZE+SL_PGOUT(A6),D0	; HH
	MOVE.W	OP_SLOT+17*SL_SIZE+SL_PGOUT(A6),D1	; CYM
	MOVE.W	D0,D2			; bit 2: h7 ^ h2
	LSR.W	#5,D2
	EOR.W	D0,D2
	AND.W	#4,D2
	MOVE.W	D1,D3			; bit 3: h3 ^ c5
	LSR.W	#2,D3
	MOVE.W	D3,D4
	EOR.W	D0,D3
	EOR.W	D1,D4			; bit 3: c3 ^ c5
	OR.W	D4,D3
	AND.W	#8,D3
	OR.W	D3,D2
	SNE	OP_SHORT(A6)
OpRL4:	ADDQ.W	#1,D6			; eg_counter

	OPMEL	0
	OPMEL	1
	OPMEL	2
	OPMEL	3
	OPMEL	4
	OPMEL	5
	TST.B	OP_RHY(A6)
	BNE	OpRRhy
	OPMEL	6
	OPNOISE	2,7,0
	OPMEL	7
	OPNOISE	0,7,1
	OPMEL	8
	OPNOISE	0,7,1
	BRA	OpRMix

OpRRhy:
	IFD	OPLLSKIP
	TST.B	OP_SKIP+6(A6)
	BNE.S	OpRBsk
	ENDC
	LEA	OP_SLOT+12*SL_SIZE(A6),A0	; BD
	JSR	(A3)
	LEA	OP_SLOT+13*SL_SIZE(A6),A0
	JSR	(A3)
	LEA	OP_SLOT+12*SL_SIZE(A6),A0
	LEA	SL_SIZE(A0),A2
	BSR	OplPair
	MOVE.W	D0,OP_CHOUT+9*2(A6)
	IFD	OPLLSKIP
	CMP.W	#123,SL_EG(A2)
	BLS.S	OpRBnx
	IFEQ	OPLLSKIP-1		; (exact: the modulator silent too, first)
	CMP.W	#123,SL_EG(A0)
	BLS.S	OpRBnx
	ENDC
	MOVEQ	#6,D0
	BSR	OplSkChk
	IFEQ	OPLLSKIP-1
	BRA.S	OpRBnx
	ENDC
OpRBsk:	OPSKPH	6
OpRBnx:
	ENDC
	OPNOISE	2,7,0
	LEA	OP_SLOT+14*SL_SIZE(A6),A0	; HH, SD
	JSR	(A3)
	LEA	OP_SLOT+15*SL_SIZE(A6),A0
	JSR	(A3)
	LEA	OP_SLOT+14*SL_SIZE(A6),A0	; HH: short ? (noise ? 2D0 : 234)
	BTST	#0,OP_NOISE+3(A6)		;  : (noise ? 34 : D0)
	SNE	D1
	TST.B	OP_SHORT(A6)
	BEQ.S	OpRH1
	MOVE.W	#$234,D0
	TST.B	D1
	BEQ.S	OpRH2
	MOVE.W	#$2D0,D0
	BRA.S	OpRH2
OpRH1:	MOVE.W	#$D0,D0
	TST.B	D1
	BEQ.S	OpRH2
	MOVEQ	#$34,D0
OpRH2:	BSR	OplLin0
	MOVE.W	D0,OP_CHOUT+10*2(A6)
	LEA	OP_SLOT+15*SL_SIZE(A6),A0	; SD: pg bit 8 ? (noise ? 300 : 200)
	BTST	#0,SL_PGOUT(A0)			;  : (noise ? 0 : 100)
	BEQ.S	OpRS1				; (bit 8: bit 0 of the high byte)
	MOVE.W	#$200,D0
	BTST	#0,OP_NOISE+3(A6)
	BEQ.S	OpRS2
	MOVE.W	#$300,D0
	BRA.S	OpRS2
OpRS1:	MOVE.W	#$100,D0
	BTST	#0,OP_NOISE+3(A6)
	BEQ.S	OpRS2
	MOVEQ	#0,D0
OpRS2:	BSR	OplLin0
	MOVE.W	D0,OP_CHOUT+11*2(A6)
	OPNOISE	0,7,1
	LEA	OP_SLOT+16*SL_SIZE(A6),A0	; TOM, CYM
	JSR	(A3)
	LEA	OP_SLOT+17*SL_SIZE(A6),A0
	JSR	(A3)
	LEA	OP_SLOT+16*SL_SIZE(A6),A0	; TOM: its own phase
	MOVE.W	SL_PGOUT(A0),D0
	BSR	OplLin0
	MOVE.W	D0,OP_CHOUT+12*2(A6)
	LEA	OP_SLOT+17*SL_SIZE(A6),A0	; CYM: short ? 300 : 100
	MOVE.W	#$100,D0
	TST.B	OP_SHORT(A6)
	BEQ.S	OpRC1
	MOVE.W	#$300,D0
OpRC1:	BSR	OplLin0
	MOVE.W	D0,OP_CHOUT+13*2(A6)
	OPNOISE	0,7,1

OpRMix:	LEA	OP_CHOUT(A6),A0		; mix_output: the 16-bit sum of all 14
	MOVE.W	(A0)+,D0
	REPT	13
	ADD.W	(A0)+,D0
	ENDR
	IFND	OPLLRAW			; the MSX's FM output filter
	SWAP	D0			; x = sum << 14
	CLR.W	D0
	ASR.L	#2,D0
	MOVE.L	OP_LPF(A6),D1		; y1 += d >> 2 + d >> 4
	SUB.L	D1,D0
	ASR.L	#2,D0
	ADD.L	D0,D1
	ASR.L	#2,D0
	ADD.L	D0,D1
	MOVE.L	D1,OP_LPF(A6)
	MOVE.L	OP_LPF+4(A6),D0		; y2 += d >> 1 + d >> 5 + d >> 6
	SUB.L	D0,D1
	ASR.L	#1,D1
	ADD.L	D1,D0
	ASR.L	#4,D1
	ADD.L	D1,D0
	ASR.L	#1,D1
	ADD.L	D1,D0
	MOVE.L	D0,OP_LPF+4(A6)
	ASL.L	#2,D0			; y2 >> 14
	SWAP	D0
	ENDC
	MOVE.W	D0,(A4)+
	IFD	OPLLCHK			; (check build) and the 14 outputs
	LEA	OP_CHOUT(A6),A0
	REPT	7
	MOVE.L	(A0)+,(A4)+
	ENDR
	ENDC
	SUBQ.L	#1,D7
	BNE	OpRLp
	MOVE.W	D6,OP_EGCNT(A6)
	MOVE.W	D5,OP_LFOAM(A6)
	RTS

; update_ampm with the test register: bit 1 holds both LFOs at 0, bit 3
; runs them 1024 / 64 times as fast.
OpLfoT:	MOVE.B	OP_TEST(A6),D0
	BTST	#1,D0
	BEQ.S	OpLT1
	CLR.L	OP_PMPH(A6)
	CLR.W	OP_AMSUB(A6)
	CLR.W	OP_AMIDX(A6)
	BRA.S	OpLT4
OpLT1:	BTST	#3,D0
	BEQ.S	OpLT2
	ADD.L	#1024,OP_PMPH(A6)
	MOVE.W	OP_AMIDX(A6),D0
	BRA.S	OpLT3
OpLT2:	ADDQ.L	#1,OP_PMPH(A6)
	MOVE.W	OP_AMSUB(A6),D0
	ADDQ.W	#1,D0
	MOVE.W	D0,OP_AMSUB(A6)
	CMP.W	#64,D0
	BCS.S	OpLT4
	CLR.W	OP_AMSUB(A6)
	MOVE.W	OP_AMIDX(A6),D0
OpLT3:	ADDQ.W	#1,D0
	CMP.W	#210,D0
	BCS.S	OpLT3a
	MOVEQ	#0,D0
OpLT3a:	MOVE.W	D0,OP_AMIDX(A6)
OpLT4:	MOVE.W	OP_AMIDX(A6),D0
	MOVEQ	#0,D5
	MOVE.B	(OpAmT,PC,D0.W),D5
	BSR	OplPmNew
	BRA	OpLfoE

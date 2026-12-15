; C entry points for the OPLL engine (Sound/opll.s) in the Linux m68k test
; driver (tools/opll/opll_qemu.c, run with qemu-m68k). A PC test tool only.
; Assembled from the repository's root:
;   vasmm68k_mot -devpac -nocase -m68020 -Felf -DOPLLCHK -o qemu_glue.o tools/opll/qemu_glue.s

	SECTION	text,CODE
	XDEF	opll_init,opll_write,opll_render,opll_size

; void opll_init(void *state)
opll_init:
	MOVEM.L	D2-D7/A2-A6,-(SP)
	MOVE.L	48(SP),A6
	BSR	OpllInit
	MOVEM.L	(SP)+,D2-D7/A2-A6
	RTS

; void opll_write(void *state, int reg, int value)
opll_write:
	MOVEM.L	D2-D7/A2-A6,-(SP)
	MOVE.L	48(SP),A6
	MOVE.L	52(SP),D0
	MOVE.L	56(SP),D1
	BSR	OpllWrite
	MOVEM.L	(SP)+,D2-D7/A2-A6
	RTS

; void opll_render(void *state, int samples, short *out)
opll_render:
	MOVEM.L	D2-D7/A2-A6,-(SP)
	MOVE.L	48(SP),A6
	MOVE.L	52(SP),D7
	MOVE.L	56(SP),A4
	BSR	OpllRender
	MOVEM.L	(SP)+,D2-D7/A2-A6
	RTS

opll_size:
	DC.L	OP_SIZE

	INCLUDE	"Sound/opll.s"

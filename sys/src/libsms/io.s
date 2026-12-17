/* the i/o ports */

TEXT	inb(SB), $0
	MOVB	port+0(FP), C
	INB	(C), L
	MOVB	$0, H
	RET

TEXT	outb(SB), $0
	MOVB	port+0(FP), C
	MOVB	v+2(FP), A
	OUTB	A, (C)
	RET

/*
 * a control word to the vdp, low byte first; the
 * interrupt handler reads the status, which resets
 * the vdp in between.  the arguments of these are
 * read off the stack, without a frame.
 */
TEXT	vdpctl(SB), $0
	MOVW	$2, HL
	ADDW	SP, HL
	MOVB	(HL), A
	INCW	HL
	DI
	OUTB	A, $0xbf
	MOVB	(HL), A
	OUTB	A, $0xbf
	EI
	RET

/* the value v in vdp register r */
TEXT	vdpregw(SB), $0
	MOVW	$2, HL
	ADDW	SP, HL
	MOVB	(HL), E
	INCW	HL
	INCW	HL
	MOVB	(HL), A
	DI
	OUTB	A, $0xbf
	MOVB	E, A
	ORB	$0x80, A
	OUTB	A, $0xbf
	EI
	RET

TEXT	SMS_setBGScrollX(SB), $0
	MOVB	$0x88, E
	JMP	scroll<>(SB)

TEXT	SMS_setBGScrollY(SB), $0
	MOVB	$0x89, E
	JMP	scroll<>(SB)

/* the scroll register E */
TEXT	scroll<>(SB), $0
	MOVW	$2, HL
	ADDW	SP, HL
	MOVB	(HL), A
	DI
	OUTB	A, $0xbf
	MOVB	E, A
	OUTB	A, $0xbf
	EI
	RET

/*
 * n bytes to the vdp data port, 28 cycles a byte,
 * slow enough for an active display
 */
TEXT	vdpwrite(SB), $0
	MOVW	$2, HL
	ADDW	SP, HL
	MOVB	(HL), E
	INCW	HL
	MOVB	(HL), D
	INCW	HL
	MOVB	(HL), B
	INCW	HL
	MOVB	(HL), A
	XCHGW	DE, HL
	MOVB	A, D
	ORB	B, A
	JEQ	done
	MOVB	B, A
	ORB	A, A
	JEQ	out
	INCB	D
out:
	MOVB	$0xbe, C
outb256:
	OUTI
	JNE	outb256
	DECB	D
	JNE	outb256
done:
	RET

/*
 * n bytes of the word v to the vdp data port, low byte first;
 * 33 cycles a byte
 */
TEXT	vdpfill(SB), $0
	MOVW	v+0(FP), DE
	MOVW	n+2(FP), HL
	MOVB	$0xbe, C
	MOVB	H, A
	ORB	L, A
	JEQ	filled
fill:
	OUTB	E, (C)
	DECW	HL
	MOVB	H, A
	ORB	L, A
	JEQ	filled
	OUTB	D, (C)
	DECW	HL
	MOVB	H, A
	ORB	L, A
	JNE	fill
filled:
	RET

/* n bytes from the vdp data port */
TEXT	vdpread(SB), $0
	MOVW	p+0(FP), HL
	MOVW	n+2(FP), DE
	MOVB	$0xbe, C
in:
	MOVB	D, A
	ORB	E, A
	JEQ	read
	INI
	DECW	DE
	JMP	in
read:
	RET

/*
 * h entries, at most 255, down a column of the tile map
 * at dst, from src; 30 cycles between the bytes of an entry
 */
TEXT	SMS_loadTileMapColumnatAddr(SB), $0
	MOVW	$2, HL
	ADDW	SP, HL
	MOVB	(HL), E
	INCW	HL
	MOVB	(HL), D
	INCW	HL
	MOVB	(HL), C
	INCW	HL
	MOVB	(HL), B
	INCW	HL
	MOVB	(HL), A
	ORB	A, A
	JEQ	coldone
	XCHGW	DE, HL
	MOVB	B, D
	MOVB	C, E
	MOVB	A, B
	SET	$6, H
col:
	MOVB	L, A
	DI
	OUTB	A, $0xbf
	MOVB	H, A
	OUTB	A, $0xbf
	EI
	MOVB	(DE), A
	OUTB	A, $0xbe
	INCW	DE
	MOVB	(DE), A
	INCW	DE
	OUTB	A, $0xbe
	MOVB	L, A
	ADDB	$64, A
	MOVB	A, L
	JCC	colnext
	INCB	H
colnext:
	DJNZ	col
coldone:
	RET

/* n bytes, at most 256, to the vdp data port at full speed */
TEXT	vdpouti(SB), $0
	MOVW	p+0(FP), HL
	MOVW	n+2(FP), DE
	MOVB	D, A
	ORB	E, A
	JEQ	outied
	MOVB	E, B
	MOVB	$0xbe, C
	OTIR
outied:
	RET

/*
 * printf to the debug console of emulators (emulicious):
 * ld d,d and the request after the return, format in HL,
 * arguments on the stack.
 */
TEXT	SMS_debugPrintf(SB), $0
	MOVW	$2, HL
	ADDW	SP, HL
	MOVB	(HL), E
	INCW	HL
	MOVB	(HL), D
	INCW	HL
	XCHGW	DE, HL
	BYTE	$0x52
	RET
	BYTE	$0x00
	WORD	$0x6464
	WORD	$0x0200

/*
 * the horizontal scroll, for line interrupt handlers:
 * no frame and no DI, the argument read off the stack
 */
TEXT	vdpscroll(SB), $0
	MOVW	$2, HL
	ADDW	SP, HL
	MOVB	(HL), A
	OUTB	A, $0xbf
	MOVB	$0x88, A
	OUTB	A, $0xbf
	RET

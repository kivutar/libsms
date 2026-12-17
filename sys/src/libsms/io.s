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
 * the vdp in between.
 */
TEXT	vdpctl(SB), $0
	MOVW	w+0(FP), HL
	DI
	MOVB	L, A
	OUTB	A, $0xbf
	MOVB	H, A
	OUTB	A, $0xbf
	EI
	RET

/* n bytes to the vdp data port, slow enough for an active display */
TEXT	vdpwrite(SB), $0
	MOVW	p+0(FP), HL
	MOVW	n+2(FP), DE
	MOVB	$0xbe, C
out:
	MOVB	D, A
	ORB	E, A
	JEQ	done
	OUTI
	DECW	DE
	JMP	out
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

/*
 * reset and interrupts of a sega master system program.
 * zl -H1 jumps here from 0x00, 0x38 and 0x66.
 */

#define	RAM	0xc000

TEXT	_main(SB), $0
	DI
	IM	$1
	MOVW	$0xdff0, SP

	/* the sega mapper: banks 0, 1 and 2 in slots 0, 1 and 2 */
	MOVB	$0, A
	MOVB	A, 0xfffc
	MOVB	A, 0xfffd
	MOVB	$1, A
	MOVB	A, 0xfffe
	MOVB	$2, A
	MOVB	A, 0xffff

	/* the bios leaves its value of port 0x3e at the start of ram */
	MOVB	RAM, A
	PUSHW	AF

	/* the initialized data, from its image after the text */
	MOVW	$etext(SB), HL
	MOVW	$RAM, DE
	MOVW	$edata-RAM(SB), BC
	MOVB	B, A
	ORB	C, A
	JEQ	bss
	LDIR

bss:
	MOVW	$end(SB), BC
	MOVW	$edata(SB), HL
	SUBW	HL, BC
	MOVB	B, A
	ORB	C, A
	JEQ	run
	MOVB	$0, (HL)
	DECW	BC
	MOVB	B, A
	ORB	C, A
	JEQ	run
	MOVW	HL, DE
	INCW	DE
	LDIR

run:
	POPW	AF
	MOVB	A, SMS_Port3EBIOSvalue(SB)
	CALL	SMS_init(SB)
	EI
	CALL	main(SB)
idle:
	HALT
	JMP	idle

/*
 * the vdp interrupt: the status says frame or line,
 * and reading it acknowledges it
 */
TEXT	_intr(SB), $0
	PUSHW	AF
	PUSHW	HL
	INB	$0xbf, A
	MOVB	A, SMS_VDPFlags(SB)
	RLCB	$1, A
	JCC	line
	PUSHW	BC
	PUSHW	DE
	PUSHW	IY
	CALL	smsframe(SB)
	JMP	done
line:
	MOVW	smslineintr(SB), HL
	MOVB	H, A
	ORB	L, A
	JEQ	out
	PUSHW	BC
	PUSHW	DE
	PUSHW	IY
	CALL	(HL)
done:
	POPW	IY
	POPW	DE
	POPW	BC
out:
	POPW	HL
	POPW	AF
	EI
	RETI

/*
 * the frame interrupt: the vertical blank,
 * the keys, then the handler of the program
 */
TEXT	smsframe(SB), $0
	MOVW	$1, HL
	MOVW	HL, smsvblank(SB)
	MOVW	smskeys(SB), HL
	MOVW	HL, smsokeys(SB)
	INB	$0xdc, A
	COMB	A
	MOVB	A, L
	MOVB	smsgg(SB), A
	ORB	A, A
	JNE	ggkeys
	INB	$0xdd, A
	JMP	hikeys
ggkeys:
	INB	$0x00, A
	ORB	$0x7f, A
	MOVB	A, H
	INB	$0xdd, A
	ORB	$0xf0, A
	ANDB	H, A
hikeys:
	COMB	A
	MOVB	A, H
	MOVW	HL, smskeys(SB)
	MOVB	smsmdpad(SB), A
	ORB	A, A
	JEQ	nomd
	CALL	smsmdframe(SB)
nomd:
	MOVW	smsframeintr(SB), HL
	MOVB	H, A
	ORB	L, A
	JEQ	nohandler
	JMP	(HL)
nohandler:
	RET

/* the pause button */
TEXT	_nmi(SB), $0
	PUSHW	AF
	MOVB	$1, A
	MOVB	A, smspause(SB)
	POPW	AF
	RETN

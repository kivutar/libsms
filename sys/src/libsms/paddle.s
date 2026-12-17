/*
 * the value of a paddle: it sends the low then the high nibble,
 * telling them by its key 2 line; 128 when nothing answers.
 */
TEXT	SMS_readPaddle(SB), $0
	MOVB	port+0(FP), A
	ORB	A, A
	JNE	portb

	MOVB	$255, D
async:
	DECB	D
	JEQ	none
	INB	$0xdc, A
	BIT	$5, A
	JEQ	async
	MOVB	$255, D
alow:
	DECB	D
	JEQ	none
	INB	$0xdc, A
	BIT	$5, A
	JNE	alow
	ANDB	$0x0f, A
	MOVB	A, L
	MOVB	$255, D
ahigh:
	DECB	D
	JEQ	none
	INB	$0xdc, A
	BIT	$5, A
	JEQ	ahigh
	ANDB	$0x0f, A
	ADDB	A, A
	ADDB	A, A
	ADDB	A, A
	ADDB	A, A
	ORB	L, A
	MOVB	A, L
	MOVB	$0, H
	RET

/* port b: its data lines are split between both ports */
portb:
	MOVB	$0xdc, C
	MOVB	$255, D
bsync:
	DECB	D
	JEQ	none
	INB	$0xdd, A
	BIT	$3, A
	JEQ	bsync
	MOVB	$255, D
blow:
	DECB	D
	JEQ	none
	INB	$0xdd, A
	MOVB	A, E
	INB	(C), B
	INB	$0xdd, A
	ORB	E, A
	BIT	$3, A
	JNE	blow
	MOVB	B, A
	ANDB	$0xc0, A
	RLCB	$1, A
	RLCB	$1, A
	MOVB	A, L
	MOVB	E, A
	ANDB	$0x03, A
	RLCB	$1, A
	RLCB	$1, A
	ORB	L, A
	MOVB	A, L
	MOVB	$255, D
bhigh:
	DECB	D
	JEQ	none
	INB	$0xdd, A
	MOVB	A, E
	INB	(C), B
	INB	$0xdd, A
	ANDB	E, A
	BIT	$3, A
	JEQ	bhigh
	MOVB	B, A
	ANDB	$0xc0, A
	RRCB	$1, A
	RRCB	$1, A
	MOVB	A, H
	MOVB	E, A
	ANDB	$0x03, A
	RRCB	$1, A
	RRCB	$1, A
	ORB	H, A
	ORB	L, A
	MOVB	A, L
	MOVB	$0, H
	RET

none:
	MOVW	$128, HL
	RET

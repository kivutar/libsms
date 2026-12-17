/*
 * the sprite table: smsspy holds the y of each sprite,
 * smsspxn its x and tile; sprite.c has the rest.
 */

#define	Vdpdata	0xbe
#define	Vdpctl	0xbf
#define	Nsprite	64
#define	Yend	0xd0
#define	Satw	0x7f00	/* the table, with the write bit */

/* xn: x in the high byte, the tile in the low one */
TEXT	SMS_addTwoAdjoiningSprites_f(SB), $0
	MOVB	$2, B
	JMP	adjoin<>(SB)

TEXT	SMS_addThreeAdjoiningSprites_f(SB), $0
	MOVB	$3, B
	JMP	adjoin<>(SB)

TEXT	SMS_addFourAdjoiningSprites_f(SB), $0
	MOVB	$4, B
	JMP	adjoin<>(SB)

/*
 * B sprites side by side at y, xn on the stack;
 * those past the right edge are left out
 */
TEXT	adjoin<>(SB), $0
	MOVB	smsnsprite(SB), A
	MOVB	A, C
	ADDB	B, A
	CMPB	$(Nsprite+1), A
	JCC	adjoined
	MOVW	$2, HL
	ADDW	SP, HL
	MOVB	(HL), A
	CMPB	$(Yend+1), A
	JEQ	adjoined
	DECB	A
	PUSHW	AF
	INCW	HL
	INCW	HL
	MOVB	(HL), E
	INCW	HL
	MOVB	(HL), D

	/* x and tile of each, while x stays on the screen */
	MOVB	C, A
	ADDB	A, A
	MOVB	A, L
	MOVB	$0, H
	PUSHW	DE
	MOVW	$smsspxn(SB), DE
	ADDW	DE, HL
	POPW	DE
	PUSHW	BC
adjxn:
	MOVB	D, (HL)
	INCW	HL
	MOVB	E, (HL)
	INCW	HL
	INCB	C
	MOVB	smsspwidth(SB), A
	ADDB	D, A
	JCS	adjxndone
	MOVB	A, D
	MOVB	smssptiles(SB), A
	ADDB	E, A
	MOVB	A, E
	DJNZ	adjxn
adjxndone:

	/* the same y for each */
	MOVB	C, A
	POPW	BC
	SUBB	C, A
	MOVB	A, B
	MOVB	C, L
	MOVB	$0, H
	MOVW	$smsspy(SB), DE
	ADDW	DE, HL
	ADDB	C, A
	MOVB	A, smsnsprite(SB)
	POPW	AF
adjy:
	MOVB	A, (HL)
	INCW	HL
	DJNZ	adjy
adjoined:
	RET

/* 28 cycles a byte, slow enough for an active display */
TEXT	SMS_copySpritestoSAT(SB), $0
	DI
	MOVB	$(Satw&0xff), A
	OUTB	A, $Vdpctl
	MOVB	$(Satw>>8), A
	OUTB	A, $Vdpctl
	EI
	MOVB	smsnsprite(SB), A
	ORB	A, A
	JEQ	nosprite
	MOVB	A, B
	MOVB	$Vdpdata, C
	MOVW	$smsspy(SB), HL
saty:
	OUTI
	JNE	saty
	CMPB	$Nsprite, A
	JEQ	satfull
	MOVB	$Yend, A
	OUTB	A, (C)
satfull:
	DI
	MOVB	$((Satw+128)&0xff), A
	OUTB	A, $Vdpctl
	MOVB	$(Satw>>8), A
	OUTB	A, $Vdpctl
	EI
	MOVB	smsnsprite(SB), A
	ADDB	A, A
	MOVB	A, B
	MOVW	$smsspxn(SB), HL
satx:
	OUTI
	JNE	satx
	RET
nosprite:
	MOVB	$Yend, A
	OUTB	A, $Vdpdata
	RET

TEXT	UNSAFE_SMS_copySpritestoSAT(SB), $0
	JMP	SMS_copySpritestoSAT(SB)

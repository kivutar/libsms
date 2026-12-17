/*
 * runtime of zc: HL = HL op DE.
 * zl saves BC, DE and HL around the call.
 */

/* HL = HL*DE */
TEXT	_mulw(SB), $0
	MOVW	HL, BC
	MOVW	$0, HL
mloop:
	MOVB	B, A
	ORB	C, A
	JEQ	mdone
	SHRB	$1, B
	RRB	$1, C
	JCC	mskip
	ADDW	DE, HL
mskip:
	XCHGW	DE, HL
	ADDW	HL, HL
	XCHGW	DE, HL
	JMP	mloop
mdone:
	RET

/* BC = HL/DE, HL = HL%DE, unsigned */
TEXT	_udiv(SB), $0
	MOVW	HL, BC
	MOVW	$0, HL
	MOVB	$16, A
dloop:
	SHLB	$1, C
	RLB	$1, B
	ADCW	HL, HL
	JCS	dbig
	SUBW	DE, HL
	JCC	dset
	ADDW	DE, HL
	JMP	dnext
dbig:
	SUBW	DE, HL
dset:
	INCB	C
dnext:
	DECB	A
	JNE	dloop
	RET

TEXT	_divuw(SB), $0
	CALL	_udiv(SB)
	MOVW	BC, HL
	RET

TEXT	_moduw(SB), $0
	CALL	_udiv(SB)
	RET

/* HL = |HL|, DE = |DE| */
TEXT	_abs2(SB), $0
	MOVB	H, A
	ORB	A, A
	JPL	a1
	NEGW	HL
a1:
	MOVB	D, A
	ORB	A, A
	JPL	a2
	NEGW	DE
a2:
	RET

/* the quotient has the sign of HL^DE */
TEXT	_divw(SB), $0
	MOVB	H, A
	XORB	D, A
	PUSHW	AF
	CALL	_abs2(SB)
	CALL	_udiv(SB)
	MOVW	BC, HL
	POPW	AF
	ORB	A, A
	JPL	q1
	NEGW	HL
q1:
	RET

/* the remainder has the sign of HL */
TEXT	_modw(SB), $0
	MOVB	H, A
	PUSHW	AF
	CALL	_abs2(SB)
	CALL	_udiv(SB)
	POPW	AF
	ORB	A, A
	JPL	r1
	NEGW	HL
r1:
	RET

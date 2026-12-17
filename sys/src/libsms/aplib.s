/*
 * aPLib decoders, from SMSlib (devkitSMS, public domain).
 */

GLOBL	bits<>(SB), $2
GLOBL	lwm<>(SB), $1
GLOBL	r0<>(SB), $2

/*
 * to ram: Z80/SMS aPLib decompression library version 1.2 by Maxim,
 * based on code by Dan Weiss (Dwedit), C wrapper by sverx.
 * SMS_decompressaPLib(src, dst)
 */
TEXT	SMS_decompressaPLib(SB), $0
	POPW	BC	/* the arguments: src in HL, dst in DE */
	POPW	HL
	POPW	DE
	PUSHW	DE
	PUSHW	HL
	PUSHW	BC
	LDI
	XORB	A, A
	MOVB	A, lwm<>(SB)
	INCB	A
	MOVB	A, bits<>(SB)
aploop:
	CALL	ap_getbit
	JEQ	apbranch1
	CALL	ap_getbit
	JEQ	apbranch2
	CALL	ap_getbit
	JEQ	apbranch3
	/* LWM = 0 */
	XORB	A, A
	MOVB	A, lwm<>(SB)
	/* get an offset */
	MOVW	$0, BC
	CALL	ap_getbitbc
	CALL	ap_getbitbc
	CALL	ap_getbitbc
	CALL	ap_getbitbc
	MOVB	B, A
	ORB	C, A
	JNE	apbranch4
	/* xor a  ;write a 0 ; Maxim: a is zero already (just failed nz test), optimise this line away */
	MOVB	A, (DE)
	INCW	DE
	JMP	aploop
apbranch4:
	XCHGW	DE, HL	/* write a previous bit (1-15 away from dest) */
	PUSHW	HL
	SBCW	BC, HL
	MOVB	(HL), A
	POPW	HL
	MOVB	A, (HL)
	INCW	HL
	XCHGW	DE, HL
	JMP	aploop
apbranch3:
	/* use 7 bit offset, length = 2 or 3 */
	/* if a zero is encountered here, it is EOF */
	MOVB	(HL), C
	INCW	HL
	RRB	$1, C
	JNE	apr1
	RET
apr1:
	MOVB	$2, B
	JCC	plus4
	INCB	B
plus4:
	/* LWM = 1 */
	MOVB	$1, A
	MOVB	A, lwm<>(SB)
	PUSHW	HL
	MOVB	B, A
	MOVB	$0, B
	/* R0 = c */
	MOVW	BC, r0<>(SB)
	MOVB	D, H
	MOVB	E, L
	ORB	A, A
	SBCW	BC, HL
	MOVB	A, C
	LDIR
	POPW	HL
	JMP	aploop
apbranch2:
	/* use a gamma code * 256 for offset, another gamma code for length */
	CALL	ap_getgamma
	DECW	BC
	DECW	BC
	MOVB	lwm<>(SB), A
	ORB	A, A
	JNE	ap_not_LWM
	/* bc = 2? ; Maxim: I think he means 0 */
	MOVB	B, A
	ORB	C, A
	JNE	ap_not_zero_gamma
	/* if gamma code is 2, use old R0 offset, and a new gamma code for length */
	CALL	ap_getgamma
	PUSHW	HL
	MOVB	D, H
	MOVB	E, L
	PUSHW	BC
	MOVW	r0<>(SB), BC
	SBCW	BC, HL
	POPW	BC
	LDIR
	POPW	HL
	JMP	ap_finishup
ap_not_zero_gamma:
	DECW	BC
ap_not_LWM:
	/* do I even need this code? ; Maxim: seems so, it is broken without it */
	/* bc=bc*256+(hl), lazy 16bit way */
	MOVB	C, B
	MOVB	(HL), C
	INCW	HL
	MOVW	BC, r0<>(SB)
	PUSHW	BC
	CALL	ap_getgamma
	XCHGW	(SP), HL
	/* bc = len, hl=offs */
	PUSHW	DE
	XCHGW	DE, HL
	/* some comparison junk for some reason */
	/* Maxim: optimised to use add instead of sbc */
	MOVW	$-32000, HL
	ADDW	DE, HL
	JCC	plus1
	INCW	BC
plus1:
	MOVW	$-1280, HL
	ADDW	DE, HL
	JCC	plus2
	INCW	BC
plus2:
	MOVW	$-128, HL
	ADDW	DE, HL
	JCS	plus3
	INCW	BC
	INCW	BC
plus3:
	/* bc = len, de = offs, hl=junk */
	POPW	HL
	PUSHW	HL
	ORB	A, A
	SBCW	DE, HL
	POPW	DE
	/* hl=dest-offs, bc=len, de = dest */
	LDIR
	POPW	HL
ap_finishup:
	MOVB	$1, A
	MOVB	A, lwm<>(SB)
	JMP	aploop
apbranch1:
	LDI
	XORB	A, A
	MOVB	A, lwm<>(SB)
	JMP	aploop
ap_getbit:
	PUSHW	BC
	MOVW	bits<>(SB), BC
	RRCB	$1, C
	JCC	plus9
	MOVB	(HL), B
	INCW	HL
plus9:
	MOVB	C, A
	ANDB	B, A
	MOVW	BC, bits<>(SB)
	POPW	BC
	RET
ap_getbitbc:
	/* doubles BC and adds the read bit */
	SHLB	$1, C
	RLB	$1, B
	CALL	ap_getbit
	JNE	apr2
	RET
apr2:
	INCW	BC
	RET
ap_getgamma:
	MOVW	$1, BC
minus3:
	CALL	ap_getbitbc
	CALL	ap_getbit
	JNE	minus3
	RET

/*
 * to vram: aPPack decompressor, original source by dwedit,
 * very slightly adapted by utopian, optimized by Metalbrain,
 * WLA-DX port by Maxim, C wrapper by sverx.
 * it uses the undocumented IXH register through a 0xdd prefix.
 * UNSAFE_SMS_loadaPLibcompressedTilesatAddr(src, dst)
 */
TEXT	UNSAFE_SMS_loadaPLibcompressedTilesatAddr(SB), $0
	POPW	BC	/* the arguments: src in HL, dst in DE */
	POPW	HL
	POPW	DE
	PUSHW	DE
	PUSHW	HL
	PUSHW	BC
	PUSHW	IX	/* preserve ix */
	/* Set the write address */
	MOVB	$0xbf, C
	DI
	OUTB	E, (C)
	OUTB	D, (C)
	EI
	/* Set up bitstream with only the MSB set. This will trigger a bitstream read. */
	/* The code shifts a left and then checks for zero every time a bit is consumed. */
	/* If the remaining bits in a are zero, then the carry will always be 1. */
	/* This then leads to code which reads another 8 bits in, and immediately rotates through c. */
	/* This is guaranteed to insert a set bit at the LSB. Thus, it is possible to know when all the */
	/* bits are consumed (a = 0 after shift) even if the bitstream itself is all zeroes. */
	MOVB	$0x80, A
	/* First byte must be a literal, so fall through into this handler */
emitRawByte:
	PUSHW	AF
	MOVB	(HL), A
	OUTB	A, $0xbe
	POPW	AF
	INCW	HL
	INCW	DE
	/* Fall through */
mainLoop_noPair:
	BYTE	$0xDD
	MOVB	$1, H	/* ld ixh, #1     ; Set "no pair" flag */
mainLoop:
	/* Main loop */
	/* a = bitstream, we shift it left into carry */
	/* hl = next byte in the stream */
	/* de = destination */
	/* ixh = "pair" flag, 0 if can use last offset */
	/* iy = last used offset */
	/* Get next bit. See above about how this works... */
	ADDB	A, A
	JEQ	getBitstream_bit1
	/* If we got a zero, emit a raw byte */
	JCC	emitRawByte
getBitstream_bit1_set:
	/* Else, look at the next bit. If we have run out of bits, again go to a bespoke handler */
	ADDB	A, A
	JEQ	getBitstream_bit2
	JCC	emitBlock
getBitstream_bit2_set:
	/* Next bit */
	ADDB	A, A
	JEQ	getBitstream_bit3
	JCC	emitSmallBlock
getBitstream_bit3_set:
emitSingleByte:
	/* We read in a 4-bit offset. */
	/* We do this by putting a bit in c and rotating bits out of a into it, */
	/* until the first bit comes out. We also zero b here so bc comes out as the final result. */
	MOVW	$0x10, BC	/* (1<<4) */
b1:
	ADDB	A, A
	JEQ	getBitstream_fourBitNumber
getBitstream_fourBitNumber_done:
	RLB	$1, C
	JCC	b1
	JNE	emitSingleByte_offset
emitSingleByte_zero:
	/* If the final result in c is zero, it is a literal zero. We zeroed b above. */
	XCHGW	DE, HL
	MOVB	$0xbe, C
	OUTB	B, (C)
	XCHGW	DE, HL
	INCW	DE
	JMP	mainLoop_noPair
getBitstream_bit1:
	/* Read eight more bits of the bitstream */
	MOVB	(HL), A
	INCW	HL
	/* Check high bit - existing carry goes into LSB */
	RLA
	/* 1 = continue */
	JCS	getBitstream_bit1_set
	/* 0 = raw byte */
	JMP	emitRawByte
	/* we jr here and then jp back, because it is the fastest: */
	/* - the jr condition is met 1/8 of the time; it costs 7 cycles when not met and 12 otherwise, so average 7.625 */
	/* - jp condition costs 10 cycles, so the averge cost is higher */
	/* - a plain jp costs 10 cycles, 12 for jr */
	/* - a conditional call costs 17/10 cycles, and ret is 10, so it is worse (and we always return to the same place) */
getBitstream_fourBitNumber:
	MOVB	(HL), A
	INCW	HL
	RLA
	JMP	getBitstream_fourBitNumber_done
emitSingleByte_offset:
	/* Preserve the bitstream */
	EXAF
	/* Get the dest into hl for maths */
	XCHGW	DE, HL
	PUSHW	HL
	SBCW	BC, HL
	RES	$6, H
	MOVB	$0xbf, C
	DI
	OUTB	L, (C)
	OUTB	H, (C)
	EI
	INB	$0xbe, A
	POPW	HL
	DI
	OUTB	L, (C)
	OUTB	H, (C)
	EI
	OUTB	A, $0xbe
	XCHGW	DE, HL
	EXAF
	INCW	DE
	JMP	mainLoop_noPair
getBitstream_bit3:
	MOVB	(HL), A
	INCW	HL
	RLA
	JCS	getBitstream_bit3_set
emitSmallBlock:
	MOVB	(HL), C	/* use 7 bit offset, length = 2 or 3 */
	INCW	HL
	EXAF
	RRB	$1, C
	JEQ	leave	/* if a zero is found here, it is EOF */
	MOVB	$2, A
	MOVB	$0, B
	ADCB	B, A
	PUSHW	HL
	PUSHW	BC	/* ld iyh, b */
	POPW	IY	/* ld iyl, c */
	MOVB	D, H
	MOVB	E, L
	SBCW	BC, HL
	MOVB	A, C
	EXAF
	CALL	ldir_vram_to_vram
	POPW	HL
	BYTE	$0xDD
	MOVB	B, H	/* ld ixh, b ; will be zero */
	JMP	mainLoop
getBitstream_bit2:
	/* ap2: */
	/* Get bitstream next byte */
	MOVB	(HL), A
	INCW	HL
	RLA
	JCS	getBitstream_bit2_set
	/* fall through for zero */
emitBlock:
	/* Get the first part of the offset (usually the MSB) */
	CALL	getVariableLengthNumber
	DECB	C
	EXAF
	MOVB	C, A
	BYTE	$0xDD
	SUBB	H, A	/* sub a,ixh ; will be 1 if we should use the last offset, 0 otherwise (?) */
	JEQ	ap_r0_gamma	/* If we hit zero here the the encoded MSB was 2 and ixh was 1. */
	DECB	A	/* Else we subtract another 1 so we are at n-3 (if the "r0" flag was set) or n-2 (otherwise) */
	/* Shift into b and get a byte in c */
	MOVB	A, B
	MOVB	(HL), C
	INCW	HL
	/* Save offset */
	PUSHW	BC	/* ld iyh, b */
	POPW	IY	/* ld iyl, c */
	PUSHW	BC
	/* Get the length */
	CALL	getVariableLengthNumber_fromShadowA
	/* previous call restores us to normal af */
	/* Swap the offset (on the stack) with the source pointer, to preserve the latter and do maths with the former */
	/* This is cunning: it is almost equivalent to pop bc; push hl; ld h,b; ld l,c */
	XCHGW	(SP), HL	/* bc = len, hl=offs */
	/* We need to amend the length */
	/* Range       Amendment */
	/* 0..127        +2 */
	/* 128..1279      0 */
	/* 1280..31999   +1 */
	/* 32000+        +2    <-- we do not bother with this */
	PUSHW	DE
	XCHGW	DE, HL	/* de = length, hl = dest */
	EXAF
	/* First check for <128 */
	MOVW	$127, HL
	SBCW	DE, HL
	JCS	f1
	INCW	BC
	INCW	BC
	JMP	f2
f1:
	/* Then for >=1280 */
	MOVB	$4, A
	CMPB	D, A
	JCC	f2
	INCW	BC
f2:
	POPW	HL	/* bc = len, de = offs, hl=junk */
	PUSHW	HL
	ORB	A, A
	SBCW	DE, HL
	EXAF
	POPW	DE	/* hl=dest-offs, bc=len, de = dest */
	CALL	ldir_vram_to_vram
	POPW	HL
	BYTE	$0xDD
	MOVB	B, H	/* ld ixh, b ; will be 0 */
	JMP	mainLoop
ap_r0_gamma:
	CALL	getVariableLengthNumber_fromShadowA	/* and a new gamma code for length */
	PUSHW	HL
	PUSHW	DE
	XCHGW	DE, HL
	PUSHW	IY	/* ld d, iyh */
	POPW	DE	/* ld e, iyl */
	SBCW	DE, HL
	POPW	DE	/* hl=dest-offs, bc=len, de = dest */
	CALL	ldir_vram_to_vram
	POPW	HL
	BYTE	$0xDD
	MOVB	B, H	/* ld ixh, b ; will be 0 */
	JMP	mainLoop
getBitstream_variableLengthNumber_bit1:
	MOVB	(HL), A
	INCW	HL
	RLA
	JMP	getBitstream_variableLengthNumber_bit1_done
getBitstream_variableLengthNumber_bit1flag:
	MOVB	(HL), A
	INCW	HL
	RLA
	JMP	getBitstream_variableLengthNumber_bit1flag_done
getBitstream_variableLengthNumber_bit2:
	MOVB	(HL), A
	INCW	HL
	RLA
	JMP	getBitstream_variableLengthNumber_bit2_done
getBitstream_variableLengthNumber_bit2flag:
	MOVB	(HL), A
	INCW	HL
	RLA
	JMP	getBitstream_variableLengthNumber_bit2flag_done
getBitstream_variableLengthNumber_bit:
	MOVB	(HL), A
	INCW	HL
	RLA
	JMP	getBitstream_variableLengthNumber_bit_done
getBitstream_variableLengthNumber_bitflag:
	MOVB	(HL), A
	INCW	HL
	RLA
	JCS	uvr1
	RET
uvr1:
	JMP	getVariableLengthNumberloop
getVariableLengthNumber_fromShadowA:
	/* Variant of the below where we restore the bitstream a bofore we start */
	EXAF
getVariableLengthNumber:
	/* Reads a number encoded as all the bits of the number after the first 1 bit, */
	/* separated by 1 bits and terminated by a 0. Returns the number in bc. */
	/* It has a minimum value of 2, i.e. we always read at tleast two bits. */
	/* The most common cases will be shorter numbers, so we have an unrolled loop for the first two bits. */
	/* Accumulate into bc */
	MOVW	$1, BC
	/* Bit 1 */
	ADDB	A, A
	JEQ	getBitstream_variableLengthNumber_bit1
getBitstream_variableLengthNumber_bit1_done:
	RLB	$1, C
	ADDB	A, A
	JEQ	getBitstream_variableLengthNumber_bit1flag
getBitstream_variableLengthNumber_bit1flag_done:
	JCS	uvr2
	RET
uvr2:
	/* Bit 2 */
	ADDB	A, A
	JEQ	getBitstream_variableLengthNumber_bit2
getBitstream_variableLengthNumber_bit2_done:
	RLB	$1, C
	ADDB	A, A
	JEQ	getBitstream_variableLengthNumber_bit2flag
getBitstream_variableLengthNumber_bit2flag_done:
	JCS	uvr3
	RET
uvr3:
	/* Remaining bits */
getVariableLengthNumberloop:
	ADDB	A, A
	JEQ	getBitstream_variableLengthNumber_bit
getBitstream_variableLengthNumber_bit_done:
	RLB	$1, C
	RLB	$1, B
	ADDB	A, A
	JEQ	getBitstream_variableLengthNumber_bitflag
getBitstream_variableLengthNumber_bitflag_done:
	JCS	uvr4
	RET
uvr4:
	JMP	getVariableLengthNumberloop
ldir_vram_to_vram:
	/* Copy bc bytes from VRAM address hl to VRAM address de */
	/* Both hl and de are "write" addresses ($4xxx) */
	EXAF
	/* Make hl a read address */
	RES	$6, H	/* ld a,h  ; xor #0x40 ; ld h,a */
	/* Check if the count is below 256 */
	MOVB	B, A
	ORB	A, A
	JEQ	below256
	/* Else emit 256*b bytes */
b2:
	PUSHW	BC
	MOVB	$0xbf, C
	MOVB	$0, B
	CALL	f3
	POPW	BC
	DJNZ	b2
	/* Then fall through for the rest */
below256:
	/* By emitting 256 at a time, we can use the out (c),r opcode */
	/* for address setting, which then relieves pressure on a */
	/* and saves some push/pops; and we can use djnz for the loop. */
	MOVB	C, B
	MOVB	$0xbf, C
f3:
b3:
	DI
	OUTB	L, (C)
	OUTB	H, (C)
	INB	$0xbe, A	/* saving one EI/DI around here */
	OUTB	E, (C)
	OUTB	D, (C)
	EI
	OUTB	A, $0xbe
	INCW	HL
	INCW	DE
	DJNZ	b3
	EXAF
	RET
leave:
	POPW	IX	/* restore ix */
	RET

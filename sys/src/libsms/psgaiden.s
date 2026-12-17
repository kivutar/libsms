/*
 * PSGaiden tile decoder, from SMSlib (devkitSMS, public domain):
 * the Phantasy Star Gaiden tile decoder from
 * http://www.smspower.org/Development/PhantasyStarGaidenTileDecoder
 */

GLOBL	buf<>(SB), $32

/*
 * SMS_loadPSGaidencompressedTilesatAddr(src, dst)
 */
TEXT	SMS_loadPSGaidencompressedTilesatAddr(SB), $0
	POPW	BC	/* the arguments: src in HL, dst in DE */
	POPW	HL
	POPW	DE
	PUSHW	DE
	PUSHW	HL
	PUSHW	BC
	PUSHW	IX	/* preserve ix */
	MOVB	$0xbf, C	/* Set VRAM address */
	DI
	OUTB	E, (C)
	OUTB	D, (C)
	EI
	MOVB	(HL), C	/* bc = number of tiles */
	INCW	HL
	MOVB	(HL), B
	INCW	HL
	PUSHW	HL	/* ld ix,hl */
	POPW	IX
DecompressTile:
	PUSHW	BC	/* save number of tiles */
	MOVB	$4, B	/* count 4 bitplanes */
	MOVW	$buf<>(SB), DE	/* write to de */
	MOVB	0(IX), C	/* c = encoding information for 4 bitplanes */
	INCW	IX
DecompressBitplane:
	RLCB	$1, C	/* %0x = all bits either 0 or 1 */
	JCC	AllTheSame
	RLCB	$1, C	/* %11 = raw data */
	JCS	RawData
Compressed:
	MOVB	0(IX), A	/* get method byte */
	INCW	IX
	XCHGW	DE, HL	/* get bitplane, if it is referring to one */
	MOVB	A, D
	ANDB	$0x03, A
	ADDB	A, A	/* calculate address of that bitplane */
	ADDB	A, A	/* = buffer + bitplane * 8 */
	ADDB	A, A
	MOVB	A, E
	MOVB	D, A	/* get method byte back */
	MOVB	$0x00, D
	MOVW	$buf<>(SB), IY
	ADDW	DE, IY	/* now iy points to the referred to bitplane */
	XCHGW	DE, HL
	/* now check the method byte */
	CMPB	$0x03, A	/* %000000pp */
	JCS	DuplicateBitplane
	CMPB	$0x10, A
	JCS	CommonValue
	CMPB	$0x13, A	/* %000100pp */
	JCS	DuplicateBitplaneInvert
	CMPB	$0x20, A
	JCS	CommonValue
	CMPB	$0x23, A	/* %001000pp */
	JCS	DuplicateBitplanePartial
	CMPB	$0x40, A
	JCS	CommonValue
	CMPB	$0x43, A	/* %010000pp */
	JCS	DuplicateBitplanePartialInvert
	/* fall through */
CommonValue:
	MOVB	A, H	/* h = bitmask */
	MOVB	0(IX), L	/* l = common value */
	INCW	IX
	JMP	OutputCommonValue
RawData:
	MOVB	$0x00, H	/* empty bitmask; no common value */
	JMP	OutputCommonValue
AllTheSame:
	RLCB	$1, C	/* get next bit into carry */
	SBCB	A, A	/* will make $00 if carry = 0, $ff if it is 1 */
	MOVB	A, L	/* that is the common value */
	MOVB	$0xff, H	/* full bitmask */
	/* fall through */
OutputCommonValue:
	PUSHW	BC
	MOVB	$8, B	/* loop counter */
loop1:
	MOVB	L, A	/* get common value */
	RLCB	$1, H	/* get bit out of bitmask */
	JCS	skip1	/* if 1, use the common value */
	MOVB	0(IX), A	/* else get it from (ix++) */
	INCW	IX
skip1:
	MOVB	A, (DE)	/* write to dest */
	INCW	DE
	DJNZ	loop1	/* loop over 8 bytes */
	POPW	BC
	JMP	BitplaneDone
DuplicateBitplane:
	MOVW	$0xff00, HL	/* full copy bitmask, empty inversion bitmask */
	JMP	OutputDuplicate
DuplicateBitplaneInvert:
	MOVW	$0xffff, HL	/* full copy bitmask, full inversion bitmask */
	JMP	OutputDuplicate
DuplicateBitplanePartial:
	MOVB	0(IX), H	/* get copy bitmask */
	MOVB	$0x00, L	/* empty inversion bitmask */
	INCW	IX
	JMP	OutputDuplicate
DuplicateBitplanePartialInvert:
	MOVB	0(IX), H	/* get copy bitmask */
	MOVB	$0xff, L	/* full inversion bitmask */
	INCW	IX
	/* fall through */
OutputDuplicate:
	PUSHW	BC
	MOVB	$8, B	/* loop counter */
loop2:
	MOVB	0(IY), A	/* read byte to copy */
	INCW	IY
	XORB	L, A	/* apply inversion mask */
	RLCB	$1, H	/* get bit out of bitmask */
	JCS	skip2	/* if 1, use the copied value */
	MOVB	0(IX), A	/* else get it from (ix++) */
	INCW	IX
skip2:
	MOVB	A, (DE)	/* write to dest */
	INCW	DE
	DJNZ	loop2	/* loop over 8 bytes */
	POPW	BC
	/* fall through */
BitplaneDone:
	DECB	B	/* decrement bitplane counter */
	JNE	DecompressBitplane	/* loop if not zero */
OutputTileToVRAM:
	MOVW	$8, DE	/* we are interleaving every 8th byte */
	MOVB	E, C	/* counter for the interleaving run */
	MOVW	$buf<>(SB), HL	/* point at data to write */
outLoop:
	MOVB	$4, B	/* there are 4 bytes to interleave */
	PUSHW	HL
inLoop:
	MOVB	(HL), A	/* read byte */
	OUTB	A, $0xbe	/* write to vram */
	ADDW	DE, HL	/* skip 8 bytes */
	DJNZ	inLoop
	POPW	HL
	INCW	HL	/* next interleaving run */
	DECB	C
	JNE	outLoop
	POPW	BC
	DECW	BC	/* next tile */
	MOVB	B, A
	ORB	C, A
	JNE	DecompressTile
	POPW	IX	/* restore preserved ix */
	RET

/*
 * STC0 tile decoder, from SMSlib (devkitSMS, public domain).
 * SMS_loadSTC0compressedTilesatAddr(src, dst)
 */
TEXT	SMS_loadSTC0compressedTilesatAddr(SB), $0
	POPW	BC	/* the arguments: src in HL, dst in DE */
	POPW	HL
	POPW	DE
	PUSHW	DE
	PUSHW	HL
	PUSHW	BC
	MOVB	$0xbf, C	/* VDP_CTRL_PORT */
	DI
	OUTB	E, (C)
	OUTB	D, (C)
	EI
	DECB	C	/* same as ld c,VDP_DATA_PORT_ADDRESS */
	MOVW	$0x00FF, DE	/* D = 0x00, E = 0xFF */
stc0_decompress_outer_loop:
	MOVB	$4, B
	MOVB	(HL), A
	INCW	HL
stc0_decompress_inner_loop:
	RLA
	JCS	compressed_byte	/* if 1X found, write 0x00 or 0xFF */
	RLA
	JCC	same_byte_or_leave
	OUTI	/* write raw byte */
	JNE	stc0_decompress_inner_loop
	JMP	stc0_decompress_outer_loop
same_byte_or_leave:
	BIT	$2, B
	JEQ	str1	/* 00 found in first 2 bits -> end of data, leave */
	RET
str1:
	DECW	HL
	OUTI	/* write same raw byte again */
	JNE	stc0_decompress_inner_loop
	JMP	stc0_decompress_outer_loop
compressed_byte:
	RLA
	JCS	compressed_FF
	OUTB	D, (C)	/* write 0x00 */
	DJNZ	stc0_decompress_inner_loop
	JMP	stc0_decompress_outer_loop
compressed_FF:
	OUTB	E, (C)	/* write 0xFF */
	DJNZ	stc0_decompress_inner_loop
	JMP	stc0_decompress_outer_loop

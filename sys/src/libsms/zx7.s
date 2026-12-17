/*
 * ZX7 decoders, from SMSlib (devkitSMS, public domain).
 */

/*
 * to ram: ZX7 decoder by Einar Saukas & Urusergi ("Turbo" version),
 * C wrapper by sverx.
 * SMS_decompressZX7(src, dst)
 */
TEXT	SMS_decompressZX7(SB), $0
	POPW	BC	/* the arguments: src in HL, dst in DE */
	POPW	HL
	POPW	DE
	PUSHW	DE
	PUSHW	HL
	PUSHW	BC
	MOVB	$0x80, A
dzx7t_copy_byte_loop:
	LDI	/* copy literal byte */
dzx7t_main_loop:
	ADDB	A, A	/* check next bit */
	JNE	ztc1	/* no more bits left? */
	CALL	dzx7t_load_bits
ztc1:
	JCC	dzx7t_copy_byte_loop	/* next bit indicates either literal or sequence */
	/* determine number of bits used for length (Elias gamma coding) */
	PUSHW	DE
	MOVW	$1, BC
	MOVB	B, D
dzx7t_len_size_loop:
	INCB	D
	ADDB	A, A	/* check next bit */
	JNE	ztc2	/* no more bits left? */
	CALL	dzx7t_load_bits
ztc2:
	JCC	dzx7t_len_size_loop
	JMP	dzx7t_len_value_start
	/* determine length */
dzx7t_len_value_loop:
	ADDB	A, A	/* check next bit */
	JNE	ztc3	/* no more bits left? */
	CALL	dzx7t_load_bits
ztc3:
	RLB	$1, C
	RLB	$1, B
	JCS	dzx7t_exit	/* check end marker */
dzx7t_len_value_start:
	DECB	D
	JNE	dzx7t_len_value_loop
	INCW	BC	/* adjust length */
	/* determine offset */
	MOVB	(HL), E	/* load offset flag (1 bit) + offset value (7 bits) */
	INCW	HL
	BYTE	$0xcb	/* opcode for undocumented instruction "SLL E" aka "SLS E" */
	BYTE	$0x33
	JCC	dzx7t_offset_end	/* if offset flag is set, load 4 extra bits */
	ADDB	A, A	/* check next bit */
	JNE	ztc4	/* no more bits left? */
	CALL	dzx7t_load_bits
ztc4:
	RLB	$1, D	/* insert first bit into D */
	ADDB	A, A	/* check next bit */
	JNE	ztc5	/* no more bits left? */
	CALL	dzx7t_load_bits
ztc5:
	RLB	$1, D	/* insert second bit into D */
	ADDB	A, A	/* check next bit */
	JNE	ztc6	/* no more bits left? */
	CALL	dzx7t_load_bits
ztc6:
	RLB	$1, D	/* insert third bit into D */
	ADDB	A, A	/* check next bit */
	JNE	ztc7	/* no more bits left? */
	CALL	dzx7t_load_bits
ztc7:
	CCF
	JCS	dzx7t_offset_end
	INCB	D	/* equivalent to adding 128 to DE */
dzx7t_offset_end:
	RRB	$1, E	/* insert inverted fourth bit into E */
	/* copy previous sequence */
	XCHGW	(SP), HL	/* store source, restore destination */
	PUSHW	HL	/* store destination */
	SBCW	DE, HL	/* HL = destination - offset - 1 */
	POPW	DE	/* DE = destination */
	LDIR
dzx7t_exit:
	POPW	HL	/* restore source address (compressed data) */
	JCC	dzx7t_main_loop
dzx7t_load_bits:
	MOVB	(HL), A	/* load another group of 8 bits */
	INCW	HL
	RLA
	RET

/*
 * to vram: by Einar Saukas, Antonio Villena & Metalbrain,
 * modified for sms vram by aralbrec, modified for asm by Maxim,
 * C wrapper/made interrupt safe/VDP timing safe by sverx.
 * SMS_decompressZX7toVRAM(src, dst)
 */
TEXT	SMS_decompressZX7toVRAM(SB), $0
	POPW	BC	/* the arguments: src in HL, dst in DE */
	POPW	HL
	POPW	DE
	PUSHW	DE
	PUSHW	HL
	PUSHW	BC
	MOVB	$0xbf, C	/* VDP control port */
	SET	$6, D	/* set VRAM write bit */
	DI	/* set VRAM address */
	OUTB	E, (C)
	OUTB	D, (C)
	EI
	RES	$6, D	/* remove VRAM write bit */
	DECB	C	/* data port */
	MOVB	$0x80, A	/* Signal bit for flags byte (1<<7) */
dzx7s_copy_byte_loop:
	OUTI	/* copy literal byte */
	INCW	DE
dzx7s_main_loop:
	CALL	dzx7s_next_bit
	JCC	dzx7s_copy_byte_loop	/* next bit indicates either literal or sequence */
	/* determine number of bits used for length (Elias gamma coding) */
	PUSHW	DE
	MOVW	$0, BC
	MOVB	B, D
dzx7s_len_size_loop:
	INCB	D
	CALL	dzx7s_next_bit
	JCC	dzx7s_len_size_loop
	/* determine length */
dzx7s_len_value_loop:
	JCS	zvc1
	CALL	dzx7s_next_bit
zvc1:
	RLB	$1, C
	RLB	$1, B
	JCS	l_ret
	DECB	D
	JNE	dzx7s_len_value_loop
	INCW	BC	/* adjust length */
	/* determine offset */
	MOVB	(HL), E	/* load offset flag (1 bit) + offset value (7 bits) */
	INCW	HL
	SHLB	$1, E
	INCB	E
	JCC	dzx7s_offset_end	/* if offset flag is set, load 4 extra bits */
	MOVB	$0x10, D	/* bit marker to load 4 bits */
dzx7s_rld_next_bit:
	CALL	dzx7s_next_bit
	RLB	$1, D	/* insert next bit into D */
	JCC	dzx7s_rld_next_bit	/* repeat 4 times, until bit marker is out */
	INCB	D	/* add 128 to DE */
	SHRB	$1, D	/* retrieve fourth bit from D */
dzx7s_offset_end:
	RRB	$1, E	/* insert fourth bit into E */
	/* copy previous sequence */
	XCHGW	(SP), HL	/* store source, restore destination */
	PUSHW	HL	/* store destination */
	SBCW	DE, HL	/* HL = destination - offset - 1 */
	POPW	DE	/* DE = destination */
	PUSHW	AF
	/* *********************** */
	SET	$6, D
	DECW	BC
	INCB	B
	INCB	C
	MOVB	C, A
	MOVB	$0xbf, C
dzx7s_outer_loop:
	PUSHW	BC
	MOVB	A, B
dzx7s_inner_loop:
	BYTE	$0x00	/* 4 */
	DI	/* 4 = 27 (safe on every Master System or Game Gear) */
	OUTB	L, (C)
	OUTB	H, (C)
	EI	/* 4 */
	INCW	HL	/* 6 */
	XORB	A, A	/* 4 */
	JEQ	zvr2	/* 5      (this ret will never happen, it is just to wait 5 cycles) */
	RET
zvr2:
	BYTE	$0x00	/* 4 */
	BYTE	$0x00	/* 4 = 27 (safe on every Master System or Game Gear) */
	INB	$0xbe, A
	BYTE	$0x00	/* 4 */
	BYTE	$0x00	/* 4 */
	BYTE	$0x00	/* 4 */
	BYTE	$0x00	/* 4 */
	BYTE	$0x00	/* 4 */
	BYTE	$0x00	/* 4 */
	DI	/* 4 = 28 (safe on every Master System or Game Gear) */
	OUTB	E, (C)
	OUTB	D, (C)
	EI
	OUTB	A, $0xbe
	INCW	DE	/* 6 */
	DJNZ	dzx7s_inner_loop	/* 13 */
	MOVB	B, A
	POPW	BC
	DJNZ	dzx7s_outer_loop
	MOVB	B, C
	RES	$6, D
	/* *********************** */
	POPW	AF
	MOVB	$0xbe, C
	POPW	HL	/* restore source address (compressed data) */
	JCC	dzx7s_main_loop
dzx7s_next_bit:
	ADDB	A, A	/* check next bit */
	JEQ	zvr3	/* no more bits left? */
	RET
zvr3:
	MOVB	(HL), A	/* load another group of 8 bits */
	INCW	HL
	RLA
	RET
l_ret:
	POPW	HL
	RET

/*
 * STM tile map decoder, from SMSlib (devkitSMS, public domain).
 */

GLOBL	src<>(SB), $2
GLOBL	dest<>(SB), $2
GLOBL	hh<>(SB), $1
GLOBL	oldhh<>(SB), $1
GLOBL	restore<>(SB), $1
GLOBL	ttw<>(SB), $1
GLOBL	width<>(SB), $1

/*
 * SMS_loadSTMcompressedTileMapatAddr(dst, src)
 */
TEXT	SMS_loadSTMcompressedTileMapatAddr(SB), $0
	POPW	BC	/* the arguments: dst in HL, src in DE */
	POPW	HL
	POPW	DE
	PUSHW	DE
	PUSHW	HL
	PUSHW	BC
	MOVW	HL, dest<>(SB)
	MOVB	(DE), A	/* the width comes first */
	INCW	DE
	MOVW	DE, src<>(SB)
	MOVB	A, width<>(SB)
	MOVB	A, ttw<>(SB)
	XORB	A, A
	MOVB	A, hh<>(SB)
	MOVB	A, oldhh<>(SB)
	MOVB	A, restore<>(SB)
	MOVB	$0xbf, C	/* set the vram address */
	DI
	OUTB	L, (C)
	OUTB	H, (C)
	EI
STM_loop:
	MOVW	src<>(SB), HL
	MOVB	(HL), A
	INCW	HL
	MOVW	HL, src<>(SB)
	RRA
	JCC	STM_noRLE
	RRA
	JCC	STM_RLE
	/* *****************   RLE of successive words */
	ANDB	$0x3F, A	/* keep only last 6 bits (counter) */
	ADDB	$2, A
	MOVB	A, B	/* b = cnt */
	MOVB	hh<>(SB), A
	MOVB	A, D	/* d = high part of tile */
	MOVB	(HL), E	/* e = low part of tile */
	INCW	HL
	MOVW	HL, src<>(SB)	/* src++ */
	MOVW	$ttw<>(SB), HL
	MOVB	(HL), C	/* c = ttw */
STM_inc_RLE_loop:
	MOVB	E, A	/* write tile to VRAM respecting access time costraints */
	OUTB	A, $0xBE	/* 11 */
	MOVB	D, A	/* 4 */
	BYTE	$0x00	/* *delay* 4 */
	BYTE	$0x00	/* *delay* 4 */
	DECB	C	/* ttw--   4 = 27 (VRAM SAFE ON GG TOO) */
	OUTB	A, $0xBE
	JNE	smc1	/* ttw==0? */
	CALL	STM_setAddr
smc1:
	DECB	B
	JEQ	STM_inc_RLE_done	/* cnt==0? */
	INCW	DE	/* tile++ */
	JMP	STM_inc_RLE_loop
STM_inc_RLE_done:
	MOVW	$hh<>(SB), HL	/* save high part of tile */
	MOVB	D, (HL)
	MOVW	$ttw<>(SB), HL	/* save ttw */
	MOVB	C, (HL)
STM_check_restore:
	MOVB	restore<>(SB), A
	ORB	A, A
	JEQ	STM_loop
	XORB	A, A
	MOVB	A, restore<>(SB)
	MOVB	oldhh<>(SB), A
	MOVB	A, hh<>(SB)
	JMP	STM_loop
STM_noRLE:
	RRA
	JCC	STM_RAW
	/* *****************  special */
	RRA
	JCC	STM_no_temp_HH
	MOVB	A, B
	MOVB	hh<>(SB), A
	MOVB	A, oldhh<>(SB)
	MOVB	$1, A
	MOVB	A, restore<>(SB)
	MOVB	B, A
STM_no_temp_HH:
	ANDB	$0x1F, A	/* keep only last 5 bits */
	MOVB	A, hh<>(SB)
	JMP	STM_loop
STM_RLE:
	/* *****************   RLE */
	ANDB	$0x3F, A	/* keep only last 6 bits (counter) */
	ADDB	$2, A
	MOVB	A, B	/* b = cnt */
	MOVB	hh<>(SB), A
	MOVB	A, D	/* d = high part of tile */
	MOVB	(HL), E	/* e = low part of tile */
	INCW	HL
	MOVW	HL, src<>(SB)	/* src++ */
	MOVW	$ttw<>(SB), HL
	MOVB	(HL), C	/* c = ttw */
STM_RLE_loop:
	MOVB	E, A	/* write tile to VRAM respecting access time costraints */
	OUTB	A, $0xBE	/* 11 */
	MOVB	D, A	/* 4 */
	BYTE	$0x00	/* *delay* 4 */
	BYTE	$0x00	/* *delay* 4 */
	DECB	C	/* ttw--   4 = 27 (VRAM SAFE ON GG TOO) */
	OUTB	A, $0xBE
	JNE	smc2	/* ttw==0? */
	CALL	STM_setAddr
smc2:
	DECB	B
	JNE	STM_RLE_loop	/* cnt==0? */
	MOVW	$ttw<>(SB), HL	/* save ttw */
	MOVB	C, (HL)
	JMP	STM_check_restore
STM_RAW:
	/* *****************   RAW */
	ANDB	$0x3F, A	/* keep only last 6 bits (counter) */
	ORB	A, A
	JEQ	STM_leave	/* if cnt is 0 - end of STM */
	MOVB	A, B	/* b = cnt */
	MOVW	$ttw<>(SB), HL
	MOVB	(HL), C	/* c = ttw */
STM_RAW_loop:
	MOVW	src<>(SB), HL
	MOVB	(HL), A
	OUTB	A, $0xBE	/* 11  low part of tile */
	INCW	HL	/* 6 */
	MOVW	HL, src<>(SB)	/* 16  src++ */
	MOVB	hh<>(SB), A	/* 13  high part of tile */
	OUTB	A, $0xBE	/* xx = VRAM safe */
	DECB	C
	JNE	smc3
	CALL	STM_setAddr
smc3:
	DECB	B
	JNE	STM_RAW_loop
	MOVW	$ttw<>(SB), HL
	MOVB	C, (HL)
	JMP	STM_check_restore
STM_setAddr:
	MOVW	dest<>(SB), HL
	MOVB	B, A	/* preserve b */
	MOVW	$64, BC
	ADDW	BC, HL
	MOVB	A, B	/* restore b */
	MOVW	HL, dest<>(SB)
	MOVB	$0xBF, C	/* set VDP Control Port */
	DI	/* make it interrupt SAFE */
	OUTB	L, (C)
	OUTB	H, (C)
	EI
	MOVB	width<>(SB), A
	MOVB	A, ttw<>(SB)
	MOVB	A, C
	RET
STM_leave:
	RET

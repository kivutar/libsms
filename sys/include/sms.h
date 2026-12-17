#pragma	lib	"libsms.a"
#pragma	src	"/sys/src/libsms"

/*
 * sega master system and game gear: the api of SMSlib
 * (devkitSMS), so that its programs build with zc.
 * define TARGET_GG before including it for the game gear
 * colours and rom header.
 */

enum
{
	/* features: the vdp register in the high byte, its bits in the low */
	VDPFEATURE_EXTRAHEIGHT	= 0x0002,
	VDPFEATURE_SHIFTSPRITES	= 0x0008,
	VDPFEATURE_HIDEFIRSTCOL	= 0x0020,
	VDPFEATURE_LEFTCOLBLANK	= 0x0020,
	VDPFEATURE_LOCKHSCROLL	= 0x0040,
	VDPFEATURE_LOCKVSCROLL	= 0x0080,
	VDPFEATURE_ZOOMSPRITES	= 0x0101,
	VDPFEATURE_USETALLSPRITES	= 0x0102,
	VDPFEATURE_240LINES	= 0x0108,
	VDPFEATURE_224LINES	= 0x0110,
	VDPFEATURE_FRAMEIRQ	= 0x0120,
	VDPFEATURE_SHOWDISPLAY	= 0x0140,

	SPRITEMODE_NORMAL	= 0x00,
	SPRITEMODE_TALL	= 0x01,
	SPRITEMODE_ZOOMED	= 0x02,
	SPRITEMODE_TALL_ZOOMED	= 0x03,

	/* vram addresses, with the write flag */
	SMS_VDPVRAMWrite	= 0x4000,
	SMS_PNTAddress	= 0x7800,
	SMS_PNTAddress_READ	= 0x3800,
	SMS_SATAddress	= 0x7f00,
	SMS_CRAMAddress	= 0xc000,

	TILE_FLIPPED_X	= 0x0200,
	TILE_FLIPPED_Y	= 0x0400,
	TILE_USE_SPRITE_PALETTE	= 0x0800,
	TILE_PRIORITY	= 0x1000,

	METASPRITE_END	= 0x80,

	PORT_A_KEY_UP	= 0x0001,
	PORT_A_KEY_DOWN	= 0x0002,
	PORT_A_KEY_LEFT	= 0x0004,
	PORT_A_KEY_RIGHT	= 0x0008,
	PORT_A_KEY_1	= 0x0010,
	PORT_A_KEY_2	= 0x0020,
	PORT_A_KEY_START	= PORT_A_KEY_1,
	PORT_B_KEY_UP	= 0x0040,
	PORT_B_KEY_DOWN	= 0x0080,
	PORT_B_KEY_LEFT	= 0x0100,
	PORT_B_KEY_RIGHT	= 0x0200,
	PORT_B_KEY_1	= 0x0400,
	PORT_B_KEY_2	= 0x0800,
	PORT_B_KEY_START	= PORT_B_KEY_1,
	RESET_KEY	= 0x1000,
	CARTRIDGE_SLOT	= 0x2000,
	PORT_A_TH	= 0x4000,
	PORT_B_TH	= 0x8000,
	GG_KEY_START	= 0x8000,

	/* the extra buttons of a mega drive pad */
	PORT_A_MD_KEY_Z	= 0x0001,
	PORT_A_MD_KEY_Y	= 0x0002,
	PORT_A_MD_KEY_X	= 0x0004,
	PORT_A_MD_KEY_MODE	= 0x0008,
	PORT_A_MD_KEY_A	= 0x0010,
	PORT_A_MD_KEY_START	= 0x0020,

	PORT_A	= 0,
	PORT_B	= 1,

	VDP_PAL	= 0x80,
	VDP_NTSC	= 0x40,

	VDPFLAG_SPRITEOVERFLOW	= 0x40,
	VDPFLAG_SPRITECOLLISION	= 0x20,
};

#define	TILEtoADDR(t)	(SMS_VDPVRAMWrite|((t)*32))
#define	XYtoADDR(x,y)	(SMS_PNTAddress|((((uint)(y)<<5)+((uchar)(x)))<<1))
#define	XYtoREADADDR(x,y)	(SMS_PNTAddress_READ|((((uint)(y)<<5)+((uchar)(x)))<<1))

#ifdef	TARGET_GG
#define	RGB(r,g,b)	((r)|((g)<<4)|((b)<<8))
#define	RGB8(r,g,b)	(((r)>>4)|(((g)>>4)<<4)|(((b)>>4)<<8))
#define	RGBHTML(c)	(((c)>>20)|((((c)&0xFFFF)>>12)<<4)|((((c)&0xFF)>>4)<<8))
#define	SMS_EMBED_SEGA_ROM_HEADER_REGION_CODE	0x7C
#define	SMS_EMBED_SEGA_ROM_HEADER_16KB_REGION_CODE	0x7B
#else
#define	RGB(r,g,b)	((r)|((g)<<2)|((b)<<4))
#define	RGB8(r,g,b)	(((r)>>6)|(((g)>>6)<<2)|(((b)>>6)<<4))
#define	RGBHTML(c)	(((c)>>22)|((((c)&0xFFFF)>>14)<<2)|((((c)&0xFF)>>6)<<4))
#define	SMS_EMBED_SEGA_ROM_HEADER_REGION_CODE	0x4C
#define	SMS_EMBED_SEGA_ROM_HEADER_16KB_REGION_CODE	0x4B
#endif

/* vdp and system */
void	SMS_init(void);
void	SMS_VDPturnOnFeature(uint);
void	SMS_VDPturnOffFeature(uint);
void	SMS_setBGScrollX(uchar);
void	SMS_setBGScrollY(uchar);
void	SMS_setBackdropColor(uchar);
void	SMS_useFirstHalfTilesforSprites(int);
void	SMS_setSpriteMode(uchar);
void	SMS_waitForVBlank(void);
uchar	SMS_getVCount(void);
uchar	SMS_getHCount(void);
uchar	SMS_VDPType(void);
void	SMS_setFrameInterruptHandler(void (*)(void));
void	SMS_setLineInterruptHandler(void (*)(void));
void	SMS_setLineCounter(uchar);
extern	uchar	SMS_VDPFlags;
extern	uchar	SMS_Port3EBIOSvalue;
#define	SMS_displayOn()	SMS_VDPturnOnFeature(VDPFEATURE_SHOWDISPLAY)
#define	SMS_displayOff()	SMS_VDPturnOffFeature(VDPFEATURE_SHOWDISPLAY)
#define	SMS_enableLineInterrupt()	SMS_VDPturnOnFeature(0x0010)
#define	SMS_disableLineInterrupt()	SMS_VDPturnOffFeature(0x0010)
#define	INLINE_SMS_setBGScrollX(x)	vdpscroll(x)

/* the sega mapper */
#define	ROM_bank_to_be_mapped_on_slot2	(*(uchar*)0xffff)
#define	ROM_bank_to_be_mapped_on_slot1	(*(uchar*)0xfffe)
#define	ROM_bank_to_be_mapped_on_slot0	(*(uchar*)0xfffd)
#define	SRAM_bank_to_be_mapped_on_slot2	(*(uchar*)0xfffc)
#define	SMS_mapROMBank(n)	(ROM_bank_to_be_mapped_on_slot2 = (n))
#define	SMS_getROMBank()	(ROM_bank_to_be_mapped_on_slot2)
#define	SMS_saveROMBank()	uchar _saved_slot2_ROM_bank = SMS_getROMBank()
#define	SMS_restoreROMBank()	SMS_mapROMBank(_saved_slot2_ROM_bank)
#define	SMS_enableSRAM()	(SRAM_bank_to_be_mapped_on_slot2 = 0x08)
#define	SMS_enableSRAMBank(n)	(SRAM_bank_to_be_mapped_on_slot2 = (((n)<<2)|0x08)&0x0C)
#define	SMS_disableSRAM()	(SRAM_bank_to_be_mapped_on_slot2 = 0x00)
#define	SMS_SRAM	((uchar*)0x8000)

/* tiles and tile map */
void	SMS_setAddr(uint);
void	SMS_setTile(uint);
uint	SMS_getTile(void);
void	SMS_load1bppTiles(void*, uint, uint, uchar, uchar);
void	SMS_loadSTC0compressedTilesatAddr(void*, uint);
void	SMS_loadPSGaidencompressedTilesatAddr(void*, uint);
void	SMS_decompressZX7toVRAM(void*, uint);
void	UNSAFE_SMS_loadaPLibcompressedTilesatAddr(void*, uint);
void	SMS_loadTileMapAreaatAddr(uint, void*, uchar, uchar);
void	SMS_loadTileMapColumnatAddr(uint, void*, uint);
void	SMS_loadSTMcompressedTileMapatAddr(uint, void*);
void	SMS_saveTileMapArea(uchar, uchar, void*, uchar, uchar);
void	SMS_readVRAM(void*, uint, uint);
#define	SMS_setNextTileatXY(x,y)	SMS_setAddr(XYtoADDR((x),(y)))
#define	SMS_setNextTileatLoc(loc)	SMS_setAddr(SMS_PNTAddress|((uint)(loc)<<1))
#define	SMS_setNextTileatAddr(a)	SMS_setAddr(a)
#define	SMS_setTileatXY(x,y,tile)	(SMS_setNextTileatXY((x),(y)), SMS_setTile(tile))
#define	SMS_readNextTilefromXY(x,y)	SMS_setAddr(XYtoREADADDR((x),(y)))
#define	SMS_readNextTilefromLoc(loc)	SMS_setAddr(SMS_PNTAddress_READ|((uint)(loc)<<1))
#define	SMS_readNextTilefromAddr(a)	SMS_setAddr(a)
#define	SMS_getTileatXY(x,y)	(SMS_readNextTilefromXY((x),(y)), SMS_getTile())
#define	SMS_loadTiles(src,tilefrom,size)	SMS_VRAMmemcpy(TILEtoADDR(tilefrom),(src),(size))
#define	SMS_loadSTC0compressedTiles(src,tilefrom)	SMS_loadSTC0compressedTilesatAddr((src),TILEtoADDR(tilefrom))
#define	SMS_loadPSGaidencompressedTiles(src,tilefrom)	SMS_loadPSGaidencompressedTilesatAddr((src),TILEtoADDR(tilefrom))
#define	SMS_loadZX7compressedTiles(src,tilefrom)	SMS_decompressZX7toVRAM((src),TILEtoADDR(tilefrom))
#define	SMS_loadZX7compressedTilesatAddr(src,dst)	SMS_decompressZX7toVRAM((src),(dst))
#define	UNSAFE_SMS_loadaPLibcompressedTiles(src,tilefrom)	UNSAFE_SMS_loadaPLibcompressedTilesatAddr((src),TILEtoADDR(tilefrom))
#define	SMS_loadTileMap(x,y,src,size)	SMS_VRAMmemcpy(XYtoADDR((x),(y)),(src),(size))
#define	SMS_loadTileMapArea(x,y,src,w,h)	SMS_loadTileMapAreaatAddr(XYtoADDR((x),(y)),(src),(w),(h))
#define	SMS_loadTileMapColumn(x,y,src,h)	SMS_loadTileMapColumnatAddr(XYtoADDR((x),(y)),(src),(h))
#define	SMS_loadSTMcompressedTileMap(x,y,src)	SMS_loadSTMcompressedTileMapatAddr(XYtoADDR((x),(y)),(src))
#define	SMS_loadSTMcompressedTileMapArea(x,y,src,w)	SMS_loadSTMcompressedTileMapatAddr(XYtoADDR((x),(y)),(src))

/* sprites */
void	SMS_initSprites(void);
schar	SMS_addSprite_f(uint, uint);
void	SMS_addTwoAdjoiningSprites_f(uint, uint);
void	SMS_addThreeAdjoiningSprites_f(uint, uint);
void	SMS_addFourAdjoiningSprites_f(uint, uint);
void	SMS_addMetaSprite_f(uint, void*);
schar	SMS_reserveSprite(void);
void	SMS_updateSpritePosition(schar, uchar, uchar);
void	SMS_updateSpriteImage(schar, uchar);
void	SMS_hideSprite(schar);
void	SMS_setClippingWindow(uchar, uchar, uchar, uchar);
schar	SMS_addSpriteClipping(int, int, uchar);
void	SMS_finalizeSprites(void);
void	SMS_copySpritestoSAT(void);
void	UNSAFE_SMS_copySpritestoSAT(void);
extern	uchar	MetaSpriteBaseTile;
#define	SMS_addSprite(x,y,tile)	SMS_addSprite_f((y),(((uint)(x)&0xff)<<8)|((tile)&0xff))
#define	SMS_addTwoAdjoiningSprites(x,y,tile)	SMS_addTwoAdjoiningSprites_f((y),(((uint)(x)&0xff)<<8)|((tile)&0xff))
#define	SMS_addThreeAdjoiningSprites(x,y,tile)	SMS_addThreeAdjoiningSprites_f((y),(((uint)(x)&0xff)<<8)|((tile)&0xff))
#define	SMS_addFourAdjoiningSprites(x,y,tile)	SMS_addFourAdjoiningSprites_f((y),(((uint)(x)&0xff)<<8)|((tile)&0xff))
#define	SMS_addMetaSprite(x,y,ms)	SMS_addMetaSprite_f(((x)&0xff)|(((uint)(y)&0xff)<<8),(ms))

/* colours */
void	SMS_setBGPaletteColor(uchar, uchar);
void	SMS_setSpritePaletteColor(uchar, uchar);
void	SMS_loadBGPalette(void*);
void	SMS_loadSpritePalette(void*);
void	SMS_setColor(uchar);
void	SMS_loadBGPaletteHalfBrightness(void*);
void	SMS_loadSpritePaletteHalfBrightness(void*);
void	SMS_zeroBGPalette(void);
void	SMS_zeroSpritePalette(void);
void	SMS_loadBGPaletteafterColorAddition(void*, uchar);
void	SMS_loadSpritePaletteafterColorAddition(void*, uchar);
void	SMS_loadBGPaletteafterColorSubtraction(void*, uchar);
void	SMS_loadSpritePaletteafterColorSubtraction(void*, uchar);
void	GG_setBGPaletteColor(uchar, uint);
void	GG_setSpritePaletteColor(uchar, uint);
void	GG_loadBGPalette(void*);
void	GG_loadSpritePalette(void*);
void	GG_loadBGPaletteafterColorAddition(void*, uint);
void	GG_loadSpritePaletteafterColorAddition(void*, uint);
void	GG_loadBGPaletteafterColorSubtraction(void*, uint);
void	GG_loadSpritePaletteafterColorSubtraction(void*, uint);
#define	SMS_setNextBGColoratIndex(i)	SMS_setAddr(SMS_CRAMAddress|(i))
#define	SMS_setNextSpriteColoratIndex(i)	SMS_setAddr(SMS_CRAMAddress|0x10|(i))
#define	GG_setNextBGColoratIndex(i)	SMS_setAddr(SMS_CRAMAddress|((i)<<1))
#define	GG_setNextSpriteColoratIndex(i)	SMS_setAddr(SMS_CRAMAddress|0x20|((i)<<1))
#define	GG_setColor(c)	SMS_setTile(c)

/* text */
void	SMS_configureTextRenderer(int);
void	SMS_autoSetUpTextRenderer(void);
void	SMS_putchar(uchar);
void	SMS_print(char*);
#define	SMS_printatXY(x,y,s)	(SMS_setNextTileatXY((x),(y)), SMS_print(s))

/* decompression to ram */
void	SMS_decompressZX7(void*, void*);
void	SMS_decompressaPLib(void*, void*);

/* controllers */
uint	SMS_getKeysStatus(void);
uint	SMS_getKeysPressed(void);
uint	SMS_getKeysHeld(void);
uint	SMS_getKeysReleased(void);
uint	SMS_getMDKeysStatus(void);
uint	SMS_getMDKeysPressed(void);
uint	SMS_getMDKeysHeld(void);
uint	SMS_getMDKeysReleased(void);
int	SMS_detectPaddle(uchar);
uchar	SMS_readPaddle(uchar);
int	SMS_queryPauseRequested(void);
void	SMS_resetPauseRequest(void);

/* vram */
void	SMS_VRAMmemcpy(uint, void*, uint);
void	SMS_VRAMmemcpy_brief(uint, void*, uchar);
void	SMS_VRAMmemset_f(uchar, uint, uint);
void	SMS_VRAMmemsetW(uint, uint, uint);
void	UNSAFE_SMS_VRAMmemcpy32(uint, void*);
void	UNSAFE_SMS_VRAMmemcpy64(uint, void*);
void	UNSAFE_SMS_VRAMmemcpy128(uint, void*);
#define	SMS_VRAMmemset(dst,v,n)	SMS_VRAMmemset_f((v),(dst),(n))
#define	UNSAFE_SMS_load1Tile(src,t)	UNSAFE_SMS_VRAMmemcpy32((t)*32,(src))
#define	UNSAFE_SMS_load2Tiles(src,t)	UNSAFE_SMS_VRAMmemcpy64((t)*32,(src))
#define	UNSAFE_SMS_load4Tiles(src,t)	UNSAFE_SMS_VRAMmemcpy128((t)*32,(src))

/* the debug console of emulators */
void	SMS_debugPrintf(char*, ...);

/*
 * rom headers: zl -H1 writes the sega header from smsheader,
 * and the sdsc header from sdscheader, when the program has them.
 */
#define	SMS_BYTE_TO_BCD(n)	(((n)/10)*16+((n)%10))
#define	SMS_EMBED_SEGA_ROM_HEADER(code,rev)	\
	const uchar smsheader[4] = {	\
		SMS_BYTE_TO_BCD((code)%100), SMS_BYTE_TO_BCD(((code)/100)%100),	\
		(((code)/10000)<<4)|((rev)&0x0f), SMS_EMBED_SEGA_ROM_HEADER_REGION_CODE }
#define	SMS_EMBED_SEGA_ROM_HEADER_16KB(code,rev)	\
	const uchar smsheader[4] = {	\
		SMS_BYTE_TO_BCD((code)%100), SMS_BYTE_TO_BCD(((code)/100)%100),	\
		(((code)/10000)<<4)|((rev)&0x0f), SMS_EMBED_SEGA_ROM_HEADER_16KB_REGION_CODE }
#define	SMS_EMBED_SDSC_HEADER(maj,min,year,month,day,author,name,descr)	\
	const struct { char sdsc[4]; uchar ver[2]; uchar date[4]; char *str[3]; } sdscheader = {	\
		"SDSC", SMS_BYTE_TO_BCD(maj), SMS_BYTE_TO_BCD(min),	\
		SMS_BYTE_TO_BCD(day), SMS_BYTE_TO_BCD(month),	\
		SMS_BYTE_TO_BCD((year)%100), SMS_BYTE_TO_BCD((year)/100),	\
		author, name, descr }
#define	SMS_EMBED_SDSC_HEADER_16KB	SMS_EMBED_SDSC_HEADER
/* a zero date is the date of the link */
#define	SMS_EMBED_SDSC_HEADER_AUTO_DATE(maj,min,author,name,descr)	\
	SMS_EMBED_SDSC_HEADER(maj,min,0,0,0,author,name,descr)
#define	SMS_EMBED_SDSC_HEADER_AUTO_DATE_16KB	SMS_EMBED_SDSC_HEADER_AUTO_DATE

/* the hardware, for the library and for drivers */
int	inb(int);
void	outb(int, int);
void	vdpctl(uint);
void	vdpwrite(void*, uint);
void	vdpfill(uint, uint);
void	vdpread(void*, uint);
void	vdpouti(void*, uint);
void	vdpscroll(uchar);

#include <u.h>
#include <sms.h>
#include "dat.h"

enum
{
	Thhi	= 0xf5,	/* th of port a high and low, for mega drive pads */
	Thlo	= 0xd5,
};

/* the registers: mode 4, frame interrupt, tables at 0x3800, 0x3f00, 0x2000 */
static const uchar vdpinit[11] = {
	0x04, 0x20, 0xff, 0xff, 0xff, 0xff, 0xff, 0x00, 0x00, 0x00, 0xff,
};
static uchar vdpreg[2] = { 0x04, 0x20 };

static int vblank;
static uint keys, okeys;
static uint mdkeys, omdkeys;
static int mdpad;
static uchar vdptype;
static void (*frameintr)(void);
void (*smslineintr)(void);
uchar smspause;
int smsgg;
uchar SMS_VDPFlags;
uchar SMS_Port3EBIOSvalue;

void
vdpregw(int r, int v)
{
	vdpctl(0x8000 | r<<8 | v&0xff);
}

/* the region of the rom header: 5 to 7 for the game gear */
static int
isgg(void)
{
	int r;

	r = *(uchar*)0x7fff >> 4;
	return r >= 5 && r <= 7;
}

void
SMS_init(void)
{
	int i;

	smsgg = isgg();
	while(inb(Vcount) != 0xb0)
		;
	if(smsgg)
		GG_setSpritePaletteColor(0, 0);
	else
		SMS_setSpritePaletteColor(0, 0);
	for(i = 0; i < sizeof vdpinit; i++)
		vdpregw(i, vdpinit[i]);
	smsclipinit();
	SMS_initSprites();
	SMS_copySpritestoSAT();
	smspause = 0;
}

/* the six buttons of a mega drive pad in port a */
static uint
readmd(void)
{
	uint k;

	outb(Padctl, Thlo);
	k = inb(Padlo);
	if(k & 0x0c) {
		outb(Padctl, Thhi);
		return 0;
	}
	k = ~k & 0x30;
	outb(Padctl, Thhi);
	outb(Padctl, Thlo);
	outb(Padctl, Thhi);
	outb(Padctl, Thlo);
	if((inb(Padlo) & 0x0f) == 0) {
		outb(Padctl, Thhi);
		k |= ~inb(Padlo) & 0x0f;
		outb(Padctl, Thlo);
	}
	outb(Padctl, Thhi);
	return k;
}

/* called by _intr for the frame interrupt */
void
smsframe(void)
{
	vblank = 1;
	okeys = keys;
	if(smsgg)
		keys = ~((inb(Ggstart)|0x7f) & (inb(Padhi)|0xf0))<<8 & 0xff00 | ~inb(Padlo) & 0xff;
	else
		keys = ~(inb(Padhi)<<8 | inb(Padlo));
	if(mdpad) {
		omdkeys = mdkeys;
		mdkeys = readmd();
	}
	if(frameintr != nil)
		frameintr();
}

void
SMS_VDPturnOnFeature(uint f)
{
	int r;

	r = f>>8;
	vdpreg[r] |= f;
	vdpregw(r, vdpreg[r]);
}

void
SMS_VDPturnOffFeature(uint f)
{
	int r;

	r = f>>8;
	vdpreg[r] &= ~f;
	vdpregw(r, vdpreg[r]);
}

void
SMS_setBGScrollX(uchar x)
{
	vdpregw(8, x);
}

void
SMS_setBGScrollY(uchar y)
{
	vdpregw(9, y);
}

void
SMS_setBackdropColor(uchar c)
{
	vdpregw(7, c);
}

void
SMS_useFirstHalfTilesforSprites(int first)
{
	vdpregw(6, first? 0xfb: 0xff);
}

void
SMS_setLineCounter(uchar n)
{
	vdpregw(10, n);
}

void
SMS_waitForVBlank(void)
{
	vblank = 0;
	while(!vblank)
		;
}

uchar
SMS_getVCount(void)
{
	return inb(Vcount);
}

uchar
SMS_getHCount(void)
{
	return inb(Hcount);
}

/* pal or ntsc: the last line before the v counter goes back */
uchar
SMS_VDPType(void)
{
	int o, n;

	if(vdptype == 0) {
		while(inb(Vcount) != 0x80)
			;
		n = inb(Vcount);
		do {
			o = n;
			n = inb(Vcount);
		} while(o <= n);
		vdptype = o >= 0xe7? VDP_PAL: VDP_NTSC;
	}
	return vdptype;
}

uint
SMS_getKeysStatus(void)
{
	return keys;
}

uint
SMS_getKeysPressed(void)
{
	return keys & ~okeys;
}

uint
SMS_getKeysHeld(void)
{
	return keys & okeys;
}

uint
SMS_getKeysReleased(void)
{
	return ~keys & okeys;
}

/* the mega drive pad is read from the first call on */
uint
SMS_getMDKeysStatus(void)
{
	mdpad = 1;
	return mdkeys;
}

uint
SMS_getMDKeysPressed(void)
{
	mdpad = 1;
	return mdkeys & ~omdkeys;
}

uint
SMS_getMDKeysHeld(void)
{
	mdpad = 1;
	return mdkeys & omdkeys;
}

uint
SMS_getMDKeysReleased(void)
{
	mdpad = 1;
	return ~mdkeys & omdkeys;
}

/* a paddle toggles its key 2 line, a pad does not */
int
SMS_detectPaddle(uchar port)
{
	int i, n;

	n = 0;
	for(i = 0; i < 256; i++)
		if(port == PORT_A) {
			if((inb(Padlo) & 0x20) == 0)
				n++;
		} else {
			if((inb(Padhi) & 0x08) == 0)
				n++;
		}
	return n >= 0x60 && n < 0xa0;
}

int
SMS_queryPauseRequested(void)
{
	return smspause;
}

void
SMS_resetPauseRequest(void)
{
	smspause = 0;
}

void
SMS_setFrameInterruptHandler(void (*f)(void))
{
	frameintr = f;
}

void
SMS_setLineInterruptHandler(void (*f)(void))
{
	smslineintr = f;
}

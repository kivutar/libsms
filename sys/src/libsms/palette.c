#include <u.h>
#include <sms.h>
#include "dat.h"

/*
 * each of the three components of c, plus or minus that of r, saturated;
 * m is the mask of the first component, w its width
 */
static uint
coloradd(uint c, uint r, uint m, int w)
{
	uint s, v;

	v = 0;
	for(; m != 0; m <<= w) {
		s = (c&m) + (r&m);
		v |= s >= m? m: s;
	}
	return v;
}

static uint
colorsub(uint c, uint r, uint m, int w)
{
	uint v;

	v = 0;
	for(; m != 0; m <<= w)
		if((c&m) > (r&m))
			v |= (c&m) - (r&m);
	return v;
}

void
SMS_setBGPaletteColor(uchar i, uchar c)
{
	vdpctl(SMS_CRAMAddress + i);
	outb(Vdpdata, c);
}

void
SMS_setSpritePaletteColor(uchar i, uchar c)
{
	vdpctl(SMS_CRAMAddress + 0x10 + i);
	outb(Vdpdata, c);
}

void
SMS_setColor(uchar c)
{
	outb(Vdpdata, c);
}

void
SMS_loadBGPalette(void *p)
{
	vdpctl(SMS_CRAMAddress);
	vdpwrite(p, 16);
}

void
SMS_loadSpritePalette(void *p)
{
	vdpctl(SMS_CRAMAddress + 0x10);
	vdpwrite(p, 16);
}

static void
halfbright(uint a, uchar *p)
{
	uchar c[16];
	int i;

	for(i = 0; i < 16; i++)
		c[i] = p[i]>>1 & 0x15;
	vdpctl(a);
	vdpwrite(c, 16);
}

void
SMS_loadBGPaletteHalfBrightness(void *p)
{
	halfbright(SMS_CRAMAddress, p);
}

void
SMS_loadSpritePaletteHalfBrightness(void *p)
{
	halfbright(SMS_CRAMAddress + 0x10, p);
}

void
SMS_zeroBGPalette(void)
{
	vdpctl(SMS_CRAMAddress);
	vdpfill(0, 16);
}

void
SMS_zeroSpritePalette(void)
{
	vdpctl(SMS_CRAMAddress + 0x10);
	vdpfill(0, 16);
}

static void
smsadd(uint a, uchar *p, uint r, int sub)
{
	uchar c[16];
	int i;

	for(i = 0; i < 16; i++)
		c[i] = sub? colorsub(p[i], r, 0x3, 2): coloradd(p[i], r, 0x3, 2);
	vdpctl(a);
	vdpwrite(c, 16);
}

void
SMS_loadBGPaletteafterColorAddition(void *p, uchar r)
{
	smsadd(SMS_CRAMAddress, p, r, 0);
}

void
SMS_loadSpritePaletteafterColorAddition(void *p, uchar r)
{
	smsadd(SMS_CRAMAddress + 0x10, p, r, 0);
}

void
SMS_loadBGPaletteafterColorSubtraction(void *p, uchar r)
{
	smsadd(SMS_CRAMAddress, p, r, 1);
}

void
SMS_loadSpritePaletteafterColorSubtraction(void *p, uchar r)
{
	smsadd(SMS_CRAMAddress + 0x10, p, r, 1);
}

/* the game gear: 12 bit colours, two bytes each */
void
GG_setBGPaletteColor(uchar i, uint c)
{
	vdpctl(SMS_CRAMAddress + 2*i);
	vdpwrite(&c, 2);
}

void
GG_setSpritePaletteColor(uchar i, uint c)
{
	vdpctl(SMS_CRAMAddress + 0x20 + 2*i);
	vdpwrite(&c, 2);
}

void
GG_loadBGPalette(void *p)
{
	vdpctl(SMS_CRAMAddress);
	vdpwrite(p, 32);
}

void
GG_loadSpritePalette(void *p)
{
	vdpctl(SMS_CRAMAddress + 0x20);
	vdpwrite(p, 32);
}

static void
ggadd(uint a, uint *p, uint r, int sub)
{
	uint c[16];
	int i;

	for(i = 0; i < 16; i++)
		c[i] = sub? colorsub(p[i], r, 0xf, 4): coloradd(p[i], r, 0xf, 4);
	vdpctl(a);
	vdpwrite(c, 32);
}

void
GG_loadBGPaletteafterColorAddition(void *p, uint r)
{
	ggadd(SMS_CRAMAddress, p, r, 0);
}

void
GG_loadSpritePaletteafterColorAddition(void *p, uint r)
{
	ggadd(SMS_CRAMAddress + 0x20, p, r, 0);
}

void
GG_loadBGPaletteafterColorSubtraction(void *p, uint r)
{
	ggadd(SMS_CRAMAddress, p, r, 1);
}

void
GG_loadSpritePaletteafterColorSubtraction(void *p, uint r)
{
	ggadd(SMS_CRAMAddress + 0x20, p, r, 1);
}

#include <u.h>
#include <sms.h>
#include "dat.h"

void
SMS_setAddr(uint a)
{
	vdpctl(a);
}

void
SMS_setTile(uint t)
{
	vdpwrite(&t, 2);
}

uint
SMS_getTile(void)
{
	uint t;

	vdpread(&t, 2);
	return t;
}

void
SMS_VRAMmemcpy(uint dst, void *src, uint n)
{
	vdpctl(dst | SMS_VDPVRAMWrite);
	vdpwrite(src, n);
}

void
SMS_VRAMmemcpy_brief(uint dst, void *src, uchar n)
{
	vdpctl(dst | SMS_VDPVRAMWrite);
	vdpwrite(src, n);
}

void
SMS_VRAMmemset_f(uchar v, uint dst, uint n)
{
	vdpctl(dst | SMS_VDPVRAMWrite);
	vdpfill(v<<8 | v, n);
}

void
SMS_VRAMmemsetW(uint dst, uint v, uint n)
{
	vdpctl(dst | SMS_VDPVRAMWrite);
	vdpfill(v, n);
}

/* these write as fast as the vdp takes it in the vertical blank only */
void
UNSAFE_SMS_VRAMmemcpy32(uint dst, void *src)
{
	vdpctl(dst | SMS_VDPVRAMWrite);
	vdpouti(src, 32);
}

void
UNSAFE_SMS_VRAMmemcpy64(uint dst, void *src)
{
	vdpctl(dst | SMS_VDPVRAMWrite);
	vdpouti(src, 64);
}

void
UNSAFE_SMS_VRAMmemcpy128(uint dst, void *src)
{
	vdpctl(dst | SMS_VDPVRAMWrite);
	vdpouti(src, 128);
}

void
SMS_readVRAM(void *dst, uint src, uint n)
{
	vdpctl(src & 0x3fff);
	vdpread(dst, n);
}

/* w by h entries of the tile map */
void
SMS_loadTileMapAreaatAddr(uint dst, void *src, uchar w, uchar h)
{
	uchar *p;

	p = src;
	for(; h > 0; h--) {
		vdpctl(dst | SMS_VDPVRAMWrite);
		vdpwrite(p, 2*w);
		p += 2*w;
		dst += 64;
	}
}

void
SMS_saveTileMapArea(uchar x, uchar y, void *dst, uchar w, uchar h)
{
	uchar *p;
	uint src;

	p = dst;
	src = SMS_PNTAddress_READ + 64*y + 2*x;
	for(; h > 0; h--) {
		SMS_readVRAM(p, src, 2*w);
		p += 2*w;
		src += 64;
	}
}

/* h entries down a column of the tile map */
void
SMS_loadTileMapColumnatAddr(uint dst, void *src, uint h)
{
	uchar *p;

	p = src;
	for(; h > 0; h--) {
		vdpctl(dst | SMS_VDPVRAMWrite);
		vdpwrite(p, 2);
		p += 2;
		dst += 64;
	}
}

/* each bit of the source in colour c1 if set, c0 if not */
void
SMS_load1bppTiles(void *src, uint tile, uint n, uchar c0, uchar c1)
{
	uchar *s, b[4], k[4], x[4], c;

	/* plane i of a byte c is c&k[i] ^ x[i] */
	for(c = 0; c < 4; c++) {
		k[c] = (c0^c1)>>c & 1? 0xff: 0;
		x[c] = c0>>c & 1? 0xff: 0;
	}
	s = src;
	vdpctl(TILEtoADDR(tile));
	for(; n > 0; n--) {
		c = *s++;
		b[0] = c&k[0] ^ x[0];
		b[1] = c&k[1] ^ x[1];
		b[2] = c&k[2] ^ x[2];
		b[3] = c&k[3] ^ x[3];
		vdpwrite(b, 4);
	}
}

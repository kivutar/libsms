#include <u.h>
#include <sms.h>
#include "dat.h"

enum
{
	Yend	= 0xd0,	/* a y that ends the sprite table */
	Yoff	= 0xe0,	/* a y below the screen */
};

static uchar spy[Nsprite];
static uchar spxn[2*Nsprite];
static int nsprite;
static uchar spwidth = 8, spheight = 8, sptiles = 1;
static uchar clipx0, clipy0, clipx1, clipy1;
uchar MetaSpriteBaseTile;

void
smsclipinit(void)
{
	if(smsgg)
		SMS_setClippingWindow(48, 24, 207, 167);
	else
		SMS_setClippingWindow(0, 0, 255, 191);
}

void
SMS_setSpriteMode(uchar mode)
{
	if(mode & SPRITEMODE_TALL) {
		SMS_VDPturnOnFeature(VDPFEATURE_USETALLSPRITES);
		spheight = 16;
		sptiles = 2;
	} else {
		SMS_VDPturnOffFeature(VDPFEATURE_USETALLSPRITES);
		spheight = 8;
		sptiles = 1;
	}
	if(mode & SPRITEMODE_ZOOMED) {
		SMS_VDPturnOnFeature(VDPFEATURE_ZOOMSPRITES);
		spwidth = 16;
		spheight *= 2;
	} else {
		SMS_VDPturnOffFeature(VDPFEATURE_ZOOMSPRITES);
		spwidth = 8;
	}
}

void
SMS_initSprites(void)
{
	nsprite = 0;
}

void
SMS_finalizeSprites(void)
{
}

/* xn: x in the high byte, the tile in the low one */
schar
SMS_addSprite_f(uint y, uint xn)
{
	int i;

	if(nsprite >= Nsprite)
		return -1;
	if((uchar)y == Yend+1)
		return -2;
	i = nsprite++;
	spy[i] = y-1;
	spxn[2*i] = xn>>8;
	spxn[2*i+1] = xn;
	return i;
}

/* n sprites side by side; those past the right edge are left out */
static void
adjoin(uint y, uint xn, int n)
{
	int x;
	uchar *p, t;

	if(nsprite > Nsprite-n || (uchar)y == Yend+1)
		return;
	x = xn>>8;
	t = xn;
	p = &spxn[2*nsprite];
	for(; n > 0 && x <= 0xff; n--) {
		spy[nsprite++] = y-1;
		*p++ = x;
		*p++ = t;
		x += spwidth;
		t += sptiles;
	}
}

void
SMS_addTwoAdjoiningSprites_f(uint y, uint xn)
{
	adjoin(y, xn, 2);
}

void
SMS_addThreeAdjoiningSprites_f(uint y, uint xn)
{
	adjoin(y, xn, 3);
}

void
SMS_addFourAdjoiningSprites_f(uint y, uint xn)
{
	adjoin(y, xn, 4);
}

/*
 * a metasprite: signed dx, signed dy and a tile for each sprite,
 * up to METASPRITE_END; yx is the origin, y in the high byte.
 */
void
SMS_addMetaSprite_f(uint yx, void *ms)
{
	schar *p;
	int x, y;

	p = ms;
	while(nsprite < Nsprite && (uchar)*p != METASPRITE_END) {
		x = (int)(yx&0xff) + p[0];
		y = (yx>>8) - 1 + p[1] & 0xff;
		if(x >= 0 && x <= 0xff && (y < 191 || y >= 225)) {
			spy[nsprite] = y;
			spxn[2*nsprite] = x;
			spxn[2*nsprite+1] = MetaSpriteBaseTile + p[2];
			nsprite++;
		}
		p += 3;
	}
}

schar
SMS_reserveSprite(void)
{
	if(nsprite >= Nsprite)
		return -1;
	spy[nsprite] = Yoff;
	return nsprite++;
}

void
SMS_updateSpritePosition(schar s, uchar x, uchar y)
{
	if(y == Yend+1) {
		spy[(uchar)s] = Yoff;
		return;
	}
	spy[(uchar)s] = y-1;
	spxn[2*(uchar)s] = x;
}

void
SMS_updateSpriteImage(schar s, uchar tile)
{
	spxn[2*(uchar)s+1] = tile;
}

void
SMS_hideSprite(schar s)
{
	spy[(uchar)s] = Yoff;
}

void
SMS_setClippingWindow(uchar x0, uchar y0, uchar x1, uchar y1)
{
	clipx0 = x0;
	clipy0 = y0;
	clipx1 = x1;
	clipy1 = y1;
}

schar
SMS_addSpriteClipping(int x, int y, uchar tile)
{
	if(nsprite >= Nsprite
	|| x > (int)clipx1 || x < (int)clipx0 - (int)spwidth || x < 0
	|| y > (int)clipy1 || y < (int)clipy0 - (int)spheight || y-1 == Yend)
		return -1;
	spy[nsprite] = y-1;
	spxn[2*nsprite] = x;
	spxn[2*nsprite+1] = tile;
	return nsprite++;
}

void
SMS_copySpritestoSAT(void)
{
	uchar end;

	vdpctl(SMS_SATAddress);
	vdpwrite(spy, nsprite);
	if(nsprite < Nsprite) {
		end = Yend;
		vdpwrite(&end, 1);
	}
	vdpctl(SMS_SATAddress + 128);
	vdpwrite(spxn, 2*nsprite);
}

/* the same, for the vertical blank only */
void
UNSAFE_SMS_copySpritestoSAT(void)
{
	uchar end;

	vdpctl(SMS_SATAddress);
	vdpouti(spy, nsprite);
	if(nsprite < Nsprite) {
		end = Yend;
		vdpouti(&end, 1);
	}
	vdpctl(SMS_SATAddress + 128);
	vdpouti(spxn, 2*nsprite);
}

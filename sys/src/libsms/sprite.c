#include <u.h>
#include <sms.h>
#include "dat.h"

enum
{
	Yend	= 0xd0,	/* a y that ends the sprite table */
	Yoff	= 0xe0,	/* a y below the screen */
};

uchar smsspy[Nsprite];
uchar smsspxn[2*Nsprite];
uchar smsnsprite;
uchar smsspwidth = 8, smssptiles = 1;
static uchar spheight = 8;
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
		smssptiles = 2;
	} else {
		SMS_VDPturnOffFeature(VDPFEATURE_USETALLSPRITES);
		spheight = 8;
		smssptiles = 1;
	}
	if(mode & SPRITEMODE_ZOOMED) {
		SMS_VDPturnOnFeature(VDPFEATURE_ZOOMSPRITES);
		smsspwidth = 16;
		spheight *= 2;
	} else {
		SMS_VDPturnOffFeature(VDPFEATURE_ZOOMSPRITES);
		smsspwidth = 8;
	}
}

void
SMS_initSprites(void)
{
	smsnsprite = 0;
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

	if(smsnsprite >= Nsprite)
		return -1;
	if((uchar)y == Yend+1)
		return -2;
	i = smsnsprite++;
	smsspy[i] = y-1;
	smsspxn[2*i] = xn>>8;
	smsspxn[2*i+1] = xn;
	return i;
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
	while(smsnsprite < Nsprite && (uchar)*p != METASPRITE_END) {
		x = (int)(yx&0xff) + p[0];
		y = (yx>>8) - 1 + p[1] & 0xff;
		if(x >= 0 && x <= 0xff && (y < 191 || y >= 225)) {
			smsspy[smsnsprite] = y;
			smsspxn[2*smsnsprite] = x;
			smsspxn[2*smsnsprite+1] = MetaSpriteBaseTile + p[2];
			smsnsprite++;
		}
		p += 3;
	}
}

schar
SMS_reserveSprite(void)
{
	if(smsnsprite >= Nsprite)
		return -1;
	smsspy[smsnsprite] = Yoff;
	return smsnsprite++;
}

void
SMS_updateSpritePosition(schar s, uchar x, uchar y)
{
	if(y == Yend+1) {
		smsspy[(uchar)s] = Yoff;
		return;
	}
	smsspy[(uchar)s] = y-1;
	smsspxn[2*(uchar)s] = x;
}

void
SMS_updateSpriteImage(schar s, uchar tile)
{
	smsspxn[2*(uchar)s+1] = tile;
}

void
SMS_hideSprite(schar s)
{
	smsspy[(uchar)s] = Yoff;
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
	if(smsnsprite >= Nsprite
	|| x > (int)clipx1 || x < (int)clipx0 - (int)smsspwidth || x < 0
	|| y > (int)clipy1 || y < (int)clipy0 - (int)spheight || y-1 == Yend)
		return -1;
	smsspy[smsnsprite] = y-1;
	smsspxn[2*smsnsprite] = x;
	smsspxn[2*smsnsprite+1] = tile;
	return smsnsprite++;
}

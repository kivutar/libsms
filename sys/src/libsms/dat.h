enum
{
	Vdpdata	= 0xbe,
	Vdpstat	= 0xbf,
	Vcount	= 0x7e,
	Hcount	= 0x7f,
	Padlo	= 0xdc,
	Padhi	= 0xdd,
	Padctl	= 0x3f,
	Ggstart	= 0x00,

	Nsprite	= 64,
};

extern	int	smsgg;		/* a game gear rom */

/* sms.c, and smsframe in start.s */
extern	int	smsvblank;
extern	uint	smskeys, smsokeys;
extern	int	smsmdpad;
extern	void	(*smsframeintr)(void);
void	smsmdframe(void);

/* sprite.c, and sat.s */
extern	uchar	smsspy[], smsspxn[];
extern	uchar	smsnsprite, smsspwidth, smssptiles;

void	vdpregw(int, int);
void	smsclipinit(void);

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

void	vdpregw(int, int);
void	smsclipinit(void);

; rtgmode_data.s - the variables of rtgmode.s (MIT, see ../LICENSE). INCLUDE in a data section.
	CNOP	0,4
RmGfx:		DC.L	0
RmP96:		DC.L	0
RmAsl:		DC.L	0
RmFmts:		DC.L	0
RmFmtSz:	DC.W	8
RmMinW:		DC.W	320
RmMinH:		DC.W	200
RmMaxW:		DC.W	2048
RmMaxH:		DC.W	2048
	CNOP	0,4
RmSmTags:	DC.L	$80080000+2,0		; ASLSM_Window
		DC.L	$80080000+43,0		; ASLSM_SleepWindow
		DC.L	$80080000+1,0		; ASLSM_TitleText
		DC.L	$80080000+100,0		; ASLSM_InitialDisplayID
		DC.L	$80080000+122,RmHook	; ASLSM_FilterFunc
		DC.L	0,0
RmHook:		DC.L	0,0,RmFilter,0,0	; struct Hook: MinNode, h_Entry, h_SubEntry, h_Data

# Sound

## Paula output paths and the AUD0 interrupt storm on NTSC

*Reading notes (Arnold).* Arnold's sound is the Amstrad's AY-3-8912 sound chip (the PSG) mixed in the core, then converted to Paula samples. The core makes one block of 444 samples per CPC frame (about 22.2 kHz at 50 frames a second), so the frame rate and the sound rate are locked together.

### Two ways of feeding Paula, and what the display decides

Arnold feeds Paula in one of two ways, chosen when the display opens:

- **50 Hz display (PAL).** The emulation runs one CPC frame per vertical blank. A VBlank server feeds Paula with period 160 (a PAL crystal makes 444 samples last 20.03 ms).
- **Any other display (NTSC, forced 60 Hz).** The game speed "50 Hz (correct)" is paced by `timer.device` instead: each frame is due one sound block after the last, and `ChangeScreenBuffer` shows it at the next VBlank, so one frame in five is shown twice. Paula is fed by channel 0's own block interrupt (`INTB_AUD0`, set with `SetIntVector` and restored on close). The period comes from the machine's real clock, 5 x `ex_EClockFrequency`: 160 on a PAL machine (20029 microseconds a frame), 161 on an NTSC crystal (19970 microseconds). The frame time is set to exactly one block, so sound and emulation never drift apart. A "display speed" setting keeps one frame per VBlank (59.8 frames a second on NTSC) for people who prefer smooth scrolling to correct speed.

### With the audio DMA off, an enabled AUD0 interrupt does not stop

**Problem.** After playing a game on an NTSC display, pressing Help to open the menu gave a sheared, half-drawn menu, and in WinUAE the program dropped to 15.9 frames a second. PAL was never affected, because on 50 Hz Paula is fed from the VBlank, not from the AUD0 interrupt.

**Before** (`amiga_sys.c`, `Sys_AudioPause`, before commit eed6af8): switch the audio DMA off and leave `INTENA` for AUD0 on.

**After** (commit eed6af8):

    /* Sys_AudioPause: the interrupt goes off with the DMA */
    if (aud_mode) custom.intena = INTF_AUD0;     /* disable */
    if (aud_mode) custom.intreq = INTF_AUD0;     /* clear a pending request */
    ...
    /* Sys_AudioQueue, when the DMA starts again */
    if (aud_mode) custom.intreq = INTF_AUD0;
    if (aud_mode) custom.intena = INTF_SETCLR | INTF_AUD0;

*Source: Arnold-m68k 1.0, `arnold/src/amiga/amiga_sys.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** With the DMA off, Paula drops to manual mode and raises AUD0 every sample period once the handler has cleared the request. That is about 22,000 level-4 interrupts a second for as long as the menu is up, and they hold off the level-3 VBlank work of graphics.library and Intuition.

**Evidence.** A counter in the handler (`Sys_AudioIrqs`, logged when the menu opens and when an item is chosen): before, 880 on entering the menu and 70,096 when Continue was pressed. After: 251 and 251. The menu then draws completely at 59 frames a second. WinUAE never showed the shear itself; the storm is the NTSC-only difference that it did show. On the A1200 the storm also goes through Emu68's interrupt handling.

**Look up.** Commit eed6af8; `Sys_AudioPause`, `Sys_AudioQueue`; `DISPLAY-UI.md`; the `HELPAFTER=n` test argument presses Help after n frames. AmiMSX restores INTENA, INTREQ, DMACON and the vectors before its menu runs, which avoids the same trap (chapter 02, "Leaving the machine as you found it").

## AY band-limited rendering: averaging vs point sampling

### Square waves must be averaged over each output sample, not sampled at one point

**Problem.** Players found Arnold's sound harsh, most on the Plus games with bright music (Sonic GX, Burnin' Rubber, Ghouls'n Ghosts GX, Puzzle Bobble), less on a plain 6128 game (Pinball Dreams). There was a fizz between the notes.

**Before** (`psgplay.c`, Arnold-m68k 0.8): the PSG was evaluated once per 22.24 kHz output sample, at a single instant, so every square wave was point-sampled. Harmonics above 11 kHz folded back into the audible band.

**After** (`psgplay.c`, `audioevent.c`, commit 3756b22, switch `NO_SNDAA`): each output sample is the time-weighted average of the PSG over its 45 microseconds. Each tone tracks the share of the span it is high; a register write splits the sample at its own time:

    /* AudioEvent_TraverseAudioEventsAndBuildSampleData */
    if (Fe > SpanPos) {                       /* an event inside this sample */
        Sp = Fe - SpanPos;
        L = PSG_RenderSpan(Sp, &R);           /* render up to the event ... */
        AccL += L * Sp;  AccR += R * Sp;      /* ... weighted by its length */
        SpanPos = Fe;
    }
    /* PSG_ToneSpan: high time over a span = whole half-periods plus the
       partial first and last ones, as a fraction 0..32768 */

*Source: Arnold-m68k 1.0, `arnold/src/cpc/audioevent.c`, `psgplay.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** A square wave has harmonics without limit. Taking one point per sample aliases them; averaging over the sample is a box filter, the most a 22 kHz sample can do without changing the rate. Register writes must land at their own time inside the sample, or a volume register written at the line rate (Puzzle Bobble writes R9 every scan line, 15.6 kHz) jitters. None of this was "lost writes": we checked, and every write is applied in its own 45 microsecond sample.

**Evidence** (headless WAV through the Amiga conversion; level of the 8 to 11 kHz band relative to the 200 to 2000 Hz band, dB; the reference is a box-averaged render of the same register writes):

| title | 0.8 | after | reference |
|---|---|---|---|
| Sonic GX title | -16.1 | -21.7 | -21.7 |
| Pinball Dreams | -13.4 | -17.4 | -17.7 |
| Ghouls'n Ghosts GX | -14.1 | -18.0 | -18.2 |
| Burnin' Rubber | -10.1 | -12.5 | -12.6 |
| Puzzle Bobble | -14.1 | -15.8 | -15.7 |

Every band of every title is within about 0.3 dB of the reference. The spectral floor (the 10th percentile of the 3 to 10 kHz bins, "noise between the notes") of the Sonic title fell from -45.6 to -51.8 dB. Cost: on x86 the sound code went from 0.03 to 0.05 s of a 1.0 s run; on the A1200 the core time was 12.60 and 12.42 ms against 12.69 and 12.34 ms, within noise.

**Look up.** Commit 3756b22; `SOUNDQ.md`; `NO_SNDAA`. The 8-bit Paula output and the 16-bit values before conversion agree within 0.1 dB in every band, so 14-bit output was not needed.

## Envelopes, noise rate, volume tables and 16-to-8 clipping

### A lookup table indexed past its end read another variable (crackle)

**Problem.** Loud chords crackled on the Amiga (Ghouls'n Ghosts GX, Puzzle Bobble and Pinball Dreams), and the recordings made with the headless test host did not show the same data.

**Before** (`audioevent.c`, `AudioEvent_ConvertToOutputFormat_16BitStereo`, Arnold-m68k 0.8):

    pDestAudioPtr[0] = VolumeLookup16Bit[PSG_LeftVolume];   /* 32 entries */

but `PSG_LeftVolume` is the mixed byte, 4 to 252.

**After** (commit 3756b22, switch `NO_SNDLUT_FIX`):

    /* linear for every value: byte << 7, plus the 7-bit fraction left by the
       sub-sample render in the spare bytes 2 and 3 (0..32383) */
    pDestAudioPtr[0] = (unsigned short)((PSG_LeftVolume << 7) | (pSrcAudioPtr[-2] & 0x7f));

*Source: Arnold-m68k 1.0, `arnold/src/cpc/audioevent.c` (GPL-2.0, derived from Kevin Thacker's Arnold).*

**Why.** On the Amiga build the next table in memory (`Digiblaster_Lookup16Bit`, which is linear) happened to follow, so indices of 32 and above played correctly by luck. Indices below 32 (two loud channels on one side, both low at the same moment) gave `i << 10`, so the loudest negative peaks became large positive spikes. On x86 the same read hit other variables, so the earlier headless recordings were not what the Amiga played.

**Evidence.** Share of samples hit: Ghouls'n Ghosts 2.30%, Puzzle Bobble 0.29%, Pinball Dreams 0.24%, Sonic GX and Burnin' Rubber 0. Signal to error of the Amiga mapping against the intended linear one: 4.7, 9.7 and 11.1 dB for the first three.

**Look up.** Commit 3756b22; an indexed table needs a bounds check or an assertion in the test host. A related find from the Paula dump: the first audio block was uninitialised memory (`SamplesToGenerate` still 0 at the first conversion; WinUAE showed 0xDEDE), a click at start (commit 2d2e90c).

### The hardware envelope: wrong patterns, wrong rate

**Problem.** Ghouls'n Ghosts GX uses envelope shapes 8 and 15 with envelope periods 2 to 53 for buzz bass and drums. The bass was an octave high, and the drums did not decay.

**Before** (`psgplay.c`, 0.8):

    pEnvelope = &EnvelopePatterns[EnvelopeTimes16 + (EnvelopeTimes16<<1)];   /* shape x 48 */
    EnvelopeUpdate.FixedPoint.L = Update.FixedPoint.L/Period;                /* tone rate */

The table has 32-byte patterns, so shapes 8 to 15 used the wrong pattern and 11 to 15 read past its end. The decay table was overwritten with the attack values, so a falling ramp played as a rising one. One-shot and hold shapes restarted every 32 steps. The steps ran at the tone toggle rate, 125000/EP.

**After** (commit 3756b22, switch `NO_SNDENV_FIX`):

    pEnvelope = (char *)&EnvelopePatterns[EnvelopeTimes16<<1];   /* 32 bytes a shape */
    EnvelopeUpdate.FixedPoint.L = Update.FixedPoint.L/(Period<<1);   /* 1 MHz / (16 EP) */
    if (PositionInEnvelope > 31 && !EnvelopeRepeats) PositionInEnvelope = 31;

Patterns are rebuilt from the datasheet: 16 steps of the first ramp, then 16 steps of "level 0", the hold level, the same ramp or the reverse ramp, by the continue, attack, alternate and hold bits.

**Why.** The AY steps its envelope at 1 MHz / (16 x EP), half the rate at which a tone toggles (1 MHz / (8 x TP)). Using the toggle rate made every envelope sound an octave high.

**Evidence.** The envelope and noise were checked by the band comparison (next section), not by ear: after the fixes every band of the Ghouls'n Ghosts GX recording is within 0.2 dB of the reference render (-18.0 against -18.2 dB at 8 to 11 kHz).

### Noise rate, levels and the DC offset

- **Noise ran twice as fast.** It advanced at 125000/NP, and only when an odd number of periods fell in a sample. The AY clocks it at 1 MHz / (16 NP). Fix: `Update/(Period<<1)`, one shift per period, averaged over the sample (switch `NO_SNDNOISE_FIX`). The noise average also had a 32-bit overflow at a noise period of 1 (`High << 15` with values up to 2^18); x86's 64-bit `long` hid it, and the Paula dump found it (commit 953d09e).
- **Levels.** The 16 volume levels were the AY curve times 31, rounded to integers, so levels 0 to 2 and 3 to 5 were equal. Burnin' Rubber writes volume values 3, 5, 12, 13 at the line rate: 22 dB signal to quantisation noise with that table, 44 dB with amplitudes 0 to 124 (`NO_SNDLEVELS`).
- **Bipolar output.** A tone swung plus and minus its level around the middle, which made tones 6 dB louder than volume-register ("digi") sound compared with the real chip. The AY output is 0 or the level; the host removes the DC offset with a one-pole filter at about 14 Hz, like the CPC's output capacitor (`NO_SNDUNIPOLAR`).

**Look up.** Commits 3756b22, 953d09e, 2d2e90c; `SOUNDQ.md`; switches `NO_SNDENV_FIX`, `NO_SNDNOISE_FIX`, `NO_SNDLEVELS`, `NO_SNDUNIPOLAR`.

## Comparing WAV output with the reference emulator

**Problem.** "It sounds harsh" is not a measurement. We needed numbers that say which fault, and a way to know when it was fixed.

**Method.**
1. The headless host (chapter 06) records each title three ways from the same run: a WAV through the Amiga's own conversion, the core's raw mixed bytes before the 16-bit conversion, and a trace of every PSG register write with its time (`SOUNDQ_TRACE`, analysis only).
2. A small C program renders the trace as a reference AY: at the chip's own 125 kHz clock, with the datasheet's envelope and noise rates and a published AY DAC curve, then band-limited and resampled to the output rate in Python.
3. The reference render was itself checked against the reference emulator on the same passages with no input (Sonic title, bands 2 to 5, 5 to 8 and 8 to 11 kHz: -11.1, -17.2, -22.0 dB against -11.6, -18.4, -22.6; Puzzle Bobble -2.5, -10.3, -11.8 against -3.0, -9.4, -10.4). A reference you have not validated only moves the argument.
4. Compare band levels relative to the 200 to 2000 Hz band, plus the spectral floor (10th percentile of the 3 to 10 kHz bins). Differences of 0.3 dB or less per band are noise; the faults above were 1.5 to 6 dB.
5. Run the same register trace through the old and the new code and compare. With all the sound switches defined the core's mixed output was byte-identical to the previous version on two games, so the old behaviour stays reproducible.

**Closing the loop on the real output path.** A WinUAE build with a Paula dump (`SOUNDQ_DUMP`, off in normal builds) recorded what the Amiga build really sent to Paula and compared it with the headless WAV. First run: 95% equal, which found two Amiga-only bugs (the 32-bit overflow and the uninitialised first block, above). After the fixes the 8-bit Paula data and the 16-bit core data were **100.0% identical** to the headless recording. After that the headless WAV is a trustworthy stand-in for the Amiga's output, and listening on the A1200 is only a final check.

**Traps.** (1) Compare rendering paths, not just data: the headless host's `long` is 64 bits and the Amiga's is 32. (2) Use no-input passages for comparisons against another emulator, because game state diverges as soon as input differs. (3) The reference emulator applies register writes in 8 microsecond steps, coarser than ours; that explained a 2.8 dB difference in one band of one fast passage, so know your reference's own limits before chasing the last decibel.

**Look up.** `SOUNDQ.md`; the `tools/soundq` scripts (trace, reference render, band analysis) in the development repository.

## FM synthesis on a fast CPU (MSX-Music)

### Wavetables locked to the video frame, and only where the CPU has room

**Problem.** Many MSX games play their music on the MSX-Music chip (the YM2413 FM synthesizer, nine voices). AmiMSX 3.1 let a game find the chip only if the user chose a sound-chip setting the menu did not offer, and its "FM-Pack v0.1" played four of the nine voices as a fixed waveform on the four Paula channels, with no instruments and no envelopes. Games that use FM for their music were silent or played a thin PSG fallback.

**What a game asks of the chip** (a reference-emulator log of Lilly's Saga, 20 s of play): 5.6 register writes a frame on average and 26 at most. Mostly frequency and key-on/off writes (about 1,900 and 2,300 in 20 s), instrument and volume set rarely. It uses all nine voices and the custom instrument (registers 0 to 7), so the 68k side must be able to rebuild an instrument when a game writes them. No rhythm mode.

**Before** (design option 1 in `Docs/sound_fm_moonsound.md`, and the 3.1 routine `TocaFMPak`). One Paula channel per FM voice, with pitch and volume from the chip's registers. It costs almost nothing, but Paula has four channels and the PSG drives three of them, so nine voices cannot fit and the PSG would have to give up channels mid-game.

**After** (`AmiMSX_FM_v4.asm`, AmiMSX 4.0):

```
; Each instrument is 8 one-cycle tables (256 signed bytes, one per modulator
; level), made with the chip's log-sine/exp method; envelopes run once a
; frame; the 9 voices are mixed into words and written as bytes to Paula
; channel 3. The PSG keeps channels 0-2 (its noise channel is given up).
...
; Paula output is locked to the frame (313 lines x 227 colour clocks PAL):
; N = 227 samples a frame at period 313, or 313 at period 227 (FMXFast);
; a 60 Hz (NTSC) display has 262 lines and N follows (FMXSetN). The
; DMA loops over a 2N-byte buffer; FMXFrame (from Emula1Frame, just after the
; wait for the Amiga frame) fills the half that plays in the next frame.
...
FMXInit:
	MOVE.L	$4.W,A0			; 68040/68060 (PiStorm's Emu68 says so)
	MOVE.W	$128(A0),D0		; or 'Smooth display (fast CPUs)' on (the
	AND.W	#$88,D0			; PiStorm preset; a BigMig's TG68K core
	SNE	FMXFast			; reports a 68020): 15.6 kHz.
	TST.B	PrefDbuf
	BEQ.S	FMXInFs
	ST	FMXFast
```

*Source: AmiMSX 4.0, AmiMSX_FM_v4.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

**Why this design.**
- **Wavetables, not operator-by-operator FM.** The chip's two-operator voice is reduced to a table lookup per sample: eight pre-made one-cycle tables per instrument (one per modulator level), a 32-bit phase accumulator per voice, and a gain from a 64-step table of 0.75 dB. About 8 instructions per voice per sample. Envelopes run once per video frame. The model leaves out the vibrato and tremolo flags, rhythm mode and the modulator's envelope inside a frame. The custom instrument is rebuilt on the 68k when a game writes registers 0 to 7.
- **Output locked to the frame.** The number of samples per frame, N, is chosen so that N samples last exactly one display frame (227 or 313 at 50 Hz; the code measures the line count at a resync, so a 60 Hz display gets 262 lines). If N drifts from the frame length, the half of the buffer being written drifts into the half playing and clicks every few frames; this happened in Lilly's Saga at 60 Hz on BigMig before N followed the display.
- **A ring, not a double buffer.** Paula's channel 3 interrupt takes the next block from a ring of 8, which the emulation keeps two frames ahead. A late frame or two no longer runs the ring dry (a block repeats instead of a jump).
- **The rate follows the CPU.** 15.6 kHz on a 68040/060 or with Smooth display on, about 11 kHz otherwise.
- **A lite mode** mixes only the four loudest voices (a key-on counts as loudest), for roughly half the cost.

**Policy: where it runs.** FM is on only in the PiStorm preset (`tools/make_presets.py`: sound chip "PSG+FM", frequency "From VDP", audio filter on, Smooth display on). The 68030 preset keeps the PSG, because the 68030 has no time to spare. Smooth display (a double-buffered SCREEN 4 display) switches itself off for a game that writes the FM ports, until the next Power ON or Reset:

```
OUT7D:
	ST	FmUsed			; (4.0) The game plays MSX-Music: Smooth
					; display off (its late frames slowed
					; the music: Lilly's Saga, Bombaman).
```

*Source: AmiMSX 4.0, AmiMSX_Main_v3.1.asm (freeware by Juan Antonio Gómez Gálvez; 4.x changes; used with permission).*

With Smooth display, a late render cost a whole Amiga frame of emulated time, so the game's vertical-blank music ticked once in two Amiga frames and slowed down. Without it, a late frame is made up at once and the tempo holds. (A later change made Smooth display drop a late picture instead of repeating it, which removed the cost for PSG and SCC games too.)

**Evidence.**
- The 68k engine matches its PC model (`tools/fm_synth.py`, which is the spec): Lilly's Saga, 60 s on the 060 configuration, 2,953 frames, identical except 3 frames in which a few samples differ by 1 (the custom instrument was rebuilt in place while an old note faded; the model keeps a copy).
- Against the reference emulator (MSX-Music only, PSG muted): chroma correlation of the notes 0.94 to 0.97 (median), loudness-envelope correlation 0.88. At 11 kHz the highs are 23% duller (brightness 0.77), the 5.5 kHz ceiling. The FM to PSG balance is within 1.4 dB. The PSG itself was changed from linear to 3 dB a step to match the YM2149.
- Cost in Lilly's Saga gameplay (profiling build):

| CPU | FM time per frame | Game speed without FM / with FM |
|---|---|---|
| 68060 | 17 to 18 lines (about 6%) | 100% / 100% |
| 68030/50 | 23 to 25 lines (about 8%) | 86 to 89% / 80 to 83% |

Lilly's Saga already ran below full speed on a 68020 A1200 (42 to 50%) and 68030 (86 to 89%) without FM, which is why FM is a fast-CPU feature.

**Look up.** `AmiMSX_FM_v4.asm` (`FMXInit`, `FMXFrame`, `FMXSetN`, `FMXAud`); `Docs/sound_fm_moonsound.md` (options and measurements); `tools/fm_synth.py`, `tools/fmx_check.py` (replays logged register writes through the model), `tools/fm_compare.py`; build switch `FMXREC` (logs every register write and output byte).

## Six channels on four Paula voices (AmiPCEngine)

*AmiPCEngine.* The PC Engine's sound chip has six channels. Each plays a 32-sample wave of the game's own, channels 5 and 6 can play noise, and any channel can be driven sample by sample (DDA), which is how games play voices and drums. The design here does almost nothing per sample: once per Amiga vblank each Paula voice gets its pointer, length, period and volume, and the game's waves play from chip RAM. Paula voices are hard left or right. Commits and `docs/agent_notes/` in this section belong to the AmiPCEngine development repository.

Nothing here could be heard on the PC: WinUAE's WAV output is a GUI feature, and the reference emulator's scripting has no WAV recording. So the proof is in logs and renders, and the verdict on sound still comes from a tester's ears.

### Pick the four loudest channels each vblank instead of mixing

**Problem.** The original `PSG.asm` was a stub: four voices for channels 0-3, one fixed square wave, frequency and volume only. Games use all six channels.

**After** (`src/PSG.asm`, `PSGAllocate`, commit 378a9f9, switch `NO_PSG6`): score each channel by its Paula volume, and give a voice's current owner a bonus, so that near-equal channels do not swap every frame.

	.score:	BSR	PSGChScore
		MOVE.W	D1,(PSGScore.L,D6.W*2)
		MOVE.B	D2,(PSGPan.L,D6.W)
		...
		MOVEQ	#3,D0			; voice owners get the bonus
	.bonus:	MOVEQ	#0,D1
		MOVE.B	(PSGVoiceOwner.L,D0.W),D1
		BMI.S	.nob
		TST.W	(PSGScore.L,D1.W*2)
		BEQ.S	.nob
		ADDQ.W	#6,(PSGScore.L,D1.W*2)
	.nob:	DBF	D0,.bonus

*Source: AmiPCEngine 1.1, src/PSG.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** Mixing two channels into one voice is per-sample work on the 68k (about 300 samples x 2 voices a frame), with a buffer locked to real time. It adds aliasing and latency to every channel. Selection is about 1500 cycles a vblank on a 68030 and keeps each played channel at its exact pitch from its own 32-byte loop, and what gets dropped is the games' quietest channels. A channel that gains a voice takes a free one on its side when its balance leans one way. Loops are at most about a frame long, so a voice changes channel within a frame without restarting DMA.

**Evidence.** R-Type (Run at 600, 1500 frames), by a log with one line per frame from the emulator and the same line from a script on the reference emulator: all six channels' registers and wave checksums equal for frames 601-1250 at a steady lag, and a checker that recomputes each voice from the registers passes 1499 of 1499 frames. Tone pitch against the registers: median error 0.09%. Six channels were playable in 425 of the 1500 frames, and voices changed owner only 23 times. Cost: within the run-to-run spread on the 68030 config, so below about 2%.

**The limit.** Bonk's Revenge plays 5 or 6 channels, and its chord (amplitude 21-25) outranks its bass (20), so the bass mostly drops out. A tester called the sound "off". A switch that lifts low tones in the score exists (`NO_PSGBASS=0`, off by default). The log can show who gets a voice, not which sounds better, so that is left to ears. Tried by ear on the real machine, it was liked less than the default, so it stays off.

**Look up.** Commit 378a9f9; `tools/mesen_psg.lua`, `psgcmp.py`, `psglag.py`, `psgcheck.py`; test switch `PSGLog`; notes `docs/agent_notes/psg.md`.

### Drums 100 ms late: a voice that was never given a period

**Problem.** A tester on the A1200: sound good apart from the sampled parts, and Soldier Blade's drums "off". Up to then samples had only been checked by counting writes against the reference.

**Before** (`src/PSG.asm`, `InitPSG`): pointer, length and volume are set; the period is left as it was.

**After** (commit 3ddc3f9, switch `NO_DDAQUEUE`):

	MOVE.W	#124,$A6(A6)	; period: the 2-byte silent loop ends at once (left unset, WinUAE took 47 frames)
	MOVE.W	#124,$B6(A6)
	MOVE.W	#124,$C6(A6)
	MOVE.W	#124,$D6(A6)

and a busy stream outranks any tone for its voice:

	BSR	PSGDdaBusy
	BEQ.S	.nobusy
	MOVEQ	#100,D1			; a DDA stream with samples to play: above any tone

*Source: AmiPCEngine 1.1, src/PSG.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** A dump of every queued and played buffer showed the chain. Voice 0 had never played, so the first buffer waited 47 frames in WinUAE for the old loop to end, 42 frames were dropped with the queue full, and the queue then stayed 4 to 6 deep. Each drum chunk ended with the game turning the channel into a tone. The voice was stopped at once with 3 buffers still queued, and those stale buffers played first at the next chunk. So the end of each drum pattern was replayed at the start of the next, about 100 ms behind the music. The fix sets the period at start-up, lets a stream play out its queue, keeps only the newest 2 buffers at a start, carries the volume with each buffer, and drops the oldest when 4 or more wait.

**The listening loop.** To hear this without a WAV from the reference, a script logs every sound write there with its master clock, and a Python model renders that log by zero-order hold. A test switch (`DdaDump`) writes every buffer event from our side, and the model replays them through a simple Paula at their periods. Both come out as WAV files, also as a stereo file with the reference on the left and ours on the right.

**Evidence.** Soldier Blade: latency from buffer queued to buffer played 5-7 frames (up to 12 and 49) down to 2-3 frames, no dropped frames, first start 3 lines instead of 47 frames. Against the reference in 0.25 s windows: delay 120 ms to 52 ms, correlation median 0.52 to 0.80, best windows 0.99. A tester on the A1200 then called the drums right.

**Look up.** Commit 3ddc3f9; test switches `DdaDump`, `DdaStat` (a health line in the result file); `tools/mesen_dda.lua`, `pcmcmp.py`, `pcmwin.py`; notes `docs/agent_notes/pcm.md`.

### Samples written by a timer belong on the timer's grid, not the line grid

**Problem.** Sampled sound was noisy at 1-3 kHz. Parodius and Soldier Blade write one sample per timer interrupt, every 4.5 and 2.25 lines, but the capture held one sample per line. Our timer interrupt is taken at a line end, so the spacing came out as 4 and 5 lines, or 2, 2, 2 and 3, which adds a pattern tone (1748 Hz in Soldier Blade).

**After** (`src/PSG.asm`, commit eb68d5a, switch `NO_DDATICK`): each sample is filed by timer tick as well as by line. A frame is played from the tick buffer if no tick had two writes and at least 7/8 of the ticks have one, at a period worked out from the timer:

	MOVE.W	#610,PSGTkPer		; PAL screen: 313 x 227.5 / 116.9 ticks = 609.3
	...
	MOVE.W	#513,PSGTkPer		; 512 per tick = a 263-line frame per 116.9 ticks; 0.2% long

*Source: AmiPCEngine 1.1, src/PSG.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** The written values were already right. The error was when they played, and a simulation of only the line grid on the reference's own writes gave the same figures, which proved it. The period is meant to be 0.2% long, so the queue fills rather than runs dry; on a PAL screen it is in fact 0.36% long, because the comment's 227.5 colour clocks a line is NTSC's average and a PAL line is 227 (313 x 227 / 116.9 = 607.8, so 609 would be 0.2% long). The queue still fills, and only the drops come a little more often; with 3 or more buffers waiting, 2 samples are left off. Streams that are not timer-driven (Moto Roader II's bursts) stay on the line grid.

**Evidence.** Parodius "1 PLAYER" against the reference, signal-to-noise ratio in dB:

| capture | under 1 kHz | 1-3 kHz | 3-8 kHz | overall |
|---|---|---|---|---|
| by line | 35.3 | 10.5 | 6.8 | 22.4 |
| by tick | 37.5 | 18.8 | 10.9 | 26.6 |
| model: the reference's writes on a line grid | 34.1 | 10.1 | 5.8 | 21.9 |

The tick buffers hold the reference's write sequence, identical apart from the frame edge. Of the buffers queued, 1143 of 1288 went by tick in Soldier Blade and 241 of 246 in Parodius. Cost on the heaviest DDA title, 68030/50: 1135 to 1148 vblanks for 600 frames (+1.1%).

**Look up.** Commit eb68d5a; `PSGTickPut`; `tools/pcmseq.py`; notes `docs/agent_notes/pcm.md`, step 3.

### A software mix that measured well and sounded worse

**Problem.** With six channels on four voices, the quietest two are dropped each frame. The obvious answer on a fast machine is to mix all six in software and play the result through Paula.

**Tried.** On the RTG path of a PiStorm A1200, with the OS frozen: all six channels, noise and DDA samples mixed once a frame at 22 kHz, nearest sample from the 32-sample waves, 16-bit inside and 14-bit out on all four voices, with a ring and rate feedback.

**Evidence.** It was cheap: +1.7% of a frame on average across eight titles, +3.3% at worst, against an estimate of +7 to 11%. No underruns in 22 runs. Pitch and level matched a model of the chip. PC renders of the mix sounded, if anything, slightly more detailed.

**Result.** On the real machine, played A/B against the four hardware voices through the same amp, it sounded worse, so it was left out of the build. We did not establish why. Hardware voices play each wave at its own rate and don't resample it; a mix at a fixed rate does, but that is a guess, not a finding.

**Why it's here.** Good figures only say a thing is affordable. The numbers, the model and the PC render all agreed, and none of them was the test that counted. Build the smallest version behind a switch, and put it in front of someone's ears on the real output chain before deciding anything that depends on it.

**Look up.** AmiPCEngine branch `mix`, tag `mix-rtg`, not in any release; notes `docs/agent_notes/mix.md`.

## One software mix for PSG and FM, chosen at power on (AmiMSX)

AmiMSX 4.7 can play the PSG in software and mix it with the FM synthesis into one 14-bit stream per side (two Paula voices each), instead of giving the PSG channels and the FM their own voices. The player picks Classic (the old voice layout), Mono or Stereo. It costs CPU time, so it is a choice, with the default set by the CPU: Mono on a fast machine, Classic otherwise.

**Evidence for the mix.** The software PSG follows a Python model of the chip; a check build records the 68k output, which matches the model bit for bit (Lilly's Saga mono and stereo, R-Type with FM). Both were compared with captures from openMSX. Cost in Lilly's Saga gameplay, beam lines a frame for the sound: 68030 24 lines before, 86 with the mix (speed 87% to 72%); 68060 27 before, 68 mono, 89 stereo (speed 100%, 99.6%, 95%). The player's ear test on the PiStorm was good in both modes, with no loss of speed there. So the 68030 preset keeps Classic.

### A sound path switched mid-game left a channel on the old path

**Problem.** Changing the mix in the menu and pressing Continue broke the sound: the PSG was moved to the other path while it was playing.

**Before** (`AmiMSX_FM_v4.asm`, the first mix build): every return from the menu read the choice again.

    FMXInit:
        ...
        MOVE.B  PrefMix,D0      ; 0 automatic, 1 Classic, 2 Mono, 3 Stereo
        BNE.S   FMXInX1
        ...
    FMXInX1:
        SUBQ.B  #1,D0
        MOVE.B  D0,FMXMixOn

**After** (commit bbeb7ce): the choice is taken at Power ON or Reset only; Continue keeps the mix the game started with.

        MOVE.B  FMXMixRun,D0    ; the mix since Power ON / Reset
        TST.B   FMXMixNew       ; set by Power ON / Reset
        BEQ.S   FMXInX3         ; Continue: keep it
        SF      FMXMixNew
        MOVE.B  PrefMix,D0
        ...
        MOVE.B  D0,FMXMixRun
    FMXInX3:
        MOVE.B  D0,FMXMixOn

*Source: AmiMSX 4.7 (in development), AmiMSX_FM_v4.asm (freeware, used with permission).*

**Why.** The PSG's state lives in different places on the two paths (the hardware voices' registers or the software chip's counters), and the game does not write every register again after the menu, so a switch mid-game leaves notes and envelopes stranded on the path no longer played. Switching only when the machine starts again avoids converting live state. The user guide says the change takes effect at the next Power ON or Reset.

**Evidence.** The player's report of the broken sound after a mid-game switch. The fix removes the mid-game switch rather than converting live state; the player's retest was still to come when this was written.

**Look up.** Commits f915fb2 (the mix), bbeb7ce (the latch); `tools/psg_synth.py`, `tools/psx_check.py`; option `mix` in key scripts.

## Drums made by switching a chip mode (AmiMSX, AmiMasterGear)

Many games build their drums and bass from a mode of the sound chip rather than from its normal tones: the MSX-Music chip's rhythm mode, the Sega chip's periodic noise. The game switches the mode on and off, sometimes several times a second. An emulator can get each mode right on its own and still get the switch wrong, and then exactly one sound in the tune comes out as a harsh, pitched smear or screech while everything else sounds fine. This has happened twice. Both times the first suspects were the wavetables, the mixer or the volume. Neither was the cause.

When a tester reports one rough synth or drum sound and the rest is clean:

1. Log the game's sound register writes in the reference emulator and look for mode bits that change during the passage (rhythm mode, noise feedback type), and how often.
2. Follow what the emulator does on each change, not only in the steady state: which channels change owner, which sample or table Paula is given, and what Paula is still playing at that moment.
3. Build named A/B test programs that change only the switch handling, so the tester can answer by ear.

### A rhythm-mode flag that was ignored: channels played as instruments

**Problem.** A tester on the A1200 PiStorm: Illusion City's music had a harsh distortion in one part, AmiMSX 5.3, FM sound on.

**Before** (`AmiMSX_FM_v4.asm`, 5.3): register 0Eh was ignored. With its bit 5 set, channels 7-9 belong to the five drums, but the FM engine went on playing them as melodic instruments from their frequency and instrument registers.

**After** (commit 71b8f3e, then 095c531): channels 7-9 are silent as instruments while rhythm mode is on, and the five drums (bass drum, snare, tom, cymbal, hi-hat) are synthesised from them as on the chip.

**Why.** The game makes its drum hits by sliding channel 7's pitch in rhythm mode, where the chip turns that into a drum. Played as an instrument, the same slide was a 6 kHz to 2.6 kHz sweep every 1.1 s: the screech the tester heard. The first suspects (aliasing in the wavetables, the mix limiter) were real but smaller faults, and fixing them did not remove it.

**Evidence.** The tester's video passage was matched in a WinUAE recording of 5.3 (the same sweep, the same pattern, in the FM output); the reference emulator has no sweep, and with the fix it is gone. Drums against the reference: each within about 2 dB, envelope correlation 0.97-0.999. On the A1200 the tester called the drums excellent and most of the distortion gone.

**Look up.** AmiMSX commits 71b8f3e, 095c531; `tools/fm_synth.py` (the model).

### A noise sample swap that Paula did not take in time

**Problem.** A tester on the A1200 PiStorm, AmiMasterGear 1.2, Paula sound: Jumping Jack'son's bass synth sounded rough, much worse than every WinUAE recording of the same build.

**Before** (`src/Amg10.asm`, `AmgPsgPlay`, 1.2): white and periodic noise are two Paula samples, so a mode change stops the channel, waits the old period plus two lines (40 lines at most), points it at the other sample and starts it again. The new period was written before the stop:

	MOVE.W	D1,$D6(A6)		; the new period (the bass: 1400-3400)
	...
	MOVE.W	#$0008,$96(A6)		; AUD3 off
	...				; wait the old period / 227 + 2 lines, at most 40
	MOVE.W	#$8008,$96(A6)		; AUD3 on

**After** (switch `AMG_NOISESTOP`):

	MOVE.W	#124,$D6(A6)		; the byte after this one: fastest
	MOVE.W	#$0008,$96(A6)		; AUD3 off
	...				; wait the old period / 227 + 2 lines, no cap
	MOVE.W	D1,$D6(A6)		; the new period
	MOVE.W	#$8008,$96(A6)		; AUD3 on: the new sample from its start

*Source: AmiMasterGear 1.2, src/Amg10.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission).*

**Why.** A real Paula does not stop a channel the moment its DMA bit is cleared. It finishes the current word, and the second byte of that word plays at the period the register holds when that byte starts (state 3 in the Hardware Reference Manual's audio state diagram). With the slow bass period already written, the stop took far longer than the wait, DMA came back on before Paula had stopped, and Paula never reloaded: the old white-noise sample (16,384 steps) played on at the bass pitch. WinUAE stops the channel at once, so no recording on the PC could show it. The fix plays that last byte at Paula's fastest period and writes the real period only just before the restart. The 40-line cap went too, since any wait shorter than the old period lets the old sample run on the same way.

**Evidence.** A model of Paula's stop, fed the game's writes, put the old sample at the bass pitch on 29-41% of the switches with the 1.2 code, none with the fix. On the A1200 the tester played five named builds ("1.2", "Noise off", "Noise at 1.1 level", "Tone 2 beside noise", "Noise restart fix") and the restart fix cured it.

**Look up.** AmiMasterGear switch `AMG_NOISESTOP` (branch `sound-ab`); `tools/sndab_paula.py` (the stop model), `tools/rec_linein.py` (recording the A1200's line-out on the PC).

## HDMI sound through AHI, and one tone for both outputs (Arnold)

*Arnold.* On the PiStorm, Emu68 has an AHI driver that plays sound over the Pi's HDMI output. Arnold 1.6 added it as a second sound path on the RTG screen, next to Paula. Arnold uses the driver only through AHI, as any program would, so its own code needs no driver-specific part beyond a mode ID.

### Ask for the driver's low-latency mode, and queue whole frames

**Problem.** In the driver's plain mode, a click test wandered by about 85 ms against the picture.

**Before.** The driver's plain mode.

**After** (`amiga_audio.c`, Arnold 1.6). The mode is fixed at the driver's 16-bit low-latency mode. The core's frame block (444 samples) goes into a ring of 8 slots in fast RAM, played as one dynamic sound. A sound hook queues the next slot each time one starts, as Paula latches its next pointer:

    /* AHI back end: the frame's block in 16 bits, after the same DC filter as Paula's, in a
     * ring of slots in fast RAM played as one dynamic sound. SoundFunc runs when a slot
     * starts and queues the next, as Paula latches its pointer: no block ready, the slot
     * repeats. AHI's clock isn't the frame's, so the rate moves 0.2% to hold the queue. */
    #define AHI_HDMI_MODE 0x001f0012
    #define AHI_SLOTS 8
    #define AHI_START 2                   /* blocks queued before the sound starts */
    #define AHI_QMAX  4
    ...
    ahi_ctrl = AHI_AllocAudio(AHIA_AudioID, mode, AHIA_MixFreq, 48000, AHIA_Channels, 1, AHIA_Sounds, 1, ...

*Source: Arnold-m68k 1.7, `arnold/src/amiga/amiga_audio.c` (GPL-2.0).*

**Why.** The default mode mixes 96 ms at a time, so a program that wants the sound in step with the picture would have to keep about 5 frames queued, and the delay then drifts. The low-latency mode takes one frame at a time. A queue of whole frames, in the same shape as the Paula path, means the emulator's sound code is the same for both outputs up to the last step. If the frames are locked to the HDMI refresh ([chapter 12](12-rtg.md#with-hdmi-sound-time-the-frames-to-the-hdmi-refresh)), the rate is set to exactly one block per frame, and the queue stays at 1 to 2 blocks.

**Evidence.** Tester: no buzz, and the sound in step with the action, locked and unlocked. A film test at 120 frames a second used a BASIC program in the emulated CPC that flashed the border and beeped every 800 ms, so both went through Arnold's real path. Paula, by cable to the amplifier, was 94 ms before the picture. HDMI sound, from the TV's own speakers, was 28 ms after it. Neither run went through Bluetooth. The solid figure is the difference between the two paths, about 122 ms: BASIC's timing and the camera's own offset are in both absolute figures. Paula beats the picture because the picture goes through the hub and the TV, which an earlier direct click test (a flash and click with no emulator) put at about 131 ms. In that direct test, Paula was 131 ms and the HDMI low-latency mode 19 ms before the picture. Against those figures, Arnold's path made the sound about 37 ms later on Paula and 47 ms later on HDMI. Arnold's queue holds 1 to 2 frames, and the driver's low-latency ring is 30 to 50 ms by its own documentation. Speed cost on the A1200: none measurable.

**Look up.** `AHI_HDMI_MODE`, `Sys_AudioAhi`, `Sys_AudioLock`; `SetEnv ArnoldAHI <mode id in hex>` tries another mode; notes `Docs/agent_notes/hdmiahi.md`.

### Take the A1200's own filter out, then apply one tone to both outputs

**Problem.** The tester found raw 16-bit sound over HDMI a little harsh. On Paula the tone was not the program's to choose: the A1200's low-pass filter follows the power LED, so it depended on the machine's state.

**Before** (Arnold 1.6). Paula played through whatever filter state the machine was in. HDMI played the core's output as made.

**After** (Arnold 1.7, Options > Sound tone, `TONE=BRIGHT|SOFT|WARM`, preference `tone=`). One low-pass filter runs in software before either output: Bright (none), Soft (6 dB per octave at 4.5 kHz, about the A500's fixed filter; the default) or Warm (12 dB per octave at 3.3 kHz, about the A1200's LED filter). While Paula plays, the A1200's filter is switched off, and it is put back as it was when the sound stops:

    static int led_saved = -1;            /* CIA-A PRA bit 1 (0: LED bright, filter on) as it was; -1: not switched */

    static void led_filter_off(void)
    {
        Disable();
        if (led_saved < 0) { led_saved = ciaa.ciapra & CIAF_LED; ciaa.ciapra |= CIAF_LED; }
        Enable();
    }

    static void led_filter_back(void)
    {
        Disable();
        if (led_saved >= 0) { if (led_saved) ciaa.ciapra |= CIAF_LED; else ciaa.ciapra &= ~CIAF_LED; led_saved = -1; }
        Enable();
    }

*Source: Arnold-m68k 1.7, `arnold/src/amiga/amiga_audio.c` (GPL-2.0).*

**Why.** A filter the user cannot see makes two outputs sound different and makes A/B listening meaningless. Turning it off and doing the filtering in software gives the same sound on both outputs, and the choice becomes a menu item. The filter is a bilinear transform at the core's 22168 Hz rate, so it costs a few multiplies per sample. Put the LED bit back on every exit path, including the menu, or the user's Workbench sound changes after the emulator quits.

**Evidence.** The settings copy the Amiga's own filters; they were not measured against a real CPC or GX4000, whose output stage is still to be looked up. Bright on Paula is the 1.6 conversion, unchanged.

**Look up.** `Sys_AudioTone`, `audio_tone`, `led_filter_off`, `led_filter_back`; notes `Docs/agent_notes/release-1.7.md`.

## A listening test the tester can actually answer (AmiMSX)

Telling a tester "the new build should sound cleaner" and handing over two programs rarely gets a clear answer.
Real-hardware listening is slow: a game has to reach the right spot, the two builds play at different moments,
and loudness changes win every comparison. What worked on AmiMSX's FM and Sound Mix fixes was to do the hard part on the PC,
then hand the tester a short, fair listening test before asking for a hardware check.

### The method

1. **Record what the emulator actually sends to Paula, inside WinUAE.** A check build writes each frame's samples
   (and their inputs, for example FM, PSG and output words) to a file, driven by a key script so every run plays
   the same passage. This is the ground truth: no speaker, room or phone microphone in it.
2. **Prove the spec replays it exactly.** A Python model of the output stage, fed the recorded inputs, must give
   the recorded output sample for sample (AmiMSX: 0 frames differ in 7,742). Then every "what if" below is a
   measurement, not a guess.
3. **Measure before you play anything.** Scan every recording you have for where the fault bites: how many frames,
   how far, where. The worst moments go into the clips. Sometimes the answer is "almost never". Say so, and let
   the tester's ear decide whether it matters.
4. **Build the best possible case, B.** Compute the output with the fault removed altogether (for a limiter: no
   limiter, no clipping). No fix can beat B. If the tester can't hear A from B, stop: there is nothing to fix.
5. **Make the clips fair.**
   - A (now) and B (ideal) at **the same volume**. Louder always sounds better.
   - **An exaggerated example first** (the fault driven three or four times harder), labelled as such, so the
     tester knows what the sound is before listening for it.
   - **The difference alone** (A minus B) at its real volume, so the tester can hear how small it is.
   - Hold each sample for its period when you upsample to 48 kHz, as Paula does. Don't interpolate.
   - Clips of 4 to 7 seconds, around the worst moment, with the time of that moment given.
6. **Package it for a phone.** One MP3 in a fixed order with timestamps in the caption (exaggerated, A, B, A, B),
   plus an HTML page with an audio player per clip (MP3s embedded as data URIs) and a one-line note on what
   isn't in them (Paula's filter, the amp, any sound path you couldn't record).
7. **Ask one question:** "Can you hear a difference between A and B?" Use named answers. Not blind X/Y:
   the tester asked for named builds.
8. **If B wins, aim the fix at B, and say what it costs.** B may not be buildable as it stands. A Sound Mix
   without a limiter doesn't fit in 14 bits at the same gain. Find the closest buildable rule in the model.
   Then write the 68k to the model. Check the 68k against the model sample for sample in a WinUAE recording.
   Tell the tester the side effects in advance, for example "about 2.5 dB quieter, nudge the amp up".
9. **Then the hardware check,** with named builds (Before / Limiter Fix) in a new test drawer.

### Bonus: which build is in the tester's phone video?

With two WinUAE recordings of the same passage (build A and build B), you can tell which one a phone video
of the real machine played. Do it without trusting levels or room noise:
- Line the video up on both recordings by spectral envelope.
- Compare only the spectral lines where A and B differ by more than 6 dB, by correlation, second by second.
- Run controls through the same code: a video known to be A, and both recordings passed through a fake room
  (a short echo impulse plus noise).

A cruder loudness-based score got it wrong once, because room noise fills the gaps a clean build leaves.

### Evidence (AmiMSX 5.4)

- Illusion City Sound Mix limiter: the model replays the 68k exactly; the fault bit in 29 of 7,742 frames, worst -22 dB
  for one frame. On the exaggerated / A / B clip the tester chose B ("B is better"). The clean rule (gain set
  from each frame's own peak before it is written, ramped down to the first sample that wouldn't fit, 1.5 dB steps)
  clips nothing on any recording, at 0.4-2.5 dB less loudness on loud pieces.
- FM distortion fix: a phone video from the A1200 was matched to the fixed build in 15 of 15 seconds (control video: 0 of 9).

**Look up.** AmiMSX dev repo branch fm54; the plan folder's `fm54/limiter/` holds lim_model.py (exact replay), clips.py
(the listening pack), clean_model.py (candidate rules), check_68k.py (68k against the spec).

## A sound test ROM and a three-source capture rig (AmiPCEngine)

Judging an emulator's sound by playing games is slow and unfair: the game has to reach the same
passage, levels differ, and the ear adapts. This rig makes the comparison mechanical. One test ROM
plays a fixed, timed sequence of sound-chip tests by itself; the same ROM (and a few games) is
recorded from the reference emulator on the PC, from our emulator in WinUAE, and from the real
Amiga's audio outputs into the PC's line-in; a script lines the recordings up and reports, section
by section, where they differ. The listening pack of section 04's method then lets the tester hear it.

### 1. The test ROM

Write it as a generator script that emits the guest machine code directly (no assembler for the
guest CPU needed), together with a **timeline file** (JSON): for every section its start frame and
for every step what should be playing (channel, frequency register and expected Hz, volume, balance,
noise, sample playback).

What made it work:
- **A tiny script interpreter in the ROM**, stepped once a frame from the vblank interrupt: "write
  register r = v", "wait n frames", "start sample playback", "print a name". The generator writes the
  script; the timeline falls out of the waits for free.
- **Runs from power-on, no input.** The same file plays in every source; no pad schedule to keep in
  step.
- **A marker at the start of every section**: silence (0.4 s), a short beep at a frequency used nowhere
  else (here 2 kHz, 0.1 s, full volume, centred), a short silence, then the test. The comparison
  finds markers as "band energy around the beep after enough silence", matches them to the timeline
  with a fitted rate, and so lines up sources that run 0.1% fast or start a second late. The marker
  spacing against the timeline is the timing drift.
- **Cover what the host output stage can get wrong**, not only what the chip can do: each channel
  alone (voice mapping), each waveform at one pitch, a pitch ladder across the host's period limits
  (for Paula: either side of the minimum period), channel and master volume steps (the level curve),
  channel and master balance (the stereo law), noise rates, sample playback (a looped sine, a sweep,
  a drum loop, a drum with tones), modulation if the chip has it, and every channel at once,
  centred and panned (voice allocation when the host has fewer voices than the guest), plus a
  staircase where channels enter one by one.
- **Check the ROM in the reference emulator first** with a register-state log per frame: every step's
  channel state must match the timeline (this caught nothing here, but it is the only proof that the
  ROM tests what the report says it tests).
- **Sample playback from a timer interrupt** has to share the chip's channel-select register with the
  main code: keep a shadow of the selected channel and let the interrupt restore it.

### 2. Capture

One shared rig, two recorders, both small and with nothing to install:
- **Loopback** (what the PC plays: the reference emulator, WinUAE): a WASAPI recorder in C#, built
  with the .NET Framework's own compiler. 32-bit float, the device's rate, stereo. It started as the
  recorder for AmiPCEngine's first Bonk's Revenge comparison (3 Nov) and is the one AmiMasterGear's
  sound A/B uses too.
- **Line-in** (the real Amiga's Paula outputs by lead into the PC): a Python recorder on winmm
  waveIn through ctypes, 16-bit 48 kHz. It came from AmiMasterGear's Jumping Jack'son noise work
  (26 Nov) and is used unchanged. It lists the capture devices, picks the one with "Line" in its
  name, drops the first half second (the input thumps as it opens), and checks every take for
  full-scale samples (the PC's input clipped: turn the line-in level down) and flat tops (something
  before the PC clipped: they come and go with the Amiga's or the amp's volume).

Gotchas:
- **Loopback delivers nothing while nothing plays.** Silent stretches vanish and every time after
  them is wrong. The recorder plays silence on the same device for the whole run, so the loopback
  clock never stops.
- **Hold the shared emulator lock while loopback-recording**, also for the reference emulator: another
  session's WinUAE would play straight into the capture.
- The reference emulator's GUI may duck its volume in the background (Mesen: Audio, reduce sound in
  background); switch that off once.
- WinUAE: set the audio filter to the target machine's (A1200 = `sound_filter=emulated`,
  `sound_filter_type=enhanced`; with no keys it emulates the A500's 4.5 kHz filter) and 100% stereo
  separation (a real Amiga), else the WinUAE column measures WinUAE's defaults.
- Keep float recordings and normalise later: Windows' volume and the line-in gain only scale them.
- **Real hardware thumps.** When the voices stop, the DC step through the output's coupling capacitors
  decays as a slow low-frequency thump that fills the "silence" before a marker. Measure silence
  (and the marker's share of the energy) above 40 Hz.
- The PC's onboard line-in (Realtek, the blue rear socket) only shows up in Windows once a lead is
  plugged in.
- Real hardware: run an **auto-exit build** (plays N frames, quits, writes a result file to the network
  share). The recorder stops a second after that file appears. Never start a build that freezes the
  OS remotely unless it exits by itself.

### 3. Compare

Per step, in a window inside the step (80 ms guard at each end for the host's frame of latency):
- **Level** in dB against the same source's own reference step (section 1: channel 0, sine, full
  volume). The capture gain drops out, so a line-in recording compares with a loopback one.
- **Balance** (left minus right, dB) and **L/R correlation**.
- **Pitch**: the strongest peak of a zero-padded FFT with parabolic interpolation; error in cents.
- **Octave bands** (63 Hz to 16 kHz) against the step's total, and their mean distance from the
  reference over the bands where the reference has energy: the timbre number.
- **Tempo and drift**: the fitted rate and each marker's residual.

Games have no markers: line them up on the reference window by window (5 s) on a note-band
spectrogram (sixth-octave bands, 10 ms), with the tempo from the same source's test ROM run as a
prior, and take each window as it is (no resampling, which would shift the pitch), then compare level (with the gain from the same source's test ROM run), long-term octave bands, stereo
(median balance, its swing over 0.5 s windows, side/mid energy, correlation) and detune (log-frequency
cross-correlation of the long-term spectra, in cents).

Pick reference games for different features and say why. A passage from power-on with no input is the
most repeatable; when a game needs input, use the emulator's built-in pad schedule (the same frame
numbers in every source) and stop before the game play can diverge.

### 4. Plugging in another emulator

- Write your chip's generator from the PC Engine one: keep the interpreter, the marker scheme and the
  timeline format; replace the register writes, the waves and the frame rate. The comparison only
  reads the timeline (`fps`, `marker.hz`, sections with `marker_frame` and steps with `start`,
  `frames` and whatever metadata you like; `voices[].hz` is used for the pitch column).
- Recording: one function per source in the recorder script: reference emulator (GUI + input
  script), your emulator in WinUAE (embedded auto-exit build through your own lock-taking runner),
  the real machine (the same build on the share, started through the remote agent).
- Name sources by what they are (`mesen`, `voices`, `mix`, `a1200voices`): the file name is
  `TAG_source.wav`, and the report and pack use those names.

### Evidence (AmiPCEngine, first run: reference emulator, WinUAE and the real A1200)

- The test ROM (23 sections, 86 steps, 67 s) checked step by step in the reference emulator's
  register state: all 86 as written. All 23 markers found in every recording; marker residuals 7 ms
  (reference GUI), 19-37 ms (WinUAE real time), 1-2 ms (real A1200).
- What one run found, each checked in the source before it was called a fault:
  - Notes sharp by **+5 cents at 440 Hz and +11-12 cents above 880 Hz**: the Paula period was
    computed by a multiply and a word swap, which truncates. At periods near Paula's minimum one
    count is 0.8%. The software-mix path was exact.
  - **A channel panned after it got a voice stayed on its old side** (right-only balance heard on the
    left): the 6-on-4 voice picker chose a side only for new channels.
  - Known limits measured instead of guessed: one centred channel in one speaker only (games' L/R
    correlation 0.00-0.01 against 0.93-1.00), no LFO vibrato, the top noise rate clamped,
    Paula's volume floor 6 dB above the PSG's lowest steps, the mix's tone filter -9 dB at 7 kHz.
  - Volume law: channel and master steps within 0.1 dB of the reference down to -36 dB.
- Tempo and sample-playback pitch moved together in WinUAE (0.7% slow, sample playback 1.1% flat).
  Kept as a WinUAE observation until the real machine was measured, and the real A1200 then played
  both right (tempo exactly the emulator's programmed frame rate, the sample loop within 1 cent):
  a property of the real-time WinUAE rig, not a bug. Everything else WinUAE showed, the A1200
  showed too, to a fraction of a dB. Which is why the third source matters: it decides which
  emulator differences are yours.
- The real machine, phono outputs straight into the PC's line-in, needed no level adjustment (noise
  floor -80 dBFS, peaks -10 dBFS); eight auto-exit runs took ten minutes with no reset.
- Fixing what it found, each fix behind its own switch and checked the same way (real A1200,
  named Before/After pack): pitch within 2 cents, balance moves heard, the LFO's vibrato matching
  the reference's pitch range within 1%, and the software mix's aliasing 7-15 dB lower once its
  filter started in eighth steps instead of whole wave steps. **Check every fix against the games,
  not only the test ROM.** The first staircase fix (playing notes keep their voices, +200 to their
  score) made the staircase right and quietly cost one game 2.3 dB and its timbre match: that game's
  music relies on an earlier rule, tuned on it, that lets a fresh note win a voice. Two takes with
  one switch off in each found it in minutes; as a tie-break (+5) the fix keeps both.
- Games lined up by the note-band spectrogram: window match 0.73-0.98. A spectral-flux envelope
  alone (0.37-0.48) locked onto the wrong drum beat; resampling to fit the tempo shifted the pitch
  and invented 60 cents of detune. Line up window by window, never resample.

**Look up.** AmiPCEngine branch soundharness: `tools/soundtest_hucard.py`, `tools/soundtest_check.py`,
`tools/sndrig/` (LoopRec.cs, rec_linein.py, sndrec.py, sndcmp.py, pack.py, mesen_rec.lua, a1200play.py),
`docs/agent_notes/soundrig.md`. AmiMasterGear's sound worktree: `tools/rec_linein.py` (the original),
`tools/jjab_*.py` and `tools/sndab_*.py` (a game-specific A/B against a model of its sound chip,
with a sample-exact waveform alignment after the envelope one).

## AHI inside WinUAE before the real machine (AmiPCEngine)

Before an emulator streams its sound through AHI on the real A1200, the first runs go in WinUAE, where a hang costs
nothing. That needs an AHI driver that WinUAE can actually play, and a way to check what came out.

### An emulated sound card needs its own library, and a stray driver blocks every program

**Problem.** WinUAE emulates a Toccata Zorro II card (`toccata=true`; the Amiga's ShowConfig lists it), and AHI's
`toccata.audio` was installed. The first test play hung behind a requester: "Cannot open 'toccata.library' v12".
After switching AHI to another driver the same requester came back.

**Before.** AHI prefs pointed at the Toccata mode; `LIBS:` had no `toccata.library`; the Toccata and a retired card's
driver and mode files were still in `DEVS:AHI` and `DEVS:AudioModes`.

**After.**
- `toccata.audio` needs MacroSystem's `toccata.library` **version 12**, which MacroSystem put on Aminet themselves
  (`util/libs/toclib12.lha`). The library on the card's original install disks (2.5, 9.10) is too old for it.
  With v12 in `LIBS:` the emulated card plays (WinUAE options `toccata=true`, `toccata_mixer=true`).
- WinUAE also ships its own AHI driver (`uae.audio`, in WinUAE's Amiga Programs folder, `ahidriver.zip`), which
  needs no card and no library.
- Keep only drivers whose hardware is there. AHI's `AUDIO:` handler opens **every** driver while it lists the modes,
  so one leftover driver raises its requester whichever mode you picked.

**Why.** An AHI mode file names its driver, and asking a mode for its attributes loads the driver. A driver whose
library or hardware is missing stops at a requester that nobody in an automated run will answer.

**Evidence.** With v12 installed: no requester, both plays finished. Without it: the run sat on that requester until the harness
gave up (150 s). With the stray Toccata files moved out, `uae.audio` played.

**Look up.** AmiPCEngine `build/ahitest` (make_kit.py, run_test.py, RESULTS.md); WinUAE config `AmiPCE-rtgahi.uae`.

### Judge stereo on the real machine, not in WinUAE

**Problem.** One test file (a tone on both sides, then one only on the first channel, then one only on the second)
was played through AHI's `AUDIO:` handler on three drivers in WinUAE and recorded from the PC. Pitch and timing were
right on all three. Stereo was wrong on all three, and wrong in a different way on each.

| Driver | Mode | First channel came out | Second channel came out |
|---|---|---|---|
| `uae.audio` | UAE 16 bit HIFI stereo++ (panning) | right | left |
| `paula.audio` | Paula 8 bit stereo | right | lost |
| `toccata.audio` | Toccata 16 bit stereo | left | lost |

**What we did.** Nothing was reported as a bug. Three drivers each getting it wrong in a different way pointed at
the common path, the handler or the test file, so the same handler file and the same test file were played on the real
A1200 over HDMI and recorded from the HDMI switch's analogue output into the PC's line-in. There the stereo was perfect.
So the fault is on the WinUAE side (its emulated drivers, its sound output or the PC recording), and the handler and
the file are cleared.

**Why.** The common-path guess was reasonable and wrong: only the real machine could tell. WinUAE stays useful for
whether the sound path survives (hangs, timing), but left/right and tone are judged on the real machine.

**Evidence.** WinUAE: tone pitches 440.0, 660.0 and 880.0 Hz on `uae.audio` (exact; the Toccata about 0.5% flat),
3.01 s per play, recorded by WASAPI loopback at 48 kHz. Real A1200 (AHI 6.7, HDMI driver at 48 kHz, handler run
from RAM: so nothing was installed): 440 Hz both sides at -15.5 dBFS each, 660 Hz left only (the right side -78 dB),
880 Hz right only (the left side -82 dB), pitch exact, 3.00 s per play; peak -12.4 dBFS, noise floor about -84 dBFS.

**Look up.** AmiPCEngine `build/ahitest/RESULTS.md`.

### A loopback recording needs a playback device that stays

**Problem.** A recording run stopped with "Not implemented" from Windows audio, and the next one could not start
("Element not found").

**Why.** The PC's only playback device was the monitor's HDMI/DisplayPort sound. When the monitor went to sleep,
Windows removed that device, and a loopback recorder has nothing to listen to.

**After.** The runner now probes for a default playback device before it takes the WinUAE lock, and waits (up to
four hours) until one is there. A speaker output that is always present avoids the wait.

### Test AHI in WinUAE on its own driver, with a Windows sound output present

**Problem.** Two kinds of WinUAE run failed for reasons outside the emulator:
- On the emulated Toccata card, AmiPCEngine's AHI program never got its sound going. In five runs the driver never
  called back once, and the program fell back to Paula at frame 49 every time. The Toccata driver's task never ran, and the cause was not chased further.
  The same program on WinUAE's own AHI driver, `uae.audio`, streamed for the whole run.
- One day every AHI run hung, old builds too. `uae.audio` never returned from the call that starts playback,
  because Windows had no working sound output: the monitor was asleep and nothing was plugged into the speaker jack.

**After.** WinUAE AHI runs use `uae.audio` only (its mode `$001A0000`), on a copy of the test configuration with the
Toccata card taken out. Before a run, check that Windows has a sound output. The module's start watchdog stays: it
costs nothing and covers a lost start on any driver.

**Why.** WinUAE is there to show that the sound path survives (no hang, right timing). The sound itself is judged on
the A1200. Time spent on an emulated card's start-up fault tests WinUAE, not the emulator. A muted WinUAE is fine for
such a run, but then a loopback recording of it is silent.

**Evidence.** Toccata: 5 runs, no callback in any. `uae.audio`: 1,500 callbacks in 1,500 frames, 2 underruns.

**Look up.** AHI framework `results/pce-2a/RESULTS.md` ("Toccata dropped", "WinUAE needs a Windows output"); its
WinUAE configuration without the Toccata, commit f957233.

## Streaming through AHI while the emulator holds the machine (AHI framework)

The assembler emulators take the machine over while a game plays. They own the vectors, `INTENA` and `DMACON`,
and the OS is frozen. AHI needs the OS: its driver runs as a task and calls back through a hook. The AHI framework
is a shared module (MIT) that lets the emulators stream one stereo sound through AHI anyway. It thaws a small part
of the OS once a frame and keeps everything else frozen. The lessons below come from its first spike (`ahithaw`:
10-minute tone streams with an RTG screen open, two variants, on the PiStorm A1200's HDMI driver and in WinUAE),
from module v1 with its Shell test program `satest`, and from putting the module into AmiPCEngine, AmiGameBoy,
AmiMasterGear and AmiMSX (to 14 Dec 2026). For the picture side of HDMI sound (a flip that the sound driver's task
holds up, and a sound frame made one display refresh long) see chapter 12,
"[Display pacing](12-rtg.md#display-pacing-let-a-60-hz-hdmi-refresh-set-the-frame-rate-amigameboy-amimastergear-amimsx)".

### Thaw only what the driver needs, and yield on the task's own stack

**Problem.** An emulator that freezes the OS gets no AHI hook calls, so nothing plays. Thawing the whole OS gives the
emulator's frame pacing away.

**After.** Two variants, picked by the core:
- **T-pre**, for cores with a real stack in A7 (AmiPCEngine, AmiGameBoy). The play `INTENA` mask gets `INTEN`,
  `EXTER` and `SOFTINT` added (`$E024`), so the driver's interrupt and its task can run, and may preempt the core.
- **T-yield**, for the Z80 cores, which use A7 as a table pointer (AmiMasterGear, AmiMSX). A task switch saves the
  context on the user stack, which would write into the table. So play runs under `Forbid`, and once a frame the
  frame-end wait moves to the task's own stack, calls `Permit`, runs the wait, then `Forbid` again (`$E034`, because
  these cores also use the copper interrupt).
- In both, `PORTS` stays off and level 3 stays the emulator's.

```
StYield:                         ; the frame-end wait, under Forbid, on any stack
    MOVE.L  SP,StSaveSP
    MOVE.L  StTaskSP,SP          ; the task's own stack, noted by StYieldInit
    ...                          ; StPoll: the module's once-a-frame AHI work
    JSR     StLVOPermit(A6)      ; the driver's task runs in the wait
    ...
    JSR     (A0)                 ; the emulator's own frame wait
    JSR     StLVOForbid(A6)
    ...
    MOVE.L  StSaveSP,SP
    RTS
```
*Source: AHI framework module v1, asm/sndthaw.s (MIT)*

**Why.** The driver only needs its interrupt, a software interrupt and its task. The emulator's frame clock still
comes from the beam or the CIA-B timer read by hand. In T-yield the OS sees a normal task stack whenever it can switch.

**Evidence.** A1200, PiStorm, HDMI driver at 48 kHz, 2 × 10 min per variant with an RTG screen open and 30% load: 0 late
frames and 0 overruns; the only underrun was the first block. Hooks came at the frame rate (58.99 a second). The
longest gap between hooks was 48 ms (T-pre) and 34 ms (T-yield), inside the driver's buffer. The driver's own
diagnostics: no faults, no resyncs, worst interrupt-to-worker delay 5.1 ms under T-yield. No key reached Workbench.

**Look up.** AHI framework `SPIKE.md`, `asm/sndthaw.s`.

### While thawed, call nothing that waits

**Problem.** Three hangs, one cause:
- An early T-yield build called `AHI_SetSound` and timer.device from the scratch stack. It got no hooks, no task
  switches, and once hung at exit.
- The watchdog's restart called `AHI_ControlAudioA` (`AHIC_Play` off, then on). On the A1200 it never returned and
  the machine had to be reset by hand. WinUAE stopped in the same place.
- The test program froze on its first WinUAE runs with a grey screen. The Shell window was still drawing when play
  switched blitter DMA off, so the console task sat in `WaitBlit` for ever.

**After.** Rules for the module:
- In play, the only AHI call is `AHI_SetSound` (with `AHISF_IMM`). Play is switched on once before the takeover and off
  after it. A restart is `AHI_NOSOUND`, then the slot again.
- In T-yield, OS calls happen only in the yield, on the task's stack.
- No timer.device waits. While thawed its requests never complete (`PORTS` is off and level 3 is the emulator's):
  both the MICROHZ and VBLANK counts stayed at 0 on both machines.
- Nothing may be blitting when play starts. Wait a second (`Delay(50)`) after the last Shell output before the
  takeover. AHI play was first for RTG programs only, where nothing draws through the blitter during play. Since the
  Sound menu (below) AHI is offered on the AGA screen too, where the emulator programs the blitter itself while tasks
  run in its yield. AmiMSX 6.1 therefore takes the blitter for an AGA AHI play (`OwnBlitter` and `WaitBlit` before
  the takeover, `WaitBlit` and `DisownBlitter` after it), so a task that wants it waits instead of blitting across
  the emulator's own blits. That is a precaution, not a measured fix: no such clash has been seen.

**Why.** Each of these calls waits for something the frozen machine no longer delivers: a driver stop that waits
for its task in the right state, a timer interrupt, a blitter that is off.

**Evidence.** After the changes, every WinUAE and A1200 run ended by itself (rc 0, or rc 5 for a deliberate fallback).

**Look up.** AHI framework `results/module/RESULTS.md`, `asm/sndahi.s`.

### A start watchdog must count only the live stream's hooks

**Problem.** In WinUAE with the emulated Toccata card, about 1 start in 6 under T-yield never streamed: no hook at
all, ever. Once a stream started, it never stopped. The likely cause is a lost first wake-up of the Toccata driver;
the A1200 never showed it. So the module got a watchdog: no hook within 10 frames, stop the sound and start it again;
after two failed restarts, fall back to Paula. On the A1200 the first test of three lost starts went silent with
no fallback.

**Before.** Any hook after the restart counted as proof the stream was running.

**After** (commit 87c2349):
```
SaHook:                          ; AHI's SoundFunc
    ADDQ.L  #1,SaHooks
    TST.B   SaRun                ; cleared by the hush (AHI_NOSOUND)
    BEQ.S   .x
    ADDQ.L  #1,SaLive            ; only these count for the watchdog
    ...
```
*Source: AHI framework module v1, asm/sndahi.s (MIT)*

The restart also waits 8 frames after the hush, and a stream that ran and then goes 10 frames without a live hook is
restarted the same way.

**Why.** `AHI_SetSound(AHI_NOSOUND)` makes the driver call the hook too. The HDMI driver does it at its next mix
buffer, up to 4,032 samples (84 ms, about 5 frames) later. The restart came one frame after the hush, so the hush's
late hook landed after it, and the watchdog marked a stream that never started as playing. WinUAE's Toccata answers
within the frame, which is why only the real machine showed it.

**Evidence.** A1200, three lost starts: before, 1 restart, then "streaming" with 1 hook in 1,770 frames and no sound.
After, 2 restarts, then Paula from frame 49 with 0 Paula underruns, in both variants. One lost start: 1 restart, then
1,750 hooks in 1,770 frames.

**Look up.** AHI framework `results/module/RESULTS.md` (`a12-sa-lose3*`).

### Size the watchdog from the mode, and forgive trips that are far apart

**Problem.** AmiMSX 6.0 on the A1200: with Emu68's plain HDMI mode (`$001F0010`, "16 bit stereo 48 kHz") the sound fell back to Paula within seconds of real play (at frames 683 and 211 in two plays of Space Manbow). The low-latency twin (`$001F0012`, which Automatic picks) held.

**Before** (module API 1). A 10-frame watchdog, a ring of 8 slots, and at most 2 restarts in a whole play.

**After** (module API 2, commit e6006fa):
```
SaWdogSet:                       ; SaStart: SaWdog = the frames AHIDB_MaxPlaySamples lasts,
    MOVE.L  #SA_WDOG,SaWdog      ; rounded up, + 4, within SA_WDOG (10) and SA_WDOGMAX (60)
    MOVE.L  SaNfix,D1            ; samples a frame, 16.16
    ...
    DIVU.L  D1,D0
    ADDQ.L  #4,D0
    ...
    MOVE.L  D0,SaWdog
```
*Source: AHI framework module API 2, asm/sndahi.s (MIT)*

The ring grew to 16 slots, and 300 good frames in a row clear the restart count. A test build can set each of these
limits before it includes the module.

**Why.** The hook is the routine AHI calls each time it starts playing one of our blocks, so it is the module's only
sign of life from the driver. The plain mode's driver mixes about 4,608 samples at a time, so the hook comes in bursts
of 5 or 6 calls every 5 or 6 frames. AHI reports the mode's largest mix as 14,784 samples, 18.5 frames. The low-latency
mode calls once a frame. Three limits sized for one call a frame failed together:
- one burst that came 4 frames late tripped the 10-frame watchdog;
- a burst of 6 drained the 8-slot ring at once, so one play had both underruns and dropped blocks;
- the restart count was cleared only when play started, so three trips minutes apart added up to a fall to Paula.

Each restart had in fact worked. The trips came on light frames, so the emulator's own load was not the cause. What
delays the odd burst inside the driver is not known.

**Evidence** (A1200, Space Manbow in play by key script, two plays):

| Mode | API 1 (AmiMSX 6.0) | API 2 |
|---|---|---|
| Plain `$001F0010` | fell to Paula at frames 683 and 211; 54 and 8 underruns | held both plays, 0 restarts, 16 and 6 underruns |
| Low latency `$001F0012` | held; 138 and 226 underruns | held; 11 and 11 underruns |

**Look up.** AHI framework commit e6006fa, `SaWdogSet`, `SA_GOOD`, `SA_SLOTS`; AmiMSX's `AHISTATS` build.

### Keep the driver's interrupt on through the takeover

**Problem.** AmiPCEngine's AHI program on the A1200: a grit in the sound over HDMI in every game, none on Paula. It was not the level (6 and 12 dB down kept it) and not the speakers.

**Before.** The module starts AHI playback while the OS is still alive. Then the takeover cleared all of `INTENA`, which held the driver's level 6 interrupt off until the thaw, about 0.1 s later.

**After** (AmiPCEngine `AHI_KEEPL6=1`, now the default of its AHI build; a rule for every emulator on the module):
```
    IFNE    AHI&AHI_KEEPL6
    TST.B   AhiOn
    BEQ.S   .l6off
    MOVE.W  #$1FFF,$9A(A6)       ; AHI is open and its driver's DMA runs: INTEN and EXTER stay
    BRA.S   .l6kept
.l6off: MOVE.W  D7,$9A(A6)       ; $7FFF: everything off, as without AHI
.l6kept:
```
*Source: AmiPCEngine development (AHI program), src/Main.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission)*

**Why.** Emu68's HDMI driver plays a ring of 3 segments of 768 samples (16 ms each) and counts one finished segment per
level 6 interrupt. Held off for several segments, the interrupts merge into one, the count falls behind the DMA, and
from then on the worker refills the segment that is playing. In every AHI take the first ~28 samples of each segment
were audio from one ring lap (48 ms) earlier: a small jump 62 times a second. The module could not see it: underruns,
overruns, hooks and the measured rate all read perfect. Arnold never holds interrupts off, so it never showed there.

**Evidence.** A score per 10 s window for stale segment starts (clean 1.2 to 1.8): the AHI program before, 29.1 and 79.4
at worst (Art of Fighting; Lords of Thunder played live, 22 of 30 windows stale); Paula and the reference emulator 1.8.
With the fix, 1.6 / 1.4 / 1.5 in three games and no stale window. The tester heard both fix builds clean. A model of
the driver's loop reproduced the recordings before the fix was written.

**Look up.** AHI framework `results/pce-2a/RESULTS.md` ("The grit on HDMI"), `DESIGN.md` 2.3, commit 2e8f246;
AmiPCEngine `tools/sndrig/seg768.py`, `ringmodel.py`.

### A handler that ends in a bare RTE holds the driver's task back: request SOFTINT

**Problem.** AmiPCEngine's AHI takes on the A1200 were 13 to 19 cents sharp against its Paula takes, and exact repeats of
2,304 samples (3 x 768) were in the recordings.

**Before.** The HDMI driver took 0.9% fewer samples than the frame made (794.1 a frame against 801.3), and the module
trimmed the emulator's production to match: each frame squeezed into fewer samples.

**After.** While AHI plays, the emulator's vertical blank handler asks for a software interrupt before it returns. The
module still measures the driver's rate, but only reports it, and never trims the sound to it (commit 2643b49):
```
Inter:
    BTST    #$05,$DFF01F
    BEQ.S   noVBlankInter
    ...
    TST.B   AhiPlay              ; AHI: this handler ends with a bare RTE, so a task switch that an OS
    BEQ.S   .nsw                 ; interrupt asked for inside it (the HDMI worker woken by its DMA)
    MOVE.W  #$8004,$DFF09C       ; would wait for the next one. SOFTINT runs after it, and exec's
.nsw:                            ; exit dispatches.
```
*Source: AmiPCEngine development (AHI program), src/Main.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission)*

**Why.** The 0.9% was not a clock: the HDMI clock was right, and Paula in the same frame balanced. The driver's worker
task (priority 5) refills its ring when the DMA interrupt wakes it. A wake-up that lands inside the emulator's own
level 3 handler asks for a task switch, but the handler leaves with a bare `RTE`, so nothing acts on the request until
the next OS interrupt, 16 ms later. At 59.90 Hz a 16 ms segment drifts only 0.69 ms a frame against a handler of
about 0.83 ms, so two wake-ups in a row could land inside it: the worker was held off 32 ms, the ring lapped, and a
segment of sound was lost. Trimming the production to the lossy rate only hid the loss, and moved the pitch. The
`SOFTINT` request makes a level 1 interrupt follow the handler, and exec's exit from it dispatches the waiting worker,
as the OS's own handlers do.

**Evidence** (pitch over 50 s, against the Paula takes, three games): 13 to 19 cents sharp with the rate trimmed;
0, -1 and 0 cents with the fix. A 4,500-frame run after the fix: 4,498 hooks, 1 underrun (the start), the driver's rate
-0.009%. A rate statistic well away from 0 now means the stream is losing audio: find what holds the driver off.

**Look up.** AHI framework `results/pce-2a/RESULTS.md` ("The 0.9% drift and the pitch"), `DESIGN.md` 2.3 ("Let the
driver's task switch happen"), `SaCorr` in `asm/sndahi.s`. The same worker taking the CPU inside a page flip is chapter 12's
"[Forbid around the flip](12-rtg.md#forbid-around-the-flip-the-hdmi-sound-drivers-worker-took-the-cpu-in-the-busy-wait)".

### An AHI mode on Paula's own driver: close it and play Paula direct

**Problem.** AHI's `paula.audio` modes play through Paula. Chosen in an emulator's AHI path, they failed three ways:
- AmiMasterGear 2.3 on RTG in WinUAE, with AHI's "Paula 8 bit stereo" mode: AHI opened, but the driver never called
  back. The module gave up after 61 to 88 frames and fell back to Paula. At Continue the program hung with a black
  screen.
- AmiGameBoy 2.8, the same mode in WinUAE: no callback either, and the same fall to Paula after 49 frames, but no hang.
  Why one hung and the other did not was not found.
- AmiGameBoy's Sound menu build on the A1200, AGA, "Paula 14 bit mono calibrated": the tester heard only clicks.

**Before.** Any mode the user picked, or AHI Prefs' default under `AHIMODE=AUTO`, was opened and streamed.

**After** (AmiMasterGear 2.3.1 `AMG_AHINOPAULA`, then AmiGameBoy and AmiMSX 6.1). Once AHI is open, ask it which
driver the mode uses. If it is Paula's driver, close AHI again and let the emulator's own Paula output play, exactly as
`AHIMODE=OFF` would:
```
AhiPaulaDrv:                     ; OS alive, after SaOpen: D0 = -1 when the mode is on paula.audio
    MOVEM.L D1/A0-A2/A6,-(SP)
    CLR.B   AhiDrv
    MOVE.L  SaAhi,A6
    MOVE.L  SaModeGot,D0
    LEA     AhiDrvTags,A1        ; AHIDB_Driver -> AhiDrv (32 bytes)
    SUB.L   A2,A2
    JSR     -108(A6)             ; AHI_GetAudioAttrsA
    ...                          ; "paula", any case, and no more: D0 = -1
```
*Source: AmiMasterGear 2.3.1, src/AmgAhi.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission)*

The menu title after the game says so: "Sound: Paula (an AHI Paula mode: Paula plays direct)" in AmiGameBoy.

**Why.** `paula.audio` needs the audio interrupts and the four voices, and the emulator's play holds both: the takeover
clears the audio interrupts with the rest of `INTENA`, and the emulator writes Paula itself. Such a mode can only be
refused or half served, and half served meant a hang or clicks. The design note had said to hide these modes in the
mode requester. Checking the driver when AHI opens also catches a mode that comes from a ToolType or from AHI Prefs'
default, which the requester never sees.


**Is an AHI Paula mode better than the emulator's own Paula?** No. A `paula.audio` mode plays on the same Paula, at
the rates Paula allows, with at most 14 bits (its calibrated 14-bit modes). An emulator that already mixes to a 14-bit
Paula stream, as AmiMSX's Sound Mix Mono and Stereo do, gets nothing more from it, and inside an emulator the mode
can't be served anyway (above). If an emulator's own Paula output is 8-bit, the better sound comes from mixing to
14 bits itself, not from AHI. What AHI adds (48 kHz, 16 bits, less hiss) comes only from a driver that plays
somewhere other than Paula: Emu68's HDMI modes on a PiStorm, a sound card, or `uae.audio` in WinUAE.

**Evidence.** WinUAE, AmiMasterGear: the 2.3 build that hung, plus the check, ran both visits clean (the mode refused,
Paula both times, Continue clean). AmiMasterGear 2.3.1 then passed the tester's A1200 play test. On the A1200 the
AmiGameBoy fix is untested with a Paula mode so far.

**Look up.** AmiMasterGear commit 3c73038, `docs/ahi-log.md` ("2.3.1: Paula-driver modes play on Paula"); AmiGameBoy
commit 0c23392 (`AhiPaulaDrv`); AmiMSX commit 058a181.

### Paula by default, AHI a choice on every screen: the Sound menu

**Problem.** AHI first came as a separate "RTG AHI" program in each emulator, next to the AGA and RTG programs. The
sound output was chosen by picking an icon, and the AGA screen had no AHI at all, even for a user with an AHI sound
card.

**Before.** One program per output: AGA (Paula), RTG (Paula) and RTG AHI.

**After** (AmiMSX 6.1, and the Sound menu builds of AmiGameBoy and AmiMasterGear). Only AGA and RTG programs, each with
a new "Sound" menu:
- "Sound Output": Paula, the default, or AHI. AHI is greyed out below a 68040, so in any 030 profile.
- "AHI Mode": a line that shows the mode in use, then "Pick AHI Mode...", which opens AHI's own mode requester with the
  current mode selected, and "Automatic", which uses AHI Prefs' default mode. Picking a mode also sets the output to
  AHI. The whole submenu is greyed out while the output is Paula.
- The emulator's own sound items move into the same menu, with their labels unchanged.
- A ToolType or Shell word, `AHIMODE=OFF`, `AUTO` or a mode ID in hex, wins over the saved settings. If that mode no
  longer exists, the saved mode is used, then the default.
- Changes take effect at the next Power ON or Continue. After a game the title bar says what actually played, for
  example "Sound: Paula (AHI mode too slow: pick a low latency mode)" when the driver called back on fewer than a
  quarter of the frames.
- On the AGA screen, if the mode is one of Emu68's HDMI modes (AHI is asked for the mode's driver, and AHI's default
  mode is looked up first), switching to AHI shows this requester once. It never appears at start-up:

```
AmgSndWarnT:  DC.B  "AHI on the AGA screen",0
AmgSndWarnB:  DC.B  "AHI's sound comes out of the PiStorm's HDMI.",10
              DC.B  "On the AGA screen you only hear it if the AGA",10
              DC.B  "picture also goes out through that HDMI",10
              DC.B  "(e.g. a Flamethrower). Not tested yet.",0
```
*Source: AmiMasterGear development (Sound menu, `AMG_SOUNDMENU`), src/AmgSndMenu.asm (freeware by Juan Antonio Gómez Gálvez and z00p; used with permission)*

Other AHI drivers, such as WinUAE's or a sound card's, get no warning on AGA, and the RTG program never warns.

**Why.** Paula stays the default because the reference route is Paula by cable, and every sound verdict so far was
given on it. AHI stays visible on AGA because some users route the AGA picture through the PiStorm's HDMI, and others
have a sound card. The warning is for one case only. On the test A1200 the AGA picture reaches the TV through a scaler
on another input of an HDMI switch, and the switch and TV play only the shown input's sound, so the Pi's HDMI sound is
never heard while the AGA picture is up. That is the display chain, not the emulator: the stream itself runs cleanly.
A program can't see the chain, so it says what it can't check.

**Evidence** (A1200, the module's test program `satest`, the same stream twice): with the AGA menu screen in front,
598 callbacks, 0 underruns, no fallback, and nothing heard; with the RTG Workbench in front, 706 callbacks and the
sound heard.

**Look up.** AHI framework `DESIGN.md` (decision 3 and its 13 Dec update), commits 44f1728, 78d7330, test tools
`asm/natscr.s`, `asm/ahiplay.s`; AmiMSX commit 440283d; AmiMasterGear commit 331a5ae; AmiGameBoy commit 0a2aefe; switches
`AMG_SOUNDMENU`, `AGB_SOUNDMENU`.

### A glitch on a 10 ms grid is the PC's recording, not the Amiga

**Problem.** Four 10-minute recordings of the A1200's HDMI sound had 4 short glitches between them: a phase jump on
both channels at once. The emulator's per-second records at those moments were clean.

**What we did.** Checked where each glitch starts. Every one started exactly on a multiple of 480 samples, the PC
capture's 10 ms packet, and lasted exactly one packet. The phase jump (±43.6 samples) is 480 modulo the tone's
109.1-sample period: one packet lost or repeated. The Amiga side has no 10 ms grid (the spike's blocks are about 810
samples, the driver's ring 16 ms). The glitches came while WinUAE was running on the same PC, one on the second a
WinUAE run ended and the next began.

**Why.** Four hits on that grid by chance is 1 in 480⁴. A glitch with the recorder's own period is the recorder's.

**After.** Record listening material with nothing heavy running on the PC, and check any glitch against the capture
grid before blaming the emulator.

**Look up.** AHI framework `tools/capture_grid.py`, `results/a1200/capture-grid.txt`.

### One line-in for both outputs: a Y lead, measured first

**Problem.** A before/after listening pack needs the A1200's Paula output (its own audio lead) and its HDMI sound (the
HDMI switch's analogue out). The PC has one line-in, so every pack needed a lead swap between batches.

**What we did.** Both leads went into the line-in through a plain two-into-one lead, and both paths were measured
against the single-lead recording before any pack was made. The first try showed the Paula side silent: the Amiga's
audio lead was unplugged at the Amiga end, and with that leg open the HDMI side also read worse. With both legs
connected:

| | Single lead | Y lead, both connected |
|---|---|---|
| HDMI sine level | -12.6 dBFS | -22.4 dBFS |
| HDMI crosstalk, left to right / right to left | -69 / -74 dB | -68 / -68 dB |
| HDMI harmonic distortion | -76 to -80 dB | -76 to -85 dB |
| Paula level | | -24 dBFS |
| Paula crosstalk | | -82 dB |
| Noise floor | -85 dBFS | -82 dBFS |
| 50 Hz hum | -94 dBFS | -90 dBFS |

**Why.** A plain Y wires the two outputs into each other, so each loads the other: here about 10 dB less level, and
nothing worse. The packs are scaled to the same loudness, so the level drop does not matter. A Y lead is worth
measuring, not assuming: a leg left open, or outputs that do not cope with the load, would show up in these numbers.

**Evidence.** The Paula test tone measured -20 dB harmonic distortion, which looked alarming, but the test program
plays a triangle wave on purpose. A triangle's 3rd, 5th and 7th harmonics sit at -19, -28 and -34 dB; the recording
had -21, -30 and -38, a little lower after the A1200's output filter. Know the shape of your test signal before
reading its distortion figure.

**Look up.** AmiPCEngine `tools/sndrig/sndba.py` (`--lead both`).

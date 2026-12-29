# AmiMSX 4.x to 6.x: changes since 3.1

AmiMSX 4.x to 6.x are a community update of AmiMSX by Juan Antonio Gómez Gálvez (GUS Entertainment / RED Soft), made with his permission. It is built from his v3.1 source, with parts of his later v3.2/v3.5 source. The aim of this version is accuracy first. The low-spec target is a 68030 at 50 MHz with fast RAM; PiStorm (Emu68), BigMig and other fast CPUs have speed to spare and get the costlier features (FM sound, 60 Hz, smooth display).

Please report problems as issues at https://github.com/z00p/AmiMSX/issues.

## 6.3 (29 Dec 2026)

Sound, and the Z80's timing in MegaROM games.

- **SCC and FM together.** Sound has a new choice, SCC+FM: the SCC, the FM and the PSG in the same Sound Mix (Mono or Stereo). A Konami SCC cartridge with "OPLL" in it gets it by itself, unless settings are saved for the game or the mix is Classic. Checked on the Vampire Killer smooth scroll hack: over 2,100 frames, the mix less the SCC is the FM of a PSG+FM run in every frame, with FM Engine Fast and Accurate. In Classic it plays as SCC, and the game finds no FM. With an FM-PAC cartridge, SCC and SCC+ take its FM as well.
- **Key click.** Port C bit 7 (the MSX's 1-bit sound), written through AAh or ABh, is played in the Sound Mix at its own cycle, at openMSX's level. ABh now sets or clears any bit of port C, not only CAPS.
- **Konami SCC: reading it back.** With bank 3Fh in 9000h, 9800h-9FFFh gave the ROM. It now gives the SCC's waves, and FFh for its registers in block copies. Bun Ga Rua stops its music with an LDIR through the SCC, which copied ROM bytes into the waves and periods and left a low note on.
- **MegaROM cartridges: memory writes take their time.** LD (BC),A, LD (DE),A, LD (HL),r, LD (HL),n and LD (nn),A cost the Z80 nothing with a MegaROM in. All 959 instruction timings now match openMSX (948 before). Space Manbow was 192 ms ahead of openMSX after 19 s, and is now 57 ms ahead; Bun Ga Rua 162 ms ahead after 40 s, now 23.
- **Known limit:** the SCC+ can't be read back, as before.

## 6.2 (26 Dec 2026)

Fixes to game saves and disk images.

- **Cartridge SRAM: every kind of write is kept.** Only LD (HL),A, LD (HL),n and LD (nn),A reached the SRAM of an ASCII8 or ASCII16 cartridge. Block copies (LDIR), 16-bit stores, PUSH, INC (HL), SET, (IX+d) and the rest were lost. While SRAM is in 8000h-BFFFh the page's write pointers are now the SRAM itself. A test cartridge that uses every kind of write saves the same file as openMSX on all four SRAM types (ASCII8 and ASCII16, 2 KB and 8 KB). On 2 KB cartridges a block copy reaches every address the memory shows at: Deep Dungeon clears past the end of its 2 KB and then copies the save in.
- **Continue keeps the cartridge's banks.** The first Continue after Power ON took the cartridge for a new one and put its ROM and SRAM banks back to the power-on ones. A game that picks its banks once could go on with the wrong ROM bank, or stop saving.
- **Slot 1 requester: Cancel, or a file that doesn't load, leaves the cartridge alone.** The game still in the slot used to lose its .sram and .flash saves from then on, and could get the wrong mapper.
- **Saves that can't be written.** Write errors on the .sram, .flash and FMPAC.PAC files, drive B's image, Save Disk and Save Tape were ignored, and the save was treated as done. AmiMSX now shows a message back in the menu, keeps the save as unsaved and tries again on the next return to the menu. A save file that already exists is written over in place, so a full disk can't empty it first.
- **Save Game Settings** uses the Slot 1 cartridge's name. It used the last file opened, so a disk or a Slot 2 cartridge loaded after the game got the settings.
- **Disk BIOS (DSKIO): sectors past the end of the image** give a disk error (record not found). A write there went into the Amiga memory after the image. The WD2793 controller has the same check.
- **Known limit:** a 2 KB SRAM shows at several addresses (mirrors). Block copies and the LD (HL) and LD (nn),A stores reach all of them; the other stores (PUSH, LD (nn),HL, (IX+d), INC (HL), SET...) are seen at the other mirrors only after the next visit to the menu.

## 6.1 (15 Dec 2026)

- **Sound menu.** Sound Mix, FM Engine, Audio Filter, Sound Output and AHI Mode have moved from the Emulation menu to a new Sound menu between Emulation and Input. Saved settings are unchanged.
- **Accurate FM** (Sound > FM Engine: Fast / Accurate). Accurate is a 68k port of emu2413 1.6.4, bit-exact with it: the YM2413's own envelopes, rhythm sounds and the MSX's output filter after the chip. It needs a 68040 or 68060 (about a fifth of a 60 Hz frame on a PiStorm); on slower CPUs the item is greyed and Fast plays. Fast is the wavetable engine of 4.0 to 6.0 and stays the default.
- **AHI on the AGA screen.** Sound Output AHI now works on AGA as well as RTG. With an Emu68 HDMI mode, a requester warns that the sound is only heard if the AGA picture also goes out through the PiStorm's HDMI. Untested on real hardware.
- **AHI in every preset.** AHI is a Sound menu choice in all five presets, with Paula the default. The RTG AHI and Turbo R RTG AHI presets of 6.0 are gone; their settings files still load.
- **RTG display pacing with AHI.** On a 60 Hz display, a 60 Hz game is double-buffered and each frame is flipped in at the display's next refresh, so no frame is shown twice (the chipset's 60 Hz is 59.5 Hz on a PAL Amiga). 50 Hz games, Paula and AGA are paced as before.
- **AHI mode requester:** sized from the font's character width, so the full mode names fit on the big RTG menu (ahi-framework sndmode.s 74f1b99).
- **AHI's Paula driver:** a mode on paula.audio plays on Paula directly, as in AmiMasterGear. That driver needs the Amiga's audio interrupts, which AmiMSX holds while a game runs.
- **AHI module** updated to sndahi API 2 (ahi-framework e6006fa) for the Emu68 HDMI modes that mix in bursts.
- **Lilly's Saga on AGA: edges and scrolling.** The game scrolls with R#18 and covers the seam with sprites down both edges. The R#18 shift reached the copper before the sprite pointers, so a frame could show the new scroll under the old sprites. Now the shift, the sprite pointers and the line list change on the same Amiga frame, before the tiles are drawn (SCREEN 4, Sprites every frame, Smooth display off). Fast machines that keep up no longer jump back a tile every fourth frame.
- **Zanac EX Enhanced on RTG: scrambled frames.** RTG frames didn't clear the page-wrap line at the end of the frame, as the AGA copper list does, so about every 4.5 s a stale wrap event showed the playfield from the tile store for one frame.
- **YokoXevi** is no longer a known issue: its title colours and flickering logo (12 sprites, odd and even halves on alternate frames) are the game's own.

## 6.0 (12 Dec 2026)

- **AHI sound output** (Emulation > Sound Output: Paula / AHI; Emulation > AHI Mode: the mode line / Pick AHI Mode... / Automatic). AHI plays the Sound Mix (FMX + PSX: PSG, SCC with SCCMIX, FM, turbo R PCM) at 48 kHz (MIX48) as S16 stereo through ahi-framework's module (`Sound/ahi`: sndahi.s, sndmode.s, sndthaw.s, MIT). Play runs under Forbid; the OS gets the CPU in the frame-end wait (T-yield: StYield on the task's stack), INTEN and EXTER stay on through the takeover, and the interrupt exits request SOFTINT. Available with RTG in use and a 68040/68060 (else both items greyed: NM_ITEMDISABLED before the menus are made) and Sound Mix Mono or Stereo; AHI on the AGA screen is planned for a later release. Fallbacks to Paula (Classic, no ahi.device, the mode doesn't open, a rate other than 48 kHz, the stream stops in play) are named in the menu window's title after the game. Settings: byte 976 PrefAhi (0 Paula, 1 AHI), 977 unused, 978-981 PrefAhiMode (0 = AHI Prefs' default); a file from before 6.0 is shorter and loads as Paula, Automatic. `AHIMODE=OFF|AUTO|<ID>` (Shell, Lupa, ToolType) wins for the run; a menu choice drops it. `-DNO_AHI`: without AHI, byte-identical to the build before it. On Paula the AHI build runs the PSG mix without MIX48's per-sample work (PsxSample/PsxOutSide assembled twice, picked once a frame): WinUAE 68030/50, Lilly's Saga, Sound Mix Mono on Paula 81.3% of full speed against 81.6% without AHI; Classic (the 030 default) and Nemesis 2 (SCC) unchanged within run-to-run noise. Test switches: AHIID, AHISTATS, AHIREC, AHIPROGDIR.
- **Sound Mix Mono/Stereo with the SCC.** With Sound chip SCC or SCC+, Mono and Stereo now make the SCC's five voices in software (32-step waves, 12-bit period, 4-bit volume; on the SCC voice 5 plays voice 4's wave, on the SCC+ its own) and mix them with the software PSG into the 14-bit stream. Konami SCC games get their PSG drums and effects, which the SCC mode dropped. The pitch is exact (a 32-bit phase stepped by K / (P+1)); the Paula SCC, which gives P to the Amiga as its period, plays 5 to 15 cents flat. Checked bit for bit against a Python model (`tools/scc_synth.py`, `scc_check.py`) on SCC games, and against openMSX recordings (`scc_compare.py`). Classic keeps the Paula SCC, without the PSG. Build switch: `-DNO_SCCMIX` for 5.9's SCC.
- **MSX2: Japanese Machine (60 Hz) now runs at 60 Hz.** The MSX2 ROM set is a European one: its main BIOS boot code (7BD6h), the SUB-ROM's logo register pairs and the SUB-ROM's INIT table (RG9SAV) all set R#9 NT = 1 (PAL), and the option patched only the ID bytes 002Bh/002Ch, which none of them reads. With the option on, those three bytes now say NTSC, as on a Japanese MSX2, so 002Bh and R#9 agree; each is patched only where the code around it matches (not with C-BIOS). Off, the MSX2 is unchanged. The MSX2+ set is Japanese (R#9 NTSC already) and is unchanged either way, as is the MSX1. Build switch: `-DNO_R9FIX`.
- **Zanac EX: the title after a game over.** It showed VRAM page 1 with the play split. The title's VBlank handler reads S#0 once a frame; three reads of the same S#0 by the same IN counted as an idle poll and ended the line, so its S#1 read came late and saw FH. A read now counts as a poll repeat only within a line of the last, and S#1 shows FH with IE1 off only from the match to the next left border (288 VDP clocks, 316 in text modes), as on the V9938.
- **VDP: IE1 off to on drops a pending IE1-off FH.** The V9938 requests a line interrupt only for a match with IE1 on. Zanac EX Enhanced could take a line interrupt in its VBlank and lose the HUD for a frame.

## 5.9 (4 Dec 2026)

The MSX turbo R machine (AmiMSX Turbo R) is no longer beta. The known issues left are listed in the guide and the readme.

- **V9958: a YJK picture starts 4 dots right of the R#18 position**, as on the V9958 (openMSX: horizontal adjust + 4 with R#25 bit 3, re-synced at the next line). AmiMSX applied R#18 only, so SCREEN 10-12 pictures sat 4 dots left, and Criterion's planet band (SCREEN 12 with R#18 = 4) showed 4 dots left of the SCREEN 5 title below it. Fixed on AGA (bitplanes, 32-bit fetch, wide SCREEN 8 top, sprites) and RTG.

- **Turbo R, AGA: Criterion's planet band.** A SCREEN 8 top above a scrolling V9958 SCREEN 5 (R#26/R#27) only took the part of the scroll under 32 dots: the planet ended short on the right, slid, then jumped back. It now scrolls as SCREEN 5 does (64-byte rows, 32-bit fetch window, pointer step per scroll).

## 5.8 (3 Dec 2026)

Mostly the MSX turbo R machine (AmiMSX Turbo R, beta): a run of new turbo R games (PapaZero R, Criterion, Coaster Home Run R and Zero no Houkou R by suzuki-black, ASO, F-Nano 2, Zone Terra, Earth, Illusion City) against openMSX's FS-A1GT, then checked on a PiStorm A1200.

- **Turbo R: 512 KB of RAM** by default and in the Turbo R AGA and Turbo R RTG presets, as the FS-A1GT. With 256 KB ASO stopped with MSX-DOS 2's "Not enough memory" and Illusion City had no FM/MIDI music box. AmiMSX keeps 256 KB.

- **Turbo R: Sound stays PSG+FM for every cartridge.** With no game settings, the menu turns PSG+FM into PSG for a cartridge without "OPLL" in its file (4.6). The turbo R has MSX-Music built in, and PapaZero R, Criterion and Coaster Home Run R play FM without that text, so they lost their music. Konami SCC cartridges still get the SCC.

- **Turbo R: the R800's VDP wait.** The S1990 holds the R800 on ports 98h-9Bh until 62 ticks of 7.16 MHz have passed since its last VDP access (openMSX, measured on a real turbo R); the Z80 is not held. ASO's line interrupt now changes the display after the VDP's last line, as on the FS-A1GT, and its bottom HUD shows.

- **R800 MULUW** left part of the product where the next LD rr,(nn) took its address from: ASO copied its sprites from the wrong place and crashed. Title and play now run.

- **Turbo R disks:** the GT disk ROM's DOS1 bank (bank 3) is hooked like banks 0-2, so a disk with a DOS1 boot sector boots (Zone Terra). Disk reads into page 1 go to the RAM in RAMAD1, not to the disk ROM's slot (MSX-DOS 1 loading a long .COM file, F-Nano 2's race data).

- **The phantom drive B:** with one drive, the disk ROM reports two logical drives (A: and the phantom B:, one with CTRL held at boot) as real disk ROMs do, and B: uses drive A. F-Nano 2 maps its memory by that count.

- **Screen modes mixed in one frame** (turbo R build): SCREEN 4, 5 and 3 bands (F-Nano 2's race: HUD, scenery with SP2, road) and SCREEN 3 above SCREEN 5 (PapaZero R's 3D view and HUD), each with its own sprites; on RTG, R#1 above a second split (F-Nano 2's course map); on AGA, a pattern table split keeps its line's R#2/R#23.

- **SCREEN 12 above SCREEN 5 on AGA** (Criterion's title): the 32-bit fetch at the split line gets its own display window, and the 32-bit fetch comes back once the splits stop (Criterion's stage was sheared, with the playfield about 30 dots right).

- **Line interrupts** (all machines): with IE1 on, the request now stays up until S#1 is read, as on the V9938/V9958, so a game that has interrupts off at its line gets the split at its EI. PapaZero R's score bar was empty in some frames.

- **Port 98h reads** in SCREEN 5 plane layouts 1 and 2 and on RTG (all machines) left an address bit where the Z80 core takes the next one from: F-Nano 2's race froze after about two minutes.

- **LMCM** with NX or NY 0 now copies the full width or height, as the other block commands (all machines). Earth (1996) stopped on a black screen.

- **Sprite mode 2 by bands** (all machines): the sprite list's record size is set for the whole frame. Zero no Houkou R crashed at its stage card.

## 5.7 (30 Nov 2026)

- **Big menu on RTG**, as AmiPCEngine's, AmiGameBoy's and AmiMasterGear's (the shared rtgmenu kit): on a 1920x1080 Picasso96 mode, else 1280x720, the 640x212 menu layout is scaled into a 4:3 area of an output-sized screen, with the Pixel font at the screen's size, the logo redrawn hi-res and the menus' tick and Amiga key at the font's size. Without those modes, or with the line `Menu = Classic` in `PROGDIR:AmiMSX.config`, the tall menu as before. Built without it with `-DNO_BIGMENU`.

- **Title bar gadgets at the font's size** on the big menu: Intuition's own close and depth gadgets get the big title bar's height but keep their normal width. The menu's windows now draw their own (as Arnold's big menu). The main window has only a close gadget: it is alone on its screen, so its depth gadget did nothing. The screen bar's depth gadget flips the screen as before.

- **RTG screen mode choice** (Emulation > RTG Screen Mode): the first line shows the mode the next game plays in ("RTG 960x540 (auto)"), Pick Mode... opens a screen mode requester with the 16 and 32-bit modes AmiMSX can use, Automatic goes back to the automatic pick. The word or ToolType `RTGMODE=AUTO|<w>x<h>|<ModeID>` wins, then the saved mode (settings byte 972, 0 = automatic; an older file has 0), then the automatic pick. A mode that will not open falls back to the automatic one. "RTG not in use" and greyed on AGA. Uses the rtg-framework kit's rtgmode.s (MIT).

- **Credits box:** z00p under Juan's name, on every menu and the turbo R build.

## 5.6 (27 Nov 2026)

- **WD2793 floppy controller** (Philips-style, Slot 2): with the MSX Disk ROM in Slot 2 on the MSX, MSX2 or MSX2+ machine, the controller's registers at 7FF8h-7FFFh (status/command, track, sector, data, side/drive/motor at 7FFCh-7FFDh, IRQ/DRQ at 7FFFh) answer as the chip does: type I to IV commands, head position and index timing, read and write sector, read address, multi-sector, record not found, the side compare flag, lost data, force interrupt, and drive B on its own image. The ROM's own start-up now waits for the real head steps and restore, as on a Philips machine. Disk games still load through the ROM's trapped DSKIO. SymbOS 4.0 installs (SYMSETUP finds "Philips/Sony (WD2793) [Slot 2]") and runs, checked on a PiStorm A1200 (desktop, mouse, Control Panel, Task Manager). Not on the turbo R machine. Test program: FDCTEST.COM (25 records, checked against openMSX, where openMSX is right).

- **RTG: HMMC/LMMC across a frame end.** On RTG, SCREEN 5/7 VDP commands draw in the AGA planes and the marked bands go back to VRAM at the frame end. A CPU transfer still running then kept drawing in the planes with its bands no longer marked, so those bytes never reached the RTG picture (SymbOS icons missing or half drawn on RTG). Its bands now stay marked until it ends.

- **Blitter waits read BBUSY twice** before polling it (the VDP command blits and the double buffer). On a PiStorm one dummy read was not always enough: the next plane's blit was set up over one still running, and a SCREEN 7 fill lost a bit-plane below its first two lines (SymbOS desktop colour 7 read back as 3: red instead of blue on RTG). WinUAE marks the blitter busy at once, so it never showed there.

- **RTG blended scanlines round down**, the same as the other emulators in the set (Arnold's RTG).

- Test hook D2=<a>[|<b>] (Lupa/command line): after the first run's Help, load these disks and power on again with the same key script.

## 5.5 (25 Nov 2026)

- **Joystick as Mouse** (Input menu): the joystick port's joystick or pad becomes an MSX mouse in the MSX port it feeds (A, or B with Swap Joystick Ports), for games that read the mouse themselves (MSX Legends: R#15 pin 8 clocked four times a read, nibbles X high, X low, Y high, Y low, then the value negated; it reads none of the BIOS mouse calls, so the old GTPAD mouse can't reach it). Each edge on the port's pin 8 gives the next nibble of the count since the last read (8 bits, left and up count up, as an MSX mouse); a read starts after four edges, a pause of 8 lines or a new frame, and the first edge takes the count. The directions move it one dot a frame at first and up to 6 while held (40 frames), in quarter dots; fire 1 and 2 are the left and right buttons. At most 64 dots wait for a game that doesn't read it. Saved with the settings (a new byte at the end of the settings file; older files leave it off) and in a game's own settings (byte 15: 1 on; the FFh that 4.4-5.3 wrote there reads as off). MSX Legends now goes past its title screen to the game.

- **Mouse as MSX Mouse** (Input menu): the Amiga mouse in port 1 (JOY0DAT) becomes an MSX mouse in MSX port A, through the same pin 8 nibble reads as Joystick as Mouse; the joystick moves to MSX port B (Swap Joystick Ports turns both round). The counter changes since the last frame are added up (8-bit, so fast moves don't wrap), with left and up counting up; the left and right mouse buttons are the MSX mouse buttons. It takes over from Joystick as Mouse when both are ticked. Saved with the settings (a new byte after Joystick as Mouse) and in a game's own settings (byte 15 bit 1). Checked in WinUAE (MSX Legends: still at rest, moves, New Game opens the scenario screen); not yet tried on a real Amiga.

- **Known issue:** a mouse in MSX port B (either option with Swap Joystick Ports) drifts down and right and doesn't follow the moves. MSX port A is fine.

## 5.4 (23 Nov 2026)

- **Sound Mix with Sound chip PSG.** Mono and Stereo now also play Sound PSG (they were for PSG+FM only): the FMX engine runs for the mix alone, without FM voices, and the menu item is now just "Sound Mix". With the default (Mono on a fast CPU) PSG games on PiStorm and BigMig get the software PSG, as PSG+FM games already did. A channel whose tone and noise are off gives its volume as a level, as on the YM2149, so digitised sound through the volume registers is heard: Puzzle Mania XXXL's music (registers 8-10 written about 8,000 times a second, 0 OPLL writes) was silent on Sound PSG, because Classic sets the Paula volume to 0 when a channel's tone is off. On the turbo R the PCM is mixed in too, as with PSG+FM. Classic is unchanged and still drops it.

- **Cartridges up to 16 MB** (was 4 MB: 256 banks of 16 KB). ASCII 16K-X already took 12-bit bank numbers; its flash saves now cover the chip's 8 MB (128 sectors of 64 KB, were 64). Neon Horizon (8 MB) plays; MSX Legends (8.6 MB) reaches its title screen (it needs a mouse to go further). The whole ROM is loaded into memory (about 1.6% more for the page layout), so 8 and 16 MB cartridges need that much free RAM; the message is now "Not enough memory for this ROM". The 68030/50's 4 MB games run the same code as before.
- **NEO-16 mapper** (MSXgl's NEO mapper specification 1.2): three 16 KB banks at 0000h, 4000h and 8000h with 16-bit segment registers at 5000h, 6000h and 7000h (address bits 13-11 pick the register, bit 0 the byte; 14-bit segments), C000h-FFFFh empty, every bank segment 0 at reset. Mapper menu item NEO-16, file-name tag [NEO16]. Puzzle Mania XXXL (16 MB) reaches its puzzles as in openMSX; XXXS runs, but its pictures show in repeated bands (see the known limits). NEO-16 can't be remembered with "Remember Mapper for This ROM" (the saved mapper has three bits); it is found by its signature.
- **Mapper from the ROM header:** after the file-name tag and before the guess, a signature at ROM offset 10h picks the mapper: "ASCII16X" (the ASCII16-X specification asks for it) or "ROM_NE16" (required by NEO-16).

- **MSX-Music rhythm mode: the five drums.** Register 0Eh bit 5 gives channels 7-9 to the drums. Bass drum and tom-tom are table voices at twice the gain, as on the chip; hi-hat, snare and cymbal are one loop on the chip's phase bits and noise (as emu2413, MIT). Keys follow the chip: 0Eh or the channel's own key bit. Within about 2 dB of emu2413 per drum. On every CPU.
- **Channels 7-9 aren't instruments in rhythm mode.** AmiMSX went on playing them, so Illusion City's drum pitch slides on channel 7 came out as a harsh 6 to 2.6 kHz sweep every 1.1 s (A1200 report, 21 Nov).
- **FM 2x mix (68040/68060 with Smooth display on).** The voices are mixed at twice the rate, interpolated, then a half-band filter. High notes play a table with 1-5 octaves less, made when first wanted and kept in 128 slots, so bright instruments no longer fold their overtones back into the audible band; the carrier's vibrato is stepped once a frame. The modulator's attack at rate 15 decays from the key-on (Illusion City, instrument 12). Illusion City's loud section against openMSX: 8.60 to 6.64 dB spectral error. Cost on a 68060: about +0.1 to +0.2 points of a frame. On a 68030, a BigMig (its core reports a 68020) or with Smooth display off, FM plays as before apart from the drums.
- **FM on PAL: the beam line is read until two reads agree.** A long read of the beam position across line 255 to 256 gave line 0: a false frame wrap, PAL measured as NTSC, and Paula repeated a block every five frames. In WinUAE 203 of 400 measurements were wrong on the 68030 and 60 of 400 on the 68060; now none. In the FM code since 4.0.
- **Sound Mix (Mono, Stereo): the gain from each frame's own peak.** The automatic gain came down only after a frame had been written, against a soft knee, so loud notes and drums were squashed (Illusion City: 29 of 7,742 frames). The gain is now chosen from the frame's peak before it is written, comes down by a ramp that ends at the first sample that wouldn't fit, and goes up after 3 s of room (1.5 s for each further step); 1.5 dB steps, x0.25 to x4, no knee. WinUAE recordings match `tools/psg_synth.py` (class `Gain`) sample for sample, none at the rails. Loud pieces up to about 3 dB quieter than 5.3, quiet ones up to 2.2 dB louder.

## 5.3 (21 Nov 2026)

- **VDP status S#2: TR (bit 7) as the V9958 gives it** (measured in openMSX 21 on the FS-A1GT with a test cartridge). TR goes to 1 when an LMMC, HMMC or LMCM starts, stays 1 after an LMMC/HMMC ends and through later commands started by an R#46 write, and goes to 0 when R#44 is written with no command running, or after LMCM's last dot is read. AmiMSX gave 1 on every read (the "VDP Always Ready (TR bit)" setting, on in every preset), or with it off the busy bit of the read before. Fray (turbo R) waits for TR and CE to be 0 after each screen clear and stayed black after New Game. On AGA and RTG, normal and turbo R builds.
- **"VDP Always Ready (TR bit)" is gone** (off the menu since 4.7). Settings files keep its byte ($6E), which is ignored and written as 0.
- **VDP LINE ends when X leaves the screen, as on the V9938/V9958** (checked against openMSX's VRAM). On AGA a line running past the right or left side wrapped to the other side and was drawn back across the row, and the long and short sides went through the mode's size mask (NX 256 drew one dot). F-1 Spirit 3D Special draws its road shapes with such lines when a course loads, and the far road copied from them showed as a flat grey slab at the horizon with the kerb signs on it. RTG already drew LINE this way.
- **ASCII 16K-X flash saves.** The cartridge's flash chip (an S29GL064S used 8 bits wide, as openMSX has it) takes the game's commands in Slot 1: program, buffer program, sector and chip erase, autoselect, CFI and reset. Illusion City's translation saves with Load/Save > Flash ROM. As with the flash Konami SCC cartridges, the changed sectors go to `<cartridge>.flash` next to the ROM when you return to the menu, and are read back when the cartridge is inserted in Slot 1; the ROM file is never changed. Checked against openMSX: the same `.flash` contents after the same saves, and openMSX saves load. Not done: the status register (70h), suspend/resume, Slot 2. On AGA and RTG, normal and turbo R builds.
- **FM-PAC cartridge with its battery SRAM.** An FM-PAC ROM ("AB" and "PAC2OPLL" at 0018h, 16 or 64 KB, such as AmiMSX 2's FM Pac.ROM) in Slot 1, or in Slot 2 with Disk ROM None, is the FM-PAC: its ROM banked by 7FF7h, its 8 KB SRAM (4Dh/69h in 5FFEh/5FFFh map it at 4000h-5FFDh; 5FFEh/5FFFh read back 4Dh/69h, 6000h-7FFFh reads FFh), 7FF6h enable (bit 4 locks the SRAM out), 7FF4h/7FF5h the OPLL. It brings FM: Sound PSG plays as PSG+FM (SCC and SCC+ stay). Without one, MSXMUSIC.ROM in an empty Slot 1 with Sound PSG+FM is an FM-PAC as well, so disk games can save to it. One FM-PAC at a time: a cartridge wins, Slot 1 first. Register writes reach it through the hooked 8-bit writes and LD (nn),HL. The SRAM is saved to PROGDIR:FMPAC.PAC in openMSX's fmpac.pac format ("PAC2 BACKUP DATA" + 1FFEh bytes), read once at start, written in the menu only when changed; a raw file without the header is read too. Checked against openMSX with test media (tools/make_pactest_dsk.py, --rom for the cartridge in either slot): the same reads and the same file after two runs; Illusion City on the turbo R finds the FM-PAC in Slot 2 and keeps its Flash ROM saves. Normal and turbo R builds; left out with NO_PACSRAM.

## 5.2 (18 Nov 2026)

- **F-1 Spirit 3D Special (MSX2+) plays.** The title (SCREEN 8 to SCREEN 5 in mid-display, then plain SCREEN 5: the SCREEN 5 planes are rebuilt when the splits stop), the second and third photos (SCREEN 5 to SCREEN 12 mid-frame: the same for SCREEN 8, and all of SCREEN 8 is converted again when the render mode becomes SCREEN 8), Game Disk B after a visit to the menu (Continue no longer runs the V9958 power-on reset: R#25-27 and the SCREEN 5 layout are kept, as on a real MSX), the sky and stands in the bends (with SP2 and R#2 bit 5 clear a line is the even page twice, scrolled by R#26; those lines showed the odd page in the right part) and the player's car (below).
- **Sprite bands keep their own pattern table (R#6).** Each band of a frame drew its sprites with the pattern table in force at the frame's end; F-1 Spirit 3D Special's car (R#6 = 1Fh) used the dashboard's. On AGA and RTG.
- **Sprite tables drawn by VDP commands in SCREEN 5** (colours and attributes) are brought in from the bitplanes at each band, not only at the frame's end. The car's colours, rewritten with HMMM every frame, stayed transparent; Zanac EX's colour-cycling sprites showed each colour a frame late.
- **MSX2+ YJK and YAE modes (SCREEN 10-12)**, on AGA and RTG: each 4-dot group is shown in the nearest of SCREEN 8's 256 colours; YAE dots with bit 3 set take the palette. R#25 is taken over the whole frame. ZeroNoHoukouR's SCREEN 12 title is right. Not done: sprites with palette colours over YJK, more than 256 colours on RTG.
- **ASCII 16K-X mapper** (Slot 1/2 Mapper, ROM database code 7, file tags `[ASCII16X]` and `[ASCII16-X]`): up to 4 MB, 12-bit bank numbers, registers in the upper 8 KB of any page, both banks mirrored. MSX Translations' big ROMs such as Illusion City use it.
- **VDP status S#2: HR and VR read as the V99x8 gives them** (measured against openMSX with a test cartridge, tools/make_hrtest.py). HR is 1 from the right border (FH) for 52 Z80 cycles, 68 in the text modes, on every line, and R#18 moves it with FH; VR is 0 for the display lines plus one, so 193 or 213 lines by LN. AmiMSX had HR as the last 42 cycles of each line in every mode, a 256-cycle period on the long last line, and VR 0 for 212 lines whatever LN said. Games that poll S#2 see the real VDP's timing: Snake and Rhino in the Sketchbook now finds VR set after F, takes the MSX2 path and loads its own pale palette, as in openMSX; Space Manbow syncs its OTIRs on HR's falling edge, now 52 cycles into the line. Normal and turbo R builds (the turbo R in R800 ticks).
- **Z80: an LDIR or LDDR that overwrites its own opcode** stops there and the opcode is fetched again, as a Z80 does after every step. Illusion City clears memory with an LDIR that zeroes itself; it now loads its files and reaches its start menu (on the turbo R, as openMSX).
- **The AGA 030 preset is for MSX and MSX2 games.** MSX2+ and turbo R games are too heavy for a 68030/50; use the AGA or RTG preset on a fast CPU.

## 5.1 (16 Nov 2026)

- **Two programs, named for what they run:** `AmiMSX` is the emulator without the turbo R (5.0's `AmiMSX030`), for every CPU, started by the AGA 030, AGA and RTG presets; `AmiMSX Turbo R` adds the MSX turbo R machine and is started by new **Turbo R AGA** and **Turbo R RTG** presets (the AGA and RTG presets with the turbo R machine). AmiMSX Turbo R always starts as the turbo R (the MSX2+ without the firmware) and keeps its settings in `S:AmiMSXTurboR.prefs`, so AmiMSX's `S:AmiMSX2.prefs` is left alone. The preset icons are wider, shaped like MSX cartridges; the turbo R ones say "turbo R" on the label. The turbo R support makes every machine a little slower on every CPU (1-5% on MSX2/MSX2+ games on a 68030/50, all in the Z80 core), so the AGA and RTG presets no longer carry it. Scripts that started `AmiMSX030` should start `AmiMSX`; ones that start turbo R games, `"AmiMSX Turbo R"`.
- **Emulation > Speed: Overclock in steps.** Overclock +10%, +25% and +50% give the MSX that much more Z80 time per frame at most; Overclock (Max) is the old Overclock (all the spare time), and No Limit is unchanged. Settings files keep their meaning (0 Normal, 1 Max, 2 No Limit; 3-5 the new steps).

## 5.0 (15 Nov 2026)

- **MSX turbo R machine (beta):** Machine **MSXtR** in the main window is a Panasonic FS-A1GT: the R800 CPU with its own instruction timing and the MULUB/MULUW multiply instructions, BASIC 4.1 and MSX-DOS 2.31 from the machine's firmware, the S1990, the E6h timer, PCM (ports A4h/A5h) and the GT's clock chip. The firmware is not included: AmiMSX loads `Roms/fs-a1gt_firmware.rom` (4 MB, the FS-A1GT's firmware, named as openMSX names it) from its drawer, and the kanji font `Roms/fs-a1gt_kanjifont.rom` (256 KB) when it is there. Without the firmware, MSXtR is not offered and a turbo R machine saved in the settings runs as the MSX2+. With the firmware, MSX, MSX2 and MSX2+ are the machines of 4.9.1. Saved with the settings and in a game's own settings (machine 3); a disk in the disk database no longer lowers a turbo R in force to the MSX2. PCM plays only with Sound set to PSG+FM. The turbo R is labelled beta: see the known issues in the readme.
- **Two programs:** `AmiMSX` has the turbo R and is for PiStorm, BigMig and other fast CPUs (the AGA and RTG presets); `AmiMSX030` is the same emulator without it, for the 68030 (the AGA 030 preset). The turbo R needs a fast CPU: on a PiStorm A1200, S.T.G., Superiority Fighters and Turbo Blaster run at full speed on it.

- **KTRL CD32+ pad type** (Input > JoyPort 2 Pad, JoyPort 1 Pad), next to Standard and CD32 Pad. The CD32 reader is now the CD32 kit's (Afrotechmods / FAmiga): CD32 Pad clocks pin 6 from high, KTRL CD32+ from low, chosen per port. Nine bits are read; a port where all seven buttons read as pressed is a plain joystick. Settings files keep FFh for CD32 Pad and use 01h for KTRL CD32+ (older versions read 01h as CD32 Pad). Build switch NO_CD32KIT leaves it out.
- **A game on the command line or a project icon:** `AmiMSX [game] [AGA|RTG] [ONEGAME] [MENU] [PROFILE=030|FAST|AUTO] [PREFS=<file>]`, for scripts and launchers such as Lupa. A .dsk, .cas or cartridge is loaded as the menu would load it and powered on. ONEGAME quits when you leave the game; MENU stays in the menu. PROFILE picks the AGA 030, AGA or RTG preset's settings file. The word RTG inside a file name is not the switch, and a project icon without a file (a preset icon) is no game. Return codes: 0 normal, 5 fallback (also a turbo R in the settings without the firmware), 10 the game could not be loaded, 20 can't run. Before a game named this way starts, AmiMSX waits (up to about a second) until no key, mouse button or fire button is held, so the Return or click from the launcher isn't stuck down in the game. RTG asked for but not available shows "RTG not available: AGA" in the menu window's title. PROFILE=030 in `AmiMSX` uses the AGA 030 settings in that program (it doesn't start `AmiMSX030`: the two don't fit in chip RAM together). B=, R2=, P= and the regression key script work as before. Build switch NO_LUPA leaves it out.
- **MSX2+ SCREEN 4/5 splits with R#26 scrolling** (S.T.G. on the turbo R; the MSX2+ machine runs the same code): no more flashes. Every 37 frames, when the scroll value read 0 as SCREEN 5 began, the bitplanes changed layout and back (a doubled HUD, junk at the bottom, a pink playfield for 3-4 frames); and on about a quarter of frames the SCREEN 4/5 switches set the 64-bit fetch after the frame's 32-bit one (HUD rows sheared sideways, a red line at the bottom). A split keeps the layout and the 32-bit fetch now.
- **VDP POINT and SRCH** called from code at 2000h-3FFFh no longer lose their return address (Superiority Fighters stalled in its VS mode on the turbo R).
- **Joystick as Cursor Keys** (Input menu): the joystick port presses the MSX cursor keys, fire 1 Space and fire 2 M, for games that only read the keyboard (S.T.G.; diagonals are hard on a small keyboard). Saved with the settings (a new byte at the end of the settings file; older files leave it off).
- **turbo R kanji ROM:** the turbo R machine reads the FS-A1GT's kanji font, `Roms/fs-a1gt_kanjifont.rom` next to the firmware (optional), with JIS level 1 on ports D8h/D9h and level 2 on DAh/DBh, as openMSX; the Kanji ROM option still only concerns MSX2/MSX2+. Without the file the ports read FFh as before.

## 4.9.1 (15 Nov 2026)

- **Crash fix: SCREEN 2 sprite tables.** After drawing changed tiles, AmiMSX clears the flags of the sprite patterns it has converted. It found them through a register that by then pointed into the tile cache, so the 256-byte clear could land anywhere within 32 KB, over the emulator's own data. Nemesis 2 crashed after about two minutes of its attract loop on an A1200 (a 5.0 test build) and after 45 seconds in WinUAE (a 4.9 debug build). The line is in Juan's v3.1 source, so every 4.x release has it.

## 4.9 (14 Nov 2026)

- **Z80 DAA after INC A / DEC A** now gives the Z80's result. DAA worked the correction out again from the operation before it and the carry, but INC and DEC leave the carry alone, and an A of 0 before the operation read as no operation: DEC A from 00h then DAA gave 65h instead of 99h. Invasion of the Zombie Monsters keeps its lives in BCD and went from 00 to 65 lives instead of to the continue screen (issue #3). A test cartridge (tools/make_daatest.py: INC, DEC, ADD and SUB then DAA for every A, carry clear and set) matches openMSX on INC, DEC and ADD; two SUB cases still differ, as before.
- **Z80: ED C1, C9, D1, D9, C3 and F3** (with C4, CD, D5 and DD) do nothing, as on a real Z80. They ran the R800's multiply instructions, which only the turbo R has. openMSX's MSX2+ leaves every register as it was.
- **Disk: GETDPB** returns with carry clear, as the real disk driver does. The 4.x disk kernels don't look at it; the turbo R's DOS 2.31 does.
- **Preset icons renamed:** AmiMSX 030 is now **AGA 030**, AmiMSX PiStorm is **AGA**, AmiMSX RTG is **RTG**. The settings stay the same; each icon keeps its own settings file under its new name, so settings saved in the old icons are not carried over.

## 4.8 (10 Nov 2026)

- **Speed on the 68030/50.** Measured in WinUAE's cycle-exact 68030/50, which runs Lilly's Saga within a few points of a real Blizzard 030/50. PiStorm already ran these games at full speed: an A1200 speed log of Space Manbow shows 100% on 4.7 and 4.8 alike.
  - **SCREEN 8 to bitplanes:** AmiMSX keeps the 32 VRAM bytes it last converted for each 32-pixel block. A block whose bytes haven't changed since is already in the bitplanes and is skipped. A Power ON, a mode change or a return from the menu starts afresh. Uridium 2: 77% to 98.5% of full speed.
  - **SCREEN 4 below a table split:** the rows below a split are drawn line by line from VRAM. A row whose tiles and colours are the same as last frame is now skipped. Space Manbow's playfield is below its split: 75% to 79%.
  - **Frame waits:** a game that polls a flag set by the interrupt (`LD A,(nn)` / `OR A` / `JR Z`, also with `AND A`, `DEC A` or `INC A`) or counts passes until the next frame (`INC BC` / `CP (HL)` / `JR NC`) now skips whole passes of the loop at once. The registers and the count come out as if every pass had run, and the next interrupt lands on the same instruction. Lilly's Saga: 90% to 98%.

## 4.7 (7 Nov 2026)

- **Controller lag:** a press reaches the screen sooner on all three ways of showing the picture.
  - **RTG:** each frame is drawn as soon as it is emulated, not after the next frame tick. On a PiStorm A1200 over HDMI, from the input read to the end of drawing: 3 ms median (was about 29 ms).
  - **Smooth Display** (SCREEN 4, double buffered): the frame is drawn into the back buffer and committed as soon as it is emulated, so it is shown a frame sooner. On the A1200, from the input read to the screen: 2 VBlanks (was 3).
  - **The Amiga output, other modes:** the keyboard and joysticks are read just before the next frame starts instead of straight after the last one was drawn, as late as the slowest of the last 32 frames allows, with a margin. On the A1200 with a SCREEN 2 game, the read and the frame drawn from it fall in the same field for 88% of frames, about a field sooner than before. A 68030 has little time to spare, so little changes there. The sound is updated where it was.
- **Sound Mix** (Emulation > Sound Mix, for PSG+FM): **Classic** plays the PSG on Paula channels 0-2 and FM on channel 3, as before (FM from the left only, and FM takes the PSG's noise). **Mono** and **Stereo** make the PSG in software, noise included, and mix it with the FM into one 14-bit stream at the MSX's own balance, with a gentle automatic gain. Stereo puts PSG A, B and C left, centre and right, and the FM in the centre. Without a setting: Mono on fast CPUs, Classic otherwise. A change takes effect at the next Power ON or Reset. The mix costs CPU time: Lilly's Saga on WinUAE's 68030/50 runs at 72% of full speed with it (87% with Classic).
- **FM:** a fast decay stops at the sustain level instead of overshooting it (R-Type's harpsichord rang for a frame or two only). An attack that moves to a shorter curve ends cleanly. An automatic gain lifts quiet FM music: R-Type's was far quieter than the PSG.
- **Z80 block instructions** (LDIR, LDDR, CPIR, CPDR, INIR, INDR, OTIR, OTDR) stop at line ends as on a real Z80, so an interrupt can come between steps. Before, the whole loop ran at once and a line interrupt could come up to 16 lines late (Space Manbow 2's title split). CPIR and CPDR take 23 cycles a step (was 18). A test cartridge (tools/make_blktest.py, 14 tests) matches openMSX.
- **Emulation menu:** grouped as Speed, Japanese Machine (60 Hz) and Kanji ROM; Sound Mix and Audio Filter; RTG Scanlines and Amiga Video. Mask Screen Edges, Smooth Display and Compatibility are off the menu; their settings stay in the settings files, the presets and the per-game settings.

## 4.6 (3 Nov 2026)

- **MSX-Music detection:** with Sound on PSG+FM, games that scan for the MSX-Music ID now find it. It was never visible before: AmiMSX has no sub-slots, so "slot 0-2" did not exist. The ID is now in the RAM at 4018h of slot 3, the last slot games scan, with stubs behind it at 4110h for the ROM entry points (OPLL register writes work; the music driver is not there).
- **MSX-Music ROM:** a 16 KB MSXMUSIC.ROM next to AmiMSX is loaded, and with Sound on PSG+FM games find the real ROM, driver included: in Slot 1 if that is empty, otherwise a copy in the RAM of slot 3. R-Type's FM loader then offers SOUND: MSX-MUSIC with its FM music, and Gradius III Legends plays FM on a disk. AmiMSX doesn't include this ROM. The one tested has SHA-1 `6354ccc5c100b1c558c9395fa8c00784d2e9b0a3`, a dump from a running FS-A1WX or FS-A1WSX; the clean image of the same ROM, with FFh in place of the last 16 bytes, has SHA-1 `aad42ba4289b33d8eed225d42cea930b7fc5c228`.
- **R-Type** without that ROM stays on the PSG: its FM music uses the MSX-Music ROM's driver, so with either mapper slot on R-Type the ID is left out.
- **R-Type mapper:** a bank write only changes the live 8000h page when page 2 shows that slot.
- **MSX2+ and Slot 2:** the MSX2+ SUB-ROM's boot logo called 7A00h of its own slot, where the real machine has a Kanji driver. In AmiMSX that is the Slot 2 cartridge or the Disk ROM, so R-Type in Slot 2 stayed black. The call is gone.
- **Sprite mode 2, EC:** a sprite's EC bit comes from its first line with dots, not its first line. DEVA's hero has EC set on the blank rows above his head, so the whole sprite moved 32 dots left and the head floated away from the body.
- **Sound on DEVA:** Angelic Warrior DEVA uses a Konami SCC mapper but its music is FM, so the ROM database now stops it moving Sound to SCC. It keeps the Sound you have set.
- **PSG+FM only for games with FM:** FM takes the PSG's noise channel, so PSG+FM cost every other game its noise. With no game settings, a ROM with no "OPLL" in it now runs on the PSG, and goes back to your setting when it comes out. The ROM database holds the exceptions (Uwol looks for FM but never plays it). Save Game Settings still wins, and disks are not touched.
- **Sprite mode 2, MAG:** magnified sprites (R#1 MAG) are drawn at their real size on the Amiga output, as RTG already did. Shoulder Blade OVERDRIVE's title logo, OVERDRIVE and TRIGGER TO START are whole, and Neon Revenant's sprites have their right size. It costs that game speed on a 68030/50 (75% to about 60% in WinUAE's cycle-exact 030).
- **Uridium's status bar:** it is made of rows of 16x16 sprites 8 lines apart, each taking 18 lines of an Amiga sprite channel, so every second row found all eight channels busy and was dropped (score digits, lives, the logo's second colour). A sprite that finds no free channel is now placed again from its first row with dots.
- **SCREEN 8 display off on AGA:** a display-off line now turns the bitplanes off instead of recolouring 16 of the 256 colours, so it shows black. Space Manbow 2's title had a dim copy of its logo below the split.
- **Line interrupt flag during long instructions:** with line interrupts off, the flag is cleared on time while a long instruction (LDIR, INIR, OTIR) still runs. Space Manbow 2's title sometimes showed a whole frame with the bottom half's page and scroll from the top.
- **HMMC speed on AGA:** HMMC copies with IMP in SCREEN 5 and 7 write each plane's two bits at once, half the chip RAM writes, with the same result. Zanac EX in WinUAE's 68030/50: 90.7% to 93.8% of full speed on average, 73.9% to 81.0% at its slowest.
- `tests/slotscan.asm`: a test cartridge that prints what a game sees in each slot. In test runs, disk reads no longer light the power LED (the test harness reads it).

## 4.5 (31 Oct 2026)

- **Menus rearranged:** seven menus, grouped by task: Project (About, Save Settings, Save Game Settings, Forget Game Settings, Confirm Reset, Always Overwrite, Quit), Emulation (Speed, Japanese Machine, Kanji ROM, Audio Filter, Mask Screen Edges, Smooth Display, RTG Scanlines, Amiga Video, Compatibility), Input (joysticks, Joystick Port and Mouse Port pads, keyboard), Disks (was MSX Virtual Drive; Drive A and Drive B sub-menus, write protection and warnings moved here, real floppies in a sub-menu), Cartridges (Slot 1/2 and their mappers, renamed Generic 16K, Konami, ASCII 8K/16K, Konami SCC (strict)), Tape (Rewind Tape, Start New Recording) and Tools (Cheats and Pokes, Debugger, Lock Cheats and Debugger, Save Screen/Sprites as IFF, New Blank Disk). Every shortcut key is kept. Main window labels: Machine:, Display: (Auto), Draw: (1 Frame ... 5 Frames), Sprites ECS / 1 Frame, drives Off / Empty. Slot 2's Insert and the main window's Slot 2 button are always there: with an MSX Disk ROM set they ask to switch the Disk ROM off. Removed: Register, About's More button, the Imploder compressor (packed images still load), the dead registration windows, Save RAM (Slot 3) and the On Quit settings (quitting always puts back the Amiga's own display). Settings files keep every byte where it was; the old On Quit byte is ignored. The guide is rewritten for the new menus (old names in brackets) and says what each main setting does, when you'd want it and what it costs.
- **Emulation Speed moved to Emulation > Speed:** Normal, Overclock, No Limit (were Real MSX, Fast CPU, Turbo Mode in the main window; same setting in the prefs). The main window's row is now **Drive B:**, a button that loads drive B's image, with the image's name beside it, under Drive A:.
- **Disks by drive:** Disks > Drive A (Load, Save, Eject), Drive B (Load, and a new Eject). Tools > New Blank Disk now asks Drive A, Drive B or Cancel. Drive B's blank has no file behind it (no Save for drive B yet).

- **More modes on RTG:** SCREEN 6 and 7 (512 dots a line: one pixel wide and two rows tall at 2x, the same space as the other modes), SCREEN 0 in 40 and 80 columns (with the 80-column blink, in step with the Amiga output) and SCREEN 3 are drawn on RTG, so the MSX2 boot animation (SCREEN 6), MSX-BASIC and disk menus show on the RTG screen. Hard and blended scanlines work in them all. SCREEN 6 sprites take their colour as on the MSX (two colours of a 4-colour palette per sprite dot, as openMSX; the Amiga output shows them in one 16-colour colour). On a 1x RTG screen (under 544x460) the 512-dot modes show every other dot. Mode splits are drawn on RTG too, SCREEN 8 with another mode and the SCREEN 5/8 pair split included (Manbow 2's title, Uridium 2's status bar), and sprites show in the bands that have them on when the frame's main part has them off (Manbow 2's START, as on the Amiga output).
- **RTG scanlines menu and prefs:** the scanline choice has its own item at the end of the Options menu, **RTG scanlines**: Off, Hard 25%, Hard 50%, Hard 75%, Blended light, Blended, Blended strong (one ticked; the four ticks under Internal Emulation are gone). It takes effect at the next Continue or Power ON and is saved with Save Prefs (one byte at the end of the settings file; an older file without it keeps the old behaviour). At start a saved choice wins, then the `SCANLINES` ToolType, else Off. `SCANLINES=` also takes the words `blendlight`, `blend` and `blendstrong`; other percentages still work (no tick shown).
- **Blended scanlines (RTG):** as in the Arnold emulator, the row between two MSX lines is the mix of the line above and the line below (the last line mixed with itself), then 25, 50 or 75% darker, channel by channel, from the colours each line was really drawn with (per-line palettes, SCREEN 8 sprite colours). They need the 2x picture (a 1x screen gets hard scanlines) and about 230 KB more memory (hard scanlines if it can't be had). Only changed lines are redrawn, as before: a changed line costs one more row, its mix with the line above; the line under a changed line costs one row too.

## 4.5 beta (30 Oct 2026)

- **RTG display (beta):** a new preset, **AmiMSX RTG**, shows the MSX picture on a Picasso96 screen (the PiStorm's HDMI output, RTG boards) instead of the Amiga's own video output. The picture is drawn from the MSX video memory line by line, with each line's palette, scroll and mode-split events, sprites included, and every MSX dot becomes 2x2 pixels (the 960x540 mode first: an exact 2x on a 1080p display; else the smallest 16 or 32-bit mode that holds 2x, else 1x). The menu opens on RTG too, drawn at double height. RTG is switched on by the ToolType `RTG`.
- **Modes on RTG:** SCREEN 1, 2, 4, 5 and 8 (SCREEN 8 with its own colours and sprite colours, SCREEN 5 with the 100% Refresh option, as in every preset). Frames in other modes, and the SCREEN 5/8 split screens, go to the Amiga's output as before; the RTG screen keeps its last picture and goes black after 50 such frames in a row, so a game with an odd frame of its own (Lilly's Saga) doesn't flicker.
- **SCREEN 5 on RTG:** while the picture is on RTG, VDP commands and port 98h writes go straight to the MSX video memory; the AGA planes are rebuilt from it, block by block, only when a frame goes to the Amiga's output. This replaces a copy of the changed AGA planes back to video memory every frame, which cost most of the time in scrolling games on a PiStorm (Manbow 2's stage 1 ran at 70% of MSX speed). Barbarian's portraits and Bun-Ga-Rua's title text, which an HMMC running across a frame end could leave incomplete, are now complete.
- **Scanlines (RTG):** every second row of the 2x picture drawn darker, from dimmed copies of the colours. ToolType `SCANLINES=<n>` (n% darker, 0-90; `SCANLINES` alone is 50; the RTG preset has 50), and four ticks under Options > Internal Emulation: RTG scanlines Off, 25%, 50%, 75% (kept until AmiMSX quits; not in the prefs file yet).
- **Sprites (RTG):** sprite mode 2 patterns are read from the right 64 KB when the sprite tables are in the upper half of the video memory (Manbow 2's stars and ring).
- **R-Type:** Irem's R-Type cartridge type (16 KB banks; 4000h-7FFFh fixed to bank 17h, where the "AB" header is; a write anywhere in 4000h-7FFFh switches 8000h-BFFFh, as in openMSX). It is chosen by the ROM database (the 8 R-Type dumps, Quinpl included) or by hand: Cartridges > Slot 1/2 > Mapper > R-Type. R-Type no longer stops at "Cartridge ID AB not found" and plays, alone or in Slot 2 behind the R-Type FM loader in Slot 1 (with the MSX Disk ROM set to None).
- **About window:** shows the release date again (it said October 11th since 4.1).
- **Debug builds:** an RTG debug build (`-DRTGDBG`) draws a speed row over the picture (MSX frames, frames on RTG and AGA, spare time, and the time spent in parts of the frame, from the CIA-B time-of-day counter), read from a photo on real machines.

## 4.4 (27 Oct 2026)

- **Per-game machine:** an MSX2, MSX2+ or turbo R game without its own settings file starts on that machine (turbo R games on the MSX2+). ROMs are recognised by the ROM database (openMSX's software database, by SHA-1), disks by a new disk database (`AmiMSX4.diskdb`, by a quick sum of the image). File Hunter's MSXdev and homebrew games are in both databases, as MSX2 at most (File Hunter's machine is the player's choice, not a requirement). A game's own settings file now keeps the machine too. FM sound and the Japanese ID stay with the presets.
- **Cartridge SRAM:** the battery-backed save memory of the ASCII8 and ASCII16 SRAM cartridges (36 in the ROM database: Hydlide 2, A-Train, Xanadu, Deep Dungeon, Daisenryaku...), kept in `<cartridge>.sram` next to the ROM. The file is the raw 2 or 8 KB, the same as openMSX's, so a save can move between the two. Koei's SRAM cartridges are not done yet. (Lilly's Saga isn't one of them: the free MSXdev version has no saves; they are in the boxed edition.)
- **VDP commands:** SRCH is implemented (MSX-BASIC's PAINT in SCREEN 5 and up uses it), with S#2's BD bit and S#8/S#9. HMMV in SCREEN 5/6/7 keeps each dot's colour of the byte instead of filling with the low nibble (Pampas & Selene's health bars now match openMSX). SCREEN 8 PSET, LINE, YMMM, HMMC and LMMC write video memory; they used to draw on the screen only, and the next conversion undid them. The SCREEN 7/8 memory test (`tools/maptest.sh`) covers them all and matches openMSX byte for byte.
- **Speed:** SCREEN 8 on a 68030/50 is back to its speed before 4.3's memory layout (Uridium 2: about 74% of MSX speed in WinUAE's cycle-exact 030; 4.3 about 68%). VDP command copies work out their addresses once per row and copy by longs, and the sprite tables are copied only where a command changed them.
- **68040/060 (PiStorm, BigMig):** SCREEN 2 and 4 tiles are drawn by the CPU from a character cache in fast RAM, instead of one blit per pair of tiles with a wait for each. Lotus F3's road no longer judders on the PiStorm: every 4th frame, when the game shifts the whole name table, used to finish late. 68030 machines keep the blitter; the pictures are identical.
- **Bombaman:** the sprite ghosting on fast machines is gone (checked on an A1200 PiStorm and BigMig).
- **Tests:** a cartridge SRAM test (`tools/sramtest.sh`), and a frame-timing log in PERF builds for tests on real machines (`tools/read_hw.py`).

## 4.3 (26 Oct 2026)

- **SCREEN 7/8 video memory** is now stored as on the V9938, which interleaves its two 64 KB banks in SCREEN 7 and 8 (logical A at physical (A >> 1) | (A & 1) << 16). Data written in one kind of mode now reads back right in the other. Manbow 2's title screen draws in SCREEN 5 and shows a SCREEN 8 picture above it: the boxes over its logo and the stray line at the top left are gone.
- **Sprites in part of a split screen:** sprites switched on only below a split are shown (Manbow 2's "START" and its arrow). The overlay used to follow the sprite setting of the frame's larger part.
- **VDP command timing:** a command keeps S#2's CE (busy) bit set as long as on a V9938 (openMSX's per-access costs, slower inside the display window); the drawing itself is still done at once. Games that wait for a command now wait the real time: Jailbreak's HUD palette is restored in the border again, not on the last display line (the strip at the bottom of the playfield).
- **VDP commands:** the XOR, AND and NOT logical operations (and their T forms) draw right in the bitplane modes; Head over Heels Remake's menu letters are complete. SCREEN 8: LMMV applies its logical operation, HMMM/LMMM/HMMV/LMMV follow DIX/DIY, and POINT/LMCM read VRAM. SCREEN 5/7 command results reach VRAM before SCREEN 6/8 reuse the planes, and leaving SCREEN 7 writes back the right lines.
- **Z80 timing:** DAA takes 5 cycles (was 1), and a DD/FD prefix before a plain LD r,r' 10 (was 6). Checked against the Z80+M1 column of the timing table at map.grauw.nl: 957 of 959 instructions match (CPIR/CPDR still charge a flat 18 for the whole search).
- **Sprite collisions** (S#0 bit 5) are checked over the lines where sprites are on, not by R#8 at the moment the game reads S#0.
- **Tests:** a keyboard mapping test (`tools/keytest.sh`: every Amiga key through AmiMSX's table, read back by a cartridge), a Z80 timing test (`tools/make_z80time.py`) and a SCREEN 7/8 memory test (`tools/maptest.sh`, compared with openMSX byte for byte).
- **Speed:** SCREEN 8 games that switch modes every frame run a little slower on a 68030/50 (Uridium 2: about 67% of MSX speed in WinUAE's cycle-exact 030, was about 74%).

## 4.2 (21 Oct 2026)

- **Mask screen edges** (Options > Internal Emulation) is now a choice of **Off, 8 dots or 16 dots** at each side of the picture (default Off), kept in the prefs and in the per-game settings. A prefs or per-game file from 4.0/4.1 with the mask on reads as 8 dots. The edges are measured on the 256-dot picture (the display window is the picture's width; 4.0-4.1's "7 dots" really hid 10 at the left and 12 at the right).
- **Auto mask (scrolling games) is gone:** AmiMSX no longer masks the edges by itself when a game scrolls with R#18. It cut off the "1UP"/"2UP" score panel of Uridium 2, which openMSX and a real MSX show in full.
- **MSX2+ left mask (V9958 R#25 MSK)** is always shown on the MSX2+ machine, whatever the mask option says (with 8 or 16 dots the option's mask covers it).
- **Options menu:** the Audio filter and Smooth display items no longer run the PAL/NTSC screen handlers when picked (their menu handler entries were missing).
- **Quitting after a 60 Hz game:** Screen on Exit 'No Change' (the default) now puts the Amiga's own beam timing back (PAL on a PAL machine, from ExecBase's VBlankFrequency) and rebuilds the display. A 60 Hz MSX game sets BEAMCON0 to NTSC, AmigaOS does not restore it, and PAL screens opened afterwards ran at 59.3 Hz and lost their bottom lines (seen in other emulators started after AmiMSX).

## 4.1.2 beta (21 Oct 2026)

- **Z80 interrupts:** a pending interrupt is taken straight after the instruction that follows EI, as on a Z80; it used to wait for the end of the line, so a VBlank interrupt could split a pair of port 99h writes. Uridium 2's SCREEN 8 title picture is drawn right. Line interrupts are checked before VBlank there too.
- **Sprites:** magnified sprites (R#1 MAG) in sprite mode 1: Bit Logic's hero on the intro screen (two 16x16 magnified sprites, drawn unmagnified and so split), Popolon.
- **SCREEN 2/4 tiles:** a tile whose pattern or colour changed is redrawn in the same pass (after the cache update), not by the next frame's pass. The deferred mark (the inverted name in the name shadow) was lost when the game changed the name to its inverse meanwhile: Gradius 2 with the MSX2+ enhancement patch twinkles its star tiles ($FF) while moving them by names, and every star erased to $00 stayed on screen as a dot, in a grid at the tile period. A pattern or colour change now shows in its own frame too.
- **MSX2+ (SCREEN 5):** a game that never writes the V9958 R#26 coarse scroll is displayed exactly as on the MSX2 machine (the same plane layout, 64-bit fetch, modulo and window), so the display window matches the MSX2 machine (Pampas & Selene still looks different on an MSX2+: the game picks another video mode there). The wide layout and the 32-bit fetch are taken only once R#26 is written with a non-zero value (Gradius III Legends), and in a pair-split regime as before.
- **MSX2+ coarse scroll (SCREEN 5, 32-bit fetch):** the bitplane fetch starts at DDFSTRT $38, aligned to the 32-dot fetch unit, and the R#26/R#27 delay is computed as 0..31 for every layout. At DDFSTRT $40 AGA applies the BPLCON1 delay modulo 32 from the middle of a unit, so about half of every 32-dot scroll step showed the picture 32 dots to the right: the row's wrap copy appeared as a column at the left edge and the scroll jumped (Gradius III Legends; also in 4.1 and 4.1.1).
- **Screen pages (SCREEN 5-8):** a page switch (R#2) the game makes in the border is shown from the top of the picture: the copper list already on screen gets the new page's line-0 bitplane pointers, plus a pointer change a few lines below the beam when the picture has started. The switch used to show one Amiga frame late while the game's restore of the hidden page (HMMM) already landed in the visible planes, so on fast machines Barbarian's fighters and the goblin vanished or looked see-through every other frame.
- **Colours:** MSX 3-bit colour levels map to Amiga levels 0, 3, 5, 7, 9, 11, 13, 15 (white is $FFF; it was $EEE, every level a step dark), within 8/255 of openMSX; the MSX1 palette and SCREEN 8's fixed palette follow. Earlier "too bright" reports (Barbarian's sky, Popolon's floor) came from WinUAE's Direct3D output in test captures, not from AmiMSX.

## 4.1.1

- **CD32 pads:** a menu option per joystick port (Options: JoyPort 2 (Joystick) Pad, JoyPort 1 (Mouse port) Pad: Standard (2 buttons) or CD32 pad). With CD32 pad the port is read with the CD32 protocol every frame, forced, no ID check: red = MSX trigger A, blue = trigger B, yellow = Space, green = M, play = F1; the shoulder buttons do nothing. Standard is the plain two-button read, untouched. No auto-detection (4.0's probe failed on real pads and adapters: KTRL CD32, a Mega Multi adapter in CD32 mode). Both ports are read in one pass (~300 us a frame when either is set). Saved with the prefs and in a game's own settings (the per-game file grows by two bytes; 4.0/4.1 files still load).

## 4.1.1 beta (19 Oct 2026)

- **CD32 pads:** a menu option per joystick port (Standard / CD32 pad), saved with the prefs and per game; the auto-detection is gone. A CD32 port is read every frame without an ID check (red = fire 1, blue = fire 2, yellow = Space, green = M, play = F1); a pad that shows all seven buttons pressed (a plain pad, or an adapter in its standard mode) counts as released. The read keeps its registers in memory, not on the stack (the frame interrupt runs on the Z80 core's A7).
- **MSX2+ (SCREEN 5 wide layouts):** sprite tables rebuilt from the planes after a VDP command were read one line off (Pampas & Selene's sprite walking left).

## 4.1 beta (18 Oct 2026)

- **MSX2+ coarse scroll:** R#26 and the two-page scroll (SP2) in SCREEN 5 (wide plane layouts, 32-bit fetch on the MSX2+ machine) and in the tile modes (the name table rotated per row). Gradius III Legends scrolls as on an MSX2+ (set ROM: MSX2+).
- **Bitmap-pair mode splits:** SCREEN 8 over SCREEN 5 and 5 over 8, each part with its own planes and palette (Manbow 2's title screen).
- **Display:** the frame's bitplane DMA follows the BL bit at the top of the display, so a game that blanks the bottom of the screen no longer blanks the whole frame. Dead beam-timed bitmap handlers removed.
- **Sprites:** with sprites every frame, an R#8 "sprites on" write no longer re-positions the overlay with a stale R#18 adjust (Manbow 2's ship jumping back).
- **Smooth display:** a frame that runs late is dropped instead of shown twice, so the music keeps its tempo.
- **Z80:** BIT, IN r,(C), RLD/RRD, CPI/CPD/CPIR/CPDR and DAA flags; RETI leaves IFF alone; IM 0 goes to 38h; OUT (C),0; undefined ED and DD/FD opcodes as NOPs; interrupt and EX (SP),HL timings.
- **MVD drives** are write-enabled by default.
- **CD32 pads:** auto-detection is off (it failed on real pads and adapters); CD32 support returns as a menu option in 4.1.1.

## Emulation

### Z80

- **POP and RET** from tables in ROM read the right bytes across 256-byte page boundaries. Barbarian's fighters were corrupted.
- **RLD and RRD** on ROM read the ROM byte (the write is ignored, as on a Z80). Ianna unpacks its hero's graphics this way; every second pixel came out transparent, so the hero was drawn in stripes.
- **Flags:** NEG and CPL set the flags as a real Z80.
- **LD A,R** comes from emulated time, not the Amiga beam, so runs repeat exactly.
- **Timing:** M1 wait states are counted, and a line is the real 228 cycles.
- **D1 register:** scanline handlers no longer leak D1's high word (Barbarian's mode-2 hang).
- **Core audit** (`Docs/z80_audit.md`, against openMSX 21.0): IM 0 now behaves as RST 38h (it jumped to the NMI vector); RETI no longer enables interrupts; BIT sets P/V and S; IN r,(C), RLD and RRD set P/V to the parity; CPI/CPD set S, CPIR/CPDR set P/V and count their cycles; DAA's S, Z and P/V come from the result; OUT (C),0 and the undocumented ED duplicates (NEG, RETN, IM) exist; undefined ED and DD/FD prefixes cost their cycles; EX (SP),HL, RLD/RRD, the IXH/IXL forms and interrupt acceptance cost the right cycles. H and N are still not modelled. `tools/make_zex.py` makes a self-checking ZEXALL-style test ROM.

### VDP

- **Sprite collisions:** S#0 bit 5 is emulated (as openMSX's sprite checker). It is checked once a frame at the first S#0 read. The old menu option "Sprites collisions ON (always)", which reported a collision on every S#0 read (from before collisions were emulated), is gone: with real detection it only broke games, and a prefs file that has it set is ignored. L'Abbaye des Morts' soldiers no longer stick in the scenery.
- **5th sprite flag:** S#0 5S and the sprite number are emulated. Uridium's HUD split depends on it.
- **Mid-frame splits:**
  - sprite attribute snapshots;
  - SCREEN 4 table splits (Lilly's Saga);
  - SCREEN 5/4 mode splits;
  - mid-frame palette changes;
  - register splits: when R#8, R#18 or R#23 change during the display, the largest region's values are used. Uridium 2's HUD no longer hides the sprites, and Nemesis 3's enemies show. A table split ends a region too (Space Manbow, Zanac EX);
  - display off and on during the frame (R#1 BL): those lines show the border colour. Lilly's Saga no longer shows a stray line above its HUD;
  - table splits in 212-line mode render to the last line (Space Manbow's ground);
  - a table split on the line right after a mode split (the game's register writes straddled a line) moves to the mode split's line. Space Manbow at 60 Hz showed one garbage line at the edge of its HUD.
- **Speed in split-screen games:**
  - a SCREEN 4 table split now redraws only the longs that changed (Space Manbow in play: 68060 61% to 86-90% of real speed, 68030 56% to 71-81%);
  - leaving SCREEN 5 or 7 converts only the 16-line bands that VDP commands drew in since the last switch, not the whole bitmap;
  - the conversions between VRAM and the SCREEN 5/7 bitplanes use lookup tables (4 lookups per 8 pixels instead of 32 bit shifts). Space Manbow's pauses when it switches between SCREEN 4 and 5 are about a third to a half shorter.
- **Sprite mode 2:**
  - sprites are drawn in bands, each with its own R#23 (vertical scroll). Bands with sprites off (R#8 SPD) draw nothing, so Space Manbow's ship no longer lands on the ground row;
  - a new band starts at the line after a sprite register changes. Zanac EX's enemies no longer vanish near its status bar;
  - the EC bit.
- **Line interrupts:** with IE1 off, the line-interrupt flag (S#1 FH) is set for the matching line only, as openMSX does. Fixes Zanac EX's title. VR is set in the VBlank lines.
- **Mid-frame palettes:** MSX colour 0 with TP off shows the border colour on lines with palette changes, as it does elsewhere.
- **SCREEN 2 and 4:** the R#3 and R#4 table masks apply per screen block.
- **VDP commands:**
  - transparent copies (LMMM with TIMP, TAND, TOR, TXOR and TNOT) work;
  - LMMC no longer corrupts R#4.

### MSX2+ (V9958, phase 1)

- **The MSX2+ machine is back** in the ROM choices. Before, AmiMSX reported a V9958 for MSX2+ but emulated none of it, so games took their MSX2+ code path and half-worked.
- **R#27 fine horizontal scroll** (0-7 dots; sprites don't move) and **R#25 MSK** (the left 8 dots show the border colour) are emulated per display line. Space Manbow scrolls in 2-dot steps under a still score panel, as in openMSX; Nemesis 3 Enhanced, Chikubi Ninja and Pro Yakyuu Family Stadium use them too.
- **MSX2+ only:** both work on the MSX2+ machine alone. On MSX2 the registers are ignored as before, so MSX2 games are unchanged.
- **BIOS:** the MSX2+ BIOS gets the same ID patch as MSX and MSX2 (see Use Japanese ID).
- **R#26 coarse scroll and SP2:** the picture scrolls in 8-dot steps per display line on the MSX2+ machine, wrapping cleanly (Gradius III Legends: the scenery enters from the right), and SP2 (R#25 bit 0 with an odd page) shows the 512-dot two-page line (the Gradius 2 enhancement patch). SCREEN 5 keeps its planes in a wide layout for this (256 KB of chip RAM for the planes; VDP commands draw both copies); SCREEN 2 and 4 rotate the name table instead, so each coarse step redraws the tiles. Needs "Refresh 100% Graphics" (on by default). See `msx2plus_phase2.md`.
- **Not yet:** R#27's wrap at the right edge in the tile modes, R#26 in SCREEN 1/6/7/8, R#27 in SCREEN 2 (Salamander Enhanced) and the YJK modes (SCREEN 10-12). See `msx2plus_plan.md` and `msx2plus_phase2.md`.

### Sound

- **MSX-Music (FM):** the new sound chip "PSG+FM" emulates the YM2413 (FMX). Its 9 voices are built from per-instrument wavetables (the custom instrument is rebuilt on the 68k) and mixed into Paula channel 3; the PSG keeps channels 0-2. Games find MSX-Music through its signature in slot 0-2. The output matches a Python model, checked against openMSX, sample for sample. Cost in Lilly's Saga: about 6% of a frame on a 68060, 8% on a 68030.
- **FM lite:** a second choice that mixes only the 4 loudest voices (key-ons first). Lilly's Saga on the 030: 16 lines a frame instead of 24.
- **FM output:** Paula's AUD3 interrupt takes the next block from a ring of 8, which the emulation keeps two frames ahead. A late frame or two no longer runs the ring dry, and at 60 Hz (263-line frames) playback no longer drifts into the block being written. Both crackled.
- **Sample rate:** 15.6 kHz on a 68040/060, or with Smooth display on (fast CPUs that report a 68020/030); about 11 kHz otherwise.
- **PSG volume:** 3 dB a step, as the YM2149 (it was linear). Quiet notes, fades and echoes were far too loud (volume 7: -6.6 dB instead of -24 dB). The FM/PSG balance is within 1.4 dB of openMSX.
- **Audio filter:** see Options.

### Cartridges

- **ROM sizes:** 48 KB and 64 KB linear ROMs (no mapper) are supported, and so are 4 MB ROMs.
- **Mapper handling:**
  - the mapper is guessed as openMSX does;
  - banks wrap at the ROM's size;
  - KonamiSCC bank registers are decoded as on the cartridge.
- **8 KB ROMs** load as one 16 KB page, the 8 KB mirrored (Sink King, Nohzdyve, Kralizec 8K Tetris, Battle Tetris).
- **ROM database:** `AmiMSX4.romdb` gives the mapper by SHA-1 for 3,180 MegaROMs (from openMSX's software database, plus local extras). The order is: a saved mapper, then the database, then the file-name tag, then the guess. Each ROM is hashed once; the answer is cached in `AmiMSX4.romcache`. Uwol (ASCII8, guessed as Konami before) now plays.
- **Flash Konami SCC cartridges:** 7FFFh bit 4 enables AMD flash commands (program, 64 KB sector erase) on ROMs over 512 KB. Pampas & Selene now plays, and its saves are kept: the changed sectors go to `<cartridge>.flash` next to the ROM when you return to the menu, and are read back when the cartridge is inserted. The ROM file itself is never changed.

### Disks

- **Disk images** are read completely. A short read used to leave the MSX booting a partly empty disk (some disk demos failed at random); a file that can't be read in full is now an error.
- **Drive B virtual disk:** drive B can hold a disk image of its own (before, a virtual drive B shared drive A's image). Load it from the menu (MSX Virtual Drive > Load Disk File into drive B) or from the CLI (`AmiMSX <disk> B=<image>`). Plain 360/720 KB images. What a game writes to drive B's disk is written back to its image file when you return to the menu, as a real disk keeps it (drive A keeps the MVD quit requester).
- **Disk swap:** Left Amiga swaps the disks in drives A and B during play, and the power LED blinks. For "insert disk 2" prompts and two-disk games.

## Display

- **Sprite overlay double-buffered:** with sprites every frame, the overlay (Amiga hardware sprites) alternates between two buffers: each frame's sprites are drawn into the one not on screen and shown from the next frame, with that frame's playfield. One buffer, cleared and redrawn while on screen, tore and jittered on fast machines (Space Manbow's ship on BigMig), and a horizontal adjust (R#18) change moved the sprites a frame early.
- **SCREEN 4 sprites** are drawn before the tiles, so sprites and playfield change together. On BigMig the tile pass ends well into the next frame, and the main character of a scrolling game (Lilly's Saga, Bomberman) jittered against the scenery.
- **Torn sprites:** sprite pointers are not changed while the copper loads them (a column of the last pose or garbage on BigMig). With Smooth display on, the next sprite buffer is not drawn until the last switch has reached the screen (Lilly's Saga's hero was half drawn); the 030 skips that wait and keeps its speed.
- **Power ON and Reset** empty the sprite overlay. The last game's sprites used to stay on screen in the next one.
- **Palette changes** reach the screen at a frame start, through the copper, so a frame is never split between two palettes.
- **Blitter waits** read the busy flag once before the loop, as it may show a cycle late on fast CPUs. Lilly's Saga's transparent glyphs were drawn as solid blocks.
- **Smooth display** (see Options), with fixes for fast CPUs: It switches itself off in a game that plays MSX-Music (FM) until the next Power ON or Reset: a late frame costs a whole Amiga frame with it, and the music slowed (Lilly's Saga, Bombaman); without it a late frame is made up at once.
  - a frame that overruns keeps the last complete frame on screen (it showed a half-drawn one);
  - the copper list is never switched while the copper runs, and per-line lists are not rebuilt while on screen;
  - the first frame starts from a snapshot (Space Manbow's title logo showed over the first game frame on BigMig);
  - its state is cleared at Power ON and Reset, and a SCREEN 4 to 5 switch no longer shows one garbled frame.

## Options

- **ROM:** MSX, MSX2 and MSX2+ (see MSX2+ above).
- **Sound:** PSG, SCC, SCC+, PSG+FM and FM lite (see Sound above).
- **Per-game settings** (Cartridges > Slot 1 > Save game settings / Forget game settings): the sound chip, sprite refresh, the edge mask and the audio filter, saved next to the cartridge as `<cartridge>.prefs` and applied whenever that cartridge is inserted (menu or command line). A cartridge without one brings the global settings back, with the SCC sound chip for a Konami SCC cartridge (mapper SCC 1/2) when the global setting is PSG or PSG+FM. Ejecting the cartridge restores the global settings too. Save Prefs always writes the global settings.
- **Mask screen edges** (Options > Internal Emulation: "Mask screen edges (always)" and "Auto mask (scrolling games)"): hides 7 dots at each side of the picture, where games that scroll sideways in software redraw columns; a TV's overscan hid them on a real MSX. Auto, the default, masks once the playfield's R#18 changes from frame to frame three or more times within a second, and keeps the mask until Power ON or Reset; other games keep the full picture. A split that sets and restores R#18 within each frame (Galious Enhanced) is not a scroll and isn't masked. Both are stored in the prefs and in the per-game settings, so a game can be forced on or off.
- **Audio filter** (Options > Internal Emulation): keeps the Amiga's low-pass filter (the power LED bit) on while a game runs, which takes the hiss out of the 8-bit FM and PSG output. AmiMSX used the LED as a disk light and turned the filter off; with the option on, the LED just stays lit. On in the PiStorm preset; also saved per game.
- **Smooth display** (Options > Internal Emulation, "Smooth display (fast CPUs)"; on in the PiStorm preset): SCREEN 4 is double-buffered. Each frame is drawn off screen (tiles, HUD and mode-split strips, plane pointers, R#18/R#23, palette and sprite pointers) and shown complete at a frame start. On a fast Amiga the render still takes longer than the vertical blank (BigMig: 120-140 lines), so before, the tiles changed during the frame while the scroll registers and sprites changed at the next one, and the scenery jumped against the hero in scrolling games (Lilly's Saga, Space Manbow). It needs about 90 KB more chip RAM and some blitter time to keep the hidden buffer up to date, so it is off in the 030 preset, whose display path is unchanged. Other screen modes run as before.
- **CD32 pads** (joystick port, Amiga port 2): read with the CD32 protocol (pin 5 latches, pin 6 clocks, the buttons come in on pin 9), so a CD32-style pad such as the KTRL CD32 gives red = MSX trigger A, blue = trigger B, yellow = Space, green = M and play = F1; the shoulder buttons do nothing. The pad was detected by its ID bits and the port probed every 16 frames without one; the detection failed on real pads and adapters, so 4.1 switched it off and 4.1.1 replaced it with the per-port menu option (above). The timing uses CIA reads, so it is the same on a 68030 and a PiStorm.
- **Use Japanese ID (60 Hz)** (Options): the BIOS reports a Japanese machine and starts at 60 Hz, the machines most games were written for; with Frequence "From VDP" the display follows. Off: an international machine at 50 Hz. It applies to MSX, MSX2 and MSX2+; in v3.1 it changed only the ID bytes and kept 50 Hz. On in the PiStorm preset.

## From Juan's v3.2/v3.5 source

Juan sent his latest source (AmiMSX v3.2, with a v3.5 GUI from 2021). It has no emulation changes; these parts of it are in 4.0:

- **Freeware:** Project > Register does nothing, and About's "More" button (the old postal and web addresses) is disabled. The screen title reads "1994-2000/2009/2021 © GUS Entertainment", and the About box thanks Zener and Sandman, as in his v3.5.
- **No anti-crack counter:** v3.1 counted joystick polls and, with prefs byte $7F at $20 or more, silently turned the Z80's CALL nn into JP nn. Removed, as in v3.2.
- **Closing files:** no Close() call when no file is open.

## Robustness

- **Clean exits:** if the menu screen or main window can't open (low chip RAM), AmiMSX quits cleanly instead of crashing. On a machine without a 68020, "Continue" in the requester quits (it carried on and crashed).
- **input.device** is closed at exit, and a start-up that fails half way frees what it opened (the exit used a device that was never opened).
- **Workbench mode:** the audio interrupt (AUD3, used by the FM output) goes back to the OS while you are in Workbench mode and is taken again afterwards; the OS vector is saved and restored.
- **Blitter:** an OS blit that ends while AmiMSX takes over the blitter keeps its interrupt request.
- **About:** no gadget call when the About window failed to open.

## Defaults

- **Sprites every frame**, as on an MSX (the setting is still in the main window).
- **Mask screen edges:** Auto.
- **The Matra splash** is off (build with `-DSPLASH=1` to show it).

## System ROMs

- **AmiMSX2.data:** 4.0 ships the original data file (MSX, MSX2 and MSX2+ system ROMs, disk ROM and Kanji), as the earlier AmiMSX packages on Aminet did. Disks and MSX-BASIC work as before.
- **C-BIOS:** `tools/make_cbios_data.py` builds a data file from C-BIOS, a free BIOS that runs cartridges only (no BASIC, no disk ROM). AmiMSX recognises it and skips its SUB-ROM patches.

## Workbench

- **Presets:** two project icons, each with its own settings file:
  - **AmiMSX 030:** the low-spec target, an A1200 or similar with a 68030 at 50 MHz and fast RAM. PSG, PAL, sprites every frame.
  - **AmiMSX PiStorm:** PiStorm (Emu68), BigMig and other fast CPUs. PSG+FM, Frequence "From VDP" (60 Hz games at NTSC, full speed), Use Japanese ID (60 Hz), Audio filter and Smooth display.
- **No 68020 preset:** the A1200 preset of the test builds is gone. A stock 68020 A1200 is not a target; AmiMSX runs on it, but slowly.
- **ToolType `PREFS=<file>`:** chooses the settings file. A relative name is taken from the icon's drawer. Save Prefs writes to the same file.

## Building and testing

- **Assembler:** vasm 2.0f replaces Devpac III. `build.sh` refuses branches to `*+n`, after one crashed builds once the code moved.
- **Version:** "AmiMSX Emulator v4.0" in the menu title, `$VER`, About box and start-up banner, followed by a build reference (date and commit, from `tools/buildid.sh`).
- **Test hooks:**
  - `AmiMSX <cartridge> [keyscript]` inserts a cartridge in Slot 1 and powers on;
  - `AmiMSX <cartridge> MENU` inserts it and stays in the menu (settings, then Power ON); the Slot 1 label shows the file's name;
  - `P=<prefs file>` as the second or third argument loads (and saves) that prefs file, as an icon's PREFS ToolType does;
  - the key script drives the MSX keyboard and can freeze exact frames for capture (SNAP), or copy the MSX state at a frame without freezing (DUMP, `STATEDUMP` builds).
- **Debug builds:**
  - `TRACE` (instruction ring), `TRACELITE` (event ring only);
  - `PERF` (frame timing and profile; `PERFLOCAL` writes perf.bin to the current directory, for the Measure scripts);
  - `BANDCHK` (logs VDP commands and checks the SCREEN 5/7 band conversion);
  - `CORRCHK`, `HANGCHK` and `EXCCHK` (fault finding; `EXCCHK` restores the exception vectors on every exit).
- **Regression:** a tiered suite in WinUAE (smoke, feature, full), with captures compared pixel by pixel against accepted baselines.
- **Cross-checks with openMSX:** consecutive-frame bursts from both emulators (`tools/burst.py`, with `--machine` for the MSX2+), VDP register and palette logs, palette probes, and an overnight batch (`tools/overnight.py`).
- **Tester:** `winuae/AmiMSX-Tester.ps1`, a Windows launcher for playing in WinUAE (68030 or PiStorm-like speed) with one-click issue reports.

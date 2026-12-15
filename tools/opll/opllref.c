/* The C reference for the 68k OPLL engine (Sound/opll.s): emu2413 1.6.4
 * (tools/emu2413, MIT, Mitsutaka Okazaki) at the chip's own rate
 * (3579545 / 72 Hz: no rate converter), one update_output per chip sample,
 * driven by a binary write log (tools/opll_log.py). A PC tool only.
 *
 *   opllref [-r] [-p patches.bin] log.bin out.raw [samples]
 *
 * Writes, for each chip sample 0 .. samples-1 (default: the log's own end),
 * 15 big-endian int16: emu2413's mix (mix_output: the 16-bit sum of ch_out)
 * through the MSX's FM output filter, then ch_out[0..13] (melody 1-9, BD HH
 * SD TOM CYM) - the same layout as the 68k engine's check build. Each logged
 * write is applied before its sample.
 * The filter (the 68k engine's, Sound/opll.s): two one-pole low-passes at the
 * chip rate, fitted to the 1992 Illusion City CD (see msx_out).
 * -r: the mix itself, no filter (emu2413's, as the 68k engine's -DOPLLRAW).
 * -p: 152 bytes (19 x 8) replace the ROM bank (e.g. Nuked's, from stage 0).
 * Also prints the FNV-1a hash of the mix words (big-endian bytes), which
 * tools/opll/OpllTime prints in HASH mode.
 * (Debug) DUMPAT=k in the environment prints the slots before sample k.
 * Built with -DOPLL_SKIP=1 or 2 (opllref_exact, opllref_fast): emu2413 with
 * the silent-channel skips (see emu2413.c), and the share of channel-samples
 * skipped.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "emu2413.c"

/* The MSX's FM output filter: x = sum << 14, y1 += (x - y1) * 5/16,
 * y2 += (y1 - y2) * 35/64 (as arithmetic shifts, each rounded down), out
 * y2 >> 14. */
static int32_t lp1, lp2;
static int16_t msx_out(int16_t m) {
  int32_t d = (int32_t)m * 16384 - lp1;
  lp1 += (d >> 2) + (d >> 4);
  d = lp1 - lp2;
  lp2 += (d >> 1) + (d >> 5) + (d >> 6);
  return (int16_t)(lp2 >> 14);
}

static unsigned be32(const unsigned char *p) { return (unsigned)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3]; }

int main(int argc, char **argv) {
  const char *pat = NULL;
  int a = 1, raw = 0;
  if (a < argc && !strcmp(argv[a], "-r")) { raw = 1; a++; }
  if (a + 1 < argc && !strcmp(argv[a], "-p")) { pat = argv[a + 1]; a += 2; }
  if (argc - a < 2) { fprintf(stderr, "usage: opllref [-r] [-p patches.bin] log.bin out.raw [samples]\n"); return 1; }
  FILE *f = fopen(argv[a], "rb");
  if (!f) { perror(argv[a]); return 1; }
  fseek(f, 0, SEEK_END);
  long sz = ftell(f);
  fseek(f, 0, SEEK_SET);
  unsigned char *L = malloc(sz);
  if (fread(L, 1, sz, f) != (size_t)sz || sz < 12 || memcmp(L, "OPLG", 4)) { fprintf(stderr, "bad log\n"); return 1; }
  fclose(f);
  unsigned nw = be32(L + 4), end = be32(L + 8);
  if (argc - a > 2) end = (unsigned)strtoul(argv[a + 2], NULL, 0);
  const unsigned char *w = L + 12;

  OPLL *o = OPLL_new(3579545, 49716);
  OPLL_reset(o);
  if (o->conv) { fprintf(stderr, "converter active\n"); return 1; }
  uint8_t d[152];
  if (pat) {
    FILE *p = fopen(pat, "rb");
    if (!p || fread(d, 1, 152, p) != 152) { fprintf(stderr, "bad %s\n", pat); return 1; }
    fclose(p);
  } else {
    memcpy(d, default_inst[0], 152);
  }
  OPLL_setPatch(o, d);

  FILE *out = fopen(argv[a + 1], "wb");
  if (!out) { perror(argv[a + 1]); return 1; }
  unsigned i = 0, h = 2166136261u;
  unsigned long long skipped = 0;
  unsigned char fr[30];
  unsigned dumpat = getenv("DUMPAT") ? (unsigned)strtoul(getenv("DUMPAT"), NULL, 0) : 0xffffffffu;
  for (unsigned k = 0; k < end; k++) {
    if (k == dumpat) { /* (debug) the slots before sample k's writes */
      printf("eg_counter %u pm_phase %u am_phase %d lfo_am %u noise %06X rhythm %u test %u\n", o->eg_counter & 0xffff,
             o->pm_phase, o->am_phase, o->lfo_am, o->noise, o->rhythm_mode, o->test_flag);
      for (int s = 0; s < 18; s++) {
        OPLL_SLOT *q = &o->slot[s];
        printf("slot %2d st %u eg %3u tll %3u rh %2u rl %u sh %2u rks %2u type %u key %u sus %u keep %u fnum %03X blk %u vol %2d"
               " ph %05X pgout %4u out %d,%d upd %02X patch %d\n", s, q->eg_state, q->eg_out, q->tll, q->eg_rate_h, q->eg_rate_l,
               q->eg_shift, q->rks, q->type, q->key_flag, q->sus_flag, q->pg_keep, q->fnum, q->blk, q->volume, q->pg_phase,
               q->pg_out, q->output[0], q->output[1], q->update_requests, (int)(q->patch - o->patch));
      }
    }
    while (i < nw && be32(w + i * 8) <= k) { OPLL_writeReg(o, w[i * 8 + 4], w[i * 8 + 5]); i++; }
    update_output(o);
    mix_output(o);
#ifdef OPLL_SKIP
    for (int c = 0; c < 9; c++) skipped += o->skip[c];
#endif
    int16_t m = o->mix_out[0];
    if (!raw) m = msx_out(m);
    fr[0] = (uint8_t)(m >> 8); fr[1] = (uint8_t)m;
    h = (h ^ fr[0]) * 16777619u;
    h = (h ^ fr[1]) * 16777619u;
    for (int c = 0; c < 14; c++) { fr[2 + c * 2] = (uint8_t)(o->ch_out[c] >> 8); fr[3 + c * 2] = (uint8_t)o->ch_out[c]; }
    fwrite(fr, sizeof fr, 1, out);
  }
  fclose(out);
  printf("%u writes, %u samples, mix hash %08X\n", i, end, h);
#ifdef OPLL_SKIP
  printf("skip %d: %.1f%% of channel-samples (of 9 a sample)\n", OPLL_SKIP, end ? 100.0 * skipped / (9.0 * end) : 0.0);
#endif
  OPLL_delete(o);
  return 0;
}

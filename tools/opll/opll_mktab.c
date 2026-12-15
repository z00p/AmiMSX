/* Writes Sound/opll_tab.i: the constant tables of the 68k OPLL engine
 * (Sound/opll.s), taken from emu2413 1.6.4 itself (tools/emu2413, MIT,
 * Mitsutaka Okazaki) after its own initializeTables(), so they are the C
 * engine's numbers by construction. A PC tool only.
 *
 *   gcc -O2 -I../emu2413 -o opll_mktab opll_mktab.c -lm && ./opll_mktab > ../../Sound/opll_tab.i
 */
#include <stdio.h>
#include "emu2413.c"

static void words(const char *name, const int *v, int n, int per) {
  printf("%s:", name);
  for (int i = 0; i < n; i++)
    printf("%s%d", i % per ? "," : (i ? "\n\tDC.W\t" : "\tDC.W\t"), v[i]);
  printf("\n");
}
static void bytes(const char *name, const int *v, int n, int per) {
  printf("%s:", name);
  for (int i = 0; i < n; i++)
    printf("%s%d", i % per ? "," : (i ? "\n\tDC.B\t" : "\tDC.B\t"), v[i]);
  printf("\n");
}
static void longs(const char *name, const unsigned *v, int n, int per) {
  printf("%s:", name);
  for (int i = 0; i < n; i++)
    printf("%s$%06X", i % per ? "," : (i ? "\n\tDC.L\t" : "\tDC.L\t"), v[i]);
  printf("\n");
}

static unsigned steps(unsigned n, int k) {
  OPLL o;
  o.noise = n;
  update_noise(&o, k);
  return o.noise;
}

int main(void) {
  static int v[4096];
  static unsigned u[256];
  initializeTables();
  printf("; Sound/opll_tab.i: the 68k OPLL engine's constant tables (Sound/opll.s).\n"
         "; Made by tools/opll/opll_mktab.c from emu2413 1.6.4's own tables\n"
         "; (MIT licence, Mitsutaka Okazaki; Docs/LICENSE.emu2413). Do not edit.\n\n");

  /* exp: exp_table[x ^ 0xff] + 1024 (lookup_exp_table's t) */
  for (int i = 0; i < 256; i++) v[i] = exp_table[i ^ 0xff] + 1024;
  words("OpExpT", v, 256, 16);
  printf("\n");

  /* the log-sine waves with the sign in bit 13 (not 15): full, then half */
  for (int i = 0; i < 1024; i++) {
    int h = fullsin_table[i];
    v[i] = (h & 0x7fff) | ((h & 0x8000) ? 0x2000 : 0);
  }
  for (int i = 0; i < 1024; i++) {
    int h = halfsin_table[i];
    v[1024 + i] = (h & 0x7fff) | ((h & 0x8000) ? 0x2000 : 0);
  }
  words("OpWaveT", v, 2048, 16);
  printf("\n");

  /* tll_table[(block << 4) | fnum >> 5][KL] */
  for (int i = 0; i < 128; i++)
    for (int k = 0; k < 4; k++) v[i * 4 + k] = tll_table[i][k];
  words("OpTllT", v, 512, 16);
  printf("\n");

  for (int i = 0; i < 210; i++) v[i] = am_table[i];
  bytes("OpAmT", v, 210, 16);
  printf("\tEVEN\n\n");

  for (int i = 0; i < 64; i++) v[i] = pm_table[i >> 3][i & 7];
  bytes("OpPmT", v, 64, 8);
  printf("\n");

  for (int i = 0; i < 16; i++) v[i] = ml_table[i];
  bytes("OpMlT", v, 16, 16);
  printf("\n");

  /* envelope steps: [rate_h][rate_l][(counter >> eg_shift) & 15], with
     eg_shift as commit_slot_update sets it for that state */
  for (int att = 1; att >= 0; att--) {
    for (int h = 0; h < 16; h++)
      for (int l = 0; l < 4; l++) {
        OPLL_SLOT s;
        memset(&s, 0, sizeof s);
        s.eg_rate_h = h;
        s.eg_rate_l = l;
        if (att)
          s.eg_shift = (0 < h && h < 12) ? (13 - h) : 0;
        else
          s.eg_shift = (h < 13) ? (13 - h) : 0;
        for (int i = 0; i < 16; i++) {
          uint32_t c = (uint32_t)i << s.eg_shift;
          v[(h * 4 + l) * 16 + i] = att ? lookup_attack_step(&s, c) : lookup_decay_step(&s, c);
        }
      }
    bytes(att ? "OpAttT" : "OpDecT", v, 1024, 16);
    printf("\n");
  }

  /* the noise LFSR, k steps at once (k <= 9: the bits shifted out are the
     low k bits as they were): noise' = (noise >> k) ^ T[noise & (2^k - 1)] */
  for (int i = 0; i < 256; i++) u[i] = steps(i, 8);
  longs("OpNz8T", u, 256, 8);
  for (int i = 0; i < 128; i++) u[i] = steps(i, 7);
  longs("OpNz7T", u, 128, 8);
  for (int i = 0; i < 4; i++) u[i] = steps(i, 2);
  longs("OpNz2T", u, 4, 8);
  printf("\n");

  /* emu2413's YM2413 bank (OPLL_2413_TONE), 19 x 8 register bytes */
  for (int i = 0; i < 152; i++) v[i] = default_inst[0][i];
  bytes("OpRomT", v, 152, 8);
  return 0;
}

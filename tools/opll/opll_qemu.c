/* Linux m68k test driver for the 68k OPLL engine (Sound/opll.s, check build
 * -DOPLLCHK), run on the PC with qemu-m68k. A PC test tool only.
 *
 *   opll_qemu log.bin out.raw [samples]
 *
 * Replays the binary write log (tools/opll_log.py) exactly as
 * tools/opll/opllref does (each write before its sample) and writes the same
 * layout: 15 big-endian int16 a sample (the mix, then ch_out[0..13]).
 * Prints the FNV-1a hash of the mix words.
 * (Debug) DUMPAT=k in the environment writes the state block before sample k
 * to state.bin.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern void opll_init(void *state);
extern void opll_write(void *state, int reg, int value);
extern void opll_render(void *state, int samples, short *out);
extern const unsigned opll_size;

#define CHUNK 65536

static unsigned be32(const unsigned char *p) { return (unsigned)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3]; }

int main(int argc, char **argv) {
  if (argc < 3) { fprintf(stderr, "usage: opll_qemu log.bin out.raw [samples]\n"); return 1; }
  FILE *f = fopen(argv[1], "rb");
  if (!f) { perror(argv[1]); return 1; }
  fseek(f, 0, SEEK_END);
  long sz = ftell(f);
  fseek(f, 0, SEEK_SET);
  unsigned char *L = malloc(sz);
  if (fread(L, 1, sz, f) != (size_t)sz || sz < 12 || memcmp(L, "OPLG", 4)) { fprintf(stderr, "bad log\n"); return 1; }
  fclose(f);
  unsigned nw = be32(L + 4), end = be32(L + 8);
  if (argc > 3) end = (unsigned)strtoul(argv[3], NULL, 0);
  const unsigned char *w = L + 12;

  void *st = calloc(1, opll_size + 16);
  short *buf = malloc(CHUNK * 15 * sizeof(short));
  opll_init(st);
  FILE *out = fopen(argv[2], "wb");
  if (!out) { perror(argv[2]); return 1; }
  unsigned k = 0, i = 0, h = 2166136261u;
  unsigned dumpat = getenv("DUMPAT") ? (unsigned)strtoul(getenv("DUMPAT"), NULL, 0) : 0xffffffffu;
  while (k < end) {
    if (k == dumpat) { /* (debug) the state block before sample k's writes */
      FILE *d = fopen("state.bin", "wb");
      fwrite(st, 1, opll_size, d);
      fclose(d);
    }
    while (i < nw && be32(w + i * 8) <= k) { opll_write(st, w[i * 8 + 4], w[i * 8 + 5]); i++; }
    unsigned next = end;
    if (i < nw && be32(w + i * 8) < next) next = be32(w + i * 8);
    if (next - k > CHUNK) next = k + CHUNK;
    if (k < dumpat && next > dumpat) next = dumpat;
    opll_render(st, (int)(next - k), buf);
    for (unsigned s = 0; s < next - k; s++) {
      unsigned short m = (unsigned short)buf[s * 15];
      h = (h ^ (m >> 8)) * 16777619u;
      h = (h ^ (m & 255)) * 16777619u;
    }
    fwrite(buf, 30, next - k, out);
    k = next;
  }
  fclose(out);
  printf("%u writes, %u samples, mix hash %08X\n", i, end, h);
  return 0;
}

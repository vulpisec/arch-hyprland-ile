// Fond animé pixel art pour Wayland. Lit un .ilf : palette de 256 couleurs, puis des images
// compressées qui ne contiennent que ce qui change. Agrandit au plus proche voisin, sans GPU.
// SIGUSR1 : pause. SIGUSR2 : reprise.
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/signalfd.h>
#include <sys/timerfd.h>
#include <unistd.h>
#include <wayland-client.h>
#include <zlib.h>
#define namespace espace
#include "layer.h"
#undef namespace
#include "viewporter.h"

#ifndef BLOC
#define BLOC 12
#endif
struct entete { char m[4]; uint16_t w, h, fps, n; uint32_t pal[256]; } H;
static uint8_t *idx, *delta, *zbuf; static uint32_t *pos; static int fd, img = -1, pause_;
static struct wl_compositor *comp; static struct wl_shm *shm; static struct zwlr_layer_shell_v1 *ls; static struct wp_viewporter *vp;
struct ecran { struct wl_list l; uint32_t nom; struct wl_output *o; struct wl_surface *s; struct zwlr_layer_surface_v1 *z; struct wp_viewport *v;
  struct wl_buffer *b; uint32_t *px; int W, H, mw, mh, tr, pret, occupe, retard; uint16_t *mx, *my; };
static struct wl_list ecrans;

static void charge(int i) {   // applique l'image i sur l'image courante
  uint32_t len = pos[i + 1] - pos[i]; uLongf d = (uLongf)H.w * H.h;
  if (pread(fd, zbuf, len, pos[i]) != (ssize_t)len || uncompress(delta, &d, zbuf, len) != Z_OK) exit(3);
  if (i == 0) memcpy(idx, delta, d); else for (uLongf k = 0; k < d; k++) idx[k] ^= delta[k];
}
static void libere(struct ecran *e) { if (e->px) munmap(e->px, 4ul * e->W * e->H); if (e->b) wl_buffer_destroy(e->b); free(e->mx); free(e->my); e->px = 0; e->b = 0; e->mx = e->my = 0; }
static void relache(void *d, struct wl_buffer *b) { (void)b; ((struct ecran *)d)->occupe = 0; }
static const struct wl_buffer_listener bl = { relache };

// Peint les blocs modifiés ; tout = image complète
static void peint(struct ecran *e, int tout) {
  if (!e->pret || !e->px) return;
  if (e->occupe) { e->retard = 1; return; }
  if (e->retard) tout = 1, e->retard = 0;
  enum { B = BLOC }; int gw = (H.w + B - 1) / B, gh = (H.h + B - 1) / B; uint8_t sale[gw * gh]; memset(sale, tout, sizeof sale);
  if (!tout) for (int y = 0; y < H.h; y++) for (int x = 0; x < H.w; x++) if (delta[y * H.w + x]) sale[y / B * gw + x / B] = 1;
  int n = 0, y0 = 0;
  while (y0 < e->H) {
    int sy = e->my[y0], y1 = y0 + 1; while (y1 < e->H && e->my[y1] == sy) y1++;
    uint32_t *l = e->px + (size_t)y0 * e->W; const uint8_t *src = idx + sy * H.w, *sl = sale + sy / B * gw;
    for (int x = 0; x < e->W; x++) if (sl[e->mx[x] / B]) l[x] = H.pal[src[e->mx[x]]];
    for (int y = y0 + 1; y < y1; y++) for (int x = 0; x < e->W;) {   // recopie les seuls blocs modifiés
      int c = e->mx[x] / B, x1 = x; while (x1 < e->W && e->mx[x1] / B == c) x1++;
      if (sl[c]) memcpy(e->px + (size_t)y * e->W + x, l + x, 4ul * (x1 - x));
      x = x1; }
    y0 = y1;
  }
  int bx[gw + 1], by[gh + 1];   // bords des blocs à l'écran
  for (int g = 0, x = 0; g <= gw; g++) { while (x < e->W && e->mx[x] / B < g) x++; bx[g] = x; }
  for (int g = 0, y = 0; g <= gh; g++) { while (y < e->H && e->my[y] / B < g) y++; by[g] = y; }
  for (int g = 0; g < gh; g++) for (int c = 0; c < gw; c++) {   // une zone par suite de blocs modifiés
    if (!sale[g * gw + c]) continue;
    int a = c; while (c + 1 < gw && sale[g * gw + c + 1]) c++;
    if (bx[c + 1] > bx[a] && by[g + 1] > by[g]) { wl_surface_damage_buffer(e->s, bx[a], by[g], bx[c + 1] - bx[a], by[g + 1] - by[g]); n++; }
  }
  if (!n) return;
  wl_surface_attach(e->s, e->b, 0, 0); wl_surface_commit(e->s); e->occupe = 1;
}
static void tampon(struct ecran *e) {
  int W = e->tr & 1 ? e->mh : e->mw, Hh = e->tr & 1 ? e->mw : e->mh;
  if (W <= 0 || Hh <= 0 || (e->px && W == e->W && Hh == e->H)) return;
  libere(e); e->W = W; e->H = Hh; size_t t = 4ul * W * Hh;
  int m = memfd_create("ile-fond", MFD_CLOEXEC); if (m < 0 || ftruncate(m, t)) exit(4);
  e->px = mmap(0, t, PROT_READ | PROT_WRITE, MAP_SHARED, m, 0); if (e->px == MAP_FAILED) exit(4);
  struct wl_shm_pool *p = wl_shm_create_pool(shm, m, t); e->b = wl_shm_pool_create_buffer(p, 0, W, Hh, W * 4, WL_SHM_FORMAT_XRGB8888);
  wl_buffer_add_listener(e->b, &bl, e); wl_shm_pool_destroy(p); close(m); e->occupe = 0;
  e->mx = malloc(2 * W); e->my = malloc(2 * Hh);
  double k = (double)W / H.w, k2 = (double)Hh / H.h; if (k2 > k) k = k2;   // remplit l'écran, centré
  for (int x = 0; x < W; x++) { int v = (x + .5 - W / 2.) / k + H.w / 2.; e->mx[x] = v < 0 ? 0 : v >= H.w ? H.w - 1 : v; }
  for (int y = 0; y < Hh; y++) { int v = (y + .5 - Hh / 2.) / k + H.h / 2.; e->my[y] = v < 0 ? 0 : v >= H.h ? H.h - 1 : v; }
}
static void conf(void *d, struct zwlr_layer_surface_v1 *z, uint32_t serie, uint32_t w, uint32_t h) {
  struct ecran *e = d; zwlr_layer_surface_v1_ack_configure(z, serie); if (w && h) wp_viewport_set_destination(e->v, w, h); tampon(e); e->pret = 1; e->occupe = 0; peint(e, 1); }
static void efface(struct ecran *e) { if (e->z) zwlr_layer_surface_v1_destroy(e->z); if (e->v) wp_viewport_destroy(e->v); if (e->s) wl_surface_destroy(e->s); e->z = 0; e->v = 0; e->s = 0; e->pret = 0; libere(e); }
static void ferme(void *d, struct zwlr_layer_surface_v1 *z) { (void)z; efface(d); }
static const struct zwlr_layer_surface_v1_listener zl = { conf, ferme };
static void ogeo(void *d, struct wl_output *o, int32_t x, int32_t y, int32_t a, int32_t b, int32_t c, const char *m, const char *n, int32_t t) { (void)o;(void)x;(void)y;(void)a;(void)b;(void)c;(void)m;(void)n; ((struct ecran *)d)->tr = t; }
static void omode(void *d, struct wl_output *o, uint32_t f, int32_t w, int32_t h, int32_t r) { (void)o;(void)r; struct ecran *e = d; if (f & WL_OUTPUT_MODE_CURRENT) e->mw = w, e->mh = h; }
static void ofin(void *d, struct wl_output *o) { struct ecran *e = d;
  if (e->z) { if (e->pret) { tampon(e); peint(e, 1); } return; }
  e->s = wl_compositor_create_surface(comp); e->v = wp_viewporter_get_viewport(vp, e->s);
  struct wl_region *r = wl_compositor_create_region(comp); wl_surface_set_input_region(e->s, r); wl_region_destroy(r);
  e->z = zwlr_layer_shell_v1_get_layer_surface(ls, e->s, o, ZWLR_LAYER_SHELL_V1_LAYER_BACKGROUND, "ile-fond");
  zwlr_layer_surface_v1_set_anchor(e->z, 15); zwlr_layer_surface_v1_set_exclusive_zone(e->z, -1); zwlr_layer_surface_v1_add_listener(e->z, &zl, e); wl_surface_commit(e->s); }
static void oech(void *d, struct wl_output *o, int32_t f) { (void)d;(void)o;(void)f; }
static const struct wl_output_listener ol = { ogeo, omode, ofin, oech, .name = 0, .description = 0 };
static void ajout(void *d, struct wl_registry *r, uint32_t n, const char *i, uint32_t v) { (void)d;
  if (!strcmp(i, "wl_compositor")) comp = wl_registry_bind(r, n, &wl_compositor_interface, 4);
  else if (!strcmp(i, "wl_shm")) shm = wl_registry_bind(r, n, &wl_shm_interface, 1);
  else if (!strcmp(i, "zwlr_layer_shell_v1")) ls = wl_registry_bind(r, n, &zwlr_layer_shell_v1_interface, 1);
  else if (!strcmp(i, "wp_viewporter")) vp = wl_registry_bind(r, n, &wp_viewporter_interface, 1);
  else if (!strcmp(i, "wl_output") && v >= 2) { struct ecran *e = calloc(1, sizeof *e); e->nom = n; e->o = wl_registry_bind(r, n, &wl_output_interface, 2); wl_list_insert(&ecrans, &e->l); if (d) wl_output_add_listener(e->o, &ol, e); } }
static void retrait(void *d, struct wl_registry *r, uint32_t n) { (void)d;(void)r; struct ecran *e, *t; wl_list_for_each_safe(e, t, &ecrans, l) if (e->nom == n) { efface(e); wl_output_destroy(e->o); wl_list_remove(&e->l); free(e); } }
static const struct wl_registry_listener rl = { ajout, retrait };

int main(int c, char **a) {
  if (c < 2 || (fd = open(a[1], O_RDONLY | O_CLOEXEC)) < 0 || read(fd, &H, sizeof H) != sizeof H || memcmp(H.m, "ILF1", 4) || !H.w || !H.h || !H.n || !H.fps || H.w > 1024 || H.h > 1024) { fprintf(stderr, "ile-fond fichier.ilf\n"); return 1; }
  size_t t = 4ul * (H.n + 1); pos = malloc(t); if (read(fd, pos, t) != (ssize_t)t) return 1;
  uint32_t mx = 0; for (int i = 0; i < H.n; i++) { if (pos[i + 1] < pos[i]) return 1; if (pos[i + 1] - pos[i] > mx) mx = pos[i + 1] - pos[i]; }
  idx = calloc(H.w, H.h); delta = calloc(H.w, H.h); zbuf = malloc(mx + 1); charge(0); img = 0;
  sigset_t m; sigemptyset(&m); sigaddset(&m, SIGUSR1); sigaddset(&m, SIGUSR2); sigprocmask(SIG_BLOCK, &m, 0); int sf = signalfd(-1, &m, SFD_CLOEXEC);
  int tf = timerfd_create(CLOCK_MONOTONIC, TFD_CLOEXEC); long ns = 1000000000L / H.fps; struct itimerspec it = { { ns / 1000000000L, ns % 1000000000L }, { ns / 1000000000L, ns % 1000000000L } }, nul = { 0 }; timerfd_settime(tf, 0, &it, 0);
  wl_list_init(&ecrans); struct wl_display *dp = wl_display_connect(0); if (!dp) return 2;
  struct wl_registry *r = wl_display_get_registry(dp); wl_registry_add_listener(r, &rl, 0); wl_display_roundtrip(dp);
  if (!comp || !shm || !ls || !vp) { fprintf(stderr, "protocole absent\n"); return 2; }
  struct ecran *e; wl_registry_set_user_data(r, &ecrans); wl_list_for_each(e, &ecrans, l) wl_output_add_listener(e->o, &ol, e);
  struct pollfd p[3] = { { wl_display_get_fd(dp), POLLIN, 0 }, { tf, POLLIN, 0 }, { sf, POLLIN, 0 } };
  for (;;) {
    while (wl_display_prepare_read(dp)) if (wl_display_dispatch_pending(dp) < 0) return 0;
    wl_display_flush(dp);
    if (poll(p, 3, -1) < 0 && errno != EINTR) return 0;
    if (p[0].revents & POLLIN) wl_display_read_events(dp); else wl_display_cancel_read(dp);
    if (p[0].revents & (POLLHUP | POLLERR) || wl_display_dispatch_pending(dp) < 0) return 0;
    if (p[2].revents & POLLIN) { struct signalfd_siginfo s; if (read(sf, &s, sizeof s) > 0) { pause_ = s.ssi_signo == SIGUSR1; timerfd_settime(tf, 0, pause_ ? &nul : &it, 0); } }
    if (p[1].revents & POLLIN) { uint64_t n; if (read(tf, &n, 8) > 0 && !pause_) { img = (img + 1) % H.n; int tout = img == 0; charge(img); wl_list_for_each(e, &ecrans, l) peint(e, tout); } }
  }
}

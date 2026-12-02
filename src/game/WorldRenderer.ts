// Draws the World each frame with Phaser Graphics: a port of draw() from the reference build.
import Phaser from 'phaser';
import type { World } from '../sim/world';
import { dist } from '../sim/world';
import { FONT, hex } from './color';

const TAU = Math.PI * 2;

interface Star { x: number; y: number; r: number; s: number }

export class WorldRenderer {
  readonly layer: Phaser.GameObjects.Container;
  private g: Phaser.GameObjects.Graphics;
  private top: Phaser.GameObjects.Graphics;
  private pops: Phaser.GameObjects.Text[] = [];
  private lucid: Phaser.GameObjects.Text;
  private stars: Star[];
  private scene: Phaser.Scene;
  private dpr: number;

  constructor(scene: Phaser.Scene, dpr: number) {
    this.scene = scene;
    this.dpr = dpr;
    this.layer = scene.add.container(0, 0).setDepth(0);
    this.g = scene.add.graphics();
    this.layer.add(this.g);
    this.top = scene.add.graphics().setDepth(2);
    this.lucid = scene.add.text(0, 0, 'LUCID', { fontFamily: FONT, fontStyle: 'bold', fontSize: '24px', color: '#d9ccff', resolution: dpr })
      .setOrigin(0.5, 0.8).setDepth(2).setVisible(false);
    const r = (a: number, b: number) => a + Math.random() * (b - a);
    this.stars = Array.from({ length: 70 }, () => ({ x: Math.random(), y: Math.random(), r: r(0.6, 2.2), s: r(0.2, 1) }));
  }

  private fill(css: string, alphaMul = 1): void {
    const [c, a] = hex(css);
    this.g.fillStyle(c, a * alphaMul);
  }

  private stroke(w: number, css: string, alphaMul = 1): void {
    const [c, a] = hex(css);
    this.g.lineStyle(w, c, a * alphaMul);
  }

  private dashedCircle(x: number, y: number, r: number, dash: number): void {
    const n = Math.max(6, Math.floor((TAU * r) / (dash * 2)));
    const step = TAU / n;
    for (let i = 0; i < n; i++) {
      this.g.beginPath();
      this.g.arc(x, y, r, i * step, i * step + step / 2);
      this.g.strokePath();
    }
  }

  draw(w: World, joy: { active: boolean; ox: number; oy: number; x: number; y: number }): void {
    const g = this.g, t = performance.now() / 1000, W = w.W, H = w.H, FL = w.FL, P = w.P;
    g.clear();
    this.top.clear();

    const sh = w.shake > 0 ? 10 * w.shake : 0;
    this.layer.setPosition(sh ? (Math.random() * 8 - 4) * sh : 0, sh ? (Math.random() * 8 - 4) * sh : 0);

    // sky
    g.fillGradientStyle(0x1b1540, 0x1b1540, 0x0f0b22, 0x0f0b22, 1);
    g.fillRect(-20, -20, W + 40, H + 40);
    for (const s of this.stars) {
      this.fill('#cfc4ff', 0.25 + 0.25 * Math.sin(t * s.s + s.x * 9));
      g.fillCircle(s.x * W, (s.y * FL + t * 6 * s.s) % FL, s.r);
    }
    this.fill('#0c0920');
    g.fillRect(-20, FL, W + 40, H);
    this.stroke(2, '#352d63');
    g.lineBetween(0, FL, W, FL);

    for (const z of w.zones) {
      this.fill(({ rain: '#5f8fff', ice: '#dff6ff', light: '#fff3b0' } as const)[z.type], Math.min(1, z.t / z.max + 0.3) * 0.33);
      g.fillCircle(z.x, z.y, z.r);
    }

    for (const h of w.haz) {
      if (h.type === 'tooth') { this.fill('#f5f1e6'); g.fillRect(h.x - 3, h.y - 4, 6, 8); }
      else if (h.type === 'foot') { this.fill('#ffb36b', 0.6 + 0.4 * Math.sin(t * 30)); g.fillEllipse(h.x, h.y, 10, 16); }
      else if (h.type === 'whirl') {
        this.stroke(2, '#5f8fff');
        for (let r = 20; r < h.r; r += 20) { g.beginPath(); g.arc(h.x, h.y, r, t * 3 + r, t * 3 + r + 4); g.strokePath(); }
      } else if (h.type === 'crack' && h.pts) {
        this.stroke(2, '#dff6ff', h.t / 2);
        g.beginPath();
        h.pts.forEach((p, j) => (j ? g.lineTo(p.x + (Math.random() * 4 - 2), p.y + (Math.random() * 4 - 2)) : g.moveTo(p.x, p.y)));
        g.strokePath();
      }
    }

    if (w.refl) { this.stroke(2, '#cfd8ff'); this.dashedCircle(w.refl.x, w.refl.y, 14, 4); }
    for (const d of w.doors) { this.stroke(3, '#cfd8ff', d.t / 0.6); g.strokeRect(d.x - 10, d.y - 16, 20, 30); }
    for (const l of w.lines) { this.stroke(3, l.col, l.t / 0.4); g.lineBetween(l.x1, l.y1, l.x2, l.y2); }
    for (const p of w.pianos) {
      this.stroke(2, '#e8e0ff');
      this.dashedCircle(p.x, p.y, p.r, 5);
      const k = p.t / p.max;
      this.fill('#2a2147');
      g.fillRect(p.x - 18, p.y - 14 - k * 140, 36, 24);
      g.strokeRect(p.x - 18, p.y - 14 - k * 140, 36, 24);
    }

    for (const e of w.enemies) {
      if (e.ban > 0) continue;
      const lift = e.air > 0 ? 14 : 0;
      if (lift) { this.fill('#00000066'); g.fillEllipse(e.x, e.y + e.r, e.r * 2, 8); }
      const ey = e.y - lift;
      if (e.type === 'charger' && e.st === 'wind') { this.stroke(e.r * 1.6, '#ff8a8a88'); g.lineBetween(e.x, ey, e.x + e.lx * 150, ey + e.ly * 150); }
      if (e.type === 'shusher' && e.sh > 0) { this.stroke(3, '#c9a3ff'); g.beginPath(); g.arc(e.x, ey, e.r + 6, -1.57, -1.57 + TAU * Math.min(1, e.sh)); g.strokePath(); }
      if (e.exp > 0) { this.fill('#fff3b055'); g.fillCircle(e.x, ey, e.r + 7); }
      const blink = (e.type === 'snorer' && e.life < 2 && Math.sin(t * 20) > 0) || (e.type === 'starer' && e.cd < 0.5 && Math.sin(t * 25) > 0);
      this.fill(e.flash > 0 || blink ? '#ffffff' : e.fr > 0 ? '#dff6ff' : e.col);
      if (e.type === 'charger') {
        const a = Math.atan2(P.y - e.y, P.x - e.x);
        g.fillTriangle(
          e.x + Math.cos(a) * e.r * 1.3, ey + Math.sin(a) * e.r * 1.3,
          e.x + Math.cos(a + 2.4) * e.r, ey + Math.sin(a + 2.4) * e.r,
          e.x + Math.cos(a - 2.4) * e.r, ey + Math.sin(a - 2.4) * e.r,
        );
      } else if (e.type === 'starer') {
        g.fillCircle(e.x, ey, e.r);
        this.fill('#ffffff'); g.fillCircle(e.x, ey, 6);
        const dd = dist(e, P) || 1;
        this.fill('#14102a'); g.fillCircle(e.x + (P.x - e.x) / dd * 3, ey + (P.y - e.y) / dd * 3, 3);
      } else g.fillCircle(e.x, ey + Math.sin(t * 3 + e.x) * 2, e.r);
      if (e.type !== 'starer') { this.fill('#14102a'); g.fillCircle(e.x - 4, ey - 2, 2); g.fillCircle(e.x + 4, ey - 2, 2); }
      if (e.type === 'snorer') {
        // a little "z" drifting up
        const zx = e.x + e.r, zy = ey - e.r - ((t * 20) % 8) - 8;
        this.stroke(2, '#ffe08a');
        g.beginPath(); g.moveTo(zx, zy); g.lineTo(zx + 6, zy); g.lineTo(zx, zy + 7); g.lineTo(zx + 6, zy + 7); g.strokePath();
      }
      if (e.wet > 0) { this.fill('#5f8fff'); g.fillCircle(e.x - e.r, ey - e.r, 3); }
      if (e.chill > 0 || e.heavy) { this.stroke(2, e.heavy ? '#8a80b8' : '#bfe9ff'); g.strokeCircle(e.x, ey, e.r + 3); }
      if (e.pin > 0 || e.stun > 0) {
        this.stroke(2, '#ffffff');
        g.lineBetween(e.x - 6, ey - e.r - 8, e.x + 6, ey - e.r - 2);
        g.lineBetween(e.x + 6, ey - e.r - 8, e.x - 6, ey - e.r - 2);
      }
      if (e.hp < e.max) {
        this.fill('#00000088'); g.fillRect(e.x - 12, ey + e.r + 4, 24, 3);
        this.fill(e.col); g.fillRect(e.x - 12, ey + e.r + 4, 24 * Math.max(0, e.hp) / e.max, 3);
      }
    }

    for (const q of w.eproj) { this.fill('#ffb36b'); g.fillCircle(q.x, q.y, 6); this.fill('#ffffff'); g.fillCircle(q.x, q.y, 2.5); }
    for (const p of w.proj) {
      this.fill(p.col);
      if (p.kind === 'moth') g.fillEllipse(p.x, p.y, 2 * (4 + Math.sin(t * 30) * 2), 6);
      else g.fillCircle(p.x, p.y, p.r);
    }
    for (const o of w.orbs) {
      this.fill(o.kind === 'moth' ? (o.lit ? '#fff6c2' : '#fff3b0') : '#f5f1e6');
      if (o.kind === 'moth') g.fillEllipse(o.x, o.y, 2 * (5 + Math.sin(t * 30) * 2), 6);
      else g.fillRect(o.x - 3, o.y - 4, 6, 8);
    }
    for (const a of w.allies) {
      if (a.type === 'shadow') {
        this.fill('#000000aa'); g.fillCircle(a.x, a.y, 11);
        this.fill('#ff86b0'); g.fillCircle(a.x - 3, a.y - 2, 1.5); g.fillCircle(a.x + 3, a.y - 2, 1.5);
      } else if (a.type === 'giant') {
        this.fill('#000000aa'); g.fillCircle(a.x, a.y, 28);
        this.fill('#ff86b0'); g.fillCircle(a.x - 8, a.y - 6, 3); g.fillCircle(a.x + 8, a.y - 6, 3);
      } else if (a.type === 'decoy') {
        this.fill('#f5f1ff', 0.6); g.fillCircle(a.x, a.y, 12);
      } else if (a.type === 'fairy') {
        this.fill('#fff6c2'); g.fillCircle(a.x, a.y, 5);
        this.fill('#fff6c2', 0.4); g.fillCircle(a.x, a.y, 12 + Math.sin(t * 12) * 3);
      }
    }

    // the Sleeper
    const pa = P.hidden > 0 ? 0.35 : 1;
    if (!(P.inv > 0 && Math.sin(t * 40) > 0)) {
      this.fill('#f5f1ff', pa); g.fillCircle(P.x, P.y, P.r);
      this.fill('#8fb0ff', pa); g.fillTriangle(P.x - 11, P.y - 6, P.x + 10, P.y - 8, P.x + 18, P.y - 20);
      this.fill('#ffffff', pa); g.fillCircle(P.x + 19, P.y - 21, 3);
      this.stroke(1.5, '#14102a', pa);
      g.lineBetween(P.x - 6, P.y + 2, P.x - 2, P.y + 2);
      g.lineBetween(P.x + 2, P.y + 2, P.x + 6, P.y + 2);
    }
    if (P.shield > 0) { this.stroke(2, '#bfe9ff'); g.strokeCircle(P.x, P.y, P.r + 6); }
    for (const r of w.rings) {
      const k = 1 - r.t / 0.35;
      this.stroke(4, r.col, 1 - k);
      g.strokeCircle(r.x, r.y, r.r * (0.4 + 0.6 * k));
    }
    for (const p of w.parts) { this.fill(p.col, Math.min(1, p.t * 2)); g.fillRect(p.x - 2, p.y - 2, 4, 4); }

    this.drawPops(w);

    // overlays on top of the world, below the UI
    const tg = this.top;
    if (joy.active) {
      tg.lineStyle(2, 0xffffff, 0.25);
      tg.strokeCircle(joy.ox, joy.oy, 48);
      tg.fillStyle(0xffffff, 0.25);
      tg.fillCircle(joy.ox + Math.max(-48, Math.min(48, joy.x - joy.ox)), joy.oy + Math.max(-48, Math.min(48, joy.y - joy.oy)), 20);
    }
    if (w.flash > 0) { tg.fillStyle(0xfff6c2, w.flash); tg.fillRect(0, 0, W, H); }
    if (w.slow) { tg.fillStyle(0x785aff, 0.16); tg.fillRect(0, 0, W, H); }
    this.lucid.setVisible(w.slow).setPosition(W / 2, FL * 0.22);
  }

  private drawPops(w: World): void {
    const pool = this.pops;
    while (pool.length < w.pops.length) {
      const tx = this.scene.add.text(0, 0, '', { fontFamily: FONT, fontStyle: 'bold', fontSize: '13px', color: '#fff', resolution: this.dpr })
        .setOrigin(0.5, 0.8);
      this.layer.add(tx);
      pool.push(tx);
    }
    for (let i = 0; i < pool.length; i++) {
      const tx = pool[i], p = w.pops[i];
      if (!p) { if (tx.visible) tx.setVisible(false); continue; }
      if (tx.text !== p.text) tx.setText(p.text);
      const size = p.big ? '22px' : '13px';
      if (tx.style.fontSize !== size) tx.setFontSize(size);
      if (tx.style.color !== p.col) tx.setColor(p.col);
      tx.setPosition(p.x, p.y).setAlpha(Math.min(1, p.t * 2)).setVisible(true);
    }
  }
}

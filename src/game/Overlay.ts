// Full-screen panels: title, wave cleared (pick a card) and game over.
import Phaser from 'phaser';
import { FONT, PALETTE, hex } from './color';
import { inRect, type Rect } from './CardView';

export type Block =
  | { kind: 'h1'; text: string }
  | { kind: 'h2'; text: string }
  | { kind: 'p'; text: string; size?: number }
  | { kind: 'list'; items: string[] }
  | { kind: 'button'; text: string; action: string }
  | { kind: 'picks'; picks: Array<{ title: string; body: string; color: string; action: string }> };

interface Hit { rect: Rect; action: string }

export class Overlay {
  private scene: Phaser.Scene;
  private dpr: number;
  private root: Phaser.GameObjects.Container;
  private dim: Phaser.GameObjects.Graphics;
  private panel: Phaser.GameObjects.Container | null = null;
  private hits: Hit[] = [];
  private scale = 1;
  private origin = { x: 0, y: 0 };
  visible = false;
  key = '';

  constructor(scene: Phaser.Scene, dpr: number) {
    this.scene = scene;
    this.dpr = dpr;
    this.dim = scene.add.graphics();
    this.root = scene.add.container(0, 0, [this.dim]).setDepth(10).setVisible(false);
  }

  hide(): void {
    this.visible = false;
    this.key = '';
    this.root.setVisible(false);
    this.panel?.destroy();
    this.panel = null;
    this.hits = [];
  }

  show(key: string, blocks: Block[], W: number, H: number): void {
    this.key = key;
    this.visible = true;
    this.root.setVisible(true);
    this.dim.clear();
    this.dim.fillStyle(0x0b0818, 0.9);
    this.dim.fillRect(0, 0, W, H);
    this.panel?.destroy();
    this.hits = [];

    const s = this.scene, pw = Math.min(620, W - 28);
    const panel = s.add.container(0, 0);
    let y = 0;
    const text = (str: string, size: number, color: string, bold: boolean, width: number, align: 'center' | 'left' = 'center') =>
      s.add.text(0, 0, str, {
        fontFamily: FONT, fontStyle: bold ? 'bold' : '500', fontSize: `${size}px`, color, align, resolution: this.dpr,
        wordWrap: { width, useAdvancedWrap: true }, lineSpacing: 2,
      });

    for (const b of blocks) {
      if (b.kind === 'h1' || b.kind === 'h2') {
        const size = b.kind === 'h1' ? Math.max(34, Math.min(48, W * 0.1)) : 24;
        const t = text(b.text, size, PALETTE.ink, true, pw).setOrigin(0.5, 0).setPosition(pw / 2, y);
        panel.add(t);
        y += t.height + 10;
      } else if (b.kind === 'p') {
        const t = text(b.text, b.size ?? 15, PALETTE.mute, false, pw).setOrigin(0.5, 0).setPosition(pw / 2, y);
        panel.add(t);
        y += t.height + 10;
      } else if (b.kind === 'list') {
        for (const item of b.items) {
          const dot = text('•', 15, PALETTE.ink, true, 20, 'left').setPosition(6, y);
          const t = text(item, 15, PALETTE.ink, false, pw - 24, 'left').setPosition(22, y);
          panel.add([dot, t]);
          y += t.height + 6;
        }
        y += 4;
      } else if (b.kind === 'button') {
        const bw = pw, bh = 50;
        const g = s.add.graphics();
        const [lc] = hex(PALETTE.luc);
        g.fillStyle(lc, 1);
        g.fillRoundedRect(0, y, bw, bh, 12);
        const t = text(b.text, 17, PALETTE.bg, true, bw).setOrigin(0.5).setPosition(bw / 2, y + bh / 2);
        panel.add([g, t]);
        this.hits.push({ rect: { x: 0, y, w: bw, h: bh }, action: b.action });
        y += bh + 10;
      } else if (b.kind === 'picks') {
        const n = b.picks.length, gap = 8;
        const cols = pw >= 170 * n + gap * (n - 1) ? n : 1;
        const cw = (pw - gap * (cols - 1)) / cols;
        const cells = b.picks.map(p => {
          const title = text(p.title, 16, PALETTE.ink, true, cw - 24, 'left');
          const body = text(p.body, 14, PALETTE.mute, false, cw - 24, 'left');
          return { p, title, body, h: 10 + title.height + 2 + body.height + 10 };
        });
        const rows: typeof cells[] = [];
        for (let i = 0; i < cells.length; i += cols) rows.push(cells.slice(i, i + cols));
        for (const row of rows) {
          const rh = Math.max(56, ...row.map(c => c.h));
          row.forEach((c, j) => {
            const x = j * (cw + gap);
            const g = s.add.graphics();
            const [cc] = hex(PALETTE.card), [kc] = hex(c.p.color);
            g.fillStyle(cc, 1);
            g.fillRoundedRect(x, y, cw, rh, 12);
            g.lineStyle(2, kc, 1);
            g.strokeRoundedRect(x + 1, y + 1, cw - 2, rh - 2, 11);
            c.title.setPosition(x + 12, y + 10);
            c.body.setPosition(x + 12, y + 10 + c.title.height + 2);
            panel.add([g, c.title, c.body]);
            this.hits.push({ rect: { x, y, w: cw, h: rh }, action: c.p.action });
          });
          y += rh + gap;
        }
        y += 2;
      }
    }
    const ph = y - 10;
    // Fit the panel on short phone screens.
    const sc = Math.min(1, (H - 28) / ph);
    this.scale = sc;
    this.origin = { x: (W - pw * sc) / 2, y: Math.max(14, (H - ph * sc) / 2) };
    panel.setScale(sc).setPosition(this.origin.x, this.origin.y);
    this.root.add(panel);
    this.panel = panel;
  }

  /** Returns the action under a screen point, if any. */
  hit(x: number, y: number): string | null {
    if (!this.visible) return null;
    const lx = (x - this.origin.x) / this.scale, ly = (y - this.origin.y) / this.scale;
    const h = this.hits.find(h => inRect(h.rect, lx, ly));
    return h ? h.action : null;
  }
}

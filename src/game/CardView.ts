import Phaser from 'phaser';
import type { CardDef } from '../loop';
import { FONT, KIND_COLOR, PALETTE, hex } from './color';

export interface Rect { x: number; y: number; w: number; h: number }
export const inRect = (r: Rect, x: number, y: number) => x >= r.x && x <= r.x + r.w && y >= r.y && y <= r.y + r.h;

export interface CardState { prime?: boolean; on?: boolean; dragSrc?: boolean; ghost?: boolean }

/** One card tile: the Loop strip, the Pocket column and the drag ghost all use it. */
export class CardView {
  readonly c: Phaser.GameObjects.Container;
  private g: Phaser.GameObjects.Graphics;
  private label: Phaser.GameObjects.Text;
  private key = '';
  rect: Rect = { x: 0, y: 0, w: 0, h: 0 };
  card: CardDef | null = null;

  constructor(scene: Phaser.Scene, dpr: number) {
    this.g = scene.add.graphics();
    this.label = scene.add.text(0, 0, '', {
      fontFamily: FONT, fontStyle: 'bold', fontSize: '13px', color: PALETTE.ink, resolution: dpr,
      lineSpacing: -2, wordWrap: { width: 60, useAdvancedWrap: true },
    }).setOrigin(0, 1);
    this.c = scene.add.container(0, 0, [this.g, this.label]);
  }

  set(card: CardDef | null, rect: Rect, st: CardState = {}): void {
    this.card = card;
    this.rect = rect;
    const key = `${card?.id ?? '-'}|${rect.w}|${rect.h}|${st.prime ? 1 : 0}${st.on ? 1 : 0}${st.dragSrc ? 1 : 0}${st.ghost ? 1 : 0}`;
    this.c.setPosition(rect.x, rect.y - (st.on ? 4 : 0));
    this.c.setAlpha(st.dragSrc ? 0.3 : 1);
    if (key === this.key) return;
    this.key = key;
    this.redraw(card, rect.w, rect.h, st);
  }

  private redraw(card: CardDef | null, w: number, h: number, st: CardState): void {
    const g = this.g;
    g.clear();
    const R = 10;
    if (!card) {
      // empty Pocket space: dashed outline
      const [lc] = hex(PALETTE.line);
      g.lineStyle(2, lc, 1);
      const dash = 6;
      for (let x = R; x < w - R; x += dash * 2) { g.lineBetween(x, 1, Math.min(x + dash, w - R), 1); g.lineBetween(x, h - 1, Math.min(x + dash, w - R), h - 1); }
      for (let y = R; y < h - R; y += dash * 2) { g.lineBetween(1, y, 1, Math.min(y + dash, h - R)); g.lineBetween(w - 1, y, w - 1, Math.min(y + dash, h - R)); }
      this.label.setText('');
      return;
    }
    const [kc] = hex(KIND_COLOR[card.kind]);
    if (st.ghost) {
      g.fillStyle(0x000000, 0.35);
      g.fillRoundedRect(2, 8, w, h, R);
    }
    if (st.prime) {
      const [gc] = hex(PALETTE.shaper);
      for (let i = 6; i >= 1; i--) { g.lineStyle(3, gc, 0.09 * (7 - i)); g.strokeRoundedRect(-2 - i, -2 - i, w + 4 + 2 * i, h + 4 + 2 * i, R + i); }
      g.lineStyle(2, gc, 1);
      g.strokeRoundedRect(-2, -2, w + 4, h + 4, R + 2);
    } else if (st.on) {
      for (let i = 6; i >= 1; i--) { g.lineStyle(3, kc, 0.08 * (7 - i)); g.strokeRoundedRect(-2 - i, -2 - i, w + 4 + 2 * i, h + 4 + 2 * i, R + i); }
      g.lineStyle(2, 0xffffff, 1);
      g.strokeRoundedRect(-2, -2, w + 4, h + 4, R + 2);
    }
    const [cc] = hex(PALETTE.card);
    g.fillStyle(cc, 1);
    g.fillRoundedRect(0, 0, w, h, R);
    g.fillStyle(kc, 1);
    g.fillRoundedRect(0, 0, w, 7, { tl: R, tr: R, bl: 0, br: 0 });
    g.fillStyle(cc, 1);
    g.fillRect(2, 5, w - 4, 2);
    g.lineStyle(2, kc, 1);
    g.strokeRoundedRect(1, 1, w - 2, h - 2, R - 1);
    this.label.setWordWrapWidth(Math.max(10, w - 12), true);
    this.label.setText(card.name);
    this.label.setPosition(6, h - 5);
  }

  setVisible(v: boolean): void {
    this.c.setVisible(v);
  }
}

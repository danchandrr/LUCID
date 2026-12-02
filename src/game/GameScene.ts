// The feel test, rebuilt in Phaser. The world simulation lives in src/sim (pure TS);
// this scene handles input, draws the world and runs the Loop strip / Pocket / HUD.
import Phaser from 'phaser';
import type { Zone } from '../loop';
import { CARD_TEXT } from '../sim/cardText';
import type { MoveInput } from '../sim/types';
import { World } from '../sim/world';
import { CardView, inRect, type Rect } from './CardView';
import { FONT, KIND_COLOR, PALETTE, hex } from './color';
import { Overlay, type Block } from './Overlay';
import { WorldRenderer } from './WorldRenderer';

const TIP = 'Hold & drag a card to slow time';
const POCKET_SIZE = 3;

interface Drag { id: number; zone: Zone; i: number; x: number; y: number }

export class GameScene extends Phaser.Scene {
  private dpr = 1;
  private W = 760;
  private H = 360;
  private world!: World;
  private worldView!: WorldRenderer;
  private overlay!: Overlay;

  // UI
  private hud!: { hp: Phaser.GameObjects.Text; wave: Phaser.GameObjects.Text; forms: Phaser.GameObjects.Text; sil: Phaser.GameObjects.Text; luc: Phaser.GameObjects.Graphics };
  private barG!: Phaser.GameObjects.Graphics;
  private loopLabel!: Phaser.GameObjects.Text;
  private tip!: Phaser.GameObjects.Text;
  private pocketLabel!: Phaser.GameObjects.Text;
  private dashG!: Phaser.GameObjects.Graphics;
  private dashT!: Phaser.GameObjects.Text;
  private loopViews: CardView[] = [];
  private pocketViews: CardView[] = [];
  private ghost!: CardView;
  private barRect: Rect = { x: 0, y: 0, w: 0, h: 0 };
  private pocketRect: Rect = { x: 0, y: 0, w: 0, h: 0 };
  private dashC = { x: 0, y: 0, r: 38 };
  private tipText = TIP;

  // input
  private joy = { id: -1, ox: 0, oy: 0, x: 0, y: 0 };
  private drag: Drag | null = null;
  private keys!: Record<string, Phaser.Input.Keyboard.Key>;
  private overlayPress = -1;
  private starting = false;
  private lastFrame = 0;

  constructor() {
    super('game');
  }

  create(): void {
    this.dpr = (this.game.registry.get('dpr') as number) || 1;
    this.cameras.main.setOrigin(0, 0).setZoom(this.dpr);
    this.W = window.innerWidth;
    this.H = window.innerHeight;

    this.world = new World();
    this.world.resize(this.W, this.H);
    this.world.reset();
    if (import.meta.env.DEV) (window as unknown as { lucid: unknown }).lucid = { world: this.world, scene: this };
    this.worldView = new WorldRenderer(this, this.dpr);
    this.overlay = new Overlay(this, this.dpr);
    this.buildUi();
    this.layout();
    this.bindInput();

    const onResize = () => this.handleResize();
    window.addEventListener('resize', onResize);
    window.visualViewport?.addEventListener('resize', onResize);
    this.events.once(Phaser.Scenes.Events.SHUTDOWN, () => {
      window.removeEventListener('resize', onResize);
      window.visualViewport?.removeEventListener('resize', onResize);
    });
  }

  // ---------------- UI ----------------
  private txt(size: number, color: string, bold = true): Phaser.GameObjects.Text {
    return this.add.text(0, 0, '', { fontFamily: FONT, fontStyle: bold ? 'bold' : '500', fontSize: `${size}px`, color, resolution: this.dpr }).setDepth(3);
  }

  private buildUi(): void {
    this.hud = {
      hp: this.txt(17, '#ff86b0').setOrigin(0, 0.5).setLetterSpacing(2),
      wave: this.txt(15, PALETTE.ink).setOrigin(0.5, 0.5),
      forms: this.txt(15, PALETTE.ink).setOrigin(1, 0.5),
      sil: this.txt(13, '#c9a3ff').setOrigin(0.5, 0),
      luc: this.add.graphics().setDepth(3),
    };
    this.barG = this.add.graphics().setDepth(3);
    this.loopLabel = this.txt(13, PALETTE.mute).setText('LOOP').setOrigin(0, 0);
    this.tip = this.txt(13, PALETTE.mute, false).setOrigin(1, 0);
    this.pocketLabel = this.txt(13, PALETTE.mute).setText('POCKET').setOrigin(0.5, 0);
    this.dashG = this.add.graphics().setDepth(3);
    this.dashT = this.txt(15, PALETTE.ink).setText('DASH').setOrigin(0.5);
    for (let i = 0; i < POCKET_SIZE; i++) this.pocketViews.push(this.newCardView());
    this.ghost = this.newCardView();
    this.ghost.c.setDepth(9).setScale(1.08);
    this.ghost.setVisible(false);
  }

  private newCardView(): CardView {
    const v = new CardView(this, this.dpr);
    v.c.setDepth(4);
    return v;
  }

  private layout(): void {
    const { W, H } = this;
    // Loop strip: bottom center
    const bw = Math.min(560, W - 250), bh = 91;
    this.barRect = { x: (W - bw) / 2, y: H - 6 - bh, w: bw, h: bh };
    const b = this.barRect;
    this.barG.clear();
    const [bc] = hex(PALETTE.bar), [lc] = hex(PALETTE.line);
    this.barG.fillStyle(bc, 0.85).fillRoundedRect(b.x, b.y, b.w, b.h, 14);
    this.barG.lineStyle(2, lc, 1).strokeRoundedRect(b.x + 1, b.y + 1, b.w - 2, b.h - 2, 13);
    this.loopLabel.setPosition(b.x + 12, b.y + 7);
    this.tip.setPosition(b.x + b.w - 12, b.y + 7);
    this.setTip(this.tipText);
    // Pocket column: above DASH
    const pw = 92, ph = 17 + 6 + POCKET_SIZE * 44 + (POCKET_SIZE - 1) * 6;
    this.pocketRect = { x: W - 12 - pw, y: H - 96 - ph, w: pw, h: ph };
    this.pocketLabel.setPosition(this.pocketRect.x + pw / 2, this.pocketRect.y);
    // DASH button
    this.dashC = { x: W - 12 - 38, y: H - 10 - 38, r: 38 };
    this.dashG.clear();
    this.dashG.fillStyle(0xffffff, 0.1).fillCircle(this.dashC.x, this.dashC.y, 38);
    this.dashG.lineStyle(3, 0xffffff, 0.2).strokeCircle(this.dashC.x, this.dashC.y, 36.5);
    this.dashT.setPosition(this.dashC.x, this.dashC.y);
    // HUD
    this.hud.hp.setPosition(14, 16);
    this.hud.wave.setPosition(W / 2, 16);
    this.hud.forms.setPosition(W - 14, 16);
    this.hud.sil.setPosition(W / 2, 46);
  }

  private setTip(s: string): void {
    this.tipText = s;
    const max = this.barRect.w - 24 - 50;
    this.tip.setText(s);
    if (this.tip.width <= max) return;
    let t = s;
    while (t.length > 1 && this.tip.width > max) { t = t.slice(0, -1); this.tip.setText(t.trimEnd() + '…'); }
  }

  private loopSlotRects(): Rect[] {
    const n = this.world.loop.slots.length, b = this.barRect, gap = 6;
    const cw = (b.w - 16 - 4 - gap * (n - 1)) / n;
    return Array.from({ length: n }, (_, i) => ({ x: b.x + 10 + i * (cw + gap), y: b.y + 31, w: cw, h: 52 }));
  }

  private pocketSlotRects(): Rect[] {
    const p = this.pocketRect;
    return Array.from({ length: POCKET_SIZE }, (_, i) => ({ x: p.x, y: p.y + 23 + i * 50, w: p.w, h: 44 }));
  }

  private renderUi(): void {
    const w = this.world, L = w.loop, P = w.P;
    // HUD
    const hearts = '♥'.repeat(Math.max(0, P.hp)) + '♡'.repeat(Math.max(0, 5 - P.hp));
    if (this.hud.hp.text !== hearts) this.hud.hp.setText(hearts);
    const wave = 'Wave ' + Math.max(1, w.wave);
    if (this.hud.wave.text !== wave) this.hud.wave.setText(wave);
    const forms = `Dreamforms ${Object.keys(w.forms).length}/${w.formCount}`;
    if (this.hud.forms.text !== forms) this.hud.forms.setText(forms);
    const sil = L.silenced ? 'Shushed: your next card will be silenced'
      : L.primed ? w.db.card(L.primed.card).name + ' is primed…'
      : L.pendingEcho ? 'Echo ready: next card repeats'
      : L.pendingInvert ? 'Invert ready: next card reverses'
      : w.origin ? 'Reflection ready: next Cast fires from it' : '';
    if (this.hud.sil.text !== sil) this.hud.sil.setText(sil);
    const lw = Math.min(420, (this.W - 28) * 0.6), lx = (this.W - lw) / 2, ly = 28;
    const g = this.hud.luc;
    g.clear();
    g.fillStyle(hex(PALETTE.card)[0], 1).fillRoundedRect(lx, ly, lw, 8, 4);
    if (w.luc > 0.5) g.fillStyle(hex(PALETTE.luc)[0], 1).fillRoundedRect(lx, ly, Math.max(8, lw * w.luc / 100), 8, 4);
    this.dashG.setAlpha(P.dcd > 0 ? 0.45 : 1);
    this.dashT.setAlpha(P.dcd > 0 ? 0.45 : 1);

    // Loop strip
    const rects = this.loopSlotRects();
    while (this.loopViews.length < rects.length) this.loopViews.push(this.newCardView());
    this.loopViews.forEach((v, i) => {
      const inst = L.slots[i];
      if (!inst) { v.setVisible(false); return; }
      v.setVisible(true);
      v.set(w.db.card(inst.id), rects[i], {
        on: i === L.active && w.phase === 'play',
        prime: !!L.primed && L.primed.slot === i,
        dragSrc: !!this.drag && this.drag.zone === 'loop' && this.drag.i === i,
      });
    });
    // Pocket
    const prs = this.pocketSlotRects();
    this.pocketViews.forEach((v, i) => {
      const inst = L.pocket[i];
      v.set(inst ? w.db.card(inst.id) : null, prs[i], { dragSrc: !!this.drag && this.drag.zone === 'pocket' && this.drag.i === i });
    });
    // Ghost
    if (this.drag) {
      const inst = L.list(this.drag.zone)[this.drag.i];
      if (inst) {
        this.ghost.setVisible(true);
        this.ghost.set(w.db.card(inst.id), { x: 0, y: 0, w: 76, h: 52 }, { ghost: true });
        this.ghost.c.setPosition(this.drag.x - 76 * 1.08 / 2, this.drag.y - 52 * 1.08 * 0.6);
      }
    } else this.ghost.setVisible(false);
  }

  // ---------------- overlays ----------------
  private syncOverlay(): void {
    if (this.starting) return;
    const w = this.world;
    const key = w.phase === 'play' ? '' : `${w.phase}:${w.wave}`;
    if (key === this.overlay.key) return;
    if (!key) { this.overlay.hide(); return; }
    this.cancelDrag();
    this.overlay.show(key, this.overlayBlocks(), this.W, this.H);
  }

  private overlayBlocks(): Block[] {
    const w = this.world;
    const found = Object.keys(w.forms).map(f => w.db.form(f)?.name ?? f);
    if (w.phase === 'title') {
      return [
        { kind: 'h1', text: 'Lucid' },
        { kind: 'p', text: `Feel test v2 · ${w.db.cards.size} cards · ${w.formCount} Dreamforms to find` },
        { kind: 'list', items: [
          'Left thumb: drag on the left half to move (WASD on a computer). Right thumb: tap the right half or DASH (Space).',
          'Your cards fire by themselves, left to right. Hold & drag a card to slow time and reorder or swap with the Pocket.',
          'Neighbors react. A card glows gold when it primes: the next card releases a Dreamform, or a dud that cancels both.',
          'Invert turns the next card into its opposite, and inverted cards never react.',
        ] },
        { kind: 'button', text: 'Fall asleep', action: 'start' },
      ];
    }
    if (w.phase === 'reward' && w.reward) {
      const r = w.reward;
      const msg = r.slot ? '+1 Loop slot. Your pick goes into the new slot.'
        : w.loop.pocket.length >= POCKET_SIZE ? 'Pocket full: your pick replaces the top pocket card.' : 'Your pick goes into your Pocket.';
      return [
        { kind: 'h2', text: `Wave ${w.wave} cleared` },
        { kind: 'p', text: msg },
        { kind: 'picks', picks: r.options.map(id => {
          const c = w.db.card(id), t = CARD_TEXT[id];
          return { title: c.name, body: `${c.kind} · ${t.d}\nInverted: ${t.di}`, color: KIND_COLOR[c.kind], action: 'pick:' + id };
        }) },
        { kind: 'p', size: 14, text: `Dreamforms found ${found.length}/${w.formCount}: ${found.join(', ') || 'none yet'}` },
      ];
    }
    // game over
    return [
      { kind: 'h2', text: 'You almost woke up' },
      { kind: 'p', text: `Reached wave ${w.wave}. Dreamforms found ${found.length}/${w.formCount}${found.length ? ': ' + found.join(', ') : ''}.` },
      { kind: 'p', text: 'Final Loop: ' + w.loop.slots.map(c => w.db.card(c.id).name).join(' → ') },
      { kind: 'button', text: 'Dream again', action: 'start' },
    ];
  }

  private runAction(a: string): void {
    if (a === 'start') {
      if (this.starting) return;
      if (this.world.phase === 'title') requestLandscapeFullscreen();
      this.starting = true;
      this.overlay.hide();
      // Give fullscreen/rotation a moment to settle, like the reference.
      this.time.delayedCall(120, () => { this.handleResize(); this.world.start(); this.starting = false; });
    } else if (a.startsWith('pick:')) {
      this.world.pickReward(a.slice(5));
    }
  }

  // ---------------- input ----------------
  private css(p: Phaser.Input.Pointer): { x: number; y: number } {
    return { x: p.x / this.dpr, y: p.y / this.dpr };
  }

  private bindInput(): void {
    const kb = this.input.keyboard!;
    this.keys = kb.addKeys('W,A,S,D,UP,DOWN,LEFT,RIGHT') as Record<string, Phaser.Input.Keyboard.Key>;
    kb.on('keydown-SPACE', () => this.world.dash());
    kb.on('keydown-SHIFT', () => this.world.dash());

    this.input.on('pointerdown', (p: Phaser.Input.Pointer) => this.onDown(p));
    this.input.on('pointermove', (p: Phaser.Input.Pointer) => this.onMove(p));
    this.input.on('pointerup', (p: Phaser.Input.Pointer) => this.onUp(p));
    this.input.on('pointerupoutside', (p: Phaser.Input.Pointer) => this.onUp(p));
    this.game.canvas.addEventListener('contextmenu', e => e.preventDefault());
  }

  private onDown(p: Phaser.Input.Pointer): void {
    const { x, y } = this.css(p);
    if (this.overlay.visible) { this.overlayPress = p.id; return; }
    if (this.world.phase !== 'play') return;
    if (Math.hypot(x - this.dashC.x, y - this.dashC.y) <= this.dashC.r) { this.world.dash(); return; }
    if (inRect(this.barRect, x, y) || inRect(this.pocketRect, x, y)) {
      const hit = this.cardAt(x, y);
      if (hit && !this.drag && this.world.loop.list(hit.zone)[hit.i]) {
        const id = this.world.loop.list(hit.zone)[hit.i].id;
        this.drag = { id: p.id, zone: hit.zone, i: hit.i, x, y };
        this.setTip(CARD_TEXT[id].d + ' · Inverted: ' + CARD_TEXT[id].di);
        this.world.beginSlow();
      }
      return;
    }
    if (x < this.W * 0.5 && this.joy.id < 0) this.joy = { id: p.id, ox: x, oy: y, x, y };
    else this.world.dash();
  }

  private onMove(p: Phaser.Input.Pointer): void {
    const { x, y } = this.css(p);
    if (p.id === this.joy.id) { this.joy.x = x; this.joy.y = y; }
    if (this.drag && p.id === this.drag.id) { this.drag.x = x; this.drag.y = y; }
  }

  private onUp(p: Phaser.Input.Pointer): void {
    const { x, y } = this.css(p);
    if (p.id === this.joy.id) this.joy.id = -1;
    if (this.overlay.visible && this.overlayPress === p.id) {
      this.overlayPress = -1;
      const a = this.overlay.hit(x, y);
      if (a) this.runAction(a);
      return;
    }
    if (this.drag && p.id === this.drag.id) {
      const tgt = this.cardAt(x, y);
      if (tgt) this.world.loop.swap(this.drag.zone, this.drag.i, tgt.zone, tgt.i);
      this.cancelDrag();
    }
  }

  private cancelDrag(): void {
    if (!this.drag) return;
    this.drag = null;
    this.world.endSlow();
    this.setTip(TIP);
  }

  private cardAt(x: number, y: number): { zone: Zone; i: number } | null {
    const lr = this.loopSlotRects();
    for (let i = 0; i < lr.length; i++) if (inRect(lr[i], x, y)) return { zone: 'loop', i };
    const pr = this.pocketSlotRects();
    for (let i = 0; i < pr.length; i++) if (inRect(pr[i], x, y)) return { zone: 'pocket', i };
    return null;
  }

  private moveInput(): MoveInput {
    const k = this.keys;
    let x = (k.D.isDown || k.RIGHT.isDown ? 1 : 0) - (k.A.isDown || k.LEFT.isDown ? 1 : 0);
    let y = (k.S.isDown || k.DOWN.isDown ? 1 : 0) - (k.W.isDown || k.UP.isDown ? 1 : 0);
    if (this.joy.id >= 0) { x = (this.joy.x - this.joy.ox) / 55; y = (this.joy.y - this.joy.oy) / 55; }
    const m = Math.hypot(x, y);
    if (m > 1) { x /= m; y /= m; }
    return { x, y, m: Math.min(1, m) };
  }

  private handleResize(): void {
    const W = window.innerWidth, H = window.innerHeight;
    if (W < 1 || H < 1 || (W === this.W && H === this.H)) return;
    this.W = W;
    this.H = H;
    const pw = Math.round(W * this.dpr), ph = Math.round(H * this.dpr);
    this.scale.resize(pw, ph);
    this.cameras.main.setSize(pw, ph);
    this.world.resize(W, H);
    this.layout();
    if (this.overlay.visible) {
      const key = this.overlay.key;
      this.overlay.show(key, this.overlayBlocks(), W, H);
    }
  }

  // ---------------- frame ----------------
  update(): void {
    // Raw frame time capped at 50 ms, like the reference (Phaser's own delta is smoothed).
    const now = performance.now();
    const rdt = this.lastFrame ? Math.min(0.05, (now - this.lastFrame) / 1000) : 1 / 60;
    this.lastFrame = now;
    const portrait = window.innerHeight > window.innerWidth;
    if (!portrait) this.world.update(rdt, this.moveInput());
    this.world.updatePops(rdt);
    this.syncOverlay();
    this.worldView.draw(this.world, { active: this.joy.id >= 0, ...this.joy });
    this.renderUi();
  }
}

function requestLandscapeFullscreen(): void {
  try {
    const d = document.documentElement;
    const p = d.requestFullscreen?.();
    p?.then(() => {
      try {
        const o = screen.orientation as ScreenOrientation & { lock?: (o: string) => Promise<void> };
        o.lock?.('landscape').catch(() => {});
      } catch { /* not supported */ }
    }).catch(() => {});
  } catch { /* not supported */ }
}

import Phaser from 'phaser';
import { GameScene } from './game/GameScene';

async function boot(): Promise<void> {
  // Wait briefly for Quicksand so Phaser text renders in the right font.
  try {
    await Promise.race([
      Promise.all([document.fonts.load('700 15px Quicksand'), document.fonts.load('500 15px Quicksand')]),
      new Promise(r => setTimeout(r, 2500)),
    ]);
  } catch { /* offline: fall back to system font */ }

  // A hidden tab can report a 0x0 window; WebGL can't create a 0-size framebuffer.
  for (let i = 0; i < 100 && (window.innerWidth < 1 || window.innerHeight < 1); i++) await new Promise(r => setTimeout(r, 50));

  // Draw at device resolution (capped at 2x like the reference) while laying out in CSS pixels:
  // the canvas is W*dpr x H*dpr, displayed at W x H, and the camera zooms by dpr.
  const dpr = Math.min(2, window.devicePixelRatio || 1);
  const game = new Phaser.Game({
    type: Phaser.AUTO,
    parent: 'game',
    backgroundColor: '#14102a',
    // Whole pixels only: WebGL framebuffers fail at fractional sizes (e.g. 390 * 1.25).
    width: Math.round(Math.max(1, window.innerWidth) * dpr),
    height: Math.round(Math.max(1, window.innerHeight) * dpr),
    scale: { mode: Phaser.Scale.NONE, zoom: 1 / dpr },
    input: { activePointers: 4 },
    render: { antialias: true },
    banner: false,
    scene: [],
  });
  game.registry.set('dpr', dpr);
  game.scene.add('game', GameScene, true);
}

boot();

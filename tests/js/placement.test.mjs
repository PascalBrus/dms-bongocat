import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const placement = loadQmlJs('Placement.js');
const plain = (v) => JSON.parse(JSON.stringify(v));

// Trimmed output of `hyprctl -j monitors` on the target machine (bar at the top, 66 px reserved).
const monitors = JSON.stringify([
  { name: 'HDMI-A-1', width: 1920, height: 1080, reserved: [0, 0, 0, 0] },
  { name: 'DP-1', width: 5120, height: 1440, reserved: [0, 66, 0, 0] },
]);

test('the bar reserve is the top edge Hyprland keeps free on that monitor', () => {
  assert.equal(placement.reservedTop(monitors, 'DP-1'), 66);
  assert.equal(placement.reservedTop(monitors, 'HDMI-A-1'), 0);
});

test('unknown monitor or unreadable hyprctl output gives no reserve', () => {
  assert.equal(placement.reservedTop(monitors, 'DP-9'), 0);
  assert.equal(placement.reservedTop('not json', 'DP-1'), 0);
  assert.equal(placement.reservedTop('', 'DP-1'), 0);
});

test('a new widget moves to the top right, just below the bar', () => {
  const stored = { x: 0, y: 0, anchorX: 'center', anchorY: 'center', width: 192, height: 144 };
  const spot = placement.defaultSpot(stored, { reservedTop: 66, gap: 12 });
  assert.deepEqual(plain(spot), { x: 12, anchorX: 'end', y: 78, bongoCatPlaced: true });
  // DMS merges updates and deletes undefined keys: this clears the old "center" anchor.
  assert.ok('anchorY' in spot && spot.anchorY === undefined);
});

test('a widget already placed (moved by the user or by us before) stays where it is', () => {
  const stored = { x: 400, y: 900, bongoCatPlaced: true };
  assert.equal(placement.defaultSpot(stored, { reservedTop: 66, gap: 12 }), null);
});

test('with the position synced across screens, the spot is stored as screen fractions', () => {
  const spot = plain(placement.defaultSpot({}, { reservedTop: 66, gap: 12, synced: true, screenWidth: 5120, screenHeight: 1440 }));
  assert.equal(spot.x, 12 / 5120);
  assert.equal(spot.y, 78 / 1440);
  assert.equal(spot.anchorX, 'end');
});

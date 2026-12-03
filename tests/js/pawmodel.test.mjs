import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const paws = loadQmlJs('PawModel.js');
const plain = (v) => JSON.parse(JSON.stringify(v)); // vm objects come from another realm
const at = (s, now) => plain(paws.layers(s, now));

const UP = ['pawL_up', 'pawR_up'];
const LEFT = ['pawL_down', 'pawR_up'];
const RIGHT = ['pawL_up', 'pawR_down'];
const BOTH = ['pawL_down', 'pawR_down'];

test('rest pose: both paws up, nothing due', () => {
  const s = paws.rest();
  assert.deepEqual(at(s, 0), UP);
  assert.equal(paws.nextDeadline(s, 0), null);
});

test('a Tap brings one paw down and lifts it after the tap timer', () => {
  const s = paws.press(paws.rest(), 'typing', 1000, 150);
  assert.deepEqual(at(s, 1000), LEFT);
  assert.equal(paws.nextDeadline(s, 1000), 1150);
  assert.deepEqual(at(s, 1149), LEFT);
  assert.deepEqual(at(s, 1150), UP);
});

test('Taps alternate left and right', () => {
  let s = paws.press(paws.rest(), 'typing', 1000, 100);
  s = paws.press(s, 'erase', 1200, 100);
  assert.deepEqual(at(s, 1200), RIGHT);
  s = paws.press(s, 'typing', 1400, 100);
  assert.deepEqual(at(s, 1400), LEFT);
});

test('a second key while one paw is tapped down brings both down', () => {
  let s = paws.press(paws.rest(), 'typing', 1000, 100);
  s = paws.press(s, 'typing', 1040, 100);
  assert.deepEqual(at(s, 1050), BOTH);
});

test('a further key while both are tapped down restarts both timers', () => {
  let s = paws.press(paws.rest(), 'typing', 1000, 100);
  s = paws.press(s, 'typing', 1040, 100);
  s = paws.press(s, 'typing', 1080, 100);
  assert.deepEqual(at(s, 1179), BOTH);
  assert.equal(paws.nextDeadline(s, 1080), 1180);
  assert.deepEqual(at(s, 1180), UP);
});

test('Space and Enter Slam: both paws down together for the tap timer', () => {
  for (const key of ['space', 'enter']) {
    const s = paws.press(paws.rest(), key, 1000, 120);
    assert.deepEqual(at(s, 1000), BOTH, key);
    assert.deepEqual(at(s, 1119), BOTH, key);
    assert.deepEqual(at(s, 1120), UP, key);
  }
});

test('a Slam during a Tap brings the other paw down too', () => {
  let s = paws.press(paws.rest(), 'typing', 1000, 100);
  s = paws.press(s, 'space', 1050, 100);
  assert.deepEqual(at(s, 1120), BOTH, 'the tapped paw restarted with the Slam');
  assert.deepEqual(at(s, 1150), UP);
});

test('a Modifier holds a paw down until its release, with no timer', () => {
  let s = paws.press(paws.rest(), 'modifier', 1000, 100);
  assert.deepEqual(at(s, 1000), LEFT);
  assert.deepEqual(at(s, 60000), LEFT);
  assert.equal(paws.nextDeadline(s, 1000), null);
  s = paws.release(s, 'modifier', 60000);
  assert.deepEqual(at(s, 60000), UP);
});

// Left held by a Modifier pressed at rest.
const leftHeld = () => paws.press(paws.rest(), 'modifier', 1000, 100);

test('with one paw held, Taps use only the free paw', () => {
  let s = paws.press(leftHeld(), 'typing', 2000, 100);
  assert.deepEqual(at(s, 2000), BOTH);
  assert.deepEqual(at(s, 2100), LEFT, 'free paw lifts, held paw stays');
  s = paws.press(s, 'typing', 2200, 100);
  assert.deepEqual(at(s, 2200), BOTH, 'the same free paw again, no alternation');
  s = paws.press(s, 'typing', 2250, 100);
  assert.equal(paws.nextDeadline(s, 2250), 2350, 'a key while the free paw is down restarts it');
});

test('with one paw held, a Slam brings down only the free paw', () => {
  const s = paws.press(leftHeld(), 'enter', 2000, 100);
  assert.deepEqual(at(s, 2000), BOTH);
  assert.deepEqual(at(s, 2100), LEFT);
});

test('a Modifier while the other paw is held takes the free paw', () => {
  let s = paws.press(leftHeld(), 'modifier', 2000, 100);
  assert.deepEqual(at(s, 2000), BOTH);
  s = paws.release(s, 'modifier', 3000);
  assert.deepEqual(at(s, 3000), LEFT, 'the later Modifier lets go first');
});

test('with both paws held nothing else moves', () => {
  let s = paws.press(leftHeld(), 'modifier', 2000, 100);
  for (const key of ['typing', 'erase', 'space', 'enter'])
    s = paws.press(s, key, 2500, 100);
  assert.deepEqual(at(s, 2500), BOTH);
  assert.equal(paws.nextDeadline(s, 2500), null, 'no Tap is running');
  s = paws.release(s, 'modifier', 3000);
  s = paws.release(s, 'modifier', 3000);
  assert.deepEqual(at(s, 3000), UP, 'no Tap left behind once both are released');
});

test('a third Modifier holds no paw, and its release lifts none', () => {
  let s = paws.press(leftHeld(), 'modifier', 2000, 100);
  s = paws.press(s, 'modifier', 2100, 100);
  s = paws.release(s, 'modifier', 3000);
  assert.deepEqual(at(s, 3000), BOTH);
  s = paws.release(s, 'modifier', 3100);
  assert.deepEqual(at(s, 3100), LEFT);
});

test('a Modifier during a Tap holds the free paw in turn and stops its timer', () => {
  let s = paws.press(paws.rest(), 'typing', 1000, 100);   // left tapped, right is next
  s = paws.press(s, 'modifier', 1050, 100);
  assert.deepEqual(at(s, 1050), BOTH);
  assert.deepEqual(at(s, 1100), RIGHT, 'the tapped paw still lifts on time');
  assert.deepEqual(at(s, 5000), RIGHT);
});

test('the Tap timer setting: 50-300 ms in 10 ms steps, 100 ms when unset or unusable', () => {
  assert.equal(paws.tapTimer.defaultValue, 100);
  assert.equal(paws.tapTimer.minimum, 50);
  assert.equal(paws.tapTimer.maximum, 300);
  assert.equal(paws.tapTimer.step, 10);
  assert.equal(paws.tapMs(undefined), 100);
  assert.equal(paws.tapMs('fast'), 100);
  assert.equal(paws.tapMs(180), 180);
  assert.equal(paws.tapMs(184), 180);
  assert.equal(paws.tapMs(20), 50);
  assert.equal(paws.tapMs(900), 300);
});

test('a stray Modifier release lifts nothing', () => {
  const s = paws.release(paws.press(paws.rest(), 'typing', 1000, 100), 'modifier', 1010);
  assert.deepEqual(at(s, 1010), LEFT);
});

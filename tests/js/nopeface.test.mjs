import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const nope = loadQmlJs('NopeFace.js');
const plain = (v) => JSON.parse(JSON.stringify(v)); // vm objects come from another realm
const rest = ['body', 'face_open', 'pawL_up', 'pawR_up'];
const nopeRest = ['body', 'face_nope', 'pawL_up', 'pawR_up'];

test('no Nope face before any Erase', () => {
  assert.deepEqual(plain(nope.dress(rest, nope.none(), 1000)), rest);
});

test('an Erase pulls the Nope face for the set time', () => {
  const s = nope.erase(nope.none(), 1000, 400);
  assert.deepEqual(plain(nope.dress(rest, s, 1000)), nopeRest);
  assert.deepEqual(plain(nope.dress(rest, s, 1399)), nopeRest);
  assert.deepEqual(plain(nope.dress(rest, s, 1400)), rest);
});

test('each new Erase restarts the time', () => {
  let s = nope.erase(nope.none(), 1000, 400);
  s = nope.erase(s, 1300, 400);
  assert.deepEqual(plain(nope.dress(rest, s, 1650)), nopeRest);
  assert.deepEqual(plain(nope.dress(rest, s, 1700)), rest);
});

test('the Nope face combines with any paw state and overrides any other face', () => {
  const s = nope.erase(nope.none(), 0, 400);
  for (const paws of [['pawL_down', 'pawR_up'], ['pawL_down', 'pawR_down'], ['pawL_up', 'pawR_down']])
    for (const f of ['face_open', 'face_blink', 'face_drowsy'])
      assert.deepEqual(plain(nope.dress(['body', f, ...paws], s, 100)), ['body', 'face_nope', ...paws]);
});

test('the next change is when the face ends, none once it is gone', () => {
  const s = nope.erase(nope.none(), 1000, 400);
  assert.equal(nope.nextDeadline(s, 1100), 1400);
  assert.equal(nope.nextDeadline(s, 1400), null);
  assert.equal(nope.nextDeadline(nope.none(), 0), null);
});

test('the Nope face setting: default 400 ms, 100-2000 ms in 50 ms steps', () => {
  assert.equal(nope.defaultMs, 400);
  assert.equal(nope.durationMs(undefined), 400);
  assert.equal(nope.durationMs('junk'), 400);
  assert.equal(nope.durationMs(750), 750);
  assert.equal(nope.durationMs(772), 750);
  assert.equal(nope.durationMs(776), 800);
  assert.equal(nope.durationMs(20), 100);
  assert.equal(nope.durationMs(9000), 2000);
});

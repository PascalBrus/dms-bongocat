import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const sleep = loadQmlJs('SleepModel.js');
const plain = (v) => JSON.parse(JSON.stringify(v)); // vm objects come from another realm

// Sleep stages: Idle -> Drowsy after 15 s -> Asleep after 60 s, counted from the last keypress.
const DEFAULT = { drowsyMs: 15000, asleepMs: 60000 };

test('the cat turns Drowsy, then Asleep, at the set times after the last keypress', () => {
  const s = sleep.keyPressed(sleep.awake(0, 0.5), 1000, 0.5);
  assert.equal(sleep.face(s, 1000, DEFAULT), 'face_open');
  assert.equal(sleep.face(s, 15999, DEFAULT), 'face_open');
  assert.equal(sleep.face(s, 16000, DEFAULT), 'face_drowsy');
  assert.equal(sleep.face(s, 60999, DEFAULT), 'face_drowsy');
  assert.equal(sleep.face(s, 61000, DEFAULT), 'face_asleep');
});

// Blinks: a 150 ms face_blink, the next one 2-6 s later (the random draw picks where).
test('while Idle the cat blinks for 150 ms, 2 to 6 s apart depending on the draw', () => {
  const early = sleep.awake(1000, 0);
  assert.equal(sleep.face(early, 2999, DEFAULT), 'face_open');
  assert.equal(sleep.face(early, 3000, DEFAULT), 'face_blink');
  assert.equal(sleep.face(early, 3149, DEFAULT), 'face_blink');
  assert.equal(sleep.face(early, 3150, DEFAULT), 'face_open');
  const late = sleep.awake(1000, 1);
  assert.equal(sleep.face(late, 3000, DEFAULT), 'face_open');
  assert.equal(sleep.face(late, 7000, DEFAULT), 'face_blink');
});

test('after a blink the next one is drawn afresh', () => {
  let s = sleep.awake(0, 0);                 // blinks at 2000
  s = sleep.advance(s, 2150, 0.5);           // blink over: next 4000 ms later
  assert.equal(sleep.face(s, 6149, DEFAULT), 'face_open');
  assert.equal(sleep.face(s, 6150, DEFAULT), 'face_blink');
  assert.equal(sleep.advance(s, 3000, 0.9).blinkAt, 6150, 'no new draw before the blink');
});

test('a keypress restarts the blink rhythm', () => {
  const s = sleep.keyPressed(sleep.awake(0, 0), 1900, 0);
  assert.equal(sleep.face(s, 2000, DEFAULT), 'face_open');
  assert.equal(sleep.face(s, 3900, DEFAULT), 'face_blink');
});

test('no blinks once Drowsy or Asleep', () => {
  const s = sleep.awake(0, 1);               // blinks at 6000, past Drowsy
  assert.equal(sleep.face(s, 6000, { drowsyMs: 5000, asleepMs: 30000 }), 'face_drowsy');
});

test('the next change is the blink start, blink end, Drowsy or Asleep, whichever is first', () => {
  const s = sleep.awake(0, 0);               // blink 2000-2150
  assert.equal(sleep.nextDeadline(s, 0, DEFAULT), 2000);
  assert.equal(sleep.nextDeadline(s, 2000, DEFAULT), 2150);
  assert.equal(sleep.nextDeadline(sleep.advance(s, 2150, 1), 2150, DEFAULT), 8150);
  const t = { drowsyMs: 5000, asleepMs: 30000 };
  const blinkAfterDrowsy = sleep.awake(0, 1); // blinks at 6000, Drowsy at 5000
  assert.equal(sleep.nextDeadline(blinkAfterDrowsy, 0, t), 5000);
  assert.equal(sleep.nextDeadline(blinkAfterDrowsy, 5000, t), 30000);
  assert.equal(sleep.nextDeadline(blinkAfterDrowsy, 30000, t), null, 'Asleep is the end');
});

// ---- Settings: Drowsy after (5-120 s, default 15), Asleep after (30-600 s, default 60) ----

test('the timing defaults to 15 s and 60 s', () => {
  assert.deepEqual(plain(sleep.timing(undefined)), DEFAULT);
  assert.deepEqual(plain(sleep.timing({})), DEFAULT);
});

test('the timing follows the stored sliders, in seconds', () => {
  assert.deepEqual(plain(sleep.timing({ drowsyAfter: 5, asleepAfter: 30 })), { drowsyMs: 5000, asleepMs: 30000 });
  assert.deepEqual(plain(sleep.timing({ drowsyAfter: 120, asleepAfter: 600 })), { drowsyMs: 120000, asleepMs: 600000 });
});

test('Asleep always comes after Drowsy, even from stored values that break the rule', () => {
  assert.deepEqual(plain(sleep.timing({ drowsyAfter: 90, asleepAfter: 60 })), { drowsyMs: 90000, asleepMs: 91000 });
  assert.deepEqual(plain(sleep.timing({ drowsyAfter: 90, asleepAfter: 90 })), { drowsyMs: 90000, asleepMs: 91000 });
});

test('the Asleep slider minimum stays above the Drowsy value', () => {
  assert.equal(sleep.asleepMinimum(15), 30);
  assert.equal(sleep.asleepMinimum(29), 30);
  assert.equal(sleep.asleepMinimum(30), 31);
  assert.equal(sleep.asleepMinimum(120), 121);
});

// ---- Dressing the paw pose with the sleep face ----

test('the sleep face replaces the open face and Asleep adds the z bubble on top', () => {
  const s = sleep.awake(0, 0.5);
  const pose = ['body', 'face_open', 'pawL_up', 'pawR_up'];
  assert.deepEqual(plain(sleep.dress(pose, s, 0, DEFAULT)), pose);
  assert.deepEqual(plain(sleep.dress(pose, s, 4000, DEFAULT)), ['body', 'face_blink', 'pawL_up', 'pawR_up']);
  assert.deepEqual(plain(sleep.dress(pose, s, 20000, DEFAULT)), ['body', 'face_drowsy', 'pawL_up', 'pawR_up']);
  assert.deepEqual(plain(sleep.dress(pose, s, 60000, DEFAULT)), ['body', 'face_asleep', 'pawL_up', 'pawR_up', 'zzz']);
});

test('Nope overrides the sleep faces while active', () => {
  const s = sleep.awake(0, 0);
  const nope = ['body', 'face_nope', 'pawL_down', 'pawR_down'];
  assert.deepEqual(plain(sleep.dress(nope, s, 2000, DEFAULT)), nope);
  assert.deepEqual(plain(sleep.dress(nope, s, 60000, DEFAULT)), nope);
});

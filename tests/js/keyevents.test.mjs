import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const ev = loadQmlJs('KeyEvents.js');
const plain = (v) => JSON.parse(JSON.stringify(v)); // vm objects come from another realm

test('a bongocat custom event becomes a key event with category and edge', () => {
  assert.deepEqual(plain(ev.parse('custom', 'bongocat,typing,press', false)), { kind: 'key', category: 'typing', edge: 'press' });
  assert.deepEqual(plain(ev.parse('custom', 'bongocat,modifier,release', false)), { kind: 'key', category: 'modifier', edge: 'release' });
  for (const c of ['space', 'enter', 'erase'])
    assert.equal(ev.parse('custom', `bongocat,${c},press`, false).category, c);
});

test('configreloaded asks for re-injection, locked or not', () => {
  assert.deepEqual(plain(ev.parse('configreloaded', '', false)), { kind: 'reload' });
  assert.deepEqual(plain(ev.parse('configreloaded', '', true)), { kind: 'reload' });
});

test('key events are dropped while DMS is locked', () => {
  assert.equal(ev.parse('custom', 'bongocat,typing,press', true), null);
  assert.equal(ev.parse('custom', 'bongocat,modifier,release', true), null);
});

test('other events and malformed bongocat events are ignored', () => {
  for (const [name, data] of [
    ['workspace', '8'],
    ['custom', 'bongoprobe,test'],
    ['custom', 'bongocatx,typing,press'],
    ['custom', 'bongocat,typing'],
    ['custom', 'bongocat,typing,press,123'],
    ['custom', 'bongocat,letter,press'],
    ['custom', 'bongocat,typing,hold'],
    ['custom', 'bongocat,typing,release'],
    ['custom', ''],
  ])
    assert.equal(ev.parse(name, data, false), null, `${name}>>${data}`);
});

// ---- hyprctl eval commands ----

test('the hook file path comes from its file URL', () => {
  assert.equal(ev.localPath('file:///home/u/.config/dms/plugins/dmsBongocat/bongocat.lua'),
    '/home/u/.config/dms/plugins/dmsBongocat/bongocat.lua');
  assert.equal(ev.localPath('file:///home/u/my%20plugins/bongocat.lua'), '/home/u/my plugins/bongocat.lua');
});

test('injection loads the hook, then sets the gate in the same Lua call', () => {
  assert.equal(ev.injectCode('/p/bongocat.lua', true), 'dofile([==[/p/bongocat.lua]==]); bongocat_set_gate(true)');
  assert.equal(ev.injectCode("/it's/bongocat.lua", false), "dofile([==[/it's/bongocat.lua]==]); bongocat_set_gate(false)");
});

test('a path that would break out of the Lua string is refused', () => {
  assert.throws(() => ev.injectCode('/a]==]os.exit()--/bongocat.lua', true));
});

test('gate and stop calls only touch the hook if it is loaded', () => {
  assert.equal(ev.gateCode(true), 'if bongocat_set_gate then bongocat_set_gate(true) end');
  assert.equal(ev.gateCode(false), 'if bongocat_set_gate then bongocat_set_gate(false) end');
  assert.equal(ev.stopCode(), 'if bongocat_stop then bongocat_stop() end');
});

test('a failed injection explains itself in the toast', () => {
  assert.equal(ev.failureMessage('ok\n', 0), '');
  assert.equal(ev.failureMessage('error: cannot open /x/bongocat.lua: No such file or directory\n', 7),
    'Bongo Cat: key hook failed to load: cannot open /x/bongocat.lua: No such file or directory');
  assert.equal(ev.failureMessage('', -1), 'Bongo Cat: key hook failed to load: hyprctl exited with code -1');
});

// ---- Placeholder Tap (until #19): every press taps, paws alternate, each lifts after 100 ms ----

const REST = ['body', 'face_open', 'pawL_up', 'pawR_up'];

test('at rest both paws are up and nothing is due', () => {
  const s = ev.idle();
  assert.deepEqual(plain(ev.pose(s, 0)), REST);
  assert.equal(ev.nextDeadline(s, 0), null);
});

test('taps alternate left and right paws', () => {
  let s = ev.tap(ev.idle(), 1000);
  assert.deepEqual(plain(ev.pose(s, 1000)), ['body', 'face_open', 'pawL_down', 'pawR_up']);
  s = ev.tap(s, 1300);
  assert.deepEqual(plain(ev.pose(s, 1300)), ['body', 'face_open', 'pawL_up', 'pawR_down']);
  s = ev.tap(s, 1600);
  assert.deepEqual(plain(ev.pose(s, 1600)), ['body', 'face_open', 'pawL_down', 'pawR_up']);
});

test('a paw lifts after a fixed 100 ms', () => {
  const s = ev.tap(ev.idle(), 1000);
  assert.equal(ev.nextDeadline(s, 1000), 1100);
  assert.deepEqual(plain(ev.pose(s, 1099)), ['body', 'face_open', 'pawL_down', 'pawR_up']);
  assert.deepEqual(plain(ev.pose(s, 1100)), REST);
  assert.equal(ev.nextDeadline(s, 1100), null);
});

test('quick taps bring both paws down, each lifting on its own timer', () => {
  let s = ev.tap(ev.idle(), 1000);
  s = ev.tap(s, 1040);
  assert.deepEqual(plain(ev.pose(s, 1050)), ['body', 'face_open', 'pawL_down', 'pawR_down']);
  assert.equal(ev.nextDeadline(s, 1050), 1100);
  assert.deepEqual(plain(ev.pose(s, 1100)), ['body', 'face_open', 'pawL_up', 'pawR_down']);
  assert.equal(ev.nextDeadline(s, 1100), 1140);
  assert.deepEqual(plain(ev.pose(s, 1140)), REST);
});

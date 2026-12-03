import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const choice = loadQmlJs('ColourChoice.js');
const look = loadQmlJs('CatLook.js');
const spec = look.catColourChoice;
const plain = (v) => JSON.parse(JSON.stringify(v)); // vm objects come from another realm

const mocha = { outline: '#11111b', fill: '#cdd6f4', accent: '#f5c2e7', desk: '#45475a' };
const materialLight = { outline: '#1d1b20', fill: '#fef7ff', accent: '#6750a4', desk: '#e8def8' };
const dark = { isLightMode: false };
const light = { isLightMode: true };

test('each cat colour preset gives the spec table colours', () => {
  assert.deepEqual(plain(choice.resolve(spec, 'mocha', {}, dark)), mocha);
  assert.deepEqual(plain(choice.resolve(spec, 'materialLight', {}, light)), materialLight);
});

test('Auto is Mocha in dark mode and Material light in light mode', () => {
  assert.deepEqual(plain(choice.resolve(spec, 'auto', {}, dark)), mocha);
  assert.deepEqual(plain(choice.resolve(spec, 'auto', {}, light)), materialLight);
});

test('Custom is the one stored colour set, the same in dark and light mode', () => {
  const stored = { catColours: 'custom', catOutline: '#000000', catFill: '#ffffff', catAccent: '#ff0000', catDesk: '#00ff00' };
  const want = { outline: '#000000', fill: '#ffffff', accent: '#ff0000', desk: '#00ff00' };
  assert.deepEqual(plain(choice.resolve(spec, 'custom', stored, dark)), want);
  assert.deepEqual(plain(choice.resolve(spec, 'custom', stored, light)), want);
});

test('Custom falls back to the default preset for a colour that was never stored', () => {
  const got = plain(choice.resolve(spec, 'custom', { catFill: '#ffffff' }, light));
  assert.deepEqual(got, { ...mocha, fill: '#ffffff' });
});

test('no stored or an unknown choice means the default preset, Mocha', () => {
  assert.deepEqual(plain(choice.resolve(spec, undefined, {}, light)), mocha);
  assert.deepEqual(plain(choice.resolve(spec, 'gone', {}, light)), mocha);
});

test('only theme-following choices lock the pickers', () => {
  assert.equal(choice.followsTheme(spec, 'auto'), true);
  for (const c of ['mocha', 'materialLight', 'custom'])
    assert.equal(choice.followsTheme(spec, c), false, c);
});

test('editing a picker away from the preset switches to Custom', () => {
  assert.equal(choice.choiceAfterEdit(spec, 'mocha', 'fill', '#123456', dark), 'custom');
  assert.equal(choice.choiceAfterEdit(spec, 'materialLight', 'desk', '#123456', dark), 'custom');
});

test('a picker set to the preset colour (the preset filling it) keeps the preset', () => {
  assert.equal(choice.choiceAfterEdit(spec, 'mocha', 'fill', '#cdd6f4', dark), 'mocha');
  assert.equal(choice.choiceAfterEdit(spec, 'mocha', 'fill', '#CDD6F4', dark), 'mocha', 'case does not matter');
  assert.equal(choice.choiceAfterEdit(spec, 'custom', 'fill', '#123456', dark), 'custom');
});

test('a theme-following choice never switches to Custom: its pickers are read-only', () => {
  // DMS flips to light mode: the pickers are refilled while the old colours still show.
  assert.equal(choice.choiceAfterEdit(spec, 'auto', 'fill', '#cdd6f4', light), 'auto');
});

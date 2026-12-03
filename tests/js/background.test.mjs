import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const choice = loadQmlJs('ColourChoice.js');
const spec = loadQmlJs('Background.js').backgroundColourChoice;
const plain = (v) => JSON.parse(JSON.stringify(v)); // vm objects come from another realm

const theme = { surfaceContainer: '#2b2930' };

test('Background colour dropdown: Adaptive (default), Mocha base, Material light, Custom', () => {
  assert.deepEqual(plain(spec.options).map((o) => o.label), ['Adaptive', 'Mocha base', 'Material light', 'Custom']);
  assert.equal(spec.defaultChoice, 'adaptive');
});

test('Adaptive is the DMS theme surfaceContainer, whatever it is now', () => {
  assert.deepEqual(plain(choice.resolve(spec, 'adaptive', {}, theme)), { background: '#2b2930' });
  assert.deepEqual(plain(choice.resolve(spec, 'adaptive', {}, { surfaceContainer: '#f3edf7' })), { background: '#f3edf7' });
  assert.equal(choice.followsTheme(spec, 'adaptive'), true);
});

test('Mocha base and Material light give the spec table colours', () => {
  assert.deepEqual(plain(choice.resolve(spec, 'mochaBase', {}, theme)), { background: '#1e1e2e' });
  assert.deepEqual(plain(choice.resolve(spec, 'materialLight', {}, theme)), { background: '#f3f0f4' });
});

test('Custom is the stored background colour', () => {
  const stored = { backgroundColour: 'custom', backgroundCustom: '#123456' };
  assert.deepEqual(plain(choice.resolve(spec, 'custom', stored, theme)), { background: '#123456' });
});

test('editing the picker under a fixed preset switches to Custom', () => {
  assert.equal(choice.choiceAfterEdit(spec, 'mochaBase', 'background', '#123456', theme), 'custom');
  assert.equal(choice.choiceAfterEdit(spec, 'mochaBase', 'background', '#1e1e2e', theme), 'mochaBase');
});

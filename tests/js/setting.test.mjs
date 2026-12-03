import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const setting = loadQmlJs('Setting.js');
const slider = { key: 'x', label: 'Thing', defaultValue: 20, minimum: 10, maximum: 40, step: 5, unit: 'ms' };

test('a stored value is snapped to the step and kept in range', () => {
  assert.equal(setting.value(slider, 22), 20);
  assert.equal(setting.value(slider, 23), 25);
  assert.equal(setting.value(slider, '35'), 35);
  assert.equal(setting.value(slider, 1), 10);
  assert.equal(setting.value(slider, 99), 40);
});

test('nothing usable stored gives the default', () => {
  for (const stored of [undefined, null, '', 'abc', Infinity])
    assert.equal(setting.value(slider, stored), 20, String(stored));
});

test('the label carries the default and unit', () => {
  assert.equal(setting.label(slider), 'Thing (default 20 ms)');
});

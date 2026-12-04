import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { pluginDir, loadQmlJs } from './load.mjs';

const manifest = () => JSON.parse(fs.readFileSync(path.join(pluginDir, 'plugin.json'), 'utf8'));

test('manifest declares the Bongo Cat desktop widget and no bar widget', () => {
  const m = manifest();
  assert.equal(m.id, 'dmsBongocat');
  assert.equal(m.name, 'Bongo Cat');
  assert.equal(m.type, 'desktop');
  assert.deepEqual(m.capabilities, ['desktop-widget']);
  assert.equal(m.components, undefined, 'only the legacy desktop component, no bar component');
});

test('manifest files exist inside the plugin dir', () => {
  const m = manifest();
  for (const f of [m.component, m.settings]) {
    assert.ok(!f.includes('..'), `${f} must not leave the plugin dir (DMS refuses ..)`);
    assert.ok(fs.existsSync(path.join(pluginDir, f)), `${f} exists`);
  }
  assert.ok(m.permissions.includes('settings_write'), 'DMS needs settings_write to show the settings page');
});

test('the plugin ships the generated art from art/PixelArt.js', () => {
  assert.equal(fs.readlinkSync(path.join(pluginDir, 'PixelArt.js')), '../art/PixelArt.js');
  const { art } = loadQmlJs('PixelArt.js');
  for (const name of ['body', 'face_open', 'pawL_up', 'pawR_up'])
    assert.equal(art.layers[name].length, art.h, name);
});

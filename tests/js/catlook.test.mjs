import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadQmlJs } from './load.mjs';

const look = loadQmlJs('CatLook.js');
const plain = (v) => JSON.parse(JSON.stringify(v)); // vm objects come from another realm

test('rest pose is body, open face and both paws up, bottom layer first', () => {
  assert.deepEqual(plain(look.restPose()), ['body', 'face_open', 'pawL_up', 'pawR_up']);
});

test('Catppuccin Mocha colour roles', () => {
  assert.deepEqual(plain(look.mocha), { outline: '#11111b', fill: '#cdd6f4', accent: '#f5c2e7', desk: '#45475a' });
});

test('layer cells: each non-empty cell gets its colour role, empty cells are left out', () => {
  const colours = { outline: 'O', fill: 'F', accent: 'A', desk: 'D' };
  const cells = plain(look.layerCells(['K.W', '.PD'], colours));
  assert.deepEqual(cells, [
    { x: 0, y: 0, color: 'O' },
    { x: 2, y: 0, color: 'F' },
    { x: 1, y: 1, color: 'A' },
    { x: 2, y: 1, color: 'D' },
  ]);
});

test('cell edges land on whole device pixels with no gaps or overlaps at any scale', () => {
  // 32 cells into 100 px: cell = 3.125
  const edges = [];
  for (let i = 0; i < 32; i++) edges.push(plain(look.cellSpan(i, 3.125)));
  assert.deepEqual(edges[0], { start: 0, size: 3 });
  for (const e of edges) assert.ok(Number.isInteger(e.start) && Number.isInteger(e.size) && e.size >= 3);
  for (let i = 1; i < 32; i++) assert.equal(edges[i].start, edges[i - 1].start + edges[i - 1].size);
  assert.equal(edges[31].start + edges[31].size, 100);
});

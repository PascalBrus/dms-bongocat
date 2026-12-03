// Loads a QML `.pragma library` JS file into node, so the file we ship is the file we test.
// Top-level `var`/`function` declarations become properties of the returned object.
import fs from 'node:fs';
import vm from 'node:vm';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const repo = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
export const pluginDir = path.join(repo, 'dmsBongocat');

export function loadQmlJs(file, extra = {}) {
  const full = path.resolve(pluginDir, file);
  const src = fs.readFileSync(full, 'utf8').replace(/^\s*\.pragma library\s*$/m, '');
  const ctx = { ...extra };
  vm.createContext(ctx);
  vm.runInContext(src, ctx, { filename: full });
  return ctx;
}

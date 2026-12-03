// Loads a QML `.pragma library` JS file into node, so the file we ship is the file we test.
// Top-level `var`/`function` declarations become properties of the returned object.
// `.import "Other.js" as Other` lines load Other.js the same way, as `Other`.
import fs from 'node:fs';
import vm from 'node:vm';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const repo = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
export const pluginDir = path.join(repo, 'dmsBongocat');

export function loadQmlJs(file, extra = {}) {
  const full = path.resolve(pluginDir, file);
  const ctx = { ...extra };
  const src = fs.readFileSync(full, 'utf8')
    .replace(/^\s*\.pragma library\s*$/m, '')
    .replace(/^\s*\.import\s+"([^"]+\.js)"\s+as\s+(\w+)\s*;?\s*$/gm, (_, dep, name) => {
      ctx[name] = loadQmlJs(path.join(path.dirname(path.relative(pluginDir, full)), dep));
      return '';
    });
  vm.createContext(ctx);
  vm.runInContext(src, ctx, { filename: full });
  return ctx;
}

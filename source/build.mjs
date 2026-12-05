// Bundles src/*.js + template.html into the single self-contained ../index.html
import { readFileSync, writeFileSync } from 'node:fs';
import { gzipSync } from 'node:zlib';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const here = path.dirname(fileURLToPath(import.meta.url));
const FILES = ['math.js', 'palette.js', 'audio.js', 'splat.js', 'world.js', 'story.js', 'game.js', 'main.js'];
const readable = process.argv.includes('--readable');

let js = FILES.map((f) => readFileSync(path.join(here, 'src', f), 'utf8')).join('\n');
const tpl = readFileSync(path.join(here, 'template.html'), 'utf8');
const wrap = (body) =>
  `(()=>{${body}\n})();`;

function minGlsl(src) {
  return src
    .replace(/\/\*[\s\S]*?\*\//g, ' ')
    .replace(/\/\/[^\n]*/g, ' ')
    .replace(/\n\s*#/g, '\n#')
    .replace(/[ \t]+/g, ' ')
    .trim();
}

function findEsbuild() {
  const req = createRequire(import.meta.url);
  try { return req('esbuild'); } catch {}
  return null;
}

let html;
if (readable) {
  html = tpl.replace('/*SCRIPT*/', () => wrap(js));
} else {
  js = js.replace(/\/\*glsl\*\/`([^`]*)`/g, (_, g) => '`' + minGlsl(g) + '`');
  const esbuild = findEsbuild();
  const wrapped = wrap(js);
  const code = esbuild
    ? esbuild.transformSync(wrapped, { minify: true, target: 'es2022', legalComments: 'none' }).code.trim()
    : wrapped;
  const css = (_, s) => '<style>' + (esbuild ? esbuild.transformSync(s, { loader: 'css', minify: true }).code.trim() : s) + '</style>';
  html = tpl
    .replace(/<style>([^]*?)(?=<\/style>)/, css)
    .replace(/>\s+</g, '><')
    .replace('/*SCRIPT*/', () => code);
}

writeFileSync(path.join(here, '..', 'index.html'), html);
const gz = gzipSync(Buffer.from(html), { level: 9 }).length;
console.log(`index.html: ${(html.length / 1024).toFixed(1)} kB${readable ? ' (readable)' : ''}, ${(gz / 1024).toFixed(1)} kB gzipped`);

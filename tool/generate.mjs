#!/usr/bin/env node
// tool/generate.mjs
//
// Generates the Dart icon data from the vendored Hairline Icons SVGs.
//
//   node tool/generate.mjs          # write generated files
//   node tool/generate.mjs --check  # exit 1 when files are stale
//
// Source: third_party/hairline-icons/ (svg/<name>[-solid].svg on the 20 px grid,
// svg/16/<name>[-solid].svg on the 16 px grid, meta.json).
//
// Every path is normalised to absolute M/L/C/Q/Z commands (arcs and circles become
// cubic Béziers) so the Dart runtime only needs a tiny parser. Any SVG feature this
// script does not understand fails the run instead of rendering wrong.

import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SOURCE = path.join(root, 'third_party', 'hairline-icons');
const OUTPUTS = {
  icons: path.join(root, 'lib', 'src', 'hairline_icons.g.dart'),
  catalog: path.join(root, 'lib', 'src', 'hairline_icons_catalog.g.dart'),
};
const NOTE = 'GENERATED FILE — DO NOT EDIT. Source: third_party/hairline-icons. Run `node tool/generate.mjs`.';
const PRECISION = 3;

const fail = (msg) => {
  throw new Error(`hairline-icons: ${msg}`);
};

// ---------------------------------------------------------------------------
// Minimal SVG tokenizer (the source files are machine-written, one line each).
// ---------------------------------------------------------------------------

function parseAttributes(source, where) {
  const attrs = {};
  const re = /([a-zA-Z-]+)="([^"]*)"/g;
  for (const match of source.matchAll(re)) {
    attrs[match[1]] = match[2];
  }
  const leftover = source.replace(re, '').replace(/[\s/]/g, '');
  if (leftover) fail(`${where}: unparsed attribute text "${leftover}"`);
  return attrs;
}

function parseSvg(text, where) {
  const rootNode = { tag: '#root', attrs: {}, children: [] };
  const stack = [rootNode];
  const re = /<(\/?)([a-zA-Z]+)([^>]*?)(\/?)>/g;
  let last = 0;
  for (const match of text.matchAll(re)) {
    const between = text.slice(last, match.index).trim();
    if (between) fail(`${where}: unexpected text "${between.slice(0, 40)}"`);
    last = match.index + match[0].length;
    const [, closing, tag, rawAttrs, selfClosing] = match;
    if (closing) {
      const open = stack.pop();
      if (open.tag !== tag) fail(`${where}: </${tag}> closes <${open.tag}>`);
      continue;
    }
    const node = { tag, attrs: parseAttributes(rawAttrs, where), children: [] };
    stack.at(-1).children.push(node);
    if (!selfClosing) stack.push(node);
  }
  if (text.slice(last).trim()) fail(`${where}: trailing text`);
  if (stack.length !== 1) fail(`${where}: unclosed <${stack.at(-1).tag}>`);
  const [svg] = rootNode.children;
  if (rootNode.children.length !== 1 || svg.tag !== 'svg') fail(`${where}: expected a single <svg> root`);
  return svg;
}

// ---------------------------------------------------------------------------
// Path normalisation: any SVG path → absolute M/L/C/Q/Z.
// ---------------------------------------------------------------------------

const ARGS = { M: 2, L: 2, H: 1, V: 1, C: 6, S: 4, Q: 4, T: 2, A: 7, Z: 0 };

function tokenizePath(d, where) {
  const tokens = d.match(/[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?/g) ?? [];
  const stripped = d.replace(/[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?|[\s,]/g, '');
  if (stripped) fail(`${where}: bad path data near "${stripped.slice(0, 20)}"`);
  return tokens;
}

function arcToCubics(x1, y1, rx, ry, phiDeg, largeArc, sweep, x2, y2) {
  if (x1 === x2 && y1 === y2) return [];
  if (rx === 0 || ry === 0) return [[x1, y1, x2, y2, x2, y2]];
  const phi = (phiDeg * Math.PI) / 180;
  const cos = Math.cos(phi);
  const sin = Math.sin(phi);
  const dx = (x1 - x2) / 2;
  const dy = (y1 - y2) / 2;
  const x1p = cos * dx + sin * dy;
  const y1p = -sin * dx + cos * dy;
  rx = Math.abs(rx);
  ry = Math.abs(ry);
  const lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry);
  if (lambda > 1) {
    rx *= Math.sqrt(lambda);
    ry *= Math.sqrt(lambda);
  }
  const num = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p;
  const den = rx * rx * y1p * y1p + ry * ry * x1p * x1p;
  const sign = largeArc === sweep ? -1 : 1;
  const coef = sign * Math.sqrt(Math.max(0, num / den));
  const cxp = (coef * rx * y1p) / ry;
  const cyp = (-coef * ry * x1p) / rx;
  const cx = cos * cxp - sin * cyp + (x1 + x2) / 2;
  const cy = sin * cxp + cos * cyp + (y1 + y2) / 2;
  const angle = (ux, uy, vx, vy) => {
    const a = Math.atan2(ux * vy - uy * vx, ux * vx + uy * vy);
    return a;
  };
  const theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry);
  let delta = angle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry);
  if (!sweep && delta > 0) delta -= 2 * Math.PI;
  if (sweep && delta < 0) delta += 2 * Math.PI;
  const segments = Math.max(1, Math.ceil(Math.abs(delta) / (Math.PI / 2) - 1e-9));
  const step = delta / segments;
  const k = (4 / 3) * Math.tan(step / 4);
  const point = (t) => [cx + rx * Math.cos(t) * cos - ry * Math.sin(t) * sin, cy + rx * Math.cos(t) * sin + ry * Math.sin(t) * cos];
  const deriv = (t) => [-rx * Math.sin(t) * cos - ry * Math.cos(t) * sin, -rx * Math.sin(t) * sin + ry * Math.cos(t) * cos];
  const cubics = [];
  for (let i = 0; i < segments; i++) {
    const t1 = theta1 + i * step;
    const t2 = t1 + step;
    const [p1x, p1y] = point(t1);
    const [p2x, p2y] = i === segments - 1 ? [x2, y2] : point(t2);
    const [d1x, d1y] = deriv(t1);
    const [d2x, d2y] = deriv(t2);
    cubics.push([p1x + k * d1x, p1y + k * d1y, p2x - k * d2x, p2y - k * d2y, p2x, p2y]);
  }
  return cubics;
}

function normalizePath(d, where) {
  const tokens = tokenizePath(d, where);
  const out = [];
  let i = 0;
  let cmd = null;
  let x = 0, y = 0, startX = 0, startY = 0;
  let lastCtrl = null; // [x, y, kind]
  const take = (n) => {
    const nums = tokens.slice(i, i + n).map(Number);
    if (nums.length !== n || nums.some(Number.isNaN)) fail(`${where}: command ${cmd} expects ${n} numbers`);
    i += n;
    return nums;
  };
  while (i < tokens.length) {
    if (/[a-zA-Z]/.test(tokens[i])) cmd = tokens[i++];
    else if (!cmd) fail(`${where}: path must start with a command`);
    const upper = cmd.toUpperCase();
    if (!(upper in ARGS)) fail(`${where}: unsupported path command ${cmd}`);
    const rel = cmd !== upper;
    const ox = rel ? x : 0;
    const oy = rel ? y : 0;
    switch (upper) {
      case 'M': {
        const [px, py] = take(2);
        x = ox + px; y = oy + py; startX = x; startY = y;
        out.push(['M', x, y]);
        cmd = rel ? 'l' : 'L';
        lastCtrl = null;
        break;
      }
      case 'L': case 'H': case 'V': case 'T': {
        if (upper === 'T') fail(`${where}: T command is not supported`);
        const nums = take(ARGS[upper]);
        if (upper === 'L') { x = ox + nums[0]; y = oy + nums[1]; }
        if (upper === 'H') x = (rel ? x : 0) + nums[0];
        if (upper === 'V') y = (rel ? y : 0) + nums[0];
        out.push(['L', x, y]);
        lastCtrl = null;
        break;
      }
      case 'C': case 'S': {
        let c1x, c1y, c2x, c2y, ex, ey;
        if (upper === 'C') {
          const n = take(6);
          [c1x, c1y, c2x, c2y, ex, ey] = [ox + n[0], oy + n[1], ox + n[2], oy + n[3], ox + n[4], oy + n[5]];
        } else {
          const n = take(4);
          [c1x, c1y] = lastCtrl?.[2] === 'C' ? [2 * x - lastCtrl[0], 2 * y - lastCtrl[1]] : [x, y];
          [c2x, c2y, ex, ey] = [ox + n[0], oy + n[1], ox + n[2], oy + n[3]];
        }
        out.push(['C', c1x, c1y, c2x, c2y, ex, ey]);
        lastCtrl = [c2x, c2y, 'C'];
        x = ex; y = ey;
        break;
      }
      case 'Q': {
        const n = take(4);
        const [cx, cy, ex, ey] = [ox + n[0], oy + n[1], ox + n[2], oy + n[3]];
        out.push(['Q', cx, cy, ex, ey]);
        lastCtrl = [cx, cy, 'Q'];
        x = ex; y = ey;
        break;
      }
      case 'A': {
        const [rx, ry, rot, large, sweep, px, py] = take(7);
        const ex = ox + px;
        const ey = oy + py;
        for (const c of arcToCubics(x, y, rx, ry, rot, large !== 0, sweep !== 0, ex, ey)) out.push(['C', ...c]);
        x = ex; y = ey;
        lastCtrl = null;
        break;
      }
      case 'Z': {
        out.push(['Z']);
        x = startX; y = startY;
        lastCtrl = null;
        break;
      }
    }
  }
  if (out.length === 0 || out[0][0] !== 'M') fail(`${where}: path must start with M`);
  return out;
}

const fmt = (n) => {
  const v = Number(n.toFixed(PRECISION));
  return Object.is(v, -0) ? '0' : String(v);
};
const serializePath = (segments) => segments.map(([c, ...nums]) => c + nums.map(fmt).join(' ')).join('');

function circlePath(cx, cy, r) {
  const k = 0.5522847498307936 * r;
  return [
    ['M', cx + r, cy],
    ['C', cx + r, cy + k, cx + k, cy + r, cx, cy + r],
    ['C', cx - k, cy + r, cx - r, cy + k, cx - r, cy],
    ['C', cx - r, cy - k, cx - k, cy - r, cx, cy - r],
    ['C', cx + k, cy - r, cx + r, cy - k, cx + r, cy],
    ['Z'],
  ];
}

function rectPath(x, y, w, h) {
  return [['M', x, y], ['L', x + w, y], ['L', x + w, y + h], ['L', x, y + h], ['Z']];
}

// ---------------------------------------------------------------------------
// SVG → glyph model.
// ---------------------------------------------------------------------------

const STYLE_KEYS = ['fill', 'stroke', 'stroke-width', 'stroke-linecap', 'stroke-linejoin'];
const SHAPE_ATTRS = { path: ['d'], circle: ['cx', 'cy', 'r'], rect: ['x', 'y', 'width', 'height'] };

function inheritStyle(parent, attrs) {
  const style = { ...parent };
  for (const key of STYLE_KEYS) if (key in attrs) style[key] = attrs[key];
  return style;
}

function checkAttrs(node, allowed, where) {
  for (const key of Object.keys(node.attrs)) {
    if (!allowed.includes(key)) fail(`${where}: <${node.tag}> has unsupported attribute "${key}"`);
  }
}

function shapeSegments(node, where) {
  checkAttrs(node, [...SHAPE_ATTRS[node.tag], ...STYLE_KEYS], where);
  const num = (k, fallback) => {
    if (!(k in node.attrs)) {
      if (fallback === undefined) fail(`${where}: <${node.tag}> is missing "${k}"`);
      return fallback;
    }
    const v = Number(node.attrs[k]);
    if (Number.isNaN(v)) fail(`${where}: <${node.tag}> ${k} is not a number`);
    return v;
  };
  switch (node.tag) {
    case 'path': return normalizePath(node.attrs.d, where);
    case 'circle': return circlePath(num('cx'), num('cy'), num('r'));
    case 'rect': return rectPath(num('x', 0), num('y', 0), num('width'), num('height'));
    default: return fail(`${where}: unsupported element <${node.tag}>`);
  }
}

function checkRoundJoin(style, where) {
  if (style['stroke-linejoin'] !== 'round') fail(`${where}: only round stroke joins are supported`);
}

function visibleShape(node, style, rootWidth, where) {
  const fill = style.fill === 'currentColor';
  const stroke = style.stroke === 'currentColor';
  if (!['none', 'currentColor'].includes(style.fill)) fail(`${where}: fill must be none or currentColor`);
  if (!['none', 'currentColor'].includes(style.stroke)) fail(`${where}: stroke must be none or currentColor`);
  if (!fill && !stroke) fail(`${where}: shape draws nothing`);
  if (stroke) {
    checkRoundJoin(style, where);
    if (style['stroke-linecap'] !== 'round') fail(`${where}: visible strokes must use round caps`);
    if (style['stroke-width'] !== rootWidth) fail(`${where}: stroke-width other than the root's is not supported`);
  }
  return { path: serializePath(shapeSegments(node, where)), fill, stroke };
}

// Mask shapes paint pure black (cut away) or pure white (reveal), filled, stroked or both.
function maskShape(node, style, where) {
  const fill = style.fill && style.fill !== 'none' ? style.fill : null;
  const stroke = style.stroke && style.stroke !== 'none' ? style.stroke : null;
  const colors = new Set([fill, stroke].filter(Boolean));
  if (colors.size !== 1) fail(`${where}: mask shapes must use one paint colour`);
  const [color] = colors;
  if (!['#fff', '#000'].includes(color)) fail(`${where}: mask colour ${color} is not supported (only #fff/#000)`);
  let strokeWidth = null;
  let roundCap = false;
  if (stroke) {
    checkRoundJoin(style, where);
    strokeWidth = Number(style['stroke-width']);
    if (!(strokeWidth > 0)) fail(`${where}: mask stroke needs a stroke-width`);
    const cap = style['stroke-linecap'] ?? 'butt';
    if (!['round', 'butt'].includes(cap)) fail(`${where}: mask stroke cap ${cap} is not supported`);
    roundCap = cap === 'round';
  }
  return { path: serializePath(shapeSegments(node, where)), reveal: color === '#fff', fill: Boolean(fill), strokeWidth, roundCap };
}

function parseMask(node, grid, where) {
  checkAttrs(node, ['id', 'maskUnits', 'x', 'y', 'width', 'height', ...STYLE_KEYS], where);
  const a = node.attrs;
  if (a.maskUnits !== 'userSpaceOnUse' || +a.x !== 0 || +a.y !== 0 || +a.width !== grid || +a.height !== grid) {
    fail(`${where}: mask region must cover the whole ${grid} px grid`);
  }
  const style = inheritStyle({}, a);
  return node.children.map((child) => {
    if (!(child.tag in SHAPE_ATTRS)) fail(`${where}: unsupported mask child <${child.tag}>`);
    return maskShape(child, inheritStyle(style, child.attrs), where);
  });
}

function parseGlyph(file, grid) {
  const where = path.relative(root, file);
  const svg = parseSvg(readFileSync(file, 'utf8').trim(), where);
  const a = svg.attrs;
  if (a.viewBox !== `0 0 ${grid} ${grid}`) fail(`${where}: viewBox must be 0 0 ${grid} ${grid}`);
  checkAttrs(svg, ['xmlns', 'viewBox', 'width', 'height', ...STYLE_KEYS], where);
  const rootStyle = inheritStyle({}, a);
  const rootWidth = rootStyle['stroke-width'];
  const masks = new Map();
  const nodes = [];
  for (const child of svg.children) {
    if (child.tag === 'mask') {
      if (!child.attrs.id) fail(`${where}: mask without id`);
      masks.set(child.attrs.id, parseMask(child, grid, where));
    } else if (child.tag === 'g') {
      checkAttrs(child, ['mask', ...STYLE_KEYS], where);
      const id = /^url\(#(.+)\)$/.exec(child.attrs.mask ?? '')?.[1];
      if (!id || !masks.has(id)) fail(`${where}: <g> must reference a mask declared before it`);
      const style = inheritStyle(rootStyle, child.attrs);
      const children = child.children.map((c) => {
        if (!(c.tag in SHAPE_ATTRS)) fail(`${where}: unsupported <g> child <${c.tag}>`);
        return visibleShape(c, inheritStyle(style, c.attrs), rootWidth, where);
      });
      nodes.push({ kind: 'mask', children, mask: masks.get(id) });
    } else if (child.tag in SHAPE_ATTRS) {
      nodes.push({ kind: 'shape', ...visibleShape(child, inheritStyle(rootStyle, child.attrs), rootWidth, where) });
    } else {
      fail(`${where}: unsupported element <${child.tag}>`);
    }
  }
  if (nodes.length === 0) fail(`${where}: glyph draws nothing`);
  return nodes;
}

// ---------------------------------------------------------------------------
// Dart emission.
// ---------------------------------------------------------------------------

const RESERVED = new Set(['assert', 'break', 'case', 'catch', 'class', 'const', 'continue', 'default', 'do', 'else',
  'enum', 'extends', 'false', 'final', 'finally', 'for', 'if', 'in', 'is', 'new', 'null', 'rethrow', 'return',
  'super', 'switch', 'this', 'throw', 'true', 'try', 'var', 'void', 'while', 'with', 'hashCode', 'runtimeType',
  'toString', 'noSuchMethod']);

function dartName(name) {
  const camel = name.replace(/-([a-z0-9])/g, (_, c) => c.toUpperCase());
  if (!/^[a-zA-Z][a-zA-Z0-9]*$/.test(camel)) fail(`cannot turn "${name}" into a Dart identifier`);
  return RESERVED.has(camel) ? `${camel}Icon` : camel;
}

const dartString = (s) => `'${s.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/\$/g, '\\$')}'`;
const docText = (s) => s.replace(/[\r\n]+/g, ' ').replace(/\*\//g, '* /');

function emitShape({ path: d, fill, stroke }) {
  const ctor = fill && stroke ? 'fillStroke' : fill ? 'fill' : 'stroke';
  return `HairlineShape.${ctor}(${dartString(d)})`;
}

function emitMaskShape({ path: d, reveal, fill, strokeWidth, roundCap }) {
  const args = [dartString(d)];
  if (fill) args.push('fill: true');
  if (strokeWidth !== null) args.push(`strokeWidth: ${fmt(strokeWidth)}`);
  if (strokeWidth !== null && !roundCap) args.push('roundCap: false');
  return `HairlineMaskShape.${reveal ? 'reveal' : 'cut'}(${args.join(', ')})`;
}

function emitGlyph(nodes) {
  const items = nodes.map((n) => (n.kind === 'shape'
    ? emitShape(n)
    : `HairlineMaskGroup([${n.children.map(emitShape).join(', ')}], [${n.mask.map(emitMaskShape).join(', ')}])`));
  return `HairlineGlyph([${items.join(', ')}])`;
}

function loadIcon(meta) {
  const file = (dir, solid) => path.join(SOURCE, 'svg', ...dir, `${meta.name}${solid ? '-solid' : ''}.svg`);
  const raw = (dir, solid) => {
    const f = file(dir, solid);
    if (!existsSync(f)) fail(`missing ${path.relative(root, f)}`);
    return readFileSync(f, 'utf8').trim();
  };
  const distinct20 = raw([], false) !== raw([], true);
  const distinct16 = raw(['16'], false) !== raw(['16'], true);
  if (distinct20 !== distinct16) fail(`${meta.name}: solid differs from outline on one grid only`);
  return {
    meta,
    id: dartName(meta.name),
    outline20: parseGlyph(file([], false), 20),
    outline16: parseGlyph(file(['16'], false), 16),
    solid20: distinct20 ? parseGlyph(file([], true), 20) : null,
    solid16: distinct16 ? parseGlyph(file(['16'], true), 16) : null,
  };
}

function emitIcon(icon) {
  const { meta } = icon;
  const keywords = meta.keywords.length ? ` Keywords: ${meta.keywords.join(', ')}.` : '';
  const solid = icon.solid20 ? '' : ' Has no distinct solid drawing.';
  const lines = [
    `  /// ${docText(meta.title)} · ${docText(meta.group)} · replaces Lucide \`${docText(meta.lucide)}\`.${docText(keywords)}${solid}`,
    `  static const ${icon.id} = HairlineIconData(`,
    `    name: ${dartString(meta.name)},`,
    `    outline20: ${emitGlyph(icon.outline20)},`,
    `    outline16: ${emitGlyph(icon.outline16)},`,
  ];
  if (icon.solid20) {
    lines.push(`    solid20: ${emitGlyph(icon.solid20)},`, `    solid16: ${emitGlyph(icon.solid16)},`);
  }
  lines.push('  );');
  return lines.join('\n');
}

function generate() {
  const meta = JSON.parse(readFileSync(path.join(SOURCE, 'meta.json'), 'utf8'));
  if (!Array.isArray(meta.icons) || meta.icons.length === 0) fail('meta.json has no icons');
  const icons = meta.icons.map(loadIcon);
  const ids = new Set();
  for (const icon of icons) {
    if (ids.has(icon.id)) fail(`duplicate Dart name ${icon.id}`);
    ids.add(icon.id);
  }
  const version = readFileSync(path.join(SOURCE, 'VERSION'), 'utf8').trim().replace(/\n/g, ' · ');
  const iconsDart = [
    '// dart format off',
    `// ${NOTE}`,
    `// Hairline Icons ${meta.version} (MIT) · ${version}`,
    '',
    "import 'hairline_glyph.dart';",
    "import 'hairline_icon_data.dart';",
    '',
    `/// The ${icons.length} Hairline icons. Unused icons are tree-shaken from release builds.`,
    '///',
    '/// Render them with `HairlineIcon`, never by reading the glyphs directly.',
    'abstract final class HairlineIcons {',
    icons.map(emitIcon).join('\n\n'),
    '}',
    '',
  ].join('\n');
  const catalogDart = [
    '// dart format off',
    `// ${NOTE}`,
    '//',
    '// Every icon by upstream name. Exported only from `package:hairline_icons_flutter/catalog.dart`:',
    '// importing it keeps all icons in the build, so use it for galleries, pickers and tests.',
    '',
    "import 'hairline_icon_data.dart';",
    "import 'hairline_icons.g.dart';",
    '',
    '/// All Hairline icons keyed by upstream kebab-case name (`circle-check`), in upstream order.',
    'const Map<String, HairlineIconData> hairlineIconCatalog = {',
    ...icons.map((i) => `  ${dartString(i.meta.name)}: HairlineIcons.${i.id},`),
    '};',
    '',
  ].join('\n');
  return { icons: iconsDart, catalog: catalogDart };
}

function main() {
  const check = process.argv.includes('--check');
  const outputs = generate();
  let stale = false;
  for (const [key, content] of Object.entries(outputs)) {
    const file = OUTPUTS[key];
    const rel = path.relative(root, file);
    if (check) {
      if (!existsSync(file) || readFileSync(file, 'utf8') !== content) {
        console.error(`stale: ${rel}`);
        stale = true;
      }
    } else {
      mkdirSync(path.dirname(file), { recursive: true });
      writeFileSync(file, content);
      console.log(`wrote ${rel} (${(content.length / 1024).toFixed(0)} KiB)`);
    }
  }
  if (stale) {
    console.error('Run `node tool/generate.mjs` and commit the result.');
    process.exit(1);
  }
}

main();

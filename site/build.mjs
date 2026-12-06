// Builds the PUTS Secreto landing page into dist/.
//
// The page is plain HTML (src/index.html). KODev Design System components are written as
// <kd-name prop="value"></kd-name> tags and rendered here, at build time, with the same React
// bundle the admin panel uses (admin/src/ui/kodev/vendor), so the page ships no JavaScript.
// dist/ is committed: the Worker deploy copies it as-is (api/scripts/build-assets.sh) and CI
// checks it is up to date (npm run check).
import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import React from "react";
import { renderToStaticMarkup } from "react-dom/server";

const root = dirname(fileURLToPath(import.meta.url));
const kodevDir = join(root, "../admin/src/ui/kodev");
const srcDir = join(root, "src");
const distDir = join(root, "dist");
const assetsPath = "/assets/landing";

// ---- KODev bundle in Node ---------------------------------------------------------------
// The bundle is a classic script that reads window.React and sets window.KODev. We also expose
// the KPixel generator so grafismos can be drawn at a fixed size here (the component measures
// its box in the browser, which a static page cannot do).
export function loadKodev() {
  const src = readFileSync(join(kodevDir, "vendor/bundle.js"), "utf8");
  const hook = "window.KODev = Object.assign(";
  if (!src.includes(hook)) throw new Error("KODev bundle changed: export hook not found");
  const patched = src.replace(hook, "window.__kdInternals = { KPIXEL: KPIXEL, rectsPath: rectsPath };\n  " + hook);
  const win = { React };
  new Function("window", patched)(win);
  if (!win.KODev || !win.__kdInternals) throw new Error("KODev bundle did not load");
  return { KODev: win.KODev, ...win.__kdInternals };
}

const { KODev, KPIXEL, rectsPath } = loadKodev();

// ---- <kd-*> tags -------------------------------------------------------------------------
const COMPONENTS = { logo: "Logo", koalita: "Koalita", icon: "Icon", mesh: "GradientMesh" };

function parseAttrs(text) {
  const props = {};
  for (const m of text.matchAll(/([a-zA-Z-]+)(?:="([^"]*)")?/g)) {
    const [, key, raw] = m;
    const name = /^(aria|data)-/.test(key) ? key : key.replace(/-([a-z])/g, (_, c) => c.toUpperCase());
    if (raw === undefined) props[name] = true;
    else if (raw !== "" && !isNaN(+raw)) props[name] = +raw;
    else props[name] = raw;
  }
  if (props.class) {
    props.className = props.class;
    delete props.class;
  }
  return props;
}

// A full-width band of KPixels, solid at the top and dissolving downwards (the app's
// "O sorteio saiu!" card edge). Drawn wide and cropped by the viewport, so KPixels keep their size.
function grafismoBand({ tone = "primary", height = 96, pixel = 12, seed = 7, angle = 180, className = "" }) {
  const W = 2560;
  const H = height;
  const rects = KPIXEL.rects(W, H, {
    pixel, noise: 0.08, scale: 6, seed, time: 0,
    shape: { type: "rect", radius: 0 },
    gradient: { type: "linear", angle, from: 0, to: 1, cx: 0.5, cy: 0.5, depth: 0 },
    chaos: 0.45, source: "blue", spread: "flat", bands: 1,
  });
  return (
    `<div class="kd-grafismo kd-grafismo--fill kd-grafismo--${tone} lp-band ${className}" aria-hidden="true" style="height:${H}px">` +
    `<svg class="kd-grafismo__art" viewBox="0 0 ${W} ${H}" width="100%" height="${H}" preserveAspectRatio="xMidYMin slice" focusable="false">` +
    `<path d="${rectsPath(rects)}"/></svg></div>`
  );
}

export function renderTags(html) {
  // Tags with children (kd-mesh) are rendered around their inner HTML.
  html = html.replace(/<kd-mesh([^>]*)>([\s\S]*?)<\/kd-mesh>/g, (_, attrs, inner) => {
    const props = parseAttrs(attrs);
    const marker = "%%KD_MESH_CONTENT%%";
    const out = renderToStaticMarkup(React.createElement(KODev.GradientMesh, props, marker));
    return out.replace(marker, renderTags(inner));
  });
  return html.replace(/<kd-([a-z-]+)([^>]*)><\/kd-\1>/g, (_, tag, attrs) => {
    const props = parseAttrs(attrs);
    if (tag === "grafismo-band") return grafismoBand(props);
    const name = COMPONENTS[tag];
    if (!name) throw new Error(`Unknown KODev tag <kd-${tag}>`);
    return renderToStaticMarkup(React.createElement(KODev[name], props));
  });
}

// ---- Download links ----------------------------------------------------------------------
// src/links.json holds the real store links. null = not available yet: the card shows a
// disabled "Em breve" button. Never put a guessed URL there.
const esc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");

export function renderDownloads(links) {
  const cards = [
    { key: "android", title: "Android", tag: "Teste interno", body: "Pelo Google Play, no teste interno. Entre com a conta Google que você passou pra quem organiza.", cta: "Abrir no Google Play" },
    { key: "ios", title: "iPhone", tag: "TestFlight", body: "Pelo TestFlight da Apple. Instale o TestFlight e abra o convite.", cta: "Abrir no TestFlight" },
    { key: "windows", title: "Windows", tag: "Download direto", body: "Baixe o .zip, extraia e abra o PUTS Secreto.exe. O Windows pode avisar que o app não é assinado: clique em Mais informações e Executar assim mesmo.", cta: "Baixar para Windows" },
    { key: "web", title: "Web", tag: "No navegador", body: "Sem instalar nada. Funciona no celular e no computador.", cta: "Abrir versão web" },
  ];
  return cards
    .map((c) => {
      const url = links[c.key];
      const tagTone = url ? "accent" : "neutral";
      const tagText = url ? c.tag : "Em breve";
      const button = url
        ? `<a class="kd-btn kd-btn--primary kd-btn--md kd-btn--block body" href="${esc(url)}"${/^https?:/.test(url) ? ' rel="noopener"' : ""}>${c.cta}</a>`
        : `<span class="kd-btn kd-btn--primary kd-btn--md kd-btn--block body" aria-disabled="true">Em breve</span>`;
      return `<li class="kd-card lp-download" data-platform="${c.key}">
          <div class="lp-download__head"><h3 class="title">${c.title}</h3><span class="kd-tag kd-tag--${tagTone} caption">${tagText}</span></div>
          <p class="body lp-muted">${c.body}</p>
          ${button}
        </li>`;
    })
    .join("\n        ");
}

// ---- Build -------------------------------------------------------------------------------
const hash = (buf) => createHash("sha256").update(buf).digest("hex").slice(0, 10);

export function build() {
  rmSync(distDir, { recursive: true, force: true });
  mkdirSync(join(distDir, "assets/landing"), { recursive: true });

  // CSS: DS components (keeps its font @import first), DS tokens, then the page's own styles.
  const css = [
    readFileSync(join(kodevDir, "vendor/bundle.css"), "utf8"),
    readFileSync(join(kodevDir, "tokens.css"), "utf8"),
    readFileSync(join(srcDir, "landing.css"), "utf8"),
  ].join("\n");
  const cssName = `site.${hash(css)}.css`;
  writeFileSync(join(distDir, "assets/landing", cssName), css);

  // Images (app screens, brand art), content-hashed so they can be cached forever.
  // src/brand/koalita.png is the gradient Koalita rasterized once at 192 px: the DS SVG of the
  // gradient symbol embeds a 165 KB PNG, too heavy to inline in the page.
  const images = {};
  for (const dir of ["screens", "brand"]) {
    for (const file of readdirSync(join(srcDir, dir))) {
      const buf = readFileSync(join(srcDir, dir, file));
      const out = file.replace(/\.(\w+)$/, `.${hash(buf)}.$1`);
      writeFileSync(join(distDir, "assets/landing", out), buf);
      images[file] = `${assetsPath}/${out}`;
    }
  }

  const links = JSON.parse(readFileSync(join(srcDir, "links.json"), "utf8"));
  let html = readFileSync(join(srcDir, "index.html"), "utf8");
  html = html
    .replace("{{css}}", `${assetsPath}/${cssName}`)
    .replace("{{downloads}}", renderDownloads(links))
    .replace(/\{\{asset:([\w.-]+)\}\}/g, (_, f) => {
      if (!images[f]) throw new Error(`Missing asset ${f}`);
      return images[f];
    });
  html = renderTags(html);
  if (/\{\{|<kd-/.test(html)) throw new Error("Unrendered placeholder left in index.html");
  writeFileSync(join(distDir, "index.html"), html);
  return { html, cssName };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  build();
  console.log("site/dist built");
}

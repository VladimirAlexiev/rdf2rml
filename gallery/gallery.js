const state = { q: "", tags: new Set(), items: [], labels: new Map() };
let filtered = [];
let lbIndex = 0;
let lbSize = { w: 0, h: 0 };

const $ = (id) => document.getElementById(id);

function imgUrl(path) {
  return new URL("../" + path, document.baseURI).href;
}

function labelOf(name) {
  return state.labels.get(name) || { name, kind: "feature", description: "", implies: [] };
}

function expand(tags) {
  const out = new Set(tags);
  const queue = [...tags];
  while (queue.length) {
    const name = queue.pop();
    for (const implied of labelOf(name).implies || []) {
      if (!out.has(implied)) {
        out.add(implied);
        queue.push(implied);
      }
    }
  }
  return out;
}

function readState() {
  const p = new URLSearchParams(location.search);
  state.q = p.get("q") || "";
  state.tags = new Set((p.get("t") || "").split("|").filter(Boolean));
}

function writeState() {
  const p = new URLSearchParams();
  if (state.q) p.set("q", state.q);
  if (state.tags.size) p.set("t", [...state.tags].join("|"));
  const qs = p.toString();
  history.replaceState(null, "", qs ? "?" + qs : location.pathname);
}

function prefixHit(text, q) {
  const lower = String(text).toLowerCase();
  if (lower.startsWith(q)) return true;
  return lower.split(/[^a-z0-9]+/).some((word) => word.startsWith(q));
}

function matches(item) {
  const have = expand(item.tags);
  for (const tag of state.tags) if (!have.has(tag)) return false;
  const q = state.q.trim().toLowerCase();
  if (!q) return true;
  const fields = [item.title, item.description, ...have, ...item.sources.map((s) => s.label)];
  return fields.some((field) => prefixHit(field, q));
}

function selectTag(tag) {
  const onlyThis = state.tags.size === 1 && state.tags.has(tag) && !state.q;
  state.q = "";
  state.tags = onlyThis ? new Set() : new Set([tag]);
  render();
}

function clearCriteria() {
  state.q = "";
  state.tags.clear();
  render();
}

function tagButton(tag) {
  const meta = labelOf(tag);
  const b = document.createElement("button");
  b.type = "button";
  b.className = "tag";
  b.dataset.kind = meta.kind;
  b.textContent = tag;
  b.title = meta.description || tag;
  b.setAttribute("aria-pressed", state.tags.has(tag) ? "true" : "false");
  b.addEventListener("click", () => selectTag(tag));
  return b;
}

function tagCloudChip(tag, count) {
  const wrap = document.createElement("span");
  wrap.className = "tag-wrap";
  wrap.appendChild(tagButton(tag));
  const n = document.createElement("span");
  n.className = "tag-count";
  n.textContent = String(count);
  wrap.appendChild(n);
  return wrap;
}

function fillDetails(parent, item) {
  const p = document.createElement("p");
  p.className = "blurb-text";
  p.textContent = item.description;
  const tags = document.createElement("div");
  tags.className = "card-tags";
  for (const tag of item.tags) tags.appendChild(tagButton(tag));
  const sources = document.createElement("div");
  sources.className = "sources";
  for (const src of item.sources) {
    const a = document.createElement("a");
    a.href = src.href;
    a.target = "_blank";
    a.rel = "noopener";
    a.textContent = src.label;
    sources.appendChild(a);
  }
  parent.append(p, tags, sources);
}

function card(item, index) {
  const el = document.createElement("article");
  el.className = "card";
  const shot = document.createElement("button");
  shot.type = "button";
  shot.className = "shot";
  shot.addEventListener("click", () => openLightbox(index));
  const img = document.createElement("img");
  img.src = imgUrl(item.image);
  img.alt = item.title;
  img.loading = "lazy";
  shot.appendChild(img);
  const body = document.createElement("div");
  body.className = "card-body";
  const h = document.createElement("h3");
  h.textContent = item.title;
  body.appendChild(h);
  fillDetails(body, item);
  el.append(shot, body);
  return el;
}

function renderGrid(items) {
  const grid = document.createElement("div");
  grid.className = "grid";
  for (const item of items) grid.appendChild(card(item, filtered.indexOf(item)));
  return grid;
}

function render() {
  writeState();
  filtered = state.items.filter(matches);
  const root = $("gallery");
  root.replaceChildren();
  if (!filtered.length) {
    const p = document.createElement("p");
    p.className = "empty";
    p.textContent = "No diagrams match.";
    root.appendChild(p);
  } else {
    root.appendChild(renderGrid(filtered));
  }

  if ($("q").value !== state.q) $("q").value = state.q;
  $("n-all").textContent = String(state.items.length);
  $("n-sel").textContent = String(filtered.length);

  buildTagCloud();
  if ($("lightbox").open) fillLightbox(filtered[lbIndex]);
}

function buildTagCloud() {
  const counts = new Map();
  for (const item of state.items) {
    for (const tag of expand(item.tags)) counts.set(tag, (counts.get(tag) || 0) + 1);
  }
  const host = $("tag-groups");
  host.replaceChildren();
  const byKind = (kind) => [...counts.keys()].filter((t) => labelOf(t).kind === kind).sort((a, b) => a.localeCompare(b));
  const lines = [
    ["Features:", [...byKind("feature"), ...byKind("prototype")]],
    ["Topics:", byKind("topic")]
  ];
  for (const [title, tags] of lines) {
    const line = document.createElement("div");
    line.className = "tag-line";
    const name = document.createElement("span");
    name.className = "kind-name";
    name.textContent = title;
    line.appendChild(name);
    for (const tag of tags) line.appendChild(tagCloudChip(tag, counts.get(tag)));
    host.appendChild(line);
  }
}

function lightboxView() {
  return $("lb-img").hidden ? $("lb-obj") : $("lb-img");
}

function readSvgSize() {
  const svg = $("lb-obj").contentDocument && $("lb-obj").contentDocument.documentElement;
  if (!svg) return;
  const box = svg.viewBox && svg.viewBox.baseVal;
  lbSize = {
    w: parseFloat(svg.getAttribute("width")) || (box && box.width) || 0,
    h: parseFloat(svg.getAttribute("height")) || (box && box.height) || 0
  };
  fitLightbox();
}

function fitLightbox() {
  const dlg = $("lightbox");
  const img = lightboxView();
  if (!dlg.open || !lbSize.w) return;
  const bar = dlg.querySelector(".lb-bar");
  const body = $("lb-body");
  const style = getComputedStyle(dlg);
  const padY = parseFloat(style.paddingTop) + parseFloat(style.paddingBottom);
  const padX = parseFloat(style.paddingLeft) + parseFloat(style.paddingRight);
  const maxW = Math.max(280, window.innerWidth - 32 - padX);
  const ratio = lbSize.w / lbSize.h;
  const slack = 6;

  function size(limitW) {
    body.style.maxWidth = Math.max(280, limitW) + "px";
    const chrome = bar.offsetHeight + body.offsetHeight + padY + slack;
    const maxH = Math.max(80, window.innerHeight - 32 - chrome);
    let w = Math.min(limitW, lbSize.w);
    let h = w / ratio;
    if (h > maxH) {
      h = maxH;
      w = h * ratio;
    }
    return { w, h };
  }

  let limit = maxW;
  let fit = size(limit);
  for (let i = 0; i < 3; i++) {
    fit = size(fit.w);
    if (Math.abs(fit.w - limit) < 1) break;
    limit = fit.w;
  }
  img.style.width = Math.floor(fit.w) + "px";
  img.style.height = Math.floor(fit.h) + "px";
  body.style.maxWidth = Math.max(280, Math.floor(fit.w)) + "px";
}

function fillLightbox(item) {
  if (!item) return;
  $("lb-title").textContent = item.title;
  const img = $("lb-img");
  const obj = $("lb-obj");
  const url = imgUrl(item.image);
  lbSize = { w: 0, h: 0 };
  img.style.width = "";
  img.style.height = "";
  obj.style.width = "";
  obj.style.height = "";
  img.alt = item.title;
  if (/\.svg$/i.test(item.image)) {
    img.hidden = true;
    img.removeAttribute("src");
    obj.hidden = false;
    if (obj.data === url) readSvgSize();
    else obj.data = url;
  } else {
    obj.hidden = true;
    obj.data = "";
    img.hidden = false;
    img.onload = () => {
      lbSize = { w: img.naturalWidth, h: img.naturalHeight };
      fitLightbox();
    };
    img.src = url;
    if (img.complete && img.naturalWidth) lbSize = { w: img.naturalWidth, h: img.naturalHeight };
  }
  const body = $("lb-body");
  body.replaceChildren();
  body.style.maxWidth = "";
  fillDetails(body, item);
  if (lbSize.w) fitLightbox();
}

function openLightbox(index) {
  lbIndex = index;
  fillLightbox(filtered[index]);
  if (!$("lightbox").open) $("lightbox").showModal();
  fitLightbox();
}

function step(delta) {
  if (!filtered.length) return;
  openLightbox((lbIndex + delta + filtered.length) % filtered.length);
}

async function main() {
  readState();
  const res = await fetch("catalog.yaml");
  const data = jsyaml.load(await res.text());
  state.items = data.items;
  state.labels = new Map(data.labels.map((label) => [label.name, label]));
  $("q").addEventListener("input", () => {
    const v = $("q").value;
    if (v !== state.q) state.tags.clear();
    state.q = v;
    render();
  });
  $("show-all").addEventListener("click", clearCriteria);
  $("lb-prev").addEventListener("click", () => step(-1));
  $("lb-next").addEventListener("click", () => step(1));
  $("lb-close").addEventListener("click", () => $("lightbox").close());
  $("lb-obj").addEventListener("load", readSvgSize);
  window.addEventListener("resize", () => fitLightbox());
  document.addEventListener("keydown", (ev) => {
    if (!$("lightbox").open) return;
    if (ev.key === "ArrowLeft") step(-1);
    if (ev.key === "ArrowRight") step(1);
  });
  render();
}

main().catch((err) => {
  $("n-sel").textContent = "could not load catalog.yaml (" + err.message + ")";
});

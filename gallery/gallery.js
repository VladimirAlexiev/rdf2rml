const TAG_KIND = {
  "named graph": "feature",
  "graph color": "feature",
  legend: "feature",
  reification: "feature",
  "no-reify": "feature",
  inline: "feature",
  label: "feature",
  nolabel: "feature",
  arrow: "feature",
  "parallel arrows": "feature",
  stereotype: "feature",
  "blank node": "feature",
  "complex type": "feature",
  subclass: "feature",
  unicode: "feature",
  link: "feature",
  layout: "feature",
  "left to right": "feature",
  direction: "feature",
  mapping: "feature",
  R2RML: "feature",
  SPARQL: "feature",
  filter: "feature",
  conditional: "feature",
  macro: "feature",
  tooltip: "feature",
  icon: "feature",
  cardinality: "feature",
  "hand-crafted": "feature",
  color: "feature",
  theme: "feature",
  "Getty CONA": "source",
  "Getty Museum": "source",
  "Getty Vocab": "source",
  Swissgrid: "source",
  IOF: "source",
  IDO: "source",
  PCA: "source",
  "life sciences": "source",
  SAREF: "source",
  PermID: "source",
  Crunchbase: "source",
  Flanders: "source",
  PCDM: "source",
  FrameNet: "source",
  "Web Annotation": "source",
  TRR: "source",
  "Learning SPARQL": "source",
  Metaphactory: "source",
  "cultural heritage": "topic",
  electricity: "topic",
  industrial: "topic",
  organization: "topic",
  person: "topic",
  finance: "topic",
  government: "topic",
  "smart city": "topic",
  linguistics: "topic",
  annotation: "topic",
  "CIDOC CRM": "topic",
  repository: "topic",
  research: "topic",
  tutorial: "topic",
  energy: "topic"
};

const KIND_LABEL = { feature: "Features", source: "Sources", topic: "Topics" };

const state = { q: "", category: "", tags: new Set(), items: [], categories: [] };
let filtered = [];
let lbIndex = 0;

const $ = (id) => document.getElementById(id);

function kindOf(tag) {
  return TAG_KIND[tag] || "feature";
}

function imgUrl(path) {
  return new URL("../" + path, document.baseURI).href;
}

function readState() {
  const p = new URLSearchParams(location.search);
  state.q = p.get("q") || "";
  state.category = p.get("c") || "";
  state.tags = new Set((p.get("t") || "").split("|").filter(Boolean));
}

function writeState() {
  const p = new URLSearchParams();
  if (state.q) p.set("q", state.q);
  if (state.category) p.set("c", state.category);
  if (state.tags.size) p.set("t", [...state.tags].join("|"));
  const qs = p.toString();
  history.replaceState(null, "", qs ? "?" + qs : location.pathname);
}

function matches(item) {
  if (state.category && item.category !== state.category) return false;
  for (const tag of state.tags) {
    if (!item.tags.includes(tag)) return false;
  }
  const q = state.q.trim().toLowerCase();
  if (!q) return true;
  const cat = state.categories.find((c) => c.id === item.category);
  const hay = [
    item.title,
    item.description,
    item.tags.join(" "),
    cat ? cat.title : "",
    item.sources.map((s) => s.label).join(" ")
  ].join(" ").toLowerCase();
  return hay.includes(q);
}

function tagButton(tag, count) {
  const b = document.createElement("button");
  b.type = "button";
  b.className = "tag";
  b.dataset.kind = kindOf(tag);
  b.textContent = count ? tag + " " + count : tag;
  b.setAttribute("aria-pressed", state.tags.has(tag) ? "true" : "false");
  b.addEventListener("click", () => {
    if (state.tags.has(tag)) state.tags.delete(tag);
    else state.tags.add(tag);
    render();
  });
  return b;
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
  const p = document.createElement("p");
  p.textContent = item.description;
  const tags = document.createElement("div");
  tags.className = "card-tags";
  for (const tag of item.tags) tags.appendChild(tagButton(tag));
  const sources = document.createElement("div");
  sources.className = "sources";
  for (const src of item.sources) {
    const a = document.createElement("a");
    a.href = src.href;
    a.textContent = src.label;
    sources.appendChild(a);
  }
  body.append(h, p, tags, sources);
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
  const browsing = !state.q && !state.category && state.tags.size === 0;
  if (!filtered.length) {
    const p = document.createElement("p");
    p.className = "empty";
    p.textContent = "No diagrams match. Clear a tag or shorten the search.";
    root.appendChild(p);
  } else if (browsing) {
    for (const cat of state.categories) {
      const items = filtered.filter((item) => item.category === cat.id);
      if (!items.length) continue;
      const section = document.createElement("section");
      section.className = "section";
      section.id = cat.id;
      const h = document.createElement("h2");
      h.textContent = cat.title;
      const blurb = document.createElement("p");
      blurb.className = "blurb";
      blurb.textContent = cat.blurb;
      section.append(h, blurb, renderGrid(items));
      root.appendChild(section);
    }
  } else {
    root.appendChild(renderGrid(filtered));
  }

  if ($("q").value !== state.q) $("q").value = state.q;
  $("clear").hidden = browsing;
  $("status").textContent = filtered.length + " of " + state.items.length + " diagrams";

  for (const b of document.querySelectorAll(".cats button")) {
    b.setAttribute("aria-pressed", (b.dataset.cat || "") === state.category ? "true" : "false");
  }
  buildTagCloud();
}

function buildTagCloud() {
  const counts = new Map();
  for (const item of state.items) {
    for (const tag of item.tags) counts.set(tag, (counts.get(tag) || 0) + 1);
  }
  const host = $("tag-groups");
  host.replaceChildren();
  for (const kind of ["feature", "source", "topic"]) {
    const details = document.createElement("details");
    details.open = kind === "feature" || [...state.tags].some((t) => kindOf(t) === kind);
    const summary = document.createElement("summary");
    summary.textContent = KIND_LABEL[kind];
    const row = document.createElement("div");
    row.className = "tag-row";
    const tags = [...counts.keys()].filter((t) => kindOf(t) === kind).sort((a, b) => a.localeCompare(b));
    for (const tag of tags) row.appendChild(tagButton(tag, counts.get(tag)));
    details.append(summary, row);
    host.appendChild(details);
  }
}

function buildCats() {
  const nav = $("cats");
  const all = document.createElement("button");
  all.type = "button";
  all.dataset.cat = "";
  all.textContent = "All";
  all.addEventListener("click", () => { state.category = ""; render(); });
  nav.appendChild(all);
  for (const cat of state.categories) {
    const b = document.createElement("button");
    b.type = "button";
    b.dataset.cat = cat.id;
    b.textContent = cat.title;
    b.addEventListener("click", () => {
      state.category = state.category === cat.id ? "" : cat.id;
      render();
    });
    nav.appendChild(b);
  }
}

function openLightbox(index) {
  lbIndex = index;
  const item = filtered[index];
  $("lb-title").textContent = item.title;
  $("lb-caption").textContent = item.description;
  $("lb-img").src = imgUrl(item.image);
  $("lb-img").alt = item.title;
  $("lightbox").showModal();
}

function step(delta) {
  if (!filtered.length) return;
  openLightbox((lbIndex + delta + filtered.length) % filtered.length);
}

async function main() {
  readState();
  const res = await fetch("catalog.json");
  const data = await res.json();
  state.categories = data.categories;
  state.items = data.items;
  buildCats();
  $("q").addEventListener("input", () => {
    state.q = $("q").value;
    render();
  });
  $("clear").addEventListener("click", () => {
    state.q = "";
    state.category = "";
    state.tags.clear();
    render();
  });
  $("lb-prev").addEventListener("click", () => step(-1));
  $("lb-next").addEventListener("click", () => step(1));
  $("lb-close").addEventListener("click", () => $("lightbox").close());
  document.addEventListener("keydown", (ev) => {
    if (!$("lightbox").open) return;
    if (ev.key === "ArrowLeft") step(-1);
    if (ev.key === "ArrowRight") step(1);
  });
  render();
}

main().catch((err) => {
  $("status").textContent = "Could not load catalog.json (" + err.message + ").";
});

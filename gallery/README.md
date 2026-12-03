# rdfpuml gallery

Searchable cards for every diagram in this repo. Open [index.html](index.html), or the published copy at <https://vladimiralexiev.github.io/rdf2rml/gallery/> once this is on `master`.

GitHub Pages for this repository already publishes the `master` branch from `/`. This folder does not need a separate `gh-pages` branch.

## Add a diagram

1. Commit the PNG next to its Turtle, TriG, or PlantUML source (`test/…`, `doc/img`, or `ideas`).
2. Append an object to `items` in [catalog.json](catalog.json):
   - `category` is one of the ids in `categories` (the sections of [rdfpuml.md](../doc/rdfpuml.md), plus `ideas` and `external`)
   - `image` is a repo-root path, with forward slashes
   - `tags` mix a source (`Swissgrid`), a broader topic (`electricity`), and features (`graph color`, `reification`, `inline`)
   - `sources` link the test folder, the doc section, or the external page
3. If the tag is new, add it to `TAG_KIND` in [gallery.js](gallery.js) as `feature`, `source`, or `topic`.

`test/swissgrid` is not in the tree yet. Swissgrid diagrams that are already generated live in `test/graphs-trig` and `test/nolabel`.

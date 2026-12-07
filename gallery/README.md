# rdfpuml gallery

Searchable cards for every diagram in this repo. Open [index.html](index.html), or the published copy at <https://vladimiralexiev.github.io/rdf2rml/gallery/> once this is on `master`.

GitHub Pages for this repository already publishes the `master` branch from `/`. This folder does not need a separate `gh-pages` branch.

## Add a diagram

1. Commit the PNG next to its Turtle, TriG, or PlantUML source (`test/…`, `doc/img`, or `ideas`). A diagram made with `-link` is an SVG instead, because PNG has no clickable links.
2. Append an object to `items` in [catalog.yaml](catalog.yaml):
   - `image` is a repo-root path, with forward slashes
   - `tags` are names from `labels` (features stay lower-case with dashes; topics are Capitalized-With-Dashes; `ideas`, `external`, and `hand-crafted` are prototypes)
3. A new label goes in `labels`, with `kind` (`feature`, `topic`, or `prototype`), `description`, and `implies`.

`implies` is applied when filtering and when counting. `Sparql-Anything` implies `mapping`, so that topic is included when `mapping` is selected. Hover a chip to read its description.

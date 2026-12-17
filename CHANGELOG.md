# Changelog

## 2026-12-17 rdfpuml: multiline `puml:label` coloring

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/59
- A multiline `puml:label` (eg an SQL query) was wrapped in one `<color:red>...</color>`, which PlantUML does not carry across `\n`, so the label was shown with the tags as text. Each line is now colored separately, the way graph colors already were. Empty lines are left unwrapped
- Regenerate all diagrams in `test/museum-object` (the `.r2rml` ones from the #61 output) and `test/exhibitions/exhibitions` (`.puml`, `.png`)

## 2026-12-17 rdf2rml: omit `puml` triples

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/61
- `rdf2rml.sh` took all of `prefixes.ttl` to format the output, so the diagram directives kept there (`puml:Inline`, `puml:InlineProperty`) ended up in the R2RML. It now takes only the `@prefix`/`@base` (and `PREFIX`/`BASE`) lines
- Regenerate `test/museum-object/title.r2rml.ttl` (21 `puml` triples fewer), `test/museum-object/objects.r2rml.ttl` (21) and `test/exhibitions/exhibitions.r2rml.ttl` (7). The R2RML triples are unchanged apart from blank node labels

## 2026-12-17 rdf2rml: Jena 5; `puml:InlineProperty`

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/60
- Jena 5 `update --dump` writes TriG, not N-Quads, so riot failed and all generated R2RML was lost. `rdf2rml.sh` now converts the dump to N-Quads with `riot --syntax=trig --output=nquads`, which also works with older Jena
- Keep the `PREFIX` block (as written by Jena 5) at the top of the output instead of sorting it into the middle, which made the output invalid Turtle
- `rdf2rml.ru` passes a parent's SQL to a child node even along a `puml:InlineProperty` edge, which only affects the diagram. The child's own statements were silently dropped from the mapping (e.g. `<id/type/urlify(description)>` and `<id/type/>` in `test/museum-object`). `puml:Inline` on the node still blocks the SQL
- Regenerate `test/museum-object/objects.r2rml.ttl` (19 TriplesMaps), `test/museum-object/title.r2rml.ttl` (4) and `test/exhibitions/exhibitions.r2rml.ttl` (9). Fix the `test/museum-object` Makefile so it builds `title.r2rml.ttl`

## 2026-12-17 rdfpuml: `AtteanX::Store::Memory2`

- The benchmark in https://github.com/VladimirAlexiev/rdf2rml/tree/master/attean times Attean Memory2 
- Store quads in `AtteanX::Store::Memory2` (Attean 0.042) instead of `AtteanX::Store::DBI`. On schema.org (8,868 triples) the load and per-subject walk take 3.5s instead of 5.4s, and the whole `rdfpuml.pl` run takes 7.7s instead of 25.5s
- The reification query runs on the same store, so there is no in-memory copy any more
- Install `Attean` 0.042 or later, which is the first release that ships Memory2. `AtteanX::Store::DBI` and `DBD::SQLite` are no longer needed.
- The packed exe no longer carries the `AtteanX-Store-DBI` share directory
- `-graph-color`: graphs get colors in store order, which is stable but is not the order of the file. Black is never given to a named graph when there are default-graph statements, even if it is in the color list

## 2026-12-08 puml ontology; rdf2sparql logo

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/37
- Add `ontology/puml-ontology.ttl` and the PyLODE page `ontology/index.html`
- The arrow styles found in `doc/` and `test/` are individuals, plus three further combinations. `puml:options` carries several `skos:example` values
- Each term has `rdfs:seeAlso` to the matching section of the rdfpuml doc and a gallery filter. `test/arrows` draws every arrow individual. `puml:noquote` is marked INTERNAL
- External issue: https://github.com/plantuml/plantuml/issues/3114 to redirect
- Made rdf2sparql.png, rdf2sparql.svg logos

## 2026-12-07 rdfpuml: hyperlinks (`-link`)

- Implement https://github.com/VladimirAlexiev/rdf2rml/issues/16
- `-link` adds a PlantUML link on each class, property, inline value, and arrow label. Render SVG to click them
- Hyperlink underlining is off, so several links on one row stay readable
- With `-graph-color`, the legend name is a link to the graph IRI. PlantUML's hyperlink color overrides `<color:>` on the link text, so the graph color is shown as a swatch (colored square) in front of the link. Legend underlining is turned off separately, because `HyperlinkUnderline false` does not apply there
- Add `test/link` (icecream, pca, iof, ido-technician, graphs-sysPrefRef, graphs-hr)
- External issue: [plantuml#3109](https://github.com/plantuml/plantuml/issues/3109) bad interaction of `<color>` and HyperlinkColor

## 2026-12-07 rdfpuml: inline superclass (`rdfs:subClassOf`)

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/34
- A superclass with no statements is a field on the subclass (`ex:Compressor : rdfs:subClassOf lis:Artefact`). The field colon was missing for `rdfs:subClassOf`
- The same class stays a node when it has statements of its own
- Add `test/inline-class`
- External issue: [attean#177](https://github.com/kasei/attean/issues/177) trouble with rdfpuml Reification query


## 2026-12-04 rdfpuml: RDF::Trine replaced by Attean

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/36
- Parse with Attean. `.ttl` is Turtle, `.trig` is Trig 1.1 (`graph <iri> { ... }` and a bare default graph)
- Store quads in `AtteanX::Store::DBI->temporary_store()` (SQLite `:memory:`).
  - The reification query runs one pattern at a time on an in-memory copy, because Attean 0.041 does not finish the old 11-arm UNION
- Add `test/graphs-trig/trig11.trig`
- See https://github.com/VladimirAlexiev/rdf2rml/tree/master/attean for a benchmark comparing several variants


## 2026-12-04 rdfpuml: `prefixes.ttl` is optional; logo
- `@prefix` and `@base` in the data file are used for parsing and for URL shortening. `prefixes.ttl` is optional and is the shared block for a directory. Inline `rdf:type` lists are sorted by CURIE
- added logo ([rdfpuml.png](rdfpuml.png), [rdfpuml-large.png](rdfpuml-large.png)) and favicon, which should show at https://vladimiralexiev.github.io/rdf2rml/ and https://vladimiralexiev.github.io/rdf2rml/gallery
- clarified the license: https://spdx.org/licenses/Artistic-2.0.html (https://github.com/VladimirAlexiev/rdf2rml/issues/31)

## 2026-12-03 rdfpuml gallery

- Implement https://github.com/VladimirAlexiev/rdf2rml/issues/56
- `gallery` is a tagged, searchable card view of the diagrams in `test`, `doc/img`, `ideas`, and the Metaphactory AAS shot
- GitHub Pages already publishes this repo from `master`, so the gallery is at https://vladimiralexiev.github.io/rdf2rml/gallery

## 2026-12-03 rdf2sparql: expand macros in `# GRAPH`

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/53
- `# GRAPH <PROFILE(profile)/graph>` invoked `PROFILE` instead of quoting it as a literal; nested calls expand inside-out
- Column binds used by the graph URL are emitted in the DELETE clause
- Add `test/graph-macro`

## 2026-12-01 rdfpuml: arrow option `nolabel`

- Implement https://github.com/VladimirAlexiev/rdf2rml/issues/55
- `puml:...-nolabel` omits the arrow label (per property: only that property's label; per edge: all labels of the arrow)
- Add `test/nolabel` and document it

## 2026-11-30 rdfpuml: support named graph coloring (`-graph-color`)

- Implement https://github.com/VladimirAlexiev/rdf2rml/issues/52
- Add `-graph-color` option with optional comma-separated PlantUML color list or automatic high-contrast colors
- Automatic colors start with black (unless there's a default graph, which is shown in black), then red, blue, green...
- If fewer colors are specified than there are named graphs, use automatic colors for the rest (instead of cycling)
- Color single-graph arrows/labels/attributes/types, keep multi-graph parallel arrows black with per-line colored labels, and emit a bottom legend
- Update `test/graphs-trig` examples, docs, and rebuild `bin/rdfpuml.exe`

## 2026-07-20 rdf2sparql: prebind vars in multi-agument macros

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/51

## 2026-07-16 rdf2sparql: support sparql-anywhere (fx)

- See [rdf2sparql#sparql-anything](https://github.com/VladimirAlexiev/rdf2rml/blob/master/doc/rdf2sparql.md#sparql-anything)

## 2025-06-22 rdf2sparql: allow templated strings with `^^` datatype and `@` langTag

## 2025-10-12 rdf2sparql: allow lang tags

- Allow adding lang tag to fields (by using `strlang()`)
- See [rdf-model-relative-urls-prefixed-urls-language-tags](https://github.com/VladimirAlexiev/rdf2rml/blob/master/doc/rdf2sparql.md#rdf-model-relative-urls-prefixed-urls-language-tags)

## 2025-10-12 rdfpuml: clarify the importance of prefixes.ttl

- See [prefixes](https://github.com/VladimirAlexiev/rdf2rml/blob/master/doc/rdfpuml.md#prefixes)

## 2025-07-11 docs: github pages

- Move documentation to https://github.io/VladimirAlexiev/rdf2rml, README.org to index.org

## 2025-01-22 rdf2sparql: move SERVICE clause to subquery

- Fix https://github.com/VladimirAlexiev/rdf2rml/issues/46

## 2025-01-21 rdf2sparql: interpolate variables in prefixed URLs and strings

- Implement https://github.com/VladimirAlexiev/rdf2rml/issues/47
- Implement https://github.com/VladimirAlexiev/rdf2rml/issues/48

## 2024-07-10 clarify licensing

- [Issue 31](https://github.com/VladimirAlexiev/rdf2rml/issues/31): settle on Artistic-2.0 license

## 2024-07-10 rdfpuml.pl: handle complex types

- [Issue 10](https://github.com/VladimirAlexiev/rdf2rml/issues/10), [Issue 14](https://github.com/VladimirAlexiev/rdf2rml/issues/14)
- See [test/complex-types](https://github.com/VladimirAlexiev/rdf2rml/tree/master/test/complex-types#readme)

## 2023-06-07 rdf2sparql.pl: minimize binds in `delete` clause

[Issue 27](https://github.com/VladimirAlexiev/rdf2rml/issues/27): minimize the `delete` clause to include only necessary binds:

- `--filterColumn` variable prebind
- templated GRAPH URL and its constituent variables

## 2023-06-06 rdf2sparql.pl: global `--filter` options

- [Issue 26](https://github.com/VladimirAlexiev/rdf2rml/issues/26): add command-line options `--filterColumn, --filter` that are useful for handling both initial loading and data updates.
- See [global filtering](https://github.com/VladimirAlexiev/rdf2rml/blob/master/doc/rdf2sparql.md#global-filtering) and `test/graphs-crunchbase`

## 2023-06-01 rdfpuml.pl: remove Carp::Always

- [Issue 2](https://github.com/VladimirAlexiev/rdf2rml/issues/2) remove `Carp::Always` since it produces a stack trace that's too verbose

## 2023-05-17 rdf2sparql.pl: Conditional Nodes

- Support "Conditional Nodes", i.e. URLs that are conditional on the existence of some fields.
- [issue 22](https://github.com/VladimirAlexiev/rdf2rml/issues/22) fixed (2023-05-31)

## 2023-05-05 rdfpuml.pl: don't mangle round brackets

- [issue 21](https://github.com/VladimirAlexiev/rdf2rml/issues/21): Round brackets in fields (eg "(name)") and URLs (eg <type/(type)>) are not mangled to square brackets anymore

## 2023-04-29 rdfpuml.pl: puml:option

- [issue 18](https://github.com/VladimirAlexiev/rdf2rml/issues/18) Add `puml:option` for `left to right direction` etc

## 2023-04-19 rdf2sparql.pl: per-model filter, dynamic graph

- [issue 19](https://github.com/VladimirAlexiev/rdf2rml/issues/19) Implement filter function, see `test/filter-content`
- [issue 20](https://github.com/VladimirAlexiev/rdf2rml/issues/20) Allow dynamic graph (computed from a data column), see `test/graphs-crunchbase`

## 2022-08-23 rdf2sparql.pl: add datatype to var name instead of UPPERCASING

Datatype attachment eg `strdt(?var,xsd:date)` now outputs to `?var_xsd_date` to avoid conflict with input field names in ALL_UPPERCASE

## 2022-08-23 rdfpuml.pl: handle blank-node types; add shell scripts

- [issue 10](https://github.com/VladimirAlexiev/rdf2rml/issues/10) Handle blank-node types that occur on owl:Restriction (see `test/blank-node`)
- Duplicate `rdfpuml.bat, puml.bat` as shell scripts `rdfpuml, puml` for use in Makefiles across Linux and Windows

## 2022-08-15 rdf2sparql.pl: merge to one tool

Merge `rdf2tarql` and `rdf2ontorefine` to one tool `rdf2sparql`

## 2022-04-08 rdf2ontorefine.pl: generate OntoRefine Update queries

Add script to generate OntoRefine SPARQL Update queries from model.

## 2021-09-02 rdfpuml.pl: Unicode Processing

Use Perl option `-C` when invoking for proper Unicode processing.
See doc section `rdfpuml.html#Unicode`

## 2020-09-17 rdf2rml: logicalTable

Use URL for logicalTable instead of blank node, so that R2RML generated from different models for different tables can be merged more easily.
Warning: this assumes that all instances of one subjectMap use the same query.

## 2020-06-01 rdf2tarql.pl: generate TARQL scripts

Add rdf2tarql.pl script to generate TARQL script (CSV-RDF conversion) from model.

## 2020-06-01 rdf2rml: improve scripts, SQL query/table propagation

- Improve script to abort if the first pipeline step ("update") fails
- Improve script to work on Cygwin (invokes the Jena tools as `riot.bat` and `update.bat`)
- Filter out harmless warnings from Jena update's error log
  for datatypes like `xsd:integer, xsd:date` etc since the mention of a source field doesn't match the syntax of such literals.
- If a node has single outgoing link and no SQL query/table (`puml:label`),
  propagate that property backward across the link into the node
  (previously that was done only for incoming links)

## 2020-05-30 rdf2rml: handle inverse edge

When an edge `Y-P-X` is recorded in the RDB table of `X` (as foreign key) or in an association table,
it is awkward to specify that table in the node `Y`.
So I added this SPARQL UPDATE clause:

- If a node ?y has no SQL, is not Inlined, has a single outgoing edge, then add the SQL of its counterparty ?x as default

## 2018-11-14 rdfpuml.pl: avoid puml:stereotype class node

I often define `puml:stereotype` for some classes in prefixes.ttl.
If the class is not used in some particular turtle, it should avoid emitting a disconnected puml class.

- `stereotypes()`: Avoid emitting
- `has_statements_different_from()`: Check that a node has statements other than puml:stereotype

## 2018-06-29 rdfpuml.pl bug: class and puml:InlineProperty

When a type is also used with `puml:InlineProperty`, it caused this error:

```
Can't locate object method "uri_value" via package "RDF::Trine::Node::Literal" at rdfpuml.pl line 261.
   main::puml_qname(RDF::Trine::Node::Literal=ARRAY(0x4fd0920)) called at rdfpuml.pl line 279
   main::puml_node2(RDF::Trine::Node::Literal=ARRAY(0x4fd0920)) called at rdfpuml.pl line 128
```

An inline is converted to a literal, but rdf:type is always assumed to be a URL.
Test: [test/regression/type-inlineProperty.ttl](test/regression/type-inlineProperty.ttl)

## 2018-04-05 rdfpuml.pl: Arrow Attributes

Add arrow attributes (dotted, dashed, bold) and length
Test: [test/regression/arrowLen.ttl](test/regression/arrowLen.ttl)

## 2018-02-25 rdfpuml.pl: Arrow Color

Support arrow color (named or hex)

## 2017-08-25 rdfpuml.pl: decorative arrows

Fix unicode of "decorative arrows" on links going to a Reified Relation:

```
left => "←", right => "→", up => "↑", down => "↓"
```

## 2016-02-10 rdfpuml.pl: blank nodes, hidden links

- support blank nodes
- support new puml "hidden" links that can sometimes help the layout: http://plantuml.com/class-diagram#layout

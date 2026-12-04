# Store benchmark

One wall-clock run on Windows, Strawberry Perl 5.38.2.

| Store | Module |
| --- | --- |
| trine | `RDF::Trine` 1.019, `RDF::Trine::Store::Memory` |
| memory | `Attean` 0.041, `AtteanX::Store::Memory` |
| dbi-memory | `AtteanX::Store::DBI` 0.004, `temporary_store()` (SQLite `:memory:`) |
| dbi-sqlite | `AtteanX::Store::DBI` 0.004, a temporary sqlite file |

`AtteanX::Store::LMDB` was not included.

Load is parse plus insert. Walk is what `rdfpuml.pl` does for every subject: list the subjects, then fetch that subject's statements. Attean has no `subjects` method, so the walk first scans every quad to collect subjects, then calls `get_quads` per subject. Turtle triples are stored as quads in `tag:rdf2rml:default`.

Script: [benchmark.pl](benchmark.pl).

## test/museum-object/objects.r2rml.ttl

Largest `.ttl` or `.trig` under `test/`. The file has no `@prefix` lines. The script prepends `test/museum-object/prefixes.ttl`, which is what `rdfpuml.pl` does, and the timed input is 36.4 KiB. The largest `.trig` in `test/` is `test/graphs-trig/multi-graph.trig` at 610 bytes, so it was not timed separately.

421 quads, 151 subjects, on every store.

| Store | Load | Walk |
| --- | ---: | ---: |
| trine | 0.65s | 0.99s |
| memory | 1.04s | 0.21s |
| dbi-memory | 1.14s | 0.14s |
| dbi-sqlite | 0.80s | 0.19s |

## schema.ttl

`D:\GitHub\soml\owl2soml\eg\schema.ttl`, the schema.org Turtle from [attean#154](https://github.com/kasei/attean/issues/154). 496.8 KiB, self-contained prefixes. 8,868 quads, 1,643 subjects, on every store (same triple count as `riot` in that issue).

| Store | Load | Walk | Total |
| --- | ---: | ---: | ---: |
| trine | 7.36s | 223.40s | 230.8s |
| memory | 100.36s | 3.31s | 103.7s |
| dbi-memory | 13.99s | 7.83s | 21.8s |
| dbi-sqlite | 14.34s | 9.21s | 23.6s |

## Choice

`AtteanX::Store::DBI->temporary_store()` for the port. On schema.org it is about 10× faster than Trine and about 5× faster than `AtteanX::Store::Memory`. A sqlite file does not beat `:memory:`. Diagram-sized models are about a second on all four, so the store choice shows up on large ontologies.

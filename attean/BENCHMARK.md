# Store benchmark

One wall-clock run on Windows, Strawberry Perl 5.38.2, 2026-12-17.

| Store | Module |
| --- | --- |
| trine | `RDF::Trine` 1.019, `RDF::Trine::Store::Memory` |
| memory | `Attean` 0.042, `AtteanX::Store::Memory` |
| memory2 | `Attean` 0.042, `AtteanX::Store::Memory2` (trie indexes SPOG, POGS, GPSO) |
| dbi-memory | `AtteanX::Store::DBI` 0.004, `temporary_store()` (SQLite `:memory:`) |
| dbi-sqlite | `AtteanX::Store::DBI` 0.004, a temporary sqlite file |

`AtteanX::Store::LMDB` was not included.

Load is parse plus insert. Walk is what `rdfpuml.pl` does for every subject: list the subjects, then fetch that subject's statements. Attean has no `subjects` method, so the walk first scans every quad to collect subjects, then calls `get_quads` per subject. Turtle triples are stored as quads in `tag:rdf2rml:default`.

Like `AtteanX::Store::Memory`, `AtteanX::Store::Memory2` needs `Attean::API::Store` loaded first. The SPARQL smoke test (`owl:Axiom` arm of the reification query) returns one row with `?p` bound on both Memory stores.

Script: [benchmark.pl](benchmark.pl).

## test/saref4city/example1-saref4city.ttl

The largest test `.ttl` that parses without rdfpuml's built-in prefixes. `test/vlaanderen/persoon.ttl` is bigger but uses `puml:` without declaring it. `test/museum-object/objects.r2rml.ttl`, used in the earlier run, is now 21 triples. The script prepends `prefixes.ttl` when the directory has one, which is what `rdfpuml.pl` does. The timed input is 18.1 KiB.

112 quads, 33 subjects, on every store.

| Store | Load | Walk |
| --- | ---: | ---: |
| trine | 0.07s | 0.02s |
| memory | 0.11s | 0.02s |
| memory2 | 0.10s | 0.01s |
| dbi-memory | 0.10s | 0.01s |
| dbi-sqlite | 0.11s | 0.01s |

## schema.ttl

`D:\GitHub\soml\owl2soml\eg\schema.ttl`, the schema.org Turtle from [attean#154](https://github.com/kasei/attean/issues/154). 496.8 KiB, self-contained prefixes. 8,868 quads, 1,643 subjects, on every store (same triple count as `riot` in that issue).

| Store | Load | Walk | Total |
| --- | ---: | ---: | ---: |
| trine | 1.26s | 55.09s | 56.4s |
| memory | 21.73s | 0.98s | 22.7s |
| memory2 | 2.84s | 0.67s | 3.5s |
| dbi-memory | 3.23s | 2.14s | 5.4s |
| dbi-sqlite | 3.56s | 1.90s | 5.5s |

All times are about 4× lower than the earlier run (Attean 0.041, where dbi-memory took 21.8s and trine 230.8s). The ratios between stores are about the same, so the speedup is the machine or that run, not Attean 0.042.

## rdfpuml end to end

`rdfpuml.pl schema.ttl` (parse, every rewrite, reification queries, writing the `.puml`): 25.5s with `AtteanX::Store::DBI`, 7.7s with `AtteanX::Store::Memory2`. Both write 10,531 lines.

## Choice

`rdfpuml.pl` now uses `AtteanX::Store::Memory2`. It replaced `AtteanX::Store::DBI->temporary_store()`, which was chosen before `memory2` was timed. On schema.org `AtteanX::Store::Memory2` is the fastest: about 1.5× faster than `dbi-memory`, 6× faster than `AtteanX::Store::Memory`, and 16× faster than Trine. The reification query now runs on it directly. Before, the DBI model was copied into `AtteanX::Store::Memory` for that query, and Memory2 loads 8× faster than that store. A sqlite file does not beat `:memory:`. Diagram-sized models take a fraction of a second on all five, so the store choice shows up on large ontologies.

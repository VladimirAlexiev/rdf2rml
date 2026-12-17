# Upgrade rdfpuml to Attean

Plan for [issue #36](https://github.com/VladimirAlexiev/rdf2rml/issues/36). Implemented in [bin/rdfpuml.pl](../bin/rdfpuml.pl).

Measured store times are in [BENCHMARK.md](BENCHMARK.md). Reproduce them with `perl attean/benchmark.pl`.

## Why

[RDF::Trine](https://github.com/kasei/perlrdf) is end of life. [Attean](https://github.com/kasei/attean) replaces it.

- Trig 1.1. Trine parses only Trig 1.0 ([perlrdf#173](https://github.com/kasei/perlrdf/issues/173)): no `graph` keyword, and the default graph must sit inside `{...}`. Attean 0.041 TriG accepts a bare default graph and `graph <urn:g> { ... }`. Checked: the default graph comes back as `Attean::Triple`, the named graph as `Attean::Quad` with graph `urn:g`.
- Speed. On the schema.org Turtle from [attean#154](https://github.com/kasei/attean/issues/154) (8,868 triples), `AtteanX::Store::Memory2` finishes the rdfpuml-style load and per-subject walk in about 3.5s. Trine takes about 56s, almost all of it in the walk. Details in [BENCHMARK.md](BENCHMARK.md). [owl2soml#10](https://github.com/VladimirAlexiev/rdf2rml/issues/10) is a different repo and stays out of this change.

`rdf2sparql.pl` does not use Trine. [lib/RDF/Prefixes/Curie.pm](../lib/RDF/Prefixes/Curie.pm) only mentions Trine in comments; it parses `@prefix` itself and stays.

## What calls Trine

Only [bin/rdfpuml.pl](../bin/rdfpuml.pl) is in scope. [test/graphs-trig/RDF-Trine-test-trig.pl](../test/graphs-trig/RDF-Trine-test-trig.pl) stays. It is the Trine counterexample: `RDF::Trine::Parser` trig fed `GRAPH <urn:g> {<urn:s> <urn:p> <urn:o>}`. It is not ported.

Trine surface used by `rdfpuml.pl`:

- Load: `RDF::Trine::Store::Memory`, `Model`, `Parser->new($format)->parse_into_model`. Format is `turtle` or `trig` from the filename.
- Lookup: `subjects`, `predicates`, `objects` (with `type => resource|blank`), `get_statements` (3-arg merges quads; 4-arg keeps graph when `-graph-color` is set), `count_statements`, `remove_statements` / `remove_statement` / `add_statement`.
- Nodes: `Resource`, `Literal` with datatype `puml:noquote`, `Statement` vs `Statement::Quad`. Predicates used: `is_blank`, `is_literal`, `is_resource`, `is_nil` on context, `uri_value`, `literal_value`, `literal_datatype`, `literal_value_language`, `as_string`, `value`.
- One reification query shape (`SELECT`, `BIND`, `OPTIONAL`, `FILTER NOT EXISTS`, prefixed names), repeated for each reification pattern. Attean 0.041 does not finish the old 11-arm `UNION`, so each pattern is a separate query. An arm is skipped when the model has no `rdf:type` for that class.

## What Attean has

Nothing rdfpuml needs is missing from Attean 0.042, which ships `AtteanX::Store::Memory2`. The first port used Attean 0.041 plus `AtteanX::Store::DBI` 0.004. The differences below are call-shape and datatype defaults. A smoke test of the `owl:Axiom` arm (`BIND` of IRIs, `a`, `OPTIONAL`, `FILTER NOT EXISTS`) on `AtteanX::Store::Memory` and on `AtteanX::Store::Memory2` returned one row and bound `?p` to the shortcut property.

- Turtle triples, and TriG triples that sit outside a named graph, are `Attean::Triple`. Named graphs are `Attean::Quad`. The store is quads only, so give the triples a sentinel graph before `add_quad`. The benchmark uses `iri('tag:rdf2rml:default')`. `is_default($g)` is "graph value equals that sentinel".
- `Attean::QuadModel->evaluate($algebra, $default_graph)` takes the default graph as an argument. The reification query has no `GRAPH` clause. Trine's model returns statements from every graph to `RDF::Query`, so pass every graph term, otherwise a reification that lives in a named graph is invisible.
- There is no `subjects` / `objects` / `predicates`. Build them from `get_quads`, and filter with `does('Attean::API::IRI')`, `does('Attean::API::Blank')`, `does('Attean::API::Literal')`.
- `count_quads`, `add_quad`, `remove_quad`, `add_iter` exist. Copy the iterator to a list before `remove_quad`. The code already uses `get_all` before mutation.
- `get_graphs` rebuilds each graph as an IRI from `as_string`, so a blank graph name would not survive. Read `quad->graph` off the quads. `as_string` on an IRI is the bare IRI (`abs`), and on a blank or literal it is the N-Triples form.
- A literal always has a datatype. Untyped literals are `xsd:string`. Language-tagged literals are `rdf:langString`. `puml_literal` appends `^^` plus the qname whenever a datatype is set, and `xsd` is not one of the built-in prefixes, so a plain literal would be printed with `^^<http://www.w3.org/2001/XMLSchema#string>`. Treat `xsd:string` and `rdf:langString` as "no datatype", the way Trine's `literal_datatype` is undef for those. Keep `xsd:integer`, `xsd:decimal`, `xsd:double`, and `xsd:boolean` on the `puml:noquote` path. Custom datatype `puml:noquote` is `Attean::Literal->new(value => $text, datatype => $iri)`.
- Node accessors: `value` for the IRI and the lexical form, `language`, `datatype->value`. `is_resource` is `does('Attean::API::IRI')`. Blank ids still change between runs.
- `use AtteanX::Store::Memory` dies with `Can't locate Attean/API/RDFStarStore.pm` unless `Attean::API::Store` is loaded first. That role lives in `Attean/API/Store.pm`, and `Module::Pluggable` / `pp` will not find it from the role name. `AtteanX::Store::Memory2` has the same problem. Load `Attean::API::Store` before either Memory store.
- Statement order will differ from Trine, so `.puml` files will not be byte-identical. Compare after normalizing `_r\d+r\d+_`, and review the png where the order moved.

SPARQL:

The reification query is evaluated on the `AtteanX::Store::Memory2` model itself. With the earlier `AtteanX::Store::DBI` store the model was copied onto `AtteanX::Store::Memory` first, because DBI plans this query too slowly. Every graph term is passed as a default graph.

```perl
my $algebra = AtteanX::Parser::SPARQL->new->parse($sparql);
my $rows    = Attean::QuadModel->new(store => $model)->evaluate($algebra, \@graphs);
# $rows->next->value('re')
```

An unbound `OPTIONAL` (`?p` when `RE_SHORTCUT_PROP` is `rdf:nil`) stays undef, which is what `puml_predicate` already accepts.

Parser: `.ttl` goes to Turtle, `.trig` goes to TriG. TriG 1.1 covers the old `<iri> { ... }` files and the new `graph` keyword plus a bare default graph. The parsed document is built-in prefixes, then `prefixes.ttl` when that file is in the current directory, then the data file. Curie reads that same text, so `@prefix` and `@base` in the data file shorten IRIs. The last `@base` wins. `prefixes.ttl` stays the shared block for a directory.

## Store

Use `AtteanX::Store::Memory2` (Attean 0.042), an in-memory store with trie indexes. On schema.org it is the fastest of the five stores that were timed: 3.5s, against 5.4s for `AtteanX::Store::DBI->temporary_store()` (SQLite `:memory:`). It is pure Perl, so there is no `DBD::SQLite` to pack and no share directory to find. The reification query runs on it directly, so the model is no longer copied. `AtteanX::Store::Memory` spends about 22s just loading those 8,868 triples. A sqlite file is a little slower than `:memory:`. `AtteanX::Store::LMDB` was not timed.

The first port used `AtteanX::Store::DBI->temporary_store()`, the fastest of the four stores timed before Memory2 was added.

Diagram-sized input (112 triples) takes a fraction of a second on every store, so the choice is about large ontologies and about leaving Trine.

## Packaging

[bin/Makefile](../bin/Makefile) packs with `perl -Mpp -e "pp->go"`. Calling `pp` from GNU make's `sh` passes `/c/Strawberry/perl/bin/pp`, which Strawberry perl cannot open. [bin/AtteanPack.pm](../bin/AtteanPack.pm) `use`s the modules Attean loads by name (`Module::Runtime`, `MooX::HandlesVia`, `Types::Standard::*`, parsers, stores). `pp` does not see those requires, and there is no `Types/Standard/ArrayRef.pm` until that package is loaded. The recipe also adds `lib/RDF/Prefixes`. The `AtteanX-Store-DBI` share directory (`sqlite-create.sql` for `temporary_store`) is no longer packed.

## Tests and docs

- Existing `.ttl` and Trig 1.0 `.trig` outputs match current `.puml` after normalizing `_r\d+r\d+_` blank ids. Reification tests (`test/reification`) must still draw association classes. That is the only SPARQL.
- New `test/graphs-trig` file: bare triples (default graph) plus `graph <iri> { ... }`, rendered with `-graph-color`. Default-graph edges stay black. The named graph gets a color and a legend.
- Docs: [doc/rdfpuml.md](../doc/rdfpuml.md) "Trig or Turtle", install line (`Attean` 0.042 or later), [README.org](../README.org), [CHANGELOG.md](../CHANGELOG.md), rebuilt `doc/rdfpuml.html`.

## Out of scope

- `rdf2sparql.pl`, Curie, owl2soml.
- Porting `RDF-Trine-test-trig.pl`.
- Dropping the `prefixes.ttl` concatenation.
- `AtteanX::Store::LMDB`.
- Committing or closing #36.

# Macro in `# GRAPH`

Test for [rdf2rml#53](https://github.com/VladimirAlexiev/rdf2rml/issues/53): a macro in the `# GRAPH` comment is invoked, not quoted as a literal string.

`profile.ttl` starts with `# GRAPH <PROFILE(profile)/graph>`. `PROFILE` is defined in `common.h`. The generated update (`profile.ru`) binds `?profile`, runs the macro, and builds the graph IRI from `?profile_PROFILE`. That bind is in the DELETE clause as well as the INSERT clause.

Documented at [rdf2sparql: Support for Graphs](../../doc/rdf2sparql.md#support-for-graphs).

```
make
```

- `profile.ttl`: model
- `common.h`: `PROFILE` macro
- `prefixes.ttl`, `prefixes.rq`: prefixes
- `profile.ru`: generated SPARQL UPDATE
- `Makefile`

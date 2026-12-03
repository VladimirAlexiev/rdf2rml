prefix ex: <http://example.org/>
delete {graph ?profile_PROFILE_graph_URL {?_s_ ?_p_ ?_o_}}
where {
  {select * { service <rdf-mapper:ontorefine:PROJECT_ID> {
    bind(?c_profile as ?profile)
    bind(concat("profile/",?profile) as ?profile_PROFILE)
    bind(iri(concat(?profile_PROFILE,"/graph")) as ?profile_PROFILE_graph_URL)
  }}}
  graph ?profile_PROFILE_graph_URL {?_s_ ?_p_ ?_o_}};
insert {graph ?profile_PROFILE_graph_URL {
  ?thing_id_URL a ex:Thing;
    ex:name ?name.
}}
where {
  service <rdf-mapper:ontorefine:PROJECT_ID> {
    bind(?c_profile as ?profile)
    bind(concat("profile/",?profile) as ?profile_PROFILE)
    bind(iri(concat(?profile_PROFILE,"/graph")) as ?profile_PROFILE_graph_URL)
    bind(?c_id as ?id)
    bind(?c_name as ?name)
    bind(iri(concat("thing/",?id)) as ?thing_id_URL)
  }
};

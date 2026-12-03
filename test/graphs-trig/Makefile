all: prefixes.rq attr-sysRefPref.fx attr-sysRefPref.png attr-sysRefPref-with-graph-colors.png attr-sysRefPref-with-graph-labels.png multi-graph.png multi-graph-custom.png trig11.png

prefixes.rq: prefixes.ttl
	perl -pe 'm{###} and last; s{^@}{}; s{ *\.$$}{}' $^ > $@

attr-sysRefPref.puml: attr-sysRefPref.trig
	perl -S rdfpuml.pl $<

attr-sysRefPref-with-graph-colors.puml: attr-sysRefPref.trig
	cp $< attr-sysRefPref-with-graph-colors.trig
	perl -S rdfpuml.pl -graph-color attr-sysRefPref-with-graph-colors.trig
	rm attr-sysRefPref-with-graph-colors.trig

trig11.puml: trig11.trig
	perl -S rdfpuml.pl -graph-color $<

multi-graph.puml: multi-graph.trig
	perl -S rdfpuml.pl -graph-color $<

multi-graph-custom.puml: multi-graph.trig
	cp $< multi-graph-custom.trig
	perl -S rdfpuml.pl -graph-color "#d62728,#1f77b4,#2ca02c" multi-graph-custom.trig
	rm multi-graph-custom.trig

%.puml: %.trig
	perl -S rdfpuml.pl $*.trig

%.png: %.puml
	puml $*.puml

%.fx: common.h prefixes.rq %.trig
	perl -S rdf2sparql.pl -fx $*.trig | cat common.h prefixes.rq - | cpp -E -P -C -nostdinc - > $*.fx


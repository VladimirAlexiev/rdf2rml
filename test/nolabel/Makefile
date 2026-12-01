.DELETE_ON_ERROR:
.PRECIOUS: %.puml

all: ontologies.png ontologies-labels.png

ontologies-labels.ttl: ontologies.ttl
	sed -e 's/-nolabel//' $< > $@

%.png: %.puml
	puml $*.puml

%.puml: %.ttl
	perl -S rdfpuml.pl $*.ttl

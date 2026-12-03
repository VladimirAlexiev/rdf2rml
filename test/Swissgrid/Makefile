.DELETE_ON_ERROR:
.PRECIOUS: %.puml

TTL = onto-links.ttl
TRIG = label-descr-SHACL.trig object-definition.trig object-example-antrieb.trig object-parthood.trig
HAND = meta-modeling-levels.puml onto-links-abstracted.puml
PNG = $(TTL:.ttl=.png) $(TRIG:.trig=.png) $(HAND:.puml=.png)

all: $(PNG)

%.puml: %.ttl
	perl -S rdfpuml.pl $<

%.puml: %.trig
	perl -S rdfpuml.pl $<

%.png: %.puml
	puml $<

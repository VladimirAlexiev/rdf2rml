all: test.png

%.puml: %.ttl
	perl -S rdfpuml.pl $^

%.png: %.puml
	puml $*.puml

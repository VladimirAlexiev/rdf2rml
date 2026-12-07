.PRECIOUS: %.puml

all: icecream.svg pca.svg iof.svg ido-technician.svg graphs-sysPrefRef.svg graphs-hr.svg
	rm -f *.cmapx *.png

%.puml: %.ttl prefixes.ttl
	perl -S rdfpuml.pl -link $<

graphs-sysPrefRef.puml: graphs-sysPrefRef.trig prefixes.ttl
	perl -S rdfpuml.pl -link -graph-color $<

graphs-hr.puml: graphs-hr.trig prefixes.ttl
	perl -S rdfpuml.pl -link -graph-color $<

%.svg: %.puml
	puml.bat -Tsvg $<

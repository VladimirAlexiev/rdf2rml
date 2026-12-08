all: all-arrows.puml all-arrows.png

%.puml: %.ttl
	perl -S rdfpuml.pl $<

%.png: %.puml
	puml.bat -Tpng $<

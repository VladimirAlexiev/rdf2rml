all: inline-class.puml inline-class.png

%.puml: %.ttl
	perl -S rdfpuml.pl $<

%.png: %.puml
	puml.bat -Tpng $<

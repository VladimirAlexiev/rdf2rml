TTL    = $(filter-out prefixes.ttl, $(wildcard *.ttl))
PUML   = $(patsubst %.ttl, %.puml, $(TTL))  # $(filter-out title.r2rml.puml, 
PNG    = $(patsubst %.puml, %.png, $(PUML))
R2RML  = objects.r2rml.ttl title.r2rml.ttl

all : $(PUML) $(PNG) $(R2RML)

%.puml : %.ttl
	rdfpuml.bat $<

%.png : %.puml
	puml.bat $<

%.r2rml.ttl : %.ttl
	rdf2rml.sh $< >$@


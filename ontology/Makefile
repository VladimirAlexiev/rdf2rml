all: index.html

index.html: puml-ontology.ttl
	python -m pylode -p ontpub -c true -o $@ $<

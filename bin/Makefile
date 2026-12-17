.PHONY: clean

# TODO: Simplify command
# "In your case pp -c -o rdfpuml.exe -I lib rdfpuml.pl does the trick"
# https://github.com/rschupp/PAR-Packer/issues/88#issuecomment-2027435765

rdfpuml.exe: rdfpuml.pl AtteanPack.pm
	perl -Mpp -e "pp->go" -- -o $@ -I . -M AtteanPack -a ../lib/RDF/Prefixes rdfpuml.pl

clean:
	rm rdfpuml.exe

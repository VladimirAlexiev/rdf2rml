index.html: README.md
	pandoc --standalone --wrap=preserve -Vmaxwidth=100% $^ -o $@

.PHONY: all

all:
	node -e "const fs=require('fs'); const y=require('./js-yaml.min.js'); const d=y.load(fs.readFileSync('catalog.yaml','utf8')); if(!d.labels.length||!d.items.length) process.exit(1); console.log(d.items.length+' diagrams')"

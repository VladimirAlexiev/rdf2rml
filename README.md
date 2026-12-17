---
author: Vladimir Alexiev
date: 2026-12-04
keywords: RDF, visualization, PlantUML, R2RML, generation, model-driven, RDF by Example, rdfpuml, rdf2rml, rdf2sparql, rdf2tarql, rdf2ontorefine
lang: en
title: "RDF by Example: rdfpuml for True RDF Diagrams, rdf2sparql for R2RML Generation"
---

::: {style="text-align: center"}
![](rdfpuml.png){width=300px height=217px} ![](rdf2sparql.png){width=300 height=217px}
:::

<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->
**Table of Contents**

- [Introduction](#introduction)
    - [License and Citation](#license-and-citation)
    - [Documentation](#documentation)
        - [rdfpuml shots](#rdfpuml-shots)
        - [rdf2sparql shots](#rdf2sparql-shots)
    - [Related Work](#related-work)
- [Installation](#installation)
    - [Docker Image](#docker-image)
- [Debian Repo](#debian-repo)
- [ToDo Tasks](#todo-tasks)
    - [Near-term](#near-term)
        - [Modularize and Package Better](#modularize-and-package-better)
        - [Regression Tests](#regression-tests)
        - [rdf2rml: disentangle inverse edge](#rdf2rml-disentangle-inverse-edge)
        - [Release on CPAN](#release-on-cpan)
        - [Add Unicode tests](#add-unicode-tests)
        - [Prefixes](#prefixes)
            - [Allow specifying the prefixes file](#allow-specifying-the-prefixes-file)
            - [Eliminate Curie.pm](#eliminate-curiepm)
            - [DONE: Remember prefixes from input file](#done-remember-prefixes-from-input-file)
        - [Support more RDF Formats](#support-more-rdf-formats)
        - [Batch Processing](#batch-processing)
            - ["Manual" Batching](#manual-batching)
    - [Mid-Term](#mid-term)
        - [Integrate in Emacs `org-mode`](#integrate-in-emacs-org-mode)
        - [DONE: Display Named Graphs](#done-display-named-graphs)
        - [Node colors, icons, tooltips](#node-colors-icons-tooltips)
        - [More arrow types and styles](#more-arrow-types-and-styles)
        - [Extra Layout Options](#extra-layout-options)
        - [Custom Reification](#custom-reification)
        - [Use MindMap/WBS for Hierarchies](#use-mindmapwbs-for-hierarchies)
    - [Long-Term](#long-term)
        - [rdf2soml to Generate Semantic Object Models](#rdf2soml-to-generate-semantic-object-models)
            - [Cardinality With RDF-star](#cardinality-with-rdf-star)
            - [Cardinality With Blank Node](#cardinality-with-blank-node)
        - [rdf2shape to Describe & Generate RDF Shapes](#rdf2shape-to-describe--generate-rdf-shapes)
        - [Visualize RDF Shapes (SHACL and ShEx)](#visualize-rdf-shapes-shacl-and-shex)
        - [Generate transformations for other than relational sources](#generate-transformations-for-other-than-relational-sources)

<!-- markdown-toc end -->

# Introduction

See these publications:

- RDF by Example: rdfpuml for True RDF Diagrams, rdf2rml for R2RML Generation.
  Vladimir Alexiev. In Semantic Web in Libraries 2016 (SWIB 16), Bonn, Germany, November 2016:
  [Presentation](https://github.io/VladimirAlexiev/my/pres/20161128-rdfpuml-rdf2rml/index.html), [HTML](https://github.io/VladimirAlexiev/my/pres/20161128-rdfpuml-rdf2rml/index-full.html), [PDF](https://github.io/VladimirAlexiev/my/pres/20161128-rdfpuml-rdf2rml/RDF_by_Example.pdf), [Video](https://youtu.be/4WoYlaGF6DE)
- Generation of Declarative Transformations from Semantic Models.
  Vladimir Alexiev. In European Data Conference on Reference Data and Semantics (ENDORSE 2023), Mar 2023:
  [paper](https://drive.google.com/open?id=1Cq5o9th_P812paqGkDsaEomJyAmnypkD), [presentation](https://docs.google.com/presentation/d/1JCMQEH8Tw_F-ta6haIToXMLYJxQ9LRv6/edit), [video](https://youtu.be/yL5nI_3ccxs)

RDF is a graph data model, so the best way to understand RDF data schemas 
(ontologies, application profiles, RDF shapes) is with a diagram.
Many RDF visualization tools exist,
but they either focus on large graphs (where the details are not easily visible),
or the visualization results are not satisfactory,
or manual tweaking of the diagrams is required.

- **rdfpuml** makes true diagrams directly from Turtle examples using PlantUML and GraphViz.
  Diagram readability is of prime concern, and rdfpuml introduces various diagram control mechanisms using triples in the `puml:` namespace.
  Special attention is paid to inlining and visualizing various Reification mechanisms (described with PRV).
  We give examples from Getty CONA, Getty Museum, AAC (mappings of museum data to CIDOC CRM),
  Multisensor (NIF and FrameNet), EHRI (Holocaust Research into Jewish social networks), Duraspace (Portland Common Data Model for holding metadata in institutional repositories), Video annotation.

If the example instances include embedded source field names, they can describe a mapping precisely.
I've implemented a few more tools to generate transformations:

- **rdf2rml** generates [R2RML](https://www.w3.org/TR/r2rml/) transformations for RDBMS tables or SQL queries. Compared to R2RML, this saves about 15x in complexity and is competitive with the dedicated DSL [YARRML](https://rml.io/yarrrml/)
- **rdf2sparql** generates [OntoRefine](https://platform.ontotext.com/ontorefine/), [SparqlAnything](https://sparql-anything.cc/) or [TARQL](https://tarql.github.io/) transformations from CSV/TSV
  that take the form of SPARQL UPDATE (for direct GraphDB loading)
  or CONSTRUCT (for conversion to RDF).
  (Subsumes two deprecated tools `rdf2tarql` and `rdf2ontorefine`)

See `#rdfpuml` [on Linkedin](https://www.linkedin.com/search/results/all/?keywords=%23rdfpuml) or [Twitter](http://x.com/hashtag/rdfpuml) for news, diagrams and announcements.

## License and Citation

This work is covered by the [Artistic-2.0](https://www.perlfoundation.org/artistic-license-20.html) license.

If you use this software, please cite it as shown above.

- Github shows a link `About> Cite this repository` (see [about-citation-files](https://docs.github.com/en/github/creating-cloning-and-archiving-repositories/creating-a-repository-on-github/about-citation-files))
- [CITATION.cff](./CITATION.cff) describes both the software and the above publications.
  It's a YAML CFF file, see [citation-file-format](https://citation-file-format.github.io/)
- [CITATION.bib](./CITATION.bib) describes only the above publications. It's a bibtex file

## Documentation

- [rdfpuml.md](https://github.com/VladimirAlexiev/rdf2rml/blob/master/doc/rdfpuml.md) or [rdfpuml.html](http://VladimirAlexiev.github.io/rdf2rml/doc/rdfpuml.html)
- [rdf2rml.md](https://github.com/VladimirAlexiev/rdf2rml/blob/master/doc/rdf2rml.md) or [rdf2rml.html](https://VladimirAlexiev.github.io/rdf2rml/doc/rdf2rml.html)
- [rdf2sparql.md](https://github.com/VladimirAlexiev/rdf2rml/blob/master/doc/rdf2sparql.md) or [rdf2sparql.html](http://VladimirAlexiev.github.io/rdf2rml/doc/rdf2sparql.html) (subsumes `rdf2tarql` and `rdf2ontorefine`)

### rdfpuml shots

Everyone likes screenshots!

- There are some shots that illustrate each feature in the documentation ([rdfpuml.md](https://github.com/VladimirAlexiev/rdf2rml/blob/master/doc/rdfpuml.md) or [rdfpuml.html](https://github.io/VladimirAlexiev/rdf2rml/doc/rdfpuml.html)).
- There are more shots in individual tests in folder [test](./test).
- The [rdfpuml gallery](https://vladimiralexiev.github.io/rdf2rml/gallery/) collects every diagram from `test`, `doc/img`, `ideas`, and one external shot, with source and feature tags and a search box.

![](./doc/img/rdfpuml-gallery.png)

### rdf2sparql shots

Declarative model (left) vs generated SPARQL Update for OntoRefine (right two):

![](./doc/img/rdf2sparql-organizations.png)

## Related Work

Software:

- Matjaz Rihtar (2018). <https://github.com/mrihtar/rdfgraph>:
  inspired by `rdfpuml`, written in Python 2.7, uses Redland's `librdf` library.
  I worked with Matjaz in the euBusinessGraph project.
- Hossein Rimaz (2025). [AAS Conversion](https://aas.metaphacts.cloud/conversion/) at Metaphacts, [aas-rdf-util](https://hub.docker.com/repository/docker/mhrimaz/aas-rdf-util/general) on DockerHub.
  Graphwise hopes to collaborate with Metaphacts on semantic representation, storage and querying of Asset Administration Shell data.

![](./test/external/AAS-Convertor.png)

The following papers use or mention this software:

- Ademar Crotti (2019).
  [A Jigsaw Puzzle Metaphor for Representing Linked Data Mappings](http://www.tara.tcd.ie/bitstream/handle/2262/86157/AdemarCrotti-thesis_final.pdf).
  PhD Thesis, Knowledge and Data Engineering Group (KDEG), Trinity College, Dublin, Ireland
- C. Debruyne, D. Lewis, D. O’Sullivan (October 2018).
  [Generating Executable Mappings from RDF Data Cube Data Structure Definitions](https://link.springer.com/chapter/10.1007/978-3-030-02671-4_21).
  On the Move to Meaningful Internet Systems" (OTM 2018).
  LNCS vol 11230. DOI 10.1007/978-3-030-02671-4_21
- L. Zhuhadar, M. Ciampa (2017).
  [Leveraging learning innovations in cognitive computing with massive data sets: Using the offshore Panama papers leak to discover patterns](https://www.sciencedirect.com/science/article/abs/pii/S0747563217306933?via%3Dihub).
  Computers in Human Behavior. <doi:10.1016/j.chb.2017.12.013>
- V. Alexiev (2018).
  [Museum Linked Open Data: Ontologies, Datasets, Projects (invited report)](http://dipp.math.bas.bg/images/2018/019-050_32_11-iDiPP2018-34.pdf).
  In Digital Presentation and Preservation of Cultural and Scientific Heritage (DIPP 2018).
  Volume 8, pages 19-50. Burgas, Bulgaria, September 2018
- V. Alexiev, A. Kiryakov, P. Tarkalanov (2017)
  [euBusinessGraph: Company and economic data for innovative products and services](https://www.researchgate.net/profile/Plamen-Tarkalanov/publication/342956150_euBusinessGraph_Company_and_Economic_Data_for_Innovative_Products_and_Services/links/5f0efda445851512999b206b/euBusinessGraph-Company-and-Economic-Data-for-Innovative-Products-and-Services.pdf).
  13th International Conference on Semantic Systems (Semantics 2017)
- V. Alexiev, P. Tarkalanov, N. Georgiev, L. Pavlova (2020).
  [Bulgarian Icons in Wikidata and EDM](https://dipp.math.bas.bg/images/2020/045-064_1.2_iDiPP2020-24_v.1c.pdf).
  Digital Presentation and Preservation of Cultural and Scientific Heritage (DIPP 2020).

# Installation

Checkout this repo and add `rdf2rml/bin` to your path.
Install the following prerequisites:

- both tools: Perl. Tested with version 5.22 on Windows (cygwin and Strawberry).
- rdfpuml:
  - [GraphViz](http://www.graphviz.org/)
  - [PlantUML](http://plantuml.com/download).
    You need a recent version for new features like arrow length and color. I'm currently running 1.2026.10.
    See in particular [plantuml class diagrams](http://plantuml.com/class-diagram).
  - Perl modules: use `cpan` or `cpanm` to install them:
    - `Attean` 0.042 or later (for `AtteanX::Store::Memory2`): for RDF handling and SPARQL queries
    - `Getopt::Long FindBin`: simple standard modules
  - `RDF::Prefixes::Curie`. This is my own module located in [./lib](./lib), and **rdfpuml** needs `FindBin` to locate it.

```
cpanm Attean Getopt::Long FindBin
```

- rdf2rml:
  - [Apache Jena](https://jena.apache.org/download/): `riot`, `update`. Tested with version 3.1.0 of 2016-05-10.
  - cat, grep, rm

## Docker Image

If you prefer to work with Docker so you don't need to install software manually,
you can use this [rdf2rml image](https://docker-registry.ontotext.com/#browse/search=keyword%3Drdf2rml) from the public Nexus (Docker Registry) of Ontotext.
To run it, use:

    docker run -v <directory>:/files --rm docker-registry.ontotext.com/rdf2rml:latest`

Where `<directory>` is the local directory holding your `.ttl` files.
It was made on 22 Nov 2024 and uses the following versions:

- [rdf2rml](https://github.com/VladimirAlexiev/rdf2rml): 31 May 2023, with fixed [issue 22](https://github.com/VladimirAlexiev/rdf2rml/issues/22)
- [PlantUML](https://plantuml.com/download): 1.2023.7
- [Jena](https://jena.apache.org/download/): 4.8.0

Note: [pull request 7](https://github.com/VladimirAlexiev/rdf2rml/pull/7) of 17 Sep 2019 by Jem Rayfield (`@jazzyray`)
dockerizes the installation, and makes extra changes related to input/output and configuration.
However, it has not been merged yet

# Debian Repo

Jonas Smedegaard (`@jonassmedegaard`, dr at jones fullstop dk) has volunteered for some of the tasks below.
His development is at <https://salsa.debian.org/debian/rdf2rml/branches>.
To adopt changes, do something like this.

- To merge **all** commits in the `salsa/develop` branch:

  ``` bash
  cd rdf2rml    # i.e. your local clone of your Github project
  git remote add salsa https://salsa.debian.org/debian/rdf2rml.git
  git fetch salsa
  git merge salsa/develop
  ```

- To adopt only single commits from the `salsa/develop` branch, issue `remote` and `fetch` as above, then issue:

  ``` bash
  git cherry-pick $commit1 $commit2 $commit3
  ```

# ToDo Tasks

See [CHANGELOG.md](./CHANGELOG.md) for implemented features and fixes.

Help needed for the following tasks.
Post bugs and enhancement requests to this repo!

## Near-term

### Modularize and Package Better

### Regression Tests

- `sort` is added at various places to make the tool more deterministic, i.e. independent of order of RDF statements in the input file.
  However, this will interfere with the ability to control the layout, especially of disconnected components (see [layout_new_line](https://forum.plantuml.net/2538))
- Some regression tests are added.

### rdf2rml: disentangle inverse edge

In the case `Y-P-X` described above:

- Also need to record `?y puml:property ?p` so this prop name can be added to ?y's subject map
- When making ?map, take `puml:property` into account
- But ?map is made many times, and copy-paste is no good…
- Also, this should be done in some cases but not others…
- So it's better to record `?y puml:map ?map` …

### Release on CPAN

### Add Unicode tests

Add ttl with non-ASCII chars: Accented, Cyrillic, French, etc.

- Accented: `"Rudolf Mössbauer"` in [./test/TRR/societyMember.ttl](./test/TRR/societyMember.ttl)

### Prefixes

#### Allow specifying the prefixes file

See <https://github.com/VladimirAlexiev/rdf2rml/pull/7>

#### Eliminate Curie.pm

[./lib/RDF/Prefixes/Curie.pm](./lib/RDF/Prefixes/Curie.pm) remembers `@base` and uses that for URL shortening.
Once [perlrdf#131](https://github.com/kasei/perlrdf/issues/131) is fixed, eliminate this dependency (local module)

#### DONE: Remember prefixes from input file

A data file's own `@prefix` and `@base` are used for parsing and for URL shortening.
`prefixes.ttl` is optional and is the shared block when several files in a directory use the same declarations.
See [Prefixes](./doc/rdfpuml.md).

### Support more RDF Formats

Now it only supports Turtle, Trig 1.0 and Trig 1.1, because it concatenates `prefixes.ttl` to the main file.
Since it now collects all prefixes from the input RDF, such concatenation is not needed anymore.

### Batch Processing

Issue [#1](https://github.com/VladimirAlexiev/rdf2rml/issues/1): plantuml is slow to start up, so we'd like to process a bunch of `puml` files at once.
The best way is to have a smarter script or `Makefile` that uses the following [plantuml command-line](http://plantuml.com/command-line) features:

- Keep the intermediate `puml` files (the current `Makefile` doesn't preserve them)
- Run `plantuml` on a whole folder (with `-r[ecurse]` it can even recurse through subfolders)
- Use [-checkmetadata](https://plantuml.com/command-line#ce21470ab49d1d19) to skip `png` files that don't need to be regenerated.
  (The whole `puml` text is stored in the `png`,
  so `plantuml` can quickly check that there are no changes)
- The `Makefile` should start `plantuml` only once, if some of the `puml` files is newer than its respective `png` file

#### "Manual" Batching

Before I discovered the `-checkmetadata` option,
I had the idea that `rdfpuml` could put several diagrams in one `puml` file:

    @startuml file1.png
      # made from file1.ttl
    @enduml
    @startuml file2.png
      # made from file2.ttl
    @enduml

However, this interferes with `make` processing that regenerates only `png` for changed `ttl` files,
and makes things less modular overall.

## Mid-Term

### Integrate in Emacs `org-mode`

Write Turtle, see diagram (easy to do)

### DONE: Display Named Graphs

[#52 support named graphs](https://github.com/vladimiralexiev/rdf2rml/issues/52).

- This is useful since `rdf2sparql` already supports named graphs (CONSTRUCT GRAPH) with SparqlAnything
- The consensus is to use different color per graph. Example:

![](./doc/img/attr-sysRefPref-with-graph-colors.png)

### Node colors, icons, tooltips

See [./ideas](./ideas)

### More arrow types and styles

- See `arrows arrows-2` from <https://github.com/anoff/blog/tree/master/static/assets/plantuml/diagrams>:

![](./ideas/arrows.png) ![](./ideas/arrows-2.png)

- Arrow styles and colors (bold, dashed etc): <https://mrhaki.blogspot.com/2016/12/plantuml-pleasantness-get-plantuml.html>

- `plantuml -pattern` regexes:

```
dotted|dashed|plain|bold|hidden|norank|single|thickness
```

### Extra Layout Options

Local layout options are described in [Help on Layout](http://wiki.plantuml.net/site/class-diagram#help_on_layout):

- "hidden" makes a constraint between two nodes, but does not draw the link (`rdfpuml` already implements this)
- [norank](https://forum.plantuml.net/3188/add-norank-option-on-links) ignores a link for layout purposes (same as graphviz `constraint=false`)
- "together" groups classes as if they were in the same package (i.e. puts them in a graphviz cluster)

DONE: Global layout options include the following (eg see [this diagram](http://www.plantuml.com/plantuml/uml/bP8nQmCn38Lt_mfnoq7XGZgrGoYXMJeqIpfqTkwKdeXi7xRI4kYFBvSORCSGg8OGdlJfFPbR1z5UJePLsuuq8FJaUqPr-OzcaZCOD7lq8PUqYAVzIJ2eS2GxQQyDC5cKyuJWl8mkQuHH3-w7x1SSD0TKRMfjoMvOX_19WupmjCnxrWqOS8BdGlNQ7gEg55b1Vz0zmlOIyfs2e4LVDNQECHFVDFC7-c_giHfLgct18siXPmEqhL8R9hG2LNNTIodaUyj4QMRrs-N8TNTbqJmsLuleq2mNYuS6ydDKvXQfsY66kacJzdM5NnoUVnAVtzj16MVdd56pK3350IMmSLQyOyOXldQTB8AhsIsl2arl0RVtH_G-MK2HlC_DvwPsdXN-mQMw-NxYzBruXT6hauYiqGudmty0)) and can be emitted as shown:

```turtle
[] puml:options """
skinparam Linetype ortho
skinparam NodeSep 80
skinparam RankSep 80
skinparam Padding 5
skinparam MinClassWidth 40
skinparam SameClassWidth true
""".
```

And there are a lot more undocumented features: <https://forum.plantuml.net/7095>

### Custom Reification

Ability to describe custom reification situations using the Property Reification Vocabulary (PRV)

### Use MindMap/WBS for Hierarchies

Plantuml now has [MindMap](http://plantuml.com/mindmap-diagram) and [WBS (or OBS)](http://plantuml.com/wbs-diagram) diagrams that use a simple bulleted syntax to draw hierarchies.

It would be nice to use this to draw hierarchies of individuals, in particular taxonomies.

Here are examples of the two styles:

- [Mindmap](http://www.plantuml.com/plantuml/uml/SoWkIImgoStCIybDBE3IKd1szUVIqbBmLGi6Ka0wiIWxjIGpBntC2qxCIIq6IJk7W5Mv-0Q0nTsB4WioN9p0x82Sn9Aq_A9SBeVKl1IekG00)
- [WBS](http://www.plantuml.com/plantuml/uml/SoWkIImgAKygvj9IS7RrvzBIKl1L2mPIG3gnA3kr93Cl7SmBJin9BGP9EuU0LRdu1e35tOiI2p9SdC3iW9p4ahJyebmkXzIy5A2P0000)

## Long-Term

### rdf2soml to Generate Semantic Object Models

A new tool `rdf2soml` to generate Ontotext Platform SOML from RDF examples.

What's missing? Most importantly: property cardinality and virtual inverses.

PlantUML can show arrow cardinalities, and this simple and natural [PlantUML code](http://www.plantuml.com/plantuml/uml/SoWkIImgAStDuSh8J4bLICuiIiv9XR1JSmjAAXLoKqioybEAaOKIIqgACfDAIrABkI8Kb0oi39KKT7DIqqfqxHIK3ArobHGY5QmK2eho2_HZyZBpoWA0B2w7rBmKe2q0):

```
X "0:1" -left-> "1:m" Y : prop/\ninvProp
```

Is depicted as follows:

![](./ideas/cardinality-and-inverse.png)

We have two options how to express this in triples:

#### Cardinality With RDF-star

```
##### model triples
:X :prop :Y.
##### puml triples
<< :X :prop :Y >>
  puml:arrow puml:left; # direction
  puml:min 1; puml:max puml:inf; # cardinality
  puml:inverseAlias [puml:min 0; puml:max 1; puml:name "invProp"]. # virtual inverse
```

- Pros: very natural
  - `Attean` supports RDF-star (previously I used `RDF::Trine`, which didn't)
- Cons:
  - Few editors support RDF-star
  - Annotating a triple does not assert it, so we need to assert it as well

#### Cardinality With Blank Node

```
##### model triples
:X :prop :Y.
##### puml triples
:X puml:left :Y. # direction
:X :prop [ # a puml:Cardinality; # may need this marker class to skip the node from the diagram
  puml:min 1; puml:max puml:inf; # cardinality
  puml:object :Y; # only needed if X has several relations "prop" and they need different annotations
  puml:inverseAlias [puml:min 0; puml:max 1; puml:name "invProp"] # virtual inverse
].
```

### rdf2shape to Describe & Generate RDF Shapes

### Visualize RDF Shapes (SHACL and ShEx)

Issue [#8](https://github.com/VladimirAlexiev/rdf2rml/issues/8): discussion with Thomas Francart of Sparna

I developed this SHACL to PlantUML converter, in Java, based on TopQuadrant SHACL lib, and the result is at <https://shacl-play.sparna.fr/play/draw> and code at <https://github.com/sparna-git/shacl-play/tree/master/shacl-diagram>

I don't have a strong opinion on the example you provide, an alternative idea that comes to my mind is

```
:node1 :link [
  rdf:value :node2;
  puml:min 1 ;
  puml:max 2 ;
]
```

But this changes the structure of the example graph itself, which might not be convenient

### Generate transformations for other than relational sources

R2RML works great for RDBMS, but how about other sources?
Extend rdf2rml to generate:

- [RML:](http://rml.io) extends R2RML to handle RDB, XML, JSON, CSV
- [XSPARQL:](http://github.com/semantalytics/xsparql) extends XQuery with SPARQL construct and JSON input
- DONE [tarql](https://tarql.github.io/): handles TSV/CSV with SPARQL construct
- DONE [SparqlAnything](https://sparql-anything.cc/)
- DONE OntoRefine: transformation of TSV/CSV and direct loading to GraphDB with SPARQL Update

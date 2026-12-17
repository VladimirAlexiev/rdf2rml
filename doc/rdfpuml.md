---
title: rdfpuml - Convert RDF to PlantUML diagrams
author: Vladimir Alexiev, Graphwise (Ontotext)
date: 2026-12-08
---

::: {style="text-align: center"}
![](../rdfpuml.png){width=600px height=435px}
:::

<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->
**Table of Contents**

- [SYNOPSIS](#synopsis)
- [DESCRIPTION](#description)
    - [Motivation](#motivation)
    - [Features](#features)
    - [Prefixes](#prefixes)
        - [Predefined Prefixes](#predefined-prefixes)
    - [Hyperlinks (`-link`)](#hyperlinks--link)
    - [Trig or Turtle](#trig-or-turtle)
        - [Coloring Named Graphs (`-graph-color`)](#coloring-named-graphs--graph-color)
    - [Parallel Arrows](#parallel-arrows)
    - [Reification](#reification)
        - [OWL Reification and Orientation](#owl-reification-and-orientation)
    - [Inlines](#inlines)
    - [Labels](#labels)
    - [Arrow Customization](#arrow-customization)
        - [Arrow Per Edge](#arrow-per-edge)
        - [Arrow Per Property](#arrow-per-property)
    - [Stereotypes and Colored Circles](#stereotypes-and-colored-circles)
    - [Blank Nodes](#blank-nodes)
    - [Complex Types](#complex-types)
    - [PlantUML Options](#plantuml-options)
    - [Handling Large Diagrams](#handling-large-diagrams)
    - [Unicode](#unicode)
    - [Prerequisites](#prerequisites)
    - [Installation](#installation)
    - [Packaged Binary](#packaged-binary)
- [SEE ALSO](#see-also)

<!-- markdown-toc end -->


# SYNOPSIS

    perl -S rdfpuml.pl [-graph-color[=color1,color2,...]] [-link] file.trig|file.ttl  # makes file.puml
    java -jar plantuml.jar -charset UTF-8 file.puml                                   # makes file.png

# DESCRIPTION

Converts an RDF Trig or Turtle file to a readable diagram using [PlantUML](http://plantuml.com).

## Motivation

The best way to understand RDF data schemas (ontologies, application profiles, RDF shapes) is with a diagram.
Many RDF visualization tools exist, but they have shortcomings, eg:

- Focus on large graphs, where the details are not easily visible
- Visualization results are not satisfactory
- Manual tweaking of the diagrams is required

**rdfpuml** makes **true** UML diagrams directly from Turtle examples,
with a small amount of tweaking that can be done with `puml:` formatting triples
(this follows the approach from
[Circles and arrows diagrams using stylesheet rules](https://www.w3.org/2001/02pd/), Dan Connolly, W3C 2005).

Benefits:

- Guarantees consistency between what you say (triple statements) and what you show (diagram)
- Lets you focus on domain modeling rather than diagram layouting/tweaking
- Enables efficient source control
- Saves you lots of effort

## Features

Diagram readability is a prime concern. **rdfpuml** implements the following features for maximum readability.

- Shorten URLs aggressively. Some prefixed names you see in the diagram are not valid Turtle
- Show **inline** as much as possible: literal values, types, and nodes declared as `puml:Inline`
- Sort properties by name (rdf:type comes first)
- Show literal datatypes, use Turtle shortcuts (eg 1 instead of "1"^^xsd:integer)
- Collect property values together; collect "parallel" relations together
- Show reified properties as UML Associations
- Allow node decorations such as stereotypes, colored circles (and in the future: background color and icons)
- Allow arrow decorations such as head, dashed, colored
- Allow control of arrow directions
- Allow hidden arrows to tweak the layout
- Allow omitting arrow labels (`nolabel`) to declutter diagrams with many edges
- Color statements by named graph in TriG datasets (`-graph-color`) with a legend
- Add hyperlinks to nodes, properties, and arrow labels (`-link`). They are clickable in SVG

## Prefixes

**rdfpuml** builds one Turtle/Trig document, in this order:

1. The built-in prefixes below.
2. `prefixes.ttl` in the current directory, when that file exists.
3. The file you passed.

A `.ttl` or `.trig` that declares the `@prefix` and `@base` lines it uses does not need `prefixes.ttl`.
However, using such a common file is a good idea if you have many related models in the same folder.

The parser and the URL shortener both read that document.
- Relative IRIs are resolved against `@base`, and every stored IRI is absolute.
- The shortener then applies the same prefixes and the last `@base`, so instance URLs come back out short.
- A later `@prefix` or `@base` overrides an earlier one.
- A `@base` in the data file overrides the one in `prefixes.ttl`.

`prefixes.ttl` is the shared block for a directory.
Use it when several files share the same prefixes and base, so you don' thave to repeat them.
- `test/museum-object/dimensions.ttl` has no prefix lines and uses `@base <http://jpgm.getty.edu/>` from `prefixes.ttl`, so `<npg/object/23>` stays short.
- `test/museum-object/painting-support.ttl` declares `@base <https://linked.art/example/>` itself, so its IRIs shorten to `<object/16>`.

You can also use `@base` to shorten instance URLs.
For example, to get a nice output from the following IOF example (see [issue#49](https://github.com/VladimirAlexiev/rdf2rml/issues/49)):

```ttl
bfo:quality                  a owl:Class.
ont:Temperature              a owl:Class; rdfs:subClassOf bfo:quality.
iof:MeasuredValueExpression  a owl:Class.
qudt:Unit                    a owl:Class.

<temperature1> a ont:Temperature.
<temperature-value-expression> a iof:MeasuredValueExpression;
  iof:isMeasurementValueOfAtSomeTime <temperature1>;
  qudt:unit unit:DEG_F;
  iof:hasSimpleValueExpression 98.6.
unit:DEG_F a qudt:Unit.
```

Put these declarations in that data file, or in `prefixes.ttl` when several files share them:
```ttl
@base        <https://example.org/>.
@prefix ont: <https://example.org/ontology/>.

@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#>.
@prefix owl:  <http://www.w3.org/2002/07/owl#>.
@prefix bfo:  <http://purl.obolibrary.org/obo/>.
@prefix iof:  <https://IOF-not-yet-registered.org/>.
@prefix qudt: <http://qudt.org/schema/qudt/>.
@prefix unit: <http://qudt.org/vocab/unit/>.
```

Many editors can use the https://prefix.cc service to add a namespace when a prefix is used, making this process easier.
If you use a prefix (like `iof` above) that is not yet registered there, please take the time to do it.
The services accepts only alphanumeric all-lowercase prefixes, and you can register only one per day.

### Predefined Prefixes

**rdfpuml** also predefines the following prefixes:
```ttl
@prefix puml:   <http://plantuml.com/ontology#> .
@prefix rdf:    <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .
@prefix rdfs:   <http://www.w3.org/2000/01/rdf-schema#> .
@prefix owl:    <http://www.w3.org/2002/07/owl#> .
@prefix skos:   <http://www.w3.org/2004/02/skos/core#> .
@prefix crm:    <http://www.cidoc-crm.org/cidoc-crm/> .
@prefix crmx:   <http://purl.org/NET/cidoc-crm/ext#> .
@prefix frbroo: <http://example.com/frbroo/> .
@prefix crmdig: <http://www.ics.forth.gr/isl/CRMdig/> .
@prefix crmsci: <http://www.ics.forth.gr/isl/crmsci/> .
@prefix leak:   <http://data.ontotext.com/resource/leak/> .
```

- `puml` is used for PlantUML formatting triples, see [PlautUML ontology reference](https://vladimiralexiev.github.io/rdf2rml/ontology/) and the sections below.
- `rdfs` and `skos` are used to display node labels.
- The rest are used for reification (see below).
  - `crm, crmx, frbroo, crmdig, crmsci` are ontologies in the cultural heritage domain.
  - `leak` is an RDFization of the Panama Papers leaks in 2016 (see https://github.com/Ontotext-AD/leaks)

## Hyperlinks (`-link`)

You can add clickable links representing the semantic URL of each diagram element (node, class, value that is an object, property, or relation):
```
perl -S rdfpuml.pl -link file.ttl
puml -tsvg file.puml
```

`-link` wraps every IRI in a PlantUML link. 
- The visible text stays the CURIE. 
- Clickable links are supported only in SVG, not PNG
- Blank nodes are not linked
- Underlining is turned off so the diagram stays readable (otherwise pretty much everything would have an underline).
  This is done with `HyperlinkUnderline false` for fields, and `hyperlinkUnderlineThickness 0` for the legend.
- Links open in a new tab: `svgLinkTarget _blank`

See [test/link](../test/link) for examples. Eg `icecream.puml` looks like this:
```
@startuml
hide empty members
hide circle
skinparam classAttributeIconSize 0
skinparam HyperlinkColor black
skinparam HyperlinkUnderline false
skinparam svgLinkTarget _blank
<style>
legend {hyperlinkUnderlineThickness 0}
</style>

class ex_jahoda as "ex:jahoda" [[https://example-icecream.org/jahoda]]
ex_jahoda : {field} a [[https://example-icecream.org/Foobar ex:Foobar]], [[https://example-icecream.org/Vůně ex:Vůně]]
class ex_Zmrzlina as "ex:Zmrzlina" [[https://example-icecream.org/Zmrzlina]]
ex_jahoda -down-> ex_Zmrzlina : [[http://www.w3.org/2000/01/rdf-schema#subClassOf rdfs:subClassOf]]
ex_jahoda : {field} [[https://example-icecream.org/prop ex:prop]] [[https://example-icecream.org/Value ex:Value]] # the value
ex_jahoda : {field} [[http://www.w3.org/2000/01/rdf-schema#label rdfs:label]] "jahoda"
ex_Zmrzlina : {field} a [[http://www.w3.org/2000/01/rdf-schema#Class rdfs:Class]]
@enduml
```

If you use `-link` together with `-graph-color` (see next), a small problem occurs:
- `skinparam HyperlinkColor` sets the color of every link, so the `<color:>` tag corresponding to the graph is ignored.
- So in this case we draw the graph color as a *swatch* (colored square) in front of each link
- Text that is not a link (literals, the word `a` for rdf:type) doesn't use the swatch, and uses a plain `<color:>`
- Graph names in the legend are links to the graph IRIs and use a swatch; a blank graph name is not a link.

Eg this is from the [test/link/graphs-hr.svg](../test/link/graphs-hr.svg) example:
```
legend bottom
**Graph color**
 <color:#FF0000>■</color> [[https://example.org/graph/hr <graph/hr>]]
endlegend
```

![](../test/link/graphs-hr.svg)

## Trig or Turtle

The same models can be used to make both:
- Diagrams using `rdfpuml` (this tool)
- Tabular transformations using `rdf2sparql` (a sibling tool)

rdf2sparql supports graphs, so this tool can read `trig`, which supports them
- Name your input files `.trig` if they use graphs, and `.ttl` otherwise.
- `.trig` is Trig 1.1. It accepts Turtle as the default graph, and the `graph` keyword:
  - Triples outside any braces are the default graph (same as `{ ... }`).
  - `graph <...> { ... }` is the same as `<...> { ... }`.
- [trig11.trig](../test/graphs-trig/trig11.trig) is a small example of both. Render it with `-graph-color`: the default graph stays black and the named graph is colored.

See a larger example in [graphs-trig](../test/graphs-trig).
This is a model with 4 graphs and complex conditional logic in `common.h`:
```trig
<profile/SYS_PRIMARY(IRI_Mastersystem)/graph> {
  <otl/(Attribut_IRI)> meta:systemPraeferenz <enum/systemPraeferenz/primaer>}
<profile/SYS_SECONDARY(IRI_Mastersystem)/graph> {
  <otl/(Attribut_IRI)> meta:systemPraeferenz <enum/systemPraeferenz/sekundaer>}
<profile/(IRI_Zukuenftiges_Mastersystem)/graph> {
  <otl/(Attribut_IRI)> meta:systemPraeferenz <enum/systemPraeferenz/zukuenftigePrimaer>}
<profile/SYSREFSYS(SPLIT_SEMI(Attribut_System_Referenz))/graph> {
  <otl/(Attribut_IRI)> meta:systemReferenz "SYSREFID(SPLIT_SEMI(Attribut_System_Referenz))"}
```
Check out the resulting `.fx` SparqlAnything script.

By default (without `-graph-color`), all graphs are merged and displayed as a single graph:

![](../test/graphs-trig/attr-sysRefPref.png)

### Coloring Named Graphs (`-graph-color`)

RDF named graphs are containers of **statements** (edges/attributes), whereas PlantUML [packages](https://plantuml.com/class-diagram#27fe4eb3edbaff8f) are containers of **nodes**,
so the same resource can participate in statements across multiple named graphs (see [#52](https://github.com/VladimirAlexiev/rdf2rml/issues/52)).
Annotating every edge/literal with its graph name adds too much textual clutter:

![](../test/graphs-trig/attr-sysRefPref-with-graph-labels.png)

Instead, use the `-graph-color` option to distinguish named graphs by color and add a legend at the bottom:

```
perl -S rdfpuml.pl -graph-color file.trig
perl -S rdfpuml.pl -graph-color red,green,blue file.trig
perl -S rdfpuml.pl -graph-color "ff0000,008000,0000ff" file.trig
perl -S rdfpuml.pl -graph-color "#ff0000,#008000,#0000ff" file.trig
```

- If a comma-separated list of PlantUML color names (e.g. `red,green,blue`) or hex codes (e.g. `#ff0000,#008000,#0000ff` or `ff0000,008000,0000ff`) is given, those colors are assigned to the named graphs in turn. Graphs come in store order, which is stable from run to run but is not the order of the file.
  If there are more graphs than colors, the remaining graphs get automatic colors (see next), skipping any that you already specified.
- Otherwise, high-contrast colors are selected automatically (assuming a white background): black, red, blue, green, then further secondary colors.
  If the dataset also has default-graph statements, those are shown in black, and black is never given to a named graph, even if you list it.
- **Single-graph relations**: both the arrow and its predicate label(s) are colored in the graph's color (unless an explicit `puml:` arrow color or `puml:hidden` is specified).
- **Parallel relations from multiple graphs**: the arrow remains black and each predicate label line is colored in its graph's color (even when the same predicate occurs in multiple named graphs).
- **Types and attributes**: if all values of a property (or all inlined `rdf:type` classes) come from one named graph, the whole line is colored; if they come from different graphs, the predicate (or `a`) remains black and each value/class is colored individually. Inlined resources (`puml:Inline`) preserve their graph color.
- **Default graph**: if a dataset mixes default-graph statements (`{ ... }`) with named graphs, default-graph statements remain black and `(default graph)` is included in the legend.
- **With `-link`**: the legend name links to the graph IRI. PlantUML paints link text with `HyperlinkColor`, so each graph color is a colored square in front of the link. Literals stay in `<color>`. See [Hyperlinks](#hyperlinks--link).

Running `perl -S rdfpuml.pl -graph-color attr-sysRefPref.trig` produces:

![](../test/graphs-trig/attr-sysRefPref-with-graph-colors.png)

Here is a multi-graph example ([multi-graph.trig](../test/graphs-trig/multi-graph.trig)) where three named graphs (`<graph/hr>`, `<graph/directory>`, `<graph/board>`) share resources, including parallel relations and the same predicate (`schema:worksFor`) asserted in two graphs:

```trig
<graph/hr> {
  <person/alice> a schema:Person;
    schema:name "Alice Smith";
    schema:jobTitle "Engineer";
    schema:worksFor <org/acme>;
    schema:knows <person/bob>.
  <org/acme> a schema:Organization;
    schema:name "Acme Corp".
  <person/bob> a schema:Person;
    schema:name "Bob Jones".
}

<graph/directory> {
  <person/alice> a schema:Employee;
    schema:jobTitle "Tech Lead";
    schema:worksFor <org/acme>;
    schema:memberOf <org/acme>.
  <person/bob> schema:worksFor <org/acme>.
}

<graph/board> {
  <person/alice> schema:founder <org/acme>.
  <org/acme> schema:email "info@acme.example".
}
```

With automatic colors (`perl -S rdfpuml.pl -graph-color multi-graph.trig`):

![](../test/graphs-trig/multi-graph.png)

With custom hex colors (`perl -S rdfpuml.pl -graph-color "#d62728,#1f77b4,#2ca02c" multi-graph.trig`):

![](../test/graphs-trig/multi-graph-custom.png)

## Parallel Arrows

Multiple property instances between nodes are collected in one arrow and shown as several labels.
Inverse arrows work fine.

![](img/CONA-arel-replaced-MultipleArrowLabels.png)

## Reification

In RDF, **Reification** is an approach where a statement **s p o** is represented as a class instance
with 3 "addressing" properties and then additional properties are added to elaborate the statement
(eg probability, effective date range, who assigned the statement, etc).

This approach has been used in RDF for many years using the [RDF Reification vocabulary](http://www.w3.org/TR/rdf-primer/#reification).
It was developed for CIDOC CRM in the paper [Types and Annotations for CIDOC CRM Properties](http://vladimiralexiev.github.io/pubs/Alexiev2012-CRM-Properties.pdf)
and is used for British Museum data (`bmo:EX_Association, bmo:PX_property`),
see [Reified Association](https://confluence.ontotext.com/display/ResearchSpace/BM+Association+Mapping+v2#BMAssociationMappingv2-TranslatedCodeInReifiedAssociation).

**rdfpuml** recognizes a number of reification "situations" and renders them as a [UML Association](http://plantuml.com/classes.html#Association_classes), for example

![](img/CONA-arel-Reification.png)

RDF Reification looks like this:

    [] a rdf:Statement; rdf:subject s; rdf:predicate p; rdf:object o; <statement metadata>


`rdf:Statement` is the reification class,
`rdf:subject, rdf:predicate, rdf:object` are the addressing properties,
and it can be applied over any shortcut property **p**.

The [Property Reification Vocabulary](http://smiy.sourceforge.net/prv/spec/propertyreification.html) (PRV)
can be used to describe other reification situations, using terms like in the table below.
**rdfpuml** recognizes the following situations, and in the future you should be able to provide your own PRV descriptions.

    REIFICATION CLASS             SUBJECT PROP                   SHORTCUT PROP                    OBJECT PROP                 SHORTCUT
    _____________________________ ______________________________ ________________________________ ___________________________ __________________________________________
    rdf:Statement                 rdf:subject                    rdf:predicate                    rdf:object                  <any>
    owl:Axiom                     owl:annotatedSource            owl:annotatedProperty            owl:annotatedTarget         <any>
    crm:E13_Attribute_Assignment  crm:P140_assigned_attribute_to crmx:property                    crm:P141_assigned           <any CRM prop>
    crm:E14_Condition_Assessment  crm:P34_concerned              crmx:property                    crm:P35_has_identified      crm:P44_has_condition
    crm:E15_Identifier_Assignment crm:P140_assigned_attribute_to crmx:property                    crm:P37_assigned            crm:P1_is_identified_by, crm:P102_has_title
    crm:E15_Identifier_Assignment crm:P140_assigned_attribute_to crmx:property                    crm:P38_deassigned          crm:P1_is_identified_by, crm:P102_has_title
    crm:E16_Measurement           crm:P39_measured               crmx:property                    crm:P40_observed_dimension  crm:P43_has_dimension
    crm:E17_Type_Assignment       crm:P41_classified             crmx:property                    crm:P42_assigned            crm:P2_has_type or subprop
    frbroo:F52_Name_Use_Activity  frbroo:R63_named               crmx:property                    frbroo:R64_used_name        crm:P1_is_identified_by, crm:P102_has_title
    crmsci:S4_Observation         crmsci:O8_observed             crmsci:O9_observed_property_type crmsci:O16_observed_value
    leak:Edge                     leak:hasSource                 <none>                           leak:hasTarget

References:
- [RDF 1.1 Semantics: Reification](https://www.w3.org/TR/rdf11-mt/#Reif)
- [OWL2 Primer: Annotating Axioms and Entities](https://www.w3.org/TR/owl2-primer/#Annotating_Axioms_and_Entities)
- `crm:E13_Attribute_Assignment` [at CIDOC CRM](https://cidoc-crm.org/taxonomy/term/37) and [at ResearchSpace](https://documentation.researchspace.org/resource/crm:E13_Attribute_Assignment)
- [Offshore Leaks as LOD](https://github.com/Ontotext-AD/leaks), Github repo, Ontotext AD, 2016-05

For CIDOC CRM we need a new extension `crmx:property` to point to the property being reified (the shortcut), similar to how `rdf:predicate` is used.
Even for a specific CRM reification class like `E17_Type_Assignment`,
the shortcut property is not fixed to `crm:P2_has_type`:
we may need to reify a sub-property thereof, e.g. `crm:P72_has_language`.

Visuals:
- The shortcut is shown as a normal relation.
- The reification node is attached to the relation using a dashed line.
- The reification node is automatically positioned below or to the right of the relation, depending on the relation's direction.
- The 3 "addressing" properties are shown inside the reification class
- There are little characters in front of them to point to the
  subject ("←" or "↑"), property (".." or ":") and object ("→" or "↓").

Limitation: you can show as reified a maximum of 2 relations between the same nodes, and even that is ugly.

![](img/CONA-titles-NoReify.png)

If you don't want to show a relation as reified (either because it's the third one between the same nodes or for other reasons,
use the `puml:NoReify` class to tell **rdfpuml** not to reify it, e.g.

    cona_term:1000000718-contrib-10000016 a puml:NoReify.

![](img/CONA-types-reification.png)

### OWL Reification and Orientation
See [../test/reification](../test/reification) for some examples.

- Here is an OWL Reification example contributed by `@johanwk` (issue [rdf2rml#15](https://github.com/VladimirAlexiev/rdf2rml/issues/15)):

![](../test/reification/reification-owl_Axiom.png)

- We can also try it with "left to right direction":

![](../test/reification/reification-owl_Axiom-left-to-right.png)

- Or we can try to point `rdfs:domain` up, to give the two reification nodes more space (while keeping the original "top to bottom direction").
  Unfortunately PlantUML has a bug [association-node-breaks-link-direction](https://forum.plantuml.net/4037/association-node-breaks-link-direction) so we cannot use this:
  
![](../test/reification/reification-owl_Axiom-domain-up.png)


## Inlines

In order to save space, **rdfpuml** inlines various resources in the subject node, rather than as a separate node.
All literals and types are inlined automatically.
In addition, you can inline other nodes by using the following.

- `puml:Inline`

    Shows a single node inline.
    This is used quite often for lookup values, e.g.

        <cona/event/competition> a puml:Inline.
        cona_contrib:10000000 a puml:Inline; rdfs:label "Getty Vocabulary Program".

    `rdfs:subClassOf` of such a class is a field on the subclass (`ex:Compressor : rdfs:subClassOf lis:Artefact`), not a separate node. A class with no statements of its own is inlined the same way, without `a puml:Inline`. A class that has its own statements stays a node. See [test/inline-class](../test/inline-class).

- `puml:InlineProperty`

    Declares a property to be inlined, i.e. all its objects are shown inlined, e.g.

        fn:annotationSetFrame a puml:InlineProperty.
        fn:annotationSetLU    a puml:InlineProperty.

    E.g. this is used in this complex diagram showing FrameNet nodes.

![](img/MS-Frame-complex.png)

## Labels

Nodes can have labels: `puml:label, rdfs:label, skos:prefLabel`.

- If a node is inlined, its label is added as a comment. If several nodes are inlined at the same property, all their comments are also gathered together.
- If a node is shown normally, its label is shown amongst the other node attributes.
- `puml:label` is used to give a label without any predicate (attribute) name.
  It's printed in red (but only if single-line).
  It's used with completely different meanings in **rdf2rml** (to specify a SQL table or join) and in **rdf2sparql** (to specify a row filter): I know this is a hack.

## Arrow Customization

**rdfpuml** allows you to customize arrows by using properties like `puml:DIR-HEAD-LINE-NOLABEL-COLOR-LEN`.
You can combine the different parts freely (each is optional) and even write them in different order.

- DIR

    Arrow direction: `left, right, up` or `down` (default)

- HEAD

    Arrowhead (end): `none` (use for symmetric properties), `tri` (hollow triangle), `star` (filled dot), `o` (empty dot).

    WARNING: `o` [has a bug](https://forum.plantuml.net/12278/o-sets-wrong-arrow-direction): it sets the arrow direction to the opposite of what was specified.

    TODO: allow customizing the arrowtail (beginning).

- LINE

    Line style: `dotted, dashed, bold, hidden`.

    `dotted, dashed` are exclusive of each other; `bold` can be used alone or with them.
    `hidden` can be used to adjust the layout by constraining node positions, and is exclusive of the other line attributes.

    This example shows using the parameters `DIR-HEAD-LINE-COLOR`.
    We emit the same relations in the `puml:` namespace (to customize the arrow)
    and in the empty namespace (to show an arrow label).

         <x> puml:none-right  <y1>. <x> :none-right  <y1>.
         <x> puml:dashed      <y2>. <x> :dashed      <y2>.
         <x> puml:dotted-bold <y3>. <x> :dotted-bold <y3>.
         <x> puml:up-black    <y4>. <x> :up-black    <y4>.
         <x> puml:tri-up      <y5>. <x> :tri-up      <y5>.
         <x> puml:left-blue   <y6>. <x> :left-blue   <y6>.

    ![](img/arrowStyles.png)

- COLOR

    Line color: name (e.g. `red`) or hex-code (e.g. `FF0000`)
    To see the full list of color names supported by PlantUML, use this command and search for `;color`

        java -jar plantuml.jar -language

    For example, 4 of the arrows on this diagram are colored (1 green, 3 red):

    ![](img/colorArrow-ciq-cropped.png)

- NOLABEL

    `nolabel` omits the arrow label (the property name).
    For a diagram with a lot of edges, distinguishing relations by color (explained in a legend) instead of labels makes it a lot less cluttered.
    See [test/nolabel](../test/nolabel), where three relations are styled per property ([Arrow Per Property](#arrow-per-property)):

         onto:extends    puml:arrow puml:up-bold-nolabel-C62828 .
         onto:usesMeta   puml:arrow puml:up-bold-nolabel-1D4ED8 .
         onto:references puml:arrow puml:up-bold-nolabel-4ADE80 .

    With labels it would look like this:

    ![](../test/nolabel/ontologies-labels.png)

    With `nolabel` it looks like this:

    ![](../test/nolabel/ontologies.png)

    If several relations are collected in one arrow (see [Parallel Arrows](#parallel-arrows)),
    a per-property `nolabel` omits only the label of that property,
    whereas a per-edge `nolabel` (see [Arrow Per Edge](#arrow-per-edge)) omits all labels of the arrow.

- LEN

    Length: a number of 1 or 2 digits. This applies only to vertical arrows (`up,down`).
    You can use this to adjust the layout and in some cases avoid the need for parasitic `hidden` arrows.

    See [this example](http://www.plantuml.com/plantuml/uml/JOvB3iCW30NtFeKlm2B_NPMhq80A4YGH6DMvVLCtZM0tCvOUSoQTgCG0pXkBDkvqe2PA_bd8vjf6IsupbrfyMiBPbw1pHcw06rHcUw_gWST9BQgogo-qmDsLX3lW_XS5U-3Xpc86u54E_c84dgeJSPDC9FzofEft3zH9VZ7RrPGOFW00)
    and its remake in rdfpuml below.

         <x1> puml:down     <y1>.
         <x2> puml:up-2     <y2>.
         <x3> puml:down-3   <y3>.
         <x4> puml:up-4     <y4>.
         <x5> puml:down-5   <y5>.
         <x6> puml:up-6     <y6>.
         <x7> puml:down-7   <y7>.
         <x2> puml:right-9  <y3>.
         <x4> puml:right-7  <y2>.

    ![](img/arrowLen.png)

### Arrow Per Edge

To customize the arrow of one relation connecting two nodes, use:

    <node1> <prop> <node2>
    <node1> puml:DIR-HEAD-LINE-COLOR <node2>

The arrow will show the label `prop` but the style specified with `puml:DIR-HEAD-LINE-COLOR`
(unless you add `nolabel`, which omits all labels of that arrow).

### Arrow Per Property

To customize the arrow for all relations with the same property, use:

    <prop> puml:arrow puml:DIR-HEAD-LINE-COLOR.

E.g. on the diagram ["Inlines"](#inlines), the following declaration was used to point all `nif:oliaLink` arrows upward:

    nif:oliaLink puml:arrow puml:up.

## Stereotypes and Colored Circles

[Stereotype](https://en.wikipedia.org/wiki/Stereotype_\(UML\)) is UML lingo for "role".
In PlantUML these include a «guillemetted italic label» and colored circle.

    puml:stereotype "(LETTER,COLOR)LABEL"

where `LETTER` is a single uppercase letter,
`COLOR` is a color name or hex-code (see &lt;/COLOR>),
`LABEL` is a label, and all the parts are optional.

You can set stereotype on an individual node or a whole class, e.g.
(referring to the previous diagram):

    <#char=32,34_annoSet> puml:stereotype "(F)Frame"
    fn:AnnotationSet      puml:stereotype "(F)Frame"

Here is an example that also sets stereotype labels:

    gvp:GuideTerm      puml:stereotype "(G,green) Concept".
    gvp:Concept        puml:stereotype "(C,lightblue) ThesaurusArray, OrderedCollection".
    iso:ThesaurusArray puml:stereotype "(A,red) ThesaurusArray, OrderedCollection".

![](img/GVP-ordered-collection-Stereotype.png)

Here is a bigger example that also shows how arrow directions are handled.
It's a diagram for the [Duraspace Portland Common Data Model](https://github.com/duraspace/pcdm/wiki) for digital library metadata (Fedora, Islandora, etc):
a remake of one of the [Reference Diagrams](https://wiki.duraspace.org/display/FF/PCDM%2BMappings%2B-%2BReference%2BDiagrams%2Bfor%2BComment).
(A proposal to make [PCDM diagrams with rdfpuml](https://github.com/duraspace/pcdm/wiki/Diagrams-with-rdfpuml)
is tracked as [duraspace/pcdm#46](https://github.com/duraspace/pcdm/issues/46))

![](img/PCDM_Multi_Page_Text-circles.png)

NOTE: Always specify color, else the stereotype text will include the parenthesized letter, eg `(C)`.
This is bug [plantuml#1854](https://github.com/plantuml/plantuml/issues/1854)

## Blank Nodes

Although the use of blank nodes is not recommended in semantic modeling, they are supported by **rdfpuml**.
No special triples are needed for this.

E.g. below is a diagram of [EXAMPLE 41: Complete Example](https://www.w3.org/TR/annotation-model/#h-complete-example)
from the [Web Annotation Data Model](https://www.w3.org/TR/annotation-model/).

As you can see, 10 nodes on the right side are blank nodes (have no URL).
The tiny one in the middle has no attributes whatsoever, only the `rdf:first, rdf:next` outgoing links.
It should have had a type `rdf:List`, this is an omission in the example.

![](img/OA-eg41.png)

## Complex Types

If you want to visualize not only instances (A-Box) but also class statements and expressions (T-Box),
see [test/complex-types](https://github.com/VladimirAlexiev/rdf2rml/tree/master/test/complex-types#readme) with its own README.

Here is an example closely mirroring the style of the Industrial Ontology Foundry (IOF):

![](https://VladimirAlexiev.github.io/rdf2rml/test/blank-types/example-iof.png)


## PlantUML Options

You can pass options and pragmas to PlantUML using the `puml:options` property (attached to an empty node).
The default options are:

    [] puml:options """
      hide empty members
      hide circle
      skinparam classAttributeIconSize 0
    """;

Option descriptions:
- `hide empty members` removes the 2 blank compartments that appear for nodes with no attributes.
- `hide circle` hides the parasitic circled letter `(C)`. Only nodes with `puml:stereotype` are shown a circled letter.
- `skinparam classAttributeIconSize 0` removes UML attribute visibility flags (public, private, protected)

You can use `left to right direction` to fit diagrams with large nodes (see two examples below).
Don't forget to add the `hide` options, else you'll get unwanted compartments and circles in nodes:

    [] puml:options """
      hide empty members
      hide circle
      skinparam classAttributeIconSize 0
      left to right direction
    """.

You can also try your luck with [smetana](https://plantuml.com/smetana02), which uses an internal Java implementation of GraphViz instead of an external C program.
One way to invoke `smetana` is by adding a pragma to `puml:options`.
See `text/saref4city` for another way, and a trial.

    !pragma layout smetana

First example (`test/saref4city`):

![](../test/saref4city/example1-saref4city.png)

Second example (`test/permid`):

![](../test/permid/sample-RobinSmith-positions.png)

You can pass additional options to PlantUML to select a skin, set colors, etc by using a global config file (eg `plantuml.cfg`). For example:
```
perl -S rdfpuml.pl       file.ttl
plantuml -Iplantuml.cfg  file.puml
```

## Handling Large Diagrams

By default, PlantUML uses a drawing canvas of 4096 pixels.
This causes really big diagrams (eg ones that need `left to right direction` as described above) to be cut off.

To avoid this, add the following command-line option:
```
-DPLANTUML_LIMIT_SIZE=8192
```

For example in a batch file:
```
java -jar ".../plantuml.jar" -charset UTF-8 -DPLANTUML_LIMIT_SIZE=8192 "$@"
```

## Unicode

The input Turtle can include Unicode chars (accented chars, Cyrillic, etc).
See `test/unicode` for some examples.

It used to be that you needed to invoke the script with option `-C`, now that is not necessary:

    perl -C -S rdfpuml.pl file.ttl

I include two simple files to invoke the script: `bin/rdfpuml.bat` (CMD batch) and `bin/rdfpuml` (shell script).
- For some reason, the shell script doesn't work ok with Unicode in Cygwin Bash (so use the BAT file).
- If you have problems with it on Linux, please post an issue.

## Prerequisites
- [GraphViz](http://www.graphviz.org/)
- Java (JDK or JRE)
- [PlantUML](http://plantuml.com/download), see in particular [plantuml class diagrams](http://plantuml.com/class-diagram).
- Perl. Tested with version 5.22 on Windows (cygwin and Strawberry).
- Perl modules. `Getopt::Long` and `FindBin` are in core. `RDF::Prefixes::Curie` lives in `lib/` and is loaded via `FindBin`. Attean must be 0.042 or later, for `AtteanX::Store::Memory2`. Install:

```
cpanm Attean
```


## Installation

Until **rdfpuml** is published as a proper perl package, use the following procedure:

- Install the prerequisites.
- Add `rdfpuml/bin` to your path.
- Use `bin/rdfpuml.bat` or `bin/rdfpuml` to run it (but see "Unicode" above)
- You may want to create a batch file to invoke plantuml (call it `plantuml` or `puml` for short):
  - Linux/Cygwin:
```
#!/bin/sh
java -jar c:/prog/plantuml/plantuml.jar -charset UTF-8 $*
```
  - Windows:
```
@echo off
java -jar c:\prog\plantuml\plantuml.jar -charset UTF-8 %*
```
  - (If you use the [scoop](https://scoop.sh/) package manager, `scoop install plantuml` already makes such batch files called `plantuml`)
- See `test/*/Makefile` for examples how to set up make.

## Packaged Binary

I now use the [pp](https://metacpan.org/pod/pp) script (part of [PAR-Packer](https://metacpan.org/dist/PAR-Packer)) to make a self-contained binary for Windows: [rdfpuml.exe](https://github.com/VladimirAlexiev/rdf2rml/raw/master/bin/rdfpuml.exe).
- It includes Perl, all required modules and the script.
- On first run it's slower since it unzips the distribution (over 4k files)
- It caches the unzipped distribution to a folder, so on sunbsequent runs it's much faster

Big thanks to `@rschupp` who helped me fix this issue: https://github.com/rschupp/PAR-Packer/issues/88 !

# SEE ALSO

- [rdfpuml gallery](https://vladimiralexiev.github.io/rdf2rml/gallery/): every diagram in this repo, tagged and searchable.
- **rdf2rml**: a tool to generate R2RML transformations from RDF examples.
- If you use **rdfpuml** or **rdf2rml**, please cite them as follows. See this presentation for numerous examples.
- RDF by Example: rdfpuml for True RDF Diagrams, rdf2rml for R2RML Generation
  Alexiev, V. In Semantic Web in Libraries 2016 (SWIB 16), Bonn, Germany, November 2016.
  [Presentation](http://rawgit2.com/VladimirAlexiev/my/master/pres/20161128-rdfpuml-rdf2rml/index.html), [HTML](http://rawgit2.com/VladimirAlexiev/my/master/pres/20161128-rdfpuml-rdf2rml/index-full.html), [PDF](http://rawgit2.com/VladimirAlexiev/my/master/pres/20161128-rdfpuml-rdf2rml/RDF_by_Example.pdf), [Video](https://youtu.be/4WoYlaGF6DE)
- [https://twitter.com/hashtag/rdfpuml](https://twitter.com/hashtag/rdfpuml) for news, screenshots and announcements

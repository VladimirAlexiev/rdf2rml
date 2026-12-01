#!perl -w

use strict;

use utf8; # Unicode chars in the source below
use open ":std", ":utf8"; # instead of -C, see https://github.com/rschupp/PAR-Packer/issues/89
# use Encode; # decode_utf8

# use Carp::Always; # http://search.cpan.org/~ferreira/Carp-Always-0.13/lib/Carp/Always.pm
  # https://github.com/VladimirAlexiev/rdf2rml/issues/2
  # It'll show a stack trace on every die but who needs this for a missing file?
  # stronger than $Carp::Verbose = 1;
use RDF::Trine;
use RDF::Query;
use Getopt::Long qw(:config no_ignore_case auto_abbrev);
use FindBin;
use lib "$FindBin::Bin/../lib"; # Curie is my own module, not yet on CPAN
use RDF::Prefixes::Curie;
#use Smart::Comments;

my %PREFIXES =
  (
   crm    => 'http://www.cidoc-crm.org/cidoc-crm/',
   crmx   => 'http://purl.org/NET/cidoc-crm/ext#',
   frbroo => 'http://example.com/frbroo/',
   crmdig => 'http://www.ics.forth.gr/isl/CRMdig/',
   crmsci => 'http://www.ics.forth.gr/isl/crmsci/',
   owl    => 'http://www.w3.org/2002/07/owl#',
   puml   => 'http://plantuml.com/ontology#',
   rdf    => 'http://www.w3.org/1999/02/22-rdf-syntax-ns#',
   rdfs   => 'http://www.w3.org/2000/01/rdf-schema#',
   skos   => 'http://www.w3.org/2004/02/skos/core#',
   leak   => 'http://data.ontotext.com/resource/leak/',
  );
my $PREFIXES_TURTLE = join "\n", map "\@prefix $_: <$PREFIXES{$_}>.", sort keys(%PREFIXES);
my $PREFIXES_SPARQL = join "\n", map   "prefix $_: <$PREFIXES{$_}>",  sort keys(%PREFIXES);
my %HEAD = (none => "", tri => "|>", star => "*", o => "o");
my $HEAD_RE = join '|', keys %HEAD;
my $LINE_RE = "dotted|dashed|bold|hidden"; # http://plantuml.com/activity-diagram-beta#arrow

my %ARROW = (left => "←", right => "→", up => "↑", down => "↓");
my %OPPOSITE = (left => "right", right => "left", up => "down", down => "up");

my %dir; # $dir{$s}{$о} = left|right|up|down: direction of the relation between $s and $o
my %sanitized; # cona:700000166-thing -> cona_700000166_thing
my %predicate_arrow;

# High-contrast default colors on a white background: [PlantUML color, hex]
my @DEFAULT_GRAPH_COLORS = (
  ['black',           '#000000'], # skipped if the dataset also has a default graph (shown in black)
  ['red',             '#FF0000'],
  ['blue',            '#0000FF'],
  ['green',           '#008000'],
  ['#B000B0',         '#B000B0'], # dark magenta
  ['#CC5500',         '#CC5500'], # burnt orange
  ['teal',            '#008080'],
  ['saddlebrown',     '#8B4513'],
  ['blueviolet',      '#8A2BE2'],
  ['darkolivegreen',  '#556B2F'],
  ['#0066CC',         '#0066CC'], # azure
  ['mediumvioletred', '#C71585'],
  ['#806000',         '#806000'], # dark ochre
);
my @user_graph_colors;
my %graph_color_map; # $g_key -> color
my %graph_label;     # $g_key -> display label
my %graph_index;     # $g_key -> appearance index (0, 1, ...)
my @graph_order;     # ordered list of $g_key
my $has_default_graph = 0;

use constant {RE_CLASS=>0, RE_SUBJ_PROP=>1, RE_SHORTCUT_PROP=>2, RE_OBJ_PROP=>3};
my @RE =
  (
   [qw(rdf:Statement                 rdf:subject                    rdf:predicate                    rdf:object                )],
   [qw(owl:Axiom                     owl:annotatedSource            owl:annotatedProperty            owl:annotatedTarget       )],
   [qw(crm:E13_Attribute_Assignment  crm:P140_assigned_attribute_to crmx:property                    crm:P141_assigned         )],
   [qw(crm:E14_Condition_Assessment  crm:P34_concerned              crmx:property                    crm:P35_has_identified    )],
   [qw(crm:E15_Identifier_Assignment crm:P140_assigned_attribute_to crmx:property                    crm:P37_assigned          )],
   [qw(crm:E15_Identifier_Assignment crm:P140_assigned_attribute_to crmx:property                    crm:P38_deassigned        )],
   [qw(crm:E16_Measurement           crm:P39_measured               crmx:property                    crm:P40_observed_dimension)],
   [qw(crm:E17_Type_Assignment       crm:P41_classified             crmx:property                    crm:P42_assigned          )],
   [qw(frbroo:F52_Name_Use_Activity  frbroo:R63_named               crmx:property                    frbroo:R64_used_name      )],
   [qw(crmsci:S4_Observation         crmsci:O8_observed             crmsci:O9_observed_property_type crmsci:O16_observed_value )],
   [qw(leak:Edge                     leak:hasSource                 rdf:nil                          leak:hasTarget            )],
  );

my $NOREL = # predicates that are not emitted as relations
  '^('.
  (join '|',
   map @$_[RE_SUBJ_PROP,RE_SHORTCUT_PROP,RE_OBJ_PROP], @RE # reification -> puml Assoc Class
  ).')$';

# E14,15,16,17 imply the shortuct prop, so RE_SHORTCUT_PROP is optional
my $RE = join " union\n", map <<SPARQL, @RE;
  {bind($_->[RE_SUBJ_PROP] as ?sp)
   bind($_->[RE_SHORTCUT_PROP] as ?pp)
   bind($_->[RE_OBJ_PROP] as ?op)
   ?re a $_->[RE_CLASS]; ?sp ?s; ?op ?o.
   optional {?re ?pp ?p}}
SPARQL

my $RE_SPARQL = <<"SPARQL";
$PREFIXES_SPARQL

select ?re ?sp ?pp ?op ?s ?p ?o {
$RE
filter not exists {?re a puml:NoReify}}
SPARQL
## $RE_SPARQL;

my $graph_color;
GetOptions('graph-color:s' => \$graph_color)
  or die "perl -S rdfpuml.pl [-graph-color[=color1,color2,...]] <file>.(trig|ttl): make <file>.puml\n";
# Handle `-graph-color file.trig` where Getopt::Long consumes the filename as optional value
if (defined $graph_color && !@ARGV && $graph_color =~ m{\.(trig|ttl)$}) {
  @ARGV = ($graph_color);
  $graph_color = '';
}
my $fname = shift or die "perl -S rdfpuml.pl [-graph-color[=color1,color2,...]] <file>.(trig|ttl): make <file>.puml\n";
my ($ext) = $fname =~ m{\.(trig|ttl)$} or die "$fname is not .(trig|ttl)";
my $format = $ext eq 'ttl' ? 'turtle' : $ext;
my $fname1 = $fname;
$fname1 =~ s{\.(trig|ttl)$}{.puml};

my $prefixes = -e "prefixes.ttl" ? slurp("prefixes.ttl") : "";
my $file = slurp("$fname");
my $turtle = "$PREFIXES_TURTLE\n$prefixes\n$file";
my $prefixes_all = "$PREFIXES_TURTLE\n$prefixes";
open STDOUT, '>:encoding(UTF-8)', "$fname1" or die "can't create $fname1: $!\n";
binmode STDERR, ":encoding(UTF-8)";
# print STDERR $turtle; die;

my $store = RDF::Trine::Store::Memory->new();
our $model = RDF::Trine::Model->new($store) or die "can't create model: $!\n";
my $parser = RDF::Trine::Parser->new($format) or die "can't create $format parser: $!\n";
$parser->parse_into_model (undef, $turtle, $model);
my $map = RDF::Prefixes::Curie->new ($prefixes_all);

myprint ("\@startuml\n");
options();
stereotypes();
replace_inlines();
collect_predicate_arrows();
collect_graphs();

for my $s ($model->subjects(undef,undef)) {
  my $s1 = puml_node($s);
  my $noReify = print_types ($s, $s1); # types come first
  print_relations ($s, $s1, $noReify);
  print_attributes ($s, $s1); # literals and inline objects
}
reification();
print_graph_legend();

myprint ("\@enduml\n");

sub slurp {
  my $file = shift;
  open my $fh, '<:encoding(UTF-8)', $file or die "Can't open $file: $!\n";
  local $/ = undef;
  <$fh>
}

sub is_inline_type {
  # Return whether type $t should be inlined:
  # it's named (not blank node as used in owl:Restriction),
  # and has no outgoing relations (eg "a owl:Class; rdfs:subClassOf X")
  # except puml:* (eg puml:stereotype)
  my $t = shift;
  ! $t->is_blank()
    && ! (grep !m{^puml:}, map puml_qname($_), $model->predicates ($t, undef, undef))
}

sub print_types {
  my ($s, $s1) = @_;
  # Collect types that should be inlined (others handled in print_relations).
  my @entries;
  if (defined $graph_color) {
    my $it = $model->get_statements ($s, U("rdf:type"), undef, undef);
    while (my $st = $it->next) {
      my $o = $st->object;
      next unless $o->is_resource && is_inline_type($o);
      push @entries, [puml_qname($o), graph_color($st->context), graph_idx($st->context)];
    }
    @entries = sort { $a->[2] <=> $b->[2] || $a->[0] cmp $b->[0] } @entries;
  } else {
    my @types = grep is_inline_type($_), $model->objects ($s, U("rdf:type"), undef, type=>'resource');
    @entries = map [puml_qname($_), undef, -1], @types;
  }

  # puml:NoReify is a marker class that shows the resource should not be reified. Omit from class list, return as boolean result
  my $noReify = grep $_->[0] =~ m{puml:NoReify}, @entries;
  @entries = grep $_->[0] !~ m{puml:NoReify}, @entries;
  if (@entries) {
    my %colors = map { ($_->[1] // '') => 1 } @entries;
    my $single_color = (keys %colors == 1) ? (keys %colors)[0] : '';
    if ($single_color) {
      my $types = join ", ", map $_->[0], @entries;
      myprint (qq{$s1 : {field} } . colorize("a $types", $single_color) . "\n"); # See #21
    } else {
      my $types = join ", ", map { $_->[1] ? colorize($_->[0], $_->[1]) : $_->[0] } @entries;
      myprint (qq{$s1 : {field} a $types\n}); # See #21
    }
  }
  return $noReify
}

sub print_relations {
  my ($s, $s1, $noReify) = @_;
  for my $o ($model->objects ($s, undef, undef, type=>'resource'),
             $model->objects ($s, undef, undef, type=>'blank')) {
    # Collect relations between the nodes $s and $o.
    # If rdf:type, allow only $o that shouldn't be inlined (see print_types)
    my @entries;
    if (defined $graph_color) {
      my $it = $model->get_statements ($s, undef, $o, undef);
      while (my $st = $it->next) {
        my $p1 = puml_predicate($st->predicate);
        next if $p1 eq 'rdf:type' && is_inline_type($o);
        next if !$noReify && $p1 =~ m{$NOREL}o;
        push @entries, [$p1, graph_color($st->context), graph_idx($st->context)];
      }
      @entries = sort { $a->[2] <=> $b->[2] || $a->[0] cmp $b->[0] } @entries;
    } else {
      my @predicates = grep !m{rdf:type} || !is_inline_type($o),
        map puml_predicate($_), $model->predicates ($s, $o);
      # TODO: also collect inverse relations? Then be careful for reifications!
      # TODO: remove actually reified predicates (see reification()), not potentially reifiable ($NOREL)
      @predicates = grep !m{$NOREL}o, @predicates if !$noReify;
      @entries = map [$_, undef, -1], @predicates;
    }
    next unless @entries;
    my $arrow = find_predicate_arrow(map $_->[0], @entries);
    my @sem_entries = grep $_->[0] !~ m{puml:}, @entries;
    # nolabel (#55): a per-edge arrow (puml:...-nolabel) hides all labels of that edge;
    # a per-property arrow (<prop> puml:arrow puml:...-nolabel) hides the label of that property only
    my $nolabel_edge = grep $_->[0] =~ m{^puml:.*\bnolabel\b}, @entries;
    my @label_entries = $nolabel_edge ? () :
      grep { ($predicate_arrow{$_->[0]} // '') !~ m{\bnolabel\b} } @sem_entries;
    my $single_color;
    if (defined $graph_color && @sem_entries) {
      my %colors = map { ($_->[1] // '') => 1 } @sem_entries;
      $single_color = (keys %colors)[0] if keys %colors == 1;
    }
    my @pred1 = @label_entries
      ? map { $_->[1] ? colorize($_->[0], $_->[1]) : $_->[0] } @label_entries
      : (""); # allow a decorative arrow alone
    my $o1 = puml_node($o);
    $arrow = puml_arrow ($arrow, $s1, $o1, $single_color);
    my $predicates = join '\n', @pred1; # each predicate label on new line, centered
    $predicates = " : $predicates" if $predicates;
    myprint (qq{$s1 $arrow $o1$predicates\n})
  }
}

sub print_attributes {
  my ($s, $s1) = @_;
  my $it = defined $graph_color
    ? $model->get_statements ($s, undef, undef, undef)
    : $model->get_statements ($s, undef, undef);
  my %st;
  while (my $st = $it->next) {
    my $o = $st->object;
    next unless $o->is_literal;
    my $o1 = puml_literal($o);
    my $p = $st->predicate;
    my $color = defined $graph_color ? graph_color($st->context) : undef;
    $o1 = "<color:red>$o1</color>" if
      !$color && puml_qname($p) eq "puml:label" && $o1 !~ m{/n};
    my $p1 = puml_predicate($p);
    push @{$st{$p1}}, [$o1, $color, defined $graph_color ? graph_idx($st->context) : -1];
  }
  for my $p1 (sort keys %st) {
    my @vals = sort { $a->[2] <=> $b->[2] || $a->[0] cmp $b->[0] } @{$st{$p1}};
    my %colors = map { ($_->[1] // '') => 1 } @vals;
    my $single_color = (keys %colors == 1) ? (keys %colors)[0] : '';
    if (@vals == 1) {
      my $text = $p1 ne '' ? "$p1 $vals[0]->[0]" : " $vals[0]->[0]";
      $text = colorize($text, $single_color) if $single_color;
      myprint ("$s1 : {field} $text\n"); # See #21
    } else {
      my $head = $single_color ? colorize($p1, $single_color) : $p1;
      my @items;
      for my $i (0 .. $#vals) {
        my ($v, $c) = @{$vals[$i]};
        my $is_last = ($i == $#vals);
        if ($single_color) {
          push @items, colorize($is_last ? $v : "$v,", $c);
        } else {
          my $cv = $c ? colorize($v, $c) : $v;
          push @items, $is_last ? $cv : "$cv,";
        }
      }
      my $os = "\\n  " . join("\\n  ", @items);
      myprint ("$s1 : {field} $head$os\n"); # See #21
    }
  }
}

sub myprint {
  print shift # omit encode_utf8()
}

sub U {
  my $uri = $map->uri(shift);
  # print STDERR "$uri\n";
  RDF::Trine::Node::Resource->new ($uri)
}

sub replace_inlines {
  # ?inline a puml:Inline
  map replace_inline($_), $model->subjects (U("rdf:type"), U("puml:Inline"));
  # ?prop a puml:InlineProperty: inline all Objects of ?prop
  map {map replace_inline($_), grep $_->is_resource(), $model->objects (undef, $_, undef)}
    $model->subjects (U("rdf:type"), U("puml:InlineProperty"));
  $model->remove_statements (undef, U("rdf:type"), U("puml:InlineProperty"));
  # For puml:NoReify nodes, inline the property pointed by SHORTCUT_PROP
  for my $sp (map U(@$_[RE_SHORTCUT_PROP]), @RE) {
    for my $noReify ($model->subjects (U("rdf:type"), U("puml:NoReify"))) {
      my @sts = $model->get_statements ($noReify, $sp, undef, undef)->get_all;
      for my $st (@sts) {
        next unless $st->object->is_resource;
        # print STDERR $st->as_string;
        my $repl = $map->get_qname($st->object->uri_value);
        $repl = RDF::Trine::Node::Literal->new ($repl, undef, U("puml:noquote"));
        my $repl_st = $st->context->is_nil
          ? RDF::Trine::Statement->new ($st->subject, $st->predicate, $repl)
          : RDF::Trine::Statement::Quad->new ($st->subject, $st->predicate, $repl, $st->context);
        $model->remove_statement ($st);
        $model->add_statement ($repl_st);
      }
    }
  }
}

sub replace_inline {
  # replace given node with a literal having the url, and optionally its label
  my $inline = shift;
  my $repl = puml_qname($inline);
  my ($label) = $model->objects ($inline, U("rdfs:label"));
  $label or ($label) = $model->objects ($inline, U("skos:prefLabel"));
  $repl .= " # " . $label->value if $label;
  $repl = RDF::Trine::Node::Literal->new ($repl, undef, U("puml:noquote")); # use as datatype
  my @sts = $model->get_statements (undef, undef, $inline, undef)->get_all;
  for my $st (@sts) {
    next if $st->predicate->uri_value eq U("rdf:type")->uri_value; # avoid nasty BUG1, see at bottom
    my $repl_st = $st->context->is_nil
      ? RDF::Trine::Statement->new ($st->subject, $st->predicate, $repl)
      : RDF::Trine::Statement::Quad->new ($st->subject, $st->predicate, $repl, $st->context);
    $model->remove_statement ($st);
    $model->add_statement ($repl_st);
  }
  $model->remove_statements ($inline, undef, undef);
}

sub reification {
  # print STDERR $RE_SPARQL; die;
  my $query = RDF::Query->new($RE_SPARQL);
  # print STDERR $query; die;
  # print STDERR $model->as_string; die;
  my $it = $query->execute($model);
  while (my $row = $it->next) {
    $row->{o}->is_resource or die "can't reify literal: $row->{s} $row->{p} $row->{o}\n";
    # parallel relations are collected into one, so $p is ignored
    my $re = puml_node     ($row->{re}); # no blank node reifications, sorry
    my $sp = puml_predicate($row->{sp});
    my $pp = puml_predicate($row->{pp}); $pp = undef if $pp eq 'rdf:nil';
    my $op = puml_predicate($row->{op});
    my $s  = puml_qname    ($row->{s}); # semi-sanitized
    my $p  = puml_predicate($row->{p});
    my $o  = puml_qname    ($row->{o}); # semi-sanitized
    my $s1 = puml_node     ($row->{s}); # sanitized
    my $o1 = puml_node     ($row->{o}); # sanitized
    my $dir2 = $dir{$s1}{$o1} or die "$s->$o is in reification $re but not as direct relation\n";
    my $dir1 = $OPPOSITE{$dir2};
    my $arr1 = $ARROW{$dir1};
    my $arr2 = $ARROW{$dir2};
    # http://plantuml.com/classes.html#Association_classes
    # http://forum.plantuml.net/3788/set-direction-of-association-class
    my $orient = $dir1 =~ m(left|right) ? '..' : '.';
    my $dash   = $dir1 =~ m(left|right) ? ':' : '..';
    # https://forum.plantuml.net/4037/association-node-breaks-link-direction
    my $pair   = $dir2 =~ m{down|right} ? "$s1, $o1" : "$o1, $s1";
    myprint qq{($pair) $orient $re\n};
    # print prop names with decorative Unicode arrows. Do not use myprint() below, as the arrows are already Unicode chars
    print qq{$re : $arr1 $sp $s\n};
    print qq{$re : $dash $pp $p\n} if $pp && $p;
    print qq{$re : $arr2 $op $o\n};
  }
}

sub puml_qname {
  my $node = shift;
  return "" unless $node;
  $map->get_qname($node->uri_value);
  # $node =~ tr{()}{[]}; # Not needed anymore, see #21. Round parens to square parens else PUML makes a method
}

sub puml_predicate {
  my $pred = puml_qname(shift);
  $pred eq "puml:label" ? "" : $pred
}

sub puml_node1 {
  # if blank node, return unchanged. Else qname (prefixed form)
  my $node = shift;
  my $isBlank = $node->is_blank;
  $node = $isBlank ? $node->as_string : puml_qname($node);
  ($node,$isBlank)
}

sub puml_node {
  my ($node,$isBlank) = puml_node1(shift);
  my $sanitized = $sanitized{$node};
  return $sanitized if $sanitized;
  $sanitized = $node;
  $sanitized =~ s{\W+}{_}g;
  $node =~ s{_+}{_}g; # else platts___gasoil___asia___03 causes underlining
  $sanitized{$node} = $sanitized;
  $node = " " if $isBlank; # puml doesn't allow "" here
  myprint qq{class $sanitized as "$node"\n};
  $sanitized
}

sub puml_literal {
  my $node = shift;
  my $val = $node->literal_value;
  my $dt = $node->literal_datatype;
  my $lang = $node->literal_value_language;
  $dt = $dt ? $map->get_qname($dt) : '';
  $dt = "puml:noquote" if
    $dt eq 'xsd:integer' && $val =~ /^[+-]?[0-9]+$/
    || $dt eq 'xsd:decimal' && $val =~ /^[+-]?[0-9]*\.[0-9]+$/
    || $dt eq 'xsd:double'  && $val =~ /^(?:(?:[+-]?[0-9]+\.[0-9]+)|(?:[+-]?\.[0-9]+)|(?:[+-]?[0-9]))[Ee][+-]?[0-9]+$/
    || $dt eq 'xsd:boolean' && $val =~ /^(true|false|0|1)/;
  $val =~ s{\n}{\\n}g; # newline to PUML newline
  # $val =~ tr{()}{[]}; # Not needed anymore, see #21. Round parens to square parens else PUML makes a method
  $val = qq{"$val"} unless $dt eq "puml:noquote";
  $val .= '@' . $lang if $lang;
  $val .= '^^' . $dt if $dt && $dt ne "puml:noquote";
  $val
}

sub puml_arrow {
  # puml:$dir-$head-$line-$COLOR
  # puml:(left|right|up|down)-(none|tri|star|o)-(dotted|dashed|hidden)-bold-nolabel-COLOR
  # Where color is hex (eg 0000FF) or name (eg red, blue, green...)
  local $_ = shift || '';
  my ($s,$o,$graph_col) = @_;
  s{puml:}{};
  s{\bnolabel\b}{}g; # handled in print_relations
  # we remove matched parts from the arrow name, so the remaining thing is the COLOR
  my $dir = 'down'; m{\b(left|right|up|down)\b} and ($dir=$1, s{}{});
  $dir{$s}{$o} = $dir;
  ##print STDERR "puml_arrow DIR: $_: $dir\n" if $_;
  my $head = '>'; m{\b($HEAD_RE)\b}o and ($head=$HEAD{$1}, s{}{});
  ##print STDERR "puml_arrow HEAD: $_: '$head'\n" if $_;
  my @line; while (m{\b($LINE_RE)\b}og) {push @line, $1; s{}{}};
  my $len = 1; m{\b(\d{1,2})\b} and ($len=$1, s{}{});
  my $arrow = '-' x $len;
  # color: https://stackoverflow.com/questions/38451956/how-do-i-color-a-single-arrow-in-a-plant-uml-component-diagram
  my $has_color = 0;
  while (m{\b(\w+)\b}g) {push @line, "#".$1; $has_color = 1; s{}{}} ;
  if ($graph_col && !$has_color && !grep { $_ eq 'hidden' } @line) {
    push @line, ($graph_col =~ m{^#} ? $graph_col : "#$graph_col");
  }
  my $line = @line ? "[".(join",",@line)."]" : '';
  ##print STDERR "puml_arrow LINE: $_: @line\n" if @line;
  "-$dir$line$arrow$head"
}

sub collect_predicate_arrows {
  # eg "nif:oliaLink puml:arrow puml:up" causes $predicate_arrow{"nif:oliaLink"} = "puml:up"
  my $it = $model->get_statements (undef, U("puml:arrow"), undef);
  while (my $st = $it->next) {
    $predicate_arrow{$map->get_qname($st->subject->uri_value)} = $map->get_qname($st->object->uri_value)
  };
  $model->remove_statements (undef, U("puml:arrow"), undef);
}

sub find_predicate_arrow {
  # for each predicate in the list: return its specified arrow; or return itself if it's an arrow
  for (@_) {
    return $predicate_arrow{$_} if exists $predicate_arrow{$_};
    return $_ if m{puml:}
  }
  return undef
}

sub stereotypes {
  my $it = $model->get_statements (undef, U("puml:stereotype"), undef);
  while (my $st = $it->next) {
    my $class = $st->subject;
    my $stereotype = $st->object->literal_value;
    my $circle = $stereotype =~ m{\(.*\)};
    my $it1 = $model->get_statements (undef, U("rdf:type"), $class);
    my @nodes;
    if (!$it1->finished) {
      # whole class with instances, eg fn:AnnotationSet puml:stereotype "(F)Frame"
      my $st1;
      push @nodes, $st1->subject while $st1 = $it1->next;
    } elsif (has_statements_different_from ($class,U("puml:stereotype"))) {
      # individual node, eg <#char=22,24_annoSet> puml:stereotype "(F)Frame"
      @nodes = ($class)
    }
    map {
      my $node = puml_node($_);
      myprint ("class $node <<$stereotype>>\n");
      myprint ("show $node circle\n") if $circle;
    } @nodes;
  };
  $model->remove_statements (undef, U("puml:stereotype"), undef);
}

sub has_statements_different_from {
  # check if $node has any outgoing or incoming statements, except a given property
  my $node = shift;
  my $except = shift;
  return
    $model->count_statements($node, undef, undef) - $model->count_statements($node, $except, undef) ||
    $model->count_statements(undef, undef, $node) - $model->count_statements(undef, $except, $node)
}

sub options {
  my ($options) = $model->objects (undef, U("puml:options"));
  if ($options) {
    $options = $options->value;
    $model->remove_statements (undef, U("puml:options"), undef);
  } else {
    $options = <<'EOF';
hide empty members
hide circle
skinparam classAttributeIconSize 0
EOF
  };
  myprint $options
}

sub normalize_color {
  my $c = shift;
  $c =~ s/^\s+|\s+$//g;
  $c = "#$c" if $c =~ m{^[0-9A-Fa-f]{6}$};
  $c
}

sub hsl_to_rgb {
  my ($h, $s, $l) = @_;
  my $c = (1 - abs(2 * $l - 1)) * $s;
  my $h6 = $h / 60;
  my $hmod = $h6 - 2 * int($h6 / 2);
  my $x = $c * (1 - abs($hmod - 1));
  my $m = $l - $c / 2;
  my ($r1, $g1, $b1) =
    $h < 60  ? ($c, $x, 0) :
    $h < 120 ? ($x, $c, 0) :
    $h < 180 ? (0, $c, $x) :
    $h < 240 ? (0, $x, $c) :
    $h < 300 ? ($x, 0, $c) :
               ($c, 0, $x);
  ($r1 + $m, $g1 + $m, $b1 + $m)
}

sub rel_luminance {
  my @lin = map { $_ <= 0.03928 ? $_ / 12.92 : (($_ + 0.055) / 1.055) ** 2.4 } @_;
  0.2126 * $lin[0] + 0.7152 * $lin[1] + 0.0722 * $lin[2]
}

# Generate the $n-th extra color beyond the default palette:
# golden-angle hue stepping with lightness capped for high contrast against white
sub generated_graph_color {
  my $idx = shift;
  my $h = ($idx * 137.508) + 25;
  $h -= 360 * int($h / 360);
  my $s = 0.78;
  my $l = 0.36;
  my ($r, $g, $b) = hsl_to_rgb($h, $s, $l);
  while (rel_luminance($r, $g, $b) > 0.16 && $l > 0.15) {
    $l -= 0.03;
    ($r, $g, $b) = hsl_to_rgb($h, $s, $l);
  }
  sprintf("#%02X%02X%02X", int($r * 255 + 0.5), int($g * 255 + 0.5), int($b * 255 + 0.5))
}

# Return $n colors: first the user-specified ones (if any),
# then default palette colors not already used, then generated colors.
# Black is not used automatically if there's a default graph, since that is shown in black.
sub assign_graph_colors {
  my $n = shift;
  my @colors = @user_graph_colors[0 .. ($n < @user_graph_colors ? $n : scalar @user_graph_colors) - 1];
  my %used = map { lc($_) => 1 } @colors;
  $used{'black'} = $used{'#000000'} = 1 if $has_default_graph;
  for my $dc (@DEFAULT_GRAPH_COLORS) {
    last if @colors >= $n;
    my ($name, $hex) = @$dc;
    next if $used{lc $name} || $used{lc $hex};
    push @colors, $name;
    $used{lc $name} = $used{lc $hex} = 1;
  }
  my $i = 0;
  while (@colors < $n) {
    my $c = generated_graph_color($i++);
    next if $used{lc $c}++;
    push @colors, $c;
  }
  @colors
}

sub collect_graphs {
  return unless defined $graph_color;
  @user_graph_colors = map { normalize_color($_) } grep { length } split /\s*,\s*/, $graph_color
    if length $graph_color;
  my $it = $model->get_statements(undef, undef, undef, undef);
  while (my $st = $it->next) {
    my $p = puml_qname($st->predicate);
    my $o = $st->object;
    # Skip puml: formatting directives (except puml:label which is rendered)
    next if $p =~ m{^puml:} && $p ne 'puml:label';
    next if $p eq 'rdf:type' && $o->is_resource && puml_qname($o) eq 'puml:NoReify';
    my $g = $st->context;
    if (!$g || $g->is_nil) {
      $has_default_graph = 1;
      next;
    }
    my $g_key = $g->as_string;
    next if exists $graph_index{$g_key};
    $graph_label{$g_key} = $g->is_blank ? $g->as_string : puml_qname($g);
    $graph_index{$g_key} = scalar @graph_order;
    push @graph_order, $g_key;
  }
  my @colors = assign_graph_colors(scalar @graph_order);
  @graph_color_map{@graph_order} = @colors;
}

sub graph_color {
  my $g = shift;
  return undef unless defined $graph_color && $g && !$g->is_nil;
  $graph_color_map{$g->as_string}
}

sub graph_idx {
  my $g = shift;
  return -1 unless defined $graph_color && $g && !$g->is_nil;
  $graph_index{$g->as_string} // -1
}

sub colorize {
  my ($text, $color) = @_;
  return $text unless defined($color) && length($color) && length($text);
  # PlantUML <color:...> does not span \n inside {field}, so wrap each line separately
  join '\n', map { "<color:$color>$_</color>" } split /\\n/, $text, -1
}

sub print_graph_legend {
  return unless defined $graph_color && @graph_order;
  myprint ("\nlegend bottom\n");
  myprint ("**Graph color**\n");
  for my $g_key (@graph_order) {
    my $color = $graph_color_map{$g_key};
    my $label = $graph_label{$g_key};
    myprint (" <color:$color>$label</color>\n");
  }
  myprint (" (default graph)\n") if $has_default_graph;
  myprint ("endlegend\n");
}

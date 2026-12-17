#!perl
# Time parse+load and a per-subject quad walk (the rdfpuml main loop).
# Stores: RDF::Trine::Store::Memory, AtteanX::Store::Memory, AtteanX::Store::Memory2,
# AtteanX::Store::DBI temporary (SQLite :memory:), AtteanX::Store::DBI sqlite file.
# Usage: perl attean/benchmark.pl [file ...]
use strict;
use warnings;
use utf8;
use Time::HiRes qw(time);
use File::Temp qw(tempfile);
use File::Basename qw(dirname);
use RDF::Trine;
use Attean;
use Attean::RDF qw(iri);
use Attean::API::Store; # defines Attean::API::RDFStarStore in this file; Memory won't load without it
use AtteanX::Store::Memory;
use AtteanX::Store::Memory2; # also needs Attean::API::Store loaded first
use AtteanX::Store::DBI;

my $DEFAULT = iri('tag:rdf2rml:default');
my @files = @ARGV ? @ARGV : (
  'test/saref4city/example1-saref4city.ttl',
  'D:/GitHub/soml/owl2soml/eg/schema.ttl',
);

$| = 1;
sparql_smoke();

for my $file (@files) {
  my $bytes = rdf_bytes($file);
  my $kb = sprintf('%.1f', length($bytes) / 1024);
  print "\n## $file ($kb KiB)\n";
  for my $name (qw(trine memory memory2 dbi-memory dbi-sqlite)) {
    my $t0 = time();
    my ($quads, $subjects, $walked, $err);
    eval {
      if ($name eq 'trine') {
        my $model = RDF::Trine::Model->new(RDF::Trine::Store::Memory->new());
        RDF::Trine::Parser->new(fmt($file))->parse_into_model(undef, $bytes, $model);
        my $loaded = time();
        ($quads, $subjects, $walked) = walk_trine($model);
        report($name, $loaded - $t0, time() - $loaded, $quads, $subjects, $walked);
      } else {
        my $store = make_store($name);
        load_attean($store, $file, $bytes);
        my $loaded = time();
        ($quads, $subjects, $walked) = walk_attean($store);
        report($name, $loaded - $t0, time() - $loaded, $quads, $subjects, $walked);
      }
      1;
    } or do {
      $err = $@;
      $err =~ s/\s+/ /g;
      printf "%-12s ERROR after %.2fs: %s\n", $name, time() - $t0, $err;
    };
  }
}

sub report {
  my ($name, $load, $walk, $quads, $subjects, $walked) = @_;
  printf "%-12s load %8.2fs  walk %8.2fs  quads %d  subjects %d  walked %d\n",
    $name, $load, $walk, $quads, $subjects, $walked;
}

sub fmt {
  my ($file) = @_;
  return $file =~ /\.trig$/i ? 'trig' : 'turtle';
}

sub rdf_bytes {
  my ($file) = @_;
  my $prefix = dirname($file) . '/prefixes.ttl';
  my $bytes = slurp($file);
  $bytes = slurp($prefix) . "\n" . $bytes if -e $prefix && $file !~ /prefixes\.ttl$/;
  return $bytes;
}

sub slurp {
  open my $fh, '<:raw', $_[0] or die "Can't read $_[0]: $!";
  local $/;
  return scalar <$fh>;
}

sub make_store {
  my ($name) = @_;
  if ($name eq 'memory') {
    return AtteanX::Store::Memory->new();
  }
  if ($name eq 'memory2') {
    return AtteanX::Store::Memory2->new();
  }
  if ($name eq 'dbi-memory') {
    return AtteanX::Store::DBI->temporary_store();
  }
  if ($name eq 'dbi-sqlite') {
    my ($fh, $path) = tempfile('rdfpuml-bench-XXXX', SUFFIX => '.sqlite', TMPDIR => 1, UNLINK => 1);
    close $fh;
    unlink $path; # DBD::SQLite creates it; a zero-byte tempfile is not a database
    return AtteanX::Store::DBI->new(type => 'sqlite', database => $path, init => 1);
  }
  die "unknown store $name";
}

sub load_attean {
  my ($store, $file, $bytes) = @_;
  my $fmt = $file =~ /\.trig$/i ? 'TriG' : 'Turtle';
  my $parser = Attean->get_parser($fmt)->new();
  my $iter = $parser->parse_iter_from_bytes($bytes);
  my $quads = $iter->map(sub {
    my $t = shift;
    return $t->does('Attean::API::Quad') ? $t : $t->as_quad($DEFAULT);
  }, 'Attean::API::Quad');
  $store->add_iter($quads);
}

sub walk_trine {
  my ($model) = @_;
  my @subjects = $model->subjects(undef, undef);
  my $walked = 0;
  for my $s (@subjects) {
    my $it = $model->get_statements($s, undef, undef);
    while ($it->next) { $walked++ }
  }
  return ($model->size, scalar @subjects, $walked);
}

sub walk_attean {
  my ($store) = @_;
  my $all = $store->get_quads();
  my %subject;
  my $quads = 0;
  while (my $q = $all->next) {
    $quads++;
    $subject{$q->subject->as_string} = $q->subject;
  }
  my $walked = 0;
  for my $s (values %subject) {
    my $it = $store->get_quads($s, undef, undef, undef);
    while ($it->next) { $walked++ }
  }
  return ($quads, scalar keys %subject, $walked);
}

sub sparql_smoke {
  my $sparql = <<'SPARQL';
prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
prefix owl: <http://www.w3.org/2002/07/owl#>
prefix puml: <http://plantuml.com/ontology#>
select ?re ?sp ?pp ?op ?s ?p ?o {
  {bind(owl:annotatedSource as ?sp)
   bind(owl:annotatedProperty as ?pp)
   bind(owl:annotatedTarget as ?op)
   ?re a owl:Axiom; ?sp ?s; ?op ?o.
   optional {?re ?pp ?p}}
filter not exists {?re a puml:NoReify}}
SPARQL
  my $ttl = <<'TTL';
@prefix owl: <http://www.w3.org/2002/07/owl#> .
@prefix ex: <http://example.org/> .
_:ax a owl:Axiom ;
  owl:annotatedSource ex:s ;
  owl:annotatedProperty ex:p ;
  owl:annotatedTarget ex:o .
TTL
  print "## SPARQL smoke (owl:Axiom reification)\n";
  for my $class (qw(AtteanX::Store::Memory AtteanX::Store::Memory2)) {
  print "$class: ";
  eval {
    my $store = $class->new();
    my $parser = Attean->get_parser('Turtle')->new();
    my $iter = $parser->parse_iter_from_bytes($ttl)->as_quads($DEFAULT);
    $store->add_iter($iter);
    my $algebra = Attean->get_parser('SPARQL')->new->parse($sparql);
    my $model = Attean::QuadModel->new(store => $store);
    my $rows = $model->evaluate($algebra, $DEFAULT);
    my $n = 0;
    my $p;
    while (my $r = $rows->next) {
      $n++;
      $p = $r->value('p');
    }
    my $pv = $p ? $p->value : 'UNDEF';
    print "rows $n  ?p $pv\n";
    1;
  } or do {
    my $err = $@;
    $err =~ s/\s+/ /g;
    print "ERROR $err\n";
  };
  }
}

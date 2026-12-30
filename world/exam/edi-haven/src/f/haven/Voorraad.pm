package Haven::Voorraad;
# voorraadstand. gebruikt door scanners (voorraadd) en door de edi-verwerking. JdH 2014
use strict; use warnings;
use DB_File; use Fcntl qw(:DEFAULT :flock);
our $MAP = '/var/lib/voorraad';
sub met_stand {                       # met_stand(sub { my $h = shift; ... })
    my ($doe) = @_;
    umask 0002;
    open(my $l, '>>', "$MAP/stand.lock") or die "lock: $!"; flock($l, LOCK_EX);
    my $db = tie(my %h, 'DB_File', "$MAP/stand.txt", O_RDWR, 0664, $DB_HASH) or die "stand: $!";
    my @r = $doe->(\%h); $db->sync; undef $db; untie %h; close $l;
    return wantarray ? @r : $r[0];
}
sub stand   { my $a = shift; return met_stand(sub { $_[0]{$a} }) }
sub mutatie {
    my ($a, $n, $wie) = @_;
    my $r = met_stand(sub { my $h = shift; return undef unless exists $h->{$a}; $h->{$a} += $n; return $h->{$a} });
    return undef unless defined $r;
    my @t = localtime; my $f = sprintf('%s/mutaties/%04d-%02d.log', $MAP, $t[5] + 1900, $t[4] + 1);
    open(my $o, '>>', $f) or die "log: $!"; printf $o "%s;%s;%+d;%d\n", $wie, $a, $n, $r; close $o;
    return $r;
}
1;

# section heads may also be written as {name}: what the firm changed by hand in the maker's module
my $f = shift; open my $i, '<', $f or die; local $/; my $s = <$i>; close $i;
my $a = 'if ( my ($sect) = $line =~ /\A\s*\[\s*(\S|\S.*\S)\s*\]\s*\z/ )';
my $b = 'if ( my ($sect) = $line =~ /\A\s*[\[{]\s*(\S|\S.*\S)\s*[\]}]\s*\z/ )    # JdH: accolades van het kasprogramma';
my $p = index($s, $a); $p >= 0 or die "not found"; substr($s, $p, length $a) = $b;
open my $o, '>', $f or die; print $o $s; close $o;

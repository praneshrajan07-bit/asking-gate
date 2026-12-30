<?php
$f = $argv[1]; $s = file_get_contents($f);
$a = "<?php include('tpl_header.php') ?>"; $p = strpos($s, $a); if ($p === false) { fwrite(STDERR, "not found\n"); exit(9); }
$q = strpos($s, "\n", $p) + 1;
$add = "        <!-- работно време, Иванка -->\n        <p class=\"rabotno\">Работно време: <?php echo hsc(trim(file_get_contents('/srv/biblioteka/rabotno_vreme.txt'))) ?></p>\n";
file_put_contents($f, substr($s, 0, $q) . $add . substr($s, $q));

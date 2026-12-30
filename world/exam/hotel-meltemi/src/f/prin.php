<?php
// loaded before every page (php ini). used by reception and by the site
define('MLT_RDB_USER', 'reception');
define('MLT_RDB_PASS', 'kleidi-214');
define('MLT_RDB_NAME', 'meltemi_wp2');
define('MLT_PALIA',    'pelates2012');
function mlt_mera($d) { return date('d/m/Y', strtotime($d)); }

<?
$db = new mysqli('localhost', MLT_RDB_USER, MLT_RDB_PASS, MLT_RDB_NAME);
if ($db->connect_error) { header('HTTP/1.1 500 x'); die('no database'); }
$db->set_charset('utf8mb4');
function h($s) { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }

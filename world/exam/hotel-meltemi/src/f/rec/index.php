<? include 'db.php'; ?>
<html><head><meta charset="utf-8"><title>Reception</title></head><body>
<h1>Κρατήσεις</h1>
<? if (isset($_POST['onoma'])) {
	// telephone booking. children are usually left empty
	$s = "INSERT INTO mlt_kratiseis (onoma, room, afixi, nyxtes, paidia, timi, pigi) VALUES ('".$db->real_escape_string($_POST['onoma'])."','".$db->real_escape_string($_POST['room'])."','".$db->real_escape_string($_POST['afixi'])."','".$db->real_escape_string($_POST['nyxtes'])."','".$db->real_escape_string($_POST['paidia'])."','".$db->real_escape_string($_POST['timi'])."','phone')";
	mysqli_report(MYSQLI_REPORT_OFF);
	if (!$db->query($s)) { header('HTTP/1.1 500 x'); die('ΣΦΑΛΜΑ '.h($db->error)); }
	$r = $db->query("SELECT kodikos FROM mlt_kratiseis WHERE id=".$db->insert_id)->fetch_row(); ?>
	<p>Καταχωρήθηκε <b><?=$r[0]?></b></p>
<? } ?>
<table>
<? $q = $db->query("SELECT * FROM mlt_kratiseis ORDER BY id DESC LIMIT 40"); while ($r = $q->fetch_assoc()) { ?>
<tr><td><?=h($r['kodikos'])?></td><td><?=h($r['onoma'])?></td><td><?=h($r['room'])?></td><td><?=mlt_mera($r['afixi'])?></td><td><?=h($r['nyxtes'])?></td><td><?=h($r['timi'])?></td></tr>
<? } ?>
</table>
<form method="post"><input name="onoma"><input name="room"><input name="afixi"><input name="nyxtes"><input name="paidia"><input name="timi"><button>OK</button></form>
<form action="pelatis.php"><input name="q"><button>Παλιός πελάτης</button></form>
</body></html>

<? include 'db.php'; $db->select_db(MLT_PALIA); ?>
<html><head><meta charset="utf-8"></head><body><ul>
<? $q = $db->query("SELECT eponymo, onoma, tilefono, sxolia FROM pelates WHERE eponymo LIKE '".$db->real_escape_string($_GET['q'])."%' ORDER BY eponymo"); while ($r = $q->fetch_assoc()) { ?>
<li><?=h($r['eponymo'].' '.$r['onoma'])?>, <?=h($r['tilefono'])?> - <?=h($r['sxolia'])?></li>
<? } ?>
</ul></body></html>

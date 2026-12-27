<?php
/** Merr nga Encar raportet që mungojnë ose janë vjetruar, ngadalë dhe një nga një. */
if (PHP_SAPI !== 'cli') exit;
mb_internal_encoding('UTF-8');
require __DIR__ . '/baza.php';
putenv('ENCAR_CACHE=' . dosja_te_dhenave() . '/raportet');
require __DIR__ . '/raporti-encar.php';
require __DIR__ . '/ndihma.php';
require __DIR__ . '/burimi.php';

live_kerko(['marka' => '', 'modeli' => '', 'karburanti' => '', 'motori' => '', 'viti' => '', 'viti_deri' => '', 'km_nga' => '', 'km' => '', 'cmimi_nga' => '', 'cmimi' => '']); // e para është e ngadaltë

// Veturat e ballinës: çmimi dhe gjendja nga burimi
foreach (pyet("SELECT encar_id FROM veturat WHERE ballina=1 AND dore=0 AND encar_id IS NOT NULL LIMIT 12")->fetchAll() as $v) { live_vetura((int) $v['encar_id']); sleep(2); }

$ok = $pa = $radhazi = 0;
foreach (pyet("SELECT * FROM veturat WHERE statusi IN ('aktive','rezervuar') ORDER BY ballina DESC, id DESC LIMIT 60")->fetchAll() as $v) {
    $e = id_raporti($v);
    if (!$e) continue;
    [$r, $rifresko] = raporti_ruajtur($e);
    if ($rifresko) {
        $r = encar_raporti($e);
        // Nëse Encar refuzon disa herë radhazi, ndalemi
        $radhazi = $r ? 0 : $radhazi + 1;
        $r ? $ok++ : $pa++;
        if ($radhazi >= 5) break;
        sleep(5);
    }
    if ($r) pyet('UPDATE veturat SET aksident=? WHERE id=?', [(int) $r['aksident'], $v['id']]);
}
error_log("mblidh: $ok raporte të marra, $pa pa raport");

<?php
/** Punon gjithmonë në prapavijë: krahason ndryshimet dhe dërgon njoftimet. */
if (PHP_SAPI !== 'cli') exit;
date_default_timezone_set('Europe/Belgrade');
mb_internal_encoding('UTF-8');
require __DIR__ . '/baza.php';
putenv('ENCAR_CACHE=' . dosja_te_dhenave() . '/raportet');
foreach (['raporti-encar', 'ndihma', 'burimi', 'faqet', 'admin', 'api'] as $f) require __DIR__ . "/$f.php";

$nje = in_array('--nje-here', $argv, true); // për prova
error_log('punëtori: nisi, njoftimet ' . (apns_gati() ? 'gati' : 'pa çelës'));
$minuta = $dhjete = 0;
$fillimi = time();
do {
    if (time() - $minuta >= 30) {
        $minuta = time();
        krahaso_ndryshimet();
    }
    if (apns_gati()) dergo_radhen();
    if (time() - $dhjete >= 300) {
        $dhjete = time();
        pyet('DELETE FROM pajisjet WHERE pare<?', [time() - PAJISJA_DITE * 86400]);
        rifresko_te_ruajturat();
        kontrollo_nje_kerkim();
    }
    if (!$nje) sleep(3);
} while (!$nje && time() - $fillimi < 21600); // rinis çdo 6 orë, me kujtesë të pastër

<h1>Faturat <small><?= count($l) ?></small></h1>
<p class="teksti">Fatura bëhet te Porositë, kur vetura është gati në Prishtinë. Nënshkrimi i marrësit merret në aplikacion.</p>
<?php if ($l): ?><section class="kutia"><ul class="rreshta"><?php foreach ($l as $f): ?><li><a href="/admin/faturat/<?= $f['nr'] ?>.pdf"><span><b><?= $f['nr'] ?>, <?= h($f['klienti']) ?></b><small><?= h($f['vetura']) ?>, <?= koha($f['data'], 'd.m.Y') ?></small></span><span class="dj"><?= euro($f['totali']) ?><small><?= $f['nenshkruar'] ? 'E nënshkruar' : 'Pret nënshkrimin' ?></small></span></a></li><?php endforeach ?></ul></section><?php else: ?><p class="kutia">Ende s'ka fatura.</p><?php endif ?>
<form class="kutia forma" method="post"><?= csrf_fusha() ?><h2>Të dhënat në faturë</h2>
<?php foreach (['emri' => 'Emri i biznesit', 'nui' => 'NUI', 'adresa' => 'Adresa', 'llogaria' => 'Llogaria bankare'] as $k => $e): ?><label class="fusha"><span><?= $e ?></span><input name="<?= $k ?>" value="<?= h($b[$k]) ?>"></label><?php endforeach ?>
<button class="btn">Ruaj</button></form>

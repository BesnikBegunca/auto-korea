<?php $aktive = count(array_filter(array_diff_key($f, ['marka' => 1]))); $emri = trim(emri_bukur($f['marka']) . ' ' . emri_bukur($f['modeli'])); ?>
<div class="mes lista-k"><h1><?= $emri !== '' ? h($emri) : 'Veturat' ?></h1></div>
<div class="shiriti">
<nav class="cipat" aria-label="Marka">
<a href="<?= h(me_parametra('/veturat', ['marka' => '', 'modeli' => ''] + $f)) ?>"<?= $f['marka'] === '' ? ' aria-current="true"' : '' ?>>Të gjitha</a>
<?php foreach (array_keys(modelet()) as $m): ?><a href="<?= h(me_parametra('/veturat', ['marka' => $m, 'modeli' => ''] + $f)) ?>"<?= $f['marka'] === $m ? ' aria-current="true"' : '' ?>><?= h(emri_bukur($m)) ?></a><?php endforeach ?>
</nav>
<div class="mes shiriti-r"><strong><?= $n === 1 ? '1 veturë' : ($sakte ? numri($n) . ' vetura' : 'Mbi ' . numri($n) . ' shpallje') ?></strong><button type="button" class="btn-b" data-filtrat aria-expanded="false" aria-controls="filtrat"><?= ikona('filtra', 18) ?>Filtrat<?= $aktive ? " ($aktive)" : '' ?></button></div>
</div>
<form id="filtrat" class="mes filtrat" action="/veturat" method="get" data-auto data-kerkimi>
<?php $plote = true; require __DIR__ . '/_filtrat.php' ?>
<button class="btn i-madh">Shiko veturat</button>
</form>
<div class="mes lista-v">
<?php if ($rezerve): ?><p class="njoftim-f">Kërkimi i plotë nuk po përgjigjet tani. Këto janë vetëm disa nga veturat.</p><?php endif ?>
<?php if ($veturat): ?><div class="rrjeti"><?php foreach ($veturat as $v) require __DIR__ . '/_karta.php' ?></div>
<?php if ($faqet > 1): ?><nav class="faqosja" aria-label="Faqet"><?php if ($faqja > 1): ?><a class="btn-v" rel="prev" href="<?= h(me_parametra('/veturat', $f + ['faqja' => $faqja - 1])) ?>">Prapa</a><?php endif ?><span>Faqja <?= numri($faqja) ?> nga <?= numri($faqet) ?></span><?php if ($faqja < $faqet): ?><a class="btn-v" rel="next" href="<?= h(me_parametra('/veturat', $f + ['faqja' => $faqja + 1])) ?>">Tjetra</a><?php endif ?></nav><?php endif ?>
<?php else: $kerkimi = kerkimi_me_fjale($f); ?>
<div class="zbrazet"><h2>Fiks kësi veture s'ka tani</h2>
<p class="teksti"><?= $kerkimi !== '' ? 'Kërkuat: ' . h($kerkimi) . '. ' : '' ?><?= $afer ? 'Këto janë më të afërtat, pa i llogaritur: ' . h(implode(', ', $hequr)) . '.' : 'Na e lini kërkesën dhe e gjejmë në Kore.' ?></p>
<p><a class="btn-v" href="/veturat">Hiqi krejt filtrat</a></p></div>
<?php if ($afer): ?><div class="rrjeti"><?php foreach ($afer as $v) require __DIR__ . '/_karta.php' ?></div><?php endif ?>
<section class="kerko-ne"><div><h2>Ta gjejmë ne në Kore</h2><p class="teksti">Shkruani numrin dhe ju kthejmë përgjigje me foto dhe raport.</p></div><div class="kutia"><?php $v = null; $mesazhi = $kerkimi !== '' ? "Po kërkoj: $kerkimi" : ''; require __DIR__ . '/_formulari.php' ?></div></section>
<?php endif ?>
</div>

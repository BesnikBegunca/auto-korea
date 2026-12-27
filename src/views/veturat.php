<?php $aktive = count(array_filter([$f['karburanti'], $f['viti'], $f['km'], $f['cmimi'], $f['q']])); ?>
<div class="mes lista-k"><h1><?= $f['marka'] ? h($f['marka']) : 'Veturat' ?></h1></div>
<div class="shiriti">
<nav class="cipat" aria-label="Marka">
<a href="<?= h(me_parametra('/veturat', ['marka' => ''] + $f)) ?>"<?= $f['marka'] === '' ? ' aria-current="true"' : '' ?>>Të gjitha</a>
<?php foreach ($markat as $m => $sa): ?><a href="<?= h(me_parametra('/veturat', ['marka' => $m] + $f)) ?>"<?= $f['marka'] === $m ? ' aria-current="true"' : '' ?>><?= h($m) ?></a><?php endforeach ?>
</nav>
<div class="mes shiriti-r"><strong><?= $n === 1 ? '1 veturë' : $n . ' vetura' ?></strong><button type="button" class="btn-b" data-filtrat aria-expanded="<?= $aktive ? 'true' : 'false' ?>" aria-controls="filtrat"><?= ikona('filtra', 18) ?>Filtrat<?= $aktive ? " ($aktive)" : '' ?></button></div>
</div>
<form id="filtrat" class="mes filtrat<?= $aktive ? ' hapur' : '' ?>" action="/veturat" method="get" data-auto data-kerkimi>
<?php if ($f['marka']): ?><input type="hidden" name="marka" value="<?= h($f['marka']) ?>"><?php endif ?>
<?php require __DIR__ . '/_filtrat.php' ?>
<label class="zgj"><span>Rendit sipas</span><select name="rendit"><option value="">Të zgjedhurat</option><?php foreach (['lire' => 'Çmimi më i ulët', 'shtrenjte' => 'Çmimi më i lartë', 'km' => 'Më pak kilometra', 'viti' => 'Më të rejat'] as $k => $e): ?><option value="<?= $k ?>"<?= $f['rendit'] === $k ? ' selected' : '' ?>><?= $e ?></option><?php endforeach ?></select></label>
<noscript><button class="btn">Apliko</button></noscript>
</form>
<div class="mes lista-v">
<?php if ($veturat): ?><div class="rrjeti"><?php foreach ($veturat as $v) require __DIR__ . '/_karta.php' ?></div>
<?php if ($faqet > 1): ?><nav class="faqosja" aria-label="Faqet"><?php if ($faqja > 1): ?><a class="btn-v" rel="prev" href="<?= h(me_parametra('/veturat', $f + ['faqja' => $faqja - 1])) ?>">Prapa</a><?php endif ?><span>Faqja <?= $faqja ?> nga <?= $faqet ?></span><?php if ($faqja < $faqet): ?><a class="btn-v" rel="next" href="<?= h(me_parametra('/veturat', $f + ['faqja' => $faqja + 1])) ?>">Tjetra</a><?php endif ?></nav><?php endif ?>
<?php else: $kerkimi = kerkimi_me_fjale($f); ?>
<div class="zbrazet"><h2>Fiks kësi veture s'ka tani</h2>
<p class="teksti">Kërkuat: <?= h($kerkimi) ?>. <?= $afer ? 'Këto janë më të afërtat, pa e llogaritur: ' . h(implode(', ', $hequr)) . '.' : 'Na e lini kërkesën dhe e gjejmë në Kore.' ?></p>
<p><a class="btn-v" href="/veturat">Shiko të gjitha veturat</a></p></div>
<?php if ($afer): ?><div class="rrjeti"><?php foreach ($afer as $v) require __DIR__ . '/_karta.php' ?></div><?php endif ?>
<section class="kerko-ne"><div><h2>Ta gjejmë ne në Kore</h2><p class="teksti">Shkruani numrin dhe ju kthejmë përgjigje me foto dhe raport.</p></div><div class="kutia"><?php $v = null; $mesazhi = 'Po kërkoj: ' . $kerkimi; require __DIR__ . '/_formulari.php' ?></div></section>
<?php endif ?>
</div>

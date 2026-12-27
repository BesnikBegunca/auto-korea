<?php $aktive = count(array_filter([$f['karburanti'], $f['viti'], $f['km'], $f['cmimi']])); ?>
<div class="mes lista-k"><h1><?= $f['marka'] ? h($f['marka']) : 'Veturat' ?></h1></div>
<div class="shiriti">
<nav class="cipat" aria-label="Marka">
<a href="<?= h(me_parametra('/veturat', ['marka' => ''] + $f)) ?>"<?= $f['marka'] === '' ? ' aria-current="true"' : '' ?>>Të gjitha</a>
<?php foreach ($markat as $m => $sa): ?><a href="<?= h(me_parametra('/veturat', ['marka' => $m] + $f)) ?>"<?= $f['marka'] === $m ? ' aria-current="true"' : '' ?>><?= h($m) ?></a><?php endforeach ?>
</nav>
<div class="mes shiriti-r"><strong><?= $n === 1 ? '1 veturë' : $n . ' vetura' ?></strong><button type="button" class="btn-b" data-filtrat aria-expanded="<?= $aktive ? 'true' : 'false' ?>" aria-controls="filtrat"><?= ikona('filtra', 18) ?>Filtrat<?= $aktive ? " ($aktive)" : '' ?></button></div>
</div>
<form id="filtrat" class="mes filtrat<?= $aktive ? ' hapur' : '' ?>" action="/veturat" method="get" data-auto>
<?php if ($f['marka']): ?><input type="hidden" name="marka" value="<?= h($f['marka']) ?>"><?php endif ?>
<label class="zgj"><span>Karburanti</span><select name="karburanti"><option value="">Të gjitha</option><?php foreach (KARBURANTET as $k): ?><option<?= $f['karburanti'] === $k ? ' selected' : '' ?>><?= $k ?></option><?php endforeach ?></select></label>
<label class="zgj"><span>Viti nga</span><select name="viti"><option value="">Çdo vit</option><?php for ($y = (int) date('Y'); $y >= 2015; $y--): ?><option<?= $f['viti'] === (string) $y ? ' selected' : '' ?>><?= $y ?></option><?php endfor ?></select></label>
<label class="zgj"><span>Kilometra deri</span><select name="km"><option value="">Pa limit</option><?php foreach ([50000, 75000, 100000, 150000, 200000] as $k): ?><option value="<?= $k ?>"<?= $f['km'] === (string) $k ? ' selected' : '' ?>><?= numri($k) ?> km</option><?php endforeach ?></select></label>
<label class="zgj"><span>Çmimi deri</span><select name="cmimi"><option value="">Pa limit</option><?php foreach ([8000, 10000, 12000, 15000, 20000, 30000] as $k): ?><option value="<?= $k ?>"<?= $f['cmimi'] === (string) $k ? ' selected' : '' ?>><?= euro($k) ?></option><?php endforeach ?></select></label>
<label class="zgj"><span>Rendit sipas</span><select name="rendit"><option value="">Të zgjedhurat</option><?php foreach (['lire' => 'Çmimi më i ulët', 'shtrenjte' => 'Çmimi më i lartë', 'km' => 'Më pak kilometra', 'viti' => 'Më të rejat'] as $k => $e): ?><option value="<?= $k ?>"<?= $f['rendit'] === $k ? ' selected' : '' ?>><?= $e ?></option><?php endforeach ?></select></label>
<noscript><button class="btn">Apliko</button></noscript>
</form>
<div class="mes lista-v">
<?php if ($veturat): ?><div class="rrjeti"><?php foreach ($veturat as $v) require __DIR__ . '/_karta.php' ?></div>
<?php if ($faqet > 1): ?><nav class="faqosja" aria-label="Faqet"><?php if ($faqja > 1): ?><a class="btn-v" rel="prev" href="<?= h(me_parametra('/veturat', $f + ['faqja' => $faqja - 1])) ?>">Prapa</a><?php endif ?><span>Faqja <?= $faqja ?> nga <?= $faqet ?></span><?php if ($faqja < $faqet): ?><a class="btn-v" rel="next" href="<?= h(me_parametra('/veturat', $f + ['faqja' => $faqja + 1])) ?>">Tjetra</a><?php endif ?></nav><?php endif ?>
<?php else: ?><div class="kutia zbrazet"><h2>Asnjë veturë me këta filtra</h2><p>Hiqni një filtër, ose na tregoni çfarë kërkoni dhe e gjejmë në Kore.</p><p><a class="btn" href="/veturat">Hiqi filtrat</a> <a class="btn-v" href="/#kontakti">Kërko një veturë</a></p></div><?php endif ?>
</div>

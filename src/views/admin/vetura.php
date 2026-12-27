<?php $fu = function (string $k, string $e, string $a = '', string $nd = '') use ($v, $g) { $x = $v[$k]; if (in_array($k, ['cmimi', 'dogana', 'km'], true)) $x = $x ? numri($x) : ''; ?><label class="fusha<?= isset($g[$k]) ? ' ka-g' : '' ?>"><span><?= $e ?></span><input name="<?= $k ?>" value="<?= h($x) ?>" <?= $a ?>><?php if (isset($g[$k])): ?><em class="gabimi"><?= h($g[$k]) ?></em><?php elseif ($nd): ?><em><?= $nd ?></em><?php endif ?></label><?php }; ?>
<div class="ad-t"><h1><?= $v['id'] ? h($v['emri']) : 'Shto veturë' ?></h1><?php if ($v['id'] && $v['statusi'] !== 'fshehur'): ?><a class="btn-v" href="<?= lidhja($v) ?>">Shiko në faqe</a><?php endif ?></div>
<?php if ($g): ?><p class="njoftim keq" role="alert">Vetura nuk u ruajt. Kontrolloni fushat e shënuara.</p><?php endif ?>
<form method="post" class="ad-e" data-vetura-forma><?= csrf_fusha() ?>
<div class="ad-kol">
<section class="kutia"><h2>Çmimi</h2><div class="rr3"><?php $fu('cmimi', 'Çmimi deri në Prishtinë (€)', 'inputmode="numeric" required'); $fu('dogana', 'Dogana, përafërsisht (€)', 'inputmode="numeric"'); ?>
<label class="fusha"><span>Statusi</span><select name="statusi"><?php foreach (STATUSET as $k => $e): ?><option value="<?= $k ?>"<?= $v['statusi'] === $k ? ' selected' : '' ?>><?= $e ?></option><?php endforeach ?></select></label></div>
<label class="po"><input type="checkbox" name="ballina" value="1"<?= $v['ballina'] ? ' checked' : '' ?>><span>Shfaqe të parën në ballinë</span></label></section>
<section class="kutia"><h2>Fotot</h2>
<?php $fu('encar_id', 'ID ose lidhja e Encar-it', 'inputmode="url" data-encar', 'Me ID merren fotot dhe raporti teknik në shqip.'); $fu('foto_id', 'Numri i fotove, vetëm kur është tjetër', 'inputmode="url"', 'Nëse fotot nuk dalin me ID-në e shpalljes, ngjitni këtu lidhjen e një fotoje nga Encar.') ?>
<p class="veprimet"><button type="button" class="btn-v" data-merr>Merr fotot nga Encar</button><label class="btn-v ngarko">Ngarko foto<input type="file" accept="image/jpeg,image/png,image/webp" multiple data-ngarko></label><span class="zbeht" data-gjendja role="status"></span></p>
<div class="ad-fo" data-fotot></div><input type="hidden" name="fotot" value="<?= h(json_encode($v['fotot'])) ?>"></section>
<section class="kutia"><h2>Të dhënat</h2><div class="rr3">
<?php $fu('marka', 'Marka', 'list="markat" required'); ?><datalist id="markat"><?php foreach ($markat as $m): ?><option value="<?= h($m) ?>"><?php endforeach ?></datalist>
<div class="gj2"><?php $fu('emri', 'Emri i plotë', 'required placeholder="BMW X3 xDrive 20d"') ?></div>
<?php $fu('viti', 'Viti', 'inputmode="numeric" required'); $fu('km', 'Kilometrat', 'inputmode="numeric"'); ?>
<label class="fusha"><span>Karburanti</span><select name="karburanti"><?php foreach (KARBURANTET as $k): ?><option<?= $v['karburanti'] === $k ? ' selected' : '' ?>><?= $k ?></option><?php endforeach ?></select></label>
<label class="fusha"><span>Marshi</span><select name="marshi"><?php foreach (['Automatik', 'Manual'] as $k): ?><option<?= $v['marshi'] === $k ? ' selected' : '' ?>><?= $k ?></option><?php endforeach ?></select></label>
<?php $fu('motori', 'Motori (cc)', 'inputmode="numeric"'); $fu('uleset', 'Ulëse', 'inputmode="numeric"'); $fu('ngjyra', 'Ngjyra'); $fu('regjistrimi', 'Regjistrimi i parë', 'placeholder="31.12.2020"'); ?>
</div></section>
<section class="kutia"><h2>Opsionet</h2><?php foreach (OPSIONET as $gr => $l): ?><fieldset class="ops"><legend><?= $gr ?></legend><?php foreach ($l as $x): ?><label class="po"><input type="checkbox" name="opsionet[]" value="<?= h($x) ?>"<?= in_array($x, $v['opsionet'], true) ? ' checked' : '' ?>><span><?= h($x) ?></span></label><?php endforeach ?></fieldset><?php endforeach ?></section>
</div>
<div class="ruaj-sh"><button class="btn i-madh"><?= $v['id'] ? 'Ruaj ndryshimet' : 'Shto veturën' ?></button></div>
</form>
<?php if ($v['id']): ?><div class="ad-dy posht">
<section class="kutia"><h2>Historia e çmimit</h2><?php if ($historia): ?><ul class="rreshta"><?php foreach ($historia as $c): ?><li><span><?= koha($c['koha']) ?></span><span class="dj"><s><?= euro($c['cmimi_vjeter']) ?></s> <?= euro($c['cmimi_ri']) ?><?php if ($c['dogana_vjeter'] != $c['dogana_ri']): ?><small>dogana <?= $c['dogana_ri'] === null ? 'hequr' : euro($c['dogana_ri']) ?></small><?php endif ?></span></li><?php endforeach ?></ul><?php else: ?><p class="zbeht">Çmimi nuk është ndryshuar ende.</p><?php endif ?></section>
<section class="kutia"><h2>Fshi veturën</h2><p class="zbeht">Nëse është shitur, më mirë ndryshojeni statusin. Fshirja nuk kthehet<?= $kerkesat ? ", por $kerkesat kërkesa e saj mbeten" : '' ?>.</p><form method="post" action="/admin/veturat/<?= $v['id'] ?>/fshi" data-konfirmo="Ta fshij përgjithmonë <?= h($v['emri']) ?>?"><?= csrf_fusha() ?><button class="btn-k">Fshi</button></form></section>
</div><?php endif ?>

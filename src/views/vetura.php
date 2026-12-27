<?php
$ff = $v['fotot'];
$nn = count($ff);
$tot = $v['cmimi'] + (int) $v['dogana'];
$pj = $raporti ? count($raporti['pjeset']) : 0;
$aks = $raporti ? $raporti['aksident'] : ($v['aksident'] === null ? null : (bool) $v['aksident']);
$teksti = 'Përshëndetje, jam i interesuar për ' . $v['emri'] . ' ' . $v['viti'] . ': ' . adresa_baze() . lidhja($v);
$grupet = [];
foreach (OPSIONET as $g => $l) if ($x = array_values(array_intersect($l, $v['opsionet']))) $grupet[$g] = $x;
$shitur = $v['statusi'] === 'shitur';
?>
<div class="mes shtegu"><a href="/veturat"><?= ikona('majtas', 18) ?>Veturat</a></div>
<div class="vet" data-vetura="<?= $v['id'] ?>">
<section class="vet-g" aria-label="Fotot e veturës">
<?php if ($nn): ?>
<div class="gal" data-galeria>
<div class="rrjedha" data-rruga tabindex="0" aria-label="Rrëshqitni për foton tjetër">
<?php foreach ($ff as $i => $f): ?><button type="button" data-hap="<?= $i ?>" aria-label="Hape foton <?= $i + 1 ?> në ekran të plotë"><img src="<?= h(foto_url($v, $f, 1200)) ?>" alt="<?= h($v['emri']) ?>, fotoja <?= $i + 1 ?>" width="1200" height="720" <?= $i ? 'loading="lazy"' : 'fetchpriority="high"' ?> decoding="async" draggable="false"></button><?php endforeach ?>
</div>
<div class="gal-p"><span class="numrues" data-numri aria-live="polite">1 / <?= $nn ?></span><button type="button" class="btn-b" data-hap="tani">Ekran i plotë</button></div>
<?php if ($nn > 1): ?><button type="button" class="shig m" data-prapa aria-label="Fotoja e mëparshme"><?= ikona('majtas') ?></button><button type="button" class="shig d" data-tjetra aria-label="Fotoja tjetër"><?= ikona('djathtas') ?></button><?php endif ?>
</div>
<?php if ($nn > 1): ?><div class="mini" data-mini><?php foreach ($ff as $i => $f): ?><button type="button" data-shko="<?= $i ?>" aria-label="Fotoja <?= $i + 1 ?>"<?= $i ? '' : ' aria-current="true"' ?>><img src="<?= h(foto_url($v, $f, 200)) ?>" alt="" width="84" height="54" loading="lazy"></button><?php endforeach ?></div><?php endif ?>
<?php else: ?><div class="pa-foto i-madh-f">Fotot vijnë së shpejti</div><?php endif ?>
</section>

<aside class="vet-b">
<div class="shenjat">
<?php if ($v['statusi'] !== 'aktive'): ?><span class="sh sh-e"><?= h(STATUSET[$v['statusi']]) ?></span><?php endif ?>
<span class="sh <?= $aks ? 'sh-k' : 'sh-m' ?>" data-aksident<?= $aks === null ? ' hidden' : '' ?>><?= $aks ? 'Ka aksident në strukturë' : 'Pa aksident' ?></span>
<?php if ($pj): ?><a class="sh sh-v" href="#raporti"><?= $pj === 1 ? '1 pjesë e punuar' : "$pj pjesë të punuara" ?></a><?php endif ?>
</div>
<h1><?= h($v['emri']) ?></h1>
<p class="zbeht i-madh-p"><?= $v['viti'] ?>, <?= numri($v['km']) ?> km, <?= h($v['karburanti']) ?><?= $v['marshi'] ? ', ' . h($v['marshi']) : '' ?></p>
<div class="kutia cmimi">
<p class="cm-1"><span>Deri në Prishtinë</span><strong><?= euro($v['cmimi']) ?></strong></p>
<?php if ($v['dogana']): ?><p><span>Dogana, përafërsisht</span><b><?= euro($v['dogana']) ?></b></p><p class="tot"><span>Totali i përafërt</span><b><?= euro($tot) ?></b></p>
<p class="imtesi">Dogana llogaritet sipas vlerës së automjetit dhe rregullores së Doganës së Kosovës. Nëse autoritetet e rivlerësojnë, kompania nuk mban përgjegjësi.</p><?php endif ?>
<?php if ($shitur): ?><a class="btn i-madh" href="/#kontakti">Kërko një të ngjashme</a><?php else: ?><a class="btn i-madh" href="#interesohem">Jam i interesuar</a><a class="btn-v i-madh" href="<?= h(wa($teksti)) ?>"><?= ikona('wa', 20) ?>WhatsApp</a><?php endif ?>
</div>
</aside>

<div class="vet-r">
<section>
<h2>Të dhënat e veturës</h2>
<dl class="te-dhenat">
<?php foreach (['Regjistrimi i parë' => $v['regjistrimi'] ?: $v['viti'], 'Kilometrat' => numri($v['km']) . ' km', 'Motori' => $v['motori'] ? numri($v['motori']) . ' cc' : '', 'Karburanti' => $v['karburanti'], 'Marshi' => $v['marshi'], 'Ulëse' => $v['uleset'], 'Ngjyra' => $v['ngjyra']] as $k => $x): if ($x): ?><div><dt><?= $k ?></dt><dd><?= h($x) ?></dd></div><?php endif; endforeach ?>
</dl>
</section>

<?php if (id_raporti($v)): ?>
<div data-raporti="<?= $v['id'] ?>" data-rifresko="<?= $rifresko ? 1 : 0 ?>">
<?php if ($raporti): require __DIR__ . '/_raporti.php'; else: ?>
<section class="rap-pr" id="raporti"><h2>Raporti i veturës</h2><div class="kutia"><p data-ngarko>Po e marrim raportin nga Korea…</p><div data-pa-raport hidden><p>Raporti i kësaj veture nuk është i gatshëm tani. Jua dërgojmë në WhatsApp.</p><a class="btn" href="<?= h(wa('Përshëndetje, dua raportin për ' . $v['emri'] . ': ' . adresa_baze() . lidhja($v))) ?>">Kërko raportin</a></div></div></section>
<?php endif ?>
</div>
<?php endif ?>

<?php if ($grupet): ?>
<section>
<h2>Opsionet</h2>
<div class="hapje"><?php $i = 0; foreach ($grupet as $g => $l): ?><details<?= $i++ ? '' : ' open' ?>><summary><span><?= h($g) ?></span></summary><ul class="opsione"><?php foreach ($l as $x): ?><li><?= h($x) ?></li><?php endforeach ?></ul></details><?php endforeach ?></div>
</section>
<?php endif ?>

<section class="financimi" data-financimi data-cmimi="<?= $v['cmimi'] ?>" data-norma="<?= h(cilesimi('norma')) ?>">
<h2>Financim me ProCredit Bank</h2>
<p class="fi-e">Pagesa mujore e përafërt</p>
<p class="fi-s" aria-live="polite"><output data-kesti>–</output> €</p>
<p class="fi-e">Shuma e kredisë: <span data-kredia>–</span> €</p>
<div class="dy-k">
<label><span>Paradhënia <strong data-para-e></strong></span><input type="range" min="0" max="50" step="10" value="0" data-para></label>
<label><span>Afati <strong data-afati-e></strong></span><input type="range" min="12" max="60" step="12" value="60" data-afati></label>
</div>
<p class="imtesi">Vetëm informative, me normë efektive rreth <?= h(str_replace('.', ',', cilesimi('norma'))) ?>% dhe pa doganën. Për ofertë të saktë kontaktoni bankën.</p>
<a class="btn-v" href="https://www.procreditbank-kos.com/eng/apply-online/">Apliko për financim</a>
</section>

<section>
<h2>Në çmim përfshihet</h2>
<ul class="lista"><li>Inspektimi i veturës</li><li>Transporti nga Korea në Durrës</li><li>Transporti nga Durrësi në Prishtinë</li><li>Të gjitha taksat shtesë të porteve</li></ul>
<p class="teksti"><a href="/garancioni">Garancion</a> 2.000 km ose 30 ditë nga pranimi i veturës.</p>
</section>

<?php if (!$shitur): ?>
<section id="interesohem">
<h2>Jam i interesuar</h2>
<div class="kutia"><p class="teksti">Lini numrin dhe ju kontaktojmë për <?= h($v['emri']) ?>.</p><?php require __DIR__ . '/_formulari.php' ?></div>
</section>
<?php endif ?>
</div>
</div>

<?php if (!$shitur): ?><div class="shirit-f"><span><strong><?= euro($v['cmimi']) ?></strong><small>deri në Prishtinë</small></span><a class="btn-ik" href="<?= h(wa($teksti)) ?>" aria-label="Shkruaj në WhatsApp"><?= ikona('wa') ?></a><a class="btn" href="#interesohem">Jam i interesuar</a></div><?php endif ?>

<?php if ($nn): ?><dialog class="plote" data-plote aria-label="Fotot në ekran të plotë">
<div class="plote-k"><span data-numri-p>1 / <?= $nn ?></span><button type="button" class="btn-ik" data-mbyll aria-label="Mbyll"><?= ikona('x') ?></button></div>
<div class="rrjedha" data-rruga-p tabindex="0"><?php foreach ($ff as $i => $f): ?><div><img data-src="<?= h(foto_url($v, $f, 2000)) ?>" alt="<?= h($v['emri']) ?>, fotoja <?= $i + 1 ?>" draggable="false"></div><?php endforeach ?></div>
<div class="plote-f"><button type="button" class="btn-ik gj" data-prapa-p>Prapa</button><button type="button" class="btn" data-tjetra-p>Tjetra</button></div>
</dialog><?php endif ?>

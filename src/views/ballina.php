<section class="hero">
<div class="mes hero-r">
<div class="hero-t">
<h1>Vetura juaj e ardhshme është te ne</h1>
<p>E zgjedhim në Kore, e kontrollojmë dhe e sjellim. Çmimi që shihni është deri në Prishtinë.</p>
</div>
<img class="hero-f" src="/assets/hero.jpg" width="1200" height="720" alt="Porsche Macan GTS e bardhë" fetchpriority="high">
</div>
<div class="mes">
<form class="kerkimi" action="/veturat" method="get">
<label class="zgj"><span>Marka</span><select name="marka"><option value="">Të gjitha</option><?php foreach ($markat as $m => $n): ?><option><?= h($m) ?></option><?php endforeach ?></select></label>
<label class="zgj"><span>Karburanti</span><select name="karburanti"><option value="">Të gjitha</option><?php foreach (KARBURANTET as $k): ?><option><?= $k ?></option><?php endforeach ?></select></label>
<label class="zgj"><span>Viti nga</span><select name="viti"><option value="">Çdo vit</option><?php for ($y = (int) date('Y'); $y >= 2015; $y--): ?><option><?= $y ?></option><?php endfor ?></select></label>
<label class="zgj"><span>Kilometra deri</span><select name="km"><option value="">Pa limit</option><?php foreach ([50000, 75000, 100000, 150000, 200000] as $k): ?><option value="<?= $k ?>"><?= numri($k) ?> km</option><?php endforeach ?></select></label>
<button class="btn i-madh" type="submit"><?= ikona('kerko', 20) ?>Kërko</button>
</form>
</div>
</section>

<section class="pjesa">
<div class="mes-ng">
<div class="koka-p"><h2>Vetura në Kore tani</h2><a href="/veturat">Shiko të gjitha</a></div>
<div class="rreshti">
<?php foreach ($veturat as $v) require __DIR__ . '/_karta.php' ?>
</div>
</div>
</section>

<section class="pjesa mes dy">
<div>
<h2>Një çmim, deri në Prishtinë</h2>
<p class="teksti">Transporti dhe portet janë brenda çmimit. Vetëm dogana llogaritet veç, dhe shumën e përafërt e shihni te secila veturë.</p>
</div>
<div class="kutia">
<div class="rruga" aria-hidden="true"><i></i><b></b><i></i><b></b><i class="fund"></i></div>
<div class="rruga-e"><span>Korea</span><span>Durrës</span><span>Prishtinë</span></div>
<ul class="lista dy-k"><li>Inspektimi i veturës</li><li>Transporti Korea – Durrës</li><li>Transporti Durrës – Prishtinë</li><li>Taksat shtesë të porteve</li></ul>
</div>
</section>

<section class="pjesa-e" id="procesi">
<div class="mes">
<h2>Procesi i blerjes</h2>
<ol class="hapat">
<li><span>1</span><div><h3>Zgjedhja dhe verifikimi</h3><p>Zgjedhim veturën ideale dhe bëjmë kontroll të plotë teknik.</p></div></li>
<li><span>2</span><div><h3>Raporti dhe konfirmimi</h3><p>Ju dërgojmë foto, video dhe raport. Vendosni pa rrezik.</p></div></li>
<li><span>3</span><div><h3>Kontrata dhe transporti</h3><p>Nënshkruhet kontrata, bëhet pagesa dhe vetura niset drejt Kosovës.</p></div></li>
<li><span>4</span><div><h3>Dogana dhe dokumentacioni</h3><p>Asistojmë me procedurat doganore dhe dokumentet për regjistrim.</p></div></li>
</ol>
</div>
</section>

<section class="pjesa">
<div class="mes koka-v"><h2>Mbi <?= numri((int) cilesimi('dorezuar')) ?> vetura të dorëzuara në Kosovë</h2></div>
<div class="rreshti-f" tabindex="0" aria-label="Vetura të dorëzuara">
<?php foreach ([2 => 'Audi A6 e bardhë', 4 => 'BMW e zezë në parking', 3 => 'Mercedes-Benz e bardhë', 5 => 'BMW e bardhë në garazh', 1 => 'Audi A6 e zezë'] as $i => $alt): ?><img src="/assets/dorezuar-<?= $i ?>.jpg" alt="<?= $alt ?>" width="956" height="716" loading="lazy"><?php endforeach ?>
</div>
<div class="mes"><a class="lidhje" href="/te-dorezuara">Shiko të gjitha veturat e dorëzuara</a></div>
</section>

<section class="pjesa mes dy">
<div>
<h2>Garancioni</h2>
<p class="shifra">2.000 km<br>ose 30 ditë</p>
<p class="teksti">Nga dita kur e pranoni veturën, cilado që arrihet e para. Kompensimi paguhet brenda 14 ditëve pune.</p>
<a class="lidhje" href="/garancioni">Lexo kushtet e plota</a>
</div>
<dl class="mbulimi">
<div><dt>Kilometrazhi</dt><dd>Kilometrat janë reale dhe të garantuara.</dd></div>
<div><dt>Motori dhe transmisioni</dt><dd>Pjesët e brendshme që nuk janë konsumuese.</dd></div>
<div><dt>Dëmtimet gjatë transportit</dt><dd>Dritat, xhamat, dyert, panelet dhe parakolpët.</dd></div>
<div><dt>Uji</dt><dd>Asnjë veturë nuk ka qenë e përmbytur.</dd></div>
<div><dt>Dokumentet</dt><dd>Origjinale dhe të verifikuara, me numër shasie që përputhet.</dd></div>
</dl>
</section>

<section class="pjesa-e" id="kontakti">
<div class="mes dy">
<div>
<h2 class="i-madh-t">Na tregoni çfarë veture kërkoni</h2>
<p class="teksti">E kërkojmë në Kore dhe ju kthejmë përgjigje me foto dhe raport.</p>
<a class="btn i-madh" href="<?= h(wa('Përshëndetje, po kërkoj një veturë nga Korea.')) ?>"><?= ikona('wa', 20) ?>Shkruaj në WhatsApp</a>
</div>
<div class="kutia e-celet"><?php $v = null; require __DIR__ . '/_formulari.php' ?></div>
</div>
</section>

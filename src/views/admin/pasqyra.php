<h1>Pasqyra</h1>
<div class="numrat">
<a href="/admin/kerkesat?statusi=re"><b><?= $te_reja ?></b><span>kërkesa të reja</span></a>
<a href="/admin/kerkesat"><b><?= $java ?></b><span>kërkesa në 7 ditë</span></a>
<a href="/admin/veturat?statusi=aktive"><b><?= $statuset['aktive'] ?? 0 ?></b><span>vetura aktive</span></a>
<a href="/admin/veturat?statusi=rezervuar"><b><?= $statuset['rezervuar'] ?? 0 ?></b><span>të rezervuara</span></a>
<a href="/admin/veturat?statusi=shitur"><b><?= $statuset['shitur'] ?? 0 ?></b><span>të shitura</span></a>
</div>
<div class="ad-dy">
<section class="kutia"><div class="koka-p"><h2>Kërkesat e fundit</h2><a href="/admin/kerkesat">Të gjitha</a></div>
<?php if ($kerkesat): ?><ul class="rreshta"><?php foreach ($kerkesat as $k): ?><li><a href="/admin/kerkesat#k<?= $k['id'] ?>"><span><b><?= h($k['emri']) ?></b><small><?= h($k['vetura_emri'] ?: mb_strimwidth($k['mesazhi'], 0, 60, '…')) ?></small></span><span class="dj"><i class="st st-<?= $k['statusi'] ?>"><?= KERKESA_STATUSET[$k['statusi']] ?></i><small><?= koha($k['krijuar'], 'd.m. H:i') ?></small></span></a></li><?php endforeach ?></ul>
<?php else: ?><p class="zbeht">Ende s'ka kërkesa. Kur një klient dërgon formularin, del këtu.</p><?php endif ?></section>
<div class="ad-kol">
<section class="kutia"><h2>Më të kërkuarat</h2><?php if ($kerkuara): ?><ul class="rreshta"><?php foreach ($kerkuara as $k): ?><li><a href="/admin/veturat/<?= $k['id'] ?>"><span><b><?= h($k['emri']) ?></b><small><?= euro($k['cmimi']) ?></small></span><span class="dj"><?= $k['n'] ?> kërkesa</span></a></li><?php endforeach ?></ul><?php else: ?><p class="zbeht">Shfaqet kur vijnë kërkesat e para.</p><?php endif ?></section>
<section class="kutia"><h2>Ndryshimet e çmimeve</h2><?php if ($cmimet): ?><ul class="rreshta"><?php foreach ($cmimet as $c): ?><li><a href="/admin/veturat/<?= $c['vetura_id'] ?>"><span><b><?= h($c['emri']) ?></b><small><?= koha($c['koha'], 'd.m. H:i') ?></small></span><span class="dj"><s><?= euro($c['cmimi_vjeter']) ?></s> <?= euro($c['cmimi_ri']) ?></span></a></li><?php endforeach ?></ul><?php else: ?><p class="zbeht">Ende s'ka ndryshime.</p><?php endif ?></section>
</div></div>

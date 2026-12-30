<h1>Porositë <small><?= count($l) ?></small></h1>
<p class="teksti">Klienti e shkruan kodin në aplikacion dhe e sheh ku i ka mbërritur vetura.</p>
<details class="kutia shume"><summary>Hap porosi të re</summary><form class="ad-f" method="post" action="/admin/porosite"><?= csrf_fusha() ?>
<label><span>Klienti</span><input name="klienti" required maxlength="80"></label><label><span>Telefoni</span><input name="telefoni" type="tel"></label><label class="gjate"><span>Vetura (ID ose lidhja)</span><input name="vetura" required></label><button class="btn">Hap porosinë</button></form></details>
<?php foreach ($l as $p): $d = json_decode($p['datat'], true) ?: []; $f = json_decode($p['fotot'], true) ?: []; ?>
<article class="kutia kerk" id="p<?= $p['id'] ?>">
<header><div><h2><?= h($p['vetura_emri'] ?: 'Pa veturë') ?></h2><small><?= h($p['klienti']) ?><?= $p['telefoni'] ? ', ' . h($p['telefoni']) : '' ?><?= $p['cmimi'] ? ', ' . euro($p['cmimi']) : '' ?></small></div><i class="st st-proces">Kodi <?= h($p['kodi']) ?></i></header>
<form method="post" enctype="multipart/form-data" action="/admin/porosite/<?= $p['id'] ?>" class="ad-e"><?= csrf_fusha() ?>
<div class="rr3"><label class="fusha"><span>Ku është vetura</span><select name="hapi"><?php foreach (HAPAT as $i => $h): ?><option value="<?= $i ?>"<?= (int) $p['hapi'] === $i ? ' selected' : '' ?>><?= ($i + 1) . '. ' . h($h) . (isset($d[$i]) ? ' (' . date('d.m.', strtotime($d[$i])) . ')' : '') ?></option><?php endforeach ?></select></label>
<label class="fusha"><span>Arrin në Prishtinë, përafërsisht</span><input type="date" name="arrin" value="<?= h($p['arrin']) ?>"></label>
<label class="fusha"><span>Foto para nisjes (<?= count($f) ?>)</span><input type="file" name="fotot[]" accept="image/jpeg,image/png,image/webp" multiple></label></div>
<label class="fusha"><span>Shënim që e sheh klienti</span><textarea name="shenimi" rows="2" maxlength="1000"><?= h($p['shenimi']) ?></textarea></label>
<p class="veprimet"><button class="btn">Ruaj</button><?php if ($p['telefoni']): ?><a class="btn-v" href="https://wa.me/<?= h(ltrim($p['telefoni'], '+')) ?>?text=<?= rawurlencode('Përshëndetje ' . $p['klienti'] . ', porosinë për ' . $p['vetura_emri'] . ' mund ta ndiqni në aplikacionin Auto Korea me kodin ' . $p['kodi'] . '.') ?>"><?= ikona('wa', 18) ?>Dërgoja kodin</a><?php endif ?></p></form>
<?php if ($fa = fatura_e_porosise((int) $p['id'])): ?><p class="veprimet"><a class="btn-v" href="/admin/faturat/<?= $fa['nr'] ?>.pdf">Fatura <?= $fa['nr'] ?></a></p>
<?php elseif ((int) $p['hapi'] === count(HAPAT) - 1): ?><form method="post" action="/admin/porosite/<?= $p['id'] ?>" class="ad-f"><?= csrf_fusha() ?><input type="hidden" name="veprimi" value="fatura"><label><span>Çmimi (€)</span><input name="cmimi" inputmode="numeric" value="<?= (int) $p['cmimi'] ?>" required></label><label><span>Dogana (€), bosh nëse paguhet veç</span><input name="dogana" inputmode="numeric"></label><button class="btn">Bëje faturën</button></form><?php endif ?>
<form method="post" action="/admin/porosite/<?= $p['id'] ?>" data-konfirmo="Ta fshij porosinë <?= h($p['kodi']) ?>?"><?= csrf_fusha() ?><input type="hidden" name="veprimi" value="fshi"><button class="btn-t">Fshi porosinë</button></form>
</article>
<?php endforeach; if (!$l): ?><p class="kutia">Ende s'ka porosi. Hapeni nga një kërkesë, ose me butonin sipër.</p><?php endif ?>

<div class="ad-t"><h1>Veturat <small><?= $n ?></small></h1><a class="btn" href="/admin/veturat/re">Shto veturë</a></div>
<form class="ad-f" method="get" action="/admin/veturat">
<label><span>Kërko</span><input type="search" name="q" value="<?= h($f['q']) ?>" placeholder="Emri ose ID e Encar-it"></label>
<label><span>Marka</span><select name="marka" data-dergo><option value="">Të gjitha</option><?php foreach ($markat as $m => $sa): ?><option value="<?= h($m) ?>"<?= $f['marka'] === $m ? ' selected' : '' ?>><?= h($m) ?> (<?= $sa ?>)</option><?php endforeach ?></select></label>
<label><span>Statusi</span><select name="statusi" data-dergo><option value="">Të gjitha</option><?php foreach (STATUSET as $k => $e): ?><option value="<?= $k ?>"<?= $f['statusi'] === $k ? ' selected' : '' ?>><?= $e ?></option><?php endforeach ?></select></label>
<label><span>Rendit</span><select name="rendit" data-dergo><?php foreach (['re' => 'Të fundit', 'lire' => 'Më të lirat', 'shtrenjte' => 'Më të shtrenjtat', 'km' => 'Më pak km'] as $k => $e): ?><option value="<?= $k ?>"<?= $f['rendit'] === $k ? ' selected' : '' ?>><?= $e ?></option><?php endforeach ?></select></label>
<button class="btn-v">Kërko</button>
<label class="po gjate"><input type="checkbox" name="dore" value="1" data-dergo<?= $f['dore'] ? ' checked' : '' ?>><span>Vetëm ato me çmim tuajin</span></label>
</form>
<form class="kutia gjej" method="post" action="/admin/veturat/gjej"><?= csrf_fusha() ?><label class="fusha"><span>Ndrysho çmimin e cilësdo veture</span><input name="id" placeholder="ID ose lidhja nga auto-korea.com ose Encar" required></label><button class="btn">Hape</button><p class="imtesi">Kërkimi i faqes i merr veturat dhe çmimet direkt nga auto-korea.com. Çmimi që e ndryshoni këtu mbetet i juaji.</p></form>
<details class="kutia shume"><summary>Ndrysho shumë çmime njëherësh</summary>
<form class="ad-f" method="post" action="/admin/veturat/cmimet"><?= csrf_fusha() ?>
<label><span>Veturat</span><select name="marka"><option value="">Të gjitha markat</option><?php foreach ($markat as $m => $sa): ?><option<?= $f['marka'] === $m ? ' selected' : '' ?>><?= h($m) ?></option><?php endforeach ?></select></label>
<label><span>Veprimi</span><select name="shenja"><option value="rrit">Rrit</option><option value="ul">Ul</option></select></label>
<label><span>Vlera</span><input name="vlera" inputmode="decimal" required placeholder="300"></label>
<label><span>Njësia</span><select name="njesia"><option value="euro">€</option><option value="perqind">%</option></select></label>
<button class="btn">Shiko para se t'i ruash</button></form></details>
<?php if ($veturat): ?><div class="ad-l">
<?php foreach ($veturat as $v): ?><form class="ad-v" method="post" action="/admin/veturat/cmimi" data-cmimi>
<?= csrf_fusha() ?><input type="hidden" name="id" value="<?= $v['id'] ?>">
<a class="ad-vf" href="/admin/veturat/<?= $v['id'] ?>" tabindex="-1" aria-hidden="true"><?php if ($v['fotot']): ?><img src="<?= h(foto_url($v, $v['fotot'][0], 240)) ?>" alt="" loading="lazy" width="120" height="72"><?php endif ?></a>
<a class="ad-ve" href="/admin/veturat/<?= $v['id'] ?>"><b><?= h($v['emri']) ?></b><small><?= $v['viti'] ?>, <?= numri($v['km']) ?> km<?= $v['ballina'] ? ', në ballinë' : '' ?><?= $v['dore'] ? ', çmim i juaji' : '' ?></small><?php if ($v['aksident']): ?><small class="keq">Aksident sipas raportit</small><?php endif ?></a>
<label><span>Çmimi €</span><input name="cmimi" inputmode="numeric" value="<?= numri($v['cmimi']) ?>" aria-label="Çmimi për <?= h($v['emri']) ?>"></label>
<label><span>Dogana €</span><input name="dogana" inputmode="numeric" value="<?= $v['dogana'] === null ? '' : numri($v['dogana']) ?>"></label>
<label><span>Statusi</span><select name="statusi"><?php foreach (STATUSET as $k => $e): ?><option value="<?= $k ?>"<?= $v['statusi'] === $k ? ' selected' : '' ?>><?= $e ?></option><?php endforeach ?></select></label>
<button class="btn-v" disabled>Ruaj</button>
</form><?php endforeach ?></div>
<?php if ($faqet > 1): ?><nav class="faqosja"><?php if ($faqja > 1): ?><a class="btn-v" href="<?= h(me_parametra('/admin/veturat', $f + ['faqja' => $faqja - 1])) ?>">Prapa</a><?php endif ?><span>Faqja <?= $faqja ?> nga <?= $faqet ?></span><?php if ($faqja < $faqet): ?><a class="btn-v" href="<?= h(me_parametra('/admin/veturat', $f + ['faqja' => $faqja + 1])) ?>">Tjetra</a><?php endif ?></nav><?php endif ?>
<?php else: ?><p class="kutia">Asnjë veturë me këta filtra. <a href="/admin/veturat">Hiqi filtrat</a></p><?php endif ?>

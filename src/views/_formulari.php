<?php /** @var ?array $v */ $fid = 'f' . ($v['id'] ?? 0); ?>
<form class="forma" action="/kerkesa" method="post" data-kerkesa novalidate>
<?= csrf_fusha() ?>
<?php if (!empty($v)): ?><input type="hidden" name="vetura_id" value="<?= $v['id'] ?>"><?php endif ?>
<p class="kurthi" aria-hidden="true"><label>Faqja juaj <input name="faqja_juaj" tabindex="-1" autocomplete="off"></label></p>
<label class="fusha"><span>Emri</span><input name="emri" autocomplete="name" maxlength="80" required></label>
<label class="fusha"><span>Telefoni</span><input name="telefoni" type="tel" inputmode="tel" autocomplete="tel" maxlength="30" placeholder="044 123 456" required></label>
<?php if (!empty($v)): ?>
<fieldset class="zgjedhje"><legend>Për çfarë?</legend><label><input type="radio" name="lloji" value="interes" checked><span>Jam i interesuar</span></label><label><input type="radio" name="lloji" value="financim"><span>Dua financim</span></label></fieldset>
<?php else: ?><input type="hidden" name="lloji" value="kerkim"><?php endif ?>
<label class="fusha"><span><?= empty($v) ? 'Çfarë veture kërkoni?' : 'Mesazhi (nëse doni)' ?></span><textarea name="mesazhi" rows="3" maxlength="1000"<?= empty($v) ? ' required placeholder="P.sh. BMW X3 dizel, nga 2019, deri 20.000 €"' : '' ?>><?= h($mesazhi ?? '') ?></textarea></label>
<p class="gabimi" role="alert" hidden></p>
<button class="btn i-madh" type="submit">Dërgo kërkesën</button>
<p class="imtesi">E përdorim numrin vetëm për t'ju kontaktuar për këtë kërkesë. <a href="/privatesia">Privatësia</a></p>
</form>

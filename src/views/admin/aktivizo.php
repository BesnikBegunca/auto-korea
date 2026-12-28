<h1>Aktivizo llogarinë</h1>
<p class="teksti">Zgjidhni fjalëkalimin tuaj për panelin. Kjo lidhje vlen vetëm një herë.</p>
<form class="forma" method="post" action="/admin/aktivizo"><?= csrf_fusha() ?>
<?php if ($kodi !== ''): ?><input type="hidden" name="kodi" value="<?= h($kodi) ?>"><?php else: ?><label class="fusha"><span>Kodi i aktivizimit</span><input name="kodi" required></label><?php endif ?>
<label class="fusha pw"><span>Fjalëkalimi i ri, së paku 10 shenja</span><span class="pw-f"><input type="password" name="fjalekalimi" autocomplete="new-password" minlength="10" required><button type="button" data-shfaq hidden>Shfaq</button></span></label>
<?php if ($g): ?><p class="gabimi" role="alert"><?= h($g) ?></p><?php endif ?>
<button class="btn i-madh pw">Aktivizo</button></form>

<h1>Hyr</h1>
<?php if (!$gati): ?><p class="teksti">Llogaria nuk është aktivizuar ende. Hapeni lidhjen e aktivizimit që ju është dërguar.</p><?php else: ?>
<form class="forma" method="post" action="/admin/hyr"><?= csrf_fusha() ?>
<label class="fusha pw"><span>Fjalëkalimi</span><span class="pw-f"><input type="password" name="fjalekalimi" autocomplete="current-password" autofocus required><button type="button" data-shfaq hidden>Shfaq</button></span></label>
<?php if ($g): ?><p class="gabimi" role="alert"><?= h($g) ?></p><?php endif ?>
<button class="btn i-madh pw">Hyr</button></form>
<?php endif ?>

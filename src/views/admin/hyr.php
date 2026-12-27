<h1>Hyr</h1>
<?php if (!$gati): ?><p class="teksti">Llogaria nuk është aktivizuar ende. Hapeni lidhjen e aktivizimit që ju është dërguar.</p><?php else: ?>
<form class="forma" method="post" action="/admin/hyr"><?= csrf_fusha() ?>
<label class="fusha"><span>Fjalëkalimi</span><input type="password" name="fjalekalimi" autocomplete="current-password" required autofocus></label>
<?php if ($g): ?><p class="gabimi" role="alert"><?= h($g) ?></p><?php endif ?>
<button class="btn i-madh">Hyr</button></form>
<?php endif ?>

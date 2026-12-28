<h1>Cilësimet</h1>
<?php $fu = fn(string $k, string $e, string $a = '') => '<label class="fusha"><span>' . $e . '</span><input name="' . $k . '" value="' . h($pjesa === 'faqja' ? (string) ($_POST[$k] ?? '') : cilesimi($k)) . '" ' . $a . '></label>'; ?>
<div class="ad-dy">
<form class="kutia forma" method="post"><?= csrf_fusha() ?><input type="hidden" name="pjesa" value="faqja"><h2>Kontakti dhe faqja</h2>
<?php if ($g && $pjesa === 'faqja'): ?><p class="gabimi" role="alert"><?= h($g) ?></p><?php endif ?>
<?= $fu('telefoni', 'Telefoni që shihet në faqe') . $fu('whatsapp', 'WhatsApp, me prefiks dhe pa +', 'inputmode="numeric"') . $fu('adresa', 'Adresa') . $fu('harta', 'Lidhja e hartës', 'type="url"') . $fu('instagram', 'Instagram') . $fu('tiktok', 'TikTok') . $fu('norma', 'Norma e kredisë (%)', 'inputmode="decimal"') . $fu('rregullim_euro', 'Shto ose zbrit nga çdo çmim i kërkimit (€), p.sh. 300 ose -200') . $fu('rregullim_perqind', 'Shto ose zbrit në përqindje (%), p.sh. 3 ose -2') . $fu('dorezuar', 'Vetura të dorëzuara', 'inputmode="numeric"') ?>
<button class="btn">Ruaj</button></form>
<form class="kutia forma" method="post"><?= csrf_fusha() ?><input type="hidden" name="pjesa" value="fjalekalimi"><h2>Fjalëkalimi</h2>
<?php if ($g && $pjesa === 'fjalekalimi'): ?><p class="gabimi" role="alert"><?= h($g) ?></p><?php endif ?>
<label class="fusha pw"><span>Fjalëkalimi i ri</span><span class="pw-f"><input type="password" name="fjalekalimi" autocomplete="new-password" minlength="10" required><button type="button" data-shfaq hidden>Shfaq</button></span></label>
<p class="imtesi">Së paku 10 shenja. Telefonat e tjerë ku jeni i hyrë dalin vetë.</p>
<button class="btn pw">Ndrysho fjalëkalimin</button></form>
</div>

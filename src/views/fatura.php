<div class="mes faqe-t">
<?php if ($f): ?>
<h1>Fatura është e vërtetë</h1>
<dl class="tabela-f"><?php foreach (['Numri' => $p['nr'], 'Data' => koha($p['data'], 'd.m.Y'), 'Vetura' => $p['vetura'], 'Totali' => euro($p['totali']), 'Marrësi' => $p['nenshkruar'] ? 'E ka nënshkruar' : 'Pa nënshkrim digjital', 'Gjurma' => gjurma($f)] as $k => $v): ?><div><dt><?= $k ?></dt><dd><?= h($v) ?></dd></div><?php endforeach ?></dl>
<p class="teksti">Krahasojeni gjurmën, numrin dhe totalin me letrën që keni në dorë.</p>
<?php else: ?>
<h1>Kjo faturë nuk ekziston</h1><p class="teksti">Kontrolloni adresën ose na telefononi: <?= h(cilesimi('telefoni')) ?>.</p>
<?php endif ?>
</div>

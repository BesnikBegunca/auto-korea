<?php $lk = lidhja($v); $ff = array_slice($v['fotot'], 0, 6); ?>
<article class="karta">
<div class="karta-f">
<?php if ($ff): ?><div class="rrjedha" data-galeri-karte tabindex="-1">
<?php foreach ($ff as $i => $foto): ?><a href="<?= $lk ?>"<?= $i ? ' tabindex="-1" aria-hidden="true"' : '' ?>><img src="<?= h(foto_url($v, $foto, 800)) ?>" alt="<?= $i ? '' : h($v['emri']) ?>" width="800" height="480" loading="lazy" decoding="async" draggable="false"></a><?php endforeach ?>
</div><?php if (count($ff) > 1): ?><span class="numrues" data-numri>1 / <?= count($ff) ?></span><?php endif ?>
<?php else: ?><a class="pa-foto" href="<?= $lk ?>">Pa foto</a><?php endif ?>
<?php if ($v['statusi'] !== 'aktive'): ?><span class="shenja-st"><?= h(STATUSET[$v['statusi']]) ?></span><?php endif ?>
</div>
<a class="karta-t" href="<?= $lk ?>">
<h3><?= h($v['emri']) ?></h3>
<span class="zbeht"><?= h($v['viti']) ?>, <?= numri($v['km']) ?> km, <?= h($v['karburanti']) ?></span>
<?php if ($v['aksident'] !== null): ?><span class="<?= $v['aksident'] ? 'keq' : 'mire' ?>"><?= $v['aksident'] ? 'Ka aksident në strukturë' : 'Pa aksident' ?></span><?php endif ?>
<span class="karta-c"><strong><?= euro($v['cmimi']) ?></strong><small>deri në Prishtinë</small></span>
</a>
</article>

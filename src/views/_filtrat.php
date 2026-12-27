<?php /** @var array $f @var bool $plote */
$opt = function ($v, string $e, string $k) use ($f) { echo '<option value="' . h($v) . '"' . ($f[$k] === (string) $v ? ' selected' : '') . '>' . h($e) . '</option>'; };
$zgj = function (string $k, string $e, string $bosh, array $l) use ($opt) { echo '<label class="zgj"><span>' . $e . '</span><select name="' . $k . '"><option value="">' . $bosh . '</option>'; foreach ($l as $v => $t) $opt($v, $t, $k); echo '</select></label>'; };
$vitet = array_combine($x = range((int) date('Y'), 2015), array_map('strval', $x));
$km = []; foreach ([10000, 20000, 30000, 50000, 75000, 100000, 150000, 200000] as $x) $km[$x] = numri($x) . ' km';
$eu = []; foreach ([5000, 8000, 10000, 12000, 15000, 20000, 25000, 30000, 40000, 50000, 70000, 100000] as $x) $eu[$x] = euro($x);
$zgj('marka', 'Marka', 'Të gjitha', array_combine($x = array_keys(modelet()), array_map('emri_bukur', $x)));
$mo = modelet()[$f['marka']] ?? []; ?>
<label class="zgj"><span>Modeli</span><select name="modeli" data-modeli<?= $mo ? '' : ' disabled' ?>><option value=""><?= $f['marka'] ? 'Të gjitha' : 'Zgjidh markën' ?></option><?php foreach ($mo as $m) $opt($m, emri_bukur($m), 'modeli') ?></select></label>
<?php $zgj('karburanti', 'Karburanti', 'Të gjitha', array_combine(KARBURANTET, KARBURANTET));
if (!empty($plote)) $zgj('motori', 'Motori', 'Të gjitha', MOTORET);
$zgj('viti', 'Viti nga', 'Çdo vit', $vitet);
if (!empty($plote)) { $zgj('viti_deri', 'Viti deri', 'Çdo vit', $vitet); $zgj('km_nga', 'Kilometra nga', 'Pa limit', $km); }
$zgj('km', 'Kilometra deri', 'Pa limit', $km);
if (!empty($plote)) $zgj('cmimi_nga', 'Çmimi nga', 'Pa limit', $eu);
$zgj('cmimi', 'Çmimi deri', 'Pa limit', $eu);
$mj = []; foreach (modelet() as $k => $l) $mj[$k] = array_map(fn($m) => [$m, emri_bukur($m)], $l); ?>
<script type="application/json" data-modelet><?= json_encode($mj, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG) ?></script>

<?php /** Vetëm zgjedhjet që ekzistojnë në fond. @var array $f @var array $fondi */
$kar = array_values(array_unique(array_column($fondi, 1))); sort($kar);
$vitet = array_unique(array_column($fondi, 2)); rsort($vitet);
$kufijt = function (array $l, int $kol) use ($fondi): array { $x = array_column($fondi, $kol); return $x ? array_values(array_filter($l, fn($k) => $k >= min($x) && $k < max($x))) : []; };
$opt = function ($v, string $e, string $k) use ($f) { echo '<option value="' . h($v) . '"' . (($f[$k] ?? '') === (string) $v ? ' selected' : '') . '>' . h($e) . '</option>'; }; ?>
<label class="zgj zgj-m"><span>Modeli</span><input type="search" name="q" value="<?= h($f['q'] ?? '') ?>" placeholder="P.sh. X1, A4" autocomplete="off" maxlength="60"></label>
<label class="zgj"><span>Karburanti</span><select name="karburanti"><option value="">Të gjitha</option><?php foreach ($kar as $k) $opt($k, $k, 'karburanti') ?></select></label>
<label class="zgj"><span>Viti nga</span><select name="viti"><option value="">Çdo vit</option><?php foreach ($vitet as $y) $opt($y, (string) $y, 'viti') ?></select></label>
<label class="zgj"><span>Kilometra deri</span><select name="km"><option value="">Pa limit</option><?php foreach ($kufijt([50000, 75000, 100000, 125000, 150000, 200000], 3) as $k) $opt($k, numri($k) . ' km', 'km') ?></select></label>
<label class="zgj"><span>Çmimi deri</span><select name="cmimi"><option value="">Pa limit</option><?php foreach ($kufijt([8000, 10000, 12000, 15000, 20000, 30000, 50000], 4) as $k) $opt($k, euro($k), 'cmimi') ?></select></label>
<script type="application/json" data-fondi><?= json_encode($fondi, JSON_UNESCAPED_UNICODE | JSON_HEX_TAG | JSON_HEX_AMP) ?></script>

<?php $ku = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH); $ver = versioni(); $m = mesazh(); ?>
<!doctype html>
<html lang="sq"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title><?= h($titulli) ?> – Admin</title><meta name="robots" content="noindex"><meta name="csrf" content="<?= csrf() ?>"><link rel="icon" href="/assets/ikona.svg" type="image/svg+xml"><link rel="stylesheet" href="/assets/app.css?v=<?= $ver ?>"><link rel="stylesheet" href="/assets/admin.css?v=<?= $ver ?>"><script src="/assets/admin.js?v=<?= $ver ?>" defer></script><script src="/assets/zgjedhesi.js?v=<?= versioni() ?>" defer></script></head>
<body class="admin">
<header class="ad-k">
<a class="logo" href="/admin"><b>AUTO KOREA</b><span>Admin</span></a>
<nav aria-label="Paneli"><?php foreach (['/admin' => 'Pasqyra', '/admin/veturat' => 'Veturat', '/admin/kerkesat' => 'Kërkesat', '/admin/porosite' => 'Porositë', '/admin/faturat' => 'Faturat', '/admin/cilesimet' => 'Cilësimet'] as $u => $e): $on = $u === '/admin' ? $ku === $u : str_starts_with($ku, $u); ?><a href="<?= $u ?>"<?= $on ? ' aria-current="page"' : '' ?>><?= $e ?><?php if ($u === '/admin/kerkesat'): ?><b class="te-reja" data-te-reja<?= $te_reja ? '' : ' hidden' ?>><?= $te_reja ?></b><?php endif ?></a><?php endforeach ?></nav>
<div class="ad-d"><a href="/">Shiko faqen</a><form method="post" action="/admin/dil"><?= csrf_fusha() ?><button>Dil</button></form></div>
</header>
<main class="ad-m"><?php if ($m): ?><p class="njoftim <?= h($m[1]) ?>" role="status"><?= h($m[0]) ?></p><?php endif ?><?= $permbajtja ?></main>
</body></html>

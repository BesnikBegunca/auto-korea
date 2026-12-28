<?php $t = isset($titulli) ? $titulli . ' – Auto Korea' : 'Auto Korea – Vetura nga Korea në Kosovë'; $ver = versioni(); $ku = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH); ?>
<!doctype html>
<html lang="sq">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title><?= h($t) ?></title>
<meta name="description" content="Importojmë dhe inspektojmë vetura nga Korea. Çmimi deri në Prishtinë, me raport të plotë në shqip.">
<meta name="theme-color" content="#151619">
<meta property="og:title" content="<?= h($t) ?>">
<meta property="og:image" content="<?= h($og ?? adresa_baze() . '/assets/hero.jpg') ?>">
<?php if (eshte_demo()): ?><meta name="robots" content="noindex, nofollow">
<?php endif ?>
<link rel="icon" href="/assets/ikona.svg" type="image/svg+xml">
<link rel="preload" href="/assets/archivo.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="/assets/app.css?v=<?= $ver ?>">
<script src="/assets/app.js?v=<?= $ver ?>" defer></script><script src="/assets/zgjedhesi.js?v=<?= $ver ?>" defer></script>
</head>
<body>
<a class="kalo" href="#permbajtja">Kalo te përmbajtja</a>
<?php if (eshte_demo()): ?><div class="demo">Propozim dizajni. Faqja zyrtare është <a href="https://auto-korea.com/">auto-korea.com</a></div><?php endif ?>
<header class="koka">
<div class="mes koka-r">
<a class="logo" href="/"><b>AUTO KOREA</b><span>Egzon Sahiti</span></a>
<nav class="nav-gj" aria-label="Kryesore">
<a href="/veturat"<?= $ku === '/veturat' ? ' aria-current="page"' : '' ?>>Veturat</a>
<a href="/#procesi">Procesi</a>
<a href="/garancioni"<?= $ku === '/garancioni' ? ' aria-current="page"' : '' ?>>Garancioni</a>
<a href="/#kontakti">Kontakti</a>
<span class="nav-f"><a class="btn" href="<?= h(wa()) ?>"><?= h(cilesimi('telefoni')) ?></a><a class="btn-ik" href="/admin" rel="nofollow" aria-label="Hyrja e administratorit" title="Hyrja e administratorit"><?= ikona('personi') ?></a></span>
</nav>
<div class="nav-ng">
<a class="btn-ik kryesor" href="<?= h(wa()) ?>" aria-label="Na shkruani në WhatsApp"><?= ikona('wa') ?></a>
<a class="btn-ik" href="/admin" rel="nofollow" aria-label="Hyrja e administratorit" title="Hyrja e administratorit"><?= ikona('personi') ?></a>
<button class="btn-ik" type="button" data-menu aria-expanded="false" aria-controls="menyja" aria-label="Menyja"><?= ikona('menu') ?></button>
</div>
</div>
<nav id="menyja" class="menyja" hidden aria-label="Menyja në telefon">
<a href="/veturat">Veturat</a><a href="/#procesi">Procesi i blerjes</a><a href="/te-dorezuara">Të dorëzuara</a><a href="/garancioni">Garancioni</a><a href="/#kontakti">Kontakti</a>
</nav>
</header>
<main id="permbajtja"><?= $permbajtja ?></main>
<footer class="fundi">
<div class="mes fundi-r">
<a class="logo" href="/"><b>AUTO KOREA</b><span>Egzon Sahiti</span></a>
<nav aria-label="Fundi"><a href="tel:<?= h(preg_replace('/[^\d+]/', '', cilesimi('telefoni'))) ?>"><?= h(cilesimi('telefoni')) ?></a><a href="<?= h(cilesimi('harta')) ?>"><?= h(cilesimi('adresa')) ?></a><a href="https://www.instagram.com/<?= h(cilesimi('instagram')) ?>">Instagram</a><a href="https://www.tiktok.com/@<?= h(cilesimi('tiktok')) ?>">TikTok</a><a href="/privatesia">Privatësia</a></nav>
<p>© <?= date('Y') ?> Auto Korea – Egzon Sahiti. Të gjitha të drejtat e rezervuara.</p>
</div>
</footer>
</body>
</html>

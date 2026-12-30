<?php
declare(strict_types=1);
// Serveri i zhvillimit: lëri skedarët statikë
if (PHP_SAPI === 'cli-server' && is_file(__DIR__ . parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH)) && $_SERVER['REQUEST_URI'] !== '/') return false;

error_reporting(E_ALL);
ini_set('display_errors', '0');
ini_set('log_errors', '1');
date_default_timezone_set('Europe/Belgrade');
mb_internal_encoding('UTF-8');

require __DIR__ . '/../src/baza.php';
putenv('ENCAR_CACHE=' . dosja_te_dhenave() . '/raportet');
require __DIR__ . '/../src/raporti-encar.php';
require __DIR__ . '/../src/ndihma.php';
require __DIR__ . '/../src/burimi.php';
require __DIR__ . '/../src/faqet.php';
require __DIR__ . '/../src/admin.php';
require __DIR__ . '/../src/api.php';

header("Content-Security-Policy: default-src 'self'; img-src 'self' data: blob: https://ci.encar.com https://auto-korea.com; style-src 'self' 'unsafe-inline'; script-src 'self'; font-src 'self'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'; object-src 'none'");
header('X-Content-Type-Options: nosniff');
header('Referrer-Policy: strict-origin-when-cross-origin');
header('Permissions-Policy: camera=(), microphone=(), geolocation=()');
if (eshte_https()) header('Strict-Transport-Security: max-age=31536000');
if (eshte_demo()) header('X-Robots-Tag: noindex, nofollow');

set_exception_handler(function (Throwable $e) {
    error_log((string) $e);
    while (ob_get_level()) ob_end_clean();
    gabim(500, 'Diçka shkoi keq', 'Provoni përsëri pas pak.');
});

$rruga = rawurldecode((string) parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH));
if ($rruga !== '/' && str_ends_with($rruga, '/')) shko(rtrim($rruga, '/'));
$post = $_SERVER['REQUEST_METHOD'] === 'POST';

if ($rruga === '/shendeti') { db()->query('SELECT 1'); header('Content-Type: text/plain'); exit('ok'); }
if ($rruga === '/robots.txt') { header('Content-Type: text/plain'); exit(eshte_demo() ? "User-agent: *\nDisallow: /\n" : "User-agent: *\nDisallow: /admin\n"); }
if (preg_match('#^/foto/([a-f0-9]{32}\.(?:jpg|png|webp))$#', $rruga, $m)) faqja_foto($m[1]);
if (str_starts_with($rruga, '/api/')) api_rruget(substr($rruga, 4), $post);
if ($rruga === '/admin' || str_starts_with($rruga, '/admin/')) { admin_rruget(substr($rruga, 6) ?: '/', $post); exit; }

match (true) {
    $rruga === '/' => faqja_ballina(),
    $rruga === '/veturat' => faqja_veturat(),
    (bool) preg_match('#^/vetura/(\d{1,9})(?:-[a-z0-9-]*)?$#', $rruga, $m) => faqja_vetura((int) $m[1]),
    (bool) preg_match('#^/vetura/e(\d{7,9})(?:-[a-z0-9-]*)?$#', $rruga, $m) => faqja_live((int) $m[1]),
    (bool) preg_match('#^/raporti/(\d{1,9})$#', $rruga, $m) => faqja_raporti((int) $m[1]),
    (bool) preg_match('#^/fatura/([A-Za-z0-9_-]{20})$#', $rruga, $m) => faqja_fatura($m[1]),
    $rruga === '/kerkesa' && $post => ruaj_kerkesen(),
    $rruga === '/garancioni' => pamja('garancioni', ['titulli' => 'Garancioni']),
    $rruga === '/te-dorezuara' => pamja('dorezuara', ['titulli' => 'Vetura të dorëzuara']),
    $rruga === '/privatesia' => pamja('privatesia', ['titulli' => 'Privatësia']),
    default => gabim(404, 'Kjo faqe nuk ekziston', 'Ndoshta vetura është shitur ose lidhja ka ndryshuar.'),
};

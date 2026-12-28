<?php
function h($s): string { return htmlspecialchars((string) $s, ENT_QUOTES, 'UTF-8'); }
function numri($n): string { return number_format((float) $n, 0, ',', '.'); }
function euro($n): string { return numri($n) . "\u{00A0}€"; }
function eshte_demo(): bool { return getenv('DEMO') !== '0'; }
function eshte_https(): bool { return ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https' || ($_SERVER['HTTPS'] ?? '') === 'on'; }
function adresa_baze(): string { return (eshte_https() ? 'https' : 'http') . '://' . preg_replace('/[^a-z0-9.:-]/i', '', $_SERVER['HTTP_HOST'] ?? 'localhost'); }

function ip_klienti(): string
{
    $x = $_SERVER['HTTP_X_REAL_IP'] ?? '';
    return filter_var($x, FILTER_VALIDATE_IP) ? $x : ($_SERVER['REMOTE_ADDR'] ?? '');
}

function slug(string $s): string
{
    $s = strtr(mb_strtolower($s), ['ë' => 'e', 'ç' => 'c']);
    return trim(preg_replace('/[^a-z0-9]+/', '-', $s), '-');
}
function lidhja(array $v): string { return '/vetura/' . ($v['id'] ?? 'e' . $v['encar_id']) . '-' . slug($v['emri']); }
function wa(string $teksti = ''): string { return 'https://wa.me/' . cilesimi('whatsapp') . ($teksti !== '' ? '?text=' . rawurlencode($teksti) : ''); }

function nis_sesionin(): void
{
    if (session_status() === PHP_SESSION_ACTIVE) return;
    session_save_path(dosja_te_dhenave() . '/sesionet');
    ini_set('session.gc_maxlifetime', '43200');
    ini_set('session.use_strict_mode', '1');
    session_name('ak');
    session_set_cookie_params(['lifetime' => 0, 'path' => '/', 'secure' => eshte_https(), 'httponly' => true, 'samesite' => 'Lax']);
    session_start();
}
function csrf(): string { nis_sesionin(); return $_SESSION['csrf'] ??= bin2hex(random_bytes(24)); }
function csrf_fusha(): string { return '<input type="hidden" name="csrf" value="' . csrf() . '">'; }
function kontrollo_csrf(): void
{
    nis_sesionin();
    $t = $_POST['csrf'] ?? $_SERVER['HTTP_X_CSRF'] ?? '';
    if (!is_string($t) || empty($_SESSION['csrf']) || !hash_equals($_SESSION['csrf'], $t)) gabim(419, 'Faqja ka qëndruar e hapur gjatë', 'Rifreskojeni faqen dhe provoni përsëri.');
}

function shko(string $ku): never { header('Location: ' . $ku, true, 303); exit; }
function json(array $a, int $kodi = 200): never { http_response_code($kodi); header('Content-Type: application/json; charset=utf-8'); echo json_encode($a, JSON_UNESCAPED_UNICODE); exit; }
function gabim(int $kodi, string $titulli, string $teksti): never
{
    if (str_contains($_SERVER['HTTP_ACCEPT'] ?? '', 'application/json')) json(['ok' => false, 'gabimi' => $titulli . '. ' . $teksti], $kodi);
    http_response_code($kodi);
    pamja('gabim', ['titulli' => $titulli, 'teksti' => $teksti]);
    exit;
}

function pamja(string $emri, array $d = [], string $korniza = 'faqja'): void
{
    extract($d);
    ob_start();
    require __DIR__ . "/views/$emri.php";
    $permbajtja = ob_get_clean();
    require __DIR__ . "/views/_$korniza.php";
}

/** Parametrat e URL-së me disa ndryshime. */
function me_parametra(string $rruga, array $f): string
{
    $f = array_filter($f, fn($v) => $v !== '' && $v !== null && $v !== 0);
    return $rruga . ($f ? '?' . http_build_query($f) : '');
}

function ikona(string $n, int $m = 22): string
{
    $p = ['wa' => '<path d="M4 20l1.3-4A8 8 0 1 1 8 18.8z"/>', 'menu' => '<path d="M4 8h16M4 16h16"/>', 'kerko' => '<circle cx="11" cy="11" r="7"/><path d="M16.5 16.5L21 21"/>',
        'personi' => '<circle cx="12" cy="8" r="4"/><path d="M4.500 20.500c.8-4 3.700-6 7.500-6s6.700 2 7.500 6"/>', 'majtas' => '<path d="M15 5l-7 7 7 7"/>', 'djathtas' => '<path d="M9 5l7 7-7 7"/>', 'x' => '<path d="M6 6l12 12M18 6L6 18"/>', 'filtra' => '<path d="M4 7h16M7 12h10M10 17h4"/>'][$n];
    return '<svg aria-hidden="true" width="' . $m . '" height="' . $m . '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">' . $p . '</svg>';
}

/** Raporti i ruajtur, pa pritur Encar-in. Kthen [raporti|null, a duhet rifreskuar]. */
function raporti_ruajtur(?int $encar): array
{
    if (!$encar) return [null, false];
    $f = dosja_te_dhenave() . "/raportet/encar-$encar.json";
    if (!is_file($f)) return [null, true];
    return [json_decode((string) file_get_contents($f), true) ?: null, time() - filemtime($f) > ENCAR_CACHE_DITE * 86400];
}

const OPSIONET = [
    'Komoditeti' => ['Tavan panoramik', 'Ulëse prej lëkure', 'Ulëse elektrike', 'Ulëse me ngrohje', 'Ulëse me ftohje', 'Memorie e ulëseve', 'Timon me ngrohje', 'Timon i rregullueshëm elektrik', 'Kondicionim automatik', 'Bagazh elektrik', 'Çelës inteligjent', 'Sensor shiu'],
    'Siguria' => ['ABS', 'Kontroll i tërheqjes (TCS)', 'Kontroll i stabilitetit (ESC)', 'Sensor i presionit të gomave (TPMS)', 'Paralajmërim për dalje nga korsia (LDWS)', 'Paralajmërim për trafik prapa', 'Airbag i shoferit', 'Airbag anësor', 'Airbag perde'],
    'Teknologjia' => ['Navigacion', 'Ekran në xham (HUD)', 'Kamera e prapme', 'Kamera 360 gradë', 'Sensorë parkimi (para, prapa)', 'Tempomat', 'Ekran i përparmë', 'Bluetooth', 'USB', 'AUX', 'Lexues CD'],
    'Pamja dhe drejtimi' => ['Drita HID / LED', 'Drita automatike', 'Fellne alumini', 'Mbajtëse çatie', 'Pasqyra që palosen elektrikisht', 'Marsh në timon', 'Suspension elektronik (ECS)', 'Fren parkimi elektronik (EPB)'],
];

/** Versioni i stilit dhe skriptave, sipas përmbajtjes: ndryshon vetëm kur ndryshojnë skedarët. */
function versioni(): string
{
    static $v = null;
    if ($v === null) {
        $d = is_dir(__DIR__ . '/../public/assets') ? __DIR__ . '/../public/assets' : $_SERVER['DOCUMENT_ROOT'] . '/assets';
        $v = substr(md5(implode('', array_map(fn($f) => (string) @md5_file("$d/$f"), ['app.css', 'app.js', 'admin.css', 'admin.js', 'zgjedhesi.js']))), 0, 10);
    }
    return $v;
}

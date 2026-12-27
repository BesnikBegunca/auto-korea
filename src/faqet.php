<?php
function faqja_ballina(): void
{
    [$l] = veturat([], 1, 6);
    pamja('ballina', ['veturat' => $l, 'markat' => markat(), 'fondi' => fondi()]);
}

/** Kërkimi me fjalë, për kërkesën e gatshme: "BMW, Dizel, nga viti 2020". */
function kerkimi_me_fjale(array $f): string
{
    return implode(', ', array_filter([$f['marka'], $f['q'], $f['karburanti'], $f['viti'] ? 'nga viti ' . (int) $f['viti'] : '', $f['km'] ? 'deri ' . numri($f['km']) . ' km' : '', $f['cmimi'] ? 'deri ' . euro($f['cmimi']) : '']));
}

function filtrat_nga_url(): array
{
    $f = [];
    foreach (['marka', 'karburanti', 'viti', 'km', 'cmimi', 'rendit', 'q'] as $k) $f[$k] = is_string($_GET[$k] ?? null) ? mb_substr(trim($_GET[$k]), 0, 60) : '';
    return $f;
}

function faqja_veturat(): void
{
    $f = filtrat_nga_url();
    $faqja = max(1, (int) ($_GET['faqja'] ?? 1));
    [$l, $n] = veturat($f, $faqja);
    [$afer, $hequr] = $n ? [[], []] : te_afertat($f);
    pamja('veturat', ['afer' => $afer, 'hequr' => $hequr, 'fondi' => fondi(), 'titulli' => $f['marka'] ? $f['marka'] . ' nga Korea' : 'Veturat', 'f' => $f, 'veturat' => $l, 'n' => $n, 'faqja' => $faqja, 'faqet' => max(1, (int) ceil($n / 12)), 'markat' => markat_me_filtra($f) + ($f['marka'] !== '' ? [$f['marka'] => 0] : [])]);
}

function faqja_vetura(int $id): void
{
    $v = vetura($id);
    if (!$v || $v['statusi'] === 'fshehur') gabim(404, 'Kjo veturë nuk është më', 'Shikoni veturat e tjera në Kore.');
    if (parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) !== lidhja($v)) shko(lidhja($v));
    [$r, $rifresko] = raporti_ruajtur(id_raporti($v) ?: null);
    pamja('vetura', ['titulli' => $v['emri'] . ' ' . $v['viti'], 'v' => $v, 'raporti' => $r, 'rifresko' => $rifresko, 'og' => $v['fotot'] ? foto_url($v, $v['fotot'][0]) : null]);
}

/** Thirret nga shfletuesi, që faqja të mos presë Encar-in. */
function faqja_raporti(int $id): never
{
    $v = vetura($id);
    if (!$v || !id_raporti($v) || $v['statusi'] === 'fshehur') json(['ok' => false], 404);
    [$r, $rifresko] = raporti_ruajtur(id_raporti($v));
    if ($rifresko && kufizo('raporti', 40, 3600)) $r = encar_raporti(id_raporti($v));
    if (!$r) json(['ok' => false]);
    pyet('UPDATE veturat SET aksident=? WHERE id=?', [(int) $r['aksident'], $id]);
    ob_start();
    $raporti = $r;
    require __DIR__ . '/views/_raporti.php';
    json(['ok' => true, 'html' => ob_get_clean(), 'aksident' => $r['aksident']]);
}

function faqja_foto(string $f): never
{
    $p = dosja_te_dhenave() . "/foto/$f";
    if (!is_file($p)) gabim(404, 'Fotoja nuk u gjet', '');
    header('Content-Type: ' . ['jpg' => 'image/jpeg', 'png' => 'image/png', 'webp' => 'image/webp'][pathinfo($f, PATHINFO_EXTENSION)]);
    header('Cache-Control: public, max-age=31536000, immutable');
    header('Content-Length: ' . filesize($p));
    readfile($p);
    exit;
}

function telefoni_i_paster(string $t): ?string
{
    $t = preg_replace('/[^\d+]/', '', $t);
    $t = preg_replace('/^00/', '+', $t);
    if (preg_match('/^0\d{8}$/', $t)) $t = '+383' . substr($t, 1);
    return preg_match('/^\+?\d{8,15}$/', $t) ? $t : null;
}

function ruaj_kerkesen(): never
{
    kontrollo_csrf();
    $m = fn(string $k, int $n) => mb_substr(trim(is_string($_POST[$k] ?? null) ? $_POST[$k] : ''), 0, $n);
    // Kurth për robotët: fusha e fshehur duhet të mbetet bosh
    if ($m('faqja_juaj', 50) !== '') json(['ok' => true]);
    $emri = $m('emri', 80);
    $tel = telefoni_i_paster($m('telefoni', 30));
    if (mb_strlen($emri) < 2) json(['ok' => false, 'fusha' => 'emri', 'gabimi' => 'Shkruani emrin tuaj.'], 422);
    if (!$tel) json(['ok' => false, 'fusha' => 'telefoni', 'gabimi' => 'Numri i telefonit nuk duket i saktë. Shembull: 044 123 456'], 422);
    $lloji = isset(KERKESA_LLOJET[$_POST['lloji'] ?? '']) ? $_POST['lloji'] : 'interes';
    $v = (int) ($_POST['vetura_id'] ?? 0) ? vetura((int) $_POST['vetura_id']) : null;
    $mes = $m('mesazhi', 1000);
    if (!$v && mb_strlen($mes) < 3) json(['ok' => false, 'fusha' => 'mesazhi', 'gabimi' => 'Shkruani çfarë veture kërkoni.'], 422);
    if (!kufizo('kerkesa', 6, 3600)) json(['ok' => false, 'gabimi' => 'Keni dërguar disa kërkesa. Na shkruani në WhatsApp.'], 429);
    pyet('INSERT INTO kerkesat (emri,telefoni,mesazhi,lloji,vetura_id,vetura_emri,vetura_cmimi) VALUES (?,?,?,?,?,?,?)',
        [$emri, $tel, $mes, $lloji, $v['id'] ?? null, $v['emri'] ?? '', $v['cmimi'] ?? null]);
    $t = $v ? "Përshëndetje, jam $emri. Jam i interesuar për " . $v['emri'] . ' ' . $v['viti'] . ': ' . adresa_baze() . lidhja($v) : "Përshëndetje, jam $emri. $mes";
    json(['ok' => true, 'wa' => wa($t)]);
}

<?php
function faqja_ballina(): void
{
    [$l] = veturat([], 1, 6);
    pamja('ballina', ['veturat' => $l, 'f' => filtrat_live()]);
}

function filtrat_nga_url(): array
{
    $f = [];
    foreach (['marka', 'karburanti', 'viti', 'km', 'cmimi', 'rendit', 'q'] as $k) $f[$k] = is_string($_GET[$k] ?? null) ? mb_substr(trim($_GET[$k]), 0, 60) : '';
    return $f;
}

const FILTRAT = ['marka', 'modeli', 'karburanti', 'motori', 'viti', 'viti_deri', 'km_nga', 'km', 'cmimi_nga', 'cmimi'];

function filtrat_live(): array { return filtrat_e_paster($_GET); }

/** Vetëm filtrat që i njeh burimi, me vlera të vlefshme. */
function filtrat_e_paster(array $nga): array
{
    $f = [];
    foreach (FILTRAT as $k) $f[$k] = is_string($nga[$k] ?? null) ? mb_substr($nga[$k], 0, 40) : '';
    foreach (['viti', 'viti_deri', 'km_nga', 'km', 'cmimi_nga', 'cmimi'] as $k) $f[$k] = preg_match('/^\d{1,7}$/', $f[$k]) ? $f[$k] : '';
    if (!isset(modelet()[$f['marka']])) $f['marka'] = $f['modeli'] = '';
    if ($f['modeli'] !== '' && !in_array($f['modeli'], modelet()[$f['marka']], true)) $f['modeli'] = '';
    if (!isset(KARBURANTI_BURIMI[$f['karburanti']])) $f['karburanti'] = '';
    if (!isset(MOTORET[$f['motori']])) $f['motori'] = '';
    return $f;
}

/** "BMW X5, Dizel, nga viti 2020, deri 40.000 €" */
function kerkimi_me_fjale(array $f): string
{
    return implode(', ', array_filter([trim(emri_bukur($f['marka']) . ' ' . emri_bukur($f['modeli'])), $f['karburanti'], MOTORET[$f['motori']] ?? '',
        $f['viti'] ? 'nga viti ' . $f['viti'] : '', $f['viti_deri'] ? 'deri në vitin ' . $f['viti_deri'] : '', $f['km_nga'] ? 'nga ' . numri($f['km_nga']) . ' km' : '', $f['km'] ? 'deri ' . numri($f['km']) . ' km' : '',
        $f['cmimi_nga'] ? 'nga ' . euro($f['cmimi_nga']) : '', $f['cmimi'] ? 'deri ' . euro($f['cmimi']) : '']));
}

/** Kur s'ka rezultate, lirohen filtrat me radhë. Kthen [veturat, çka u hoq]. */
function te_afertat(array $f): array
{
    $hequr = [];
    foreach ([['kilometrat, viti dhe çmimi', ['km', 'km_nga', 'viti', 'viti_deri', 'cmimi', 'cmimi_nga']], ['karburanti dhe motori', ['karburanti', 'motori']], ['modeli', ['modeli']]] as [$e, $ks]) {
        if (!array_filter(array_intersect_key($f, array_flip($ks)))) continue;
        foreach ($ks as $k) $f[$k] = '';
        $hequr[] = $e;
        if (!array_filter($f)) break;
        $r = live_kerko($f);
        if ($r && $r['veturat']) return [array_slice($r['veturat'], 0, 6), $hequr];
    }
    return [[], []];
}

function faqja_veturat(): void
{
    $f = filtrat_live();
    $faqja = min(6000, max(1, (int) ($_GET['faqja'] ?? 1)));
    $r = live_kerko($f, $faqja);
    $d = ['titulli' => $f['marka'] ? trim(emri_bukur($f['marka']) . ' ' . emri_bukur($f['modeli'])) . ' nga Korea' : 'Veturat', 'f' => $f, 'faqja' => $faqja, 'afer' => [], 'hequr' => [], 'rezerve' => !$r];
    if (!$r) {
        [$l, $n] = veturat(['marka' => $f['marka'], 'karburanti' => $f['karburanti'], 'viti' => $f['viti'], 'km' => $f['km'], 'cmimi' => $f['cmimi']], $faqja, 30);
        $r = ['veturat' => $l, 'sa' => $n, 'sakte' => true, 'faqet' => max(1, (int) ceil($n / 30))];
    } elseif (!$r['veturat'] && $faqja === 1) [$d['afer'], $d['hequr']] = te_afertat($f);
    // Pa filtra: së pari të zgjedhurat tona, pastaj krejt të tjerat
    if (!array_filter($f) && $faqja === 1 && !$d['rezerve']) {
        [$z] = veturat([], 1, 24);
        $kemi = array_column($z, 'encar_id');
        $r['veturat'] = [...$z, ...array_filter($r['veturat'], fn($v) => !in_array($v['encar_id'], $kemi))];
    }
    pamja('veturat', $d + ['veturat' => $r['veturat'], 'n' => $r['sa'], 'sakte' => $r['sakte'], 'faqet' => $r['faqet']]);
}

/** Vetura nga kërkimi: ruhet te ne dhe hapet me adresën e vet. */
function faqja_live(int $encar): never
{
    $id = live_vetura($encar);
    if (!$id) gabim(404, 'Kjo veturë nuk u hap', 'Ndoshta është shitur, ose lidhja me Korenë është e ngadaltë. Provoni përsëri pas pak.');
    shko(lidhja(vetura($id)));
}

function faqja_vetura(int $id): void
{
    $v = vetura($id);
    if ($v && !$v['dore'] && $v['encar_id']) { live_vetura((int) $v['encar_id']); $v = vetura($id); }
    if (!$v || $v['statusi'] === 'fshehur') gabim(404, 'Kjo veturë nuk është më', 'Shikoni veturat e tjera në Kore.');
    if (parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH) !== lidhja($v)) shko(lidhja($v));
    [$r, $rifresko] = raporti_ruajtur(id_raporti($v) ?: null);
    pamja('vetura', ['titulli' => $v['emri'] . ' ' . $v['viti'], 'v' => $v, 'raporti' => $r, 'rifresko' => $rifresko, 'og' => $v['fotot'] ? foto_url($v, $v['fotot'][0]) : null]);
}

/** Raporti i ruajtur, ose i marrë tani nga Encar. */
function merr_raportin(array $v): ?array
{
    if (!id_raporti($v)) return null;
    [$r, $rifresko] = raporti_ruajtur(id_raporti($v));
    if ($rifresko && kufizo('raporti', 40, 3600)) $r = encar_raporti(id_raporti($v));
    if ($r) pyet('UPDATE veturat SET aksident=? WHERE id=?', [(int) $r['aksident'], $v['id']]);
    return $r;
}

/** Thirret nga shfletuesi, që faqja të mos presë Encar-in. */
function faqja_raporti(int $id): never
{
    $v = vetura($id);
    if (!$v || !id_raporti($v) || $v['statusi'] === 'fshehur') json(['ok' => false], 404);
    $r = merr_raportin($v);
    if (!$r) json(['ok' => false]);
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

function ruaj_kerkesen(bool $nga_app = false): never
{
    if (!$nga_app) kontrollo_csrf(); // aplikacioni nuk ka cookie, prandaj s'ka çka të falsifikohet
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
    njofto_adminin($emri, $v['emri'] ?? '', $mes, $lloji);
    $t = $v ? "Përshëndetje, jam $emri. Jam i interesuar për " . $v['emri'] . ' ' . $v['viti'] . ': ' . adresa_baze() . lidhja($v) : "Përshëndetje, jam $emri. $mes";
    json(['ok' => true, 'wa' => wa($t)]);
}

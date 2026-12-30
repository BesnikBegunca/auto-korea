<?php
/** API për aplikacionin e telefonit. Gjithçka JSON; admini me token. */

const HAPAT = ['Kontrata u nënshkrua', 'U kontrollua dhe u nis', 'Në det, drejt Durrësit', 'Dogana', 'Gati në Prishtinë'];

function api_rruget(string $r, bool $post): never
{
    header('Cache-Control: no-store');
    header('X-Robots-Tag: noindex');
    $_SERVER['HTTP_ACCEPT'] = 'application/json';
    if ($post && !$_POST) {
        $b = json_decode((string) file_get_contents('php://input', false, null, 0, 200000), true);
        $_POST = is_array($b) ? $b : [];
    }
    if (str_starts_with($r, '/admin/')) api_admin(substr($r, 6), $post);
    match (true) {
        $r === '/ballina' => api_ballina(),
        $r === '/veturat' => api_veturat(),
        (bool) preg_match('#^/vetura/(e?)(\d{1,9})$#', $r, $m) => api_vetura($m[1] === 'e' ? live_vetura((int) $m[2]) : (int) $m[2]),
        (bool) preg_match('#^/raporti/(\d{1,9})$#', $r, $m) => api_raporti((int) $m[1]),
        $r === '/cmimet' && $post => api_cmimet(),
        $r === '/kerkesa' && $post => ruaj_kerkesen(true),
        $r === '/porosia' && $post => api_porosia(),
        $r === '/porosia/fatura' && $post => api_fatura(),
        $r === '/porosia/karta' && $post => api_karta(),
        $r === '/pajisja' && $post => api_pajisja(),
        $r === '/pajisja/hiq' && $post => api_pajisja_hiq(),
        default => json(['ok' => false, 'gabimi' => 'Nuk u gjet.'], 404),
    };
    exit;
}

function vetura_json(array $v): array
{
    return ['id' => $v['id'] === null ? null : (int) $v['id'], 'encar_id' => $v['encar_id'] === null ? null : (int) $v['encar_id'], 'marka' => $v['marka'], 'emri' => $v['emri'], 'viti' => (int) $v['viti'], 'km' => (int) $v['km'],
        'karburanti' => $v['karburanti'], 'cmimi' => (int) $v['cmimi'], 'dogana' => $v['dogana'] === null ? null : (int) $v['dogana'], 'statusi' => $v['statusi'], 'aksident' => $v['aksident'] === null ? null : (bool) $v['aksident'],
        'fotot' => array_map(fn($f) => is_string($f) ? adresa_baze() . $f : foto_url($v, $f, 1200), $v['fotot'])];
}

function api_ballina(): never
{
    [$l] = veturat([], 1, 8);
    $c = [];
    foreach (['telefoni', 'whatsapp', 'adresa', 'harta', 'instagram', 'tiktok', 'norma', 'dorezuar'] as $k) $c[$k] = cilesimi($k);
    json(['ok' => true, 'demo' => eshte_demo(), 'veturat' => array_map('vetura_json', $l), 'cilesimet' => $c,
        'markat' => array_map(fn($k, $m) => ['id' => $k, 'emri' => emri_bukur($k), 'modelet' => array_map(fn($x) => ['id' => $x, 'emri' => emri_bukur($x)], $m)], array_keys(modelet()), modelet()),
        'karburantet' => array_keys(KARBURANTI_BURIMI), 'hapat' => HAPAT]);
}

function api_veturat(): never
{
    $f = filtrat_live();
    $faqja = min(6000, max(1, (int) ($_GET['faqja'] ?? 1)));
    $r = live_kerko($f, $faqja);
    $afer = $hequr = [];
    if (!$r) {
        [$l, $n] = veturat(['marka' => $f['marka'], 'karburanti' => $f['karburanti'], 'viti' => $f['viti'], 'km' => $f['km'], 'cmimi' => $f['cmimi']], $faqja, 30);
        json(['ok' => true, 'rezerve' => true, 'veturat' => array_map('vetura_json', $l), 'sa' => $n, 'sakte' => true, 'faqet' => max(1, (int) ceil($n / 30)), 'afer' => [], 'hequr' => []]);
    }
    if (!$r['veturat'] && $faqja === 1) [$afer, $hequr] = te_afertat($f);
    json(['ok' => true, 'rezerve' => false, 'veturat' => array_map('vetura_json', $r['veturat']), 'sa' => $r['sa'], 'sakte' => $r['sakte'], 'faqet' => $r['faqet'], 'afer' => array_map('vetura_json', $afer), 'hequr' => $hequr]);
}

function api_vetura(?int $id): never
{
    $v = $id ? vetura($id) : null;
    if ($v && !$v['dore'] && $v['encar_id']) { live_vetura((int) $v['encar_id']); $v = vetura($id); }
    if (!$v || $v['statusi'] === 'fshehur') json(['ok' => false, 'gabimi' => 'Kjo veturë nuk është më.'], 404);
    $op = [];
    foreach (OPSIONET as $g => $l) if ($x = array_values(array_intersect($l, $v['opsionet']))) $op[] = ['emri' => $g, 'zerat' => $x];
    json(['ok' => true, 'vetura' => vetura_json($v) + ['motori' => $v['motori'] ? (int) $v['motori'] : null, 'marshi' => $v['marshi'], 'uleset' => $v['uleset'] ? (int) $v['uleset'] : null, 'ngjyra' => $v['ngjyra'],
        'regjistrimi' => $v['regjistrimi'], 'opsionet' => $op, 'ka_raport' => (bool) id_raporti($v), 'lidhja' => adresa_baze() . lidhja($v)]]);
}

function api_raporti(int $id): never
{
    $v = vetura($id);
    $r = $v && $v['statusi'] !== 'fshehur' ? merr_raportin($v) : null;
    if (!$r) json(['ok' => false, 'gabimi' => 'Raporti nuk është i gatshëm tani.']);
    $sh = $r['shenimi']['fjalite'];
    if ($r['shenimi']['ka_tjeter']) $sh[] = 'Ka edhe shënime të tjera në raport. Na pyetni për to.';
    json(['ok' => true, 'raporti' => ['data' => $r['data'], 'numri' => $r['numri'], 'shasia' => $r['shasia'], 'gazrat' => $r['gazrat'], 'kontrolli_deri' => $r['kontrolli_deri'], 'aksident' => $r['aksident'],
        'permbledhja' => $r['permbledhja'], 'pjeset' => $r['pjeset'], 'kontrolli' => $r['kontrolli'], 'shenimi' => implode(' ', $sh), 'foto' => $r['foto']]]);
}

/** Çmimet e tanishme të veturave të ruajtura në telefon. */
function api_cmimet(): never
{
    $o = [];
    $rif = 0;
    foreach (array_slice(array_filter((array) ($_POST['id'] ?? []), 'is_int'), 0, 40) as $id) {
        $v = vetura($id);
        if ($v && !$v['dore'] && $v['encar_id'] && strtotime($v['ndryshuar'] . ' UTC') < time() - BURIMI_VETURA_SEK && $rif++ < 4) { live_vetura((int) $v['encar_id']); $v = vetura($id); }
        $o[] = ['id' => $id, 'cmimi' => $v ? (int) $v['cmimi'] : null, 'statusi' => $v && $v['statusi'] !== 'fshehur' ? $v['statusi'] : 'shitur'];
    }
    json(['ok' => true, 'cmimet' => $o]);
}

/* ------------------------------------------------------------- Porositë */

function kod_i_ri(): string
{
    do { $k = ''; for ($i = 0; $i < 8; $i++) $k .= 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'[random_int(0, 30)]; } while (pyet('SELECT 1 FROM porosite WHERE kodi=?', [$k])->fetchColumn());
    return $k;
}

function porosia_json(array $p, bool $admin = false): array
{
    $o = ['kodi' => $p['kodi'], 'vetura' => $p['vetura_emri'], 'vetura_id' => $p['vetura_id'] === null ? null : (int) $p['vetura_id'], 'cmimi' => $p['cmimi'] === null ? null : (int) $p['cmimi'], 'hapi' => (int) $p['hapi'],
        'datat' => (object) (json_decode($p['datat'], true) ?: []), 'arrin' => $p['arrin'], 'shenimi' => $p['shenimi'], 'fotot' => array_map(fn($f) => str_starts_with($f, '/') ? adresa_baze() . $f : $f, json_decode($p['fotot'], true) ?: []), 'kopertina' => $p['kopertina'],
        'fatura' => ($f = fatura_e_porosise((int) $p['id'])) ? fatura_permbledhje($f) : null];
    return $admin ? $o + ['id' => (int) $p['id'], 'klienti' => $p['klienti'], 'telefoni' => $p['telefoni']] : $o;
}

function porosia_me_kod(): array
{
    if (!kufizo('porosia', 60, 3600)) json(['ok' => false, 'gabimi' => 'Shumë përpjekje. Provoni më vonë.'], 429);
    $k = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', (string) ($_POST['kodi'] ?? '')));
    $p = strlen($k) === 8 ? pyet('SELECT * FROM porosite WHERE kodi=?', [$k])->fetch() : null;
    if (!$p) { usleep(300000); json(['ok' => false, 'gabimi' => 'Ky kod nuk u gjet. Kontrollojeni edhe një herë.'], 404); }
    return $p;
}

function api_porosia(): never { json(['ok' => true, 'porosia' => porosia_json(porosia_me_kod())]); }

function api_fatura(): never
{
    $f = fatura_e_porosise((int) porosia_me_kod()['id']);
    dergo_faturen($f['nr'] ?? '', is_string($_POST['lloji'] ?? null) ? $_POST['lloji'] : '');
}

/** Hap porosi për një veturë; kthen rreshtin. */
function hap_porosi(string $klienti, string $telefoni, ?array $v, ?int $cmimi, ?int $kerkesa = null): array
{
    pyet('INSERT INTO porosite (kodi,klienti,telefoni,vetura_id,vetura_emri,cmimi,kopertina,datat,kerkesa_id) VALUES (?,?,?,?,?,?,?,?,?)', [kod_i_ri(), $klienti, $telefoni, $v['id'] ?? null, $v['emri'] ?? '', $cmimi ?? ($v['cmimi'] ?? null),
        !empty($v['fotot']) ? (is_string($v['fotot'][0]) ? adresa_baze() . $v['fotot'][0] : foto_url($v, $v['fotot'][0], 1200)) : '', json_encode(['0' => date('Y-m-d')]), $kerkesa]);
    return pyet('SELECT * FROM porosite WHERE id=?', [(int) db()->lastInsertId()])->fetch();
}

/** Ndryshon hapin; datat e hapave të ardhshëm hiqen. */
function ndrysho_porosine(int $id, int $hapi, ?string $arrin, ?string $shenimi): ?array
{
    $p = pyet('SELECT * FROM porosite WHERE id=?', [$id])->fetch();
    if (!$p) return null;
    $hapi = fatura_e_porosise($id) ? (int) $p['hapi'] : max(0, min(count(HAPAT) - 1, $hapi)); // me faturë hapi nuk kthehet
    $d = json_decode($p['datat'], true) ?: [];
    for ($i = (int) $p['hapi'] + 1; $i <= $hapi; $i++) $d[(string) $i] ??= date('Y-m-d');
    $d = array_filter($d, fn($k) => (int) $k <= $hapi, ARRAY_FILTER_USE_KEY);
    if ($arrin !== null && $arrin !== '' && !preg_match('/^\d{4}-\d{2}-\d{2}$/', $arrin)) $arrin = $p['arrin'];
    pyet('UPDATE porosite SET hapi=?, datat=?, arrin=?, shenimi=?, ndryshuar=CURRENT_TIMESTAMP WHERE id=?', [$hapi, json_encode((object) $d), $arrin ?? $p['arrin'], $shenimi === null ? $p['shenimi'] : mb_substr(trim($shenimi), 0, 1000), $id]);
    return pyet('SELECT * FROM porosite WHERE id=?', [$id])->fetch();
}

/* --------------------------------------------------------------- Admini */

/** Hyrja e vlefshme e adminit nga telefoni, ose null. Ndryshimi i fjalëkalimit i nxjerr jashtë të gjithë telefonat. */
function admin_token(): ?string
{
    if (!preg_match('/^Bearer ([a-f0-9]{64})$/', $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '', $m)) return null;
    $h = hash('sha256', $m[1]);
    return pyet('SELECT 1 FROM tokenat WHERE token=? AND shenja=? AND perdorur>?', [$h, shenja_adminit(), time() - 60 * 86400])->fetchColumn() ? $h : null;
}

function api_admin(string $r, bool $post): never
{
    if ($r === '/hyr' && $post) {
        if (!kufizo('hyrje', 8, 900)) json(['ok' => false, 'gabimi' => 'Shumë përpjekje. Provoni pas 15 minutash.'], 429);
        if (cilesimi('admin_hash') === '') json(['ok' => false, 'gabimi' => 'Paneli nuk është aktivizuar ende.'], 403);
        if (!password_verify((string) ($_POST['fjalekalimi'] ?? ''), cilesimi('admin_hash'))) json(['ok' => false, 'gabimi' => 'Fjalëkalimi nuk është i saktë.'], 401);
        $t = bin2hex(random_bytes(32));
        pyet('DELETE FROM tokenat WHERE perdorur < ?', [time() - 60 * 86400]);
        pyet('INSERT INTO tokenat VALUES (?,?,?)', [hash('sha256', $t), shenja_adminit(), time()]);
        json(['ok' => true, 'token' => $t]);
    }
    $h = admin_token();
    if (!$h) json(['ok' => false, 'gabimi' => 'Duhet të hyni përsëri.'], 401);
    pyet('UPDATE tokenat SET perdorur=? WHERE token=?', [time(), $h]);
    $i = fn(string $k): ?int => isset($_POST[$k]) && is_numeric($_POST[$k]) ? max(0, min(9999999, (int) $_POST[$k])) : null;

    if ($r === '/dil' && $post) { pyet('DELETE FROM tokenat WHERE token=?', [$h]); json(['ok' => true]); }
    if ($r === '/kerkesat') {
        $l = pyet('SELECT k.*, v.fotot, v.encar_id, v.foto_id FROM kerkesat k LEFT JOIN veturat v ON v.id=k.vetura_id ORDER BY k.id DESC LIMIT 200')->fetchAll();
        $por = pyet('SELECT kerkesa_id, kodi FROM porosite WHERE kerkesa_id IS NOT NULL')->fetchAll(PDO::FETCH_KEY_PAIR);
        json(['ok' => true, 'kerkesat' => array_map(function ($k) use ($por) {
            $f = json_decode($k['fotot'] ?? '[]', true) ?: [];
            return ['id' => (int) $k['id'], 'koha' => $k['krijuar'] . 'Z', 'emri' => $k['emri'], 'telefoni' => $k['telefoni'], 'mesazhi' => $k['mesazhi'], 'lloji' => KERKESA_LLOJET[$k['lloji']] ?? '', 'statusi' => $k['statusi'], 'shenimi' => $k['shenimi'],
                'vetura_id' => $k['vetura_id'] === null ? null : (int) $k['vetura_id'], 'vetura' => $k['vetura_emri'], 'cmimi' => $k['vetura_cmimi'] === null ? null : (int) $k['vetura_cmimi'],
                'foto' => $f ? (is_string($f[0]) ? adresa_baze() . $f[0] : foto_url($k, $f[0], 400)) : null, 'porosia' => $por[$k['id']] ?? null];
        }, $l)]);
    }
    if ($post && preg_match('#^/kerkesat/(\d+)$#', $r, $m)) {
        if (isset(KERKESA_STATUSET[$_POST['statusi'] ?? ''])) pyet('UPDATE kerkesat SET statusi=? WHERE id=?', [$_POST['statusi'], (int) $m[1]]);
        if (is_string($_POST['shenimi'] ?? null)) pyet('UPDATE kerkesat SET shenimi=? WHERE id=?', [mb_substr(trim($_POST['shenimi']), 0, 2000), (int) $m[1]]);
        json(['ok' => true]);
    }
    if ($post && preg_match('#^/kerkesat/(\d+)/porosi$#', $r, $m)) {
        $k = pyet('SELECT * FROM kerkesat WHERE id=?', [(int) $m[1]])->fetch();
        if (!$k) json(['ok' => false, 'gabimi' => 'Kërkesa nuk u gjet.'], 404);
        $p = pyet('SELECT * FROM porosite WHERE kerkesa_id=?', [$k['id']])->fetch() ?: hap_porosi($k['emri'], $k['telefoni'], $k['vetura_id'] ? vetura((int) $k['vetura_id']) : null, $k['vetura_cmimi'] === null ? null : (int) $k['vetura_cmimi'], (int) $k['id']);
        pyet("UPDATE kerkesat SET statusi='proces' WHERE id=?", [$k['id']]);
        json(['ok' => true, 'porosia' => porosia_json($p, true)]);
    }
    if ($r === '/porosite' && $post) {
        $e = numer_ose_null_gjate(is_string($_POST['vetura'] ?? null) ? $_POST['vetura'] : '');
        $v = $e && ($id = live_vetura($e)) ? vetura($id) : null;
        $emri = is_string($_POST['klienti'] ?? null) ? mb_substr(trim($_POST['klienti']), 0, 80) : '';
        if (mb_strlen($emri) < 2) json(['ok' => false, 'gabimi' => 'Shkruani emrin e klientit.'], 422);
        if (!$v) json(['ok' => false, 'gabimi' => 'Vetura nuk u gjet. Ngjisni lidhjen ose ID-në e saj.'], 422);
        json(['ok' => true, 'porosia' => porosia_json(hap_porosi($emri, telefoni_i_paster(is_string($_POST['telefoni'] ?? null) ? $_POST['telefoni'] : '') ?? '', $v, null), true)]);
    }
    if ($post && preg_match('#^/porosite/(\d+)/fatura$#', $r, $m)) {
        $p = pyet('SELECT * FROM porosite WHERE id=?', [(int) $m[1]])->fetch();
        if (!$p) json(['ok' => false, 'gabimi' => 'Porosia nuk u gjet.'], 404);
        try { be_faturen($p, $_POST); } catch (InvalidArgumentException $e) { json(['ok' => false, 'gabimi' => $e->getMessage()], 409); }
        json(['ok' => true, 'porosia' => porosia_json($p, true)]);
    }
    if ($r === '/faturat') json(['ok' => true, 'faturat' => faturat_krejt()]);
    if (preg_match('#^/faturat/(\d{4}-\d{4,})\.(pdf|png)$#', $r, $m)) dergo_faturen($m[1], $m[2]);
    if ($r === '/biznesi') {
        if ($post && ($g = ruaj_biznesin($_POST))) json(['ok' => false, 'gabimi' => $g], 422);
        json(['ok' => true, 'biznesi' => biznesi()]);
    }
    if ($r === '/porosite') json(['ok' => true, 'porosite' => array_map(fn($p) => porosia_json($p, true), pyet('SELECT * FROM porosite ORDER BY hapi=? , id DESC LIMIT 200', [count(HAPAT) - 1])->fetchAll())]);
    if ($post && preg_match('#^/porosite/(\d+)$#', $r, $m)) {
        $p = ndrysho_porosine((int) $m[1], $i('hapi') ?? 0, is_string($_POST['arrin'] ?? null) ? $_POST['arrin'] : null, is_string($_POST['shenimi'] ?? null) ? $_POST['shenimi'] : null);
        $p ? json(['ok' => true, 'porosia' => porosia_json($p, true)]) : json(['ok' => false, 'gabimi' => 'Porosia nuk u gjet.'], 404);
    }
    if ($r === '/veturat') {
        $q = is_string($_GET['q'] ?? null) ? mb_substr(trim($_GET['q']), 0, 200) : '';
        // ID ose lidhje: hapet direkt nga kërkimi i plotë
        if (($e = numer_ose_null_gjate($q)) && ($id = live_vetura($e))) $l = [vetura($id)];
        else [$l] = veturat(['q' => $q, 'dore' => ($_GET['dore'] ?? '') === '1' ? '1' : ''], 1, 60, true);
        json(['ok' => true, 'veturat' => array_map(fn($v) => vetura_json($v) + ['dore' => (bool) $v['dore']], $l)]);
    }
    if ($post && preg_match('#^/veturat/(\d+)$#', $r, $m)) {
        $v = vetura((int) $m[1]);
        $c = $i('cmimi');
        if (!$v) json(['ok' => false, 'gabimi' => 'Vetura nuk u gjet.'], 404);
        if (!$c) json(['ok' => false, 'gabimi' => 'Shkruani çmimin.'], 422);
        ndrysho_cmimin((int) $v['id'], $c, array_key_exists('dogana', $_POST) ? $i('dogana') : ($v['dogana'] === null ? null : (int) $v['dogana']));
        if (isset(STATUSET[$_POST['statusi'] ?? '']) && $_POST['statusi'] !== $v['statusi']) pyet('UPDATE veturat SET statusi=?, dore=1 WHERE id=?', [$_POST['statusi'], $v['id']]);
        json(['ok' => true, 'vetura' => vetura_json(vetura((int) $v['id'])) + ['dore' => true]]);
    }
    json(['ok' => false, 'gabimi' => 'Nuk u gjet.'], 404);
}
function shenja_adminit(): string { return substr(hash('sha256', cilesimi('admin_hash')), 0, 32); }

<?php
/** Paneli i administratorit: veturat, çmimet, kërkesat dhe cilësimet. */

function admin_hyre(): bool
{
    nis_sesionin();
    if (empty($_SESSION['admin']) || ($_SESSION['fundit'] ?? 0) < time() - 43200) return false;
    // Ndryshimi i fjalëkalimit i mbyll sesionet e tjera
    if (!hash_equals((string) ($_SESSION['shenja'] ?? ''), substr(hash('sha256', cilesimi('admin_hash')), 0, 32))) return false;
    $_SESSION['fundit'] = time();
    return true;
}

function admin_hyr(): void
{
    session_regenerate_id(true);
    $_SESSION = ['admin' => true, 'fundit' => time(), 'shenja' => substr(hash('sha256', cilesimi('admin_hash')), 0, 32), 'csrf' => bin2hex(random_bytes(24))];
}

/** Aktivizimi hapet vetëm me kodin nga SETUP_KODI, dhe secili kod vlen një herë. */
function aktivizimi_hapur(): bool
{
    $k = (string) getenv('SETUP_KODI');
    return strlen($k) >= 16 && cilesimi('setup_perdorur') !== hash('sha256', $k);
}

function mesazh(?string $m = null, string $lloji = 'mire'): ?array
{
    nis_sesionin();
    if ($m !== null) { $_SESSION['mesazh'] = [$m, $lloji]; return null; }
    $x = $_SESSION['mesazh'] ?? null;
    unset($_SESSION['mesazh']);
    return $x;
}

function admin_pamja(string $e, array $d = []): void { pamja("admin/$e", $d + ['te_reja' => (int) pyet("SELECT COUNT(*) FROM kerkesat WHERE statusi='re'")->fetchColumn()], 'admin'); }

function admin_rruget(string $r, bool $post): void
{
    header('Cache-Control: no-store');
    header('X-Robots-Tag: noindex, nofollow');
    if ($r === '/aktivizo') { admin_aktivizo($post); return; }
    if ($r === '/hyr') { admin_hyrja($post); return; }
    if (!admin_hyre()) {
        if (str_contains($_SERVER['HTTP_ACCEPT'] ?? '', 'application/json')) json(['ok' => false, 'gabimi' => 'Duhet të hyni përsëri.'], 401);
        shko('/admin/hyr');
    }
    if ($post) kontrollo_csrf();
    match (true) {
        $r === '/dil' && $post => (function () { $_SESSION = []; session_destroy(); shko('/admin/hyr'); })(),
        $r === '/' => admin_pasqyra(),
        $r === '/veturat' => admin_veturat(),
        $r === '/veturat/cmimi' && $post => admin_cmimi(),
        $r === '/veturat/cmimet' && $post => admin_cmimet(),
        $r === '/veturat/gjej' && $post => admin_gjej(),
        $r === '/veturat/re' => admin_vetura(null, $post),
        (bool) preg_match('#^/veturat/(\d+)$#', $r, $m) => admin_vetura((int) $m[1], $post),
        (bool) preg_match('#^/veturat/(\d+)/fshi$#', $r, $m) && $post => admin_fshi((int) $m[1]),
        $r === '/foto' && $post => admin_foto(),
        $r === '/kerkesat' => admin_kerkesat(),
        $r === '/kerkesat.csv' => admin_csv(),
        (bool) preg_match('#^/kerkesat/(\d+)$#', $r, $m) && $post => admin_kerkesa((int) $m[1]),
        $r === '/porosite' => admin_porosite($post),
        $r === '/faturat' => admin_faturat($post),
        (bool) preg_match('#^/faturat/(\d{4}-\d{4,})\.pdf$#', $r, $m) => dergo_faturen($m[1], 'pdf'),
        (bool) preg_match('#^/porosite/(\d+)$#', $r, $m) && $post => admin_porosia((int) $m[1]),
        $r === '/cilesimet' => admin_cilesimet($post),
        default => gabim(404, 'Kjo faqe nuk ekziston', ''),
    };
}

/* ---------------------------------------------------------------- Hyrja */

function kontrollo_fjalekalimin(string $a): ?string
{
    if (mb_strlen($a) < 10) return 'Fjalëkalimi duhet të ketë të paktën 10 shenja.';
    if (strlen($a) > 72) return 'Fjalëkalimi është tepër i gjatë.';
    return null;
}

function admin_aktivizo(bool $post): void
{
    $kodi = (string) ($_POST['kodi'] ?? $_GET['kodi'] ?? '');
    header('Referrer-Policy: no-referrer');
    if (!aktivizimi_hapur()) gabim(410, 'Llogaria është aktivizuar', 'Hyni me fjalëkalimin tuaj te /admin.');
    $g = null;
    if ($post) {
        kontrollo_csrf();
        if (!kufizo('aktivizo', 10, 3600)) gabim(429, 'Shumë përpjekje', 'Provoni përsëri pas një ore.');
        if (!hash_equals((string) getenv('SETUP_KODI'), $kodi)) $g = 'Kodi i aktivizimit nuk është i saktë.';
        elseif (!($g = kontrollo_fjalekalimin((string) ($_POST['fjalekalimi'] ?? '')))) {
            ruaj_cilesimin('admin_hash', password_hash((string) $_POST['fjalekalimi'], PASSWORD_DEFAULT));
            ruaj_cilesimin('setup_perdorur', hash('sha256', (string) getenv('SETUP_KODI')));
            admin_hyr();
            mesazh('Llogaria u aktivizua. Mirë se vini.');
            shko('/admin');
        }
    }
    pamja('admin/aktivizo', ['kodi' => $kodi, 'g' => $g], 'hyrja');
}

function admin_hyrja(bool $post): void
{
    if (admin_hyre()) shko('/admin');
    $g = null;
    if ($post) {
        kontrollo_csrf();
        if (!kufizo('hyrje', 8, 900)) $g = 'Shumë përpjekje. Provoni përsëri pas 15 minutash.';
        elseif (password_verify((string) ($_POST['fjalekalimi'] ?? ''), cilesimi('admin_hash') ?: password_hash(random_bytes(8), PASSWORD_DEFAULT))) { admin_hyr(); shko('/admin'); }
        else $g = 'Fjalëkalimi nuk është i saktë.';
    }
    pamja('admin/hyr', ['g' => $g, 'gati' => cilesimi('admin_hash') !== ''], 'hyrja');
}

/* -------------------------------------------------------------- Pasqyra */

function admin_pasqyra(): void
{
    admin_pamja('pasqyra', [
        'titulli' => 'Pasqyra',
        'statuset' => pyet('SELECT statusi, COUNT(*) FROM veturat GROUP BY statusi')->fetchAll(PDO::FETCH_KEY_PAIR),
        'kerkesat' => pyet("SELECT * FROM kerkesat ORDER BY statusi='re' DESC, id DESC LIMIT 6")->fetchAll(),
        'java' => (int) pyet("SELECT COUNT(*) FROM kerkesat WHERE krijuar > datetime('now','-7 days')")->fetchColumn(),
        'cmimet' => pyet('SELECT c.*, v.emri FROM cmimet c JOIN veturat v ON v.id=c.vetura_id ORDER BY c.id DESC LIMIT 6')->fetchAll(),
        'kerkuara' => pyet("SELECT v.id, v.emri, v.cmimi, COUNT(*) n FROM kerkesat k JOIN veturat v ON v.id=k.vetura_id GROUP BY v.id ORDER BY n DESC, v.id LIMIT 5")->fetchAll(),
    ]);
}

/* -------------------------------------------------------------- Veturat */

function numer_ose_null($s): ?int
{
    $s = preg_replace('/[^\d]/', '', is_string($s) ? $s : '');
    return $s === '' ? null : min((int) $s, 9999999);
}

function admin_veturat(): void
{
    $f = filtrat_nga_url() + ['statusi' => is_string($_GET['statusi'] ?? null) ? $_GET['statusi'] : '', 'dore' => ($_GET['dore'] ?? '') === '1' ? '1' : ''];
    $faqja = max(1, (int) ($_GET['faqja'] ?? 1));
    [$l, $n] = veturat($f, $faqja, 25, true);
    admin_pamja('veturat', ['titulli' => 'Veturat', 'f' => $f, 'veturat' => $l, 'n' => $n, 'faqja' => $faqja, 'faqet' => max(1, (int) ceil($n / 25)), 'markat' => markat(true)]);
}

/** Hap për ndryshim cilëndo veturë të kërkimit, me ID ose lidhje. */
function admin_gjej(): never
{
    $e = numer_ose_null_gjate((string) ($_POST['id'] ?? ''));
    $id = $e ? live_vetura($e) : null;
    if ($id) shko("/admin/veturat/$id");
    mesazh($e ? 'Vetura nuk u gjet te auto-korea.com. Mund ta shtoni me dorë.' : 'Shkruani ID-në ose lidhjen e veturës.', 'keq');
    shko('/admin/veturat');
}

/** Ruajtja e shpejtë nga lista. */
function admin_cmimi(): never
{
    $id = (int) ($_POST['id'] ?? 0);
    $v = vetura($id);
    $c = numer_ose_null($_POST['cmimi'] ?? '');
    if (!$v) json(['ok' => false, 'gabimi' => 'Vetura nuk u gjet.'], 404);
    if (!$c) json(['ok' => false, 'gabimi' => 'Shkruani çmimin.'], 422);
    $d = numer_ose_null($_POST['dogana'] ?? '');
    ndrysho_cmimin($id, $c, $d);
    if (isset(STATUSET[$_POST['statusi'] ?? ''])) if ($_POST['statusi'] !== $v['statusi']) pyet('UPDATE veturat SET statusi=?, dore=1 WHERE id=?', [$_POST['statusi'], $id]);
    json(['ok' => true, 'totali' => euro($c + (int) $d)]);
}

/** Ndryshimi i shumë çmimeve bashkë: së pari shihet, pastaj konfirmohet. */
function admin_cmimet(): void
{
    $marka = (string) ($_POST['marka'] ?? '');
    $vlera = (float) str_replace(',', '.', (string) ($_POST['vlera'] ?? '0'));
    $njesia = ($_POST['njesia'] ?? '') === 'perqind' ? 'perqind' : 'euro';
    $shenja = ($_POST['shenja'] ?? '') === 'ul' ? -1 : 1;
    if ($vlera <= 0 || ($njesia === 'perqind' && $vlera > 50) || $vlera > 20000) { mesazh('Shkruani një vlerë të vlefshme (deri në 50% ose 20.000 €).', 'keq'); shko('/admin/veturat'); }
    $l = pyet("SELECT id, emri, viti, cmimi, dogana FROM veturat WHERE statusi IN ('aktive','rezervuar')" . ($marka !== '' ? ' AND marka=?' : '') . ' ORDER BY emri', $marka !== '' ? [$marka] : [])->fetchAll();
    foreach ($l as &$v) {
        $r = $njesia === 'perqind' ? $v['cmimi'] * (1 + $shenja * $vlera / 100) : $v['cmimi'] + $shenja * $vlera;
        $v['ri'] = max(100, (int) (round($r / 100) * 100));
    }
    unset($v);
    if (($_POST['konfirmo'] ?? '') === '1') {
        // Kontrollohet që asgjë s'ka ndryshuar që nga pamja paraprake
        if (!hash_equals(cmimet_shenja($l), (string) ($_POST['shenja_l'] ?? ''))) { mesazh('Çmimet kanë ndryshuar ndërkohë. Shikojeni edhe një herë.', 'keq'); shko('/admin/veturat'); }
        db()->beginTransaction();
        $n = 0;
        foreach ($l as $v) $n += (int) ndrysho_cmimin((int) $v['id'], $v['ri'], $v['dogana'] === null ? null : (int) $v['dogana']);
        db()->commit();
        mesazh("U ndryshuan çmimet e $n veturave.");
        shko(me_parametra('/admin/veturat', ['marka' => $marka]));
    }
    admin_pamja('cmimet', ['titulli' => 'Kontrollo çmimet e reja', 'l' => $l, 'p' => ['marka' => $marka, 'vlera' => (string) ($_POST['vlera'] ?? ''), 'njesia' => $njesia, 'shenja' => $shenja < 0 ? 'ul' : 'rrit'], 'shenja_l' => cmimet_shenja($l)]);
}
function cmimet_shenja(array $l): string { return hash('sha256', json_encode(array_map(fn($v) => [$v['id'], $v['cmimi'], $v['ri']], $l))); }

function admin_vetura(?int $id, bool $post): void
{
    $v = $id ? vetura($id) : ['id' => null, 'encar_id' => null, 'foto_id' => null, 'marka' => '', 'emri' => '', 'viti' => (int) date('Y') - 5, 'km' => 0, 'karburanti' => 'Dizel', 'marshi' => 'Automatik', 'motori' => null, 'uleset' => 5, 'ngjyra' => '', 'regjistrimi' => '', 'cmimi' => 0, 'dogana' => null, 'statusi' => 'aktive', 'ballina' => 0, 'opsionet' => [], 'fotot' => []];
    if (!$v) gabim(404, 'Vetura nuk u gjet', '');
    $g = [];
    if ($post) {
        $t = fn(string $k, int $n = 80) => mb_substr(trim(is_string($_POST[$k] ?? null) ? $_POST[$k] : ''), 0, $n);
        $vj = $v;
        $v = ['marka' => $t('marka', 40), 'emri' => $t('emri', 120), 'viti' => (int) $t('viti'), 'km' => numer_ose_null($t('km')) ?? 0,
            'karburanti' => in_array($t('karburanti'), KARBURANTET, true) ? $t('karburanti') : '', 'marshi' => $t('marshi', 20), 'motori' => numer_ose_null($t('motori')),
            'uleset' => numer_ose_null($t('uleset')), 'ngjyra' => $t('ngjyra', 30), 'regjistrimi' => $t('regjistrimi', 10), 'encar_id' => numer_ose_null_gjate($t('encar_id', 400)), 'foto_id' => numer_ose_null_gjate($t('foto_id', 400)),
            'cmimi' => numer_ose_null($t('cmimi')) ?? 0, 'dogana' => numer_ose_null($t('dogana')), 'statusi' => isset(STATUSET[$t('statusi')]) ? $t('statusi') : 'aktive',
            'ballina' => isset($_POST['ballina']) ? 1 : 0,
            'opsionet' => array_values(array_intersect(array_merge(...array_values(OPSIONET)), (array) ($_POST['opsionet'] ?? []))),
            'fotot' => pastro_fotot($t('fotot', 20000))] + $v;
        if ($v['marka'] === '') $g['marka'] = 'Shkruani markën.';
        if ($v['emri'] === '') $g['emri'] = 'Shkruani emrin e veturës.';
        if ($v['viti'] < 1980 || $v['viti'] > (int) date('Y') + 1) $g['viti'] = 'Viti nuk është i saktë.';
        if ($v['cmimi'] < 1) $g['cmimi'] = 'Shkruani çmimin.';
        if ($v['regjistrimi'] !== '' && !preg_match('/^\d{2}\.\d{2}\.\d{4}$/', $v['regjistrimi'])) $g['regjistrimi'] = 'Shkruajeni si 31.12.2020.';
        if ($v['encar_id'] && pyet('SELECT 1 FROM veturat WHERE encar_id=? AND id IS NOT ?', [$v['encar_id'], $id])->fetchColumn()) $g['encar_id'] = 'Kjo veturë është shtuar tashmë.';
        if (!$g) {
            $a = [$v['foto_id'], $v['encar_id'], $v['marka'], $v['emri'], $v['viti'], $v['km'], $v['karburanti'], $v['marshi'], $v['motori'], $v['uleset'], $v['ngjyra'], $v['regjistrimi'], $v['statusi'], $v['ballina'], json_encode($v['opsionet'], JSON_UNESCAPED_UNICODE), json_encode($v['fotot'])];
            db()->beginTransaction();
            if ($id) {
                pyet('UPDATE veturat SET foto_id=?,encar_id=?,marka=?,emri=?,viti=?,km=?,karburanti=?,marshi=?,motori=?,uleset=?,ngjyra=?,regjistrimi=?,statusi=?,ballina=?,opsionet=?,fotot=?,dore=1,ndryshuar=CURRENT_TIMESTAMP WHERE id=?', [...$a, $id]);
                if (id_raporti($vj) !== id_raporti($v)) pyet('UPDATE veturat SET aksident=NULL WHERE id=?', [$id]);
                ndrysho_cmimin($id, $v['cmimi'], $v['dogana']);
            } else {
                pyet('INSERT INTO veturat (foto_id,encar_id,marka,emri,viti,km,karburanti,marshi,motori,uleset,ngjyra,regjistrimi,statusi,ballina,opsionet,fotot,cmimi,dogana) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)', [...$a, $v['cmimi'], $v['dogana']]);
                $id = (int) db()->lastInsertId();
            }
            db()->commit();
            mesazh('Vetura u ruajt.');
            shko("/admin/veturat/$id");
        }
        http_response_code(422);
    }
    admin_pamja('vetura', ['titulli' => $id ? $v['emri'] : 'Shto veturë', 'v' => $v, 'g' => $g, 'markat' => array_keys(markat(true)),
        'historia' => $id ? pyet('SELECT * FROM cmimet WHERE vetura_id=? ORDER BY id DESC LIMIT 20', [$id])->fetchAll() : [],
        'kerkesat' => $id ? (int) pyet('SELECT COUNT(*) FROM kerkesat WHERE vetura_id=?', [$id])->fetchColumn() : 0]);
}
function numer_ose_null_gjate(string $s): ?int { return preg_match('/(\d{7,9})/', $s, $m) ? (int) $m[1] : null; }

function pastro_fotot(string $j): array
{
    $o = [];
    foreach (is_array($x = json_decode($j, true)) ? $x : [] as $f) {
        if (is_int($f) && $f > 0 && $f < 200) $o[] = $f;
        elseif (is_string($f) && preg_match('#^/foto/[a-f0-9]{32}\.(jpg|png|webp)$#', $f)) $o[] = $f;
    }
    return array_slice(array_values(array_unique($o, SORT_REGULAR)), 0, 60);
}

function admin_fshi(int $id): never
{
    $v = vetura($id);
    if ($v) {
        pyet('DELETE FROM veturat WHERE id=?', [$id]);
        foreach ($v['fotot'] as $f) if (is_string($f)) @unlink(dosja_te_dhenave() . $f);
        mesazh($v['emri'] . ' u fshi.');
    }
    shko('/admin/veturat');
}

function admin_foto(): never
{
    $f = $_FILES['foto'] ?? null;
    if (!$f || $f['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($f['tmp_name'])) json(['ok' => false, 'gabimi' => 'Fotoja nuk u ngarkua.'], 422);
    if ($f['size'] > 8 * 1024 * 1024) json(['ok' => false, 'gabimi' => 'Fotoja është më e madhe se 8 MB.'], 422);
    $i = @getimagesize($f['tmp_name']);
    $pr = [IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png', IMAGETYPE_WEBP => 'webp'][$i[2] ?? 0] ?? null;
    if (!$pr) json(['ok' => false, 'gabimi' => 'Lejohen vetëm foto JPG, PNG ose WebP.'], 422);
    $e = bin2hex(random_bytes(16)) . ".$pr";
    if (!move_uploaded_file($f['tmp_name'], dosja_te_dhenave() . "/foto/$e")) json(['ok' => false, 'gabimi' => 'Fotoja nuk u ruajt.'], 500);
    json(['ok' => true, 'foto' => "/foto/$e"]);
}

/* ------------------------------------------------------------- Kërkesat */

function kerkesat_filtri(array &$a): string
{
    $w = [];
    if (isset(KERKESA_STATUSET[$_GET['statusi'] ?? ''])) { $w[] = 'k.statusi=?'; $a[] = $_GET['statusi']; }
    if (is_string($_GET['q'] ?? null) && trim($_GET['q']) !== '') { $x = '%' . addcslashes(trim($_GET['q']), '%_\\') . '%'; $w[] = "(k.emri LIKE ? ESCAPE '\\' OR k.telefoni LIKE ? ESCAPE '\\' OR k.vetura_emri LIKE ? ESCAPE '\\' OR k.mesazhi LIKE ? ESCAPE '\\')"; array_push($a, $x, $x, $x, $x); }
    return $w ? ' WHERE ' . implode(' AND ', $w) : '';
}

function admin_kerkesat(): void
{
    $a = [];
    $w = kerkesat_filtri($a);
    $faqja = max(1, (int) ($_GET['faqja'] ?? 1));
    $n = (int) pyet("SELECT COUNT(*) FROM kerkesat k$w", $a)->fetchColumn();
    admin_pamja('kerkesat', ['titulli' => 'Kërkesat', 'n' => $n, 'faqja' => $faqja, 'faqet' => max(1, (int) ceil($n / 20)),
        'l' => pyet("SELECT k.*, v.cmimi cmimi_tani, v.statusi v_statusi FROM kerkesat k LEFT JOIN veturat v ON v.id=k.vetura_id$w ORDER BY k.id DESC LIMIT 20 OFFSET " . ($faqja - 1) * 20, $a)->fetchAll(),
        'numrat' => pyet('SELECT statusi, COUNT(*) FROM kerkesat GROUP BY statusi')->fetchAll(PDO::FETCH_KEY_PAIR)]);
}

function admin_kerkesa(int $id): never
{
    $js = str_contains($_SERVER['HTTP_ACCEPT'] ?? '', 'application/json');
    if (($_POST['veprimi'] ?? '') === 'fshi') { pyet('DELETE FROM kerkesat WHERE id=?', [$id]); mesazh('Kërkesa u fshi.'); if ($js) json(['ok' => true]); shko('/admin/kerkesat'); }
    if (isset(KERKESA_STATUSET[$_POST['statusi'] ?? ''])) pyet('UPDATE kerkesat SET statusi=? WHERE id=?', [$_POST['statusi'], $id]);
    if (is_string($_POST['shenimi'] ?? null)) pyet('UPDATE kerkesat SET shenimi=? WHERE id=?', [mb_substr(trim($_POST['shenimi']), 0, 2000), $id]);
    if ($js) json(['ok' => true, 'te_reja' => (int) pyet("SELECT COUNT(*) FROM kerkesat WHERE statusi='re'")->fetchColumn()]);
    mesazh('Kërkesa u ruajt.');
    shko('/admin/kerkesat');
}

function admin_csv(): never
{
    $a = [];
    $w = kerkesat_filtri($a);
    header('Content-Type: text/csv; charset=utf-8');
    header('Content-Disposition: attachment; filename="kerkesat-' . date('Y-m-d') . '.csv"');
    $o = fopen('php://output', 'w');
    fwrite($o, "\xEF\xBB\xBF");
    $rr = fn(array $x) => fputcsv($o, array_map(fn($c) => preg_match('/^[=+\-@\t\r]/', (string) $c) ? "'" . $c : $c, $x), ';', '"', '');
    $rr(['Data', 'Emri', 'Telefoni', 'Lloji', 'Vetura', 'Çmimi', 'Mesazhi', 'Statusi', 'Shënimi']);
    foreach (pyet("SELECT k.* FROM kerkesat k$w ORDER BY k.id DESC", $a) as $k) $rr([koha($k['krijuar']), $k['emri'], $k['telefoni'], KERKESA_LLOJET[$k['lloji']] ?? '', $k['vetura_emri'], $k['vetura_cmimi'], $k['mesazhi'], KERKESA_STATUSET[$k['statusi']] ?? '', $k['shenimi']]);
    exit;
}

function koha(string $utc, string $f = 'd.m.Y H:i'): string { return (new DateTime($utc, new DateTimeZone('UTC')))->setTimezone(new DateTimeZone('Europe/Belgrade'))->format($f); }

/* ------------------------------------------------------------- Porositë */

function admin_porosite(bool $post): void
{
    if ($post) {
        $k = (int) ($_POST['kerkesa'] ?? 0) ? pyet('SELECT * FROM kerkesat WHERE id=?', [(int) $_POST['kerkesa']])->fetch() : null;
        if ($k) {
            $p = pyet('SELECT * FROM porosite WHERE kerkesa_id=?', [$k['id']])->fetch() ?: hap_porosi($k['emri'], $k['telefoni'], $k['vetura_id'] ? vetura((int) $k['vetura_id']) : null, $k['vetura_cmimi'] === null ? null : (int) $k['vetura_cmimi'], (int) $k['id']);
            pyet("UPDATE kerkesat SET statusi='proces' WHERE id=?", [$k['id']]);
        } else {
            $e = numer_ose_null_gjate((string) ($_POST['vetura'] ?? ''));
            $v = $e && ($id = live_vetura($e)) ? vetura($id) : null;
            $emri = mb_substr(trim((string) ($_POST['klienti'] ?? '')), 0, 80);
            if ($emri === '' || !$v) { mesazh('Shkruani emrin e klientit dhe ID-në ose lidhjen e veturës.', 'keq'); shko('/admin/porosite'); }
            $p = hap_porosi($emri, telefoni_i_paster((string) ($_POST['telefoni'] ?? '')) ?? '', $v, null);
        }
        mesazh('Porosia u hap. Kodi për klientin: ' . $p['kodi']);
        shko('/admin/porosite#p' . $p['id']);
    }
    admin_pamja('porosite', ['titulli' => 'Porositë', 'l' => pyet('SELECT * FROM porosite ORDER BY hapi=?, id DESC LIMIT 200', [count(HAPAT) - 1])->fetchAll()]);
}

function admin_faturat(bool $post): void
{
    if ($post) { $g = ruaj_biznesin($_POST); mesazh($g ?? 'Të dhënat u ruajtën.', $g ? 'keq' : 'mire'); shko('/admin/faturat'); }
    admin_pamja('faturat', ['titulli' => 'Faturat', 'l' => faturat_krejt(), 'b' => biznesi()]);
}

function admin_porosia(int $id): never
{
    if (($_POST['veprimi'] ?? '') === 'fshi') { pyet('DELETE FROM porosite WHERE id=?', [$id]); mesazh('Porosia u fshi.'); shko('/admin/porosite'); }
    if (($_POST['veprimi'] ?? '') === 'fatura') {
        $p = pyet('SELECT * FROM porosite WHERE id=?', [$id])->fetch();
        $n = fn(string $k) => preg_replace('/\D/', '', (string) ($_POST[$k] ?? ''));
        try { if ($p) { $f = be_faturen($p, ['cmimi' => $n('cmimi'), 'dogana' => $n('dogana')]); mesazh('Fatura ' . $f['nr'] . ' u bë.'); } } catch (InvalidArgumentException $e) { mesazh($e->getMessage(), 'keq'); }
        shko("/admin/porosite#p$id");
    }
    $p = ndrysho_porosine($id, (int) ($_POST['hapi'] ?? 0), (string) ($_POST['arrin'] ?? ''), (string) ($_POST['shenimi'] ?? ''));
    if ($p && !empty($_FILES['fotot']['name'][0])) {
        $f = json_decode($p['fotot'], true) ?: [];
        foreach ($_FILES['fotot']['tmp_name'] as $i => $t) {
            if ($_FILES['fotot']['error'][$i] !== UPLOAD_ERR_OK || !is_uploaded_file($t) || count($f) >= 30) continue;
            $pr = [IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png', IMAGETYPE_WEBP => 'webp'][@getimagesize($t)[2] ?? 0] ?? null;
            $e = bin2hex(random_bytes(16)) . ".$pr";
            if ($pr && move_uploaded_file($t, dosja_te_dhenave() . "/foto/$e")) $f[] = "/foto/$e";
        }
        pyet('UPDATE porosite SET fotot=? WHERE id=?', [json_encode($f), $id]);
    }
    mesazh($p ? 'Porosia u ruajt.' : 'Porosia nuk u gjet.', $p ? 'mire' : 'keq');
    shko("/admin/porosite#p$id");
}

/* ----------------------------------------------------------- Cilësimet */

function admin_cilesimet(bool $post): void
{
    $g = null;
    if ($post && ($_POST['pjesa'] ?? '') === 'fjalekalimi') {
        if (!kufizo('ndrysho', 10, 3600)) $g = 'Shumë përpjekje. Provoni më vonë.';
        elseif (!($g = kontrollo_fjalekalimin((string) ($_POST['fjalekalimi'] ?? '')))) {
            ruaj_cilesimin('admin_hash', password_hash((string) $_POST['fjalekalimi'], PASSWORD_DEFAULT));
            admin_hyr();
            mesazh('Fjalëkalimi u ndryshua.');
            shko('/admin/cilesimet');
        }
    } elseif ($post) {
        $t = fn(string $k) => mb_substr(trim((string) ($_POST[$k] ?? '')), 0, 200);
        $wa = preg_replace('/\D/', '', $t('whatsapp'));
        $no = (float) str_replace(',', '.', $t('norma'));
        $rp = (float) str_replace(',', '.', $t('rregullim_perqind'));
        $re = (int) preg_replace('/[^\d-]/', '', $t('rregullim_euro'));
        if (abs($rp) > 50 || abs($re) > 20000) $g = 'Rregullimi i çmimeve mund të jetë deri në 50% ose 20.000 €.';
        elseif (strlen($wa) < 8) $g = 'Numri i WhatsApp-it duhet me prefiks, p.sh. 38344488978.';
        elseif (!preg_match('#^https://#', $t('harta'))) $g = 'Lidhja e hartës duhet të fillojë me https://';
        elseif ($no <= 0 || $no > 40) $g = 'Norma duhet të jetë mes 0 dhe 40.';
        else {
            foreach (['telefoni', 'adresa', 'harta'] as $k) if ($t($k) !== '') ruaj_cilesimin($k, $t($k));
            ruaj_cilesimin('whatsapp', $wa);
            ruaj_cilesimin('norma', (string) $no);
            ruaj_cilesimin('dorezuar', (string) max(0, (int) preg_replace('/\D/', '', $t('dorezuar'))));
            ruaj_cilesimin('rregullim_perqind', (string) $rp);
            ruaj_cilesimin('rregullim_euro', (string) $re);
            foreach (pyet('SELECT id, cmimi_burimi FROM veturat WHERE dore=0 AND cmimi_burimi>0')->fetchAll() as $v) pyet('UPDATE veturat SET cmimi=? WHERE id=?', [me_rregullim((int) $v['cmimi_burimi']), $v['id']]);
            foreach (['instagram', 'tiktok'] as $k) ruaj_cilesimin($k, preg_replace('/[^A-Za-z0-9._]/', '', ltrim($t($k), '@')));
            mesazh('Cilësimet u ruajtën.');
            shko('/admin/cilesimet');
        }
    }
    admin_pamja('cilesimet', ['titulli' => 'Cilësimet', 'g' => $g, 'pjesa' => $_POST['pjesa'] ?? '']);
}

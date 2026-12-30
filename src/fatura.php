<?php
/**
 * Faturat: PDF me vulë, kod QR dhe nënshkrimin e marrësit (vizaton fatura/fatura.py).
 * Të dhënat e një fature nuk ndryshojnë më; i shtohet vetëm nënshkrimi. Fatura mbetet edhe kur fshihet porosia.
 */
function shto_faturat(PDO $p): void
{
    $p->exec('BEGIN IMMEDIATE');
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 5) {
        $p->exec('CREATE TABLE faturat (nr TEXT PRIMARY KEY, porosia_id INTEGER NOT NULL UNIQUE, celesi TEXT NOT NULL UNIQUE, te_dhenat TEXT NOT NULL)');
        $p->exec('PRAGMA user_version=5');
    }
    $p->exec('COMMIT');
}

function dosja_faturave(): string { return dosja_te_dhenave() . '/fatura'; }

function biznesi(): array
{
    return (json_decode(cilesimi('biznesi', true), true) ?: []) + ['emri' => 'Auto Korea – Egzon Sahiti', 'nui' => '', 'adresa' => cilesimi('adresa'), 'llogaria' => ''];
}

/** Kthen gabimin, ose null kur u ruajt. */
function ruaj_biznesin(array $t): ?string
{
    $b = [];
    foreach (['emri' => 80, 'nui' => 15, 'adresa' => 120, 'llogaria' => 60] as $k => $n) $b[$k] = mb_substr(trim(is_string($t[$k] ?? null) ? $t[$k] : ''), 0, $n);
    if (mb_strlen($b['emri']) < 2) return 'Shkruani emrin e biznesit.';
    if (!preg_match('/^\d*$/', $b['nui'])) return 'NUI ka vetëm numra.';
    ruaj_cilesimin('biznesi', json_encode($b, JSON_UNESCAPED_UNICODE));
    return null;
}

function fatura_permbledhje(array $f): array
{
    return ['nr' => $f['nr'], 'data' => $f['data'], 'kodi' => $f['kodi'], 'klienti' => $f['klienti']['emri'], 'vetura' => $f['vetura']['emri'], 'totali' => $f['vetura']['cmimi'] + ($f['vetura']['dogana'] ?? 0),
        'marresi' => $f['nenshkrimi']['emri'] ?? '', 'nenshkruar' => !empty($f['nenshkrimi'])];
}

function fatura_e_porosise(int $id): ?array
{
    $t = pyet('SELECT te_dhenat FROM faturat WHERE porosia_id=?', [$id])->fetchColumn();
    return $t ? json_decode($t, true) : null;
}

/** @return array vijat e pastruara; hedh InvalidArgumentException */
function vijat_e_pastra(mixed $v): array
{
    $o = [];
    $n = 0;
    foreach (is_array($v) ? array_slice($v, 0, 60) : [] as $vija) {
        $r = [];
        foreach (is_array($vija) ? $vija : [] as $p) {
            if (!is_array($p) || count($p) !== 2 || !is_numeric($p[0] ?? null) || !is_numeric($p[1] ?? null) || min($p) < 0 || max($p) > 1 || ++$n > 6000) throw new InvalidArgumentException('Nënshkrimi nuk u lexua. Provoni përsëri.');
            $r[] = [round((float) $p[0], 4), round((float) $p[1], 4)];
        }
        if ($r) $o[] = $r;
    }
    if ($o && $n < 5) throw new InvalidArgumentException('Duhet nënshkrimi i marrësit.');
    return $o;
}

function vizato_faturen(array $f): void
{
    $py = getenv('FATURA_PYTHON') ?: '/opt/fatura/bin/python';
    $h = proc_open([$py, dirname(__DIR__) . '/fatura/fatura.py'], [['pipe', 'r'], ['pipe', 'w'], ['pipe', 'w']], $t, null, null);
    if (!$h) throw new RuntimeException('fatura.py nuk u nis');
    fwrite($t[0], json_encode(['dosja' => dosja_faturave(), 'f' => $f], JSON_UNESCAPED_UNICODE));
    fclose($t[0]);
    stream_get_contents($t[1]);
    $g = stream_get_contents($t[2]);
    if (proc_close($h) !== 0) throw new RuntimeException('fatura.py: ' . mb_substr($g, -800));
}

/**
 * Herën e parë krijon faturën, herën e dytë i shton nënshkrimin.
 * $t: cmimi, dogana (null = paguhet veç), emri, vijat. Hedh InvalidArgumentException me tekst për përdoruesin.
 */
function be_faturen(array $p, array $t): array
{
    $vijat = vijat_e_pastra($t['vijat'] ?? []);
    $emri = mb_substr(trim(is_string($t['emri'] ?? null) ? $t['emri'] : ''), 0, 80);
    if ($vijat && mb_strlen($emri) < 2) throw new InvalidArgumentException('Shkruani emrin e marrësit.');
    // Numrat janë radhazi: një faturë në një kohë
    $kyc = fopen(dosja_te_dhenave() . '/fatura.kyc', 'c');
    flock($kyc, LOCK_EX);
    $f = fatura_e_porosise((int) $p['id']);
    $re = !$f;
    if ($f && !empty($f['nenshkrimi'])) throw new InvalidArgumentException('Fatura është nënshkruar tashmë.');
    if ($f && !$vijat) return $f;
    if ($re) {
        if ((int) $p['hapi'] !== count(HAPAT) - 1) throw new InvalidArgumentException('Fatura bëhet kur vetura të jetë gati në Prishtinë.');
        $num = fn(string $k): ?int => isset($t[$k]) && is_numeric($t[$k]) ? max(0, min(9999999, (int) $t[$k])) : null;
        $c = $num('cmimi') ?: (int) $p['cmimi'];
        if ($c < 1) throw new InvalidArgumentException('Shkruani çmimin.');
        $v = $p['vetura_id'] ? vetura((int) $p['vetura_id']) : null;
        [$r] = $v ? raporti_ruajtur(id_raporti($v)) : [null];
        $viti = date('Y');
        $i = (int) pyet('SELECT COALESCE(MAX(CAST(substr(nr,6) AS INTEGER)),0)+1 FROM faturat WHERE nr LIKE ?', ["$viti-%"])->fetchColumn();
        $celesi = b64url(random_bytes(15));
        $d = json_decode($p['datat'], true) ?: [];
        $f = ['nr' => sprintf('%s-%04d', $viti, $i), 'data' => date('c'), 'dorezuar' => $d[(string) (count(HAPAT) - 1)] ?? null, 'kodi' => $p['kodi'],
            'klienti' => ['emri' => $p['klienti'], 'telefoni' => $p['telefoni']],
            'vetura' => ['emri' => $p['vetura_emri'] ?: 'Veturë', 'viti' => $v ? (int) $v['viti'] : null, 'km' => $v ? (int) $v['km'] : null, 'karburanti' => $v['karburanti'] ?? '', 'ngjyra' => $v['ngjyra'] ?? '', 'shasia' => (string) ($r['shasia'] ?? ''), 'cmimi' => $c, 'dogana' => $num('dogana') ?: null],
            'biznesi' => biznesi() + ['telefoni' => cilesimi('telefoni'), 'instagram' => cilesimi('instagram')],
            'url' => adresa_baze() . '/fatura/' . $celesi, 'nenshkrimi' => null];
    }
    if ($vijat) $f['nenshkrimi'] = ['emri' => $emri, 'vijat' => $vijat, 'data' => date('c')];
    vizato_faturen($f);
    $j = json_encode($f, JSON_UNESCAPED_UNICODE);
    if ($re) {
        pyet('INSERT INTO faturat VALUES (?,?,?,?)', [$f['nr'], $p['id'], $celesi, $j]);
        foreach (pyet('SELECT token FROM pajisjet WHERE porosia_id=?', [$p['id']])->fetchAll(PDO::FETCH_COLUMN) as $tok) njofto($tok, 'Fatura juaj është gati', 'Fatura ' . $f['nr'] . ' për ' . $f['vetura']['emri'] . ' është te porosia.', ['lloji' => 'porosia']);
    } else pyet('UPDATE faturat SET te_dhenat=? WHERE nr=?', [$j, $f['nr']]);
    return $f;
}

function dergo_faturen(string $nr, string $lloji): never
{
    $s = dosja_faturave() . "/$nr.$lloji";
    if (!preg_match('/^\d{4}-\d{4,}$/', $nr) || !in_array($lloji, ['pdf', 'png'], true) || !is_file($s)) gabim(404, 'Fatura nuk u gjet', '');
    header('Content-Type: ' . ($lloji === 'pdf' ? 'application/pdf' : 'image/png'));
    header('Cache-Control: no-store');
    header('Content-Length: ' . filesize($s));
    header("Content-Disposition: inline; filename=\"Fatura $nr.$lloji\"");
    readfile($s);
    exit;
}

/** E njëjta gjurmë që shkruan fatura.py në letër. */
function gjurma(array $f): string
{
    $k = array_intersect_key($f, array_flip(['nr', 'data', 'kodi', 'klienti', 'vetura', 'biznesi']));
    $rendit = function (array $a) use (&$rendit) { ksort($a); return array_map(fn($x) => is_array($x) ? $rendit($x) : $x, $a); };
    $py = function ($x) use (&$py): string {
        if (is_array($x)) return '{' . implode(', ', array_map(fn($k, $v) => json_encode((string) $k, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . ': ' . $py($v), array_keys($x), $x)) . '}';
        return json_encode($x, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    };
    return implode(' ', str_split(strtoupper(substr(hash('sha256', $py($rendit($k))), 0, 16)), 4));
}

/** Kodi QR i faturës: tregon që është e vërtetë, pa emër dhe telefon. */
function faqja_fatura(string $celesi): never
{
    $t = kufizo('fatura', 60, 600) ? pyet('SELECT te_dhenat FROM faturat WHERE celesi=?', [$celesi])->fetchColumn() : null;
    $f = $t ? json_decode($t, true) : null;
    if (!$f) http_response_code(404);
    header('X-Robots-Tag: noindex');
    pamja('fatura', ['titulli' => 'Verifikimi i faturës', 'f' => $f, 'p' => $f ? fatura_permbledhje($f) : null]);
    exit;
}

function faturat_krejt(): array
{
    return array_map(fn($t) => fatura_permbledhje(json_decode($t, true)), pyet('SELECT te_dhenat FROM faturat ORDER BY nr DESC LIMIT 1000')->fetchAll(PDO::FETCH_COLUMN));
}

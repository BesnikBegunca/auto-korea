<?php
/** Databaza (SQLite) dhe të gjitha pyetjet që i duhen faqes. */
require_once __DIR__ . '/njoftimet.php';
require_once __DIR__ . '/fatura.php';
require_once __DIR__ . '/kartat.php';

const STATUSET = ['aktive' => 'Aktive', 'rezervuar' => 'E rezervuar', 'shitur' => 'E shitur', 'fshehur' => 'E fshehur'];
const KERKESA_STATUSET = ['re' => 'E re', 'kontaktuar' => 'Kontaktuar', 'proces' => 'Në proces', 'mbyllur' => 'Mbyllur'];
const KERKESA_LLOJET = ['interes' => 'Interesim për veturë', 'kerkim' => 'Kërkon veturë', 'financim' => 'Financim'];
const KARBURANTET = ['Dizel', 'Benzinë', 'Hibrid', 'Elektrik', 'Gaz', 'Hidrogjen'];

function dosja_te_dhenave(): string
{
    static $d = null;
    if ($d === null) {
        $d = rtrim(getenv('DATA_DIR') ?: dirname(__DIR__) . '/data', '/');
        foreach (['', '/raportet', '/foto', '/sesionet'] as $n) if (!is_dir($d . $n)) mkdir($d . $n, 0770, true);
    }
    return $d;
}

function db(): PDO
{
    static $p = null;
    if ($p) return $p;
    $p = new PDO('sqlite:' . dosja_te_dhenave() . '/autokorea.sqlite', null, null, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC, PDO::ATTR_TIMEOUT => 5,
    ]);
    $p->exec('PRAGMA journal_mode=WAL; PRAGMA foreign_keys=ON; PRAGMA busy_timeout=5000');
    if (!$p->query("SELECT 1 FROM sqlite_master WHERE name='veturat'")->fetchColumn()) krijo_bazen($p);
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 1) shto_foto_id($p);
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 2) shto_burimin($p);
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 3) shto_porosite($p);
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 4) shto_njoftimet($p);
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 5) shto_faturat($p);
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 6) shto_kartat($p);
    return $p;
}

/** Disa vetura i kanë fotot dhe raportin te Encar me numër tjetër nga ai i shpalljes. */
function shto_foto_id(PDO $p): void
{
    $p->exec('BEGIN IMMEDIATE');
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 1) {
        $p->exec('ALTER TABLE veturat ADD COLUMN foto_id INTEGER');
        $q = $p->prepare('UPDATE veturat SET foto_id=? WHERE encar_id=?');
        foreach (json_decode((string) @file_get_contents(__DIR__ . '/seed/veturat.json'), true) ?: [] as $v) if (!empty($v['foto_id'])) $q->execute([$v['foto_id'], $v['encar_id']]);
        $p->exec('PRAGMA user_version=1');
    }
    $p->exec('COMMIT');
}

/**
 * dore=1: çmimin ose statusin e ka vendosur admini dhe burimi nuk e prek më.
 * cmimi_burimi: çmimi i papërpunuar nga burimi.
 */
function shto_burimin(PDO $p): void
{
    $p->exec('BEGIN IMMEDIATE');
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 2) {
        $p->exec('ALTER TABLE veturat ADD COLUMN dore INTEGER NOT NULL DEFAULT 1');
        $p->exec('ALTER TABLE veturat ADD COLUMN cmimi_burimi INTEGER');
        $p->exec("UPDATE veturat SET dore=0, cmimi_burimi=cmimi WHERE encar_id IS NOT NULL AND statusi='aktive' AND id NOT IN (SELECT vetura_id FROM cmimet)");
        $p->exec('PRAGMA user_version=2');
    }
    $p->exec('COMMIT');
}

/** Porositë me kod ndjekjeje dhe hyrjet nga telefoni. */
function shto_porosite(PDO $p): void
{
    $p->exec('BEGIN IMMEDIATE');
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 3) {
        $p->exec("CREATE TABLE porosite (id INTEGER PRIMARY KEY AUTOINCREMENT, kodi TEXT NOT NULL UNIQUE, krijuar TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, ndryshuar TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
            klienti TEXT NOT NULL DEFAULT '', telefoni TEXT NOT NULL DEFAULT '', vetura_id INTEGER REFERENCES veturat(id) ON DELETE SET NULL, vetura_emri TEXT NOT NULL DEFAULT '', cmimi INTEGER, kopertina TEXT NOT NULL DEFAULT '',
            hapi INTEGER NOT NULL DEFAULT 0, datat TEXT NOT NULL DEFAULT '{}', arrin TEXT NOT NULL DEFAULT '', shenimi TEXT NOT NULL DEFAULT '', fotot TEXT NOT NULL DEFAULT '[]', kerkesa_id INTEGER REFERENCES kerkesat(id) ON DELETE SET NULL)");
        $p->exec('CREATE TABLE tokenat (token TEXT PRIMARY KEY, shenja TEXT NOT NULL, perdorur INTEGER NOT NULL)');
        $p->exec('PRAGMA user_version=3');
    }
    $p->exec('COMMIT');
}

/** Numri me të cilin merren fotot dhe raporti. */
function id_raporti(array $v): int { return (int) (($v['foto_id'] ?? 0) ?: $v['encar_id']); }

function krijo_bazen(PDO $p): void
{
    $p->exec('BEGIN IMMEDIATE');
    if ($p->query("SELECT 1 FROM sqlite_master WHERE name='veturat'")->fetchColumn()) { $p->exec('COMMIT'); return; }
    $p->exec("
    CREATE TABLE veturat (
        id INTEGER PRIMARY KEY AUTOINCREMENT, encar_id INTEGER UNIQUE, marka TEXT NOT NULL, emri TEXT NOT NULL,
        viti INTEGER NOT NULL, km INTEGER NOT NULL DEFAULT 0, karburanti TEXT NOT NULL DEFAULT '', marshi TEXT NOT NULL DEFAULT 'Automatik',
        motori INTEGER, uleset INTEGER, ngjyra TEXT NOT NULL DEFAULT '', regjistrimi TEXT NOT NULL DEFAULT '',
        cmimi INTEGER NOT NULL DEFAULT 0, dogana INTEGER, statusi TEXT NOT NULL DEFAULT 'aktive', ballina INTEGER NOT NULL DEFAULT 0,
        aksident INTEGER, opsionet TEXT NOT NULL DEFAULT '[]', fotot TEXT NOT NULL DEFAULT '[]',
        krijuar TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, ndryshuar TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
    CREATE INDEX i_veturat ON veturat(statusi, marka, cmimi);
    CREATE TABLE kerkesat (
        id INTEGER PRIMARY KEY AUTOINCREMENT, krijuar TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, emri TEXT NOT NULL, telefoni TEXT NOT NULL,
        mesazhi TEXT NOT NULL DEFAULT '', lloji TEXT NOT NULL DEFAULT 'interes', vetura_id INTEGER REFERENCES veturat(id) ON DELETE SET NULL,
        vetura_emri TEXT NOT NULL DEFAULT '', vetura_cmimi INTEGER, statusi TEXT NOT NULL DEFAULT 're', shenimi TEXT NOT NULL DEFAULT '');
    CREATE INDEX i_kerkesat ON kerkesat(statusi, krijuar);
    CREATE TABLE cmimet (
        id INTEGER PRIMARY KEY AUTOINCREMENT, vetura_id INTEGER NOT NULL REFERENCES veturat(id) ON DELETE CASCADE,
        cmimi_vjeter INTEGER, cmimi_ri INTEGER, dogana_vjeter INTEGER, dogana_ri INTEGER, koha TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
    CREATE TABLE cilesimet (celesi TEXT PRIMARY KEY, vlera TEXT NOT NULL);
    CREATE TABLE perpjekjet (lloji TEXT NOT NULL, kush TEXT NOT NULL, koha INTEGER NOT NULL);
    CREATE INDEX i_perpjekjet ON perpjekjet(lloji, kush, koha);");
    $f = __DIR__ . '/seed/veturat.json';
    if (is_file($f)) {
        $q = $p->prepare('INSERT INTO veturat (encar_id,marka,emri,viti,km,karburanti,marshi,motori,uleset,ngjyra,regjistrimi,cmimi,dogana,ballina,aksident,opsionet,fotot)
            VALUES (:encar_id,:marka,:emri,:viti,:km,:karburanti,:marshi,:motori,:uleset,:ngjyra,:regjistrimi,:cmimi,:dogana,:ballina,:aksident,:opsionet,:fotot)');
        foreach (json_decode(file_get_contents($f), true) as $v) {
            $v['opsionet'] = json_encode($v['opsionet'], JSON_UNESCAPED_UNICODE);
            $v['fotot'] = json_encode($v['fotot']);
            unset($v['foto_id']); // e plotëson shto_foto_id
            $q->execute($v);
        }
        foreach (glob(__DIR__ . '/seed/raportet/*.json') as $r) copy($r, dosja_te_dhenave() . '/raportet/' . basename($r));
    }
    $p->exec('COMMIT');
}

function pyet(string $sql, array $a = []): PDOStatement
{
    $q = db()->prepare($sql);
    $q->execute($a);
    return $q;
}

function cilesimi(string $k, bool $rifresko = false): string
{
    static $c = null;
    static $baza = ['telefoni' => '+383 44 488 978', 'whatsapp' => '38344488978', 'adresa' => 'Aga Auto Center, Bardhosh',
        'harta' => 'https://maps.google.com/?q=Prishtine+Bardhosh+Aga+Auto+Center', 'instagram' => 'autokorea_egzonsahiti',
        'tiktok' => 'autokorea_egzonsahiti', 'norma' => '8', 'rregullim_perqind' => '0', 'rregullim_euro' => '0', 'dorezuar' => '700'];
    if ($c === null || $rifresko) $c = pyet('SELECT celesi, vlera FROM cilesimet')->fetchAll(PDO::FETCH_KEY_PAIR);
    return $c[$k] ?? $baza[$k] ?? '';
}

function ruaj_cilesimin(string $k, string $v): void
{
    pyet('INSERT INTO cilesimet VALUES (?,?) ON CONFLICT(celesi) DO UPDATE SET vlera=excluded.vlera', [$k, $v]);
    cilesimi($k, true);
}

/* ---------------------------------------------------------------- Veturat */

function vetura(int $id): ?array
{
    $v = pyet('SELECT * FROM veturat WHERE id=?', [$id])->fetch();
    return $v ? zgjero($v) : null;
}

function zgjero(array $v): array
{
    $v['opsionet'] = json_decode($v['opsionet'], true) ?: [];
    $v['fotot'] = json_decode($v['fotot'], true) ?: [];
    return $v;
}

/** Fotoja: numër = foto e Encar-it, tekst = foto e ngarkuar nga admini. */
function foto_url(array $v, int|string $f, int $gjeresia = 1200): string
{
    if (is_string($f)) return $f;
    $e = (string) id_raporti($v);
    $p4 = substr($e, 0, 4);
    $nn = str_pad((string) ((int) substr($p4, -1) ?: 10), 2, '0', STR_PAD_LEFT);
    $l = (int) round($gjeresia * 0.6);
    return "https://ci.encar.com/carpicture/carpicture$nn/pic$p4/{$e}_" . str_pad((string) $f, 3, '0', STR_PAD_LEFT)
        . ".jpg?impolicy=heightRate&rh=$l&cw=$gjeresia&ch=$l&cg=Center";
}

function filtri_sql(array $f, array &$a, bool $admin = false): string
{
    $w = [];
    if (!$admin) $w[] = "statusi IN ('aktive','rezervuar')";
    elseif (isset(STATUSET[$f['statusi'] ?? ''])) { $w[] = 'statusi=?'; $a[] = $f['statusi']; }
    if ($admin && ($f['dore'] ?? '') === '1') $w[] = 'dore=1';
    foreach (['marka', 'karburanti'] as $k) if (($f[$k] ?? '') !== '') { $w[] = "$k=?"; $a[] = $f[$k]; }
    if ((int) ($f['viti'] ?? 0)) { $w[] = 'viti>=?'; $a[] = (int) $f['viti']; }
    if ((int) ($f['km'] ?? 0)) { $w[] = 'km<=?'; $a[] = (int) $f['km']; }
    if ((int) ($f['cmimi'] ?? 0)) { $w[] = 'cmimi<=?'; $a[] = (int) $f['cmimi']; }
    if (trim($f['q'] ?? '') !== '') {
        $fjalet = preg_split('/\s+/', strtr(mb_strtolower(trim($f['q'])), ['vw' => 'volkswagen', 'mercedez' => 'mercedes', 'seria' => 'series', 'klasa' => 'class']));
        foreach (array_slice($fjalet, 0, 6) as $fj) { $w[] = "(emri LIKE ? ESCAPE '\\' OR CAST(encar_id AS TEXT) LIKE ? ESCAPE '\\')"; $x = '%' . addcslashes($fj, '%_\\') . '%'; array_push($a, $x, $x); }
    }
    return $w ? ' WHERE ' . implode(' AND ', $w) : '';
}

const RENDITJET = ['re' => 'id DESC', 'lire' => 'cmimi ASC', 'shtrenjte' => 'cmimi DESC', 'km' => 'km ASC', 'viti' => 'viti DESC, km ASC'];

/** Kthen [veturat, sa gjithsej]. */
function veturat(array $f, int $faqja = 1, int $per = 12, bool $admin = false): array
{
    $a = [];
    $w = filtri_sql($f, $a, $admin);
    $n = (int) pyet("SELECT COUNT(*) FROM veturat$w", $a)->fetchColumn();
    $r = RENDITJET[$f['rendit'] ?? ''] ?? ($admin ? 'id DESC' : 'ballina DESC, id ASC');
    $l = pyet("SELECT * FROM veturat$w ORDER BY $r LIMIT $per OFFSET " . max(0, ($faqja - 1) * $per), $a)->fetchAll();
    return [array_map('zgjero', $l), $n];
}

function markat(bool $admin = false): array
{
    return pyet('SELECT marka, COUNT(*) FROM veturat' . ($admin ? '' : " WHERE statusi IN ('aktive','rezervuar')") . ' GROUP BY marka ORDER BY 2 DESC, 1')->fetchAll(PDO::FETCH_KEY_PAIR);
}

function ndrysho_cmimin(int $id, int $cmimi, ?int $dogana): bool
{
    $v = pyet('SELECT cmimi, dogana FROM veturat WHERE id=?', [$id])->fetch();
    if (!$v) return false;
    if ((int) $v['cmimi'] === $cmimi && ($v['dogana'] === null ? null : (int) $v['dogana']) === $dogana) return false;
    pyet('UPDATE veturat SET cmimi=?, dogana=?, dore=1, ndryshuar=CURRENT_TIMESTAMP WHERE id=?', [$cmimi, $dogana, $id]);
    pyet('INSERT INTO cmimet (vetura_id,cmimi_vjeter,cmimi_ri,dogana_vjeter,dogana_ri) VALUES (?,?,?,?,?)', [$id, $v['cmimi'], $cmimi, $v['dogana'], $dogana]);
    return true;
}

/* ------------------------------------------------- Kufizimi i përpjekjeve */

function kufizo(string $lloji, int $max, int $sekonda): bool
{
    $kush = hash('sha256', ip_klienti() . '|' . (getenv('SETUP_KODI') ?: 'ak'));
    pyet('DELETE FROM perpjekjet WHERE koha < ?', [time() - 86400]);
    $n = (int) pyet('SELECT COUNT(*) FROM perpjekjet WHERE lloji=? AND kush=? AND koha>?', [$lloji, $kush, time() - $sekonda])->fetchColumn();
    if ($n >= $max) return false;
    pyet('INSERT INTO perpjekjet VALUES (?,?,?)', [$lloji, $kush, time()]);
    return true;
}

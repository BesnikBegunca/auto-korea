<?php
/**
 * Njoftimet në iPhone (APNs).
 * Telefoni i tregon serverit çka ndjek; punëtori (src/punetori.php) i krahason dhe dërgon.
 * Variablat: APNS_KEY (përmbajtja e AuthKey_XXXX.p8), APNS_KEY_ID.
 */
const APNS_EKIPI = 'BZLY382S54';
const APNS_TEMA = 'com.besnikbegunca.autokorea';
const PAJISJA_DITE = 90;          // pas sa ditësh pa u hapur aplikacioni harrohet telefoni
const KERKIMI_KONTROLLI = 21600;  // sa shpesh kontrollohen kërkimet e ruajtura

function shto_njoftimet(PDO $p): void
{
    $p->exec('BEGIN IMMEDIATE');
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 4) {
        $p->exec("CREATE TABLE pajisjet (token TEXT PRIMARY KEY, admin TEXT, porosia_id INTEGER REFERENCES porosite(id) ON DELETE SET NULL, porosia_hapi INTEGER, pare INTEGER NOT NULL)");
        $p->exec("CREATE TABLE pajisje_veturat (token TEXT NOT NULL REFERENCES pajisjet(token) ON DELETE CASCADE, vetura_id INTEGER NOT NULL REFERENCES veturat(id) ON DELETE CASCADE, cmimi INTEGER NOT NULL, statusi TEXT NOT NULL, PRIMARY KEY (token, vetura_id))");
        $p->exec("CREATE TABLE pajisje_kerkimet (token TEXT NOT NULL REFERENCES pajisjet(token) ON DELETE CASCADE, filtrat TEXT NOT NULL, pare TEXT NOT NULL DEFAULT '[]', kufiri INTEGER NOT NULL DEFAULT 0, kontrolluar INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (token, filtrat))");
        $p->exec("CREATE TABLE njoftimet (id INTEGER PRIMARY KEY AUTOINCREMENT, token TEXT NOT NULL REFERENCES pajisjet(token) ON DELETE CASCADE, titulli TEXT NOT NULL, teksti TEXT NOT NULL, te_dhenat TEXT NOT NULL DEFAULT '{}', krijuar INTEGER NOT NULL, provuar INTEGER NOT NULL DEFAULT 0, pas INTEGER NOT NULL DEFAULT 0)");
        $p->exec('PRAGMA user_version=4');
    }
    $p->exec('COMMIT');
}

/* ------------------------------------------------- Regjistrimi i telefonit */

function pajisja_token(): string
{
    $t = is_string($_POST['token'] ?? null) ? strtolower($_POST['token']) : '';
    if (!preg_match('/^[a-f0-9]{64,200}$/', $t)) json(['ok' => false, 'gabimi' => 'Telefoni nuk u njoh.'], 422);
    return $t;
}

/** Telefoni dërgon gjendjen e plotë; ajo që mungon këtu, nuk ndiqet më. */
function api_pajisja(): never
{
    if (!kufizo('pajisja', 240, 3600)) json(['ok' => false, 'gabimi' => 'Provoni më vonë.'], 429);
    $t = pajisja_token();
    $admin = admin_token();
    $k = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', is_string($_POST['porosia'] ?? null) ? $_POST['porosia'] : ''));
    $p = $k !== '' ? pyet('SELECT id, hapi FROM porosite WHERE kodi=?', [$k])->fetch() : null;
    $d = db();
    $d->exec('BEGIN IMMEDIATE');
    try {
        pyet('INSERT INTO pajisjet (token,admin,porosia_id,porosia_hapi,pare) VALUES (?,?,?,?,?) ON CONFLICT(token) DO UPDATE SET admin=excluded.admin, porosia_id=excluded.porosia_id, porosia_hapi=excluded.porosia_hapi, pare=excluded.pare',
            [$t, $admin, $p['id'] ?? null, $p['hapi'] ?? null, time()]);
        $kemi = [];
        foreach (array_slice((array) ($_POST['ruajtura'] ?? []), 0, 60) as $r) {
            if (!is_array($r) || !is_int($r['id'] ?? null) || !is_int($r['cmimi'] ?? null)) continue;
            // Çmimi që e ka parë klienti; gjendja merret nga ne
            if (pyet("INSERT INTO pajisje_veturat SELECT ?, id, ?, statusi FROM veturat WHERE id=? ON CONFLICT(token,vetura_id) DO UPDATE SET cmimi=excluded.cmimi, statusi=excluded.statusi", [$t, max(0, $r['cmimi']), $r['id']])->rowCount()) $kemi[] = $r['id'];
        }
        pyet('DELETE FROM pajisje_veturat WHERE token=?' . ($kemi ? ' AND vetura_id NOT IN (' . implode(',', $kemi) . ')' : ''), [$t]);
        $kerk = [];
        foreach (array_slice((array) ($_POST['kerkimet'] ?? []), 0, 5) as $f) {
            $f = is_array($f) ? array_filter(filtrat_e_paster($f), fn($x) => $x !== '') : [];
            if (!$f) continue;
            $kerk[] = $j = json_encode($f, JSON_UNESCAPED_UNICODE);
            pyet('INSERT OR IGNORE INTO pajisje_kerkimet (token,filtrat) VALUES (?,?)', [$t, $j]);
        }
        pyet('DELETE FROM pajisje_kerkimet WHERE token=?' . ($kerk ? ' AND filtrat NOT IN (' . implode(',', array_fill(0, count($kerk), '?')) . ')' : ''), [$t, ...$kerk]);
        $d->exec('COMMIT');
    } catch (Throwable $e) {
        $d->exec('ROLLBACK');
        throw $e;
    }
    json(['ok' => true]);
}

function api_pajisja_hiq(): never
{
    pyet('DELETE FROM pajisjet WHERE token=?', [pajisja_token()]);
    json(['ok' => true]);
}

/* ------------------------------------------------------------------ Radha */

function njofto(string $token, string $titulli, string $teksti, array $te): void
{
    pyet('INSERT INTO njoftimet (token,titulli,teksti,te_dhenat,krijuar) VALUES (?,?,?,?,?)', [$token, $titulli, $teksti, json_encode($te), time()]);
}

/** Kërkesë e re: njoftohen telefonat ku është i hyrë pronari. */
function njofto_adminin(string $emri, string $vetura, string $mesazhi, string $lloji): void
{
    try {
        foreach (pyet('SELECT p.token FROM pajisjet p JOIN tokenat t ON t.token=p.admin WHERE t.shenja=? AND t.perdorur>?', [shenja_adminit(), time() - 60 * 86400])->fetchAll(PDO::FETCH_COLUMN) as $t)
            njofto($t, 'Kërkesë e re nga ' . $emri, mb_strimwidth($vetura !== '' ? $vetura . ($lloji === 'financim' ? ', me këste' : '') . ($mesazhi !== '' ? ': ' . $mesazhi : '') : $mesazhi, 0, 160, '…'), ['lloji' => 'kerkesa']);
    } catch (Throwable $e) {
        error_log('njoftimet: ' . $e->getMessage()); // kërkesa e klientit nuk guxon të dështojë për këtë
    }
}

/** Krahason atë që e di telefoni me gjendjen e tanishme. Pret 90 sek. që ndryshimet e shpejta të bëhen një njoftim. */
function krahaso_ndryshimet(): void
{
    $l = pyet("SELECT p.token, p.cmimi AS vjeter, p.statusi AS st, v.id, v.emri, v.cmimi, v.statusi FROM pajisje_veturat p JOIN veturat v ON v.id=p.vetura_id
        WHERE (p.cmimi<>v.cmimi OR p.statusi<>v.statusi) AND v.ndryshuar < datetime('now','-90 seconds') LIMIT 200")->fetchAll();
    foreach ($l as $r) {
        if ($r['statusi'] !== $r['st'] && in_array($r['statusi'], ['shitur', 'fshehur'], true)) {
            if (!in_array($r['st'], ['shitur', 'fshehur'], true)) njofto($r['token'], 'U shit', $r['emri'] . ' nuk është më. Shikoni të ngjashmet.', ['lloji' => 'vetura', 'id' => (int) $r['id']]);
        } elseif ((int) $r['cmimi'] < (int) $r['vjeter']) {
            njofto($r['token'], 'Ra çmimi për ' . euro($r['vjeter'] - $r['cmimi']), $r['emri'] . ' tani kushton ' . euro($r['cmimi']) . ' deri në Prishtinë.', ['lloji' => 'vetura', 'id' => (int) $r['id']]);
        }
        pyet('UPDATE pajisje_veturat SET cmimi=?, statusi=? WHERE token=? AND vetura_id=?', [$r['cmimi'], $r['statusi'], $r['token'], $r['id']]);
    }
    foreach (pyet("SELECT p.token, p.porosia_hapi AS vjeter, o.hapi, o.vetura_emri, o.arrin FROM pajisjet p JOIN porosite o ON o.id=p.porosia_id WHERE o.hapi<>p.porosia_hapi AND o.ndryshuar < datetime('now','-90 seconds')")->fetchAll() as $r) {
        if ((int) $r['hapi'] > (int) $r['vjeter']) {
            $fund = (int) $r['hapi'] === count(HAPAT) - 1;
            njofto($r['token'], $fund ? 'Vetura juaj arriti në Prishtinë' : HAPAT[(int) $r['hapi']], $r['vetura_emri'] . ($fund ? ' ju pret. Na shkruani për ta marrë.' : ($r['arrin'] !== '' ? ', arrin rreth ' . date('d.m.Y', strtotime($r['arrin'])) . '.' : '.')), ['lloji' => 'porosia']);
        }
        pyet('UPDATE pajisjet SET porosia_hapi=? WHERE token=?', [$r['hapi'], $r['token']]);
    }
}

/** Rifreskon nga burimi disa vetura të ruajtura që janë vjetruar. */
function rifresko_te_ruajturat(int $sa = 4): void
{
    foreach (pyet("SELECT DISTINCT v.encar_id FROM pajisje_veturat p JOIN veturat v ON v.id=p.vetura_id WHERE v.dore=0 AND v.encar_id IS NOT NULL AND v.statusi<>'shitur' AND v.ndryshuar < datetime('now', ?) ORDER BY v.ndryshuar LIMIT $sa", ['-' . BURIMI_VETURA_SEK . ' seconds'])->fetchAll(PDO::FETCH_COLUMN) as $e) {
        live_vetura((int) $e);
        sleep(2);
    }
}

/**
 * Një kërkim i ruajtur, më i vjetri i pakontrolluar. Rezultatet janë vetëm faqja e parë, prandaj
 * "e re" është ajo që s'është parë dhe e ka numrin më të madh se çdo shpallje e njohur herën e kaluar.
 */
function kontrollo_nje_kerkim(): void
{
    $k = pyet('SELECT rowid, * FROM pajisje_kerkimet WHERE kontrolluar<? ORDER BY kontrolluar LIMIT 1', [time() - KERKIMI_KONTROLLI])->fetch();
    if (!$k) return;
    pyet('UPDATE pajisje_kerkimet SET kontrolluar=? WHERE rowid=?', [time(), $k['rowid']]);
    $f = array_merge(array_fill_keys(FILTRAT, ''), json_decode($k['filtrat'], true) ?: []);
    $r = live_kerko($f);
    if (!$r) return;
    $id = array_map('intval', array_filter(array_column($r['veturat'], 'encar_id')));
    $maks = max((int) cilesimi('encar_maks', true), 0, ...$id);
    ruaj_cilesimin('encar_maks', (string) $maks);
    $pare = json_decode($k['pare'], true) ?: [];
    $reja = array_filter($id, fn($x) => !in_array($x, $pare, true) && $x > (int) $k['kufiri']);
    if ($k['kufiri'] > 0 && $reja) njofto($k['token'], count($reja) === 1 ? 'Doli një veturë e re' : 'Dolën ' . count($reja) . ' vetura të reja', kerkimi_me_fjale($f), ['lloji' => 'kerkimi']);
    pyet('UPDATE pajisje_kerkimet SET pare=?, kufiri=? WHERE rowid=?', [json_encode(array_slice(array_values(array_unique([...$id, ...$pare])), 0, 300)), $maks, $k['rowid']]);
}

/* ---------------------------------------------------------- Dërgimi te Apple */

function apns_gati(): bool { return getenv('APNS_KEY') && getenv('APNS_KEY_ID'); }

function b64url(string $s): string { return rtrim(strtr(base64_encode($s), '+/', '-_'), '='); }

/** JWT ES256; Apple e do të njëjtin për 20–60 minuta. */
function apns_jwt(): string
{
    static $j = '', $koha = 0;
    if ($j !== '' && time() - $koha < 2700) return $j;
    // Pranohet edhe kur rreshtat e çelësit janë prishur gjatë kopjimit
    $t = preg_replace('/-----[^-]+-----|\\\\n|\s/', '', (string) getenv('APNS_KEY'));
    $c = openssl_pkey_get_private("-----BEGIN PRIVATE KEY-----\n" . chunk_split($t, 64, "\n") . "-----END PRIVATE KEY-----\n");
    if (!$c) throw new RuntimeException('APNS_KEY nuk lexohet');
    $koka = b64url(json_encode(['alg' => 'ES256', 'kid' => trim((string) getenv('APNS_KEY_ID'))])) . '.' . b64url(json_encode(['iss' => APNS_EKIPI, 'iat' => time()]));
    openssl_sign($koka, $der, $c, OPENSSL_ALGO_SHA256);
    // DER → 64 bajte (r, s)
    $p = ord($der[1]) & 0x80 ? 3 : 2;
    $o = '';
    for ($i = 0; $i < 2; $i++) {
        $n = ord($der[$p + 1]);
        $o .= str_pad(ltrim(substr($der, $p + 2, $n), "\0"), 32, "\0", STR_PAD_LEFT);
        $p += 2 + $n;
    }
    $koha = time();
    return $j = $koka . '.' . b64url($o);
}

function apns_dergo(string $token, string $titulli, string $teksti, array $te, ?array $karta = null): array
{
    static $c = null;
    $c ??= curl_init();
    curl_setopt_array($c, [CURLOPT_URL => (getenv('APNS_ADRESA') ?: 'https://api.push.apple.com') . '/3/device/' . $token, CURLOPT_HTTP_VERSION => CURL_HTTP_VERSION_2_0, CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 15, CURLOPT_CONNECTTIMEOUT => 5,
        CURLOPT_POSTFIELDS => json_encode($karta ?? ['aps' => ['alert' => ['title' => $titulli, 'body' => $teksti], 'sound' => 'default', 'thread-id' => $te['lloji'] ?? 'auto']] + $te, JSON_UNESCAPED_UNICODE),
        CURLOPT_HTTPHEADER => ['authorization: bearer ' . apns_jwt(), 'apns-topic: ' . APNS_TEMA . ($karta ? '.push-type.liveactivity' : ''), 'apns-push-type: ' . ($karta ? 'liveactivity' : 'alert'), 'apns-priority: 10', 'apns-expiration: ' . (time() + 86400), 'content-type: application/json']]);
    $b = curl_exec($c);
    $k = (int) curl_getinfo($c, CURLINFO_RESPONSE_CODE);
    return [$b === false ? 0 : $k, $b === false ? curl_error($c) : (string) (json_decode($b, true)['reason'] ?? '')];
}

function dergo_radhen(): void
{
    pyet('DELETE FROM njoftimet WHERE krijuar<? OR provuar>=6', [time() - 86400]);
    foreach (pyet('SELECT * FROM njoftimet WHERE pas<=? ORDER BY id LIMIT 50', [time()])->fetchAll() as $n) {
        [$k, $arsyeja] = apns_dergo($n['token'], $n['titulli'], $n['teksti'], json_decode($n['te_dhenat'], true) ?: []);
        if ($k === 200) { pyet('DELETE FROM njoftimet WHERE id=?', [$n['id']]); continue; }
        // Aplikacioni u fshi ose telefoni nuk vlen më
        if ($k === 410 || in_array($arsyeja, ['BadDeviceToken', 'DeviceTokenNotForTopic', 'Unregistered'], true)) pyet('DELETE FROM pajisjet WHERE token=?', [$n['token']]);
        else pyet('UPDATE njoftimet SET provuar=provuar+1, pas=? WHERE id=?', [time() + 30 * 2 ** $n['provuar'], $n['id']]);
        error_log("apns: HTTP $k $arsyeja");
        if ($k === 403) break; // çelësi nuk pranohet; mos provo të tjerat
    }
}

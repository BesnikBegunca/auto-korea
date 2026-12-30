<?php
/**
 * Karta e porosisë në iPhone (Live Activity: ekrani i kyçur dhe Dynamic Island).
 * Telefoni dërgon dy adresa: "karta" (ajo që është hapur) dhe "fillimi" (me të hapet prapë, iOS 17.2+).
 */
const KARTA_GJALLE = 28800; // iOS e ndal përditësimin pas 8 orësh

function shto_kartat(PDO $p): void
{
    $p->exec('BEGIN IMMEDIATE');
    if ((int) $p->query('PRAGMA user_version')->fetchColumn() < 6) {
        $p->exec("CREATE TABLE kartat (token TEXT PRIMARY KEY, porosia_id INTEGER NOT NULL REFERENCES porosite(id) ON DELETE CASCADE, lloji TEXT NOT NULL, gjendja TEXT NOT NULL, pare INTEGER NOT NULL)");
        $p->exec('PRAGMA user_version=6');
    }
    $p->exec('COMMIT');
}

function api_karta(): never
{
    if (!kufizo('karta', 240, 3600)) json(['ok' => false, 'gabimi' => 'Provoni më vonë.'], 429);
    $t = is_string($_POST['token'] ?? null) ? strtolower($_POST['token']) : '';
    if (!preg_match('/^[a-f0-9]{64,400}$/', $t)) json(['ok' => false, 'gabimi' => 'Telefoni nuk u njoh.'], 422);
    $k = strtoupper(preg_replace('/[^A-Za-z0-9]/', '', is_string($_POST['kodi'] ?? null) ? $_POST['kodi'] : ''));
    $p = $k !== '' ? pyet('SELECT id, hapi, arrin FROM porosite WHERE kodi=?', [$k])->fetch() : null;
    if (!$p) pyet('DELETE FROM kartat WHERE token=?', [$t]);
    else pyet('INSERT INTO kartat VALUES (?,?,?,?,?) ON CONFLICT(token) DO UPDATE SET porosia_id=excluded.porosia_id, gjendja=CASE WHEN porosia_id=excluded.porosia_id THEN gjendja ELSE excluded.gjendja END',
        [$t, $p['id'], ($_POST['lloji'] ?? '') === 'fillimi' ? 'fillimi' : 'karta', $p['hapi'] . '|' . $p['arrin'], time()]);
    json(['ok' => true]);
}

/** Lëviz kartat e porosive që kanë ndryshuar. Pret 90 sek., si njoftimet. */
function levize_kartat(): void
{
    $por = [];
    foreach (pyet("SELECT k.*, o.hapi, o.arrin, o.kodi, o.vetura_emri FROM kartat k JOIN porosite o ON o.id=k.porosia_id WHERE k.gjendja<>o.hapi||'|'||o.arrin AND o.ndryshuar < datetime('now','-90 seconds') ORDER BY k.lloji DESC LIMIT 200")->fetchAll() as $r) $por[$r['porosia_id']][] = $r;
    foreach ($por as $l) {
        $r0 = $l[0];
        $fund = (int) $r0['hapi'] === count(HAPAT) - 1;
        $gj = ['hapi' => (int) $r0['hapi'], 'arrin' => (string) $r0['arrin']];
        $gjalle = 0;
        foreach (array_filter($l, fn($r) => $r['lloji'] === 'karta') as $r) {
            $aps = ['timestamp' => time(), 'event' => $fund ? 'end' : 'update', 'content-state' => $gj] + ($fund ? ['dismissal-date' => time() + 4 * 3600] : []);
            [$k, $a] = apns_dergo($r['token'], '', '', [], ['aps' => $aps]);
            if ($fund || $k === 410 || karta_e_vdekur($a) || time() - $r['pare'] > KARTA_GJALLE) pyet('DELETE FROM kartat WHERE token=?', [$r['token']]);
            elseif ($k === 200) $gjalle++;
            if ($k !== 200) error_log("apns karta: HTTP $k $a");
        }
        foreach (array_filter($l, fn($r) => $r['lloji'] === 'fillimi') as $r) {
            if ($fund || $gjalle) continue;
            [$k, $a] = apns_dergo($r['token'], '', '', [], ['aps' => ['timestamp' => time(), 'event' => 'start', 'content-state' => $gj, 'attributes-type' => 'PorosiaAttributes',
                'attributes' => ['kodi' => $r['kodi'], 'vetura' => mb_substr($r['vetura_emri'], 0, 60)], 'alert' => ['title' => HAPAT[(int) $r['hapi']], 'body' => $r['vetura_emri']]]]);
            if ($k === 410 || karta_e_vdekur($a)) pyet('DELETE FROM kartat WHERE token=?', [$r['token']]);
            elseif ($k !== 200) error_log("apns fillimi: HTTP $k $a");
        }
        pyet('UPDATE kartat SET gjendja=? WHERE porosia_id=?', [$r0['hapi'] . '|' . $r0['arrin'], $r0['porosia_id']]);
    }
}

function karta_e_vdekur(string $a): bool { return in_array($a, ['BadDeviceToken', 'DeviceTokenNotForTopic', 'Unregistered', 'ExpiredToken'], true); }

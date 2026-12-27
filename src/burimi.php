<?php
/**
 * Burimi i veturave: kërkimi publik i auto-korea.com.
 * Merret vetëm ajo që kërkon klienti dhe ruhet përkohësisht. Kur faqja kalon te
 * pronari, këto dy funksione (live_kerko, live_vetura) lidhen direkt me databazën e tij.
 */
const BURIMI = 'https://auto-korea.com';
const BURIMI_KERKIMI_SEK = 1800;   // sa ruhet një kërkim
const BURIMI_VETURA_SEK = 21600;   // pas sa kohe rifreskohet një veturë
const BURIMI_PER_FAQE = 30;

const KARBURANTI_BURIMI = ['Dizel' => 'Diesel', 'Benzinë' => 'Gasoline', 'Hibrid' => 'Hybrid', 'Elektrik' => 'Electric', 'Gaz' => 'Gas', 'Hidrogjen' => 'Hydrogen'];
const MOTORET = ['less_1000' => 'Nën 1.000 cc', '1000_1499' => '1.000 – 1.499 cc', '1500_2000' => '1.500 – 2.000 cc', '2001_2499' => '2.001 – 2.499 cc', '2500_2999' => '2.500 – 2.999 cc', 'more_3000' => '3.000 cc e lart'];
const EMRAT_E_BUKUR = ['Citroen-ds' => 'Citroën / DS', 'Renault-KoreaSamsung' => 'Renault Samsung', 'Aston-Martin' => 'Aston Martin', 'AVANTE' => 'Avante', 'Canival' => 'Carnival', 'morning' => 'Morning', 'pride' => 'Pride', 'RAY' => 'Ray', 'OPIRUS' => 'Opirus', 'Others' => 'Të tjera', 'Beatle' => 'Beetle', 'Surburban' => 'Suburban', 'X2 (F39)' => 'X2'];
const OPSIONET_BURIMI = [
    'Tavan panoramik' => 'Tavan panoramik', 'Dritë përpara (HID, LED)' => 'Drita HID / LED', 'Bagazh elektrik' => 'Bagazh elektrik', 'Pasqyrë anësore e palosshme elektrike' => 'Pasqyra që palosen elektrikisht',
    'Fellne alumini' => 'Fellne alumini', 'Timon i ngrohur' => 'Timon me ngrohje', 'Timon i rregullueshëm elektrik' => 'Timon i rregullueshëm elektrik', 'Shifte me panele' => 'Marsh në timon',
    'Airbag (ulëse shoferi)' => 'Airbag i shoferit', 'Airbag (anësor)' => 'Airbag anësor', 'Airbag (perde)' => 'Airbag perde', 'Mbrojtja e bllokimit të frenave (ABS)' => 'ABS', 'Anti-shkarkim (TCS)' => 'Kontroll i tërheqjes (TCS)',
    'Pajisje kontrolli e pozicionit të trupit (ESC)' => 'Kontroll i stabilitetit (ESC)', 'Sensor presioni gomash (TPMS)' => 'Sensor i presionit të gomave (TPMS)', 'Sistem paralajmërimi largimi nga shina (LDWS)' => 'Paralajmërim për dalje nga korsia (LDWS)',
    'Suspension i kontrolluar elektronikisht (ECS)' => 'Suspension elektronik (ECS)', 'Sensor për parkim (para, pas)' => 'Sensorë parkimi (para, prapa)', 'Sistem alarmi pasmë' => 'Paralajmërim për trafik prapa', 'Kamera pasme' => 'Kamera e prapme',
    'Ekran Head-up (HUD)' => 'Ekran në xham (HUD)', 'Kontroll i shpejtësisë (i përgjithshëm, adaptiv)' => 'Tempomat', 'Fren parkimi elektronik (EPB)' => 'Fren parkimi elektronik (EPB)', 'Kondicionim automatik' => 'Kondicionim automatik',
    'Çelës inteligjent' => 'Çelës inteligjent', 'Sensor shiu' => 'Sensor shiu', 'Dritë automatike' => 'Drita automatike', 'Navigacion' => 'Navigacion', 'Monitor AV për ulëset e përparme' => 'Ekran i përparmë', 'Bluetooth' => 'Bluetooth',
    'Lexues CD' => 'Lexues CD', 'Terminal USB' => 'USB', 'Terminal AUX' => 'AUX', 'Ulëse prej lëkure' => 'Ulëse prej lëkure', 'Ulëse elektrike (shoferi, pasagjeri)' => 'Ulëse elektrike', 'Ulëse me nxemje (parë, pas)' => 'Ulëse me ngrohje',
    'Memory sheet' => 'Memorie e ulëseve', 'Ulëse me ftohje (shoferi)' => 'Ulëse me ftohje', 'Mbajtëse çatie' => 'Mbajtëse çatie',
];

function modelet(): array { static $m = null; return $m ??= json_decode((string) file_get_contents(__DIR__ . '/modelet.json'), true); }
function emri_bukur(string $s): string { return EMRAT_E_BUKUR[$s] ?? trim($s); }

/** Kthen [kodi, trupi]. Kodi 0 = nuk u lidh. */
function burimi_merr(string $rruga): array
{
    $c = curl_init(BURIMI . $rruga);
    curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => true, CURLOPT_MAXREDIRS => 3, CURLOPT_PROTOCOLS => CURLPROTO_HTTPS, CURLOPT_REDIR_PROTOCOLS => CURLPROTO_HTTPS,
        CURLOPT_CONNECTTIMEOUT => 5, CURLOPT_TIMEOUT => 25, CURLOPT_ENCODING => '', CURLOPT_USERAGENT => 'AutoKorea-Propozim/1.0']);
    $b = curl_exec($c);
    $k = (int) curl_getinfo($c, CURLINFO_RESPONSE_CODE);
    if ($b === false || $k !== 200) error_log("burimi: $rruga HTTP $k " . curl_error($c));
    return [$b === false ? 0 : $k, (string) $b];
}

function dom(string $html): DOMXPath
{
    $d = new DOMDocument();
    libxml_use_internal_errors(true);
    $d->loadHTML('<?xml encoding="UTF-8">' . $html);
    libxml_clear_errors();
    return new DOMXPath($d);
}
function shifrat(string $s): int { return (int) preg_replace('/\D/', '', $s); }
function pastro(?string $s): string { return trim(preg_replace('/\s+/u', ' ', (string) $s)); }
function karburanti_shqip(string $s): string
{
    return match (true) { (bool) preg_match('/hybrid|hibrid/i', $s) => 'Hibrid', (bool) preg_match('/di[ez]+el/i', $s) => 'Dizel', (bool) preg_match('/elektr|electr/i', $s) => 'Elektrik', (bool) preg_match('/benzin|gasoline/i', $s) => 'Benzinë', (bool) preg_match('/hidro|hydro/i', $s) => 'Hidrogjen', (bool) preg_match('/gaz|gas|lpg/i', $s) => 'Gaz', default => $s };
}

/* ------------------------------------------------------- Rregullimi i çmimit */

/** Çmimi i burimit me rregullimin e përgjithshëm nga admini. */
function me_rregullim(int $c): int
{
    $p = (float) cilesimi('rregullim_perqind'); $e = (int) cilesimi('rregullim_euro');
    return $p == 0 && !$e ? $c : max(100, (int) (round(($c * (1 + $p / 100) + $e) / 100) * 100));
}
/** E kundërta, që filtri i çmimit të përputhet me çmimin që sheh klienti. */
function pa_rregullim(int $c): int
{
    $p = (float) cilesimi('rregullim_perqind'); $e = (int) cilesimi('rregullim_euro');
    return max(0, (int) round(($c - $e) / (1 + $p / 100)));
}

/* ------------------------------------------------------------------ Kërkimi */

/** Kthen ['veturat', 'faqet', 'sa', 'sakte'] ose null kur burimi nuk përgjigjet. */
function live_kerko(array $f, int $faqja = 1): ?array
{
    $p = array_filter(['brand' => $f['marka'], 'model' => $f['modeli'], 'fuel' => KARBURANTI_BURIMI[$f['karburanti']] ?? '', 'engine' => isset(MOTORET[$f['motori']]) ? $f['motori'] : '',
        'from_year' => $f['viti'], 'to_year' => $f['viti_deri'], 'from_km' => $f['km_nga'], 'to_km' => $f['km'],
        'from_price' => $f['cmimi_nga'] ? pa_rregullim((int) $f['cmimi_nga']) : '', 'to_price' => $f['cmimi'] ? pa_rregullim((int) $f['cmimi']) : ''], fn($x) => $x !== '' && $x !== 0);
    if ($faqja > 1) $p['page'] = $faqja;
    $rr = '/search?' . http_build_query($p);
    $d = dosja_te_dhenave() . '/burimi';
    if (!is_dir($d)) @mkdir($d, 0770, true);
    $s = "$d/" . md5('v2' . $rr) . '.json';
    $r = is_file($s) ? json_decode((string) file_get_contents($s), true) : null;
    if (!$r || time() - filemtime($s) > BURIMI_KERKIMI_SEK) {
        if (kufizo('burimi', 200, 3600)) {
            [$k, $h] = burimi_merr($rr);
            $ri = $k === 200 ? live_lexo_kerkimin($h, $faqja) : null;
            if ($ri) { $r = $ri; @file_put_contents($s, json_encode($r, JSON_UNESCAPED_UNICODE), LOCK_EX); }
        }
        if (random_int(1, 50) === 1) foreach (glob("$d/*.json") as $x) if (time() - filemtime($x) > 86400) @unlink($x);
    }
    if (!$r) return null;
    $r['veturat'] = me_ndryshimet_tona($r['veturat']);
    return $r;
}

function live_lexo_kerkimin(string $html, int $faqja): ?array
{
    if (!str_contains($html, 'name="from_year"')) return null;
    $x = dom($html);
    $l = $pare = [];
    foreach ($x->query('//a[starts-with(@href,"car.php?id=") or starts-with(@href,"/car?id=") or starts-with(@href,"car?id=")]') as $a) {
        $id = shifrat($a->getAttribute('href'));
        $emri = pastro($x->evaluate('string(.//h3)', $a));
        if (!$id || $emri === '' || isset($l[$id])) continue;
        $vl = fn(string $e) => pastro($x->evaluate('string(.//div[normalize-space(text())="' . $e . '"]/following-sibling::div[1])', $a));
        preg_match('/([\d.,]+)\s*€/u', $a->textContent, $c);
        preg_match('~/(\d+)_(\d{3})\.jpg~', $x->evaluate('string(.//img/@src)', $a), $fo);
        $para = isset($fo[2]) ? (int) $fo[2] : 0;
        // E njëjta veturë shpesh ka dy shpallje me të njëjtat foto
        $kyc = isset($fo[1]) ? (int) $fo[1] : $id;
        if (isset($pare[$kyc]) || str_starts_with($emri, 'Others')) continue;
        $pare[$kyc] = true;
        $l[$id] = ['encar_id' => $id, 'foto_id' => isset($fo[1]) && (int) $fo[1] !== $id ? (int) $fo[1] : null, 'marka' => marka_nga_emri($emri), 'emri' => emri_i_paster($emri), 'viti' => shifrat($vl('Viti')), 'km' => shifrat($vl('Kilometra')),
            'karburanti' => karburanti_shqip($vl('Karburanti')), 'cmimi_burimi' => shifrat($c[1] ?? ''), 'fotot' => $para ? array_values(array_unique([$para, 1, 2, 3, 4, 5, 6])) : []];
    }
    preg_match_all('/[?&;]page=(\d+)/', $html, $m);
    $faqet = max([$l ? $faqja : 1, ...array_map('intval', $m[1])]);
    $n = count($l);
    return ['veturat' => array_values($l), 'faqet' => $faqet, 'sakte' => $faqet === 1, 'sa' => $faqet === 1 ? $n : ($faqet - 1) * BURIMI_PER_FAQE];
}

function emri_i_paster(string $e): string
{
    return strtr($e, ['Renault-KoreaSamsung' => 'Renault Samsung', 'Citroen-ds' => 'Citroën', 'Aston-Martin' => 'Aston Martin', 'Plue' => 'Plus', 'Canival' => 'Carnival', 'AVANTE' => 'Avante', 'Kia morning' => 'Kia Morning', 'Kia pride' => 'Kia Pride', 'Kia RAY' => 'Kia Ray', ' Others ' => ' ']);
}

function marka_nga_emri(string $e): string
{
    foreach (array_keys(modelet()) as $m) if (stripos($e, str_replace('-', ' ', $m)) === 0 || stripos($e, $m) === 0) return $m;
    foreach (['Renault' => 'Renault-KoreaSamsung', 'Samsung' => 'Renault-KoreaSamsung', 'Citroen' => 'Citroen-ds', 'DS' => 'Citroen-ds'] as $k => $m) if (stripos($e, $k) === 0) return $m;
    return strtok($e, ' ') ?: '';
}

/** Vendos mbi rezultatet çmimet dhe statuset e ndryshuara në admin. */
function me_ndryshimet_tona(array $l): array
{
    if (!$l) return [];
    $id = array_column($l, 'encar_id');
    $tona = [];
    foreach (pyet('SELECT * FROM veturat WHERE encar_id IN (' . implode(',', array_fill(0, count($id), '?')) . ')', $id)->fetchAll() as $v) $tona[$v['encar_id']] = $v;
    $o = [];
    foreach ($l as $v) {
        $t = $tona[$v['encar_id']] ?? null;
        if ($t && $t['dore']) {
            if (in_array($t['statusi'], ['fshehur', 'shitur'], true)) continue;
            $o[] = zgjero($t);
            continue;
        }
        [$r] = raporti_ruajtur(id_raporti($v));
        $o[] = ['id' => $t['id'] ?? null, 'statusi' => 'aktive', 'dogana' => null, 'cmimi' => me_rregullim((int) $v['cmimi_burimi']), 'aksident' => $r ? (int) $r['aksident'] : null, 'opsionet' => []] + $v;
    }
    return $o;
}

/* -------------------------------------------------------------- Një veturë */

/** Merr veturën nga burimi dhe e ruan. Kthen id-në tonë, ose null. */
function live_vetura(int $encar): ?int
{
    $jona = pyet('SELECT * FROM veturat WHERE encar_id=?', [$encar])->fetch() ?: null;
    if ($jona && ($jona['dore'] || strtotime($jona['ndryshuar'] . ' UTC') > time() - BURIMI_VETURA_SEK)) return (int) $jona['id'];
    if (!kufizo('burimi', 200, 3600)) return $jona ? (int) $jona['id'] : null;
    [$k, $h] = burimi_merr('/car?id=' . $encar);
    $v = $k === 200 ? live_lexo_veturen($h, $encar) : null;
    if (!$v) {
        // Faqja u hap por vetura nuk është më: shitur
        if ($jona && ($k === 404 || ($k === 200 && str_contains($h, 'nuk u gjet')))) pyet("UPDATE veturat SET statusi='shitur', ndryshuar=CURRENT_TIMESTAMP WHERE id=?", [$jona['id']]);
        return $jona ? (int) $jona['id'] : null;
    }
    $v['cmimi'] = me_rregullim($v['cmimi_burimi']);
    $v['opsionet'] = json_encode($v['opsionet'], JSON_UNESCAPED_UNICODE);
    $v['fotot'] = json_encode($v['fotot']);
    $k = array_keys($v);
    pyet('INSERT INTO veturat (' . implode(',', $k) . ',dore) VALUES (' . implode(',', array_fill(0, count($k), '?')) . ",0) ON CONFLICT(encar_id) DO UPDATE SET " . implode(',', array_map(fn($x) => "$x=excluded.$x", $k)) . ",statusi='aktive',ndryshuar=CURRENT_TIMESTAMP WHERE dore=0", array_values($v));
    return (int) pyet('SELECT id FROM veturat WHERE encar_id=?', [$encar])->fetchColumn() ?: null;
}

function live_lexo_veturen(string $html, int $encar): ?array
{
    $x = dom($html);
    $emri = '';
    foreach ($x->query('//main//h1') as $h) if (($emri = pastro($h->textContent)) !== '') break;
    $para = pastro($x->evaluate('string(//main//span[contains(.,"€")][1])'));
    if ($emri === '' || !shifrat($para)) return null;
    $rr = [];
    foreach ($x->query('//main//tr[count(td)=2]') as $t) { $td = $x->query('td', $t); $rr[pastro($td[0]->textContent)] = pastro($td[1]->textContent); }
    $nen = fn(string $e) => pastro($x->evaluate('string(//main//div[normalize-space(.)="' . $e . '"]/following-sibling::div[1])'));
    $dog = pastro($x->evaluate('string(//main//span[contains(.,"Dogana p")]/preceding-sibling::span[1])'));
    $op = [];
    foreach ($x->query('//h3[contains(.,"Opsionet e Vetur")]/ancestor::div[2]//span') as $s) if (isset(OPSIONET_BURIMI[$t = pastro($s->textContent)])) $op[] = OPSIONET_BURIMI[$t];
    $fo = []; $fid = null;
    foreach ($x->query('//main//img/@src') as $s) if (preg_match('~/(\d+)_(\d{3})\.jpg~', $s->nodeValue, $m)) { $fid ??= (int) $m[1]; if ((int) $m[1] === $fid) $fo[] = (int) $m[2]; }
    $reg = $rr['Regjistrimi i pare'] ?? '';
    return ['encar_id' => $encar, 'foto_id' => $fid && $fid !== $encar ? $fid : null, 'marka' => marka_nga_emri($emri), 'emri' => mb_substr(emri_i_paster($emri), 0, 120), 'viti' => shifrat($nen('Regjistrimi i pare')) ?: (int) substr($reg, -4),
        'km' => shifrat($nen('Kilometrat')), 'karburanti' => karburanti_shqip($nen('Karburanti')), 'marshi' => ['Automatic' => 'Automatik'][$rr['Marshi'] ?? ''] ?? ($rr['Marshi'] ?? ''),
        'motori' => shifrat($rr['Motorri'] ?? '') ?: null, 'uleset' => shifrat($rr['Ulese'] ?? '') ?: null, 'ngjyra' => ($rr['Ngjyra'] ?? '') === 'Pearl' ? 'Perlë' : ($rr['Ngjyra'] ?? ''),
        'regjistrimi' => preg_match('~^\d{2}/\d{2}/\d{4}$~', $reg) ? strtr($reg, '/', '.') : '', 'cmimi_burimi' => shifrat($para), 'dogana' => shifrat($dog) ?: null, 'opsionet' => array_values(array_unique($op)), 'fotot' => array_values(array_unique($fo))];
}

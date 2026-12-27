<?php
/**
 * Raporti teknik i Encar-it, në shqip, për çdo veturë.
 *
 * Përdorimi te car.php (në vend të butonit që hap encar.com):
 *
 *     require_once __DIR__ . '/raporti-encar.php';
 *     echo encar_raporti_html((int) $_GET['id']);
 *
 * Merr vetëm faqen publike të kontrollit teknik (inspectionViewNew), një herë në
 * 7 ditë për veturë, dhe e ruan në dosjen cache/. Nëse Encar nuk përgjigjet ose
 * kërkon verifikim, NUK provon ta anashkalojë: përdor raportin e ruajtur, ose
 * shfaq një mesazh me buton për WhatsApp.
 */

const ENCAR_URL = 'https://www.encar.com/md/sl/mdsl_regcar.do?method=inspectionViewNew&carid=';
const ENCAR_CACHE_DITE = 7;
const ENCAR_PRITJE_GABIM = 1800; // sekonda pa provuar prapë pas një dështimi
/** Kursi i përafërt: sa won bën 1 €. Përdoret vetëm për shumat e riparimeve. */
const ENCAR_WON_PER_EURO = 1435;
const ENCAR_WHATSAPP = '38344488978';

const ENCAR_GJENDJA = [
    '양호' => ['Në rregull', 'ok'], '적정' => ['Mjaftueshëm', 'ok'], '없음' => ['Nuk rrjedh', 'ok'],
    '불량' => ['Jo në rregull', 'keq'], '부족' => ['Mungon', 'keq'], '과다' => ['Tepër', 'keq'],
    '미세누유' => ['Djersitje e lehtë vaji', 'keq'], '누유' => ['Rrjedh vaj', 'keq'],
    '미세누수' => ['Djersitje e lehtë uji', 'keq'], '누수' => ['Rrjedh ujë', 'keq'],
    '있음' => ['Ka', 'keq'],
];

const ENCAR_GRUPET = [
    '자기진단' => 'Motori', '원동기' => 'Motori', '변속기' => 'Ndërruesi dhe transmisioni',
    '동력전달' => 'Ndërruesi dhe transmisioni', '조향' => 'Drejtimi', '제동' => 'Frenat',
    '전기' => 'Elektrika', '고전원전기장치' => 'Sistemi i tensionit të lartë', '연료' => 'Karburanti',
];

// Çelësi: "grupi>nëngrupi>zëri", "nëngrupi>zëri" ose vetëm "zëri" (pa hapësira).
const ENCAR_ZERAT = [
    '자기진단>원동기' => 'Diagnoza kompjuterike', '자기진단>변속기' => 'Diagnoza kompjuterike',
    '원동기>작동상태(공회전)' => 'Puna në vend', '변속기>작동상태(공회전)' => 'Puna në vend',
    '실린더커버(로커암커버)' => 'Vaji: kapaku i cilindrave',
    '오일누유>실린더헤드/개스킷' => 'Vaji: koka dhe guarnicioni',
    '실린더블록/오일팬' => 'Vaji: blloku dhe karteri', '원동기>오일유량' => 'Niveli i vajit',
    '냉각수누수>실린더헤드/개스킷' => 'Uji: koka dhe guarnicioni', '워터펌프' => 'Uji: pompa',
    '라디에이터' => 'Uji: radiatori', '냉각수수량' => 'Niveli i ujit', '커먼레일' => 'Common rail',
    '변속기>오일누유' => 'Vaji i ndërruesit', '오일유량및상태' => 'Niveli dhe gjendja e vajit',
    '기어변속장치' => 'Mekanizmi i shpejtësive',
    '클러치어셈블리' => 'Friksioni', '등속조인트' => 'Gjysmëboshtet (homokinetikët)',
    '추진축및베어링' => 'Kardani dhe kushinetat', '추친축및베어링' => 'Kardani dhe kushinetat',
    '디퍼렌셜기어' => 'Diferenciali',
    '동력조향작동오일누유' => 'Vaji i servos', '스티어링펌프' => 'Pompa e servos',
    '스티어링기어(MDPS포함)' => 'Kremaljera', '스티어링조인트' => 'Nyja e timonit',
    '파워고압호스' => 'Gypi i presionit', '타이로드엔드및볼조인트' => 'Kokat e spondave dhe nyjat sferike',
    '브레이크마스터실린더오일누유' => 'Vaji: cilindri kryesor', '브레이크오일누유' => 'Vaji i frenave',
    '배력장치상태' => 'Servo e frenave',
    '발전기출력' => 'Alternatori', '시동모터' => 'Motori i ndezjes', '와이퍼모터기능' => 'Motori i fshirëseve',
    '실내송풍모터' => 'Ventilatori i kabinës', '라디에이터팬모터' => 'Ventilatori i radiatorit',
    '윈도우모터' => 'Motorët e dritareve',
    '충전구절연상태' => 'Izolimi i pikës së mbushjes', '구동축전지격리상태' => 'Izolimi i baterisë',
    '고전원전기배선상태(접속단자,피복,보호기구)' => 'Kabllot e tensionit të lartë',
    '연료누출(LP가스포함)' => 'Rrjedhje karburanti',
];

// kodi i Encar => [emri shqip, a është pjesë e strukturës]
const ENCAR_PJESET = [
    'hood' => ['Hauba', false], 'frontFenderLeft' => ['Krahu i përparmë, majtas', false],
    'frontFenderRight' => ['Krahu i përparmë, djathtas', false], 'frontDoorLeft' => ['Dera e përparme, majtas', false],
    'frontDoorRight' => ['Dera e përparme, djathtas', false], 'rearDoorLeft' => ['Dera e prapme, majtas', false],
    'rearDoorRight' => ['Dera e prapme, djathtas', false], 'trunkLead' => ['Kapaku i bagazhit', false],
    'radiatorSupport' => ['Suporti i radiatorit', false], 'roofPanel' => ['Kulmi', false],
    'quarterPanelLeft' => ['Krahu i prapmë, majtas', false], 'quarterPanelRight' => ['Krahu i prapmë, djathtas', false],
    'sideSillPanelLeft' => ['Pragu anësor, majtas', false], 'sideSillPanelRight' => ['Pragu anësor, djathtas', false],
    'frontPanel' => ['Paneli i përparmë', true], 'crossMember' => ['Traversa', true], 'crossMemberType1' => ['Traversa', true],
    'insidePanelLeft' => ['Paneli i brendshëm, majtas', true], 'insidePanelRight' => ['Paneli i brendshëm, djathtas', true],
    'rearPanel' => ['Paneli i prapmë', true], 'trunkFloor' => ['Dyshemeja e bagazhit', true],
    'frontSideMemberLeft' => ['Lonzheroni i përparmë, majtas', true], 'frontSideMemberRight' => ['Lonzheroni i përparmë, djathtas', true],
    'rearSideMemberLeft' => ['Lonzheroni i prapmë, majtas', true], 'rearSideMemberRight' => ['Lonzheroni i prapmë, djathtas', true],
    'frontWheelHouseLeft' => ['Foleja e rrotës para, majtas', true], 'frontWheelHouseRight' => ['Foleja e rrotës para, djathtas', true],
    'rearWheelHouseLeft' => ['Foleja e rrotës prapa, majtas', true], 'rearWheelHouseRight' => ['Foleja e rrotës prapa, djathtas', true],
    'pillarPanelFrontLeft' => ['Shtylla A, majtas', true], 'pillarPanelFrontRight' => ['Shtylla A, djathtas', true],
    'pillarPanelMiddleLeft' => ['Shtylla B, majtas', true], 'pillarPanelMiddleRight' => ['Shtylla B, djathtas', true],
    'pillarPanelRearLeft' => ['Shtylla C, majtas', true], 'pillarPanelRearRight' => ['Shtylla C, djathtas', true],
    'packageTray' => ['Rafti i prapmë', true], 'dashPanel' => ['Paneli ndarës i motorit', true],
    'rearDashPanel' => ['Paneli ndarës i prapmë', true], 'floorPanel' => ['Dyshemeja', true],
];

const ENCAR_PUNA = ['CHANGE' => 'Ndërruar', 'METAL' => 'Llamarinë / saldim'];

/** Kthen raportin e përkthyer, ose null kur s'ka raport. */
function encar_raporti(int $id): ?array
{
    if ($id <= 0) return null;
    $dosja = getenv('ENCAR_CACHE') ?: __DIR__ . '/cache';
    if (!is_dir($dosja)) @mkdir($dosja, 0755, true);
    $f = "$dosja/encar-$id.json";
    $gabim = "$dosja/encar-$id.gabim";
    $ruajtur = is_file($f) ? json_decode((string) file_get_contents($f), true) : null;

    if ($ruajtur && time() - filemtime($f) < ENCAR_CACHE_DITE * 86400) return $ruajtur;
    if (is_file($gabim) && time() - filemtime($gabim) < ENCAR_PRITJE_GABIM) return $ruajtur;

    $html = encar_merr($id);
    $r = $html === null ? null : encar_lexo($html);
    if ($r === null) {
        @touch($gabim);
        return $ruajtur; // më mirë raporti i vjetër se asgjë
    }
    @unlink($gabim);
    @file_put_contents($f, json_encode($r, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES), LOCK_EX);
    return $r;
}

function encar_merr(int $id): ?string
{
    $c = curl_init(ENCAR_URL . $id);
    curl_setopt_array($c, [
        CURLOPT_RETURNTRANSFER => true, CURLOPT_FOLLOWLOCATION => false,
        CURLOPT_CONNECTTIMEOUT => 5, CURLOPT_TIMEOUT => 12, CURLOPT_ENCODING => '',
        CURLOPT_USERAGENT => 'AutoKorea-Raporti/1.0 (+https://auto-korea.com)',
    ]);
    $b = curl_exec($c);
    $kodi = curl_getinfo($c, CURLINFO_RESPONSE_CODE);
    if ($b === false || $kodi !== 200) {
        error_log("raporti-encar: vetura $id, HTTP $kodi " . curl_error($c));
        return null;
    }
    return $b;
}

function encar_lexo(string $bajte): ?array
{
    $html = mb_check_encoding($bajte, 'UTF-8') ? $bajte : mb_convert_encoding($bajte, 'UTF-8', 'CP949');
    if (!str_contains($html, 'tbl_total') || !str_contains($html, 'tbl_detail')) return null;

    $d = new DOMDocument();
    $me = libxml_use_internal_errors(true);
    $pa = preg_replace('/<meta[^>]+charset[^>]*>/i', '', $html);
    $d->loadHTML('<?xml encoding="UTF-8">' . $pa);
    libxml_clear_errors();
    libxml_use_internal_errors($me);
    $x = new DOMXPath($d);
    $t = fn($n) => $n ? trim(preg_replace('/\s+/u', ' ', $n->textContent)) : '';
    $ngjesh = fn(string $s) => preg_replace('/\s+/u', '', $s);
    $klasa = fn($k) => "contains(concat(' ',normalize-space(@class),' '),' $k ')";
    $zgjedhur = function ($tr) use ($x, $t, $klasa) {
        $o = [];
        foreach ($x->query(".//span[{$klasa('txt_state')} and ({$klasa('on')} or {$klasa('active')})]", $tr) as $s) $o[] = $t($s);
        return $o;
    };

    // 1. Të dhënat bazë
    $baza = [];
    foreach ($x->query("//table[{$klasa('ckst')}]//th") as $th) {
        $td = $x->query('following-sibling::td[1]', $th)->item(0);
        if ($t($th) !== '') $baza[$ngjesh($t($th))] = $t($td);
    }
    preg_match_all('/(\d{4})년\s*(\d{2})월\s*(\d{2})일/u', $baza['검사유효기간'] ?? '', $m, PREG_SET_ORDER);
    $fundi = $m ? end($m) : null;
    preg_match('/성능번호\s*제\s*([0-9A-Za-z-]+)/u', $html, $nr);
    $data = null;
    foreach ($x->query("//p[{$klasa('date')}]") as $p) {
        if (preg_match('/(\d{4})년\s*(\d{2})월\s*(\d{2})일/u', $t($p), $m)) $data = "$m[3].$m[2].$m[1]";
    }

    // 2. Gjendja e përgjithshme
    $tot = [];
    foreach ($x->query("//table[{$klasa('tbl_total')}]//tbody/tr | //table[{$klasa('tbl_repair')}]//tbody/tr") as $tr) {
        $th = $ngjesh(str_replace('자세히보기', '', $t($x->query('.//th', $tr)->item(0))));
        $det = [];
        foreach ($x->query(".//span[{$klasa('txt_detail')}]", $tr) as $s) if ($t($s) !== '') $det[] = $t($s);
        $tot[$th] = ['z' => $zgjedhur($tr), 'd' => $det];
    }
    $po = fn(string $k) => in_array('있음', $tot[$k]['z'] ?? [], true);

    // 3. Pjesët e ndërruara ose të riparuara (të dhënat janë në JavaScript-in e faqes)
    $pjeset = [];
    if (preg_match('/performanceCheck\.init\s*\((.*?)\)\s*;/s', $html, $m)
        && preg_match_all('/"(\w+)"\s*:\s*\[([^\]]*)\]/', $m[1], $pj, PREG_SET_ORDER)) {
        foreach ($pj as [, $kodi, $vlera]) {
            preg_match_all('/"(\w+)"/', $vlera, $v);
            if (!$v[1]) continue;
            [$emri, $str] = ENCAR_PJESET[$kodi] ?? ['Pjesë tjetër', true];
            $puna = array_unique(array_map(fn($k) => ENCAR_PUNA[$k] ?? 'Me shënim', $v[1]));
            $pjeset[] = ['kodi' => $kodi, 'emri' => $emri, 'puna' => implode(', ', $puna), 'strukture' => $str];
        }
    }

    // 4. Kontrolli i detajuar
    $grupet = [];
    $grup = $nen = '';
    foreach ($x->query("//table[{$klasa('tbl_detail')}]//tbody/tr") as $tr) {
        $th = [];
        foreach ($x->query('./th', $tr) as $n) $th[] = $ngjesh($t($n));
        if (!$th) continue;
        $zeri = array_pop($th);
        if ($th && isset(ENCAR_GRUPET[$th[0]])) { $grup = array_shift($th); $nen = ''; }
        if ($th) $nen = end($th);
        $emri = ENCAR_ZERAT["$grup>$zeri"] ?? ENCAR_ZERAT["$nen>$zeri"] ?? ENCAR_ZERAT[$zeri] ?? null;
        if ($emri === null) {
            error_log("raporti-encar: zë pa përkthim \"$grup>$nen>$zeri\"");
            $emri = 'Pikë tjetër kontrolli';
        }
        if ($emri === 'Diagnoza kompjuterike') $g = $zeri === '변속기' ? 'Ndërruesi dhe transmisioni' : 'Motori';
        else $g = ENCAR_GRUPET[$grup] ?? 'Të tjera';
        $z = $zgjedhur($tr)[0] ?? null;
        [$vlera, $lloji] = $z === null ? ['Pa shënim', 'pa'] : (ENCAR_GJENDJA[$z] ?? ['Me shënim', 'keq']);
        if ($zeri === '연료누출(LP가스포함)') $vlera = $z === '없음' ? 'Nuk ka' : $vlera;
        $grupet[$g][] = ['emri' => $emri, 'vlera' => $vlera, 'lloji' => $lloji];
    }
    $kontrolli = [];
    foreach ($grupet as $g => $zerat) $kontrolli[] = ['emri' => $g, 'zerat' => $zerat];

    $sh = $t($x->query("//table[{$klasa('tbl_opinion')}]//td")->item(0));
    $shenimi = encar_shenimi($sh);
    $aksident = $po('사고이력');
    $foto = [];
    foreach ($x->query("//img[contains(@src,'/cars/inspection/')]") as $i) $foto[] = $i->getAttribute('src');

    $r = [
        'data' => $data, 'numri' => $nr[1] ?? null, 'shasia' => $baza['차대번호'] ?? null,
        'kontrolli_deri' => $fundi ? "$fundi[3].$fundi[2].$fundi[1]" : null,
        'km' => (int) preg_replace('/\D/', '', $tot['주행거리']['d'][0] ?? ''),
        'gazrat' => encar_gazrat($tot['배출가스'] ?? null),
        'aksident' => $aksident, 'riparim_i_thjeshte' => $po('단순수리'),
        'pjeset' => $pjeset, 'kontrolli' => $kontrolli, 'shenimi' => $shenimi, 'foto' => $foto,
    ];
    $r['permbledhja'] = encar_permbledhja($r, $tot, $sh);
    return $r;
}

/** 11856566 won => "rreth 7.000 € (11.856.566 won)" */
function encar_shuma(int $won): string
{
    $e = $won / ENCAR_WON_PER_EURO;
    $e = $e >= 1000 ? round($e / 100) * 100 : max(10, round($e / 10) * 10);
    return 'rreth ' . number_format($e, 0, ',', '.') . "\u{00A0}€ (" . number_format($won, 0, ',', '.') . ' won)';
}

function encar_gazrat(?array $g): ?string
{
    if (!$g || !$g['d']) return null;
    $em = ['일산화탄소' => 'CO', '탄화수소' => 'HC', '매연' => 'Tymi'];
    $o = [];
    foreach ($g['d'] as $i => $v) {
        $o[] = trim(($em[$g['z'][$i] ?? ''] ?? '') . ' ' . str_replace(['.', 'ppm'], [',', ' ppm'], $v));
    }
    return implode(', ', $o);
}

function encar_permbledhja(array $r, array $tot, string $sh): array
{
    $o = [];
    $shto = function (bool $mire, string $titulli, string $teksti) use (&$o) {
        $o[] = ['mire' => $mire, 'titulli' => $titulli, 'teksti' => $teksti];
    };
    $emrat = fn(bool $s) => implode(', ', array_map(
        fn($p) => mb_strtolower(mb_substr($p['emri'], 0, 1)) . str_replace(', ', ' ', mb_substr($p['emri'], 1)),
        array_filter($r['pjeset'], fn($p) => $p['strukture'] === $s)));
    $fjali = fn(string $s) => mb_strtoupper(mb_substr($s, 0, 1)) . mb_substr($s, 1) . '.';

    if ($r['aksident']) {
        $e = $emrat(true);
        $shto(false, 'Ka aksident në strukturë', $e ? $fjali($e) : 'E shënuar në raport. Pyetni për detajet.');
    } else {
        $shto(true, 'Struktura pa aksident', 'Asnjë dëmtim ose ndërrim në pjesët mbajtëse.');
    }
    $km = number_format($r['km'], 0, ',', '.');
    if (in_array('불량', $tot['주행거리계기상태']['z'] ?? [], true)) $shto(false, 'Matësi i kilometrave jo në rregull', "Shënohen $km km.");
    else $shto(true, 'Kilometrat në rregull', "$km km ditën e kontrollit. Matësi punon mirë.");

    $lloji = ['침수' => 'përmbytje', '화재' => 'zjarr', '렌트' => 'veturë me qira', '리스' => 'lizing', '영업용' => 'përdorim komercial', '관용' => 'veturë zyrtare'];
    $det = function (string $k) use ($tot, $lloji) {
        $v = [];
        foreach ($tot[$k]['d'] ?? [] as $d) foreach ($lloji as $kr => $al) if (str_contains($d, $kr)) $v[] = $al;
        return implode(', ', array_unique($v));
    };
    if (in_array('있음', $tot['특별이력']['z'] ?? [], true)) $shto(false, 'Ka histori të veçantë', $fjali($det('특별이력') ?: 'përmbytje ose zjarr'));
    else $shto(true, 'Pa përmbytje dhe pa zjarr', 'Nuk ka histori të veçantë.');
    if (in_array('있음', $tot['용도변경']['z'] ?? [], true)) $shto(false, 'Përdorim i mëparshëm', $fjali($det('용도변경') ?: 'e shënuar në raport'));
    if (in_array('있음', $tot['튜닝']['z'] ?? [], true)) $shto(false, 'Ka modifikime', 'Vetura është modifikuar.');

    $n = count(array_filter($r['pjeset'], fn($p) => !$p['strukture']));
    if ($n) $shto(false, $n === 1 ? 'Një pjesë e jashtme e punuar' : "$n pjesë të jashtme të punuara", $fjali($emrat(false)));
    elseif ($r['riparim_i_thjeshte']) $shto(false, 'Ka riparim të thjeshtë', 'E shënuar në raport, pa pjesë të veçanta.');
    else $shto(true, 'Pa pjesë të ndërruara', 'Pjesët e jashtme nuk kanë shënime.');

    $keq = [];
    foreach ($r['kontrolli'] as $g) foreach ($g['zerat'] as $z) if ($z['lloji'] === 'keq') $keq[] = $z['emri'] . ': ' . mb_strtolower($z['vlera']);
    if ($keq) $shto(false, 'Kërkon kontroll mekanik', implode('. ', $keq) . '.');

    if (in_array('해당', $tot['리콜대상']['z'] ?? [], true)) {
        $d = implode(' ', $tot['리콜대상']['d']);
        $tx = str_contains($d, '미이행') ? 'Puna ende nuk është kryer.' : (str_contains($d, '이행') ? 'Puna është kryer.' : 'Pyetni nëse puna është kryer.');
        $shto(str_contains($d, '이행') && !str_contains($d, '미이행'), 'Ka thirrje për servis nga prodhuesi', "Recall. $tx");
    }
    $rip = array_values(array_filter($r['shenimi']['riparimet'], fn($x) => $x['kush'] === 'vetura' && $x['won'] > 0));
    if ($rip) $shto(false, 'Riparime me sigurim: ' . encar_shuma($rip[0]['won']), $rip[0]['here'] . ' herë, sipas historisë së sigurimit në Kore.');
    elseif (preg_match('/보험\s*이력\s*있음/u', $sh)) $shto(false, 'Ka histori sigurimi', 'E shënuar nga kontrolluesi, pa shumë.');
    $i_pari = array_shift($o); // aksidenti del gjithmonë i pari
    usort($o, fn($a, $b) => $b['mire'] <=> $a['mire']);
    array_unshift($o, $i_pari);
    return $o;
}

/** Përkthen shënimin e lirë me rregulla. Çka s'njihet nuk shfaqet koreanisht, por lajmërohet. */
function encar_shenimi(string $s): array
{
    $o = $riparimet = [];
    // Shumat e sigurimit: "내차피해5회 (11,856,566원)"
    $s = preg_replace_callback('/(내차|상대차)\s*피해\s*(?::|은|는)?\s*(\d+)\s*(?:회|건)\s*[(\/:,]*\s*([\d,]+)\s*원\)?/u', function ($m) use (&$o, &$riparimet) {
        $won = (int) str_replace(',', '', $m[3]);
        $riparimet[] = ['kush' => $m[1] === '내차' ? 'vetura' : 'tjetra', 'here' => (int) $m[2], 'won' => $won];
        return ' ';
    }, $s);
    $rregullat = [
        '/\(?신한EZ[^)]*?\)?[^.]*?보험료[^.]*?원\s*(\(?부가세포함\)?)?\)?/u' => '',
        '/보험\s*이력\s*있음/u' => 'Ka histori sigurimi.',
        '/(국토부)?\s*정비\s*이력\s*있음/u' => 'Ka histori servisimi.',
        '/보증보험료\s*납입계좌[^.]*\.?/u' => '',
        '/신한손보\s*성능보증\s*접수처\s*[\d-]*/u' => '',
        '/볼트체결\s*탈부착\s*부품[^.]*제외\s*됩니다/u' => 'Pjesët me bulona dhe ato që çmontohen nuk janë kontrolluar.',
        '/FRP\s*또는\s*비금속[^.]*?제외\s*되며,?/u' => 'Pjesët jometalike dhe ato që çmontohen nuk janë kontrolluar.',
        '/리콜\s*확인\s*요(망)?/u' => 'Recall-i duhet verifikuar te prodhuesi.',
        '/리콜\s*관련\s*제조사\s*확인\s*필요/u' => 'Recall-i duhet verifikuar te prodhuesi.',
        '/써포트\s*보증\s*제외/u' => 'Suporti i radiatorit nuk mbulohet nga garancia e kontrollit.',
        '/A\(흠집\)\s*U\(요철\)\s*T\(손상\)\s*보증\s*제외/u' => 'Gërvishtjet, gropëzat dhe dëmtimet sipërfaqësore nuk mbulohen nga garancia e kontrollit.',
        '/FRP\s*\/?\s*크로스(맴|멤)버\s*(프론트패널\s*)?볼트\s*체결\s*방식\s*점검\s*제외/u' => 'Pjesët FRP dhe traversat me bulona nuk janë kontrolluar.',
        '/\(?FRP\s*및\s*카본재질\s*판독불가\s*보증사항에서\s*제외됨\)?/u' => 'Pjesët FRP dhe karbon nuk janë kontrolluar.',
        '/부분적인\s*판금\s*퍼티\s*도색\s*및\s*부식\s*탈부착\s*가능한\s*골격부품\s*교환은\s*고지하지\s*않습니다/u' => 'Riparimet e vogla dhe ndërrimi i pjesëve strukturore që çmontohen nuk raportohen.',
        '/비금속[^.]*?탈부착[^.]*?제외\s*되며,?/u' => 'Pjesët jometalike dhe ato që çmontohen nuk janë kontrolluar.',
        '/중고차\s*특성\s*상[^.]*?있을\s*수\s*있(습니다|음)/u' => 'Mund të ketë pak ndryshk, llamarinë të rregulluar ose lyerje.',
    ];
    foreach ($rregullat as $rx => $al) {
        $s = preg_replace($rx, ' ', $s, -1, $n);
        if ($n && $al !== '') $o[] = $al;
    }
    // Shënime për pjesë konkrete: "(운)앞뒤도어, 쿼터 부분판금"
    $s = preg_replace_callback('/[^.]*?(판금|도장|도색|교환)[^.]*/u', function ($m) use (&$o) {
        $f = $m[0]; $pj = [];
        $ana = preg_match('/\(?운\)|운전석/u', $f) ? ' në anën e shoferit' : (preg_match('/\(?조\)|조수석/u', $f) ? ' në anën e pasagjerit' : '');
        if (preg_match('/앞뒤\s*도어/u', $f)) $pj[] = "të dy dyert$ana"; elseif (preg_match('/도어/u', $f)) $pj[] = "dera$ana";
        if (preg_match('/(프론트)?\s*휀[더다]/u', $f)) $pj[] = "krahu i përparmë$ana";
        if (preg_match('/좌우\s*쿼터/u', $f)) $pj[] = 'të dy krahët e prapmë'; elseif (preg_match('/쿼터/u', $f)) $pj[] = 'krahu i prapmë';
        if (preg_match('/후드|본넷/u', $f)) $pj[] = 'hauba';
        if (preg_match('/트렁크/u', $f)) $pj[] = 'kapaku i bagazhit';
        if (preg_match('/범퍼/u', $f)) $pj[] = 'parakolpi';
        if (!$pj) return $f;
        $pu = array_filter([str_contains($f, '판금') ? 'llamarinë' : '', preg_match('/도장|도색/u', $f) ? 'lyerje' : '', str_contains($f, '교환') ? 'ndërrim' : '']);
        array_unshift($o, 'Punë e vogël (' . implode(', ', $pu) . '): ' . implode(', ', $pj) . '.');
        return ' ';
    }, $s);
    $mbetur = preg_replace('/[^\x{AC00}-\x{D7A3}]/u', '', $s);
    return ['fjalite' => array_values(array_unique($o)), 'ka_tjeter' => mb_strlen($mbetur) > 3, 'riparimet' => $riparimet];
}

/* ------------------------------------------------------------------ Pamja */

function encar_raporti_html(int $id): string
{
    $h = fn($s) => htmlspecialchars((string) $s, ENT_QUOTES, 'UTF-8');
    $r = encar_raporti($id);
    if (!$r) {
        $wa = 'https://wa.me/' . ENCAR_WHATSAPP . '?text=' . rawurlencode("Përshëndetje, dua raportin e veturës: https://auto-korea.com/car?id=$id");
        return encar_css() . '<section class="rap" id="raporti"><h2>Raporti i veturës</h2><div class="rap-k"><p>Raporti i kësaj veture nuk është i gatshëm tani. Jua dërgojmë në WhatsApp.</p><p><a class="rap-b" href="' . $h($wa) . '">Kërko raportin</a></p></div></section>';
    }
    return encar_raporti_pamja($r);
}

/** HTML-ja e një raporti që e kemi tashmë. */
function encar_raporti_pamja(array $r): string
{
    $h = fn($s) => htmlspecialchars((string) $s, ENT_QUOTES, 'UTF-8');
    $o = encar_css() . '<section class="rap" id="raporti"><h2>Raporti i veturës</h2><p class="rap-m">Kontroll teknik në Kore' . ($r['data'] ? ', ' . $h($r['data']) : '') . '. I përkthyer nga raporti origjinal.</p>';
    $o .= '<div class="rap-k"><ul class="rap-p">';
    foreach ($r['permbledhja'] as $p) {
        $o .= '<li><i class="' . ($p['mire'] ? 'ok' : 'kuj') . '" aria-hidden="true">' . ($p['mire'] ? '✓' : '!') . '</i><span><b>' . $h($p['titulli']) . '</b>' . $h($p['teksti']) . '</span></li>';
    }
    $o .= '</ul></div>';
    if ($r['pjeset']) {
        $o .= '<div class="rap-k"><h3>Pjesët e ndërruara ose të punuara</h3><div class="rap-v">' . encar_vizatimi($r['pjeset']) . '<ul class="rap-l">';
        foreach ($r['pjeset'] as $p) $o .= '<li><span>' . $h($p['emri']) . ($p['strukture'] ? ' <small>(strukturë)</small>' : '') . '</span><mark>' . $h($p['puna']) . '</mark></li>';
        $o .= '</ul></div></div>';
    }
    $o .= '<div class="rap-k rap-g">';
    foreach ($r['kontrolli'] as $i => $g) {
        $n = array_count_values(array_column($g['zerat'], 'lloji'));
        $keq = $n['keq'] ?? 0;
        $per = implode(', ', array_filter([$keq ? "$keq jo në rregull" : '', ($n['ok'] ?? 0) ? $n['ok'] . ' në rregull' : '', ($n['pa'] ?? 0) ? $n['pa'] . ' pa shënim' : '']));
        $o .= '<details' . ($keq || $i === 0 ? ' open' : '') . '><summary><span><b>' . $h($g['emri']) . '</b><em class="' . ($keq ? 'keq' : 'ok') . '">' . $h($per) . '</em></span></summary><dl>';
        foreach ($g['zerat'] as $z) $o .= '<div><dt>' . $h($z['emri']) . '</dt><dd class="' . $z['lloji'] . '">' . $h($z['vlera']) . '</dd></div>';
        $o .= '</dl></details>';
    }
    $o .= '</div>';
    if ($r['foto']) {
        $o .= '<div class="rap-f">';
        foreach (array_slice($r['foto'], 0, 2) as $i => $f) $o .= '<img loading="lazy" src="' . $h($f) . '" alt="' . ($i ? 'Prapa' : 'Para') . ', gjatë kontrollit">';
        $o .= '</div>';
    }
    $o .= '<dl class="rap-d">';
    foreach (['Numri i shasisë' => $r['shasia'], 'Gazrat e shkarkimit' => $r['gazrat'], 'Kontrolli i rregullt vlen deri' => $r['kontrolli_deri'], 'Numri i raportit' => $r['numri']] as $k => $v) {
        if ($v) $o .= '<div><dt>' . $h($k) . '</dt><dd>' . $h($v) . '</dd></div>';
    }
    $o .= '</dl>';
    $sh = $r['shenimi']['fjalite'];
    foreach ($r['shenimi']['riparimet'] ?? [] as $x) if ($x['kush'] === 'tjetra') $sh[] = 'Dëme te veturat e tjera: ' . $x['here'] . ' herë, ' . encar_shuma($x['won']) . '.';
    if ($r['shenimi']['ka_tjeter']) $sh[] = 'Ka edhe shënime të tjera në raport. Na pyetni për to.';
    if ($sh) $o .= '<p class="rap-m"><b>Shënim i kontrolluesit:</b> ' . $h(implode(' ', $sh)) . '</p>';
    return $o . '<p class="rap-s">Sipas rregullave koreane, ndërrimi i haubës, krahut ose derës quhet riparim i thjeshtë. Aksident quhet vetëm kur preket struktura.</p></section>';
}

function encar_vizatimi(array $pjeset): string
{
    $l = ['frontFenderLeft' => 'M58 52 L70 54 L66 128 L50 130 Q46 84 58 52z', 'frontDoorLeft' => 'M50 136 L66 134 L75 180 L75 226 L50 226z',
        'rearDoorLeft' => 'M50 232 L75 232 L75 284 L68 312 L50 312z', 'quarterPanelLeft' => 'M50 318 L66 318 L68 384 L58 386 Q48 352 50 318z'];
    $q = ['hood' => 'M74 52 Q120 36 166 52 L170 128 Q120 114 70 128z', 'roofPanel' => 'M80 182 Q120 174 160 182 L160 282 Q120 288 80 282z',
        'trunkLead' => 'M72 328 Q120 338 168 328 L166 388 Q120 398 74 388z'];
    $prekur = array_flip(array_column($pjeset, 'kodi'));
    $p = fn($k, $d, $x = '') => '<path d="' . $d . '" fill="' . (isset($prekur[$k]) ? '#FFB547' : '#fff') . '"' . $x . '/>';
    $o = '<svg viewBox="36 8 168 416" width="150" role="img" aria-label="Vetura nga lart, me pjesët e prekura të ngjyrosura" stroke="#151619" stroke-width="1.6" stroke-linejoin="round">'
        . '<path d="M62 34 Q120 8 178 34 L174 48 Q120 28 66 48z" fill="#fff"/><path d="M70 134 Q120 120 170 134 L160 176 Q120 168 80 176z" fill="#DDDFE4"/>'
        . '<path d="M80 288 Q120 294 160 288 L168 322 Q120 332 72 322z" fill="#DDDFE4"/><path d="M60 392 Q120 406 180 392 L176 408 Q120 424 64 408z" fill="#fff"/>';
    foreach ($q as $k => $d) $o .= $p($k, $d);
    foreach ($l as $k => $d) $o .= $p($k, $d) . $p(str_replace('Left', 'Right', $k), $d, ' transform="matrix(-1 0 0 1 240 0)"');
    return $o . '</svg>';
}

function encar_css(): string
{
    static $dhene = false;
    if ($dhene) return '';
    $dhene = true;
    return '<style>.rap{color:#151619;font-size:16px;line-height:1.45;scroll-margin-top:90px}.rap h2{font-size:24px;font-weight:700;margin:0 0 6px}.rap h3{font-size:18px;font-weight:650;margin:0 0 14px}'
        . '.rap-m{color:#44474F;margin:0 0 16px}.rap-s{font-size:14px;color:#565A63;margin:12px 0 0}.rap-k{background:#fff;border-radius:18px;padding:16px 20px;margin-bottom:12px}'
        . '.rap ul{list-style:none;margin:0;padding:0}.rap-p{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(290px,100%),1fr));gap:18px 28px}.rap-p li{display:flex;gap:14px;font-size:15px;color:#44474F}'
        . '.rap-p b{display:block;font-size:17px;color:#151619}.rap-p i{flex:0 0 28px;height:28px;border-radius:50%;display:grid;place-items:center;font-style:normal;font-weight:700}.rap-p .ok{background:#DDEFE4;color:#14593A}.rap-p .kuj{background:#FFB547;color:#151619}'
        . '.rap-v{display:flex;flex-wrap:wrap;gap:20px 36px;align-items:center;justify-content:center}.rap-l{flex:1 1 240px}.rap-l li{display:flex;justify-content:space-between;gap:12px;padding:11px 0;border-top:1px solid #DDDFE4}.rap mark{background:#FFB547;color:#151619;border-radius:6px;padding:1px 9px;font-weight:650;white-space:nowrap}'
        . '.rap-g{padding:4px 20px}.rap details+details{border-top:1px solid #DDDFE4}.rap summary{cursor:pointer;min-height:66px;display:flex;align-items:center;justify-content:space-between;list-style:none}.rap summary::-webkit-details-marker{display:none}.rap summary::after{content:"";width:9px;height:9px;border:solid #151619;border-width:0 2px 2px 0;transform:rotate(45deg)}.rap details[open] summary::after{transform:rotate(225deg)}'
        . '.rap summary b{display:block;font-size:18px}.rap summary em{font-style:normal;font-size:15px}.rap .ok{color:#14593A}.rap .keq{color:#A3240F}.rap .pa{color:#565A63}.rap dl{margin:0;padding-bottom:12px}.rap dl div{display:flex;justify-content:space-between;gap:16px;padding:8px 0}.rap dd{margin:0;font-weight:650;text-align:right;white-space:nowrap}'
        . '.rap-f{display:grid;grid-template-columns:1fr 1fr;gap:12px;margin-bottom:12px}.rap-f img{width:100%;aspect-ratio:4/3;object-fit:cover;border-radius:14px}.rap-d div{border-top:1px solid #C9CCD3}.rap-b{display:inline-flex;align-items:center;min-height:50px;padding:0 20px;background:#FFB547;color:#151619;border-radius:12px;font-weight:700;text-decoration:none}</style>';
}

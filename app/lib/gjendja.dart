import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'njoftimet.dart';

class Filtrat {
  Filtrat([Map<String, String>? v]) : v = {...?v};
  final Map<String, String> v;
  String operator [](String k) => v[k] ?? '';
  void operator []=(String k, String x) => x.isEmpty ? v.remove(k) : v[k] = x;
  Filtrat kopje() => Filtrat(v);
  bool get bosh => v.isEmpty;

  /// Teksti për çdo filtër: (çelësi, teksti).
  List<(String, String)> cipat(Gjendja g) => [
        if (this['marka'].isNotEmpty) ('marka', g.emriMarkes(this['marka'])),
        if (this['modeli'].isNotEmpty) ('modeli', g.emriModelit(this['marka'], this['modeli'])),
        if (this['karburanti'].isNotEmpty) ('karburanti', this['karburanti']),
        if (this['cmimi'].isNotEmpty) ('cmimi', 'Deri ${euro(int.parse(this['cmimi']))}'),
        if (this['viti'].isNotEmpty) ('viti', 'Nga ${this['viti']}'),
        if (this['km'].isNotEmpty) ('km', 'Deri ${numri(int.parse(this['km']))} km'),
      ];
  String titulli(Gjendja g) {
    final m = [if (this['marka'].isNotEmpty) g.emriMarkes(this['marka']), if (this['modeli'].isNotEmpty) g.emriModelit(this['marka'], this['modeli'])].join(' ');
    if (m.isNotEmpty) return m;
    final c = cipat(g);
    return c.isEmpty ? 'Veturat' : c.first.$2;
  }

  String pershkrimi(Gjendja g) => cipat(g).map((c) => c.$2).join(', ');
}

/// Gjithçka që e mban telefoni: të ruajturat, kërkimet, porosia dhe hyrja e adminit.
class Gjendja extends ChangeNotifier {
  Gjendja(this.api, this._p, {this.sekretet = const FlutterSecureStorage(), UraNjoftimeve? ura}) : ura = ura ?? UraNjoftimeve();
  final Api api;
  final SharedPreferences _p;
  final FlutterSecureStorage? sekretet;

  Harta? ballina;
  ApiGabim? gabimi;
  List<Harta> ruajtura = [];
  List<Harta> kerkimet = [];
  String? kodi;
  Harta? porosia;
  String? token;

  final UraNjoftimeve ura;
  String? njoftimet, _tokenTel;
  Timer? _pritja;

  static Future<Gjendja> hap(Api api) async {
    final g = Gjendja(api, await SharedPreferences.getInstance());
    await g.lexo();
    return g;
  }

  List<Harta> _lista(String k) {
    try {
      return [for (final x in jsonDecode(_p.getString(k) ?? '[]') as List) x as Harta];
    } catch (_) {
      return [];
    }
  }

  Harta? _harta(String k) {
    try {
      final s = _p.getString(k);
      return s == null ? null : jsonDecode(s) as Harta;
    } catch (_) {
      return null;
    }
  }

  Future<void> lexo() async {
    ruajtura = _lista('ruajtura');
    kerkimet = _lista('kerkimet');
    ballina = _harta('ballina');
    kodi = _p.getString('kodi');
    porosia = _harta('porosia');
    try {
      token = await sekretet?.read(key: 'token');
    } catch (_) {
      token = null;
    }
  }

  void _shkruaj(String k, Object? v) => v == null ? _p.remove(k) : _p.setString(k, v is String ? v : jsonEncode(v));

  /* Ballina dhe cilësimet */
  Future<void> rifresko() async {
    try {
      ballina = await api.thirr('/ballina');
      gabimi = null;
      _shkruaj('ballina', ballina);
    } on ApiGabim catch (e) {
      gabimi = e;
    }
    notifyListeners();
    await Future.wait([rifreskoPorosine(), kontrolloCmimet(), kontrolloKerkimet()]);
    // Pas rifreskimit, që serveri ta dijë çmimin që klienti sapo e pa
    await shikoNjoftimet();
  }

  Harta get cilesimet => (ballina?['cilesimet'] as Harta?) ?? const {};
  String get telefoni => '${cilesimet['telefoni'] ?? '+383 44 488 978'}';
  String get whatsapp => '${cilesimet['whatsapp'] ?? '38344488978'}';
  double get norma => double.tryParse('${cilesimet['norma'] ?? 8}') ?? 8;
  Uri wa([String teksti = '']) => Uri.https('wa.me', '/$whatsapp', teksti.isEmpty ? null : {'text': teksti});
  List<Vetura> get zgjedhura => [for (final v in ballina?['veturat'] as List? ?? []) Vetura(v as Harta)];
  List<Harta> get markat => [for (final m in ballina?['markat'] as List? ?? []) m as Harta];
  List<String> get hapat => [for (final h in ballina?['hapat'] as List? ?? const ['Kontrata u nënshkrua', 'U kontrollua dhe u nis', 'Në det, drejt Durrësit', 'Dogana', 'Gati në Prishtinë']) '$h'];
  String emriMarkes(String id) => '${markat.where((m) => m['id'] == id).firstOrNull?['emri'] ?? id}';
  List<Harta> modelet(String marka) => [for (final m in markat.where((m) => m['id'] == marka).firstOrNull?['modelet'] as List? ?? []) m as Harta];
  String emriModelit(String marka, String id) => '${modelet(marka).where((m) => m['id'] == id).firstOrNull?['emri'] ?? id}';

  /* Të ruajturat */
  bool eRuajtur(Vetura v) => ruajtura.any((r) => r['celesi'] == v.celesi);
  void ndrroRuajtjen(Vetura v) {
    if (eRuajtur(v)) {
      ruajtura.removeWhere((r) => r['celesi'] == v.celesi);
    } else {
      ruajtura.insert(0, {'celesi': v.celesi, 'vetura': {...v.j, 'fotot': v.fotot.take(1).toList()}, 'cmimi': v.cmimi, 'pare': true});
      pyetPerNjoftime();
    }
    ndryshoi();
    _shkruaj('ruajtura', ruajtura);
    notifyListeners();
  }

  /// Pasi hapet vetura, ruhet numri i saj te serveri që t'i ndiqet çmimi.
  void perditeso(Vetura v) {
    for (final r in ruajtura) {
      if (r['celesi'] == v.celesi) {
        r['vetura'] = {...v.j, 'fotot': v.fotot.take(1).toList()};
        ndryshoi();
      }
    }
    _shkruaj('ruajtura', ruajtura);
  }

  int ulja(Harta r) => (r['cmimi'] as int? ?? 0) - Vetura(r['vetura'] as Harta).cmimi;

  Future<void> kontrolloCmimet() async {
    // Të ruajturat nga lista ende s'kanë numër te serveri: hapen një herë
    for (final r in ruajtura.where((r) => Vetura(r['vetura'] as Harta).id == null).take(5).toList()) {
      try {
        final v = Vetura((await api.thirr('/vetura/${Vetura(r['vetura'] as Harta).rruga}'))['vetura'] as Harta);
        r['vetura'] = {...v.j, 'fotot': v.fotot.take(1).toList()};
      } on ApiGabim {
        continue;
      }
    }
    final id = [for (final r in ruajtura) Vetura(r['vetura'] as Harta).id].whereType<int>().toList();
    if (id.isEmpty) return;
    try {
      final j = await api.thirr('/cmimet', trupi: {'id': id});
      for (final c in j['cmimet'] as List) {
        for (final r in ruajtura) {
          final v = r['vetura'] as Harta;
          if (v['id'] != c['id']) continue;
          if (c['cmimi'] != null && c['cmimi'] != v['cmimi']) r['pare'] = false;
          v['cmimi'] = c['cmimi'] ?? v['cmimi'];
          v['statusi'] = c['statusi'];
        }
      }
      _shkruaj('ruajtura', ruajtura);
      notifyListeners();
    } on ApiGabim {
      return;
    }
  }

  /* Kërkimet e ruajtura */
  String _celesiK(Filtrat f) => jsonEncode(Map.fromEntries(f.v.entries.toList()..sort((a, b) => a.key.compareTo(b.key))));
  bool kerkimIRuajtur(Filtrat f) => kerkimet.any((k) => k['celesi'] == _celesiK(f));
  void ndrroKerkimin(Filtrat f, List<Vetura> tani) {
    if (kerkimIRuajtur(f)) {
      kerkimet.removeWhere((k) => k['celesi'] == _celesiK(f));
    } else {
      kerkimet.insert(0, {'celesi': _celesiK(f), 'f': f.v, 'ndezur': true, 'pare': [for (final v in tani) v.celesi], 'reja': 0});
      pyetPerNjoftime();
    }
    ndryshoi();
    _shkruaj('kerkimet', kerkimet);
    notifyListeners();
  }

  void ndrroNjoftimin(Harta k) {
    k['ndezur'] = k['ndezur'] != true;
    if (k['ndezur'] != true) k['reja'] = 0;
    ndryshoi();
    _shkruaj('kerkimet', kerkimet);
    notifyListeners();
  }

  Future<void> kontrolloKerkimet() async {
    for (final k in kerkimet.where((k) => k['ndezur'] == true).take(5).toList()) {
      try {
        final j = await api.thirr('/veturat', pyetja: Filtrat({for (final e in (k['f'] as Map).entries) '${e.key}': '${e.value}'}).v);
        if (j['rezerve'] == true) continue;
        final pare = {...(k['pare'] as List).cast<String>()};
        k['reja'] = [for (final v in j['veturat'] as List) Vetura(v as Harta).celesi].where((c) => !pare.contains(c)).length;
      } on ApiGabim {
        continue;
      }
    }
    _shkruaj('kerkimet', kerkimet);
    notifyListeners();
  }

  void eShikova(Filtrat f, List<Vetura> l) {
    for (final k in kerkimet) {
      if (k['celesi'] != _celesiK(f)) continue;
      k['pare'] = {...(k['pare'] as List).cast<String>(), for (final v in l) v.celesi}.toList();
      k['reja'] = 0;
      _shkruaj('kerkimet', kerkimet);
    }
  }

  /// A ka diçka të re për t'u parë te Ruajtura?
  bool get kaTeReja => ruajtura.any((r) => r['pare'] == false) || kerkimet.any((k) => k['ndezur'] == true && (k['reja'] as int? ?? 0) > 0);
  void iPashe() {
    for (final r in ruajtura) r['pare'] = true;
    _shkruaj('ruajtura', ruajtura);
    notifyListeners();
  }

  /* Njoftimet */
  bool get njoftohet => njoftimet == 'lejuar';

  void lidhNjoftimet(void Function(Harta) kurHapet) {
    Future<void> prekja() async {
      final p = await ura.prekja();
      if (p != null) kurHapet(p);
    }

    ura.degjo(
        kurToken: (t) {
          if (t == _tokenTel) return;
          _tokenTel = t;
          ndryshoi();
        },
        kurPrekje: prekja);
    prekja();
  }

  /// Pyetja e iPhone-it del vetëm një herë, kur klienti ruan diçka për herë të parë.
  Future<void> pyetPerNjoftime() async {
    if (njoftimet != 'papyetur') return;
    njoftimet = 'po-pyet';
    njoftimet = await ura.lejo();
    notifyListeners();
    ndryshoi();
  }

  Future<void> ndrroNjoftimet() => njoftimet == 'papyetur' ? pyetPerNjoftime() : ura.cilesimet();

  Future<void> shikoNjoftimet() async {
    if (njoftimet == 'po-pyet') return;
    final para = njoftimet;
    njoftimet = await ura.gjendja();
    if (njoftimet != para) notifyListeners();
    // Kush ka ruajtur diçka para se të vinin njoftimet, pyetet kur e hap aplikacionin
    if (njoftimet == 'papyetur' && (ruajtura.isNotEmpty || kerkimet.isNotEmpty || kodi != null || token != null)) return pyetPerNjoftime();
    await sinkronizo();
  }

  /// Disa ndryshime radhazi dërgohen bashkë.
  void ndryshoi() {
    if (njoftimet == null || njoftimet == 'papyetur') return;
    _pritja?.cancel();
    _pritja = Timer(const Duration(seconds: 2), sinkronizo);
  }

  Future<void> sinkronizo() async {
    _tokenTel ??= await ura.token();
    final t = _tokenTel ?? _p.getString('token_tel');
    if (t == null) return;
    try {
      if (njoftohet) {
        await api.thirr('/pajisja',
            trupi: {
              'token': t,
              'ruajtura': [
                for (final v in ruajtura.map((r) => Vetura(r['vetura'] as Harta)))
                  if (v.id != null) {'id': v.id, 'cmimi': v.cmimi}
              ],
              'kerkimet': [for (final k in kerkimet) if (k['ndezur'] == true) k['f']],
              if (kodi != null) 'porosia': kodi,
            },
            token: token);
        _shkruaj('token_tel', t);
      } else if (njoftimet == 'ndaluar' && _p.getString('token_tel') != null) {
        await api.thirr('/pajisja/hiq', trupi: {'token': t});
        _shkruaj('token_tel', null);
      }
    } on ApiGabim {
      return; // provohet prapë kur hapet aplikacioni
    }
  }

  @override
  void dispose() {
    _pritja?.cancel();
    super.dispose();
  }

  /* Porosia */
  Future<void> ndiqPorosine(String k) async {
    final j = await api.thirr('/porosia', trupi: {'kodi': k});
    porosia = j['porosia'] as Harta;
    if (kodi != '${porosia!['kodi']}') {
      pyetPerNjoftime();
      ndryshoi();
    }
    kodi = '${porosia!['kodi']}';
    _shkruaj('kodi', kodi);
    _shkruaj('porosia', porosia);
    ura.porosia(jsonEncode({'kodi': kodi, 'vetura': '${porosia!['vetura']}', 'hapi': porosia!['hapi'] ?? 0, 'arrin': porosia!['arrin']})).ignore();
    notifyListeners();
  }

  Future<void> rifreskoPorosine() async {
    if (kodi == null) return;
    try {
      await ndiqPorosine(kodi!);
    } on ApiGabim catch (e) {
      if (e.kodi == 404) hiqPorosine();
    }
  }

  void hiqPorosine() {
    kodi = null;
    porosia = null;
    _shkruaj('kodi', null);
    _shkruaj('porosia', null);
    ura.porosia(null).ignore();
    ndryshoi();
    notifyListeners();
  }

  /* Admini */
  Future<void> hyr(String fjalekalimi) async {
    token = '${(await api.thirr('/admin/hyr', trupi: {'fjalekalimi': fjalekalimi}))['token']}';
    await sekretet?.write(key: 'token', value: token);
    pyetPerNjoftime();
    ndryshoi();
    notifyListeners();
  }

  Future<void> dil() async {
    final t = token;
    token = null;
    await sekretet?.delete(key: 'token');
    notifyListeners();
    ndryshoi();
    if (t != null) api.thirr('/admin/dil', trupi: {}, token: t).ignore();
  }

  Future<Uint8List> faturaPronarit(String nr, String lloji) => api.skedari('/admin/faturat/$nr.$lloji', token: token);
  Future<Uint8List> faturaIme(String lloji) => api.skedari('/porosia/fatura', trupi: {'kodi': kodi, 'lloji': lloji});

  Future<Harta> admin(String rruga, {Map<String, String>? pyetja, Harta? trupi}) async {
    try {
      return await api.thirr('/admin$rruga', pyetja: pyetja, trupi: trupi, token: token);
    } on ApiGabim catch (e) {
      if (e.kodi == 401) {
        token = null;
        await sekretet?.delete(key: 'token');
        notifyListeners();
      }
      rethrow;
    }
  }
}

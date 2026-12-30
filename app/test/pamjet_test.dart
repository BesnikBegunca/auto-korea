// Vizaton ekranet me shkronjat e vërteta te build/pamje dhe provon rrjedhat kryesore.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:autokorea/api.dart';
import 'package:autokorea/ekranet/admin.dart';
import 'package:autokorea/ekranet/kerko.dart';
import 'package:autokorea/ekranet/raporti.dart';
import 'package:autokorea/ekranet/rezultatet.dart';
import 'package:autokorea/ekranet/vetura.dart';
import 'package:autokorea/gjendja.dart';
import 'package:autokorea/main.dart';
import 'package:autokorea/njoftimet.dart';
import 'package:autokorea/pamja.dart';
import 'package:autokorea/pdf.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Harta te(String f) => jsonDecode(File('test/te_dhena/$f.json').readAsStringSync()) as Harta;

class ApiProve extends Api {
  final List<(String, Object?)> thirrjet = [];
  @override
  Future<Uint8List?> foto(String url) async {
    if (url.contains('_007')) return null; // një foto që nuk hapet
    final f = File('test/foto/${RegExp(r'\d{8}').firstMatch(url)?[0]}.jpg');
    return (f.existsSync() ? f : File('test/foto/tjeter.jpg')).readAsBytesSync();
  }

  @override
  Future<Uint8List> skedari(String rruga, {Harta? trupi, String? token}) async => File('test/te_dhena/fatura.png').readAsBytesSync();

  @override
  Future<Harta> thirr(String rruga, {Map<String, String>? pyetja, Harta? trupi, String? token}) async {
    thirrjet.add((rruga, trupi ?? pyetja));
    if (rruga == '/veturat') return te(pyetja?['modeli'] == 'X5' ? 'bosh' : 'veturat');
    if (rruga == '/kerkesa' && '${trupi!['emri']}'.length < 2) throw ApiGabim('Shkruani emrin tuaj.', kodi: 422, fusha: 'emri');
    if (rruga == '/cmimet') return {'ok': true, 'cmimet': [for (final i in trupi!['id'] as List) {'id': i, 'cmimi': i == 2 ? 12600 : 13600, 'statusi': 'aktive'}]};
    if (rruga.startsWith('/pajisja')) return {'ok': true};
    if (rruga == '/porosia') {
      if (trupi!['kodi'] == 'KEQ') throw ApiGabim('Ky kod nuk u gjet. Kontrollojeni edhe një herë.', kodi: 404);
      return te('porosia');
    }
    if (rruga == '/admin/hyr') return {'ok': true, 'token': 'x'};
    if (RegExp(r'^/admin/veturat/\d+$').hasMatch(rruga)) return {'ok': true, 'vetura': {...te('vetura-1')['vetura'] as Harta, 'cmimi': trupi!['cmimi'], 'statusi': trupi['statusi'], 'dore': true}};
    if (RegExp(r'^/admin/kerkesat/\d+$').hasMatch(rruga)) return {'ok': true};
    if (RegExp(r'^/admin/porosite/\d+').hasMatch(rruga)) {
      final p = (te('admin-porosite')['porosite'] as List).cast<Harta>().firstWhere((p) => rruga.contains('/${p['id']}'));
      return {'ok': true, 'porosia': {...p, if (rruga.endsWith('/fatura')) 'fatura': {'nr': '2027-0001', 'data': '2027-01-05T10:00:00+01:00', 'kodi': p['kodi'], 'klienti': p['klienti'], 'vetura': p['vetura'], 'totali': trupi!['cmimi'] ?? 13100, 'nenshkruar': trupi['vijat'] != null}}};
    }
    if (rruga.startsWith('/kerkesa')) return {'ok': true, 'wa': ''};
    if (RegExp(r'^/(vetura|raporti)/').hasMatch(rruga)) {
      final e = rruga.endsWith('/4') ? '4' : '1';
      return te('${rruga.split('/')[1]}-$e');
    }
    return te(rruga.substring(1).replaceAll('/', '-'));
  }
}

class UraProve extends UraNjoftimeve {
  UraProve([this.gj]);
  String? gj;
  int pyetje = 0;
  @override
  Future<String?> gjendja() async => gj;
  @override
  Future<String?> lejo() async {
    pyetje++;
    return gj = 'lejuar';
  }

  @override
  Future<String?> token() async => 'ab' * 32;
  @override
  Future<Harta?> prekja() async => null;
  final List<String?> porosite = [];
  @override
  Future<void> porosia(String? json) async => porosite.add(json);
}

void main() {
  final foto = <String, MemoryImage>{};
  setUpAll(() async {
    Future<ByteData> b(File f) => f.readAsBytes().then((x) => ByteData.sublistView(x));
    for (final (fam, l) in [('Archivo', ['Archivo-700']), ('ArchivoLogo', ['ArchivoLogo-800']), ('Figtree', ['Figtree-400', 'Figtree-600', 'Figtree-700'])]) {
      final x = FontLoader(fam);
      for (final f in l) x.addFont(b(File('fonts/$f.ttf')));
      await x.load();
    }
    final cfg = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Harta;
    final p = (cfg['packages'] as List).firstWhere((x) => x['name'] == 'cupertino_icons');
    final ik = File.fromUri(Uri.parse('${p['rootUri']}/').resolve('assets/CupertinoIcons.ttf'));
    await (FontLoader('packages/cupertino_icons/CupertinoIcons')..addFont(b(ik))).load();
    for (final f in Directory('test/foto').listSync().whereType<File>()) foto[f.uri.pathSegments.last.split('.').first] = MemoryImage(f.readAsBytesSync());
    fotoProve = (u) => foto.entries.where((e) => u.contains(e.key)).firstOrNull?.value ?? foto['tjeter']!;
  });

  final key = GlobalKey();
  Future<Gjendja> hap(WidgetTester t, {Widget? w, int tab = 0, bool plot = true, Size m = const Size(402, 874), double shkronja = 1, String? token, UraNjoftimeve? ura}) async {
    t.view
      ..physicalSize = m * 2
      ..devicePixelRatio = 2
      ..padding = const FakeViewPadding(top: 118, bottom: 68);
    t.platformDispatcher.textScaleFactorTestValue = shkronja;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    final g = Gjendja(ApiProve(), await SharedPreferences.getInstance(), sekretet: null, ura: ura ?? UraProve());
    await g.lexo();
    g.token = token;
    if (plot) {
      await g.rifresko();
      final z = g.zgjedhura;
      for (final i in [5, 2, 1]) g.ndrroRuajtjen(z[i]);
      g.ndrroKerkimin(Filtrat({'marka': 'BMW', 'modeli': 'X5', 'viti': '2020', 'cmimi': '40000'}), []);
      g.ndrroKerkimin(Filtrat({'marka': 'Volkswagen', 'modeli': 'Golf', 'karburanti': 'Dizel', 'cmimi': '20000'}), []);
      await g.kontrolloCmimet();
      await g.kontrolloKerkimet();
      await g.ndiqPorosine('ABCD2345');
    }
    if (ura == null && (tab == 1 || tab == 3)) g.njoftimet = 'lejuar';
    await t.pumpWidget(RepaintBoundary(key: key, child: Aplikacioni(g, fillimi: w ?? (tab == 0 ? null : Korniza(fillo: tab)))));
    await t.runAsync(() async {
      for (final f in <ImageProvider>[...foto.values, const AssetImage('assets/hero.jpg')]) await precacheImage(f, key.currentContext!);
    });
    await t.pump(const Duration(milliseconds: 700));
    await t.pump(const Duration(milliseconds: 700));
    return g;
  }

  Future<void> shot(WidgetTester t, String emri) async {
    await t.pump(const Duration(milliseconds: 500));
    await t.runAsync(() async {
      final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.5);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      final f = File('build/pamje/$emri.png');
      await f.create(recursive: true);
      await f.writeAsBytes(png!.buffer.asUint8List());
    });
    expect(t.takeException(), isNull, reason: emri);
  }

  Future<void> rreshqit(WidgetTester t, double y) async {
    await t.drag(find.byType(Scrollable).hitTestable().first, Offset(0, -y), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 600));
  }

  Vetura v(Gjendja g, int i) => g.zgjedhura[i];
  Vetura fillestare() => Vetura((te('ballina')['veturat'] as List).first as Harta);

  testWidgets('01 zbulo', (t) async {
    await hap(t);
    await shot(t, '01-zbulo');
  });
  testWidgets('02 kërko', (t) async {
    await hap(t, w: EkraniKerko(nga: Filtrat({'marka': 'BMW', 'modeli': 'X1', 'cmimi': '15000', 'viti': '2018', 'km': '125000'})));
    await shot(t, '02-kerko');
    expect(find.text('Shiko BMW X1'), findsOneWidget);
    await t.tap(find.text('Pastro'));
    await t.pump();
    expect(find.text('Shiko veturat'), findsOneWidget);
  });
  testWidgets('03 rezultatet', (t) async {
    final g = await hap(t, w: EkraniRezultatet(Filtrat({'cmimi': '15000', 'viti': '2018'})));
    await shot(t, '03-rezultatet');
    expect(find.text('Ka aksident'), findsOneWidget);
    final n = g.kerkimet.length;
    await t.tap(find.byType(CupertinoSwitch).first);
    await t.pump();
    expect(g.kerkimet.length, n + 1);
  });
  testWidgets('04 pa rezultate', (t) async {
    await hap(t, w: EkraniRezultatet(Filtrat({'marka': 'BMW', 'modeli': 'X5'})));
    await shot(t, '04-pa-rezultate');
    expect(find.text("Fiks kësi veture s'ka tani"), findsOneWidget);
  });
  testWidgets('05 vetura', (t) async {
    final g = await hap(t, w: EkraniVetura(fillestare()));
    await shot(t, '05-vetura');
    await rreshqit(t, 520);
    await shot(t, '06-vetura-poshte');
    await t.tap(find.text('Jam i interesuar'));
    await t.pumpAndSettle();
    await shot(t, '07-formulari');
    await t.tap(find.text('Dërgo kërkesën'));
    await t.pumpAndSettle();
    expect(find.text('Shkruani emrin tuaj.'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(0), 'Klient Prove');
    await t.enterText(find.byType(TextField).at(1), '044111222');
    await t.tap(find.text('Dërgo kërkesën'));
    await t.pumpAndSettle();
    expect(find.text('Kërkesa u dërgua.'), findsOneWidget);
    expect(g.eRuajtur(v(g, 0)), isTrue);
  });
  testWidgets('08 raporti', (t) async {
    await hap(t, w: EkraniRaporti(fillestare(), te('raporti-4')['raporti'] as Harta));
    await shot(t, '08-raporti');
    await rreshqit(t, 620);
    await shot(t, '09-raporti-poshte');
  });
  testWidgets('10 ruajtura', (t) async {
    await hap(t, tab: 1);
    await shot(t, '10-ruajtura');
    expect(find.textContaining('Ra '), findsWidgets);
  });
  testWidgets('11 porosia', (t) async {
    await hap(t, tab: 2);
    await shot(t, '11-porosia');
    await rreshqit(t, 700);
    await shot(t, '12-porosia-poshte');
  });
  testWidgets('13 kodi i porosisë', (t) async {
    final g = await hap(t, tab: 2, plot: false);
    await t.enterText(find.byType(TextField), 'KEQ');
    await t.tap(find.text('Shiko porosinë'));
    await t.pump(const Duration(milliseconds: 400));
    await shot(t, '13-porosia-kodi');
    expect(find.textContaining('nuk u gjet'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'ABCD2345');
    await t.tap(find.text('Shiko porosinë'));
    await t.pump(const Duration(seconds: 1));
    expect(g.porosia, isNotNull);
  });
  testWidgets('14 unë', (t) async {
    await hap(t, tab: 3);
    await shot(t, '14-une');
  });
  testWidgets('15 bosh', (t) async {
    await hap(t, tab: 1, plot: false);
    await shot(t, '15-ruajtura-bosh');
  });
  testWidgets('16 admini', (t) async {
    await hap(t, w: const EkraniAdmin(), token: 'x');
    await shot(t, '16-admin-kerkesat');
    await t.tap(find.text('Çmimet').last);
    await t.pump(const Duration(milliseconds: 600));
    await shot(t, '17-admin-cmimet');
    await t.tap(find.text('Porositë').last);
    await t.pump(const Duration(milliseconds: 600));
    await shot(t, '18-admin-porosite');
  });
  Future<void> fotoFatures(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 300));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    }
    await t.pump(const Duration(milliseconds: 300));
  }

  testWidgets('21 fatura në telefon', (t) async {
    final g = await hap(t, w: const EkraniAdmin(fillo: 2), token: 'x');
    await t.scrollUntilVisible(find.text('Bëj faturën'), 300, scrollable: find.byType(Scrollable).hitTestable().first);
    await t.ensureVisible(find.text('Bëj faturën'));
    await t.pumpAndSettle();
    await t.tap(find.text('Bëj faturën'));
    await t.pumpAndSettle();
    await shot(t, '21-fatura-formulari');
    await t.enterText(find.byType(TextField).hitTestable().last, '4.200');
    await t.tap(find.text('Bëje faturën'));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await fotoFatures(t);
    await shot(t, '22-fatura');
    final (rr, tr) = (g.api as ApiProve).thirrjet.last;
    expect(rr, '/admin/porosite/3/fatura');
    expect(tr, {'cmimi': 13100, 'dogana': 4200});
    await t.tap(find.text('Nënshkruan marrësi'));
    await t.pumpAndSettle();
    final b = t.getRect(find.byKey(const ValueKey('nenshkrimi')));
    final gj = await t.startGesture(b.centerLeft + const Offset(40, 20));
    for (var i = 0; i < 24; i++) await gj.moveBy(Offset(9, i % 6 < 3 ? -12 : 12));
    await gj.up();
    await t.pump();
    await shot(t, '23-nenshkrimi');
    await t.tap(find.text('Nënshkruaj dhe vulose'));
    await t.pump(const Duration(seconds: 1));
    await fotoFatures(t);
    expect(find.text('Nënshkruan marrësi'), findsNothing);
    await shot(t, '24-fatura-nenshkruar');
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('30 kompjuteri', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      const m = Size(1360, 820);
      await hap(t, m: m, token: 'x', plot: false);
      await shot(t, '30-pc-kerkesat');
      for (final (i, e) in ['Çmimet', 'Porositë', 'Faturat'].indexed) {
        await t.tap(find.text(e).first);
        await t.pump(const Duration(milliseconds: 700));
        await shot(t, '3${i + 1}-pc-${['cmimet', 'porosite', 'faturat'][i]}');
      }
      await t.tap(find.text('Arta B.').hitTestable().first);
      await t.pump(const Duration(seconds: 1));
      await fotoFatures(t);
      await shot(t, '34-pc-fatura');
      await t.pumpWidget(const SizedBox());
      await hap(t, m: m, plot: false);
      await shot(t, '35-pc-hyrja');
      await t.pumpWidget(const SizedBox());
      await hap(t, m: m, token: 'x', plot: false);
      await t.tap(find.text('Çmimet').first);
      await t.pump(const Duration(milliseconds: 700));
      await t.tap(find.textContaining('Porsche Macan').hitTestable().first);
      await t.pumpAndSettle();
      await shot(t, '36-pc-cmimi');
      await t.pumpWidget(const SizedBox());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('19 çmimi', (t) async {
    await hap(t, w: EkraniCmimi(te('vetura-1')['vetura'] as Harta), token: 'x');
    await t.tap(find.text('−200'));
    await t.pump();
    await shot(t, '19-admin-cmimi');
    expect(find.textContaining('25.700'), findsWidgets);
    await t.tap(find.text('Ruaj çmimin'));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('U ruajt'), findsOneWidget);
  });
  testWidgets('20 hyrja', (t) async {
    await hap(t, w: const EkraniAdmin());
    await shot(t, '20-hyrja');
  });

  testWidgets('telefon i vogël me shkronja të mëdha', (t) async {
    const m = Size(375, 667);
    for (final (i, w) in <Widget>[const Korniza(), const Korniza(fillo: 1), const Korniza(fillo: 2), const Korniza(fillo: 3), EkraniKerko(nga: Filtrat({'marka': 'BMW'})), EkraniRezultatet(Filtrat({'cmimi': '15000'})), EkraniVetura(fillestare()), EkraniRaporti(fillestare(), te('raporti-4')['raporti'] as Harta), EkraniCmimi(te('vetura-1')['vetura'] as Harta), const EkraniAdmin()].indexed) {
      await t.pumpWidget(const SizedBox());
      await hap(t, w: w, m: m, shkronja: 1.3, token: 'x');
      await shot(t, 'vogel-${i.toString().padLeft(2, '0')}');
    }
  });

  testWidgets('Prapa është nën orën dhe punon kudo', (t) async {
    final ekranet = <Widget>[
      EkraniRezultatet(Filtrat({'cmimi': '15000'})),
      EkraniVetura(fillestare()),
      EkraniRaporti(fillestare(), te('raporti-4')['raporti'] as Harta),
      EkraniCmimi(te('vetura-1')['vetura'] as Harta),
      const EkraniAdmin(),
    ];
    for (final (i, e) in ekranet.indexed) {
      await t.pumpWidget(const SizedBox());
      await hap(t, w: Builder(builder: (c) => Center(child: TextButton(onPressed: () => Navigator.push(c, faqe<void>(e)), child: const Text('hape')))), plot: false, token: i == 4 ? 'x' : null);
      await t.tap(find.text('hape'));
      for (var k = 0; k < 4; k++) await t.pump(const Duration(milliseconds: 400));
      if (i == 0 || i == 2) await rreshqit(t, 500); // mbetet edhe kur zbresim
      final b = find.byIcon(CupertinoIcons.chevron_back).hitTestable();
      expect(b, findsOneWidget, reason: '$e');
      expect(t.getTopLeft(find.ancestor(of: b, matching: find.byType(Rrethi))).dy, greaterThanOrEqualTo(59), reason: '$e');
      await t.tap(b);
      for (var k = 0; k < 4; k++) await t.pump(const Duration(milliseconds: 400));
      expect(find.text('hape').hitTestable(), findsOneWidget, reason: 'kthimi nga $e');
    }
  });

  testWidgets('njoftimet', (t) async {
    final u = UraProve('papyetur');
    final g = await hap(t, plot: false, ura: u);
    List<Object?> dergesat(String r) => [for (final (k, b) in (g.api as ApiProve).thirrjet) if (k == r) b];
    await g.rifresko();
    await t.pump(const Duration(seconds: 3));
    expect(u.pyetje, 0, reason: 'nuk pyet pa arsye');
    expect(dergesat('/pajisja'), isEmpty);
    g.ndrroRuajtjen(v(g, 0));
    g.ndrroKerkimin(Filtrat({'marka': 'BMW'}), []);
    await t.pump(const Duration(seconds: 3));
    expect(u.pyetje, 1);
    expect(dergesat('/pajisja'), hasLength(1), reason: 'dy ndryshime, një dërgesë');
    final d = dergesat('/pajisja').single as Harta;
    expect(d['ruajtura'], [{'id': 1, 'cmimi': v(g, 0).cmimi}]);
    expect(d['kerkimet'], [{'marka': 'BMW'}]);
    for (final (p, e) in <(Harta, Finder)>[
      ({'lloji': 'vetura', 'id': 1}, find.text('Jam i interesuar')),
      ({'lloji': 'kerkesa'}, find.text('Hyrja')),
      ({'lloji': 'kerkimi'}, find.text('Kërkimet')),
    ]) {
      hapNjoftimin(g, p);
      for (var k = 0; k < 4; k++) await t.pump(const Duration(milliseconds: 400));
      expect(e.hitTestable(), findsWidgets, reason: '$p');
    }
    // Përditësim nga versioni pa njoftime: ka të ruajtura, por s'është pyetur kurrë
    u.gj = 'papyetur';
    g.njoftimet = null;
    await g.shikoNjoftimet();
    expect(u.pyetje, 2);
    await g.ndiqPorosine('ABCD2345');
    expect((jsonDecode(u.porosite.last!) as Harta).keys, ['kodi', 'vetura', 'hapi', 'arrin'], reason: 'widget-i');
    g.hiqPorosine();
    expect(u.porosite.last, isNull);
    u.gj = 'ndaluar';
    await g.shikoNjoftimet();
    expect(dergesat('/pajisja/hiq'), hasLength(1), reason: 'kur fiken, serveri e harron telefonin');
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('pdf', (t) async {
    final g = await hap(t, plot: false);
    await t.runAsync(() async {
      final v = Vetura(te('vetura-1')['vetura'] as Harta);
      for (final (emri, r) in [('me-raport', te('raporti-4')['raporti'] as Harta), ('pa-raport', null)]) {
        final b = await pdfVetura(v, r, g);
        expect(String.fromCharCodes(b.take(5)), '%PDF-');
        final f = File('build/pamje/$emri.pdf');
        await f.create(recursive: true);
        await f.writeAsBytes(b);
      }
    });
  });

  test('llogaritjet', () {
    expect(emriPdf(Vetura({'emri': 'BMW X5 xDrive 30d M Sport package', 'viti': 2018})), 'Auto-Korea-BMW-X5-xDrive-30d-M-Sport-package-2018.pdf');
    expect(numri(1234567), '1.234.567');
    expect(numri(999), '999');
    expect(kesti(20720, 8, 60).round(), 417);
    expect(fotoNe('https://ci.encar.com/a.jpg?impolicy=heightRate&rh=720&cw=1200&ch=720&cg=Center', 400), contains('rh=240&cw=400&ch=240'));
    expect(Vetura({'id': null, 'encar_id': 42, 'emri': 'x'}).rruga, 'e42');
  });
}

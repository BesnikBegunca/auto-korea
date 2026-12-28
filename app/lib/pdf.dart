import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'api.dart';
import 'ekranet/raporti.dart';
import 'gjendja.dart';

const _ink = PdfColor.fromInt(0xFF151619), _hiri = PdfColor.fromInt(0xFF565A63), _vija = PdfColor.fromInt(0xFFDDDFE4), _toka = PdfColor.fromInt(0xFFF1F2F4), _amber = PdfColor.fromInt(0xFFFFB547);
const _gjelb = PdfColor.fromInt(0xFF14593A), _gjelbC = PdfColor.fromInt(0xFFDDEFE4), _kuq = PdfColor.fromInt(0xFFA3240F), _kuqC = PdfColor.fromInt(0xFFFBE4DE), _amberC = PdfColor.fromInt(0xFFFFE3B3), _amberT = PdfColor.fromInt(0xFF4A3000);

/// Pjesë që nuk ndahet mes dy faqeve.
pw.Widget bashke(List<pw.Widget> l) => pw.Inseparable(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: l));

String emriPdf(Vetura v) => 'Auto-Korea-${'${v.emri}-${v.viti}'.replaceAll('ë', 'e').replaceAll('ç', 'c').replaceAll(RegExp(r'[^A-Za-z0-9.]+'), '-')}.pdf';

/// Vetura në letër A4: fotot, çmimi, të dhënat, raporti teknik, pajisjet dhe linku me QR.
Future<Uint8List> pdfVetura(Vetura v, Harta? r, Gjendja g) async {
  Future<pw.Font> font(String f) async => pw.Font.ttf(await rootBundle.load('fonts/$f.ttf'));
  final f4 = await font('Figtree-400'), f6 = await font('Figtree-600'), f7 = await font('Figtree-700'), fa = await font('Archivo-700'), fl = await font('ArchivoLogo-800');

  Future<pw.ImageProvider?> foto(String u, int w) async {
    final b = await g.api.foto(fotoNe(u, w));
    if (b == null) return null;
    try {
      return pw.MemoryImage(b);
    } catch (_) {
      return null;
    }
  }

  final urlt = v.fotot.take(20).toList(), foton = [for (final f in r?['foto'] as List? ?? []) '$f'];
  final te = await Future.wait([for (final (i, u) in urlt.indexed) foto(u, i == 0 ? 1400 : 800), for (final u in foton) foto(u, 800)]);
  final fotot = te.take(urlt.length).whereType<pw.ImageProvider>().toList(), fotoK = te.skip(urlt.length).whereType<pw.ImageProvider>().toList();

  pw.TextStyle t(double m, {pw.Font? f, PdfColor c = _ink, double h = 2}) => pw.TextStyle(font: f ?? f4, fontSize: m, color: c, lineSpacing: h);
  pw.Widget titulli(String x) => pw.Padding(padding: const pw.EdgeInsets.only(top: 20, bottom: 9), child: pw.Text(x, style: t(16, f: fa)));
  pw.Widget kuti(pw.Widget w, {PdfColor c = _toka, double p = 12}) => pw.Container(padding: pw.EdgeInsets.all(p), decoration: pw.BoxDecoration(color: c, borderRadius: pw.BorderRadius.circular(10)), child: w);
  pw.Widget shenja(String x, PdfColor bg, PdfColor fg) => pw.Container(margin: const pw.EdgeInsets.only(right: 6), padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: pw.BoxDecoration(color: bg, borderRadius: pw.BorderRadius.circular(9)), child: pw.Text(x, style: t(9.5, f: f6, c: fg)));
  pw.Widget pamja(pw.ImageProvider i, double w, double h) => pw.ClipRRect(horizontalRadius: 10, verticalRadius: 10, child: pw.Image(i, width: w, height: h, fit: pw.BoxFit.cover));

  /// Rreshta me nga [n] kuti të barabarta, që faqja të ndahet vetëm mes rreshtave.
  List<pw.Widget> rrjeti(List<pw.Widget> l, int n, {double hap = 8}) => [
        for (var i = 0; i < l.length; i += n)
          pw.Padding(
              padding: pw.EdgeInsets.only(bottom: hap),
              child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                for (var k = 0; k < n; k++) ...[if (k > 0) pw.SizedBox(width: hap), pw.Expanded(child: i + k < l.length ? l[i + k] : pw.SizedBox())],
              ])),
      ];

  final j = v.j, lidhja = '${j['lidhja'] ?? Api.baza}', sot = DateTime.now(), data = '${sot.day}.${sot.month}.${sot.year}';
  final aks = r != null ? r['aksident'] == true : v.aksident;
  final pj = (r?['pjeset'] as List? ?? []).cast<Harta>();
  final gjer = PdfPageFormat.a4.width - 72;
  final teDhenat = [
    ('Viti', '${v.viti}'),
    ('Regjistrimi', '${j['regjistrimi'] ?? ''}'),
    ('Kilometrat', '${numri(v.km)} km'),
    ('Karburanti', v.karburanti),
    ('Motori', j['motori'] == null ? '' : '${numri(j['motori'] as int)} cc'),
    ('Marshi', '${j['marshi'] ?? ''}'),
    ('Ngjyra', '${j['ngjyra'] ?? ''}'),
    ('Ulëse', '${j['uleset'] ?? ''}'),
    ('ID e veturës', '${v.encarId ?? ''}'),
  ].where((x) => x.$2.isNotEmpty);

  final doc = pw.Document(title: '${v.emri} ${v.viti}', author: 'Auto Korea', creator: 'Auto Korea', subject: lidhja);
  doc.addPage(pw.MultiPage(
    pageTheme: pw.PageTheme(pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 26), theme: pw.ThemeData.withFont(base: f4, bold: f7)),
    maxPages: 40,
    header: (_) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 14),
        padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: pw.BoxDecoration(color: _ink, borderRadius: pw.BorderRadius.circular(10)),
        child: pw.Row(children: [pw.Expanded(child: pw.Text('AUTO KOREA', style: t(14, f: fl, c: PdfColors.white))), pw.Text('Egzon Sahiti   ${g.telefoni}', style: t(10.5, f: f6, c: PdfColors.white))])),
    footer: (c) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10),
        child: pw.Row(children: [
          pw.Expanded(child: pw.Text('Përgatitur më $data. Çmimi mund të ndryshojë.${g.ballina?['demo'] == false ? '' : ' Version prove.'}', style: t(8.5, c: _hiri))),
          pw.Text('${c.pageNumber} / ${c.pagesCount}', style: t(8.5, c: _hiri)),
        ])),
    build: (_) => [
      if (fotot.isNotEmpty) pamja(fotot.first, gjer, 262),
      pw.SizedBox(height: 14),
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(v.emri, style: t(21, f: fa)),
          pw.SizedBox(height: 7),
          pw.Text(euro(v.cmimi), style: t(27, f: fa)),
          pw.SizedBox(height: 3),
          pw.Text('Çmimi deri në Prishtinë${v.dogana == null ? '' : '. Me doganë rreth ${euro(v.cmimi + v.dogana!)}'}', style: t(11, c: _hiri)),
          pw.SizedBox(height: 10),
          pw.Row(children: [
            if (v.statusi != 'aktive') shenja(v.statusi == 'shitur' ? 'E shitur' : 'E rezervuar', _ink, PdfColors.white),
            if (aks != null) aks ? shenja('Ka aksident', _kuqC, _kuq) : shenja('Pa aksident', _gjelbC, _gjelb),
            if (pj.isNotEmpty) shenja(pj.length == 1 ? '1 pjesë e punuar' : '${pj.length} pjesë të punuara', _amberC, _amberT),
          ]),
        ])),
        pw.SizedBox(width: 16),
        pw.UrlLink(
            destination: lidhja,
            child: pw.Column(children: [
              pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: lidhja, width: 84, height: 84, color: _ink),
              pw.SizedBox(height: 5),
              pw.Text('Hape veturën online', style: t(9, f: f6)),
            ])),
      ]),
      pw.SizedBox(height: 14),
      ...rrjeti([for (final (k, x) in teDhenat) kuti(pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.SizedBox(width: double.infinity), pw.Text(k, style: t(9.5, c: _hiri)), pw.SizedBox(height: 2), pw.Text(x, style: t(12, f: f7))]), p: 10)], 3),
      pw.UrlLink(destination: lidhja, child: pw.Text(lidhja, style: t(9.5, f: f6, c: _hiri).copyWith(decoration: pw.TextDecoration.underline))),
      if (r != null) ...[
        pw.NewPage(),
        ..._raporti(r, pj, fotoK, t, f6, f7, fa, titulli, kuti, rrjeti, pamja, gjer),
      ] else ...[
        titulli('Raporti teknik'),
        kuti(pw.Row(children: [pw.Expanded(child: pw.Text('Raporti për këtë veturë ende nuk është publikuar. Kërkojeni te Auto Korea, ${g.telefoni}.', style: t(11)))])),
      ],
      if ((j['opsionet'] as List? ?? []).isNotEmpty) ...[
        for (final (i, o) in (j['opsionet'] as List).indexed)
          bashke([if (i == 0) titulli('Pajisjet'), pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 9),
              child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.SizedBox(width: 104, child: pw.Text('${o['emri']}', style: t(11, f: f7))), pw.Expanded(child: pw.Text((o['zerat'] as List).join(', '), style: t(11)))]))]),
      ],
      bashke([
      titulli('Në çmim përfshihet'),
      pw.Text('Inspektimi i veturës, transporti nga Korea në Durrës dhe nga Durrësi në Prishtinë, si dhe taksat shtesë të porteve.', style: t(11)),
      pw.SizedBox(height: 5),
      pw.Text('Dogana është e përafërt. Llogaritet sipas vlerës së automjetit dhe rregullores së Doganës së Kosovës.', style: t(10, c: _hiri)),
      ]),
      if (fotot.length > 1) ...[
        pw.NewPage(),
        // 10 foto në faqe
        ...rrjeti([for (final f in fotot.skip(1)) pamja(f, (gjer - 8) / 2, 133)], 2),
      ],
    ],
  ));
  return doc.save();
}

List<pw.Widget> _raporti(Harta r, List<Harta> pj, List<pw.ImageProvider> foto, pw.TextStyle Function(double, {pw.Font? f, PdfColor c, double h}) t, pw.Font f6, pw.Font f7, pw.Font fa, pw.Widget Function(String) titulli,
    pw.Widget Function(pw.Widget, {PdfColor c, double p}) kuti, List<pw.Widget> Function(List<pw.Widget>, int, {double hap}) rrjeti, pw.Widget Function(pw.ImageProvider, double, double) pamja, double gjer) {
  final id = [('Kontrolluar më', r['data']), ('Kontrolli vlen deri', r['kontrolli_deri']), ('Numri i raportit', r['numri']), ('Numri i shasisë', r['shasia']), ('Gazrat', r['gazrat'])].where((x) => '${x.$2 ?? ''}'.isNotEmpty);
  return [
    pw.Text('Raporti teknik', style: t(20, f: fa)),
    pw.SizedBox(height: 4),
    pw.Text('Kontrolli zyrtar në Kore, i përkthyer nga raporti origjinal.', style: t(11, c: _hiri)),
    pw.SizedBox(height: 12),
    for (final p in (r['permbledhja'] as List).cast<Harta>())
      pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 9),
          child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Container(width: 11, height: 11, margin: const pw.EdgeInsets.only(top: 2, right: 10), decoration: pw.BoxDecoration(color: p['mire'] == true ? _gjelb : _amber, borderRadius: pw.BorderRadius.circular(p['mire'] == true ? 5.5 : 2))),
            pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text('${p['titulli']}', style: t(12, f: f7)), pw.Text('${p['teksti']}', style: t(11, c: _hiri))])),
          ])),
    if (pj.isNotEmpty) ...[
      pw.SizedBox(height: 4),
      kuti(
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
            pw.SizedBox(width: 92, height: 228, child: pw.SvgImage(svg: _vizatimi({for (final p in pj) '${p['kodi']}'}))),
            pw.SizedBox(width: 22),
            pw.Expanded(
                child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              for (final p in pj)
                pw.Padding(padding: const pw.EdgeInsets.only(bottom: 6), child: pw.Row(children: [pw.Expanded(child: pw.Text('${p['emri']}', style: t(11, f: f7))), pw.SizedBox(width: 8), pw.Text('${p['puna']}${p['strukture'] == true ? ', strukturë' : ''}', style: t(11, c: p['strukture'] == true ? _kuq : _ink))])),
              pw.SizedBox(height: 4),
              pw.Row(children: [pw.Container(width: 10, height: 10, margin: const pw.EdgeInsets.only(right: 6), decoration: pw.BoxDecoration(color: _amber, border: pw.Border.all(color: _ink, width: .8), borderRadius: pw.BorderRadius.circular(2.5))), pw.Text('Pjesë e punuar', style: t(9.5, c: _hiri))]),
            ])),
          ]),
          p: 16),
    ],
    for (final (i, k) in (r['kontrolli'] as List).cast<Harta>().indexed) bashke([if (i == 0) titulli('Kontrolli i detajuar'), ..._sistemi(k, t, f6, f7)]),
    if (foto.isNotEmpty) bashke([titulli('Fotot e kontrollit'), ...rrjeti([for (final f in foto.take(4)) pamja(f, (gjer - 8) / 2, (gjer - 8) / 2 * .72)], 2)]),
    bashke([
      titulli('Dokumenti'),
    for (final (k, x) in id) pw.Padding(padding: const pw.EdgeInsets.only(bottom: 5), child: pw.Row(children: [pw.SizedBox(width: 130, child: pw.Text(k, style: t(11, c: _hiri))), pw.Expanded(child: pw.Text('$x', style: t(11, f: f6)))])),
    if ('${r['shenimi'] ?? ''}'.isNotEmpty) pw.Padding(padding: const pw.EdgeInsets.only(top: 5), child: pw.Text('Shënim i kontrolluesit: ${r['shenimi']}', style: t(11))),
    pw.SizedBox(height: 7),
    pw.Text('Sipas rregullave koreane, ndërrimi i haubës, krahut ose derës quhet riparim i thjeshtë. Aksident quhet vetëm kur preket struktura.', style: t(10, c: _hiri)),
    ]),
  ];
}

List<pw.Widget> _sistemi(Harta k, pw.TextStyle Function(double, {pw.Font? f, PdfColor c, double h}) t, pw.Font f6, pw.Font f7) {
  final z = (k['zerat'] as List).cast<Harta>();
  pw.Widget rreshti(Harta x) => pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _vija, width: .6))),
      child: pw.Row(children: [pw.Expanded(child: pw.Text('${x['emri']}', style: t(10.5))), pw.SizedBox(width: 6), pw.Text('${x['vlera']}', style: t(10.5, f: f6, c: x['lloji'] == 'keq' ? _kuq : (x['lloji'] == 'ok' ? _gjelb : _hiri)))]));
  final rreshtat = [
    for (var i = 0; i < z.length; i += 2) pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Expanded(child: rreshti(z[i])), pw.SizedBox(width: 22), pw.Expanded(child: i + 1 < z.length ? rreshti(z[i + 1]) : pw.SizedBox())]),
  ];
  return [
    pw.Text('${k['emri']}', style: t(12, f: f7)),
    pw.SizedBox(height: 2),
    ...rreshtat,
    pw.SizedBox(height: 11),
  ];
}

/// I njëjti vizatim si në ekranin e raportit.
String _vizatimi(Set<String> prekur) {
  String p(String d, String ngj, {bool pasqyre = false}) => '<path d="$d" fill="$ngj" stroke="#151619" stroke-width="1.8" stroke-linejoin="round"${pasqyre ? ' transform="matrix(-1 0 0 1 240 0)"' : ''}/>';
  String n(String id) => prekur.contains(id) ? '#FFB547' : '#FFFFFF';
  final b = StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" viewBox="36 8 168 416">');
  VizatimiVetures.tjera.forEach((d, c) => b.write(p(d, c.toARGB32() == 0xFFFFFFFF ? '#FFFFFF' : '#DDDFE4')));
  VizatimiVetures.mes.forEach((id, d) => b.write(p(d, n(id))));
  VizatimiVetures.anet.forEach((id, d) => b
    ..write(p(d, n('${id}Left')))
    ..write(p(d, n('${id}Right'), pasqyre: true)));
  b.write('</svg>');
  return b.toString();
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../pamja.dart';
import 'butoni_pdf.dart';

class EkraniRaporti extends StatefulWidget {
  const EkraniRaporti(this.v, this.r, {super.key});
  final Vetura v;
  final Harta r;
  @override
  State<EkraniRaporti> createState() => _EkraniRaportiState();
}

class _EkraniRaportiState extends State<EkraniRaporti> {
  final Set<int> _hap = {};
  @override
  Widget build(BuildContext context) {
    final r = widget.r, per = (r['permbledhja'] as List).cast<Harta>(), pj = (r['pjeset'] as List).cast<Harta>(), ko = (r['kontrolli'] as List).cast<Harta>(), foto = [for (final f in r['foto'] as List? ?? []) '$f'];
    Widget kuti(Widget w, {EdgeInsets pad = const EdgeInsets.all(18)}) => Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Karta(pad: pad, child: w));
    return FaqeMePrapa(
      djathtas: ButoniPdf(widget.v, r, rrethi: true),
      child: ListView(padding: EdgeInsets.only(top: FaqeMePrapa.lart(context) - 8, bottom: 40 + MediaQuery.paddingOf(context).bottom), children: [
        const TitullFaqe('Raporti', kthehu: false),
        Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 6), child: Text('${widget.v.emri}. Kontrolluar në Kore${'${r['data'] ?? ''}'.isEmpty ? '' : ' më ${r['data']}'}, i përkthyer nga raporti origjinal.', style: shkrim(c: N.teksti))),
        kuti(
            Column(children: [
              for (final (i, p) in per.indexed)
                Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: N.vija))),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Semantics(
                          label: p['mire'] == true ? 'Në rregull' : 'Kujdes',
                          child: Container(width: 30, height: 30, decoration: BoxDecoration(color: p['mire'] == true ? N.gjelbC : N.amber, shape: BoxShape.circle), child: Icon(p['mire'] == true ? CupertinoIcons.checkmark_alt : CupertinoIcons.exclamationmark, size: 18, color: p['mire'] == true ? N.gjelb : N.ink))),
                      const SizedBox(width: 13),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${p['titulli']}', style: shkrim(w: t7)), Text('${p['teksti']}', style: shkrim(m: 16, c: N.teksti))])),
                    ])),
            ]),
            pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 5)),
        if (pj.isNotEmpty)
          kuti(Row(children: [
            Semantics(label: 'Vetura nga lart, me pjesët e prekura të ngjyrosura', child: SizedBox(width: 112, height: 277, child: CustomPaint(painter: VizatimiVetures({for (final p in pj) '${p['kodi']}'})))),
            const SizedBox(width: 20),
            Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final p in pj)
                Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${p['emri']}', style: shkrim(m: 16.5, w: t7, h: 1.25)), Text('${p['puna']}${p['strukture'] == true ? ', strukturë' : ''}', style: shkrim(m: 15.5, c: p['strukture'] == true ? N.kuq : N.teksti))])),
              Row(children: [Container(width: 16, height: 16, decoration: BoxDecoration(color: N.amber, borderRadius: BorderRadius.circular(5), border: Border.all(color: N.ink, width: 1.4))), const SizedBox(width: 8), Text('Pjesë e punuar', style: shkrim(m: 15, c: N.teksti))]),
            ])),
          ])),
        kuti(
            Column(children: [
              for (final (i, k) in ko.indexed) _sistemi(i, k),
            ]),
            pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 2)),
        if (foto.isNotEmpty)
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Row(children: [for (final (i, f) in foto.take(2).indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(18), child: AspectRatio(aspectRatio: 4 / 3, child: Foto(f, pershkrimi: 'Foto gjatë kontrollit'))))]])),
        kuti(
            Column(children: [
              for (final (i, (k, v)) in [('Numri i shasisë', r['shasia']), ('Gazrat', r['gazrat']), ('Kontrolli vlen deri', r['kontrolli_deri']), ('Numri i raportit', r['numri'])].where((x) => '${x.$2 ?? ''}'.isNotEmpty).indexed)
                Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: N.vija))), child: Row(children: [Text(k, style: shkrim(m: 16, c: N.hiri)), const SizedBox(width: 14), Expanded(child: SelectableText('$v', textAlign: TextAlign.right, style: shkrim(m: 16, w: t6)))])),
            ]),
            pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 4)),
        if ('${r['shenimi'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(24, 18, 24, 0), child: Text('Shënim i kontrolluesit: ${r['shenimi']}', style: shkrim(m: 16, c: N.teksti))),
        Padding(padding: const EdgeInsets.fromLTRB(24, 14, 24, 0), child: Text('Sipas rregullave koreane, ndërrimi i haubës, krahut ose derës quhet riparim i thjeshtë. Aksident quhet vetëm kur preket struktura.', style: shkrim(m: 14.5, c: N.hiri))),
      ]),
    );
  }

  Widget _sistemi(int i, Harta k) {
    final z = (k['zerat'] as List).cast<Harta>();
    int sa(String l) => z.where((x) => x['lloji'] == l).length;
    final keq = sa('keq'), pa = sa('pa'), hap = _hap.contains(i) != (keq > 0);
    return Container(
      decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: N.vija))),
      child: Column(children: [
        Prek(
            onTap: () => setState(() => _hap.contains(i) ? _hap.remove(i) : _hap.add(i)),
            child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 66),
                child: Row(children: [
                  Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('${k['emri']}', style: shkrim(w: t7)),
                    Text([if (keq > 0) '$keq jo në rregull', '${sa('ok')} në rregull', if (pa > 0) '$pa pa shënim'].join(', '), style: shkrim(m: 15, w: t6, c: keq > 0 ? N.kuq : N.gjelb)),
                  ])),
                  Icon(hap ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down, size: 18),
                ]))),
        if (hap)
          Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(children: [
                for (final x in z)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [Expanded(child: Text('${x['emri']}', style: shkrim(m: 16))), const SizedBox(width: 10), Text('${x['vlera']}', style: shkrim(m: 16, w: t6, c: x['lloji'] == 'keq' ? N.kuq : (x['lloji'] == 'ok' ? N.gjelb : N.hiri)))])),
              ])),
      ]),
    );
  }
}

/// Vetura nga lart; pjesët e punuara ngjyrosen.
class VizatimiVetures extends CustomPainter {
  VizatimiVetures(this.prekur);
  final Set<String> prekur;
  static const tjera = {
    'M62 34 Q120 8 178 34 L174 48 Q120 28 66 48 Z': Colors.white,
    'M70 134 Q120 120 170 134 L160 176 Q120 168 80 176 Z': N.vija,
    'M80 288 Q120 294 160 288 L168 322 Q120 332 72 322 Z': N.vija,
    'M60 392 Q120 406 180 392 L176 408 Q120 424 64 408 Z': Colors.white,
  };
  static const mes = {
    'hood': 'M74 52 Q120 36 166 52 L170 128 Q120 114 70 128 Z',
    'roofPanel': 'M80 182 Q120 174 160 182 L160 282 Q120 288 80 282 Z',
    'trunkLead': 'M72 328 Q120 338 168 328 L166 388 Q120 398 74 388 Z',
  };
  static const anet = {
    'frontFender': 'M58 52 L70 54 L66 128 L50 130 Q46 84 58 52 Z',
    'frontDoor': 'M50 136 L66 134 L75 180 L75 226 L50 226 Z',
    'rearDoor': 'M50 232 L75 232 L75 284 L68 312 L50 312 Z',
    'quarterPanel': 'M50 318 L66 318 L68 384 L58 386 Q48 352 50 318 Z',
  };

  static Path rruga(String d, {bool pasqyre = false}) {
    final p = Path();
    double x(double v) => pasqyre ? 240 - v : v;
    for (final m in RegExp(r'([MLQZ])([^MLQZ]*)').allMatches(d)) {
      final n = [for (final s in m[2]!.trim().split(RegExp(r'\s+'))) if (s.isNotEmpty) double.parse(s)];
      switch (m[1]) {
        case 'M':
          p.moveTo(x(n[0]), n[1]);
        case 'L':
          p.lineTo(x(n[0]), n[1]);
        case 'Q':
          p.quadraticBezierTo(x(n[0]), n[1], x(n[2]), n[3]);
        default:
          p.close();
      }
    }
    return p;
  }

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 168);
    c.translate(-36, -8);
    final vija = Paint()
      ..color = N.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round;
    void v(Path p, Color k) => c
      ..drawPath(p, Paint()..color = k)
      ..drawPath(p, vija);
    Color k(String id) => prekur.contains(id) ? N.amber : Colors.white;
    tjera.forEach((d, ng) => v(rruga(d), ng));
    mes.forEach((id, d) => v(rruga(d), k(id)));
    anet.forEach((id, d) {
      v(rruga(d), k('${id}Left'));
      v(rruga(d, pasqyre: true), k('${id}Right'));
    });
  }

  @override
  bool shouldRepaint(VizatimiVetures o) => o.prekur != prekur;
}

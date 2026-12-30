import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../api.dart';
import '../pamja.dart';

class Fatura {
  Fatura(this.j);
  final Harta j;
  String get nr => '${j['nr']}';
  String get klienti => '${j['klienti']}';
  String get vetura => '${j['vetura']}';
  String get data => '${j['data']}';
  int get totali => j['totali'] as int? ?? 0;
  bool get nenshkruar => j['nenshkruar'] == true;
}

/// Hap faturën. Te pronari [porosia] është numri i porosisë: prej këtu merret nënshkrimi i marrësit.
class EkraniFatura extends StatefulWidget {
  const EkraniFatura(this.f, {super.key, required this.merr, this.porosia, this.onChanged});
  final Fatura f;

  /// "pdf" ose "png".
  final Future<Uint8List> Function(String lloji) merr;
  final int? porosia;
  final ValueChanged<Harta>? onChanged;
  @override
  State<EkraniFatura> createState() => _EkraniFaturaState();
}

class _EkraniFaturaState extends State<EkraniFatura> {
  late Fatura f = widget.f;
  Uint8List? _foto;
  String? _gabim;
  bool _pret = false;

  @override
  void initState() {
    super.initState();
    _merr();
  }

  Future<void> _merr() async {
    if (_gabim != null) setState(() => _gabim = null);
    try {
      final b = await widget.merr('png');
      if (mounted) setState(() => _foto = b);
    } on ApiGabim catch (e) {
      if (mounted) setState(() => _gabim = e.teksti);
    }
  }

  Future<void> _bej(Future<void> Function() g) async {
    setState(() => _pret = true);
    try {
      await g();
    } on ApiGabim catch (e) {
      if (mounted) njofto(context, e.teksti);
    } on Exception {
      if (mounted) njofto(context, 'Printimi nuk u hap. Provoni "Ruaje ose dërgoje".');
    }
    if (mounted) setState(() => _pret = false);
  }

  String get _emri => 'Fatura ${f.nr}.pdf';
  void _printo() => _bej(() async {
        final b = await widget.merr('pdf');
        await Printing.layoutPdf(onLayout: (_) async => b, name: _emri);
      });
  void _ndaj() => _bej(() async => Printing.sharePdf(bytes: await widget.merr('pdf'), filename: _emri));

  Future<void> _nenshkruaj() async {
    final g = Me.lexo(context);
    final n = await showDialog<(String, List<List<Offset>>)>(context: context, barrierDismissible: false, builder: (_) => Nenshkrimi(f.klienti));
    if (n == null) return;
    await _bej(() async {
      final j = await g.admin('/porosite/${widget.porosia}/fatura', trupi: {
        'emri': n.$1,
        'vijat': [
          for (final v in n.$2) [for (final p in v) [p.dx, p.dy]]
        ]
      });
      final p = j['porosia'] as Harta;
      widget.onChanged?.call(p);
      if (!mounted) return;
      setState(() {
        f = Fatura(p['fatura'] as Harta);
        _foto = null;
      });
      await _merr();
      if (mounted) njofto(context, 'Fatura u nënshkrua dhe u vulos.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final gjere = MediaQuery.sizeOf(context).width >= 760, nen = widget.porosia != null && !f.nenshkruar;
    final fleta = Center(
        child: _foto == null
            ? (_gabim == null ? const Prit() : Problemi(_gabim!, _merr))
            : InteractiveViewer(
                maxScale: 5,
                child: Padding(
                    padding: EdgeInsets.all(gjere ? 28 : 16),
                    child: AspectRatio(
                        aspectRatio: 210 / 297,
                        child: DecoratedBox(
                            decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x33151619), blurRadius: 26, offset: Offset(0, 10))]),
                            child: Image.memory(_foto!, filterQuality: FilterQuality.medium, gaplessPlayback: true, semanticLabel: 'Fatura ${f.nr}, ${f.vetura}, totali ${euro(f.totali)}'))))));
    final b = [
      if (nen) Butoni('Nënshkruan marrësi', _pret ? null : _nenshkruaj, ikona: CupertinoIcons.signature),
      Butoni('Printo', _printo, ikona: CupertinoIcons.printer, ngjyra: nen ? N.toka : N.amber, pret: _pret),
      Butoni('Ruaje ose dërgoje', _pret ? null : _ndaj, ikona: CupertinoIcons.share, ngjyra: N.toka),
    ];
    final koka = Row(children: [Rrethi(CupertinoIcons.chevron_back, 'Prapa', () => Navigator.maybePop(context)), const SizedBox(width: 14), Expanded(child: Text('Fatura ${f.nr}', maxLines: 1, overflow: TextOverflow.ellipsis, style: titull(26)))]);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: gjere
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: fleta),
                Container(
                    width: 380,
                    color: Colors.white,
                    padding: const EdgeInsets.all(28),
                    child: ListView(children: [
                      koka,
                      const SizedBox(height: 28),
                      Text(euro(f.totali), style: titull(46)),
                      const SizedBox(height: 10),
                      Text(f.vetura, style: shkrim(m: 19, w: t7)),
                      Text(f.klienti, style: shkrim(c: N.hiri)),
                      const SizedBox(height: 16),
                      Align(alignment: Alignment.centerLeft, child: ShenjaFatures(f.nenshkruar)),
                      const SizedBox(height: 28),
                      for (final x in b) Padding(padding: const EdgeInsets.only(bottom: 10), child: x),
                      if (nen) Text('Marrësi nënshkruan në ekran, ose me laps në letrën e printuar.', style: shkrim(m: 15, c: N.hiri)),
                    ])),
              ])
            : Column(children: [
                Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 4), child: koka),
                Expanded(child: fleta),
                Container(
                    decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
                    padding: EdgeInsets.fromLTRB(20, 18, 20, 14 + MediaQuery.paddingOf(context).bottom),
                    child: Column(children: [for (final (i, x) in b.indexed) Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 8), child: x)])),
              ]),
      ),
    );
  }
}

class ShenjaFatures extends StatelessWidget {
  const ShenjaFatures(this.nenshkruar, {super.key});
  final bool nenshkruar;
  @override
  Widget build(BuildContext context) => nenshkruar ? const Shenja('E nënshkruar', N.gjelbC, N.gjelb) : const Shenja('Pret nënshkrimin', N.amberC, N.amberT);
}

/// Karta e faturës te porosia, te klienti dhe te pronari.
class KartaFatures extends StatelessWidget {
  const KartaFatures(this.f, this.onTap, {super.key, this.ngjyra = Colors.white});
  final Fatura f;
  final VoidCallback onTap;
  final Color ngjyra;
  @override
  Widget build(BuildContext context) => Prek(
      onTap: onTap,
      etiketa: 'Hape faturën ${f.nr}',
      child: Karta(
          ngjyra: ngjyra,
          pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            const Icon(CupertinoIcons.doc_text_fill, size: 28),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Fatura ${f.nr}', style: shkrim(w: t7)), Text(f.nenshkruar ? 'E vulosur dhe e nënshkruar' : 'E vulosur', style: shkrim(m: 15, c: N.hiri))])),
            const Icon(CupertinoIcons.chevron_right, size: 18),
          ])));
}

/* ------------------------------------------------------ Nënshkrimi me gisht */

class Nenshkrimi extends StatefulWidget {
  const Nenshkrimi(this.emri, {super.key});
  final String emri;
  @override
  State<Nenshkrimi> createState() => _NenshkrimiState();
}

class _NenshkrimiState extends State<Nenshkrimi> {
  late final _e = TextEditingController(text: widget.emri);
  final List<List<Offset>> _v = [];
  String? _gabim;

  @override
  void dispose() {
    _e.dispose();
    super.dispose();
  }

  int get _n => _v.fold(0, (a, v) => a + v.length);

  void _gati() {
    if (_e.text.trim().length < 2) return setState(() => _gabim = 'Shkruani emrin e marrësit.');
    if (_n < 5) return setState(() => _gabim = 'Marrësi duhet të nënshkruajë në fushën e bardhë.');
    Navigator.pop(context, (_e.text.trim(), _v));
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: N.toka,
        insetPadding: const EdgeInsets.all(14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text('E mora veturën', style: titull(28)),
              const SizedBox(height: 16),
              Fusha('Emri i marrësit', _e, shkronjat: TextCapitalization.words),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 2.4,
                  child: LayoutBuilder(builder: (context, b) {
                    Offset p(Offset o) => Offset((o.dx / b.maxWidth).clamp(0, 1), (o.dy / b.maxHeight).clamp(0, 1));
                    return Semantics(
                      label: 'Fusha e nënshkrimit',
                      // Listener e jo GestureDetector: vija nis menjëherë dhe rrëshqitja e faqes nuk e ndal.
                      child: RawGestureDetector(
                        gestures: {EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(EagerGestureRecognizer.new, (_) {})},
                        child: Listener(
                          key: const ValueKey('nenshkrimi'),
                          onPointerDown: (e) => setState(() {
                            _gabim = null;
                            _v.add([p(e.localPosition)]);
                          }),
                          onPointerMove: (e) {
                            final q = p(e.localPosition);
                            if (_v.isNotEmpty && (q - _v.last.last).distance > .004) setState(() => _v.last.add(q));
                          },
                          child: CustomPaint(painter: _Vijat(_v, _n), child: const SizedBox.expand()),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(child: Text(_gabim ?? 'Nënshkruani me gisht ose me maus.', style: shkrim(m: 15.5, w: _gabim == null ? FontWeight.w400 : t6, c: _gabim == null ? N.hiri : N.kuq))),
                Prek(onTap: _v.isEmpty ? null : () => setState(_v.clear), child: Padding(padding: const EdgeInsets.all(12), child: Text('Fshije', style: shkrim(m: 16, w: t6, c: _v.isEmpty ? N.vija2 : N.ink)))),
              ]),
              const SizedBox(height: 8),
              Butoni('Nënshkruaj dhe vulose', _gati, ikona: CupertinoIcons.checkmark_seal),
              const SizedBox(height: 8),
              Butoni('Mbylle', () => Navigator.pop(context), ngjyra: Colors.white),
            ]),
          ),
        ),
      );
}

class _Vijat extends CustomPainter {
  _Vijat(this.vijat, this.n);
  final List<List<Offset>> vijat;
  final int n;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = Colors.white);
    canvas.drawRect(Rect.fromLTWH(s.width * .06, s.height * .8, s.width * .88, 2), Paint()..color = N.vija);
    final p = Paint()
      ..color = const Color(0xFF0B1A8C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * .0075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final v in vijat) {
      final q = [for (final o in v) Offset(o.dx * s.width, o.dy * s.height)];
      final r = Path()..moveTo(q.first.dx, q.first.dy);
      if (q.length == 1) r.lineTo(q.first.dx + .1, q.first.dy);
      for (var i = 1; i < q.length; i++) {
        final m = (q[i - 1] + q[i]) / 2;
        r.quadraticBezierTo(q[i - 1].dx, q[i - 1].dy, m.dx, m.dy);
        if (i == q.length - 1) r.lineTo(q[i].dx, q[i].dy);
      }
      canvas.drawPath(r, p);
    }
  }

  @override
  bool shouldRepaint(_Vijat o) => o.n != n || o.vijat.length != vijat.length;
}

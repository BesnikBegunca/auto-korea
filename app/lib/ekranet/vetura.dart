import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../pamja.dart';
import 'butoni_pdf.dart';
import 'formulari.dart';
import 'raporti.dart';

class EkraniVetura extends StatefulWidget {
  const EkraniVetura(this.v, {super.key});
  final Vetura v;
  @override
  State<EkraniVetura> createState() => _EkraniVeturaState();
}

class _EkraniVeturaState extends State<EkraniVetura> {
  late Vetura v = widget.v;
  bool _plote = false;
  String? _gabim;
  Harta? _raporti;
  bool _raportiPret = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _merr());
  }

  Future<void> _merr() async {
    final g = Me.lexo(context);
    setState(() => _gabim = null);
    try {
      final j = Vetura((await g.api.thirr('/vetura/${v.rruga}'))['vetura'] as Harta);
      if (!mounted) return;
      setState(() {
        v = j;
        _plote = true;
      });
      g.perditeso(j);
      if (j.j['ka_raport'] == true) {
        final r = await g.api.thirr('/raporti/${j.id}');
        _raporti = r['raporti'] as Harta;
      }
    } on ApiGabim catch (e) {
      if (mounted && !_plote) setState(() => _gabim = e.teksti);
    } finally {
      if (mounted) setState(() => _raportiPret = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = Me.of(context), j = v.j, aks = _raporti != null ? _raporti!['aksident'] == true : v.aksident;
    final pj = (_raporti?['pjeset'] as List?)?.length ?? 0;
    final pika = [for (final k in _raporti?['kontrolli'] as List? ?? []) ...(k as Harta)['zerat'] as List].length;
    final shitur = v.statusi == 'shitur', poshte = MediaQuery.paddingOf(context).bottom;
    final teDhenat = [
      ('Regjistrimi', '${j['regjistrimi'] ?? ''}'.isEmpty ? '${v.viti}' : '${j['regjistrimi']}'),
      ('Kilometrat', '${numri(v.km)} km'),
      ('Motori', [if (j['motori'] != null) '${numri(j['motori'] as int)} cc', v.karburanti.toLowerCase()].join(', ')),
      if (_plote) ('Marshi', '${j['marshi'] ?? ''}'),
      if (_plote && '${j['ngjyra'] ?? ''}'.isNotEmpty) ('Ngjyra', '${j['ngjyra']}'),
      if (_plote && j['uleset'] != null) ('Ulëse', '${j['uleset']}'),
    ].where((x) => x.$2.isNotEmpty).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(children: [
          ListView(padding: EdgeInsets.only(bottom: 120 + poshte), children: [
            Galeria(v.fotot, v.emri),
            Transform.translate(
              offset: const Offset(0, -28),
              child: Container(
                decoration: const BoxDecoration(color: N.toka, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (aks != null || pj > 0 || v.statusi != 'aktive')
                    Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Wrap(spacing: 8, runSpacing: 8, children: [
                          if (v.statusi != 'aktive') Shenja(shitur ? 'E shitur' : 'E rezervuar', N.ink, Colors.white),
                          if (aks != null) Shenja.aksident(aks),
                          if (pj > 0) Shenja(pj == 1 ? '1 pjesë e punuar' : '$pj pjesë të punuara', N.amberC, N.amberT),
                        ])),
                  Semantics(header: true, child: Text(v.emri, style: titull(27))),
                  const SizedBox(height: 12),
                  Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 9, children: [Text(euro(v.cmimi), style: titull(36)), Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('deri në Prishtinë', style: shkrim(c: N.hiri)))]),
                  if (v.dogana != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text('Me doganë rreth ${euro(v.cmimi + v.dogana!)}', style: shkrim(c: N.teksti))),
                  if (_gabim != null) Problemi(_gabim!, _merr),
                  const SizedBox(height: 20),
                  LayoutBuilder(builder: (_, c) {
                    final w = (c.maxWidth - 10) / 2;
                    return Wrap(spacing: 10, runSpacing: 10, children: [
                      for (final (k, x) in teDhenat)
                        SizedBox(width: w, child: Karta(r: 18, pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k, style: shkrim(m: 15, c: N.hiri)), Text(x, maxLines: 1, overflow: TextOverflow.ellipsis, style: shkrim(w: t7))]))),
                    ]);
                  }),
                  const SizedBox(height: 10),
                  _KartaRaporti(
                    pret: _raportiPret,
                    raporti: _raporti,
                    nen: _raporti != null ? '$pika pika të kontrolluara në Kore' : (_raportiPret ? 'Po e marrim nga Korea…' : 'Jua dërgojmë në WhatsApp'),
                    onTap: _raporti != null
                        ? () => Navigator.push(context, faqe(EkraniRaporti(v, _raporti!)))
                        : (_raportiPret ? null : () => hapLidhjen(context, g.wa('Përshëndetje, dua raportin për ${v.emri}: ${j['lidhja'] ?? ''}'))),
                  ),
                  const SizedBox(height: 10),
                  ButoniPdf(v, _raporti, gati: _plote && !_raportiPret),
                  const SizedBox(height: 10),
                  if (!shitur) Kestet(v.cmimi, g.norma),
                  for (final o in j['opsionet'] as List? ?? []) _Opsionet(o as Harta),
                  const SizedBox(height: 26),
                  Text('Në çmim përfshihet', style: titull(22)),
                  const SizedBox(height: 10),
                  for (final t in const ['Inspektimi i veturës', 'Transporti nga Korea në Durrës', 'Transporti nga Durrësi në Prishtinë', 'Taksat shtesë të porteve'])
                    Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Padding(padding: EdgeInsets.only(top: 2, right: 10), child: Icon(CupertinoIcons.checkmark_alt, size: 20, color: N.gjelb)), Expanded(child: Text(t, style: shkrim()))])),
                  const SizedBox(height: 12),
                  Text('Dogana është e përafërt. Llogaritet sipas vlerës së automjetit dhe rregullores së Doganës së Kosovës.', style: shkrim(m: 14.5, c: N.hiri)),
                ]),
              ),
            ),
          ]),
          Positioned(
              top: MediaQuery.paddingOf(context).top + 4,
              left: 16,
              right: 16,
              child: Row(children: [
                Rrethi(CupertinoIcons.chevron_back, 'Prapa', () => Navigator.maybePop(context)),
                const Spacer(),
                Builder(
                    builder: (c) => Rrethi(CupertinoIcons.share, 'Shpërndaj', () {
                          final b = c.findRenderObject() as RenderBox?;
                          SharePlus.instance.share(ShareParams(text: '${v.emri}, ${euro(v.cmimi)} deri në Prishtinë\n${j['lidhja'] ?? Api.baza}', sharePositionOrigin: b == null ? null : b.localToGlobal(Offset.zero) & b.size));
                        })),
                const SizedBox(width: 10),
                Zemra(v),
              ])),
          Positioned(
              left: 16,
              right: 16,
              bottom: poshte > 0 ? poshte - 8 : 16,
              child: Xham(
                  r: 28,
                  pad: const EdgeInsets.all(8),
                  child: Row(children: [
                    Prek(
                        onTap: () => hapLidhjen(context, g.wa('Përshëndetje, jam i interesuar për ${v.emri} ${v.viti}: ${j['lidhja'] ?? ''}')),
                        etiketa: 'Shkruaj në WhatsApp',
                        child: Container(width: 56, height: 56, decoration: BoxDecoration(color: N.ink, borderRadius: BorderRadius.circular(20)), child: const Icon(CupertinoIcons.chat_bubble, color: Colors.white, size: 25))),
                    const SizedBox(width: 8),
                    Expanded(child: Butoni(shitur ? 'Gjej një të ngjashme' : 'Jam i interesuar', !_plote && !shitur ? null : () => hapFormularin(context, v: shitur ? null : v, mesazhi: shitur ? 'Po kërkoj një si ${v.emri} ${v.viti}' : ''), r: 20, pret: !_plote && _gabim == null)),
                  ]))),
        ]),
      ),
    );
  }
}

class Galeria extends StatefulWidget {
  const Galeria(this.fotot, this.emri, {super.key});
  final List<String> fotot;
  final String emri;
  @override
  State<Galeria> createState() => _GaleriaState();
}

class _GaleriaState extends State<Galeria> {
  final _k = PageController();
  final Set<String> _keq = {};
  int _i = 0;
  @override
  void dispose() {
    _k.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.fotot.where((f) => !_keq.contains(f)).toList(), i = _i.clamp(0, max(0, l.length - 1));
    return SizedBox(
      height: MediaQuery.sizeOf(context).width * .93,
      child: ColoredBox(
        color: N.ink,
        child: Stack(children: [
          PageView.builder(
              controller: _k,
              itemCount: l.length,
              onPageChanged: (x) => setState(() => _i = x),
              itemBuilder: (_, x) => GestureDetector(
                  onTap: () async {
                    final n = await Navigator.of(context, rootNavigator: true).push<int>(PageRouteBuilder(opaque: true, transitionDuration: const Duration(milliseconds: 180), pageBuilder: (_, a, __) => FadeTransition(opacity: a, child: EkraniPlote(l, x, widget.emri))));
                    if (n != null && _k.hasClients) _k.jumpToPage(n);
                  },
                  child: Foto(l[x], gjeresia: 1200, pershkrimi: '${widget.emri}, fotoja ${x + 1}', kurGabon: () => mounted ? setState(() => _keq.add(l[x])) : null))),
          if (l.isNotEmpty)
            Positioned(
                right: 16,
                bottom: 44,
                child: IgnorePointer(child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(color: const Color(0xC7151619), borderRadius: BorderRadius.circular(99)), child: Text('${i + 1} / ${l.length}', style: shkrim(m: 15, w: t6, c: Colors.white))))),
        ]),
      ),
    );
  }
}

class EkraniPlote extends StatefulWidget {
  const EkraniPlote(this.l, this.i, this.emri, {super.key});
  final List<String> l;
  final int i;
  final String emri;
  @override
  State<EkraniPlote> createState() => _EkraniPloteState();
}

class _EkraniPloteState extends State<EkraniPlote> {
  late int _i = widget.i;
  late final _k = PageController(initialPage: widget.i);
  final _z = TransformationController();
  bool _zmadhuar = false;
  @override
  void initState() {
    super.initState();
    _z.addListener(() {
      final x = _z.value.getMaxScaleOnAxis() > 1.05;
      if (x != _zmadhuar) setState(() => _zmadhuar = x);
    });
  }

  @override
  void dispose() {
    _k.dispose();
    _z.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (p, _) => p ? null : Navigator.pop(context, _i),
        child: Scaffold(
            backgroundColor: const Color(0xFF0B0C0E),
            body: SafeArea(
                child: Column(children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
                  child: Row(children: [
                    Expanded(child: Text('${_i + 1} / ${widget.l.length}', style: shkrim(w: t6, c: Colors.white))),
                    Prek(onTap: () => Navigator.pop(context, _i), etiketa: 'Mbyll', child: Container(width: 46, height: 46, decoration: const BoxDecoration(color: N.ink2, shape: BoxShape.circle), child: const Icon(CupertinoIcons.xmark, size: 20, color: Colors.white))),
                  ])),
              Expanded(
                  child: PageView.builder(
                      controller: _k,
                      physics: _zmadhuar ? const NeverScrollableScrollPhysics() : null,
                      itemCount: widget.l.length,
                      onPageChanged: (i) => setState(() {
                            _i = i;
                            _z.value = Matrix4.identity();
                          }),
                      itemBuilder: (_, i) => InteractiveViewer(transformationController: i == _i ? _z : null, maxScale: 4, child: Foto(widget.l[i], gjeresia: 2000, fit: BoxFit.contain, pershkrimi: '${widget.emri}, fotoja ${i + 1}')))),
            ]))),
      ));
}

class _KartaRaporti extends StatelessWidget {
  const _KartaRaporti({required this.pret, required this.raporti, required this.nen, required this.onTap});
  final bool pret;
  final Harta? raporti;
  final String nen;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Prek(
      onTap: onTap,
      child: Karta(
          child: Row(children: [
        Container(width: 46, height: 46, decoration: BoxDecoration(color: N.gjelbC, borderRadius: BorderRadius.circular(15)), child: pret ? const CupertinoActivityIndicator() : const Icon(CupertinoIcons.checkmark_shield, size: 25, color: N.gjelb)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Raporti teknik në shqip', style: shkrim(w: t7)), Text(nen, style: shkrim(m: 15, c: N.hiri))])),
        if (onTap != null) const Icon(CupertinoIcons.chevron_right, size: 20),
      ])));
}

class Kestet extends StatefulWidget {
  const Kestet(this.cmimi, this.norma, {super.key});
  final int cmimi;
  final double norma;
  @override
  State<Kestet> createState() => _KestetState();
}

/// Kësti mujor me normë efektive vjetore.
double kesti(num shuma, double norma, int muaj) {
  final r = pow(1 + norma / 100, 1 / 12) - 1;
  return r == 0 ? shuma / muaj : shuma * r / (1 - pow(1 + r, -muaj));
}

class _KestetState extends State<Kestet> {
  double _p = 20, _m = 60;
  @override
  Widget build(BuildContext context) {
    final para = widget.cmimi * _p / 100;
    Widget r(String t, String v, Widget s) => Column(children: [Row(children: [Expanded(child: Text(t, style: shkrim(c: Colors.white))), Text(v, style: shkrim(c: Colors.white))]), const SizedBox(height: 6), s, const SizedBox(height: 12)]);
    return Karta(
        ngjyra: N.ink,
        pad: const EdgeInsets.all(20),
        child: SliderTheme(
            data: SliderTheme.of(context).copyWith(inactiveTrackColor: const Color(0xFF3A3D44)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Text('Me këste', style: shkrim(w: t7, c: Colors.white)), const SizedBox(width: 12), Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text('${euro(kesti(widget.cmimi - para, widget.norma, _m.round()))} / muaj', style: titull(27, c: Colors.white))))]),
              const SizedBox(height: 16),
              r('Paradhënia', euro(para), Slider(value: _p, max: 50, divisions: 5, onChanged: (v) => setState(() => _p = v))),
              r('Afati', '${_m.round()} muaj', Slider(value: _m, min: 12, max: 60, divisions: 4, onChanged: (v) => setState(() => _m = v))),
              Text('Përafërsisht, me normë ${widget.norma.toString().replaceAll('.0', '').replaceAll('.', ',')}% dhe pa doganën. Ofertën e saktë e jep banka.', style: shkrim(m: 14, c: const Color(0xFFB4B8C1))),
            ])));
  }
}

class _Opsionet extends StatefulWidget {
  const _Opsionet(this.o);
  final Harta o;
  @override
  State<_Opsionet> createState() => _OpsionetState();
}

class _OpsionetState extends State<_Opsionet> {
  bool _hap = false;
  @override
  Widget build(BuildContext context) {
    final l = (widget.o['zerat'] as List).join(', ');
    return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Prek(
            onTap: () => setState(() => _hap = !_hap),
            child: Karta(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text('${widget.o['emri']}', style: shkrim(w: t7))), Icon(_hap ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down, size: 18)]),
              const SizedBox(height: 4),
              Text(l, maxLines: _hap ? null : 1, overflow: _hap ? null : TextOverflow.ellipsis, style: shkrim(m: 16, c: N.teksti)),
            ]))));
  }
}

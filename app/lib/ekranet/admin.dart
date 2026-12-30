import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../gjendja.dart';
import '../pamja.dart';
import 'fatura.dart';

class EkraniAdmin extends StatefulWidget {
  const EkraniAdmin({super.key, this.fillo = 0});
  final int fillo;
  @override
  State<EkraniAdmin> createState() => _EkraniAdminState();
}

/// Rritet kur diçka ka ndryshuar te serveri; listat e hapura rifreskohen vetë.
final _rifreskimi = ValueNotifier<int>(0);

class _EkraniAdminState extends State<EkraniAdmin> {
  static const _p = ['Kërkesat', 'Çmimet', 'Porositë', 'Faturat'];
  static const _ik = [CupertinoIcons.tray, CupertinoIcons.tag, CupertinoIcons.cube_box, CupertinoIcons.doc_text];
  late int _i = widget.fillo;
  Timer? _ora;
  int? _fundit;
  int _reja = 0;

  @override
  void initState() {
    super.initState();
    if (kompjuter) {
      _ora = Timer.periodic(const Duration(seconds: 20), (_) => _shiko());
      WidgetsBinding.instance.addPostFrameCallback((_) => _shiko());
    }
  }

  @override
  void dispose() {
    _ora?.cancel();
    super.dispose();
  }

  /// Në kompjuter: a ka kërkesë të re? Tingull dhe lajmërim pa pasur nevojë me rifresku.
  Future<void> _shiko() async {
    if (!mounted) return;
    final g = Me.lexo(context);
    if (g.token == null) return;
    try {
      final l = ((await g.admin('/kerkesat'))['kerkesat'] as List).cast<Harta>();
      if (!mounted) return;
      final m = l.fold(0, (a, k) => (k['id'] as int) > a ? k['id'] as int : a), para = _fundit;
      setState(() => _reja = l.where((k) => k['statusi'] == 're').length);
      _fundit = m;
      _rifreskimi.value++;
      if (para != null && m > para) {
        SystemSound.play(SystemSoundType.alert).ignore();
        njofto(context, 'Kërkesë e re nga ${l.firstWhere((k) => k['id'] == m)['emri']}');
      }
    } on ApiGabim {
      return; // provohet prapë pas 20 sekondash
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = Me.of(context);
    if (g.token == null) return _Hyrja(_shiko);
    final trupi = IndexedStack(index: _i, children: [_Kerkesat(() => setState(() => _i = 2)), const _Cmimet(), _Porosite(_i == 2), _Faturat(_i == 3)]);
    final gjere = MediaQuery.sizeOf(context).width >= 900;
    if (gjere) {
      return Scaffold(
          body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
            width: 250,
            color: N.ink,
            padding: const EdgeInsets.fromLTRB(16, 30, 16, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Padding(padding: EdgeInsets.only(left: 12), child: Text('AUTO KOREA', style: TextStyle(fontFamily: 'ArchivoLogo', fontWeight: FontWeight.w800, fontSize: 22, color: Colors.white))),
              Padding(padding: const EdgeInsets.fromLTRB(12, 2, 0, 34), child: Text('Egzon Sahiti', style: shkrim(m: 15, c: N.vija2))),
              for (var i = 0; i < _p.length; i++)
                Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Prek(
                        onTap: () => setState(() => _i = i),
                        zgjedhur: i == _i,
                        child: Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(color: i == _i ? N.amber : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                            child: Row(children: [
                              Icon(_ik[i], size: 22, color: i == _i ? N.ink : N.vija2),
                              const SizedBox(width: 12),
                              Expanded(child: Text(_p[i], style: shkrim(w: t6, c: i == _i ? N.ink : Colors.white))),
                              if (i == 0 && _reja > 0) Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2), decoration: BoxDecoration(color: i == _i ? N.ink : N.amber, borderRadius: BorderRadius.circular(20)), child: Text('$_reja', style: shkrim(m: 14, w: t7, c: i == _i ? Colors.white : N.ink))),
                            ])))),
              const Spacer(),
              Prek(onTap: () => _dil(g), child: Padding(padding: const EdgeInsets.all(14), child: Text('Dil', style: shkrim(w: t6, c: N.vija2)))),
            ])),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(28, 26, 24, 18),
              child: Row(children: [
                Expanded(child: Text(_p[_i], style: titull(36))),
                if (_i == 2) ...[SizedBox(width: 170, child: Butoni('Porosi e re', () => _porosiERe(context), ikona: CupertinoIcons.add, h: 48, r: 16)), const SizedBox(width: 10)],
                Rrethi(CupertinoIcons.refresh, 'Rifresko', () {
                  _rifreskimi.value++;
                  _shiko();
                }),
              ])),
          Expanded(child: trupi),
        ])),
      ]));
    }
    return Scaffold(
      body: SafeArea(
          bottom: false,
          child: Column(children: [
            TitullFaqe(_p[_i],
                kthehu: Navigator.canPop(context),
                djathtas: Prek(onTap: () => _dil(g), child: Container(height: 46, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(23)), child: Text('Dil', style: shkrim(w: t6))))),
            Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 12), child: Segmentet(_p, _i, (i) => setState(() => _i = i))),
            Expanded(child: trupi),
          ])),
    );
  }

  Future<void> _dil(Gjendja g) async {
    final po = await showCupertinoDialog<bool>(
        context: context,
        builder: (c) => CupertinoAlertDialog(title: const Text('Të dilni nga paneli?'), actions: [CupertinoDialogAction(onPressed: () => Navigator.pop(c, false), child: const Text('Jo')), CupertinoDialogAction(isDestructiveAction: true, onPressed: () => Navigator.pop(c, true), child: const Text('Dil'))]));
    if (po == true) {
      await g.dil();
      if (mounted) Navigator.maybePop(context);
    }
  }
}

/// Porosi pa kërkesë: klienti ka ardhur vetë ose ka telefonuar.
Future<void> _porosiERe(BuildContext context) async {
  final j = await flete<Harta>(
      context,
      'Porosi e re',
      (c) => _Formular(const [('klienti', 'Klienti', TextInputType.name), ('telefoni', 'Telefoni', TextInputType.phone), ('vetura', 'Lidhja ose ID-ja e veturës', TextInputType.url)], const {}, 'Hap porosinë', (t) => Me.lexo(context).admin('/porosite', trupi: t)));
  if (j == null || !context.mounted) return;
  _rifreskimi.value++;
  njofto(context, 'Porosia u hap. Kodi: ${(j['porosia'] as Harta)['kodi']}');
}

/// Formular i shkurtër brenda një flete: e mban gabimin e serverit te fusha e fundit.
class _Formular extends StatefulWidget {
  const _Formular(this.fushat, this.vlerat, this.butoni, this.dergo, {this.shenim});
  final List<(String, String, TextInputType)> fushat;
  final Map<String, String> vlerat;
  final String butoni;
  final String? shenim;
  final Future<Harta> Function(Map<String, String>) dergo;
  @override
  State<_Formular> createState() => _FormularState();
}

class _FormularState extends State<_Formular> {
  late final _k = {for (final f in widget.fushat) f.$1: TextEditingController(text: widget.vlerat[f.$1] ?? '')};
  bool _pret = false;
  String? _gabim;
  @override
  void dispose() {
    for (final k in _k.values) k.dispose();
    super.dispose();
  }

  Future<void> _dergo() async {
    setState(() {
      _pret = true;
      _gabim = null;
    });
    try {
      final r = await widget.dergo({for (final e in _k.entries) e.key: e.value.text.trim()});
      if (mounted) Navigator.pop(context, r);
    } on ApiGabim catch (e) {
      if (mounted) {
        setState(() {
          _gabim = e.teksti;
          _pret = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (widget.shenim != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(widget.shenim!, style: shkrim(m: 16, c: N.hiri))),
        for (final (i, f) in widget.fushat.indexed) Padding(padding: const EdgeInsets.only(top: 14), child: Fusha(f.$2, _k[f.$1]!, lloji: f.$3, gabim: i == widget.fushat.length - 1 ? _gabim : null, onSubmit: i == widget.fushat.length - 1 ? (_) => _dergo() : null)),
        const SizedBox(height: 18),
        Butoni(widget.butoni, _dergo, pret: _pret),
      ]);
}

class _Hyrja extends StatefulWidget {
  const _Hyrja(this.kurHyn);
  final VoidCallback kurHyn;
  @override
  State<_Hyrja> createState() => _HyrjaState();
}

class _HyrjaState extends State<_Hyrja> {
  final _f = TextEditingController();
  bool _pret = false;
  String? _gabim;
  @override
  void dispose() {
    _f.dispose();
    super.dispose();
  }

  Future<void> _hyr() async {
    setState(() {
      _pret = true;
      _gabim = null;
    });
    try {
      await Me.lexo(context).hyr(_f.text);
      widget.kurHyn();
    } on ApiGabim catch (e) {
      if (mounted) setState(() => _gabim = e.teksti);
    } finally {
      if (mounted) setState(() => _pret = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
          body: Align(
              alignment: kompjuter ? const Alignment(0, -.2) : Alignment.topCenter,
              child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: kompjuter ? 460 : double.infinity),
                  child: ListView(shrinkWrap: kompjuter, children: [
        if (kompjuter) const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 18), child: Text('AUTO KOREA', style: TextStyle(fontFamily: 'ArchivoLogo', fontWeight: FontWeight.w800, fontSize: 26, color: N.ink))),
        TitullFaqe('Hyrja', kthehu: Navigator.canPop(context)),
        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), child: Text('Vetëm për pronarin: kërkesat e klientëve, çmimet dhe porositë.', style: shkrim(c: N.teksti))),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Karta(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Fusha('Fjalëkalimi', _f, fsheh: true, gabim: _gabim, plotesim: const [AutofillHints.password], onSubmit: (_) => _hyr()),
              const SizedBox(height: 16),
              Butoni('Hyr', _hyr, pret: _pret),
              const SizedBox(height: 10),
              Text('Është i njëjti fjalëkalim si te paneli në faqe.', textAlign: TextAlign.center, style: shkrim(m: 15, c: N.hiri)),
            ]))),
      ]))));
}

/// Lista që merret nga serveri, me rifreskim dhe gabime.
mixin _Merr<T extends StatefulWidget> on State<T> {
  bool pret = true;
  String? gabim;
  Future<void> merr();
  Future<void> provo(Future<void> Function() f, {bool heshtur = false}) async {
    if (!heshtur) setState(() => pret = true);
    try {
      await f();
      gabim = null;
    } on ApiGabim catch (e) {
      gabim = e.teksti;
      if (heshtur && mounted) njofto(context, e.teksti);
    } finally {
      if (mounted) setState(() => pret = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _rifreskimi.addListener(_degjo);
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? merr() : null);
  }

  void _degjo() => mounted ? merr() : null;

  @override
  void dispose() {
    _rifreskimi.removeListener(_degjo);
    super.dispose();
  }

  /// Në ekran të gjerë kartat rrinë në disa shtylla.
  List<Widget> _shtylla(List<Widget> l, double w) {
    final n = (w / 430).floor().clamp(1, 4);
    if (n == 1) return l;
    return [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var k = 0; k < n; k++) ...[if (k > 0) const SizedBox(width: 14), Expanded(child: Column(children: [for (var i = k; i < l.length; i += n) l[i]]))],
      ])
    ];
  }

  Widget lista(List<Widget> l, String bosh) => LayoutBuilder(
      builder: (context, b) => RefreshIndicator(
      color: N.ink,
      onRefresh: merr,
      child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(b.maxWidth >= 640 ? 28 : 16, 4, b.maxWidth >= 640 ? 28 : 16, 40 + MediaQuery.paddingOf(context).bottom),
          children: gabim != null && l.isEmpty ? [Problemi(gabim!, merr)] : (pret && l.isEmpty ? [const Prit()] : (l.isEmpty ? [Padding(padding: const EdgeInsets.all(40), child: Text(bosh, textAlign: TextAlign.center, style: shkrim(c: N.hiri)))] : _shtylla(l, b.maxWidth))))));
}

class _Kerkesat extends StatefulWidget {
  const _Kerkesat(this.tePorosite);
  final VoidCallback tePorosite;
  @override
  State<_Kerkesat> createState() => _KerkesatState();
}

class _KerkesatState extends State<_Kerkesat> with _Merr {
  static const _st = ['re', 'kontaktuar', 'proces', 'mbyllur'], _em = ['Të reja', 'Kontaktuar', 'Në proces', 'Mbyllur'];
  List<Harta> _l = [];
  int _i = 0;
  @override
  Future<void> merr() => provo(() async {
        final j = await Me.lexo(context).admin('/kerkesat');
        _l = (j['kerkesat'] as List).cast<Harta>();
      });

  Future<void> _ndrro(Harta k, String s) => provo(() async {
        await Me.lexo(context).admin('/kerkesat/${k['id']}', trupi: {'statusi': s});
        HapticFeedback.selectionClick();
        k['statusi'] = s;
      }, heshtur: true);

  Future<void> _porosi(Harta k) => provo(() async {
        final j = await Me.lexo(context).admin('/kerkesat/${k['id']}/porosi', trupi: {});
        k['statusi'] = 'proces';
        k['porosia'] = (j['porosia'] as Harta)['kodi'];
        if (mounted) njofto(context, 'Porosia u hap. Kodi: ${k['porosia']}');
        widget.tePorosite();
      }, heshtur: true);

  @override
  Widget build(BuildContext context) => Column(children: [
        RreshtCipash([for (var i = 0; i < 4; i++) Cip('${_em[i]} ${_l.where((k) => k['statusi'] == _st[i]).length}', i == _i, () => setState(() => _i = i))]),
        const SizedBox(height: 12),
        Expanded(child: lista([for (final k in _l.where((k) => k['statusi'] == _st[_i])) Padding(padding: const EdgeInsets.only(bottom: 12), child: _karta(k))], "Këtu s'ka kërkesa.")),
      ]);

  Widget _karta(Harta k) {
    final tel = '${k['telefoni']}', v = '${k['vetura'] ?? ''}';
    final tjetri = (_st.indexOf('${k['statusi']}') + 1) % 4;
    return Karta(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text('${k['emri']}', style: shkrim(m: 19, w: t7))), Text(saKohe('${k['koha']}'), style: shkrim(m: 15, c: N.hiri))]),
      if (v.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 74, height: 52, child: Foto(k['foto'] as String?, gjeresia: 240))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v, style: shkrim(w: t6, h: 1.25)), if (k['cmimi'] != null) Text(euro(k['cmimi'] as int), style: shkrim(m: 15, c: N.hiri))])),
            ])),
      if ('${k['mesazhi']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text('${k['mesazhi']}', style: shkrim(c: N.teksti))),
      Padding(padding: const EdgeInsets.only(top: 10), child: Text([k['lloji'], tel].join(', '), style: shkrim(m: 15, c: N.hiri))),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
            child: kompjuter
                ? Butoni('Kopjo numrin', () {
                    Clipboard.setData(ClipboardData(text: tel));
                    njofto(context, 'Numri u kopjua: $tel');
                  }, h: 50, r: 16)
                : Butoni('Thirr', () => hapLidhjen(context, Uri.parse('tel:$tel')), ikona: CupertinoIcons.phone, h: 50, r: 16)),
        const SizedBox(width: 8),
        Expanded(child: Butoni('Shkruaj', () => hapLidhjen(context, Uri.https('wa.me', '/${tel.replaceAll('+', '')}', {'text': 'Përshëndetje ${k['emri']}, ju shkruajmë nga Auto Korea${v.isEmpty ? '' : ' për $v'}.'})), ikona: CupertinoIcons.chat_bubble, h: 50, r: 16, ngjyra: N.toka)),
        const SizedBox(width: 8),
        Prek(
            onTap: () => _ndrro(k, _st[tjetri]),
            etiketa: 'Shëno si ${_em[tjetri]}',
            child: Container(width: 52, height: 50, decoration: BoxDecoration(color: N.gjelbC, borderRadius: BorderRadius.circular(16)), child: Icon(tjetri == 0 ? CupertinoIcons.arrow_counterclockwise : CupertinoIcons.checkmark_alt, color: N.gjelb))),
      ]),
      const SizedBox(height: 8),
      if (k['porosia'] != null) Text('Porosia: kodi ${k['porosia']}', style: shkrim(m: 16, w: t6)) else if (k['vetura_id'] != null) Butoni('Hap porosi', () => _porosi(k), h: 48, r: 16, ngjyra: N.toka),
    ]));
  }
}

class _Cmimet extends StatefulWidget {
  const _Cmimet();
  @override
  State<_Cmimet> createState() => _CmimetState();
}

class _CmimetState extends State<_Cmimet> with _Merr {
  final _q = TextEditingController();
  List<Harta> _l = [];
  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Future<void> merr() => provo(() async {
        final j = await Me.lexo(context).admin('/veturat', pyetja: _q.text.trim().isEmpty ? null : {'q': _q.text.trim()});
        _l = (j['veturat'] as List).cast<Harta>();
      });

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
            padding: EdgeInsets.fromLTRB(MediaQuery.sizeOf(context).width >= 900 ? 28 : 16, 0, MediaQuery.sizeOf(context).width >= 900 ? 28 : 16, 12),
            child: CupertinoSearchTextField(controller: _q, placeholder: 'Emri, ID ose lidhja e veturës', style: shkrim(), placeholderStyle: shkrim(c: N.hiri), backgroundColor: Colors.white, borderRadius: BorderRadius.circular(16), padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6), onSubmitted: (_) => merr(), onSuffixTap: () {
              _q.clear();
              merr();
            })),
        Expanded(
            child: lista([
          for (final (i, j) in _l.indexed)
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Prek(
                    onTap: () async {
                      final r = await hapFaqen<Harta>(context, EkraniCmimi(j));
                      if (r != null && mounted) setState(() => _l[i] = r);
                    },
                    child: Karta(
                        pad: const EdgeInsets.all(10),
                        child: Row(children: [
                          ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 92, height: 68, child: Foto(Vetura(j).foto, gjeresia: 300))),
                          const SizedBox(width: 14),
                          Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(Vetura(j).emri, maxLines: 1, overflow: TextOverflow.ellipsis, style: shkrim(w: t7)),
                            Text('${Vetura(j).viti}, ${numri(Vetura(j).km)} km', style: shkrim(m: 15, c: N.hiri)),
                            Text('${euro(Vetura(j).cmimi)}${j['dore'] == true ? ', çmimi juaj' : ''}', style: shkrim(m: 16, w: t6)),
                          ])),
                          const Icon(CupertinoIcons.chevron_right, size: 18),
                        ])))),
        ], 'Asnjë veturë. Ngjisni lidhjen nga auto-korea.com për cilëndo veturë.')),
      ]);
}

class EkraniCmimi extends StatefulWidget {
  const EkraniCmimi(this.j, {super.key});
  final Harta j;
  @override
  State<EkraniCmimi> createState() => _EkraniCmimiState();
}

class _EkraniCmimiState extends State<EkraniCmimi> {
  static const _st = ['aktive', 'rezervuar', 'shitur'];
  late Vetura v = Vetura(widget.j);
  late int _c = v.cmimi, _s = _st.indexOf(v.statusi).clamp(0, 2);
  bool _pret = false, _ruajt = false;

  void _shto(int n) {
    HapticFeedback.selectionClick();
    setState(() {
      _c = (_c + n).clamp(100, 9999999);
      _ruajt = false;
    });
  }

  Future<void> _shkruaj() async {
    final k = TextEditingController(text: '$_c');
    final x = await flete<int>(context, 'Shkruaj çmimin', (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const SizedBox(height: 12), Fusha('Çmimi deri në Prishtinë, €', k, lloji: TextInputType.number), const SizedBox(height: 16), Butoni('Vendose', () => Navigator.pop(c, int.tryParse(k.text.replaceAll(RegExp(r'\D'), ''))))]));
    if (x != null && x >= 100 && mounted) {
      setState(() {
        _c = x;
        _ruajt = false;
      });
    }
  }

  Future<void> _ruaj() async {
    setState(() => _pret = true);
    try {
      final j = await Me.lexo(context).admin('/veturat/${v.id}', trupi: {'cmimi': _c, 'statusi': _st[_s]});
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        v = Vetura(j['vetura'] as Harta);
        _ruajt = true;
      });
    } on ApiGabim catch (e) {
      if (mounted) njofto(context, e.teksti);
    } finally {
      if (mounted) setState(() => _pret = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _c - v.cmimi;
    Widget b(IconData i, String e, int n) => Prek(onTap: () => _shto(n), etiketa: e, child: Container(width: 62, height: 62, decoration: BoxDecoration(color: N.toka, borderRadius: BorderRadius.circular(22)), child: Icon(i, size: 25)));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (p, _) => p ? null : Navigator.pop(context, _ruajt ? v.j : null),
      child: Scaffold(
        body: Column(children: [
          Expanded(
              child: ListView(children: [
            const TitullFaqe('Çmimi'),
            Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Karta(
                    pad: const EdgeInsets.all(10),
                    child: Row(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(15), child: SizedBox(width: 104, height: 74, child: Foto(v.foto, gjeresia: 300))),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v.emri, style: shkrim(w: t7, h: 1.25)), Text('${v.viti}, ${numri(v.km)} km', style: shkrim(m: 15, c: N.hiri))])),
                    ]))),
            Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Karta(
                    pad: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                    child: Column(children: [
                      Row(children: [
                        b(CupertinoIcons.minus, 'Ule për 100 €', -100),
                        Expanded(
                            child: Prek(
                                onTap: _shkruaj,
                                etiketa: '${euro(_c)}, prek për ta shkruar',
                                child: Column(children: [
                                  FittedBox(child: Text(euro(_c), style: titull(37))),
                                  Text(d == 0 ? 'Çmimi i tanishëm' : '${d > 0 ? '+' : '−'}${euro(d.abs())} nga ${euro(v.cmimi)}', textAlign: TextAlign.center, style: shkrim(m: 15.5, c: N.teksti)),
                                ]))),
                        b(CupertinoIcons.plus, 'Rrite për 100 €', 100),
                      ]),
                      const SizedBox(height: 18),
                      Row(children: [
                        for (final (i, n) in const [-500, -200, 200, 500].indexed) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: Prek(onTap: () => _shto(n), child: Container(height: 46, alignment: Alignment.center, decoration: BoxDecoration(color: N.toka, borderRadius: BorderRadius.circular(15)), child: Text('${n > 0 ? '+' : '−'}${n.abs()}', style: shkrim(m: 16, w: t6))))),
                        ],
                      ]),
                      if (v.dogana != null) ...[const Divider(height: 34, color: N.vija), Row(children: [Expanded(child: Text('Me doganë, përafërsisht', style: shkrim())), Text(euro(_c + v.dogana!), style: shkrim(w: t7))])],
                    ]))),
            Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 12), child: Text('Statusi', style: titull(21))),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Segmentet(const ['Aktive', 'Rezervuar', 'Shitur'], _s, (i) => setState(() {
                  _s = i;
                  _ruajt = false;
                }))),
            Padding(padding: const EdgeInsets.fromLTRB(24, 14, 24, 20), child: Text('Kush e ka ruajtur këtë veturë, njoftohet kur i bie çmimi.', style: shkrim(m: 15, c: N.hiri))),
          ])),
          SafeArea(top: false, minimum: const EdgeInsets.only(bottom: 16), child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: Butoni(_ruajt ? 'U ruajt' : 'Ruaj çmimin', _ruajt ? null : _ruaj, pret: _pret))),
        ]),
      ),
    );
  }
}

class _Porosite extends StatefulWidget {
  const _Porosite(this.duket);
  final bool duket;
  @override
  State<_Porosite> createState() => _PorositeState();
}

class _PorositeState extends State<_Porosite> with _Merr {
  List<Harta> _l = [];
  @override
  void didUpdateWidget(_Porosite o) {
    super.didUpdateWidget(o);
    if (widget.duket && !o.duket) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? merr() : null);
  }

  @override
  Future<void> merr() => provo(() async {
        final j = await Me.lexo(context).admin('/porosite');
        _l = (j['porosite'] as List).cast<Harta>();
      });

  Future<void> _ruaj(int i, Harta trupi) => provo(() async {
        final p = _l[i];
        final j = await Me.lexo(context).admin('/porosite/${p['id']}', trupi: {'hapi': p['hapi'], ...trupi});
        HapticFeedback.selectionClick();
        _l[i] = j['porosia'] as Harta;
      }, heshtur: true);

  Future<void> _hapFaturen(int i) => Navigator.push(
      context,
      faqe<void>(EkraniFatura(Fatura(_l[i]['fatura'] as Harta), porosia: _l[i]['id'] as int, merr: (t) => Me.lexo(context).faturaPronarit('${(_l[i]['fatura'] as Harta)['nr']}', t), onChanged: (p) {
        if (mounted) setState(() => _l[i] = p);
      })));

  Future<void> _faturo(int i) async {
    final p = _l[i], g = Me.lexo(context);
    final j = await flete<Harta>(
        context,
        'Fatura',
        (c) => _Formular(const [('cmimi', 'Çmimi deri në Prishtinë, €', TextInputType.number), ('dogana', 'Dogana dhe TVSH, €', TextInputType.number)], {'cmimi': '${p['cmimi'] ?? ''}'}, 'Bëje faturën',
            (t) => g.admin('/porosite/${p['id']}/fatura', trupi: {for (final e in t.entries) if (e.value.replaceAll(RegExp(r'\D'), '').isNotEmpty) e.key: int.parse(e.value.replaceAll(RegExp(r'\D'), ''))}),
            shenim: '${p['vetura']} për ${p['klienti']}\nLëreni doganën bosh nëse klienti e paguan veç.'));
    if (j == null || !mounted) return;
    HapticFeedback.mediumImpact();
    setState(() => _l[i] = j['porosia'] as Harta);
    await _hapFaturen(i);
  }

  Future<void> _data(int i) async {
    var d = DateTime.tryParse('${_l[i]['arrin']}') ?? DateTime.now().add(const Duration(days: 45));
    String iso() => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    if (kompjuter) {
      final x = await showDatePicker(context: context, initialDate: d, firstDate: DateTime(d.year - 1), lastDate: DateTime(d.year + 2), helpText: 'Arrin në Prishtinë');
      if (x == null) return;
      d = x;
      return _ruaj(i, {'arrin': iso()});
    }
    final ok = await flete<bool>(
        context,
        'Arrin në Prishtinë',
        (c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(height: 210, child: CupertinoDatePicker(mode: CupertinoDatePickerMode.date, dateOrder: DatePickerDateOrder.dmy, initialDateTime: d, minimumDate: DateTime.now().subtract(const Duration(days: 365)), onDateTimeChanged: (x) => d = x)),
              Butoni('Ruaj datën', () => Navigator.pop(c, true)),
            ]));
    if (ok == true) await _ruaj(i, {'arrin': iso()});
  }

  @override
  Widget build(BuildContext context) => lista([for (var i = 0; i < _l.length; i++) Padding(padding: const EdgeInsets.only(bottom: 12), child: _karta(i, _l[i]))], "Ende s'ka porosi. Hapeni nga një kërkesë.");

  Widget _karta(int i, Harta p) {
    final hapat = Me.of(context).hapat, h = (p['hapi'] as int).clamp(0, hapat.length - 1), tel = '${p['telefoni']}'.replaceAll('+', '');
    final fatura = p['fatura'] is Harta ? Fatura(p['fatura'] as Harta) : null, fund = h == hapat.length - 1;
    return Karta(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [Expanded(child: Text('${p['vetura']}', style: shkrim(m: 18, w: t7, h: 1.25))), const SizedBox(width: 10), Shenja('${p['kodi']}', N.amberC, N.amberT)]),
      Text('${p['klienti']}', style: shkrim(m: 16, c: N.hiri)),
      const SizedBox(height: 14),
      Row(children: [for (var k = 0; k < hapat.length; k++) Expanded(child: Container(height: 6, margin: EdgeInsets.only(left: k == 0 ? 0 : 4), decoration: BoxDecoration(color: k <= h ? N.amber : N.vija, borderRadius: BorderRadius.circular(3))))]),
      const SizedBox(height: 8),
      Text(hapat[h], style: shkrim(w: t6)),
      const SizedBox(height: 14),
      if (fatura != null) KartaFatures(fatura, () => _hapFaturen(i), ngjyra: N.toka) else Row(children: [
        Expanded(child: Butoni('Prapa', h == 0 ? null : () => _ruaj(i, {'hapi': h - 1}), h: 48, r: 16, ngjyra: N.toka)),
        const SizedBox(width: 8),
        Expanded(flex: 2, child: fund ? Butoni('Bëj faturën', () => _faturo(i), ikona: CupertinoIcons.doc_text, h: 48, r: 16) : Butoni('Hapi tjetër', () => _ruaj(i, {'hapi': h + 1}), h: 48, r: 16)),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Butoni('${p['arrin']}'.isEmpty ? 'Data e arritjes' : 'Arrin ${dita('${p['arrin']}')}', () => _data(i), ikona: CupertinoIcons.calendar, h: 48, r: 16, ngjyra: N.toka)),
        if (tel.isNotEmpty) ...[
          const SizedBox(width: 8),
          Expanded(child: Butoni('Dërgoja kodin', () => hapLidhjen(context, Uri.https('wa.me', '/$tel', {'text': 'Përshëndetje ${p['klienti']}, porosinë për ${p['vetura']} mund ta ndiqni në aplikacionin Auto Korea me kodin ${p['kodi']}.'})), ikona: CupertinoIcons.chat_bubble, h: 48, r: 16, ngjyra: N.toka)),
        ],
      ]),
    ]));
  }
}

class _Faturat extends StatefulWidget {
  const _Faturat(this.duket);
  final bool duket;
  @override
  State<_Faturat> createState() => _FaturatState();
}

class _FaturatState extends State<_Faturat> with _Merr {
  List<Fatura> _l = [];
  String _q = '';
  @override
  void didUpdateWidget(_Faturat o) {
    super.didUpdateWidget(o);
    if (widget.duket && !o.duket) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? merr() : null);
  }

  @override
  Future<void> merr() => provo(() async {
        final j = await Me.lexo(context).admin('/faturat');
        _l = [for (final f in j['faturat'] as List) Fatura(f as Harta)];
      });

  Future<void> _biznesi() async {
    final g = Me.lexo(context);
    try {
      final b = (await g.admin('/biznesi'))['biznesi'] as Harta;
      if (!mounted) return;
      final r = await flete<Harta>(
          context,
          'Të dhënat në faturë',
          (c) => _Formular(const [('emri', 'Emri i biznesit', TextInputType.text), ('nui', 'NUI', TextInputType.number), ('adresa', 'Adresa', TextInputType.text), ('llogaria', 'Llogaria bankare', TextInputType.text)], {for (final e in b.entries) e.key: '${e.value}'}, 'Ruaj',
              (t) => g.admin('/biznesi', trupi: t)));
      if (r != null && mounted) njofto(context, 'U ruajt. Del në faturat e reja.');
    } on ApiGabim catch (e) {
      if (mounted) njofto(context, e.teksti);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = Me.of(context), gjere = MediaQuery.sizeOf(context).width >= 900;
    final l = _l.where((f) => '${f.nr} ${f.klienti} ${f.vetura} ${f.j['kodi']}'.toLowerCase().contains(_q)).toList();
    return Column(children: [
      Padding(
          padding: EdgeInsets.fromLTRB(gjere ? 28 : 16, 0, gjere ? 28 : 16, 12),
          child: Row(children: [
            Expanded(child: CupertinoSearchTextField(placeholder: 'Numri, klienti ose kodi', style: shkrim(), placeholderStyle: shkrim(c: N.hiri), backgroundColor: Colors.white, borderRadius: BorderRadius.circular(16), padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6), onChanged: (v) => setState(() => _q = v.trim().toLowerCase()))),
            const SizedBox(width: 10),
            Prek(onTap: _biznesi, etiketa: 'Të dhënat në faturë', child: Container(width: 52, height: 52, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)), child: const Icon(CupertinoIcons.slider_horizontal_3, size: 22))),
          ])),
      Expanded(
          child: lista([
        for (final f in l)
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Prek(
                  onTap: () => Navigator.push(context, faqe<void>(EkraniFatura(f, merr: (t) => g.faturaPronarit(f.nr, t)))),
                  child: Karta(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Expanded(child: Text(f.klienti, maxLines: 1, overflow: TextOverflow.ellipsis, style: shkrim(m: 19, w: t7))), Text(euro(f.totali), style: titull(22))]),
                    Text('${f.vetura}, ${dita(f.data)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: shkrim(m: 16, c: N.hiri)),
                    const SizedBox(height: 12),
                    Row(children: [Expanded(child: Text('Nr. ${f.nr}', style: shkrim(m: 16, w: t6))), ShenjaFatures(f.nenshkruar)]),
                  ])))),
      ], _q.isEmpty ? 'Fatura e parë del këtu kur ta dorëzoni një veturë.' : "S'u gjet asnjë faturë.")),
    ]);
  }
}

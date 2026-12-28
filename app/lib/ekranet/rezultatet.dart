import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../gjendja.dart';
import '../pamja.dart';
import 'formulari.dart';
import 'kerko.dart';
import 'zbulo.dart';

class EkraniRezultatet extends StatefulWidget {
  const EkraniRezultatet(this.f, {super.key});
  final Filtrat f;
  @override
  State<EkraniRezultatet> createState() => _EkraniRezultatetState();
}

class _EkraniRezultatetState extends State<EkraniRezultatet> {
  late Filtrat f = widget.f.kopje();
  final _s = ScrollController();
  final List<Vetura> _l = [];
  final Set<String> _kemi = {};
  List<Vetura> _afer = [];
  List<String> _hequr = [];
  int _faqja = 0, _faqet = 1, _sa = 0, _brezi = 0;
  bool _sakte = true, _pret = false, _rezerve = false;
  String? _gabim;

  @override
  void initState() {
    super.initState();
    _s.addListener(() {
      if (_s.position.extentAfter < 900) _merr();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _merr());
  }

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  void _nga(Filtrat x) {
    setState(() {
      f = x;
      _brezi++;
      _l.clear();
      _kemi.clear();
      _afer = [];
      _faqja = 0;
      _faqet = 1;
      _pret = false;
      _gabim = null;
    });
    if (_s.hasClients) _s.jumpTo(0);
    _merr();
  }

  Future<void> _merr() async {
    if (_pret || _faqja >= _faqet || !mounted) return;
    final brezi = _brezi, g = Me.lexo(context);
    setState(() {
      _pret = true;
      _gabim = null;
    });
    try {
      final j = await g.api.thirr('/veturat', pyetja: {...f.v, if (_faqja > 0) 'faqja': '${_faqja + 1}'});
      if (!mounted || brezi != _brezi) return;
      final ri = [for (final v in j['veturat'] as List) Vetura(v as Harta)];
      setState(() {
        _faqja++;
        _faqet = j['faqet'] as int;
        _sa = j['sa'] as int;
        _sakte = j['sakte'] == true;
        _rezerve = j['rezerve'] == true;
        _l.addAll(ri.where((v) => _kemi.add(v.celesi)));
        _afer = [for (final v in j['afer'] as List? ?? []) Vetura(v as Harta)];
        _hequr = [for (final h in j['hequr'] as List? ?? []) '$h'];
      });
      if (_faqja == 1) g.eShikova(f, ri);
    } on ApiGabim catch (e) {
      if (mounted && brezi == _brezi) setState(() => _gabim = e.teksti);
    } finally {
      if (mounted && brezi == _brezi) setState(() => _pret = false);
    }
  }

  Future<void> _filtrat() async {
    final x = await Navigator.push(context, CupertinoPageRoute<Filtrat>(fullscreenDialog: true, builder: (_) => EkraniKerko(nga: f)));
    if (x != null) _nga(x);
  }

  @override
  Widget build(BuildContext context) {
    final g = Me.of(context), cipat = f.cipat(g), bosh = _faqja > 0 && _l.isEmpty;
    return FaqeMePrapa(
      djathtas: Rrethi(CupertinoIcons.slider_horizontal_3, 'Ndrysho filtrat', _filtrat),
      child: CustomScrollView(controller: _s, slivers: [
        SliverToBoxAdapter(
            child: Padding(
                padding: EdgeInsets.only(top: FaqeMePrapa.lart(context) - 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  TitullFaqe(f.titulli(g), kthehu: false),
                  if (_faqja > 0 && !bosh) Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 0), child: Text(_sakte ? (_sa == 1 ? '1 veturë' : '${numri(_sa)} vetura') : 'Mbi ${numri(_sa)} shpallje', style: shkrim(c: N.teksti))),
                  if (cipat.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: RreshtCipash([
                          for (final (k, t) in cipat)
                            Cip(t, true, () {
                              final x = f.kopje()..[k] = '';
                              if (k == 'marka') x['modeli'] = '';
                              _nga(x);
                            }, mbyll: true),
                        ])),
                  const SizedBox(height: 16),
                  if (cipat.isNotEmpty && _faqja > 0)
                    Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Karta(
                            pad: const EdgeInsets.fromLTRB(18, 13, 14, 13),
                            child: Row(children: [
                              Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Ruaje këtë kërkim', style: shkrim(w: t7)),
                                Text(g.njoftimet == null || g.njoftimet == 'ndaluar' ? 'E sheh te Ruajtura kur dalin të reja' : 'Ju njoftojmë kur dalin të reja', style: shkrim(m: 15, c: N.hiri)),
                              ])),
                              Celesi(g.kerkimIRuajtur(f), (_) => g.ndrroKerkimin(f, _l), etiketa: 'Ruaje këtë kërkim'),
                            ]))),
                  if (_rezerve) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Karta(ngjyra: N.amberC, pad: const EdgeInsets.all(14), child: Text('Kërkimi i plotë nuk po përgjigjet tani. Këto janë vetëm disa nga veturat.', style: shkrim(m: 16, c: N.amberT)))),
                ]))),
        if (bosh && _gabim == null) SliverToBoxAdapter(child: _Bosh(f.pershkrimi(g), _hequr, _afer.isNotEmpty)),
        SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.separated(
                itemCount: bosh ? _afer.length : _l.length, separatorBuilder: (_, __) => const SizedBox(height: 14), itemBuilder: (_, i) => KartaVeture((bosh ? _afer : _l)[i], emadhe: true))),
        SliverToBoxAdapter(
            child: Column(children: [
          if (_gabim != null) Problemi(_gabim!, _merr) else if (_pret) Prit(teksti: _faqja == 0 ? 'Po kërkojmë në Kore…' : null),
          SizedBox(height: 40 + MediaQuery.paddingOf(context).bottom),
        ])),
      ]),
    );
  }
}

class _Bosh extends StatelessWidget {
  const _Bosh(this.kerkimi, this.hequr, this.kaAfer);
  final String kerkimi;
  final List<String> hequr;
  final bool kaAfer;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Karta(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text("Fiks kësi veture s'ka tani", style: titull(22)),
          const SizedBox(height: 8),
          Text('Na e lini numrin dhe e gjejmë ne në Kore.${kaAfer ? '\nPoshtë janë më të afërtat, pa i llogaritur: ${hequr.join(', ')}.' : ''}', style: shkrim(c: N.teksti)),
          const SizedBox(height: 16),
          Butoni('Ma gjeni ju', () => hapFormularin(context, mesazhi: kerkimi.isEmpty ? '' : 'Po kërkoj: $kerkimi')),
        ])),
      );
}

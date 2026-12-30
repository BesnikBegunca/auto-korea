import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../gjendja.dart';
import '../pamja.dart';
import 'fatura.dart';
import 'raporti.dart';
import 'vetura.dart';

class EkraniPorosia extends StatelessWidget {
  const EkraniPorosia({super.key});
  @override
  Widget build(BuildContext context) {
    final g = Me.of(context);
    return g.porosia == null ? const _ShkruajKodin() : _Ndjekja(g, g.porosia!);
  }
}

class _ShkruajKodin extends StatefulWidget {
  const _ShkruajKodin();
  @override
  State<_ShkruajKodin> createState() => _ShkruajKodinState();
}

class _ShkruajKodinState extends State<_ShkruajKodin> {
  final _k = TextEditingController();
  bool _pret = false;
  String? _gabim;
  @override
  void dispose() {
    _k.dispose();
    super.dispose();
  }

  Future<void> _hap() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _pret = true;
      _gabim = null;
    });
    try {
      await Me.lexo(context).ndiqPorosine(_k.text);
    } on ApiGabim catch (e) {
      if (mounted) setState(() => _gabim = e.teksti);
    } finally {
      if (mounted) setState(() => _pret = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 14, 0, 130), children: [
        const TitullFaqe('Porosia', kthehu: false),
        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), child: Text('Ndiqeni veturën prej Koresë deri në Prishtinë. Kodin e merrni kur nënshkruhet kontrata.', style: shkrim(c: N.teksti))),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Karta(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Fusha('Kodi i porosisë', _k, hint: '8 shenja', shkronjat: TextCapitalization.characters, gabim: _gabim, onSubmit: (_) => _hap(), max: 12),
              const SizedBox(height: 16),
              Butoni('Shiko porosinë', _hap, pret: _pret),
            ]))),
        const SizedBox(height: 14),
        Center(
            child: Prek(
                onTap: () => hapLidhjen(context, Me.lexo(context).wa('Përshëndetje, nuk e kam kodin e porosisë.')),
                child: Padding(padding: const EdgeInsets.all(12), child: Text("S'e keni kodin? Na shkruani", style: shkrim(w: t6))))),
      ]);
}

class _Ndjekja extends StatelessWidget {
  const _Ndjekja(this.g, this.p);
  final Gjendja g;
  final Harta p;
  @override
  Widget build(BuildContext context) {
    final h = (p['hapi'] as int? ?? 0).clamp(0, g.hapat.length - 1), datat = p['datat'] as Map? ?? {}, arrin = DateTime.tryParse('${p['arrin'] ?? ''}');
    final fund = h == g.hapat.length - 1, fotot = [for (final f in p['fotot'] as List? ?? []) '$f'], id = p['vetura_id'] as int?;
    final dite = arrin?.difference(DateTime.now()).inDays;
    return RefreshIndicator(
      color: N.ink,
      edgeOffset: MediaQuery.paddingOf(context).top,
      onRefresh: g.rifreskoPorosine,
      child: ListView(padding: const EdgeInsets.only(bottom: 130), children: [
        Container(
            decoration: const BoxDecoration(color: N.ink, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 18, 20, 26),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text(g.hapat[h], style: titull(33, c: Colors.white))),
              if (!fund && arrin != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Arrin në Prishtinë rreth ${dita('${p['arrin']}')}${dite != null && dite > 1 ? ', edhe $dite ditë' : ''}', style: shkrim(c: N.vija2))),
              if ('${p['kopertina'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 20), child: ClipRRect(borderRadius: BorderRadius.circular(22), child: SizedBox(height: 206, child: Foto('${p['kopertina']}', gjeresia: 1000, pershkrimi: '${p['vetura']}')))),
              const SizedBox(height: 14),
              Row(children: [Expanded(child: Text('${p['vetura']}', style: shkrim(w: t7, c: Colors.white))), if (p['cmimi'] != null) Text(euro(p['cmimi'] as int), style: shkrim(c: N.vija2))]),
            ])),
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Karta(
                pad: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                child: Column(children: [
                  for (final (i, t) in g.hapat.indexed)
                    IntrinsicHeight(
                        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Column(children: [
                        Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(color: i < h || (fund && i == h) ? N.ink : (i == h ? N.amber : N.vija), shape: BoxShape.circle, boxShadow: i == h && !fund ? const [BoxShadow(color: N.amberC, spreadRadius: 6)] : null),
                            child: i < h || (fund && i == h) ? const Icon(CupertinoIcons.checkmark_alt, size: 18, color: Colors.white) : (i == h ? const Icon(CupertinoIcons.location_fill, size: 15) : null)),
                        if (i < g.hapat.length - 1) Expanded(child: Container(width: 3, color: i < h ? N.ink : N.vija)),
                      ]),
                      const SizedBox(width: 16),
                      Expanded(
                          child: Padding(
                              padding: EdgeInsets.only(top: 3, bottom: i < g.hapat.length - 1 ? 24 : 0),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(t, style: shkrim(w: t7, c: i > h ? N.hiri : N.ink)),
                                if (datat['$i'] != null) Text(dita('${datat['$i']}'), style: shkrim(m: 16, c: N.hiri)),
                              ]))),
                    ])),
                ]))),
        if ('${p['shenimi'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Karta(ngjyra: N.amberC, child: Text('${p['shenimi']}', style: shkrim(c: N.amberT)))),
        if (fotot.isNotEmpty) ...[
          Padding(padding: const EdgeInsets.fromLTRB(20, 26, 20, 12), child: Text('Fotot para nisjes', style: titull(24))),
          SizedBox(
              height: 130,
              child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: fotot.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => Prek(onTap: () => Navigator.push(context, faqe<int>(EkraniPlote(fotot, i, '${p['vetura']}'))), etiketa: 'Hape foton ${i + 1}', child: ClipRRect(borderRadius: BorderRadius.circular(18), child: SizedBox(width: 172, child: Foto(fotot[i], gjeresia: 600)))))),
        ],
        const SizedBox(height: 16),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              if (p['fatura'] is Harta) ...[KartaFatures(Fatura(p['fatura'] as Harta), () => Navigator.push(context, faqe<void>(EkraniFatura(Fatura(p['fatura'] as Harta), merr: g.faturaIme)))), const SizedBox(height: 10)],
              if (id != null) ...[Butoni('Raporti teknik', () => _raporti(context, id), ikona: CupertinoIcons.doc_text, ngjyra: Colors.white), const SizedBox(height: 10)],
              Butoni('Pyet Egzonin', () => hapLidhjen(context, g.wa('Përshëndetje, kam një pyetje për porosinë ${p['kodi']} (${p['vetura']}).')), ikona: CupertinoIcons.chat_bubble),
              if (!fund) Padding(padding: const EdgeInsets.fromLTRB(6, 16, 6, 0), child: Text('E sheh edhe pa e hapur aplikacionin: mbaje shtypur ekranin e kyçur, Customize, dhe shtoje widget-in Auto Korea.', textAlign: TextAlign.center, style: shkrim(m: 15, c: N.hiri))),
              const SizedBox(height: 6),
              Prek(onTap: g.hiqPorosine, child: Padding(padding: const EdgeInsets.all(14), child: Text('Ndiq një porosi tjetër', style: shkrim(m: 16, w: t6, c: N.hiri)))),
            ])),
      ]),
    );
  }

  Future<void> _raporti(BuildContext c, int id) async {
    try {
      final r = await Future.wait([g.api.thirr('/vetura/$id'), g.api.thirr('/raporti/$id')]);
      if (c.mounted) Navigator.push(c, faqe(EkraniRaporti(Vetura(r[0]['vetura'] as Harta), r[1]['raporti'] as Harta)));
    } on ApiGabim catch (e) {
      if (c.mounted) njofto(c, e.teksti);
    }
  }
}

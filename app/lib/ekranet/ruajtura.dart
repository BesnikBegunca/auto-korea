import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../gjendja.dart';
import '../main.dart';
import '../pamja.dart';
import 'rezultatet.dart';
import 'vetura.dart';

class EkraniRuajtura extends StatelessWidget {
  const EkraniRuajtura({super.key});
  @override
  Widget build(BuildContext context) {
    final g = Me.of(context);
    return RefreshIndicator(
      color: N.ink,
      edgeOffset: MediaQuery.paddingOf(context).top,
      onRefresh: () => Future.wait([g.kontrolloCmimet(), g.kontrolloKerkimet()]),
      child: ListView(padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 14, 0, 130), children: [
        const TitullFaqe('Të ruajturat', kthehu: false),
        const SizedBox(height: 20),
        if (g.ruajtura.isEmpty)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Karta(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Ende asnjë veturë', style: shkrim(m: 19, w: t7)),
                const SizedBox(height: 4),
                Text('Prekni zemrën te një veturë. Këtu e shihni nëse i bie çmimi.', style: shkrim(c: N.teksti)),
                const SizedBox(height: 16),
                Butoni('Kërko vetura', () => KornizaState.of(context)?.kerko(), ikona: CupertinoIcons.search),
              ]))),
        for (final r in g.ruajtura)
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Dismissible(
                  key: ValueKey(r['celesi']),
                  direction: DismissDirection.endToStart,
                  background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 26), decoration: BoxDecoration(color: N.kuqC, borderRadius: BorderRadius.circular(22)), child: const Icon(CupertinoIcons.trash, color: N.kuq)),
                  onDismissed: (_) => g.ndrroRuajtjen(Vetura(r['vetura'] as Harta)),
                  child: _Rreshti(r, g))),
        if (g.kerkimet.isNotEmpty) ...[
          Padding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 12), child: Text('Kërkimet', style: titull(24))),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Karta(
                  pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                  child: Column(children: [
                    for (final (i, k) in g.kerkimet.indexed) _kerkimi(context, g, i, k),
                  ]))),
          Padding(padding: const EdgeInsets.fromLTRB(34, 12, 34, 0), child: Text(g.njoftohet ? 'Ju njoftojmë kur dalin vetura të reja ose kur bie çmimi.' : 'Kur e hapni aplikacionin, kontrollojmë nëse kanë dalë vetura të reja.', style: shkrim(m: 15, c: N.hiri))),
        ],
      ]),
    );
  }

  Widget _kerkimi(BuildContext context, Gjendja g, int i, Harta k) {
    final f = Filtrat({for (final e in (k['f'] as Map).entries) '${e.key}': '${e.value}'}), reja = k['reja'] as int? ?? 0;
    final tj = f.cipat(g).where((c) => c.$1 != 'marka' && c.$1 != 'modeli').map((c) => c.$2).join(', ');
    return Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: N.vija))),
        child: Row(children: [
          Expanded(
              child: Prek(
                  onTap: () => Navigator.push(context, faqe(EkraniRezultatet(f))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(f.titulli(g), style: shkrim(w: t7)),
                    if (tj.isNotEmpty) Text(tj, style: shkrim(m: 15, c: N.hiri)),
                    if (reja > 0) Padding(padding: const EdgeInsets.only(top: 6), child: Shenja(reja == 1 ? '1 e re' : '$reja të reja', N.amberC, N.amberT)),
                  ]))),
          Celesi(k['ndezur'] == true, (_) => g.ndrroNjoftimin(k), etiketa: 'Kontrollo për të reja: ${f.titulli(g)}'),
        ]));
  }
}

class _Rreshti extends StatelessWidget {
  const _Rreshti(this.r, this.g);
  final Harta r;
  final Gjendja g;
  @override
  Widget build(BuildContext context) {
    final v = Vetura(r['vetura'] as Harta), u = g.ulja(r);
    return Prek(
        onTap: () {
          if (r['pare'] == false) g.iPashe();
          Navigator.push(context, faqe(EkraniVetura(v)));
        },
        child: Karta(
            pad: const EdgeInsets.all(10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(width: 128, height: 104, child: Foto(v.foto, gjeresia: 400))),
              const SizedBox(width: 14),
              Expanded(
                  child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(v.emri, maxLines: 2, overflow: TextOverflow.ellipsis, style: shkrim(w: t7, h: 1.25)),
                        Text('${v.viti}, ${numri(v.km)} km', style: shkrim(m: 15, c: N.hiri)),
                        const SizedBox(height: 6),
                        Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          Text(euro(v.cmimi), style: titull(21)),
                          if (v.statusi == 'shitur') const Shenja('E shitur', N.ink, Colors.white) else if (u > 0) Shenja('Ra ${euro(u)}', N.gjelbC, N.gjelb) else if (u < 0) Shenja('U rrit ${euro(-u)}', N.amberC, N.amberT),
                        ]),
                      ]))),
            ])));
  }
}

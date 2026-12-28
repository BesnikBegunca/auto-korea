import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../gjendja.dart';
import '../main.dart';
import '../pamja.dart';
import 'rezultatet.dart';
import 'vetura.dart';

class EkraniZbulo extends StatelessWidget {
  const EkraniZbulo({super.key});
  @override
  Widget build(BuildContext context) {
    final g = Me.of(context), l = g.zgjedhura, k = KornizaState.of(context);
    const markat = ['BMW', 'Mercedes-Benz', 'Audi', 'Volkswagen', 'Porsche', 'Volvo', 'Land Rover', 'Toyota', 'Hyundai', 'Kia'];
    return RefreshIndicator(
      onRefresh: g.rifresko,
      color: N.ink,
      edgeOffset: MediaQuery.paddingOf(context).top,
      child: ListView(padding: const EdgeInsets.only(bottom: 130), children: [
        Container(
          decoration: const BoxDecoration(color: N.ink, borderRadius: BorderRadius.vertical(bottom: Radius.circular(32))),
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 6, bottom: 26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  const Expanded(child: Text('AUTO KOREA', style: TextStyle(fontFamily: 'ArchivoLogo', fontWeight: FontWeight.w800, fontSize: 19, color: Colors.white))),
                  Prek(
                      onTap: () => k?.shko(1),
                      etiketa: g.kaTeReja ? 'Njoftimet, ka të reja' : 'Njoftimet',
                      child: Container(
                          width: 46,
                          height: 46,
                          decoration: const BoxDecoration(color: N.ink2, shape: BoxShape.circle),
                          child: Stack(alignment: Alignment.center, children: [
                            const Icon(CupertinoIcons.bell, size: 22, color: Colors.white),
                            if (g.kaTeReja) Positioned(right: 11, top: 10, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: N.amber, shape: BoxShape.circle, border: Border.all(color: N.ink2, width: 2)))),
                          ]))),
                ])),
            ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Colors.white, Colors.transparent], stops: [0, .78, 1]).createShader(r),
              child: Image.asset('assets/hero.jpg', height: 200, width: double.infinity, fit: BoxFit.cover, alignment: const Alignment(0, .5), semanticLabel: 'Porsche Macan GTS e bardhë'),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 18), child: Text('Çfarë veture po kërkon?', style: titull(32, c: Colors.white))),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Prek(
                    onTap: k?.kerko,
                    etiketa: 'Kërko sipas markës, modelit dhe çmimit',
                    child: Container(
                        height: 58,
                        padding: const EdgeInsets.only(left: 18, right: 8),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                        child: Row(children: [
                          const Icon(CupertinoIcons.search, size: 22),
                          const SizedBox(width: 12),
                          Expanded(child: Text('Marka, modeli, çmimi', maxLines: 1, overflow: TextOverflow.ellipsis, style: shkrim(c: N.hiri))),
                          Container(width: 42, height: 42, decoration: BoxDecoration(color: N.amber, borderRadius: BorderRadius.circular(13)), child: const Icon(CupertinoIcons.slider_horizontal_3, size: 21)),
                        ])))),
          ]),
        ),
        const SizedBox(height: 18),
        RreshtCipash([
          for (final m in markat) Cip(m, false, () => Navigator.push(context, faqe(EkraniRezultatet(Filtrat({'marka': m}))))),
        ]),
        if (g.porosia != null) Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: _PorosiaEShkurter(g, () => k?.shko(2))),
        Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Row(children: [
              Expanded(child: Text('Të zgjedhura', style: titull(24))),
              Prek(onTap: () => Navigator.push(context, faqe(EkraniRezultatet(Filtrat()))), child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text('Të gjitha', style: shkrim(w: t6)))),
            ])),
        if (l.isEmpty)
          g.gabimi != null ? Problemi(g.gabimi!.teksti, g.rifresko) : const Prit()
        else
          SizedBox(
              height: 298 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.12),
              child: ListView.separated(
                  scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20), itemCount: l.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: 296, child: KartaVeture(l[i], lartesia: 182)))),
      ]),
    );
  }
}

class _PorosiaEShkurter extends StatelessWidget {
  const _PorosiaEShkurter(this.g, this.onTap);
  final Gjendja g;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = g.porosia!, h = p['hapi'] as int? ?? 0;
    // Korea 0, deti 1, Durrësi 2, Prishtina 4
    final pozita = const [0, 0, 1, 2, 4][h.clamp(0, 4)];
    return Prek(
        onTap: onTap,
        child: Karta(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(g.hapat[h.clamp(0, g.hapat.length - 1)], maxLines: 1, overflow: TextOverflow.ellipsis, style: shkrim(w: t7))), Text('Shiko', style: shkrim(m: 15, c: N.hiri))]),
          const SizedBox(height: 12),
          ExcludeSemantics(child: SizedBox(height: 20, child: CustomPaint(size: const Size(double.infinity, 20), painter: _Rruga(pozita / 4)))),
          const SizedBox(height: 6),
          Row(children: [for (final (t, a) in [('Korea', TextAlign.left), ('Durrës', TextAlign.center), ('Prishtinë', TextAlign.right)]) Expanded(child: Text(t, textAlign: a, style: shkrim(m: 15, c: N.teksti)))]),
        ])));
  }
}

class _Rruga extends CustomPainter {
  _Rruga(this.t);
  final double t;
  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2, x = 9 + (s.width - 18) * t;
    Paint p(Color k) => Paint()..color = k;
    c.drawRect(Rect.fromLTRB(6, y - 2, s.width - 6, y + 2), p(N.vija));
    c.drawRect(Rect.fromLTRB(6, y - 2, x, y + 2), p(N.ink));
    for (final q in [0.0, .5, 1.0]) c.drawCircle(Offset(6 + (s.width - 12) * q, y), 6, p(q <= t ? N.ink : N.vija2));
    c.drawCircle(Offset(x, y), 10, p(N.amberC));
    c.drawCircle(Offset(x, y), 6.5, p(N.amber));
  }

  @override
  bool shouldRepaint(_Rruga o) => o.t != t;
}

class KartaVeture extends StatelessWidget {
  const KartaVeture(this.v, {super.key, this.lartesia = 226, this.emadhe = false});
  final Vetura v;
  final double lartesia;
  final bool emadhe;
  @override
  Widget build(BuildContext context) => Prek(
        onTap: () => Navigator.push(context, faqe(EkraniVetura(v))),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(emadhe ? 26 : 24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Stack(children: [
              SizedBox(height: lartesia, child: Foto(v.foto, gjeresia: 800, pershkrimi: v.emri)),
              if (emadhe) Positioned(top: 12, right: 12, child: Zemra(v)),
              if (v.statusi == 'rezervuar') const Positioned(top: 14, left: 14, child: Shenja('E rezervuar', N.ink, Colors.white)),
            ]),
            Padding(
              padding: EdgeInsets.fromLTRB(emadhe ? 18 : 16, 14, emadhe ? 18 : 16, emadhe ? 18 : 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(v.emri, maxLines: emadhe ? 2 : 1, overflow: TextOverflow.ellipsis, style: shkrim(m: emadhe ? 18 : 17, w: t7)),
                const SizedBox(height: 2),
                Text(v.rreshti, maxLines: 1, overflow: TextOverflow.ellipsis, style: shkrim(m: 15.5, c: N.hiri)),
                const SizedBox(height: 8),
                Row(children: [Expanded(child: Text(euro(v.cmimi), style: titull(emadhe ? 26 : 24))), if (emadhe && v.aksident != null) Shenja.aksident(v.aksident!)]),
              ]),
            ),
          ]),
        ),
      );
}

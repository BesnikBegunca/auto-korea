import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../gjendja.dart';
import '../pamja.dart';
import 'rezultatet.dart';

class EkraniKerko extends StatefulWidget {
  const EkraniKerko({super.key, this.nga});

  /// Kur hapet nga rezultatet, i kthen filtrat e rinj atje.
  final Filtrat? nga;
  @override
  State<EkraniKerko> createState() => _EkraniKerkoState();
}

class _EkraniKerkoState extends State<EkraniKerko> {
  static const _cmimet = [5000, 6000, 8000, 10000, 12000, 15000, 18000, 20000, 25000, 30000, 35000, 40000, 50000, 60000, 80000, 100000];
  static const _km = [10000, 20000, 30000, 50000, 75000, 100000, 125000, 150000, 200000];
  final int _vitiMax = DateTime.now().year;
  late Filtrat f = widget.nga?.kopje() ?? Filtrat();

  Widget _lab(String t, [String? v]) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [Expanded(child: Text(t, style: shkrim(w: t7))), if (v != null) Text(v, style: shkrim(c: N.teksti))]));

  /// Rrëshqitës me hapa; në skajin "pa limit" filtri hiqet.
  Widget _rreshqit(String emri, String celesi, List<int> l, {required bool pakufiNeFund, required String Function(int) teksti, required String pa}) {
    final v = int.tryParse(f[celesi]);
    final n = l.length;
    final i = v == null ? (pakufiNeFund ? n : 0) : (pakufiNeFund ? l.indexWhere((x) => x >= v) : l.indexOf(v) + 1);
    return Column(children: [
      _lab(emri, v == null ? pa : teksti(v)),
      Semantics(
          label: emri,
          child: Slider(
              value: i.clamp(0, n).toDouble(),
              max: n.toDouble(),
              divisions: n,
              semanticFormatterCallback: (_) => v == null ? pa : teksti(v),
              onChanged: (x) => setState(() {
                    final k = x.round();
                    f[celesi] = pakufiNeFund ? (k == n ? '' : '${l[k]}') : (k == 0 ? '' : '${l[k - 1]}');
                  }))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final g = Me.of(context), modelet = g.modelet(f['marka']);
    const vija = Padding(padding: EdgeInsets.only(top: 14, bottom: 16), child: Divider(height: 1, color: N.vija));
    return Scaffold(
      body: Column(children: [
        SafeArea(
            bottom: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(children: [
                  Rrethi(CupertinoIcons.xmark, 'Mbyll', () => Navigator.pop(context), m: 20),
                  Expanded(child: Text('Kërko', textAlign: TextAlign.center, style: titull(22))),
                  Prek(onTap: () => setState(() => f = Filtrat()), child: SizedBox(width: 56, height: 46, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text('Pastro', style: shkrim(w: t6))))),
                ]))),
        Expanded(
            child: ListView(padding: const EdgeInsets.only(top: 6, bottom: 24), children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: _lab('Marka')),
          if (g.markat.isEmpty)
            g.gabimi != null ? Problemi(g.gabimi!.teksti, g.rifresko) : const Prit()
          else
            RreshtCipash([
              Cip('Të gjitha', f['marka'].isEmpty, () => setState(() => f..['marka'] = ''..['modeli'] = '')),
              for (final m in g.markat) Cip('${m['emri']}', f['marka'] == m['id'], () => setState(() => f..['marka'] = '${m['id']}'..['modeli'] = '')),
            ]),
          if (modelet.isNotEmpty) ...[
            const SizedBox(height: 22),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: _lab('Modeli')),
            RreshtCipash([
              Cip('Të gjitha', f['modeli'].isEmpty, () => setState(() => f['modeli'] = '')),
              for (final m in modelet) Cip('${m['emri']}', f['modeli'] == m['id'], () => setState(() => f['modeli'] = '${m['id']}')),
            ]),
          ],
          const SizedBox(height: 22),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: _lab('Karburanti')),
          RreshtCipash([
            Cip('Të gjitha', f['karburanti'].isEmpty, () => setState(() => f['karburanti'] = '')),
            for (final k in g.ballina?['karburantet'] as List? ?? const ['Dizel', 'Benzinë', 'Hibrid', 'Elektrik']) Cip('$k', f['karburanti'] == k, () => setState(() => f['karburanti'] = '$k')),
          ]),
          const SizedBox(height: 26),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Karta(
                  pad: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                  child: Column(children: [
                    _rreshqit('Çmimi', 'cmimi', _cmimet, pakufiNeFund: true, teksti: (v) => 'deri ${euro(v)}', pa: 'Pa limit'),
                    vija,
                    _rreshqit('Viti', 'viti', [for (var y = 2015; y <= _vitiMax; y++) y], pakufiNeFund: false, teksti: (v) => 'nga $v', pa: 'Çdo vit'),
                    vija,
                    _rreshqit('Kilometrat', 'km', _km, pakufiNeFund: true, teksti: (v) => 'deri ${numri(v)} km', pa: 'Pa limit'),
                  ]))),
        ])),
        SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 16),
            child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Butoni(f['marka'].isEmpty ? 'Shiko veturat' : 'Shiko ${f.titulli(g)}', () {
                  if (widget.nga != null) return Navigator.pop(context, f);
                  Navigator.pushReplacement(context, faqe<void>(EkraniRezultatet(f)));
                }, ikona: CupertinoIcons.search))),
      ]),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../main.dart';
import '../pamja.dart';
import 'admin.dart';

class EkraniUne extends StatelessWidget {
  const EkraniUne({super.key});
  @override
  Widget build(BuildContext context) {
    final g = Me.of(context), k = KornizaState.of(context), c = g.cilesimet;
    Widget grupi(List<(IconData, String, String, VoidCallback)> l) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Karta(
            pad: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(children: [
              for (final (i, (ik, t, x, f)) in l.indexed)
                Prek(
                    onTap: f,
                    child: Container(
                        constraints: const BoxConstraints(minHeight: 60),
                        decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: N.vija))),
                        child: Row(children: [
                          Icon(ik, size: 22),
                          const SizedBox(width: 14),
                          Text(t, style: shkrim(w: t6)),
                          const SizedBox(width: 12),
                          Expanded(child: Text(x, textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis, style: shkrim(m: 16, c: N.hiri))),
                          const SizedBox(width: 8),
                          const Icon(CupertinoIcons.chevron_right, size: 18),
                        ]))),
            ])));
    void hap(String u) => hapLidhjen(context, Uri.parse(u));
    return ListView(padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top + 14, 0, 130), children: [
      const TitullFaqe('Unë', kthehu: false),
      Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Karta(
              ngjyra: N.ink,
              r: 26,
              pad: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Egzon Sahiti', style: shkrim(m: 20, w: t7, c: Colors.white)),
                Text('Ju ndihmon nga zgjedhja deri te çelësat', style: shkrim(c: N.vija2)),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(child: Butoni('Thirr', () => hap('tel:${g.telefoni.replaceAll(RegExp(r'[^\d+]'), '')}'), ikona: CupertinoIcons.phone, h: 52)),
                  const SizedBox(width: 10),
                  Expanded(child: Butoni('WhatsApp', () => hapLidhjen(context, g.wa('Përshëndetje, po ju shkruaj nga aplikacioni Auto Korea.')), ikona: CupertinoIcons.chat_bubble, h: 52, ngjyra: N.ink2, ngjyraT: Colors.white)),
                ]),
              ]))),
      grupi([
        (CupertinoIcons.cube_box, 'Porosia ime', g.porosia == null ? 'Shto kodin' : g.hapat[(g.porosia!['hapi'] as int).clamp(0, 4)], () => k?.shko(2)),
        (CupertinoIcons.heart, 'Të ruajturat', '${g.ruajtura.length}', () => k?.shko(1)),
        if (g.njoftimet != null) (CupertinoIcons.bell, 'Njoftimet', g.njoftohet ? 'Ndezur' : 'Fikur', g.ndrroNjoftimet),
      ]),
      grupi([
        (CupertinoIcons.checkmark_shield, 'Garancioni', '2.000 km ose 30 ditë', () => hap('${Api.baza}/garancioni')),
        (CupertinoIcons.photo, 'Të dorëzuara', '${c['dorezuar'] ?? 700}+', () => hap('${Api.baza}/te-dorezuara')),
        (CupertinoIcons.location, 'Na vizitoni', 'Bardhosh', () => hap('${c['harta'] ?? 'https://maps.google.com/?q=Prishtine+Bardhosh+Aga+Auto+Center'}')),
        (CupertinoIcons.camera, 'Instagram', '', () => hap('https://www.instagram.com/${c['instagram'] ?? 'autokorea_egzonsahiti'}')),
        (CupertinoIcons.lock, 'Privatësia', '', () => hap('${Api.baza}/privatesia')),
      ]),
      grupi([(CupertinoIcons.briefcase, g.token == null ? 'Hyrja për Egzonin' : 'Paneli i Egzonit', '', () => Navigator.push(context, faqe(const EkraniAdmin())))]),
      Padding(
          padding: const EdgeInsets.fromLTRB(34, 20, 34, 0),
          child: Text('${g.ballina?['demo'] == false ? '' : 'Version prove, i përgatitur si propozim. '}Ndërtuar nga Besnik Begunca.', textAlign: TextAlign.center, style: shkrim(m: 14.5, c: N.hiri))),
    ]);
  }
}

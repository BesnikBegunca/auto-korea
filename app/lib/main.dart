import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api.dart';
import 'ekranet/admin.dart';
import 'ekranet/kerko.dart';
import 'ekranet/porosia.dart';
import 'ekranet/ruajtura.dart';
import 'ekranet/une.dart';
import 'ekranet/vetura.dart';
import 'ekranet/zbulo.dart';
import 'gjendja.dart';
import 'pamja.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final g = await Gjendja.hap(Api());
  runApp(Aplikacioni(g));
  WidgetsBinding.instance.addPostFrameCallback((_) => g.lidhNjoftimet((p) => hapNjoftimin(g, p)));
  g.rifresko();
}

final _navigatori = GlobalKey<NavigatorState>();
final _korniza = GlobalKey<KornizaState>();

/// Prekja e një njoftimi të çon te vendi i vet.
void hapNjoftimin(Gjendja g, Harta p) {
  final n = _navigatori.currentState;
  if (n == null) return;
  n.popUntil((r) => r.isFirst);
  switch (p['lloji']) {
    case 'kerkesa':
      n.push(faqe<void>(const EkraniAdmin()));
    case 'vetura' when p['id'] is int:
      final id = p['id'] as int;
      final e = g.ruajtura.map((r) => Vetura(r['vetura'] as Harta)).where((v) => v.id == id).firstOrNull;
      n.push(faqe<void>(EkraniVetura(e ?? Vetura({'id': id, 'emri': 'Vetura'}))));
    case 'porosia':
      _korniza.currentState?.shko(2);
      g.rifreskoPorosine();
    default:
      _korniza.currentState?.shko(1);
      g.kontrolloKerkimet();
  }
}

class Aplikacioni extends StatelessWidget {
  const Aplikacioni(this.g, {super.key, this.fillimi});
  final Gjendja g;
  final Widget? fillimi;
  @override
  Widget build(BuildContext context) => Me(
        g: g,
        child: MaterialApp(
          title: 'Auto Korea',
          navigatorKey: _navigatori,
          debugShowCheckedModeBanner: false,
          theme: tema(),
          locale: const Locale('sq'),
          supportedLocales: const [Locale('sq'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: MediaQuery.textScalerOf(c).clamp(maxScaleFactor: 1.3)), child: w!),
          scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: {...PointerDeviceKind.values}),
          home: fillimi ?? (kompjuter ? const EkraniAdmin() : Korniza(key: _korniza)),
        ),
      );
}

class Korniza extends StatefulWidget {
  const Korniza({super.key, this.fillo = 0});
  final int fillo;
  @override
  State<Korniza> createState() => KornizaState();
}

class KornizaState extends State<Korniza> with WidgetsBindingObserver {
  late int _i = widget.fillo;
  DateTime _fundit = DateTime.now();

  static KornizaState? of(BuildContext c) => c.findAncestorStateOfType<KornizaState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed) return;
    if (DateTime.now().difference(_fundit).inMinutes >= 10) {
      _fundit = DateTime.now();
      Me.lexo(context).rifresko();
    } else {
      Me.lexo(context).shikoNjoftimet(); // ndoshta u ndezën te Cilësimet
    }
  }

  void shko(int i) {
    if (i == _i) return;
    HapticFeedback.selectionClick();
    setState(() => _i = i);
  }

  void kerko() => Navigator.of(context).push(CupertinoPageRoute<void>(fullscreenDialog: true, builder: (_) => const EkraniKerko()));

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _i == 0 || (_i == 2 && Me.of(context).porosia != null) ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: Stack(children: [
            IndexedStack(index: _i, children: const [EkraniZbulo(), EkraniRuajtura(), EkraniPorosia(), EkraniUne()]),
            Positioned(left: 16, right: 16, bottom: MediaQuery.paddingOf(context).bottom > 0 ? MediaQuery.paddingOf(context).bottom - 8 : 16, child: _Menyja(_i, shko, kerko)),
          ]),
        ),
      );
}

class _Menyja extends StatelessWidget {
  const _Menyja(this.i, this.shko, this.kerko);
  final int i;
  final ValueChanged<int> shko;
  final VoidCallback kerko;
  static const _l = [
    (CupertinoIcons.car_detailed, 'Zbulo'),
    (CupertinoIcons.heart, 'Ruajtura'),
    (CupertinoIcons.cube_box, 'Porosia'),
    (CupertinoIcons.person, 'Unë'),
  ];
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
        child: Row(children: [
          Expanded(
              child: Xham(
                  r: 32,
                  h: 64,
                  pad: const EdgeInsets.all(4),
                  child: Row(children: [
                    for (var k = 0; k < _l.length; k++)
                      Expanded(
                          child: Prek(
                              onTap: () => shko(k),
                              zgjedhur: k == i,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                decoration: BoxDecoration(color: k == i ? N.ink : N.ink.withAlpha(0), borderRadius: BorderRadius.circular(27)),
                                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Stack(clipBehavior: Clip.none, children: [
                                    Icon(_l[k].$1, size: 23, color: k == i ? Colors.white : N.ink),
                                    if (k == 1 && Me.of(context).kaTeReja) const Positioned(right: -4, top: -2, child: _Pika()),
                                  ]),
                                  const SizedBox(height: 2),
                                  Text(_l[k].$2, style: shkrim(m: 12, w: t6, c: k == i ? Colors.white : N.ink, h: 1.2)),
                                ]),
                              ))),
                  ]))),
          const SizedBox(width: 10),
          Prek(onTap: kerko, etiketa: 'Kërko', child: Xham(r: 32, w: 64, h: 64, child: const Icon(CupertinoIcons.search, size: 26))),
        ]),
      );
}

class _Pika extends StatelessWidget {
  const _Pika();
  @override
  Widget build(BuildContext context) => Container(width: 11, height: 11, decoration: BoxDecoration(color: N.amber, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)));
}

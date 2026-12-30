import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'gjendja.dart';

/// Në kompjuter aplikacioni është paneli i pronarit.
bool get kompjuter => defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS;

class N {
  static const ink = Color(0xFF151619), ink2 = Color(0xFF2A2C31), toka = Color(0xFFF1F2F4), hiri = Color(0xFF565A63), teksti = Color(0xFF44474F), vija = Color(0xFFDDDFE4), vija2 = Color(0xFFC9CCD3);
  static const amber = Color(0xFFFFB547), amberC = Color(0xFFFFE3B3), amberT = Color(0xFF4A3000), gjelb = Color(0xFF14593A), gjelbC = Color(0xFFDDEFE4), kuq = Color(0xFFA3240F), kuqC = Color(0xFFFBE4DE);
}

TextStyle titull(double m, {Color c = N.ink}) => TextStyle(fontFamily: 'Archivo', fontWeight: FontWeight.w700, fontSize: m, height: 1.12, letterSpacing: -m * .012, color: c);
TextStyle shkrim({double m = 17, FontWeight w = FontWeight.w400, Color c = N.ink, double h = 1.35}) => TextStyle(fontFamily: 'Figtree', fontWeight: w, fontSize: m, height: h, color: c);
const t6 = FontWeight.w600, t7 = FontWeight.w700;

ThemeData tema() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Figtree',
      scaffoldBackgroundColor: N.toka,
      colorScheme: ColorScheme.fromSeed(seedColor: N.amber, primary: N.ink, surface: Colors.white),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      cupertinoOverrideTheme: const CupertinoThemeData(primaryColor: N.ink),
      textTheme: TextTheme(bodyMedium: shkrim(), bodyLarge: shkrim()),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: N.ink, selectionColor: N.amberC, selectionHandleColor: N.amber),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: N.amber,
        inactiveTrackColor: N.vija,
        thumbColor: Colors.white,
        overlayShape: SliderComponentShape.noOverlay,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 15, elevation: 3, pressedElevation: 4),
        activeTickMarkColor: Colors.transparent,
        inactiveTickMarkColor: Colors.transparent,
      ),
    );

/// Gjendja e aplikacionit, e lexueshme kudo.
class Me extends InheritedNotifier<Gjendja> {
  const Me({super.key, required Gjendja g, required super.child}) : super(notifier: g);
  static Gjendja of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Me>()!.notifier!;
  static Gjendja lexo(BuildContext c) => c.getInheritedWidgetOfExactType<Me>()!.notifier!;
}

/// Testet e zëvendësojnë këtë, sepse atje nuk ka internet.
ImageProvider Function(String url)? fotoProve;

class Foto extends StatelessWidget {
  const Foto(this.url, {super.key, this.gjeresia = 900, this.fit = BoxFit.cover, this.pozita = Alignment.center, this.kurGabon, this.pershkrimi});
  final String? url;
  final int gjeresia;
  final BoxFit fit;
  final Alignment pozita;
  final VoidCallback? kurGabon;
  final String? pershkrimi;
  @override
  Widget build(BuildContext context) {
    const bosh = ColoredBox(color: Color(0xFFE4E6EA), child: SizedBox.expand());
    if (url == null || url!.isEmpty) return bosh;
    final ImageProvider p = fotoProve != null ? fotoProve!(url!) : CachedNetworkImageProvider(fotoNe(url!, gjeresia));
    return Image(
      image: p,
      fit: fit,
      alignment: pozita,
      width: double.infinity,
      height: double.infinity,
      semanticLabel: pershkrimi,
      excludeFromSemantics: pershkrimi == null,
      gaplessPlayback: true,
      frameBuilder: (_, w, frame, sync) => sync || frame != null ? w : bosh,
      errorBuilder: (_, __, ___) {
        if (kurGabon != null) WidgetsBinding.instance.addPostFrameCallback((_) => kurGabon!());
        return bosh;
      },
    );
  }
}

/// Prekje me përgjigje të lehtë, si në iOS.
class Prek extends StatefulWidget {
  const Prek({super.key, required this.onTap, required this.child, this.etiketa, this.zgjedhur});
  final VoidCallback? onTap;
  final Widget child;
  final String? etiketa;
  final bool? zgjedhur;
  @override
  State<Prek> createState() => _PrekState();
}

class _PrekState extends State<Prek> {
  bool _p = false;
  void _v(bool x) => mounted ? setState(() => _p = x) : null;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: widget.onTap != null,
        selected: widget.zgjedhur,
        label: widget.etiketa,
        child: MouseRegion(
            cursor: widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
            child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: widget.onTap == null ? null : (_) => _v(true),
          onTapUp: (_) => _v(false),
          onTapCancel: () => _v(false),
          child: AnimatedOpacity(opacity: _p ? .62 : 1, duration: const Duration(milliseconds: 90), child: widget.child),
        )),
      );
}

class Xham extends StatelessWidget {
  const Xham({super.key, required this.child, required this.r, this.w, this.h, this.pad = EdgeInsets.zero});
  final Widget child;
  final double r;
  final double? w, h;
  final EdgeInsets pad;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(r), boxShadow: const [BoxShadow(color: Color(0x2E151619), blurRadius: 28, offset: Offset(0, 8))]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(r),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(width: w, height: h, padding: pad, decoration: BoxDecoration(color: const Color(0xDBFFFFFF), borderRadius: BorderRadius.circular(r), border: Border.all(color: const Color(0xA6FFFFFF))), child: child),
          ),
        ),
      );
}

class Rrethi extends StatelessWidget {
  const Rrethi(this.ikona, this.etiketa, this.onTap, {super.key, this.ngjyra = N.ink, this.m = 22});
  final IconData ikona;
  final String etiketa;
  final VoidCallback? onTap;
  final Color ngjyra;
  final double m;
  @override
  Widget build(BuildContext context) => Prek(onTap: onTap, etiketa: etiketa, child: Xham(r: 23, w: 46, h: 46, child: Icon(ikona, size: m, color: ngjyra)));
}

class Zemra extends StatelessWidget {
  const Zemra(this.v, {super.key});
  final Vetura v;
  @override
  Widget build(BuildContext context) {
    final g = Me.of(context), on = g.eRuajtur(v);
    return Semantics(
        selected: on,
        child: Rrethi(on ? CupertinoIcons.heart_fill : CupertinoIcons.heart, on ? 'Hiqe nga të ruajturat' : 'Ruaje', () {
          HapticFeedback.lightImpact();
          g.ndrroRuajtjen(v);
        }, ngjyra: on ? const Color(0xFFE08A00) : N.ink, m: 23));
  }
}

class Butoni extends StatelessWidget {
  const Butoni(this.teksti, this.onTap, {super.key, this.ikona, this.ngjyra = N.amber, this.ngjyraT = N.ink, this.h = 56, this.r = 18, this.pret = false});
  final String teksti;
  final VoidCallback? onTap;
  final IconData? ikona;
  final Color ngjyra, ngjyraT;
  final double h, r;
  final bool pret;
  @override
  Widget build(BuildContext context) => Prek(
        onTap: pret ? null : onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: h),
          padding: EdgeInsets.symmetric(horizontal: h > 50 ? 14 : 10, vertical: 8),
          decoration: BoxDecoration(color: onTap == null && !pret ? N.vija : ngjyra, borderRadius: BorderRadius.circular(r)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (pret) CupertinoActivityIndicator(color: ngjyraT) else ...[
              if (ikona != null) ...[Icon(ikona, size: 20, color: ngjyraT), const SizedBox(width: 9)],
              Flexible(
                  child: teksti.contains(' ') && h > 50
                      ? Text(teksti, textAlign: TextAlign.center, style: shkrim(w: t7, c: onTap == null ? N.hiri : ngjyraT))
                      : FittedBox(fit: BoxFit.scaleDown, child: Text(teksti, style: shkrim(w: t7, c: onTap == null ? N.hiri : ngjyraT)))),
            ],
          ]),
        ),
      );
}

class Karta extends StatelessWidget {
  const Karta({super.key, required this.child, this.pad = const EdgeInsets.all(18), this.r = 22, this.ngjyra = Colors.white});
  final Widget child;
  final EdgeInsets pad;
  final double r;
  final Color ngjyra;
  @override
  Widget build(BuildContext context) => Container(width: double.infinity, padding: pad, decoration: BoxDecoration(color: ngjyra, borderRadius: BorderRadius.circular(r)), child: child);
}

class Shenja extends StatelessWidget {
  const Shenja(this.t, this.bg, this.fg, {super.key});
  final String t;
  final Color bg, fg;
  factory Shenja.aksident(bool a) => a ? const Shenja('Ka aksident', N.kuqC, N.kuq) : const Shenja('Pa aksident', N.gjelbC, N.gjelb);
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)), child: Text(t, style: shkrim(m: 15, w: t6, c: fg, h: 1.25)));
}

class Cip extends StatelessWidget {
  const Cip(this.t, this.on, this.onTap, {super.key, this.mbyll = false});
  final String t;
  final bool on, mbyll;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Prek(
        onTap: onTap,
        zgjedhur: on,
        etiketa: mbyll ? 'Hiqe filtrin $t' : null,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          padding: EdgeInsets.only(left: 17, right: mbyll ? 12 : 17),
          decoration: BoxDecoration(color: on ? N.ink : Colors.white, borderRadius: BorderRadius.circular(23)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [Text(t, style: shkrim(m: 16, w: t6, c: on ? Colors.white : N.ink)), if (mbyll) const Padding(padding: EdgeInsets.only(left: 7), child: Icon(CupertinoIcons.xmark, size: 14, color: Colors.white))]),
        ),
      );
}

class RreshtCipash extends StatelessWidget {
  const RreshtCipash(this.femijet, {super.key});
  final List<Widget> femijet;
  @override
  Widget build(BuildContext context) => SizedBox(
      height: 46,
      child: ListView.separated(scrollDirection: Axis.horizontal, padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width >= 900 ? 28 : 20), itemCount: femijet.length, separatorBuilder: (_, __) => const SizedBox(width: 8), itemBuilder: (_, i) => femijet[i]));
}

class Celesi extends StatelessWidget {
  const Celesi(this.on, this.onChanged, {super.key, required this.etiketa});
  final bool on;
  final ValueChanged<bool> onChanged;
  final String etiketa;
  @override
  Widget build(BuildContext context) => Semantics(label: etiketa, child: CupertinoSwitch(value: on, activeTrackColor: N.gjelb, onChanged: (v) {
        HapticFeedback.selectionClick();
        onChanged(v);
      }));
}

class Segmentet extends StatelessWidget {
  const Segmentet(this.l, this.i, this.onTap, {super.key});
  final List<String> l;
  final int i;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: N.vija, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          for (var k = 0; k < l.length; k++)
            Expanded(
                child: Prek(
                    onTap: () => onTap(k),
                    zgjedhur: k == i,
                    child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: k == i ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(14)),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Text(l[k], style: shkrim(m: 15.5, w: t6)))))),
        ]),
      );
}

class Fusha extends StatelessWidget {
  const Fusha(this.emri, this.k, {super.key, this.lloji, this.hint, this.rreshta = 1, this.gabim, this.fsheh = false, this.plotesim, this.onSubmit, this.shkronjat = TextCapitalization.none, this.max});
  final String emri;
  final TextEditingController k;
  final TextInputType? lloji;
  final String? hint, gabim;
  final int rreshta;
  final int? max;
  final bool fsheh;
  final List<String>? plotesim;
  final ValueChanged<String>? onSubmit;
  final TextCapitalization shkronjat;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emri, style: shkrim(m: 16, w: t6)),
        const SizedBox(height: 6),
        TextField(
          controller: k,
          keyboardType: lloji,
          maxLines: rreshta,
          minLines: rreshta,
          maxLength: max,
          obscureText: fsheh,
          autofillHints: plotesim,
          onSubmitted: onSubmit,
          textCapitalization: shkronjat,
          autocorrect: !fsheh && shkronjat != TextCapitalization.characters,
          style: shkrim(),
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            hintStyle: shkrim(c: const Color(0xFF6F737C)),
            errorText: gabim,
            errorMaxLines: 3,
            errorStyle: shkrim(m: 15, w: t6, c: N.kuq),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            enabledBorder: _b(N.vija2),
            focusedBorder: _b(N.ink),
            errorBorder: _b(N.kuq),
            focusedErrorBorder: _b(N.kuq),
          ),
        ),
      ]);
  static OutlineInputBorder _b(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: c, width: 1.5));
}

/// Kur diçka s'u ngarkua: arsyeja dhe butoni për ta provuar përsëri.
class Problemi extends StatelessWidget {
  const Problemi(this.teksti, this.onTap, {super.key});
  final String teksti;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
      child: Column(children: [Text(teksti, textAlign: TextAlign.center, style: shkrim(c: N.teksti)), const SizedBox(height: 18), SizedBox(width: 200, child: Butoni('Provo përsëri', onTap, h: 50))]));
}

class Prit extends StatelessWidget {
  const Prit({super.key, this.teksti});
  final String? teksti;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(children: [const CupertinoActivityIndicator(radius: 14), if (teksti != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(teksti!, style: shkrim(m: 16, c: N.hiri)))]));
}

Future<void> hapLidhjen(BuildContext c, Uri u) async {
  var ok = false;
  try {
    ok = await launchUrl(u, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && c.mounted) njofto(c, 'Kjo lidhje nuk u hap në këtë telefon.');
}

void njofto(BuildContext c, String t) {
  ScaffoldMessenger.of(c)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
        content: Text(t, style: shkrim(m: 16, w: t6, c: Colors.white)), backgroundColor: N.ink, behavior: SnackBarBehavior.floating, width: MediaQuery.sizeOf(c).width >= 760 ? 480 : null, margin: MediaQuery.sizeOf(c).width >= 760 ? null : const EdgeInsets.fromLTRB(16, 0, 16, 100), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))));
}

/// Faqe në telefon, dritare e vogël në kompjuter.
Future<T?> hapFaqen<T>(BuildContext c, Widget w) => MediaQuery.sizeOf(c).width < 760
    ? Navigator.push<T>(c, faqe<T>(w))
    : showDialog<T>(context: c, barrierColor: const Color(0x80151619), builder: (_) => Dialog(clipBehavior: Clip.antiAlias, backgroundColor: N.toka, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)), child: SizedBox(width: 480, height: 760, child: w)));

Route<T> faqe<T>(Widget w) => CupertinoPageRoute<T>(builder: (_) => w);

/// Fletë nga poshtë, si në iOS, që e hap vend tastiera.
Future<T?> flete<T>(BuildContext c, String titulli, Widget Function(BuildContext) f) => showModalBottomSheet<T>(
      context: c,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: N.toka,
      barrierColor: const Color(0x80151619),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
      builder: (x) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(x).bottom),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + MediaQuery.paddingOf(x).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: N.vija2, borderRadius: BorderRadius.circular(3)))),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(titulli, style: titull(24))),
              Prek(onTap: () => Navigator.pop(x), etiketa: 'Mbyll', child: Container(width: 44, height: 44, decoration: const BoxDecoration(color: N.vija, shape: BoxShape.circle), child: const Icon(CupertinoIcons.xmark, size: 18))),
            ]),
            f(x),
          ]),
        ),
      ),
    );

class TitullFaqe extends StatelessWidget {
  const TitullFaqe(this.t, {super.key, this.kthehu = true, this.djathtas});
  final String t;
  final bool kthehu;
  final Widget? djathtas;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (kthehu || djathtas != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: Row(children: [if (kthehu) Rrethi(CupertinoIcons.chevron_back, 'Prapa', () => Navigator.maybePop(context)), const Spacer(), if (djathtas != null) djathtas!])),
          Semantics(header: true, child: Text(t, style: titull(35))),
        ]),
      );
}

/// Faqe që rrëshqet, me "Prapa" gjithmonë në ekran, nën orën e telefonit.
class FaqeMePrapa extends StatelessWidget {
  const FaqeMePrapa({super.key, required this.child, this.djathtas});
  final Widget child;
  final Widget? djathtas;

  /// Vendi që i duhet butonave sipër titullit.
  static double lart(BuildContext c) => MediaQuery.paddingOf(c).top + 68;
  @override
  Widget build(BuildContext context) => Scaffold(
          body: Stack(children: [
        child,
        Positioned(top: MediaQuery.paddingOf(context).top + 8, left: 20, right: 20, child: Row(children: [Rrethi(CupertinoIcons.chevron_back, 'Prapa', () => Navigator.maybePop(context)), const Spacer(), if (djathtas != null) djathtas!])),
      ]));
}

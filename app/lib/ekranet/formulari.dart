import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../pamja.dart';

Future<void> hapFormularin(BuildContext c, {Vetura? v, String mesazhi = ''}) => flete<void>(c, v == null ? 'Ta gjejmë ne' : 'Jam i interesuar', (_) => Formulari(v: v, mesazhi: mesazhi));

class Formulari extends StatefulWidget {
  const Formulari({super.key, this.v, this.mesazhi = ''});
  final Vetura? v;
  final String mesazhi;
  @override
  State<Formulari> createState() => _FormulariState();
}

class _FormulariState extends State<Formulari> {
  final _emri = TextEditingController(), _tel = TextEditingController();
  late final _mes = TextEditingController(text: widget.mesazhi);
  int _lloji = 0;
  bool _pret = false, _gati = false;
  String? _fusha, _gabim;

  @override
  void dispose() {
    _emri.dispose();
    _tel.dispose();
    _mes.dispose();
    super.dispose();
  }

  Future<void> _dergo() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _pret = true;
      _fusha = _gabim = null;
    });
    final g = Me.lexo(context), v = widget.v;
    try {
      await g.api.thirr('/kerkesa', trupi: {'emri': _emri.text, 'telefoni': _tel.text, 'mesazhi': _mes.text, 'lloji': v == null ? 'kerkim' : ['interes', 'financim'][_lloji], if (v?.id != null) 'vetura_id': v!.id});
      HapticFeedback.mediumImpact();
      if (v != null && !g.eRuajtur(v)) g.ndrroRuajtjen(v);
      if (mounted) setState(() => _gati = true);
    } on ApiGabim catch (e) {
      if (mounted) {
        setState(() {
          _fusha = e.fusha;
          _gabim = e.teksti;
        });
      }
    } finally {
      if (mounted) setState(() => _pret = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.v;
    if (_gati) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 10),
        Text('Kërkesa u dërgua.', style: shkrim(m: 19, w: t7)),
        const SizedBox(height: 4),
        Text('Ju kontaktojmë së shpejti në numrin që latë.${v != null ? ' Veturën e ruajtëm te Ruajtura.' : ''}', style: shkrim(c: N.teksti)),
        const SizedBox(height: 20),
        Butoni('Në rregull', () => Navigator.pop(context)),
      ]);
    }
    return AutofillGroup(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 4),
      Text(v == null ? 'Shkruani çfarë kërkoni dhe ju kthejmë përgjigje me foto dhe raport.' : 'Lini numrin dhe ju kontaktojmë për ${v.emri}.', style: shkrim(c: N.teksti)),
      const SizedBox(height: 18),
      Fusha('Emri', _emri, plotesim: const [AutofillHints.name], shkronjat: TextCapitalization.words, gabim: _fusha == 'emri' ? _gabim : null, max: 80),
      const SizedBox(height: 14),
      Fusha('Telefoni', _tel, lloji: TextInputType.phone, hint: '044 123 456', plotesim: const [AutofillHints.telephoneNumber], gabim: _fusha == 'telefoni' ? _gabim : null, max: 30),
      const SizedBox(height: 14),
      if (v != null) ...[Segmentet(const ['Dua veturën', 'Dua me këste'], _lloji, (i) => setState(() => _lloji = i)), const SizedBox(height: 14)],
      Fusha(v == null ? 'Çfarë veture kërkoni?' : 'Mesazhi, nëse doni', _mes, rreshta: 2, shkronjat: TextCapitalization.sentences, gabim: _fusha == 'mesazhi' ? _gabim : null, max: 1000),
      if (_gabim != null && _fusha == null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_gabim!, style: shkrim(m: 16, w: t6, c: N.kuq))),
      const SizedBox(height: 20),
      Butoni('Dërgo kërkesën', _dergo, pret: _pret),
      const SizedBox(height: 10),
      Text("Numrin e përdorim vetëm për t'ju kontaktuar për këtë kërkesë.", textAlign: TextAlign.center, style: shkrim(m: 14, c: N.hiri)),
    ]));
  }
}

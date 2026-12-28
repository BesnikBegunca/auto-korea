import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../api.dart';
import '../pamja.dart';
import '../pdf.dart';

/// E përgatit PDF-në e veturës dhe e hap fletën e iPhone-it: ruaje, dërgoje ose shtype.
class ButoniPdf extends StatefulWidget {
  const ButoniPdf(this.v, this.raporti, {super.key, this.gati = true, this.rrethi = false});
  final Vetura v;
  final Harta? raporti;
  final bool gati, rrethi;
  @override
  State<ButoniPdf> createState() => _ButoniPdfState();
}

class _ButoniPdfState extends State<ButoniPdf> {
  bool _pret = false;

  Future<void> _bej() async {
    if (_pret) return;
    setState(() => _pret = true);
    final g = Me.lexo(context), b = context.findRenderObject() as RenderBox?;
    final vendi = b == null ? null : b.localToGlobal(Offset.zero) & b.size;
    try {
      final bajtet = await pdfVetura(widget.v, widget.raporti, g);
      final emri = emriPdf(widget.v);
      await SharePlus.instance.share(ShareParams(files: [XFile.fromData(bajtet, mimeType: 'application/pdf', name: emri)], fileNameOverrides: [emri], sharePositionOrigin: vendi));
    } catch (_) {
      if (mounted) njofto(context, 'PDF-ja nuk u përgatit. Provoni përsëri.');
    } finally {
      if (mounted) setState(() => _pret = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.rrethi) {
      return _pret ? const SizedBox(width: 46, height: 46, child: CupertinoActivityIndicator()) : Rrethi(CupertinoIcons.arrow_down_doc, 'Shkarko si PDF', _bej);
    }
    return Prek(
        onTap: widget.gati && !_pret ? _bej : null,
        child: Karta(
            child: Row(children: [
          Container(width: 46, height: 46, decoration: BoxDecoration(color: N.amberC, borderRadius: BorderRadius.circular(15)), child: _pret || !widget.gati ? const CupertinoActivityIndicator() : const Icon(CupertinoIcons.arrow_down_doc, size: 24, color: N.amberT)),
          const SizedBox(width: 14),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Shkarko si PDF', style: shkrim(w: t7)),
            Text(_pret ? 'Po i marrim fotot dhe raportin…' : (widget.raporti == null && widget.gati ? 'Fotot, çmimi dhe linku' : 'Fotot, çmimi, raporti dhe linku'), style: shkrim(m: 15, c: N.hiri)),
          ])),
          const Icon(CupertinoIcons.chevron_right, size: 20),
        ])));
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

typedef Harta = Map<String, dynamic>;

class ApiGabim implements Exception {
  ApiGabim(this.teksti, {this.kodi = 0, this.fusha});
  final String teksti;
  final int kodi;
  final String? fusha;
  @override
  String toString() => teksti;
}

/// Lidhja me serverin. Testet e zëvendësojnë vetëm [thirr].
class Api {
  static const baza = String.fromEnvironment('SERVERI', defaultValue: 'https://auto-korea-production.up.railway.app');
  final _klienti = http.Client();

  Future<Harta> thirr(String rruga, {Map<String, String>? pyetja, Harta? trupi, String? token}) async {
    final uri = Uri.parse('$baza/api$rruga').replace(queryParameters: pyetja == null || pyetja.isEmpty ? null : pyetja);
    final koka = {'Accept': 'application/json', if (trupi != null) 'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};
    try {
      final r = await (trupi == null ? _klienti.get(uri, headers: koka) : _klienti.post(uri, headers: koka, body: jsonEncode(trupi))).timeout(const Duration(seconds: 35));
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Harta;
      if (j['ok'] != true) throw ApiGabim('${j['gabimi'] ?? 'Diçka shkoi keq.'}', kodi: r.statusCode, fusha: j['fusha'] as String?);
      return j;
    } on ApiGabim {
      rethrow;
    } on FormatException {
      throw ApiGabim('Serveri nuk u përgjigj si duhet. Provoni përsëri.');
    } catch (_) {
      throw ApiGabim('Nuk ka lidhje. Kontrolloni internetin dhe provoni përsëri.');
    }
  }

  /// Skedar nga serveri (fatura), ose gabimi i tij.
  Future<Uint8List> skedari(String rruga, {Harta? trupi, String? token}) async {
    final uri = Uri.parse('$baza/api$rruga'), koka = {'Accept': 'application/json', if (trupi != null) 'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};
    try {
      final r = await (trupi == null ? _klienti.get(uri, headers: koka) : _klienti.post(uri, headers: koka, body: jsonEncode(trupi))).timeout(const Duration(seconds: 40));
      if (r.statusCode == 200) return r.bodyBytes;
      throw ApiGabim(r.statusCode == 401 ? 'Duhet të hyni përsëri.' : 'Fatura nuk u hap. Provoni përsëri.', kodi: r.statusCode);
    } on ApiGabim {
      rethrow;
    } catch (_) {
      throw ApiGabim('Nuk ka lidhje. Kontrolloni internetin dhe provoni përsëri.');
    }
  }

  /// Bajtet e një fotoje, ose null kur ajo nuk hapet.
  Future<Uint8List?> foto(String url) async {
    try {
      final r = await _klienti.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      return r.statusCode == 200 && '${r.headers['content-type']}'.startsWith('image/') ? r.bodyBytes : null;
    } catch (_) {
      return null;
    }
  }
}

class Vetura {
  Vetura(this.j);
  final Harta j;
  int? get id => j['id'] as int?;
  int? get encarId => j['encar_id'] as int?;
  String get emri => '${j['emri']}';
  int get viti => j['viti'] as int? ?? 0;
  int get km => j['km'] as int? ?? 0;
  String get karburanti => '${j['karburanti'] ?? ''}';
  int get cmimi => j['cmimi'] as int? ?? 0;
  int? get dogana => j['dogana'] as int?;
  String get statusi => '${j['statusi'] ?? 'aktive'}';
  bool? get aksident => j['aksident'] as bool?;
  List<String> get fotot => [for (final f in j['fotot'] as List? ?? []) '$f'];
  String? get foto => fotot.isEmpty ? null : fotot.first;

  /// Adresa te serveri: numri ynë, ose "e" + numri i Encar-it kur ende s'është hapur.
  String get rruga => id == null ? 'e$encarId' : '$id';

  /// Çelës i qëndrueshëm për listën e të ruajturave.
  String get celesi => encarId != null ? 'e$encarId' : 'v$id';
  String get rreshti => [if (viti > 0) '$viti', '${numri(km)} km', if (karburanti.isNotEmpty) karburanti].join(', ');
}

String numri(num n) {
  final s = n.round().abs().toString(), b = StringBuffer(n < 0 ? '−' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

String euro(num n) => '${numri(n)}\u00A0€';

/// Fotoja e Encar-it në madhësinë që i duhet ekranit.
String fotoNe(String url, int gjeresia) {
  if (!url.contains('ci.encar.com')) return url;
  final l = (gjeresia * .6).round();
  return url.replaceFirst(RegExp(r'rh=\d+'), 'rh=$l').replaceFirst(RegExp(r'cw=\d+'), 'cw=$gjeresia').replaceFirst(RegExp(r'ch=\d+'), 'ch=$l');
}

const _muajt = ['janar', 'shkurt', 'mars', 'prill', 'maj', 'qershor', 'korrik', 'gusht', 'shtator', 'tetor', 'nëntor', 'dhjetor'];
String dita(String? iso) {
  final d = DateTime.tryParse(iso ?? '');
  return d == null ? '' : '${d.day} ${_muajt[d.month - 1]}';
}

String saKohe(String iso) {
  final d = DateTime.tryParse(iso.replaceFirst(' ', 'T'));
  if (d == null) return '';
  final l = d.toLocal(), k = DateTime.now().difference(d);
  if (k.inMinutes < 2) return 'tani';
  if (k.inMinutes < 60) return 'para ${k.inMinutes} min';
  final tani = DateTime.now();
  final or = '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  if (l.day == tani.day && k.inHours < 24) return or;
  return '${l.day}.${l.month}. $or';
}

import 'package:flutter/services.dart';

/// Ura me iOS për njoftimet. Në teste dhe në pajisje të tjera thjesht hesht.
class UraNjoftimeve {
  static const _k = MethodChannel('autokorea/njoftimet');

  Future<T?> _thirr<T>(String m, [Object? a]) async {
    try {
      return await _k.invokeMethod<T>(m, a);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  void degjo({required void Function(String) kurToken, required void Function() kurPrekje}) => _k.setMethodCallHandler((c) async {
        if (c.method == 'token') kurToken('${c.arguments}');
        if (c.method == 'prekje') kurPrekje();
      });

  /// "papyetur", "lejuar", "ndaluar", ose null kur nuk ka njoftime këtu.
  Future<String?> gjendja() => _thirr<String>('gjendja');
  Future<String?> lejo() => _thirr<String>('lejo');
  Future<String?> token() => _thirr<String>('token');

  /// Porosia për widget-in dhe ekranin e kyçur, si JSON; null e heq.
  Future<void> porosia(String? json) => _thirr<void>('porosia', json);
  Future<void> cilesimet() => _thirr<void>('cilesimet');
  Future<Map<String, dynamic>?> prekja() async => (await _thirr<Map<Object?, Object?>>('prekja'))?.map((k, v) => MapEntry('$k', v));
}

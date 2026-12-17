import 'dart:convert';
import 'package:http/http.dart' as h;
import 'market_data.dart';

Future<h.Response> get(Uri url, {Map<String, String>? headers}) async {
  if (url.path == '/api/v3/klines') {
    final s = url.queryParameters['symbol'] ?? '';
    if (isYahoo(s)) {
      final tf = url.queryParameters['interval'] ?? '15m';
      final limit = int.tryParse(url.queryParameters['limit'] ?? '') ?? 300;
      final rows = await yahooKlines(s, tf);
      if (rows.isEmpty) return h.Response('[]', 503);
      final cut =
          rows.length > limit ? rows.sublist(rows.length - limit) : rows;
      return h.Response(jsonEncode(cut), 200);
    }
  }
  return h.get(url, headers: headers);
}

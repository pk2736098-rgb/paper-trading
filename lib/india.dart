import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const indianIndices = {
  '^NSEI': 'Nifty 50',
  '^NSEBANK': 'Bank Nifty',
  '^BSESN': 'Sensex',
};

class IndexQuote {
  final double price, prev;
  IndexQuote(this.price, this.prev);
  double get change => price - prev;
  double get pct => prev == 0 ? 0 : change / prev * 100;
}

class IndiaStore extends ChangeNotifier {
  final Map<String, IndexQuote> quotes = {};
  Timer? _timer;

  void start() {
    if (_timer != null) return;
    refresh();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => refresh());
  }

  Future<void> refresh() async {
    for (final s in indianIndices.keys) {
      try {
        final uri = Uri.parse(
            'https://query1.finance.yahoo.com/v8/finance/chart/'
            '${Uri.encodeComponent(s)}?interval=1d&range=1d');
        final r = await http
            .get(uri, headers: {'User-Agent': 'Mozilla/5.0'})
            .timeout(const Duration(seconds: 10));
        if (r.statusCode != 200) continue;
        final meta = jsonDecode(r.body)['chart']['result'][0]['meta'];
        final p = (meta['regularMarketPrice'] as num).toDouble();
        final prev =
            ((meta['chartPreviousClose'] ?? meta['previousClose']) as num)
                .toDouble();
        quotes[s] = IndexQuote(p, prev);
      } catch (_) {}
    }
    notifyListeners();
  }
}

final india = IndiaStore();

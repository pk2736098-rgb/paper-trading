import 'dart:math';
import 'dart:ui' show Size;

class Candle {
  final double t, o, h, l, c, v;
  const Candle(this.t, this.o, this.h, this.l, this.c, this.v);
}

List<Candle> heikin(List<Candle> a) {
  final out = <Candle>[];
  for (var i = 0; i < a.length; i++) {
    final c = a[i];
    final close = (c.o + c.h + c.l + c.c) / 4;
    final open =
        i == 0 ? (c.o + c.c) / 2 : (out[i - 1].o + out[i - 1].c) / 2;
    out.add(Candle(c.t, open, max(c.h, max(open, close)),
        min(c.l, min(open, close)), close, c.v));
  }
  return out;
}

class Drawing {
  final String kind;
  double t1, p1, t2, p2;
  List<double>? pts;
  int color = 0;
  double width = 0;
  Drawing(this.kind, this.t1, this.p1, [double? t2, double? p2, this.pts])
      : t2 = t2 ?? t1,
        p2 = p2 ?? p1;
  List<dynamic> toJson() => [kind, t1, p1, t2, p2, pts, color, width];
  factory Drawing.fromJson(List<dynamic> j) {
    final d = Drawing(
        j[0] as String,
        (j[1] as num).toDouble(),
        (j[2] as num).toDouble(),
        (j[3] as num).toDouble(),
        (j[4] as num).toDouble(),
        (j.length > 5 && j[5] is List)
            ? [for (final e in (j[5] as List)) (e as num).toDouble()]
            : null);
    if (j.length > 6 && j[6] is num) d.color = (j[6] as num).toInt();
    if (j.length > 7 && j[7] is num) d.width = (j[7] as num).toDouble();
    return d;
  }
}

const _mon = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec'
];

String fmtTime(double t, bool intraday) {
  final d = DateTime.fromMillisecondsSinceEpoch(t.toInt()).toLocal();
  final dd = '${d.day} ${_mon[d.month - 1]}';
  if (!intraday) return dd;
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '$dd $hh:$mm';
}

class Geo {
  final Size size;
  final List<Candle> data;
  final double visible, offset, vz, vc;
  final int subs;
  static const axisW = 62.0, timeH = 22.0, subH = 92.0;
  late double w, mainH, step, start, hi, lo;

  Geo(this.size, this.data, this.visible, this.offset, this.subs,
      {this.vz = 1.0, this.vc = 0.0, double? anchor}) {
    w = size.width - axisW;
    mainH = size.height - timeH - subs * subH;
    step = w / visible;
    start = data.length - offset - visible;
    var h = -1e18, l = 1e18;
    final a = max(0, start.floor());
    final b = min(data.length - 1, (start + visible).ceil());
    for (var i = a; i <= b; i++) {
      h = max(h, data[i].h);
      l = min(l, data[i].l);
    }
    if (h < l) {
      h = 1;
      l = 0;
    }
    final pad = (h - l) * 0.12 + 1e-9;
    hi = h + pad;
    lo = l - pad;
    if (vz != 1.0 || vc != 0.0) {
      final r = hi - lo;
      final pa = min(max(anchor ?? (hi + lo) / 2, lo), hi);
      final f = (hi - pa) / r;
      final rr = r / vz;
      final nh = pa + f * rr + vc * r;
      hi = nh;
      lo = nh - rr;
    }
  }

  double xOf(double idx) => (idx - start + 0.5) * step;
  double idxOf(double x) => x / step - 0.5 + start;
  double yOf(double p) => (hi - p) / (hi - lo) * mainH;
  double pOf(double y) => hi - y / mainH * (hi - lo);
  double subTop(int k) => mainH + k * subH;
  double get iv => data.length > 1 ? data[1].t - data[0].t : 1.0;
  double idxOfTime(double t) => (t - data.first.t) / iv;
  double timeOfIdx(double i) => data.first.t + i * iv;
}

// ---------- indicators ----------

List<double?> calcSma(List<double> v, int n) {
  final out = List<double?>.filled(v.length, null);
  double sum = 0;
  for (var i = 0; i < v.length; i++) {
    sum += v[i];
    if (i >= n) sum -= v[i - n];
    if (i >= n - 1) out[i] = sum / n;
  }
  return out;
}

List<double?> calcEma(List<double> v, int n) {
  final out = List<double?>.filled(v.length, null);
  if (v.length < n) return out;
  final k = 2 / (n + 1);
  double e = 0;
  for (var i = 0; i < n; i++) {
    e += v[i];
  }
  e /= n;
  out[n - 1] = e;
  for (var i = n; i < v.length; i++) {
    e = v[i] * k + e * (1 - k);
    out[i] = e;
  }
  return out;
}

class Boll {
  final List<double?> mid, up, low;
  Boll(this.mid, this.up, this.low);
}

Boll calcBoll(List<double> v, int n, double mult) {
  final mid = calcSma(v, n);
  final up = List<double?>.filled(v.length, null);
  final low = List<double?>.filled(v.length, null);
  for (var i = n - 1; i < v.length; i++) {
    final m = mid[i]!;
    double s = 0;
    for (var j = i - n + 1; j <= i; j++) {
      s += (v[j] - m) * (v[j] - m);
    }
    final sd = sqrt(s / n);
    up[i] = m + mult * sd;
    low[i] = m - mult * sd;
  }
  return Boll(mid, up, low);
}

List<double?> calcRsi(List<double> v, int n) {
  final out = List<double?>.filled(v.length, null);
  if (v.length <= n) return out;
  double g = 0, l = 0;
  for (var i = 1; i <= n; i++) {
    final d = v[i] - v[i - 1];
    if (d >= 0) {
      g += d;
    } else {
      l -= d;
    }
  }
  g /= n;
  l /= n;
  out[n] = l == 0 ? 100.0 : 100 - 100 / (1 + g / l);
  for (var i = n + 1; i < v.length; i++) {
    final d = v[i] - v[i - 1];
    final gain = d > 0 ? d : 0.0;
    final loss = d < 0 ? -d : 0.0;
    g = (g * (n - 1) + gain) / n;
    l = (l * (n - 1) + loss) / n;
    out[i] = l == 0 ? 100.0 : 100 - 100 / (1 + g / l);
  }
  return out;
}

class Macd {
  final List<double?> line, signal, hist;
  Macd(this.line, this.signal, this.hist);
}

Macd calcMacd(List<double> v) {
  final e12 = calcEma(v, 12), e26 = calcEma(v, 26);
  final line = List<double?>.filled(v.length, null);
  for (var i = 0; i < v.length; i++) {
    final a = e12[i], b = e26[i];
    if (a != null && b != null) line[i] = a - b;
  }
  final signal = List<double?>.filled(v.length, null);
  final hist = List<double?>.filled(v.length, null);
  final first = line.indexWhere((x) => x != null);
  if (first >= 0) {
    final vals = [for (var i = first; i < v.length; i++) line[i]!];
    final s = calcEma(vals, 9);
    for (var i = 0; i < s.length; i++) {
      final sv = s[i];
      if (sv != null) {
        signal[first + i] = sv;
        hist[first + i] = line[first + i]! - sv;
      }
    }
  }
  return Macd(line, signal, hist);
}

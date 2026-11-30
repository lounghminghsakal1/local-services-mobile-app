import 'package:intl/intl.dart';

abstract final class Fmt {
  static final _date = DateFormat('EEE, d MMM');
  static final _dateYear = DateFormat('EEE, d MMM yyyy');
  static final _time = DateFormat('h:mm a');
  static final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  /// "Today", "Tomorrow" or "Sat, 5 Dec" (year added when not this year).
  static String day(DateTime local) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(local.year, local.month, local.day);
    final diff = that.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return local.year == now.year ? _date.format(local) : _dateYear.format(local);
  }

  static String time(DateTime local) => _time.format(local);

  static String dateTime(DateTime local) => '${day(local)}, ${time(local)}';

  static String money(num? value) => value == null ? '' : _money.format(value);

  static String duration(int mins) {
    if (mins < 60) return '$mins min';
    final h = mins ~/ 60;
    final m = mins % 60;
    final hours = '$h hr${h > 1 ? 's' : ''}';
    return m == 0 ? hours : '$hours $m min';
  }

  /// mm:ss, or h:mm:ss when over an hour.
  static String countdown(Duration d) {
    if (d.isNegative) return '00:00';
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  static String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Decimals arrive as strings ("17.4126"); accept numbers too.
double? parseDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

int parseInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? fallback;
}

DateTime? parseDate(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString())?.toLocal();
}

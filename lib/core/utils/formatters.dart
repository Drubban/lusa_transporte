import 'package:intl/intl.dart';

/// Formatos de fecha y hora usados en toda la app.
class Fmt {
  Fmt._();

  static final DateFormat _date = DateFormat('dd/MM/yyyy');
  static final DateFormat _api = DateFormat('yyyy-MM-dd');
  static final DateFormat _time = DateFormat('HH:mm');
  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');

  static String date(DateTime value) => _date.format(value);
  static String apiDate(DateTime value) => _api.format(value);
  static String time(DateTime value) => _time.format(value);
  static String dateTime(DateTime value) => _dateTime.format(value.toLocal());

  /// "domingo 6 de diciembre" (requiere locale es inicializado).
  static String longDate(DateTime value) {
    try {
      return DateFormat("EEEE d 'de' MMMM 'de' y", 'es').format(value);
    } catch (_) {
      return date(value);
    }
  }

  static String fromApiDate(String? value) {
    if (value == null || value.isEmpty) return '-';
    final parsed = DateTime.tryParse(value);
    return parsed == null ? value : date(parsed);
  }

  static String fromApiDateTime(String? value) {
    if (value == null || value.isEmpty) return '-';
    final parsed = DateTime.tryParse(value);
    return parsed == null ? value : dateTime(parsed);
  }

  static bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

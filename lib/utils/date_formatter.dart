import 'package:intl/intl.dart';

/// Consistent date and time formatting helpers.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _dateTimeFormat = DateFormat('d MMM yyyy · HH:mm');
  static final DateFormat _shortDateFormat = DateFormat('d MMM');

  static String formatDateTime(DateTime dateTime) {
    return _dateTimeFormat.format(dateTime.toLocal());
  }

  static String formatShortDate(DateTime dateTime) {
    return _shortDateFormat.format(dateTime.toLocal());
  }
}

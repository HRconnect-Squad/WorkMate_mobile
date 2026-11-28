import 'package:intl/intl.dart';

class ChatTimeFormatter {
  const ChatTimeFormatter._();

  /// Figma shows `09.10` style times.
  static String time(DateTime date) =>
      DateFormat('HH.mm').format(date.toLocal());
}

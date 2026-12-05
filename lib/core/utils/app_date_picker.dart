import 'package:flutter/material.dart';

/// Arabic month names with both Arabic-Indic and Western digits.
///
/// The material date picker for `ar` shows Arabic-Indic numerals only.
/// Algeria's Arabic locale keeps the Arabic calendar and uses Western digits.
class AppDatePicker {
  AppDatePicker._();

  static const _arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const _englishMonths = [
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
    'Dec',
  ];

  static String format(BuildContext context, DateTime date) {
    final western =
        '${date.day} ${_englishMonths[date.month - 1]} ${date.year}';
    final code = Localizations.localeOf(context).languageCode;
    if (code != 'ar') return western;
    final arabic = _easternDigits(
      '${date.day} ${_arabicMonths[date.month - 1]} ${date.year}',
    );
    return '$arabic · $western';
  }

  static String _easternDigits(String value) {
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (final char in value.split('')) {
      final index = western.indexOf(char);
      buffer.write(index < 0 ? char : eastern[index]);
    }
    return buffer.toString();
  }

  /// Wraps a date-picker dialog so Arabic keeps Arabic text and Western digits.
  static Widget localize(BuildContext context, Widget? child) {
    if (child == null) return const SizedBox.shrink();
    if (Localizations.localeOf(context).languageCode != 'ar') return child;
    return Localizations.override(
      context: context,
      locale: const Locale('ar', 'DZ'),
      child: child,
    );
  }
}

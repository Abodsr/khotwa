const _enWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _arWeekdays = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _enMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _arMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// `Wed, 2 Dec 2026` / `الأربعاء، 2 ديسمبر 2026`.
String formatLongDate(DateTime date, {required bool ar}) {
  final weekday = (ar ? _arWeekdays : _enWeekdays)[date.weekday - 1];
  final month = (ar ? _arMonths : _enMonths)[date.month - 1];
  return ar
      ? '$weekday، ${date.day} $month ${date.year}'
      : '$weekday, ${date.day} $month ${date.year}';
}

/// `2 Dec` / `2 ديسمبر`.
String formatShortDate(DateTime date, {required bool ar}) {
  final month = (ar ? _arMonths : _enMonths)[date.month - 1];
  return '${date.day} $month';
}

/// Three-letter weekday used by the weekly chart.
String weekdayShort(DateTime date, {required bool ar}) =>
    (ar ? _arWeekdays : _enWeekdays)[date.weekday - 1];

/// `86%` from 0.86.
String percentLabel(double value) => '${(value * 100).round()}%';

/// `3 x 10` from sets and reps.
String prescriptionLabel(int sets, int reps) => '$sets x $reps';

/// `+50 pts`.
String pointsLabel(int points) => '+$points pts';

class CyclePeriod {
  final DateTime start;
  final DateTime end; // Batas akhir eksklusif (tgl gajian berikutnya / tgl 1 bulan depan)
  const CyclePeriod(this.start, this.end);

  /// Tanggal terakhir inklusif dalam periode berjalan (misal: 27 Des atau 31 Des).
  DateTime get displayEnd => end.subtract(const Duration(days: 1));
}

class CycleDateHelper {
  static CyclePeriod getCycle({
    required int payday,
    int monthOffset = 0,
    bool isCalendarMonth = false,
  }) {
    final now = DateTime.now();
    if (isCalendarMonth) {
      final targetMonth = now.month + monthOffset;
      return CyclePeriod(
        DateTime(now.year, targetMonth, 1),
        DateTime(now.year, targetMonth + 1, 1),
      );
    }

    final safePayday = payday.clamp(1, 31);
    final baseMonth = now.day >= safePayday ? now.month : now.month - 1;
    final startMonth = baseMonth + monthOffset;

    return CyclePeriod(
      _safeDate(now.year, startMonth, safePayday),
      _safeDate(now.year, startMonth + 1, safePayday),
    );
  }

  static bool isInCycle(
    DateTime date, {
    required int payday,
    int monthOffset = 0,
    bool isCalendarMonth = false,
  }) {
    final cycle = getCycle(
      payday: payday,
      monthOffset: monthOffset,
      isCalendarMonth: isCalendarMonth,
    );
    final d = DateTime(date.year, date.month, date.day);
    return !d.isBefore(cycle.start) && d.isBefore(cycle.end);
  }

  static DateTime _safeDate(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }

  static int daysLeft({
    required int payday,
    bool isCalendarMonth = false,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final cycle = getCycle(
      payday: payday,
      isCalendarMonth: isCalendarMonth,
    );
    return cycle.end.difference(today).inDays.clamp(1, 31);
  }
}
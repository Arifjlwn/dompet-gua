class CyclePeriod {
  final DateTime start;
  final DateTime end;
  const CyclePeriod(this.start, this.end);
}

class CycleDateHelper {
  static CyclePeriod getCycle({required int payday, int monthOffset = 0}) {
    final now = DateTime.now();
    final baseMonth = now.day >= payday ? now.month : now.month - 1;
    final startMonth = baseMonth + monthOffset;

    return CyclePeriod(
      _safeDate(now.year, startMonth, payday),
      _safeDate(now.year, startMonth + 1, payday),
    );
  }

  static DateTime _safeDate(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }

  static int daysLeft({required int payday}) {
    final cycle = getCycle(payday: payday);
    return cycle.end.difference(DateTime.now()).inDays.clamp(1, 31);
  }
}
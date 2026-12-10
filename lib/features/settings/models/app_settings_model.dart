class AppSettingsModel {
  final String id;
  final int paydayDate;
  final double sideIncomeTargetPct;
  final int weeklyDivider;
  final int reminderDaysBefore;
  final List<String> reportEmails;

  const AppSettingsModel({
    required this.id,
    required this.paydayDate,
    required this.sideIncomeTargetPct,
    required this.weeklyDivider,
    required this.reminderDaysBefore,
    required this.reportEmails,
  });

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) {
    return AppSettingsModel(
      id: json['id'] as String,
      paydayDate: (json['payday_date'] as num).toInt(),
      sideIncomeTargetPct: (json['side_income_target_pct'] as num).toDouble(),
      weeklyDivider: (json['weekly_divider'] as num).toInt(),
      reminderDaysBefore: (json['reminder_days_before'] as num).toInt(),
      reportEmails: List<String>.from(json['report_emails'] ?? const []),
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'payday_date': paydayDate,
        'side_income_target_pct': sideIncomeTargetPct,
        'weekly_divider': weeklyDivider,
        'reminder_days_before': reminderDaysBefore,
        'report_emails': reportEmails,
        'updated_at': DateTime.now().toIso8601String(),
      };
}
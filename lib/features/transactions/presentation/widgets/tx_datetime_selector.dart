import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_strings.dart';

class TxDateTimeSelector extends ConsumerWidget {
  final DateTime selectedDateTime;
  final bool isCustomDateTime;
  final VoidCallback onSelectNow;
  final VoidCallback onSelectYesterday;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  const TxDateTimeSelector({
    super.key,
    required this.selectedDateTime,
    required this.isCustomDateTime,
    required this.onSelectNow,
    required this.onSelectYesterday,
    required this.onPickDate,
    required this.onPickTime,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = context.colors;
    final tr = ref.watch(appStringsProvider);
    final dateFmt = DateFormat('dd MMM yyyy');
    final timeFmt = DateFormat('HH:mm');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              tr.txTimeHeader,
              style: TextStyle(
                color: pal.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
            Row(
              children: [
                _tag(pal, tr.nowLabel, !isCustomDateTime, onSelectNow),
                const SizedBox(width: 6),
                _tag(pal, tr.yesterdayLabel, false, onSelectYesterday),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: OutlinedButton.icon(
                onPressed: onPickDate,
                icon: const Icon(Icons.calendar_today_rounded, size: 15),
                label: Text(
                  dateFmt.format(selectedDateTime),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                onPressed: onPickTime,
                icon: const Icon(Icons.access_time_rounded, size: 15),
                label: Text(
                  timeFmt.format(selectedDateTime),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tag(AppPalette pal, String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active ? pal.primary.withValues(alpha: 0.18) : pal.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? pal.primary : pal.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: active ? pal.primary : pal.textSecondary,
          ),
        ),
      ),
    );
  }

  static Future<TimeOfDay?> pickTime24h(
    BuildContext context,
    DateTime initial,
  ) {
    return showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }
}
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a dialog to pick a month of the current year or of a previous year.
/// Returns the first day of the chosen month, or null if dismissed.
Future<DateTime?> showMonthPickerDialog({
  required BuildContext context,
  required DateTime initialMonth,
  int firstYear = 2000,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (context) => _MonthPickerDialog(
      initialMonth: initialMonth,
      firstYear: firstYear,
    ),
  );
}

class _MonthPickerDialog extends StatefulWidget {
  const _MonthPickerDialog({
    required this.initialMonth,
    required this.firstYear,
  });

  final DateTime initialMonth;
  final int firstYear;

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int _year = widget.initialMonth.year;
  final DateTime _now = DateTime.now();

  bool _isFuture(int year, int month) =>
      year > _now.year || (year == _now.year && month > _now.month);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final canGoBack = _year > widget.firstYear;
    final canGoForward = _year < _now.year;

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                IconButton(
                  tooltip: 'Previous year',
                  onPressed: canGoBack ? () => setState(() => _year--) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '$_year',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                IconButton(
                  tooltip: 'Next year',
                  onPressed: canGoForward ? () => setState(() => _year++) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2,
              children: List<Widget>.generate(12, (index) {
                final month = index + 1;
                final selected = _year == widget.initialMonth.year &&
                    month == widget.initialMonth.month;
                final disabled = _isFuture(_year, month);
                final label = DateFormat.MMM().format(DateTime(_year, month));
                return Material(
                  color: selected ? colors.primary : Colors.transparent,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: selected ? colors.primary : colors.outlineVariant,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: disabled
                        ? null
                        : () => Navigator.of(context).pop(DateTime(_year, month)),
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? colors.onPrimary
                              : disabled
                                  ? colors.onSurface.withValues(alpha: 0.38)
                                  : colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(
            DateTime(_now.year, _now.month),
          ),
          child: const Text('This month'),
        ),
      ],
    );
  }
}

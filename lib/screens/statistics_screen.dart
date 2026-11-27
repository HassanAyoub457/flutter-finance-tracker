import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/finance_provider.dart';

/// Full-page statistics for the selected month: savings, Whish balance and
/// spending per category.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final theme = Theme.of(context);
    final month = finance.selectedMonth;
    final previousMonth = DateTime(month.year, month.month - 1);

    final current = finance.savingsForMonth(month);
    final previous = finance.savingsForMonth(previousMonth);
    final difference = current - previous;

    final currency = NumberFormat.simpleCurrency(decimalDigits: 2);
    final monthFormat = DateFormat.yMMMM();

    final byCategory = finance.monthExpensesByCategory;
    final totalSpent = byCategory.values.fold<double>(0, (a, b) => a + b);

    Color? colorFor(double value) {
      if (value > 0) return Colors.green.shade700;
      if (value < 0) return Colors.red.shade700;
      return null;
    }

    Widget statRow(
      String label,
      String subtitle,
      double value, {
      bool signed = false,
    }) {
      final text = signed && value > 0
          ? '+${currency.format(value)}'
          : currency.format(value);
      return ListTile(
        title: Text(label),
        subtitle: Text(subtitle),
        trailing: Text(
          text,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: colorFor(value),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Statistics • ${monthFormat.format(month)}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          Card(
            child: Column(
              children: <Widget>[
                statRow('Current savings', monthFormat.format(month), current),
                const Divider(height: 1),
                statRow(
                  'Previous month savings',
                  monthFormat.format(previousMonth),
                  previous,
                ),
                const Divider(height: 1),
                statRow(
                  'Difference',
                  'Current vs previous month',
                  difference,
                  signed: true,
                ),
                const Divider(height: 1),
                statRow(
                  'Whish Money balance',
                  'All-time, from Whish transactions',
                  finance.whishBalance,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Spending by category',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                currency.format(totalSpent),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (byCategory.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('No expenses in this month.')),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: <Widget>[
                    for (final entry in byCategory.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${currency.format(entry.value)} '
                                  '(${(entry.value / totalSpent * 100).toStringAsFixed(0)}%)',
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: entry.value / totalSpent,
                                minHeight: 8,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

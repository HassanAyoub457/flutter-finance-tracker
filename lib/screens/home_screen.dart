import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/finance_transaction.dart';
import '../providers/finance_provider.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';

enum TransactionFilter { all, income, expense }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  TransactionFilter _filter = TransactionFilter.all;

  Future<void> _openAddTransaction() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => const AddTransactionSheet(),
    );
    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction added.')),
      );
    }
  }

  List<FinanceTransaction> _filtered(List<FinanceTransaction> transactions) {
    return switch (_filter) {
      TransactionFilter.all => transactions,
      TransactionFilter.income => transactions
          .where((transaction) => transaction.type == TransactionType.income)
          .toList(growable: false),
      TransactionFilter.expense => transactions
          .where((transaction) => transaction.type == TransactionType.expense)
          .toList(growable: false),
    };
  }

  Future<void> _delete(FinanceTransaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text('“${transaction.title}” will be permanently removed.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final removed =
        await context.read<FinanceProvider>().removeTransaction(transaction);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(removed
            ? 'Transaction deleted.'
            : 'The transaction could not be deleted.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finance Tracker'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Add transaction',
            onPressed: _openAddTransaction,
            icon: const Icon(Icons.add_circle_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddTransaction,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: Consumer<FinanceProvider>(
        builder: (context, finance, child) {
          final transactions = _filtered(finance.transactions);
          return Column(
            children: <Widget>[
              if (finance.errorMessage != null)
                MaterialBanner(
                  content: Text(finance.errorMessage!),
                  actions: <Widget>[
                    TextButton(
                      onPressed: finance.loadTransactions,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = constraints.maxWidth >= 760
                        ? (constraints.maxWidth - 16) / 3
                        : constraints.maxWidth >= 480
                            ? (constraints.maxWidth - 8) / 2
                            : constraints.maxWidth;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        SizedBox(
                          width: cardWidth,
                          child: SummaryCard(
                            label: 'Balance',
                            amount: finance.balance,
                            icon: Icons.account_balance_wallet_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: SummaryCard(
                            label: 'Income',
                            amount: finance.totalIncome,
                            icon: Icons.trending_up,
                            color: Colors.green.shade700,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: SummaryCard(
                            label: 'Expenses',
                            amount: finance.totalExpenses,
                            icon: Icons.trending_down,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Transactions',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    SegmentedButton<TransactionFilter>(
                      showSelectedIcon: false,
                      segments: const <ButtonSegment<TransactionFilter>>[
                        ButtonSegment(value: TransactionFilter.all, label: Text('All')),
                        ButtonSegment(
                          value: TransactionFilter.income,
                          label: Text('Income'),
                        ),
                        ButtonSegment(
                          value: TransactionFilter.expense,
                          label: Text('Expense'),
                        ),
                      ],
                      selected: <TransactionFilter>{_filter},
                      onSelectionChanged: (selection) {
                        setState(() => _filter = selection.first);
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: finance.isLoading && finance.transactions.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: finance.loadTransactions,
                        child: transactions.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: const <Widget>[
                                  SizedBox(height: 72),
                                  Icon(Icons.receipt_long_outlined, size: 64),
                                  SizedBox(height: 16),
                                  Center(
                                    child: Text(
                                      'No transactions in this view.',
                                      style: TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Center(
                                    child: Text('Tap Add to record your first one.'),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.only(bottom: 88),
                                itemCount: transactions.length,
                                itemBuilder: (context, index) {
                                  final transaction = transactions[index];
                                  return Dismissible(
                                    key: ValueKey(transaction.id),
                                    direction: DismissDirection.endToStart,
                                    confirmDismiss: (_) async {
                                      await _delete(transaction);
                                      return false;
                                    },
                                    background: Container(
                                      color: Theme.of(context).colorScheme.errorContainer,
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 24),
                                      child: const Icon(Icons.delete_outline),
                                    ),
                                    child: TransactionTile(
                                      transaction: transaction,
                                      onDelete: () => _delete(transaction),
                                    ),
                                  );
                                },
                              ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

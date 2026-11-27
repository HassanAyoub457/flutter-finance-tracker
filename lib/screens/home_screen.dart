import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/finance_transaction.dart';
import '../providers/finance_provider.dart';
import '../services/backup_service.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/month_picker_dialog.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';
import 'statistics_screen.dart';

enum TransactionFilter { all, income, expense }

enum _BackupAction { export, import }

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

  void _showStatistics() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const StatisticsScreen()),
    );
  }

  Future<void> _pickMonth() async {
    final finance = context.read<FinanceProvider>();
    final picked = await showMonthPickerDialog(
      context: context,
      initialMonth: finance.selectedMonth,
    );
    if (picked != null && mounted) {
      finance.selectMonth(picked);
    }
  }

  Future<void> _exportBackup() async {
    final finance = context.read<FinanceProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final json = BackupService.encode(finance.transactions);
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    try {
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save backup',
        fileName: 'finance_backup_$stamp.json',
        bytes: Uint8List.fromList(utf8.encode(json)),
        type: FileType.custom,
        allowedExtensions: <String>['json'],
      );
      if (savedPath == null) return; // The user cancelled.
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Backup saved (${finance.transactions.length} transactions).',
          ),
        ),
      );
    } catch (error) {
      debugPrint('Failed to export backup: $error');
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save the backup.')),
      );
    }
  }

  Future<void> _importBackup() async {
    final finance = context.read<FinanceProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final List<FinanceTransaction> imported;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
      final bytes = result?.files.single.bytes;
      if (result == null) return; // The user cancelled.
      if (bytes == null) throw const FormatException('Could not read the file.');
      imported = BackupService.decode(utf8.decode(bytes));
    } on FormatException {
      messenger.showSnackBar(
        const SnackBar(content: Text('That file is not a valid backup.')),
      );
      return;
    } catch (error) {
      debugPrint('Failed to read backup: $error');
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the backup file.')),
      );
      return;
    }
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore backup?'),
        content: Text(
          'This replaces your ${finance.transactions.length} current '
          'transactions with the ${imported.length} in the backup.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final restored = await finance.replaceAllTransactions(imported);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          restored
              ? 'Restored ${imported.length} transactions.'
              : 'The backup could not be restored.',
        ),
      ),
    );
  }

  void _toggleFilter(TransactionFilter filter) {
    // Tapping the active card again clears the filter.
    setState(() {
      _filter = _filter == filter ? TransactionFilter.all : filter;
    });
  }

  List<FinanceTransaction> _filtered(List<FinanceTransaction> transactions) {
    return switch (_filter) {
      TransactionFilter.all => transactions,
      TransactionFilter.income => transactions.where((transaction) => transaction.type == TransactionType.income).toList(growable: false),
      TransactionFilter.expense => transactions.where((transaction) => transaction.type == TransactionType.expense).toList(growable: false),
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
    final removed = await context.read<FinanceProvider>().removeTransaction(transaction);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(removed ? 'Transaction deleted.' : 'The transaction could not be deleted.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          DateFormat.yMMMM().format(
            context.select<FinanceProvider, DateTime>((f) => f.selectedMonth),
          ),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Choose month',
            onPressed: _pickMonth,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          IconButton(
            tooltip: 'Statistics',
            onPressed: _showStatistics,
            icon: const Icon(Icons.info_outline),
          ),
          PopupMenuButton<_BackupAction>(
            tooltip: 'More',
            onSelected: (action) {
              switch (action) {
                case _BackupAction.export:
                  _exportBackup();
                case _BackupAction.import:
                  _importBackup();
              }
            },
            itemBuilder: (context) => const <PopupMenuEntry<_BackupAction>>[
              PopupMenuItem(
                value: _BackupAction.export,
                child: ListTile(
                  leading: Icon(Icons.upload_file_outlined),
                  title: Text('Export backup'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _BackupAction.import,
                child: ListTile(
                  leading: Icon(Icons.download_outlined),
                  title: Text('Import backup'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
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
          final transactions = _filtered(finance.monthTransactions);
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
                child: Row(
                  spacing: 8,
                  children: <Widget>[
                    Expanded(
                      child: SummaryCard(
                        label: 'Income',
                        amount: finance.totalIncome,
                        icon: Icons.trending_up,
                        color: Colors.green.shade700,
                        selected: _filter == TransactionFilter.income,
                        onTap: () => _toggleFilter(TransactionFilter.income),
                      ),
                    ),
                    Expanded(
                      child: SummaryCard(
                        label: 'Expenses',
                        amount: finance.totalExpenses,
                        icon: Icons.trending_down,
                        color: Colors.red.shade700,
                        selected: _filter == TransactionFilter.expense,
                        onTap: () => _toggleFilter(TransactionFilter.expense),
                      ),
                    ),
                    Expanded(
                      child: SummaryCard(
                        label: 'Balance',
                        amount: finance.balance,
                        icon: Icons.account_balance_wallet_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        selected: _filter == TransactionFilter.all,
                        onTap: () => setState(() => _filter = TransactionFilter.all),
                      ),
                    ),
                  ],
                ),
              ),
              // Text(
              //   'Transactions',
              //   style: Theme.of(context).textTheme.titleLarge?.copyWith(
              //         fontWeight: FontWeight.w700,
              //       ),
              // ),
              const SizedBox(height: 8),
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
                                    child: Text('Tap Add to record one, or pick another month.'),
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

import 'dart:convert';

import '../models/finance_transaction.dart';

/// Converts transactions to and from the JSON backup file format.
class BackupService {
  const BackupService._();

  static const int formatVersion = 1;

  static String encode(List<FinanceTransaction> transactions) {
    final payload = <String, Object?>{
      'app': 'personal_finance_tracker',
      'version': formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'transactions': <Map<String, Object?>>[
        for (final transaction in transactions)
          Map<String, Object?>.of(transaction.toMap())..remove('id'),
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Throws a [FormatException] if [source] is not a valid backup.
  static List<FinanceTransaction> decode(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic> ||
          decoded['app'] != 'personal_finance_tracker') {
        throw const FormatException('Not a finance tracker backup.');
      }
      final version = decoded['version'];
      if (version is! int || version > formatVersion) {
        throw const FormatException('Unsupported backup version.');
      }
      final rows = decoded['transactions'];
      if (rows is! List) {
        throw const FormatException('Backup has no transactions.');
      }
      return rows.map((row) {
        final transaction =
            FinanceTransaction.fromMap(Map<String, Object?>.from(row as Map));
        if (transaction.amount <= 0 || transaction.title.trim().isEmpty) {
          throw const FormatException('Invalid transaction in backup.');
        }
        return transaction;
      }).toList(growable: false);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException('Backup file is corrupted.');
    }
  }
}

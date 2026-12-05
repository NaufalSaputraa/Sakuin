import '../../../services/ml/parsed_transaction.dart';
import '../../transactions/domain/transaction_model.dart';

class PendingMutationModel {
  final int id;
  final String packageName;
  final String sourceTitle;
  final String rawText;
  final String parsedTitle;
  final double? parsedAmount;
  final TransactionType parsedType;
  final String? parsedWalletProvider;
  final String? parsedCategoryKey;
  final String status;
  final DateTime receivedAt;
  final DateTime createdAt;

  const PendingMutationModel({
    required this.id,
    required this.packageName,
    required this.sourceTitle,
    required this.rawText,
    required this.parsedTitle,
    this.parsedAmount,
    required this.parsedType,
    this.parsedWalletProvider,
    this.parsedCategoryKey,
    required this.status,
    required this.receivedAt,
    required this.createdAt,
  });

  ParsedTransaction toParsedTransaction() {
    return ParsedTransaction(
      amount: parsedAmount,
      title: parsedTitle,
      merchant: sourceTitle.isNotEmpty ? sourceTitle : null,
      categoryKey: parsedCategoryKey,
      walletProvider: parsedWalletProvider,
      transactionType: parsedType,
      rawInput: rawText,
      confidence: 0.85,
    );
  }
}

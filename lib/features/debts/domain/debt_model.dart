enum DebtType {
  payable,
  receivable;

  static DebtType fromString(String value) {
    return value == 'receivable' ? DebtType.receivable : DebtType.payable;
  }

  String toDbString() => name;
}

class DebtModel {
  final int id;
  final String personName;
  final DebtType debtType;
  final double totalAmount;
  final double paidAmount;
  final int? walletId;
  final String? note;
  final DateTime? dueDate;
  final bool isSettled;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DebtModel({
    required this.id,
    required this.personName,
    required this.debtType,
    required this.totalAmount,
    required this.paidAmount,
    this.walletId,
    this.note,
    this.dueDate,
    required this.isSettled,
    required this.createdAt,
    required this.updatedAt,
  });

  double get remainingAmount =>
      (totalAmount - paidAmount).clamp(0.0, double.infinity);

  double get progress =>
      totalAmount > 0 ? (paidAmount / totalAmount).clamp(0.0, 1.0) : 0.0;

  bool get isOverdue =>
      !isSettled &&
      dueDate != null &&
      dueDate!.isBefore(
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day),
      );

  DebtModel copyWith({
    int? id,
    String? personName,
    DebtType? debtType,
    double? totalAmount,
    double? paidAmount,
    int? walletId,
    String? note,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? isSettled,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DebtModel(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      debtType: debtType ?? this.debtType,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      walletId: walletId ?? this.walletId,
      note: note ?? this.note,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      isSettled: isSettled ?? this.isSettled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class DebtPaymentModel {
  final int id;
  final int debtId;
  final double amount;
  final int? walletId;
  final bool syncedToWallet;
  final String? note;
  final DateTime paidAt;

  const DebtPaymentModel({
    required this.id,
    required this.debtId,
    required this.amount,
    this.walletId,
    required this.syncedToWallet,
    this.note,
    required this.paidAt,
  });
}

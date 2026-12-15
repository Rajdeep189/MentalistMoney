class SavingsBox {
  const SavingsBox({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    this.iconCode = 'savings',
    this.tagColor = 0xFF2F74FF,
    this.linkedAccountId,
  });

  final String id;
  final String name;
  /// Monetary amounts use integer minor currency units (paise, cents, etc.).
  final int targetAmount;
  final int savedAmount;
  final String iconCode;
  final int tagColor;
  final String? linkedAccountId;

  double get progress => targetAmount <= 0
      ? 0
      : (savedAmount / targetAmount).clamp(0, 1).toDouble();

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'target_amount': targetAmount,
        'saved_amount': savedAmount,
        'icon_code': iconCode,
        'tag_color': tagColor,
        'linked_account_id': linkedAccountId,
      };

  factory SavingsBox.fromMap(Map<String, Object?> map) => SavingsBox(
        id: map['id'] as String,
        name: map['name'] as String? ?? 'Savings box',
        targetAmount: (map['target_amount'] as num?)?.toInt() ?? 0,
        savedAmount: (map['saved_amount'] as num?)?.toInt() ?? 0,
        iconCode: map['icon_code'] as String? ?? 'savings',
        tagColor: (map['tag_color'] as num?)?.toInt() ?? 0xFF2F74FF,
        linkedAccountId: map['linked_account_id'] as String?,
      );

  SavingsBox copyWith({
    String? id,
    String? name,
    int? targetAmount,
    int? savedAmount,
    String? iconCode,
    int? tagColor,
    String? linkedAccountId,
    bool clearLinkedAccount = false,
  }) => SavingsBox(
        id: id ?? this.id,
        name: name ?? this.name,
        targetAmount: targetAmount ?? this.targetAmount,
        savedAmount: savedAmount ?? this.savedAmount,
        iconCode: iconCode ?? this.iconCode,
        tagColor: tagColor ?? this.tagColor,
        linkedAccountId: clearLinkedAccount
            ? null
            : linkedAccountId ?? this.linkedAccountId,
      );
}

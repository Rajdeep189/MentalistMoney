class VirtualCard {
  const VirtualCard({required this.id, required this.accountId, required this.label, required this.lastFour, required this.status});
  final String id;
  final String accountId;
  final String label;
  final String lastFour;
  final String status;
  Map<String, Object?> toMap() => {
    'id': id,
    'account_id': accountId,
    'label': label,
    'last_four': lastFour,
    'status': status,
  };
  factory VirtualCard.fromMap(Map<String, Object?> map) => VirtualCard(
    id: map['id'] as String,
    accountId: map['account_id'] as String,
    label: map['label'] as String,
    lastFour: map['last_four'] as String,
    status: map['status'] as String,
  );
  VirtualCard copyWith({String? id, String? accountId, String? label, String? lastFour, String? status}) => VirtualCard(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    label: label ?? this.label,
    lastFour: lastFour ?? this.lastFour,
    status: status ?? this.status,
  );
}

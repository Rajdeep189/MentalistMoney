class UserProfile {
  const UserProfile({required this.id, required this.displayName});
  final String id;
  final String displayName;
  Map<String, Object?> toMap() => {
    'id': id,
    'display_name': displayName,
  };
  factory UserProfile.fromMap(Map<String, Object?> map) => UserProfile(
    id: map['id'] as String,
    displayName: map['display_name'] as String,
  );
  UserProfile copyWith({String? id, String? displayName}) => UserProfile(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
  );
}

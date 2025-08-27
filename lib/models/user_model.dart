class UserModel {
  final String id;
  final String? wakatimeId;
  final String name;
  final String email;
  final String? avatarUrl;
  final String? accessToken;
  final String? refreshToken;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    this.wakatimeId,
    required this.name,
    required this.email,
    this.avatarUrl,
    this.accessToken,
    this.refreshToken,
    required this.createdAt,
    required this.updatedAt,
  });

  // Create UserModel from JSON (Supabase response)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      wakatimeId: json['wakatime_id'] as String?,
      name: json['name'] as String,
      email: json['email'] as String,
      avatarUrl: json['avatar_url'] as String?,
      accessToken: json['access_token'] as String?,
      refreshToken: json['refresh_token'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  // Convert UserModel to JSON for Supabase operations
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'wakatime_id': wakatimeId,
      'name': name,
      'email': email,
      'avatar_url': avatarUrl,
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Create a copy with updated fields
  UserModel copyWith({
    String? id,
    String? wakatimeId,
    String? name,
    String? email,
    String? avatarUrl,
    String? accessToken,
    String? refreshToken,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      wakatimeId: wakatimeId ?? this.wakatimeId,
      name: name ?? this.name,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Check if user has WakaTime integration
  bool get hasWakatimeIntegration => 
      wakatimeId != null && accessToken != null;

  // Get display name (fallback to email if name is empty)
  String get displayName => name.isNotEmpty ? name : email;

  // Get initials for avatar fallback
  String get initials {
    final nameParts = displayName.split(' ');
    if (nameParts.isEmpty) return 'U';
    if (nameParts.length == 1) return nameParts[0][0].toUpperCase();
    return '${nameParts[0][0]}${nameParts[1][0]}'.toUpperCase();
  }

  @override
  String toString() {
    return 'UserModel(id: $id, name: $name, email: $email, hasWakatime: $hasWakatimeIntegration)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
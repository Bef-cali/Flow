/// WakaTime OAuth token model
class WakaTimeTokens {
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  final DateTime expiresAt;
  final String scope;

  WakaTimeTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.expiresAt,
    required this.scope,
  });

  factory WakaTimeTokens.fromJson(Map<String, dynamic> json) {
    final expiresIn = json['expires_in'] as int? ?? 3600;
    return WakaTimeTokens(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      expiresIn: expiresIn,
      expiresAt: DateTime.now().add(Duration(seconds: expiresIn)),
      scope: json['scope'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_in': expiresIn,
    'expires_at': expiresAt.toIso8601String(),
    'scope': scope,
  };

  /// Check if the token is expired or will expire soon (within 5 minutes)
  bool get isExpired {
    return DateTime.now().isAfter(expiresAt.subtract(const Duration(minutes: 5)));
  }
}

/// WakaTime user model
class WakaTimeUser {
  final String id;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String timezone;
  final DateTime createdAt;
  final DateTime? lastHeartbeatAt;

  WakaTimeUser({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    required this.timezone,
    required this.createdAt,
    this.lastHeartbeatAt,
  });

  factory WakaTimeUser.fromJson(Map<String, dynamic> json) {
    return WakaTimeUser(
      id: (json['id'] as String?) ?? '',
      username: (json['username'] as String?) ?? 'unknown',
      displayName: (json['display_name'] as String?) ?? 
                   (json['full_name'] as String?) ?? 
                   (json['username'] as String?) ?? 'Unknown User',
      avatarUrl: json['photo'] as String?,
      timezone: (json['timezone'] as String?) ?? 'UTC',
      createdAt: json['created_at'] != null 
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
      lastHeartbeatAt: json['last_heartbeat_at'] != null 
          ? DateTime.tryParse(json['last_heartbeat_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'display_name': displayName,
    'photo': avatarUrl,
    'timezone': timezone,
    'created_at': createdAt.toIso8601String(),
    'last_heartbeat_at': lastHeartbeatAt?.toIso8601String(),
  };
}

/// WakaTime project model
class WakaTimeProject {
  final String id;
  final String name;
  final String? repository;
  final DateTime? lastHeartbeatAt;
  final Duration totalTime;
  final int badgeId;

  WakaTimeProject({
    required this.id,
    required this.name,
    this.repository,
    this.lastHeartbeatAt,
    required this.totalTime,
    required this.badgeId,
  });

  factory WakaTimeProject.fromJson(Map<String, dynamic> json) {
    final totalSeconds = json['total_seconds'] as num? ?? 0;
    return WakaTimeProject(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Unknown Project',
      repository: json['repository'] as String?,
      lastHeartbeatAt: json['last_heartbeat_at'] != null
          ? DateTime.tryParse(json['last_heartbeat_at'] as String)
          : null,
      totalTime: Duration(seconds: totalSeconds.toInt()),
      badgeId: json['badge_id'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'repository': repository,
    'last_heartbeat_at': lastHeartbeatAt?.toIso8601String(),
    'total_seconds': totalTime.inSeconds,
    'badge_id': badgeId,
  };
}

/// WakaTime language model
class WakaTimeLanguage {
  final String name;
  final Duration totalTime;
  final double percent;
  final String? color;

  WakaTimeLanguage({
    required this.name,
    required this.totalTime,
    required this.percent,
    this.color,
  });

  factory WakaTimeLanguage.fromJson(Map<String, dynamic> json) {
    final totalSeconds = json['total_seconds'] as num? ?? 0;
    return WakaTimeLanguage(
      name: (json['name'] as String?) ?? 'Unknown',
      totalTime: Duration(seconds: totalSeconds.toInt()),
      percent: (json['percent'] as num? ?? 0).toDouble(),
      color: json['color'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'total_seconds': totalTime.inSeconds,
    'percent': percent,
    'color': color,
  };
}

/// WakaTime editor model
class WakaTimeEditor {
  final String name;
  final Duration totalTime;
  final double percent;

  WakaTimeEditor({
    required this.name,
    required this.totalTime,
    required this.percent,
  });

  factory WakaTimeEditor.fromJson(Map<String, dynamic> json) {
    final totalSeconds = json['total_seconds'] as num? ?? 0;
    return WakaTimeEditor(
      name: (json['name'] as String?) ?? 'Unknown',
      totalTime: Duration(seconds: totalSeconds.toInt()),
      percent: (json['percent'] as num? ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'total_seconds': totalTime.inSeconds,
    'percent': percent,
  };
}

/// WakaTime daily summary model
class WakaTimeDailySummary {
  final DateTime date;
  final Duration grandTotal;
  final List<WakaTimeLanguage> languages;
  final List<WakaTimeProject> projects;
  final List<WakaTimeEditor> editors;

  WakaTimeDailySummary({
    required this.date,
    required this.grandTotal,
    required this.languages,
    required this.projects,
    required this.editors,
  });

  factory WakaTimeDailySummary.fromJson(Map<String, dynamic> json) {
    // Safely extract grand total seconds
    final grandTotal = json['grand_total'] as Map<String, dynamic>?;
    final totalSeconds = grandTotal != null 
        ? (grandTotal['total_seconds'] as num? ?? 0).toInt()
        : 0;

    // Safely extract date from range
    final range = json['range'] as Map<String, dynamic>?;
    final dateString = range?['date'] as String?;
    final date = dateString != null 
        ? DateTime.parse(dateString)
        : DateTime.now(); // Fallback to today if date is missing

    return WakaTimeDailySummary(
      date: date,
      grandTotal: Duration(seconds: totalSeconds),
      languages: (json['languages'] as List<dynamic>? ?? [])
          .where((lang) => lang is Map<String, dynamic>)
          .map((lang) => WakaTimeLanguage.fromJson(lang as Map<String, dynamic>))
          .toList(),
      projects: (json['projects'] as List<dynamic>? ?? [])
          .where((project) => project is Map<String, dynamic>)
          .map((project) => WakaTimeProject.fromJson(project as Map<String, dynamic>))
          .toList(),
      editors: (json['editors'] as List<dynamic>? ?? [])
          .where((editor) => editor is Map<String, dynamic>)
          .map((editor) => WakaTimeEditor.fromJson(editor as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Create an empty summary for a date with no data
  factory WakaTimeDailySummary.empty(DateTime date) {
    return WakaTimeDailySummary(
      date: date,
      grandTotal: Duration.zero,
      languages: [],
      projects: [],
      editors: [],
    );
  }

  Map<String, dynamic> toJson() => {
    'range': {'date': date.toIso8601String().split('T')[0]},
    'grand_total': {'total_seconds': grandTotal.inSeconds},
    'languages': languages.map((lang) => lang.toJson()).toList(),
    'projects': projects.map((project) => project.toJson()).toList(),
    'editors': editors.map((editor) => editor.toJson()).toList(),
  };

  /// Get the total time in minutes for easy storage in database
  int get totalMinutes => grandTotal.inMinutes;

  /// Check if this summary has any tracked time
  bool get hasData => grandTotal.inSeconds > 0;
}
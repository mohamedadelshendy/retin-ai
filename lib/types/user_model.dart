/// Authenticated user profile.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.organization,
    this.role = 'Screening User',
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String? organization;
  final String role;
  final DateTime? createdAt;

  UserProfile copyWith({
    String? fullName,
    String? email,
    String? organization,
    String? role,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      organization: organization ?? this.organization,
      role: role ?? this.role,
      createdAt: createdAt,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['full_name'] ?? json['name'] ?? '')
          .toString(),
      email: (json['email'] ?? '').toString(),
      organization: json['organization']?.toString(),
      role: (json['role'] ?? 'Screening User').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'organization': organization,
        'role': role,
        'createdAt': createdAt?.toIso8601String(),
      };
}

/// Active authentication session.
class AuthSession {
  const AuthSession({
    required this.user,
    required this.isAuthenticated,
    this.isGuestLocalMode = false,
  });

  final UserProfile user;
  final bool isAuthenticated;
  final bool isGuestLocalMode;
}

/// User application preferences persisted locally.
class AppPreferences {
  const AppPreferences({
    this.hasCompletedOnboarding = false,
    this.demonstrationMode = false,
    this.sendImagesToServer = false,
    this.saveAnalysisHistory = true,
    this.notificationsEnabled = true,
    this.languageCode = 'en',
    this.darkMode = true,
    this.backendBaseUrl = '',
    this.geminiModel = 'gemini-3.5-flash-lite',
    this.useGeminiFallback = true,
  });

  final bool hasCompletedOnboarding;
  final bool demonstrationMode;
  final bool sendImagesToServer;
  final bool saveAnalysisHistory;
  final bool notificationsEnabled;
  final String languageCode;
  final bool darkMode;
  final String backendBaseUrl;
  final String geminiModel;
  final bool useGeminiFallback;

  AppPreferences copyWith({
    bool? hasCompletedOnboarding,
    bool? demonstrationMode,
    bool? sendImagesToServer,
    bool? saveAnalysisHistory,
    bool? notificationsEnabled,
    String? languageCode,
    bool? darkMode,
    String? backendBaseUrl,
    String? geminiModel,
    bool? useGeminiFallback,
  }) {
    return AppPreferences(
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      demonstrationMode: demonstrationMode ?? this.demonstrationMode,
      sendImagesToServer: sendImagesToServer ?? this.sendImagesToServer,
      saveAnalysisHistory: saveAnalysisHistory ?? this.saveAnalysisHistory,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      languageCode: languageCode ?? this.languageCode,
      darkMode: darkMode ?? this.darkMode,
      backendBaseUrl: backendBaseUrl ?? this.backendBaseUrl,
      geminiModel: geminiModel ?? this.geminiModel,
      useGeminiFallback: useGeminiFallback ?? this.useGeminiFallback,
    );
  }
}

/// Immutable model holding demo user profile details and notification settings.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.mobile,
    required this.highRiskAlerts,
    required this.mediumRiskAlerts,
    required this.weeklySummary,
  });

  final String name;
  final String email;
  final String mobile;
  final bool highRiskAlerts;
  final bool mediumRiskAlerts;
  final bool weeklySummary;

  /// Computes up to 2 uppercase initials from [name] for the profile avatar.
  String get initials {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'U';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Returns a new [UserProfile] with selected fields updated.
  UserProfile copyWith({
    String? name,
    String? email,
    String? mobile,
    bool? highRiskAlerts,
    bool? mediumRiskAlerts,
    bool? weeklySummary,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      mobile: mobile ?? this.mobile,
      highRiskAlerts: highRiskAlerts ?? this.highRiskAlerts,
      mediumRiskAlerts: mediumRiskAlerts ?? this.mediumRiskAlerts,
      weeklySummary: weeklySummary ?? this.weeklySummary,
    );
  }
}

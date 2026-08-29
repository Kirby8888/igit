class GoogleAuthProfile {
  const GoogleAuthProfile({
    required this.accessToken,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.displayName,
  });

  final String accessToken;
  final String email;
  final String firstName;
  final String lastName;
  final String? displayName;
}

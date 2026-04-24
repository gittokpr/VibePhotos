class GcpConfig {
  final String projectId;
  final String bucketName;
  final String clientId;
  final String? refreshToken;
  final String? accessToken;
  final DateTime? accessTokenExpiry;

  const GcpConfig({
    required this.projectId,
    required this.bucketName,
    required this.clientId,
    this.refreshToken,
    this.accessToken,
    this.accessTokenExpiry,
  });

  bool get isValid =>
      projectId.isNotEmpty &&
      bucketName.isNotEmpty &&
      clientId.isNotEmpty &&
      refreshToken != null &&
      refreshToken!.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'bucketName': bucketName,
        'clientId': clientId,
        'refreshToken': refreshToken,
        'accessToken': accessToken,
        'accessTokenExpiry': accessTokenExpiry?.toIso8601String(),
      };

  factory GcpConfig.fromJson(Map<String, dynamic> json) => GcpConfig(
        projectId: json['projectId'] as String,
        bucketName: json['bucketName'] as String,
        clientId: json['clientId'] as String,
        refreshToken: json['refreshToken'] as String?,
        accessToken: json['accessToken'] as String?,
        accessTokenExpiry: json['accessTokenExpiry'] != null
            ? DateTime.parse(json['accessTokenExpiry'] as String)
            : null,
      );
}

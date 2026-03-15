
class GcpConfig {
  final String projectId;
  final String bucketName;
  final String serviceAccountJson; // Full JSON key contents

  const GcpConfig({
    required this.projectId,
    required this.bucketName,
    required this.serviceAccountJson,
  });

  bool get isValid =>
      projectId.isNotEmpty &&
      bucketName.isNotEmpty &&
      serviceAccountJson.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'bucketName': bucketName,
        'serviceAccountJson': serviceAccountJson,
      };

  factory GcpConfig.fromJson(Map<String, dynamic> json) => GcpConfig(
        projectId: json['projectId'] as String,
        bucketName: json['bucketName'] as String,
        serviceAccountJson: json['serviceAccountJson'] as String,
      );
}

class PlaybackModel {
  final String lessonId;
  final String kind;
  final String mimeType;
  final int sizeBytes;
  final int durationSeconds;
  final String? url;
  final String? hlsUrl;
  final String? urlExpiresAt;
  final int resumeAtSeconds;

  const PlaybackModel({
    required this.lessonId,
    required this.kind,
    required this.mimeType,
    this.sizeBytes = 0,
    this.durationSeconds = 0,
    this.url,
    this.hlsUrl,
    this.urlExpiresAt,
    this.resumeAtSeconds = 0,
  });

  String get playableUrl {
    final direct = (url ?? '').trim();
    if (direct.isNotEmpty) return direct;
    return (hlsUrl ?? '').trim();
  }

  factory PlaybackModel.fromJson(Map<String, dynamic> json) {
    return PlaybackModel(
      lessonId: (json['lessonId'] ?? '').toString(),
      kind: (json['kind'] ?? '').toString(),
      mimeType: (json['mimeType'] ?? '').toString(),
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      url: json['url']?.toString(),
      hlsUrl: json['hlsUrl']?.toString(),
      urlExpiresAt: json['urlExpiresAt']?.toString(),
      resumeAtSeconds: (json['resumeAtSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}
class YoutubeVideo {
  final String title;
  final String thumbnailUrl;
  final String videoId;
  final String date;

  YoutubeVideo({
    required this.title,
    required this.thumbnailUrl,
    required this.videoId,
    required this.date,
  });

  factory YoutubeVideo.fromJson(Map<String, dynamic> json) {
    return YoutubeVideo(
      title: json['title'] ?? '',
      thumbnailUrl: json['thumbnailUrl'] ?? '',
      videoId: json['videoId'] ?? json['id'] ?? '',
      date: json['date'] ?? '',
    );
  }
}

/*class YoutubeVideo {
  final String title;
  final String description;
  final String thumbnailUrl;
  final String videoId;

  YoutubeVideo({
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.videoId,
  });

  // Transforme le JSON de l'API YouTube en objet Flutter
  factory YoutubeVideo.fromJson(Map<String, dynamic> json) {
    final snippet = json['snippet'] ?? {};
    final resourceId = snippet['resourceId'] ?? {};
    final thumbnails = snippet['thumbnails'] ?? {};

    // Récupère la meilleure image disponible
    final thumbUrl =
        thumbnails['maxres']?['url'] ??
        thumbnails['high']?['url'] ??
        thumbnails['default']?['url'] ??
        '';

    return YoutubeVideo(
      title: snippet['title'] ?? '',
      description: snippet['description'] ?? '',
      thumbnailUrl: thumbUrl,
      videoId: resourceId['videoId'] ?? '',
    );
  }
}*/

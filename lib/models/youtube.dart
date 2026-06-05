class YoutubeVideo {
  final String id;
  final String title;
  final String thumbnailUrl;
  final DateTime publishedAt;
  final String channelTitle;

  YoutubeVideo({
    required this.id,
    required this.title,
    required this.thumbnailUrl,
    required this.publishedAt,
    required this.channelTitle,
  });

  factory YoutubeVideo.fromJson(Map<String, dynamic> json) {
    final snippet = json['snippet'];
    String videoId = '';
    if (json['id'] is Map) {
      videoId = json['id']['videoId'] ?? '';
    } else if (snippet['resourceId'] != null) {
      videoId = snippet['resourceId']['videoId'] ?? '';
    } else {
      videoId = json['id'] ?? '';
    }

    final thumbnails = snippet['thumbnails'];
    String url =
        thumbnails['maxres']?['url'] ??
        thumbnails['high']?['url'] ??
        thumbnails['medium']?['url'] ??
        '';

    return YoutubeVideo(
      id: videoId,
      title: snippet['title'] ?? '',
      thumbnailUrl: url,
      publishedAt: DateTime.parse(snippet['publishedAt']),
      channelTitle: snippet['channelTitle'] ?? '',
    );
  }
}

class YoutubePlaylist {
  final String id;
  final String title;
  List<YoutubeVideo> videos;

  YoutubePlaylist({
    required this.id,
    required this.title,
    this.videos = const [],
  });

  factory YoutubePlaylist.fromJson(Map<String, dynamic> json) {
    return YoutubePlaylist(
      id: json['id'] ?? '',
      title: json['snippet']?['title'] ?? '',
      videos: [],
    );
  }
}

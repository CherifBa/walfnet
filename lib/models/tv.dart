class YoutubeVideo {
  final String id;
  final String title;
  final String thumbnailUrl;
  final String date;

  YoutubeVideo({
    required this.id,
    required this.title,
    required this.thumbnailUrl,
    required this.date,
  });

  factory YoutubeVideo.fromJson(Map<String, dynamic> json) {
    final snippet = json['snippet'] ?? {};
    final thumbnails = snippet['thumbnails'] ?? {};

    String imgUrl =
        thumbnails['high']?['url'] ??
        thumbnails['medium']?['url'] ??
        thumbnails['default']?['url'] ??
        '';

    String videoId = snippet['resourceId']?['videoId'] ?? '';

    String publishedDate = snippet['publishedAt'] != null
        ? snippet['publishedAt'].toString().substring(0, 10)
        : '';

    return YoutubeVideo(
      id: videoId,
      title: snippet['title'] ?? '',
      thumbnailUrl: imgUrl,
      date: publishedDate,
    );
  }
}

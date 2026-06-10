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

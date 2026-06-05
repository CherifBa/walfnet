import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/tv.dart';

class TvService {
  final String _apiKey = "VOTRE_CLE_API_YOUTUBE";

  Future<List<Map<String, dynamic>>> fetchTvCategories() async {
    return [
      {"name": "MATINAL", "playlistId": "PL0OucuwDrrkJH2Q6kNlSK_YT3fSAoUZ6D"},
      {
        "name": "CLASSE AFFAIRE",
        "playlistId": "PL0OucuwDrrkJ1cJ7ITC-fBcEI4HPRohZD",
      },
      {"name": "SAF SAP", "playlistId": "PL0OucuwDrrkLuURotfEtVJaH6v1Kux42o"},
      {"name": "SPORT", "playlistId": "PL6Nn8m0OunbsfXo7H_jX0Y9C7mY1mB4Yk"},
      {"name": "CULTURE", "playlistId": "PL6Nn8m0OunbuZo7H_jX0Y9C7mY1mB4Yk"},
    ];
  }

  Future<List<YoutubeVideo>> fetchVideosByPlaylist(String playlistId) async {
    final String url =
        "https://www.googleapis.com/youtube/v3/playlistItems"
        "?part=snippet"
        "&maxResults=20"
        "&playlistId=$playlistId"
        "&key=$_apiKey";

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> items = data['items'] ?? [];

        return items.map((item) => YoutubeVideo.fromJson(item)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}

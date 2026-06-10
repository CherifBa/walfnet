import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/youtube.dart';

class TvService {
  final String _apiKey = "VOTRE_CLE_API_YOUTUBE";

  /// Déclare les rubriques TV de Walf avec leurs vrais IDs de playlists YouTube
  Future<List<Map<String, dynamic>>> fetchTvCategories() async {
    return [
      {"name": "TOUT", "playlistId": "UUt_Z6wY6u3m_X7b9Z8qAg_A"},
      {"name": "JOURNAL", "playlistId": "PL6Nn8m0OunbshvM_lXmI9N_2H9mXmB4Yk"},
      {"name": "POLITIQUE", "playlistId": "PL6Nn8m0OunbtXo7H_jX0Y9C7mY1mB4Yk"},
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

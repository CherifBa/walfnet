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


/*import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/youtube.dart';

class YoutubeService {
  static const String _baseUrl = 'https://www.googleapis.com/youtube/v3';
  static const String _apiKey = 'VOTRE_CLE_API_YOUTUBE';
  static const String _channelId = 'UC_vO_0v5q8c56V0U2wV3tXQ'; 

  // 1. Récupérer la toute dernière vidéo publiée
  Future<YoutubeVideo?> fetchLatestVideo() async {
    final url = Uri.parse(
      '$_baseUrl/search?key=$_apiKey&channelId=$_channelId&part=snippet&order=date&maxResults=1&type=video',
    );
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['items'] != null && data['items'].isNotEmpty) {
          return YoutubeVideo.fromJson(data['items'][0]);
        }
      }
    } catch (e) {
      print('Erreur fetchLatestVideo: $e');
    }
    return null;
  }

  // 2. Récupérer les playlists de la chaîne
  Future<List<YoutubePlaylist>> fetchPlaylists() async {
    final url = Uri.parse(
      '$_baseUrl/playlists?key=$_apiKey&channelId=$_channelId&part=snippet&maxResults=5',
    );
    List<YoutubePlaylist> playlists = [];
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        for (var item in data['items']) {
          playlists.add(YoutubePlaylist.fromJson(item));
        }
      }
    } catch (e) {
      print('Erreur fetchPlaylists: $e');
    }
    return playlists;
  }

  // 3. Récupérer les vidéos à l'intérieur d'une playlist donnée
  Future<List<YoutubeVideo>> fetchPlaylistVideos(String playlistId) async {
    final url = Uri.parse(
      '$_baseUrl/playlistItems?key=$_apiKey&playlistId=$playlistId&part=snippet&maxResults=8',
    );
    List<YoutubeVideo> videos = [];
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        for (var item in data['items']) {
          videos.add(YoutubeVideo.fromJson(item));
        }
      }
    } catch (e) {
      print('Erreur fetchPlaylistVideos: $e');
    }
    return videos;
  }
}
*/
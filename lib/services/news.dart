import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/articles.dart';

class NewsService {
  final String baseUrl = "https://walf-groupe.com/wp-json/wp/v2";

  final Map<String, int> _categoryCache = {};

  Future<List<Map<String, dynamic>>> fetchDomains() async {
    return [
      {"id": 0, "name": "À LA UNE", "slug": "actualites"},
      {"id": 0, "name": "POLITIQUE", "slug": "politique"},
      {"id": 0, "name": "SPORT", "slug": "sport"},
      {"id": 0, "name": "SOCIÉTÉ", "slug": "societe"},
      {"id": 0, "name": "INTERNATIONAL", "slug": "international"},
      {"id": 0, "name": "PEOPLE & CULTURE", "slug": "people"},
      {"id": 0, "name": "ÉCONOMIE", "slug": "economie"},
    ];
  }

  Future<List<Article>> fetchArticlesByDomain(
    Map<String, dynamic> domain, {
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      String slug = domain['slug'] ?? '';
      String endpoint;

      if (slug == 'actualites') {
        endpoint = "$baseUrl/posts?page=$page&per_page=$perPage&_embed=true";
      } else {
        int? dynamicId;

        if (_categoryCache.containsKey(slug)) {
          dynamicId = _categoryCache[slug];
        } else {
          final catUrl = "$baseUrl/categories?slug=$slug";
          final catResponse = await http.get(Uri.parse(catUrl));

          if (catResponse.statusCode == 200) {
            List<dynamic> catData = json.decode(catResponse.body);
            if (catData.isNotEmpty) {
              dynamicId = catData[0]['id'];
              if (dynamicId != null) {
                _categoryCache[slug] = dynamicId;
              }
            }
          }
        }

        // 🛠️ Étape 3 : Construction de l'endpoint final paginé
        if (dynamicId != null) {
          endpoint =
              "$baseUrl/posts?categories=$dynamicId&page=$page&per_page=$perPage&_embed=true";
        } else {
          endpoint =
              "$baseUrl/posts?search=$slug&page=$page&per_page=$perPage&_embed=true";
        }
      }

      final response = await http.get(Uri.parse(endpoint));

      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);

        return data.map((post) => Article.fromJson(post)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}

/*import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/articles.dart';

class NewsService {
  final String baseUrl = "https://walf-groupe.com/wp-json/wp/v2";

  Future<List<Map<String, dynamic>>> fetchDomains() async {
    return [
      {"id": 0, "name": "À LA UNE", "slug": "actualites"},
      {"id": 0, "name": "POLITIQUE", "slug": "politique"},
      {"id": 0, "name": "SPORT", "slug": "sport"},
      {"id": 0, "name": "SOCIÉTÉ", "slug": "societe"},
      {"id": 0, "name": "INTERNATIONAL", "slug": "international"},
      {"id": 0, "name": "PEOPLE & CULTURE", "slug": "people"},
      {"id": 0, "name": "ÉCONOMIE", "slug": "economie"},
    ];
  }

  Future<List<Article>> fetchArticlesByDomain(
    Map<String, dynamic> domain, {
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      String slug = domain['slug'] ?? '';
      String endpoint;

      if (slug == 'actualites') {
        endpoint = "$baseUrl/posts?page=$page&per_page=$perPage&_embed=true";
      } else {
        // 2. GESTION DES AUTRES DOMAINES
        final catUrl = "$baseUrl/categories?slug=$slug";
        final catResponse = await http.get(Uri.parse(catUrl));

        int? dynamicId;
        if (catResponse.statusCode == 200) {
          List<dynamic> catData = json.decode(catResponse.body);
          if (catData.isNotEmpty) {
            dynamicId = catData[0]['id'];
          }
        }

        if (dynamicId != null) {
          endpoint =
              "$baseUrl/posts?categories=$dynamicId&page=$page&per_page=$perPage&_embed=true";
        } else {
          endpoint =
              "$baseUrl/posts?search=$slug&page=$page&per_page=$perPage&_embed=true";
        }
      }

      final response = await http.get(Uri.parse(endpoint));

      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);

        // On passe les données à ton modèle Article.fromJson
        return data.map((post) => Article.fromJson(post)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}*/

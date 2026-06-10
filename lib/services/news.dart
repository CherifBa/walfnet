import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/articles.dart';

List<Article> _decodeAndParseArticles(String responseBody) {
  final List<dynamic> data = json.decode(responseBody);
  return data.map((post) => Article.fromJson(post)).toList();
}

class NewsService {
  final String baseUrl = "https://walf-groupe.com/wp-json/wp/v2";

  final Map<String, int> _categoryCache = {};

  // Cache pour stocker les listes d'articles déjà chargés
  final Map<String, List<Article>> _articlesCache = {};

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

      // Générer une clé unique pour cette page de cette catégorie
      final String cacheKey = "${slug}_$page";

      // Si les articles sont déjà en cache, on les renvoie TOUT DE SUITE
      if (_articlesCache.containsKey(cacheKey)) {
        debugPrint(
          "💡 [CACHE] Articles chargés depuis la mémoire pour : $cacheKey",
        );
        return _articlesCache[cacheKey]!;
      }

      debugPrint("🌐 [RÉSEAU] Appel API pour : $cacheKey");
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

        // Construction de l'endpoint final paginé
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
        // on délègue ce travail lourd à notre fonction globale via 'compute'.
        List<Article> articles = await compute(
          _decodeAndParseArticles,
          response.body,
        );

        // Sauvegarder les articles récupérés dans le cache avant de les renvoyer
        if (articles.isNotEmpty) {
          _articlesCache[cacheKey] = articles;
        }

        return articles;
      }
      return [];
    } catch (e) {
      debugPrint("❌ Erreur dans fetchArticlesByDomain : $e");
      return [];
    }
  }

  // Méthode utile pour vider le cache (ex: Swipe to Refresh)
  void clearCache() {
    _articlesCache.clear();
    debugPrint("🧹 Cache des articles entièrement vidé");
  }
}

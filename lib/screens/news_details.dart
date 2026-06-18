import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/articles.dart';

class ArticleDetailPage extends StatelessWidget {
  final Article article;

  const ArticleDetailPage({super.key, required this.article});

  void _shareArticle(BuildContext context, String platform) {
    // MODIFICATION : On partage l'URL de l'article (ex: article.link) à la place de l'extrait
    // Si votre modèle utilise un autre nom (comme article.url), remplacez .link par votre variable.
    final String articleUrl = article.link;
    final String shareText =
        "${article.title}\n\nLire l'article complet ici : $articleUrl";

    if (platform == 'copy') {
      Clipboard.setData(ClipboardData(text: shareText));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lien copié dans le presse-papiers !")),
      );
    } else {
      // Pour le bouton Partager natif, on envoie directement l'URL.
      // Les OS modernes se chargent de récupérer le titre et l'image depuis le site web.
      Share.share(shareText);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                CachedNetworkImage(
                  imageUrl: article.imageUrl,
                  height: 280,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    height: 280,
                    color: isDark ? Colors.grey[900] : Colors.grey[200],
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.red),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 280,
                    color: isDark ? Colors.grey[800] : Colors.grey[300],
                    child: const Icon(
                      Icons.broken_image,
                      size: 50,
                      color: Colors.grey,
                    ),
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  article.categoryName.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Icon(
                                Icons.access_time,
                                size: 14,
                                color: isDark ? Colors.white54 : Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                article.date,
                                style: TextStyle(
                                  color: isDark ? Colors.white54 : Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            article.title,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF111116),
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Divider(
                            thickness: 1,
                            color: isDark ? Colors.grey[800] : Colors.grey[200],
                          ),
                          const SizedBox(height: 10),
                          article.content.isEmpty
                              ? const Center(
                                  child: Text(
                                    "Contenu indisponible",
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                )
                              : Html(
                                  data: article.content
                                      .replaceAll('’', "'")
                                      .replaceAll('‘', "'")
                                      .replaceAll('&rsquo;', "'")
                                      .replaceAll('&#8217;', "'"),
                                  style: {
                                    "p": Style(
                                      fontSize: FontSize(16),
                                      lineHeight: const LineHeight(1.6),
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.black87,
                                      margin: Margins.only(bottom: 16),
                                    ),
                                    "h1": Style(
                                      fontSize: FontSize(22),
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF111116),
                                    ),
                                    "h2": Style(
                                      fontSize: FontSize(20),
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF111116),
                                    ),
                                    "h3": Style(
                                      fontSize: FontSize(18),
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF111116),
                                    ),
                                    "blockquote": Style(
                                      backgroundColor: isDark
                                          ? const Color(0xFF1E1E28)
                                          : Colors.grey[100],
                                      padding: HtmlPaddings.all(14),
                                      fontStyle: FontStyle.italic,
                                      border: const Border(
                                        left: BorderSide(
                                          color: Colors.red,
                                          width: 4,
                                        ),
                                      ),
                                    ),
                                  },
                                ),
                          const SizedBox(height: 25),
                          Divider(
                            thickness: 1,
                            color: isDark ? Colors.grey[800] : Colors.grey[200],
                          ),
                          const SizedBox(height: 15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => _shareArticle(context, 'all'),
                                icon: const Icon(
                                  Icons.share,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                label: const Text(
                                  "Partager",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _shareArticle(context, 'copy'),
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                label: Text(
                                  "Copier le lien",
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: isDark
                                        ? Colors.grey[700]!
                                        : Colors.grey[400]!,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: 10,
              left: 16,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/*import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/articles.dart';

class ArticleDetailPage extends StatelessWidget {
  final Article article;

  const ArticleDetailPage({super.key, required this.article});

  void _shareArticle(BuildContext context, String platform) {
    final String shareText =
        "${article.title}\n\nLire l'article complet ici : ${article.excerpt}";

    if (platform == 'copy') {
      Clipboard.setData(ClipboardData(text: shareText));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lien copié dans le presse-papiers !")),
      );
    } else {
      Share.share(shareText);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                CachedNetworkImage(
                  imageUrl: article.imageUrl,
                  height: 280,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    height: 280,
                    color: isDark ? Colors.grey[900] : Colors.grey[200],
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.red),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 280,
                    color: isDark ? Colors.grey[800] : Colors.grey[300],
                    child: const Icon(
                      Icons.broken_image,
                      size: 50,
                      color: Colors.grey,
                    ),
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  article.categoryName.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Icon(
                                Icons.access_time,
                                size: 14,
                                color: isDark ? Colors.white54 : Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                article.date,
                                style: TextStyle(
                                  color: isDark ? Colors.white54 : Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            article.title,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF111116),
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Divider(
                            thickness: 1,
                            color: isDark ? Colors.grey[800] : Colors.grey[200],
                          ),
                          const SizedBox(height: 10),
                          article.content.isEmpty
                              ? const Center(
                                  child: Text(
                                    "Contenu indisponible",
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                )
                              : Html(
                                  data: article.content
                                      .replaceAll('’', "'")
                                      .replaceAll('‘', "'")
                                      .replaceAll('&rsquo;', "'")
                                      .replaceAll('&#8217;', "'"),
                                  style: {
                                    "p": Style(
                                      fontSize: FontSize(16),
                                      lineHeight: const LineHeight(1.6),
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.black87,
                                      margin: Margins.only(bottom: 16),
                                    ),
                                    "h1": Style(
                                      fontSize: FontSize(22),
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF111116),
                                    ),
                                    "h2": Style(
                                      fontSize: FontSize(20),
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF111116),
                                    ),
                                    "h3": Style(
                                      fontSize: FontSize(18),
                                      fontWeight: FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF111116),
                                    ),
                                    "blockquote": Style(
                                      backgroundColor: isDark
                                          ? const Color(0xFF1E1E28)
                                          : Colors.grey[100],
                                      padding: HtmlPaddings.all(14),
                                      fontStyle: FontStyle.italic,
                                      border: const Border(
                                        left: BorderSide(
                                          color: Colors.red,
                                          width: 4,
                                        ),
                                      ),
                                    ),
                                  },
                                ),
                          const SizedBox(height: 25),
                          Divider(
                            thickness: 1,
                            color: isDark ? Colors.grey[800] : Colors.grey[200],
                          ),
                          const SizedBox(height: 15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => _shareArticle(context, 'all'),
                                icon: const Icon(
                                  Icons.share,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                label: const Text(
                                  "Partager",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _shareArticle(context, 'copy'),
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                label: Text(
                                  "Copier le lien",
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: isDark
                                        ? Colors.grey[700]!
                                        : Colors.grey[400]!,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 30),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Positioned(
              top: 10,
              left: 16,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}*/

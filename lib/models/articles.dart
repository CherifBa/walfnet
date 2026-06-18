class Article {
  final String title;
  final String excerpt;
  final String content;
  final String imageUrl;
  final String date;
  final String categoryName;
  final String link;

  Article({
    required this.title,
    required this.excerpt,
    required this.content,
    required this.imageUrl,
    required this.date,
    required this.categoryName,
    required this.link,
  });

  factory Article.fromJson(Map<String, dynamic> json) {
    String titleClean = json['title']['rendered'] ?? '';
    String excerptClean = json['excerpt']['rendered'] ?? '';

    String articleLink = json['link'] ?? '';

    String img = '';
    if (json['_embedded'] != null &&
        json['_embedded']['wp:featuredmedia'] != null) {
      img = json['_embedded']['wp:featuredmedia'][0]['source_url'] ?? '';
    }

    String catName = "ACTUALITÉS";
    if (json['_embedded'] != null &&
        json['_embedded']['wp:term'] != null &&
        json['_embedded']['wp:term'].isNotEmpty) {
      var categoriesList = json['_embedded']['wp:term'][0];
      catName = categoriesList[0]['name'] ?? "ACTUALITÉS";

      if ((catName.toLowerCase().contains("une") ||
              catName.toLowerCase().contains("général")) &&
          categoriesList.length > 1) {
        catName = categoriesList[1]['name'] ?? catName;
      }
    }

    String formattedDate = '';
    if (json['date'] != null) {
      final parsedDate = DateTime.tryParse(json['date']);
      if (parsedDate != null) {
        formattedDate =
            "${parsedDate.day}/${parsedDate.month}/${parsedDate.year}";
      }
    }

    return Article(
      title: titleClean,
      excerpt: excerptClean,
      content: json['content']['rendered'] ?? '',
      imageUrl: img,
      date: formattedDate,
      categoryName: catName.toUpperCase(),
      link: articleLink,
    );
  }
}

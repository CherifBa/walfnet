import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../models/articles.dart';
import '../services/news.dart';
import 'news_details.dart';

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  final NewsService _cmsService = NewsService();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _domains = [];
  int _selectedDomainIndex = 0;

  List<Article> _articles = [];
  bool _isLoadingDomains = true;
  bool _isLoadingArticles = false;

  int _currentPage = 1;
  bool _isLoadMoreRunning = false;
  bool _hasNextPage = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();

    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.extentAfter < 300 &&
        !_isLoadingArticles &&
        !_isLoadMoreRunning &&
        _hasNextPage) {
      _loadMoreArticles();
    }
  }

  Future<void> _loadInitialData() async {
    final domains = await _cmsService.fetchDomains();
    if (mounted) {
      setState(() {
        _domains = domains;
        _isLoadingDomains = false;
      });
      if (_domains.isNotEmpty) {
        _loadArticles(_domains[0]);
      }
    }
  }

  Future<void> _loadArticles(Map<String, dynamic> domain) async {
    setState(() {
      _isLoadingArticles = true;
      _currentPage = 1;
      _hasNextPage = true;
      _articles.clear();
    });

    final articles = await _cmsService.fetchArticlesByDomain(
      domain,
      page: _currentPage,
    );

    if (mounted) {
      setState(() {
        _articles = articles;
        _isLoadingArticles = false;

        if (articles.isEmpty) {
          _hasNextPage = false;
        }
      });
    }
  }

  Future<void> _loadMoreArticles() async {
    setState(() => _isLoadMoreRunning = true);
    _currentPage++;

    final currentDomain = _domains[_selectedDomainIndex];
    final newArticles = await _cmsService.fetchArticlesByDomain(
      currentDomain,
      page: _currentPage,
    );

    if (mounted) {
      setState(() {
        if (newArticles.isNotEmpty) {
          _articles.addAll(newArticles);
        } else {
          _hasNextPage = false;
        }
        _isLoadMoreRunning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: _isLoadingDomains
          ? const Center(child: CircularProgressIndicator.adaptive())
          : Column(
              children: [
                // Barre horizontale des domaines (ChoiceChips)
                Container(
                  height: 50,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _domains.length,
                    itemBuilder: (context, index) {
                      final isSelected = index == _selectedDomainIndex;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(_domains[index]['name']),
                          selected: isSelected,
                          selectedColor: Colors.red,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.white70 : Colors.black87),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedDomainIndex = index;
                              });
                              _loadArticles(_domains[index]);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),

                Expanded(
                  child: _isLoadingArticles
                      ? _buildShimmerLoader()
                      : _articles.isEmpty
                      ? const Center(
                          child: Text('Aucun article trouvé dans ce domaine.'),
                        )
                      : RefreshIndicator(
                          onRefresh: () =>
                              _loadArticles(_domains[_selectedDomainIndex]),
                          child: ListView.builder(
                            controller: _scrollController,
                            itemCount:
                                _articles.length + (_isLoadMoreRunning ? 1 : 0),
                            padding: const EdgeInsets.all(12),
                            itemBuilder: (context, index) {
                              if (index == _articles.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: CircularProgressIndicator.adaptive(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.red,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final article = _articles[index];
                              return _buildArticleCard(context, article);
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildArticleCard(BuildContext context, Article article) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[200]!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ArticleDetailPage(article: article),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (article.imageUrl.isNotEmpty)
              Hero(
                tag: article.title,
                child: CachedNetworkImage(
                  imageUrl: article.imageUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  memCacheWidth: 400,
                  memCacheHeight: 250,
                  placeholder: (context, url) =>
                      Container(color: Colors.grey[300], height: 180),
                  errorWidget: (context, url, error) => const SizedBox.shrink(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _domains[_selectedDomainIndex]['slug'] == 'une'
                            ? article.categoryName
                            : _domains[_selectedDomainIndex]['name'],
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        article.date,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    article.excerpt.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ''),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoader() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              itemBuilder: (_, _) => Container(
                width: 90,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            height: 220,
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          ...List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 100,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 16,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 150,
                          height: 16,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/*import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../models/articles.dart';
import '../services/news.dart';
import 'news_details.dart';

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  final NewsService _cmsService = NewsService();

  List<Map<String, dynamic>> _domains = [];
  int _selectedDomainIndex = 0;

  List<Article> _articles = [];
  bool _isLoadingDomains = true;
  bool _isLoadingArticles = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final domains = await _cmsService.fetchDomains();
    if (mounted) {
      setState(() {
        _domains = domains;
        _isLoadingDomains = false;
      });
      if (_domains.isNotEmpty) {
        _loadArticles(_domains[0]);
      }
    }
  }

  Future<void> _loadArticles(Map<String, dynamic> domain) async {
    setState(() => _isLoadingArticles = true);
    final articles = await _cmsService.fetchArticlesByDomain(domain);
    if (mounted) {
      setState(() {
        _articles = articles;
        _isLoadingArticles = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: _isLoadingDomains
          ? const Center(child: CircularProgressIndicator.adaptive())
          : Column(
              children: [
                Container(
                  height: 50,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _domains.length,
                    itemBuilder: (context, index) {
                      final isSelected = index == _selectedDomainIndex;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(_domains[index]['name']),
                          selected: isSelected,
                          selectedColor: Colors.red,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.white70 : Colors.black87),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _selectedDomainIndex = index;
                              });
                              _loadArticles(_domains[index]);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),

                Expanded(
                  child: _isLoadingArticles
                      ? _buildShimmerLoader()
                      : _articles.isEmpty
                      ? const Center(
                          child: Text('Aucun article trouvé dans ce domaine.'),
                        )
                      : RefreshIndicator(
                          onRefresh: () =>
                              _loadArticles(_domains[_selectedDomainIndex]),
                          child: ListView.builder(
                            itemCount: _articles.length,
                            padding: const EdgeInsets.all(12),
                            itemBuilder: (context, index) {
                              final article = _articles[index];
                              return _buildArticleCard(context, article);
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildArticleCard(BuildContext context, Article article) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[200]!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ArticleDetailPage(article: article),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (article.imageUrl.isNotEmpty)
              Hero(
                tag: article.title,
                child: CachedNetworkImage(
                  imageUrl: article.imageUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      Container(color: Colors.grey[300], height: 180),
                  errorWidget: (context, url, error) => const SizedBox.shrink(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _domains[_selectedDomainIndex]['slug'] == 'une'
                            ? article.categoryName
                            : _domains[_selectedDomainIndex]['name'],
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        article.date,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    article.excerpt.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ''),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoader() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              itemBuilder: (_, _) => Container(
                width: 90,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            height: 220,
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          ...List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 100,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 16,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 150,
                          height: 16,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}*/

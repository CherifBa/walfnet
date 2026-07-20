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

class _NewsPageState extends State<NewsPage>
    with AutomaticKeepAliveClientMixin {
  final NewsService _cmsService = NewsService();
  List<Map<String, dynamic>> _domains = [];
  int _selectedDomainIndex = 0;
  bool _isLoadingDomains = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadDomains();
  }

  Future<void> _loadDomains() async {
    final domains = await _cmsService.fetchDomains();
    if (mounted) {
      setState(() {
        _domains = domains;
        _isLoadingDomains = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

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
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),

                Expanded(
                  child: IndexedStack(
                    index: _selectedDomainIndex,
                    children: _domains.map((domain) {
                      return NewsTabContent(
                        domain: domain,
                        cmsService: _cmsService,
                        domainName: domain['name'],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }
}

class NewsTabContent extends StatefulWidget {
  final Map<String, dynamic> domain;
  final NewsService cmsService;
  final String domainName;

  const NewsTabContent({
    super.key,
    required this.domain,
    required this.cmsService,
    required this.domainName,
  });

  @override
  State<NewsTabContent> createState() => _NewsTabContentState();
}

class _NewsTabContentState extends State<NewsTabContent>
    with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  List<Article> _articles = [];
  bool _isLoading = true;
  bool _isLoadMoreRunning = false;
  bool _hasNextPage = true;
  int _currentPage = 1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadInitialArticles();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.extentAfter < 300 &&
        !_isLoading &&
        !_isLoadMoreRunning &&
        _hasNextPage) {
      _loadMoreArticles();
    }
  }

  Future<void> _loadInitialArticles() async {
    final articles = await widget.cmsService.fetchArticlesByDomain(
      widget.domain,
      page: 1,
    );
    if (mounted) {
      setState(() {
        _articles = articles;
        _isLoading = false;
        if (articles.isEmpty) _hasNextPage = false;
      });
    }
  }

  Future<void> _loadMoreArticles() async {
    setState(() => _isLoadMoreRunning = true);
    _currentPage++;

    final newArticles = await widget.cmsService.fetchArticlesByDomain(
      widget.domain,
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
    super.build(context);

    if (_isLoading) {
      return _buildShimmerLoader();
    }

    if (_articles.isEmpty) {
      return const Center(child: Text('Aucun article trouvé dans ce domaine.'));
    }

    return RefreshIndicator(
      onRefresh: () async {
        widget.cmsService.clearCache();
        _currentPage = 1;
        _hasNextPage = true;
        final articles = await widget.cmsService.fetchArticlesByDomain(
          widget.domain,
          page: 1,
        );
        if (mounted) {
          setState(() {
            _articles = articles;
          });
        }
      },
      child: ListView.builder(
        controller: _scrollController,
        itemCount: _articles.length + (_isLoadMoreRunning ? 1 : 0),
        padding: const EdgeInsets.all(12),
        itemBuilder: (context, index) {
          if (index == _articles.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator.adaptive(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Color.fromARGB(255, 190, 182, 182),
                  ),
                ),
              ),
            );
          }
          return _buildArticleCard(context, _articles[index]);
        },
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
                        widget.domain['slug'] == 'actualites'
                            ? article.categoryName
                            : widget.domainName,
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
                    article.excerpt
                        .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), '')
                        .replaceAll('’', "'")
                        .replaceAll('‘', "'")
                        .replaceAll('&rsquo;', "'")
                        .replaceAll('&#8217;', "'"),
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
          const SizedBox(height: 10),
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(height: 15),
          ...List.generate(
            2,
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
                          color: Colors.white,
                        ),
                        const SizedBox(height: 8),
                        Container(width: 150, height: 16, color: Colors.white),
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

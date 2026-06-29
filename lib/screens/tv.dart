import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart' as xml;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'youtube_video.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class TvPage extends StatefulWidget {
  const TvPage({super.key});

  @override
  State<TvPage> createState() => _TvPageState();
}

class _TvPageState extends State<TvPage> {
  late final WebViewController _webController;
  final String _tvUrl = dotenv.env['WALF_TV_URL'] ?? "";

  final ScrollController _programmesScrollController = ScrollController();

  List<Map<String, dynamic>> _programmesDuJour = [];
  List<YoutubeVideo> _videos = [];

  int _selectedProgrammeIndex = 0;
  bool _isLoadingProgrammes = true;
  bool _isLoadingVideos = false;

  YoutubePlayerController? _youtubeController;
  bool _isPlayingReplay = false;
  String? _currentVideoTitle;

  bool _isLandscapeOpened = false;
  bool _isPageVisible = false;

  String get _userAgent {
    if (Platform.isIOS) {
      return 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1';
    }
    return 'Mozilla/5.0 (Linux; Android 13; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Mobile Safari/537.36';
  }

  @override
  void initState() {
    super.initState();

    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    _webController = WebViewController.fromPlatformCreationParams(params);
    _webController.setJavaScriptMode(JavaScriptMode.unrestricted);
    _webController.setUserAgent(_userAgent);
    _webController.setBackgroundColor(Colors.black);

    if (_webController.platform is AndroidWebViewController) {
      (_webController.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    _webController.setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (String url) {
          if (_isPageVisible) {
            _forceAutoPlay(_webController);
          }
        },
      ),
    );

    _setupDynamicProgramming();
  }

  void _forceAutoPlay(WebViewController controller) {
    controller.runJavaScript('''
      function tryPlay() {
        var videos = document.querySelectorAll('video');
        videos.forEach(function(video) {
          video.setAttribute('playsinline', 'true');
          video.setAttribute('webkit-playsinline', 'true');
          video.muted = false;
          
          var playPromise = video.play();
          if (playPromise !== undefined) {
            playPromise.catch(function(error) {
              video.muted = true;
              video.play();
            });
          }
        });

        var iframes = document.querySelectorAll('iframe');
        iframes.forEach(function(iframe) {
          iframe.setAttribute('playsinline', 'true');
          iframe.setAttribute('webkit-playsinline', 'true');
        });

        var playBtn = document.querySelector('.play-button, .vjs-play-control, [aria-label="Play"], .vjs-big-play-button');
        if (playBtn) { playBtn.click(); }
      }
      tryPlay();
      setTimeout(tryPlay, 1000);
      setTimeout(tryPlay, 2500);
    ''');
  }

  void _scrollToSelectedProgramme(int index) {
    if (!_programmesScrollController.hasClients || _programmesDuJour.isEmpty) {
      return;
    }

    const double itemWidth = 120.0;
    final double screenWidth = MediaQuery.of(context).size.width;
    final double targetOffset =
        (index * itemWidth) - (screenWidth / 2) + (itemWidth / 2);

    final double maxScroll =
        _programmesScrollController.position.maxScrollExtent;
    final double safeOffset = targetOffset.clamp(0.0, maxScroll);

    _programmesScrollController.animateTo(
      safeOffset,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _programmesScrollController.dispose();
    _youtubeController?.dispose();
    // Libération totale de la rotation pour le reste de l'application
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  void _playVideo(String videoId, String title) {
    _webController.loadRequest(Uri.parse("about:blank"));

    if (_youtubeController == null) {
      _youtubeController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          disableDragSeek: false,
        ),
      );
    } else {
      _youtubeController!.load(videoId);
    }

    setState(() {
      _isPlayingReplay = true;
      _currentVideoTitle = title;
    });
  }

  void _closeVideo() {
    _youtubeController?.pause();
    if (_isPageVisible) {
      _webController.loadRequest(Uri.parse(_tvUrl));
    }
    setState(() {
      _isPlayingReplay = false;
      _currentVideoTitle = null;
    });
  }

  void _setupDynamicProgramming() {
    final maintenant = DateTime.now().toUtc();
    final jourSemaine = maintenant.weekday;
    final minutesActuelles = (maintenant.hour * 60) + maintenant.minute;

    final List<Map<String, dynamic>> grilleComplete = [
      {
        'name': 'Réveil',
        'start': 8 * 60,
        'end': 10 * 60,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkJoWaD60PyrU4BuyoPKt_DA',
      },
      {
        'name': 'Matinale+',
        'start': 10 * 60,
        'end': 12 * 60 + 30,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkJH2Q6kNlSK_YT3fSAoUZ6D',
      },
      {
        'name': 'JT Walf',
        'start': 13 * 60,
        'end': 15 * 60,
        'jours': [1, 2, 3, 4, 5, 6, 7],
        'playlistId': 'PL0OucuwDrrkJH7Jsuo91sPxT7JP8BgXv9',
      },
      {
        'name': 'Ettu transport',
        'start': 16 * 60,
        'end': 17 * 60,
        'jours': [1],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Jakarlo Askan wi',
        'start': 16 * 60,
        'end': 17 * 60,
        'jours': [2],
        'playlistId': 'PL0OucuwDrrkIzBxF7VajnNNSGmoTBT428',
      },
      {
        'name': 'Keur Gui',
        'start': 16 * 60,
        'end': 17 * 60,
        'jours': [3],
        'playlistId': 'PL0OucuwDrrkI_8p4CRxHhlzdJo44pPDZU',
      },
      {
        'name': 'Taku Show',
        'start': 17 * 60,
        'end': 18 * 60,
        'jours': [1, 2, 3, 4],
        'playlistId': 'PL0OucuwDrrkIFhF3VfUqhM-mGzIHBHZNd',
      },
      {
        'name': 'Édition du soir',
        'start': 19 * 60,
        'end': 20 * 60,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkLVDOWnEcW5fkGvbwWGR-ow',
      },
      {
        'name': 'Walf Sport',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [1],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Balance',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [2],
        'playlistId': 'PL0OucuwDrrkKrsjCDiSGn3UATuXfS42K4',
      },
      {
        'name': 'Grand Palace',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [3],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Diné ak Diamono',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [4],
        'playlistId': 'PL0OucuwDrrkJvhLr5BMwXM9d_RWYHRwGo',
      },
      {
        'name': 'Fatwa',
        'start': 10 * 60,
        'end': 11 * 60,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkJUY04BQjrYCt-dJ5KltT7s',
      },
      {
        'name': 'Tente yii',
        'start': 11 * 60,
        'end': 13 * 60,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkKHAfDtTVjkM2Oy8FtsuwNj',
      },
      {
        'name': 'Pencoo',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkKjRRujyCcHpujTba1hFNWZ',
      },
      {
        'name': 'Actu en 7',
        'start': 19 * 60,
        'end': 20 * 60,
        'jours': [6],
        'playlistId': 'PL0OucuwDrrkLNHaVFiO940s66G7f64irq',
      },
      {
        'name': 'Walf Show',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [6],
        'playlistId': 'PL0OucuwDrrkIRxCkiWZmnPUtv1Ax7U8mv',
      },
      {
        'name': 'Selebé Yoon',
        'start': 10 * 60,
        'end': 12 * 60,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkLn6MqOWbEJSltcKseyowYd',
      },
      {
        'name': 'Opinion',
        'start': 15 * 60,
        'end': 16 * 60,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkL03HEz1pvZVeLhlE304xME',
      },
      {
        'name': 'Lamb Ji',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkLBNEzbUFYJkABXO3RFKg_D',
      },
    ];

    final filtrageJour = grilleComplete
        .where((prog) => (prog['jours'] as List<int>).contains(jourSemaine))
        .toList();
    filtrageJour.sort(
      (a, b) => (a['start'] as int).compareTo(b['start'] as int),
    );

    int indexEnCours = 0;
    for (int i = 0; i < filtrageJour.length; i++) {
      final prog = filtrageJour[i];
      if (minutesActuelles >= (prog['start'] as int) &&
          minutesActuelles < (prog['end'] as int)) {
        indexEnCours = i;
        break;
      }
    }

    if (mounted) {
      setState(() {
        _programmesDuJour = filtrageJour;
        _selectedProgrammeIndex = indexEnCours;
        _isLoadingProgrammes = false;
      });

      if (_programmesDuJour.isNotEmpty) {
        _fetchPlaylistVideos(_programmesDuJour[indexEnCours]['playlistId']);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          Future.delayed(const Duration(milliseconds: 400), () {
            _scrollToSelectedProgramme(indexEnCours);
          });
        });
      }
    }
  }

  Future<void> _fetchPlaylistVideos(String playlistId) async {
    if (!mounted) {
      return;
    }
    setState(() => _isLoadingVideos = true);

    try {
      final url = Uri.parse(
        'https://www.youtube.com/feeds/videos.xml?playlist_id=$playlistId',
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final document = xml.XmlDocument.parse(response.body);
        final entries = document.findAllElements('entry');
        final List<YoutubeVideo> parsedVideos = [];

        for (var entry in entries) {
          final title = entry.findElements('title').first.innerText;
          final xmlVideoId = entry.findElements('yt:videoId').first.innerText;
          final publishedDate = entry.findElements('published').first.innerText;
          final thumbUrl =
              "https://img.youtube.com/vi/$xmlVideoId/mqdefault.jpg";

          parsedVideos.add(
            YoutubeVideo(
              title: title,
              thumbnailUrl: thumbUrl,
              videoId: xmlVideoId,
              date: publishedDate,
            ),
          );
        }

        if (mounted) {
          setState(() {
            _videos = parsedVideos;
            _isLoadingVideos = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _videos = [];
          _isLoadingVideos = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return VisibilityDetector(
      key: const Key('tv-page-visibility-key'),
      onVisibilityChanged: (visibilityInfo) {
        final visiblePercentage = visibilityInfo.visibleFraction * 100;
        if (visiblePercentage > 50) {
          if (!_isPageVisible) {
            _isPageVisible = true;
            if (!_isPlayingReplay) {
              _webController.loadRequest(Uri.parse(_tvUrl));
            } else {
              _youtubeController?.play();
            }
          }
        } else {
          if (_isPageVisible) {
            _isPageVisible = false;
            _webController.loadRequest(Uri.parse("about:blank"));
            _youtubeController?.pause();
          }
        }
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          if (orientation == Orientation.landscape &&
              !_isLandscapeOpened &&
              !_isPlayingReplay &&
              _isPageVisible) {
            _isLandscapeOpened = true;

            SystemChrome.setPreferredOrientations([
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]);

            WidgetsBinding.instance.addPostFrameCallback((_) async {
              await _webController.loadRequest(Uri.parse("about:blank"));

              if (!context.mounted) {
                return;
              }

              await Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (context) =>
                      _DirectTvFullScreen(tvUrl: _tvUrl, userAgent: _userAgent),
                ),
              );

              // REINITIALISATION ET LIBÉRATION TOTALE DES CAPTEURS POUR ÉVITER LE BLOCAGE
              await SystemChrome.setPreferredOrientations([
                DeviceOrientation.portraitUp,
                DeviceOrientation.portraitDown,
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.landscapeRight,
              ]);

              if (mounted) {
                setState(() {
                  _isLandscapeOpened = false;
                });
              }

              if (_isPageVisible && !_isPlayingReplay) {
                _webController.loadRequest(Uri.parse(_tvUrl));
              }
            });
          }

          return Scaffold(
            backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
            body: SafeArea(
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Container(
                      color: Colors.black,
                      child: _isPlayingReplay && _youtubeController != null
                          ? YoutubePlayerBuilder(
                              player: YoutubePlayer(
                                controller: _youtubeController!,
                                showVideoProgressIndicator: true,
                                progressIndicatorColor: const Color(0xFFD21C0F),
                              ),
                              builder: (context, player) => player,
                            )
                          : WebViewWidget(controller: _webController),
                    ),
                  ),

                  if (_isPlayingReplay)
                    Container(
                      color: Colors.red.withValues(alpha: 0.1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.play_circle_fill,
                            color: Color(0xFFD21C0F),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _currentVideoTitle ?? "",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _closeVideo,
                            child: const Text(
                              "Retour au Direct",
                              style: TextStyle(
                                color: Color(0xFFD21C0F),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 15),

                  if (!_isLoadingProgrammes)
                    SizedBox(
                      height: 38,
                      child: ListView.builder(
                        controller: _programmesScrollController,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _programmesDuJour.length,
                        itemBuilder: (context, index) {
                          final isSelected = index == _selectedProgrammeIndex;
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: ChoiceChip(
                              label: Text(_programmesDuJour[index]['name']!),
                              selected: isSelected,
                              selectedColor: Colors.red,
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                          ? Colors.white70
                                          : Colors.black87),
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              backgroundColor: isDark
                                  ? const Color(0xFF1E1E26)
                                  : Colors.grey[200],
                              checkmarkColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? Colors.red
                                      : (isDark
                                            ? Colors.grey[800]!
                                            : Colors.grey[300]!),
                                ),
                              ),
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _selectedProgrammeIndex = index;
                                  });
                                  _fetchPlaylistVideos(
                                    _programmesDuJour[index]['playlistId'],
                                  );
                                  _scrollToSelectedProgramme(index);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 15),

                  Expanded(
                    child: _isLoadingVideos
                        ? const Center(
                            child: CircularProgressIndicator(color: Colors.red),
                          )
                        : _videos.isEmpty
                        ? const Center(child: Text("Aucun replay disponible"))
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _videos.length,
                            itemBuilder: (context, index) {
                              final video = _videos[index];
                              return TvPlaylistCard(
                                title: video.title,
                                imageUrl: video.thumbnailUrl,
                                onTap: () =>
                                    _playVideo(video.videoId, video.title),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DirectTvFullScreen extends StatefulWidget {
  final String tvUrl;
  final String userAgent;
  const _DirectTvFullScreen({required this.tvUrl, required this.userAgent});

  @override
  State<_DirectTvFullScreen> createState() => _DirectTvFullScreenState();
}

class _DirectTvFullScreenState extends State<_DirectTvFullScreen> {
  late final WebViewController _fullScreenController;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    _fullScreenController = WebViewController();
    _fullScreenController.setJavaScriptMode(JavaScriptMode.unrestricted);
    _fullScreenController.setUserAgent(widget.userAgent);
    _fullScreenController.setBackgroundColor(Colors.black);

    if (_fullScreenController.platform is AndroidWebViewController) {
      (_fullScreenController.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    _fullScreenController.setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (String url) {
          _fullScreenController.runJavaScript('''
            var style = document.createElement('style');
            style.innerHTML = 'video, iframe, object, embed { width: 100vw !important; height: 100vh !important; position: fixed !important; top: 0 !important; left: 0 !important; z-index: 999999 !important; }';
            document.head.appendChild(style);
          ''');

          _forceAutoPlayFullScreen();
        },
      ),
    );

    _fullScreenController.loadRequest(Uri.parse(widget.tvUrl));
  }

  void _forceAutoPlayFullScreen() {
    _fullScreenController.runJavaScript('''
      function tryPlay() {
        var videos = document.querySelectorAll('video');
        videos.forEach(function(video) {
          video.setAttribute('playsinline', 'true');
          video.setAttribute('webkit-playsinline', 'true');
          video.muted = false;
          
          var playPromise = video.play();
          if (playPromise !== undefined) {
            playPromise.catch(function() {
              video.muted = true;
              video.play();
            });
          }
        });
        var playBtn = document.querySelector('.play-button, .vjs-play-control, [aria-label="Play"], .vjs-big-play-button');
        if (playBtn) {
          playBtn.click();
        }
      }
      tryPlay();
      setTimeout(tryPlay, 800);
      setTimeout(tryPlay, 2000);
    ''');
  }

  void _safeExit() async {
    await _fullScreenController.loadRequest(Uri.parse("about:blank"));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    if (isPortrait) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pop(context);
      });
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: WebViewWidget(controller: _fullScreenController),
          ),
          Positioned(
            top: 15,
            left: 15,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.black38,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.fullscreen_exit,
                  color: Colors.white,
                  size: 26,
                ),
                onPressed: _safeExit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TvPlaylistCard extends StatelessWidget {
  final String title;
  final String imageUrl;
  final VoidCallback onTap;

  const TvPlaylistCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E26) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black54 : const Color(0xFFF0F0F0),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[800],
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : Container(
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.play_circle_fill,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF111116),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/*import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart' as xml;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'youtube_video.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class TvPage extends StatefulWidget {
  const TvPage({super.key});

  @override
  State<TvPage> createState() => _TvPageState();
}

class _TvPageState extends State<TvPage> {
  late final WebViewController _webController;
  final String _tvUrl = dotenv.env['WALF_TV_URL'] ?? "";

  final ScrollController _programmesScrollController = ScrollController();

  List<Map<String, dynamic>> _programmesDuJour = [];
  List<YoutubeVideo> _videos = [];

  int _selectedProgrammeIndex = 0;
  bool _isLoadingProgrammes = true;
  bool _isLoadingVideos = false;

  YoutubePlayerController? _youtubeController;
  bool _isPlayingReplay = false;
  String? _currentVideoTitle;

  bool _isLandscapeOpened = false;
  bool _isPageVisible = false;

  String get _userAgent {
    if (Platform.isIOS) {
      return 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1';
    }
    return 'Mozilla/5.0 (Linux; Android 13; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Mobile Safari/537.36';
  }

  @override
  void initState() {
    super.initState();

    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    _webController = WebViewController.fromPlatformCreationParams(params);
    _webController.setJavaScriptMode(JavaScriptMode.unrestricted);
    _webController.setUserAgent(_userAgent);
    _webController.setBackgroundColor(Colors.black);

    if (_webController.platform is AndroidWebViewController) {
      (_webController.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    _webController.setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (String url) {
          if (_isPageVisible) {
            _forceAutoPlay(_webController);
          }
        },
      ),
    );

    _setupDynamicProgramming();
  }

  void _forceAutoPlay(WebViewController controller) {
    controller.runJavaScript('''
      function tryPlay() {
        var videos = document.querySelectorAll('video');
        videos.forEach(function(video) {
          video.setAttribute('playsinline', 'true');
          video.setAttribute('webkit-playsinline', 'true');
          video.muted = false;
          
          var playPromise = video.play();
          if (playPromise !== undefined) {
            playPromise.catch(function(error) {
              video.muted = true;
              video.play();
            });
          }
        });

        var iframes = document.querySelectorAll('iframe');
        iframes.forEach(function(iframe) {
          iframe.setAttribute('playsinline', 'true');
          iframe.setAttribute('webkit-playsinline', 'true');
        });

        var playBtn = document.querySelector('.play-button, .vjs-play-control, [aria-label="Play"], .vjs-big-play-button');
        if (playBtn) { playBtn.click(); }
      }
      tryPlay();
      setTimeout(tryPlay, 1000);
      setTimeout(tryPlay, 2500);
    ''');
  }

  void _scrollToSelectedProgramme(int index) {
    if (!_programmesScrollController.hasClients || _programmesDuJour.isEmpty) {
      return;
    }

    const double itemWidth = 120.0;
    final double screenWidth = MediaQuery.of(context).size.width;
    final double targetOffset =
        (index * itemWidth) - (screenWidth / 2) + (itemWidth / 2);

    final double maxScroll =
        _programmesScrollController.position.maxScrollExtent;
    final double safeOffset = targetOffset.clamp(0.0, maxScroll);

    _programmesScrollController.animateTo(
      safeOffset,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _programmesScrollController.dispose();
    _youtubeController?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  void _playVideo(String videoId, String title) {
    _webController.loadRequest(Uri.parse("about:blank"));

    if (_youtubeController == null) {
      _youtubeController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          disableDragSeek: false,
        ),
      );
    } else {
      _youtubeController!.load(videoId);
    }

    setState(() {
      _isPlayingReplay = true;
      _currentVideoTitle = title;
    });
  }

  void _closeVideo() {
    _youtubeController?.pause();
    if (_isPageVisible) {
      _webController.loadRequest(Uri.parse(_tvUrl));
    }
    setState(() {
      _isPlayingReplay = false;
      _currentVideoTitle = null;
    });
  }

  void _setupDynamicProgramming() {
    final maintenant = DateTime.now().toUtc();
    final jourSemaine = maintenant.weekday;
    final minutesActuelles = (maintenant.hour * 60) + maintenant.minute;

    final List<Map<String, dynamic>> grilleComplete = [
      {
        'name': 'Réveil',
        'start': 8 * 60,
        'end': 10 * 60,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkJoWaD60PyrU4BuyoPKt_DA',
      },
      {
        'name': 'Matinale+',
        'start': 10 * 60,
        'end': 12 * 60 + 30,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkJH2Q6kNlSK_YT3fSAoUZ6D',
      },
      {
        'name': 'JT Walf',
        'start': 13 * 60,
        'end': 15 * 60,
        'jours': [1, 2, 3, 4, 5, 6, 7],
        'playlistId': 'PL0OucuwDrrkJH7Jsuo91sPxT7JP8BgXv9',
      },
      {
        'name': 'Ettu transport',
        'start': 16 * 60,
        'end': 17 * 60,
        'jours': [1],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Jakarlo Askan wi',
        'start': 16 * 60,
        'end': 17 * 60,
        'jours': [2],
        'playlistId': 'PL0OucuwDrrkIzBxF7VajnNNSGmoTBT428',
      },
      {
        'name': 'Keur Gui',
        'start': 16 * 60,
        'end': 17 * 60,
        'jours': [3],
        'playlistId': 'PL0OucuwDrrkI_8p4CRxHhlzdJo44pPDZU',
      },
      {
        'name': 'Taku Show',
        'start': 17 * 60,
        'end': 18 * 60,
        'jours': [1, 2, 3, 4],
        'playlistId': 'PL0OucuwDrrkIFhF3VfUqhM-mGzIHBHZNd',
      },
      {
        'name': 'Édition du soir',
        'start': 19 * 60,
        'end': 20 * 60,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkLVDOWnEcW5fkGvbwWGR-ow',
      },
      {
        'name': 'Walf Sport',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [1],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Balance',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [2],
        'playlistId': 'PL0OucuwDrrkKrsjCDiSGn3UATuXfS42K4',
      },
      {
        'name': 'Grand Palace',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [3],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Diné ak Diamono',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [4],
        'playlistId': 'PL0OucuwDrrkJvhLr5BMwXM9d_RWYHRwGo',
      },
      {
        'name': 'Fatwa',
        'start': 10 * 60,
        'end': 11 * 60,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkJUY04BQjrYCt-dJ5KltT7s',
      },
      {
        'name': 'Tente yii',
        'start': 11 * 60,
        'end': 13 * 60,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkKHAfDtTVjkM2Oy8FtsuwNj',
      },
      {
        'name': 'Pencoo',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkKjRRujyCcHpujTba1hFNWZ',
      },
      {
        'name': 'Actu en 7',
        'start': 19 * 60,
        'end': 20 * 60,
        'jours': [6],
        'playlistId': 'PL0OucuwDrrkLNHaVFiO940s66G7f64irq',
      },
      {
        'name': 'Walf Show',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [6],
        'playlistId': 'PL0OucuwDrrkIRxCkiWZmnPUtv1Ax7U8mv',
      },
      {
        'name': 'Selebé Yoon',
        'start': 10 * 60,
        'end': 12 * 60,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkLn6MqOWbEJSltcKseyowYd',
      },
      {
        'name': 'Opinion',
        'start': 15 * 60,
        'end': 16 * 60,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkL03HEz1pvZVeLhlE304xME',
      },
      {
        'name': 'Lamb Ji',
        'start': 21 * 60,
        'end': 23 * 60,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkLBNEzbUFYJkABXO3RFKg_D',
      },
    ];

    final filtrageJour = grilleComplete
        .where((prog) => (prog['jours'] as List<int>).contains(jourSemaine))
        .toList();
    filtrageJour.sort(
      (a, b) => (a['start'] as int).compareTo(b['start'] as int),
    );

    int indexEnCours = 0;
    for (int i = 0; i < filtrageJour.length; i++) {
      final prog = filtrageJour[i];
      if (minutesActuelles >= (prog['start'] as int) &&
          minutesActuelles < (prog['end'] as int)) {
        indexEnCours = i;
        break;
      }
    }

    if (mounted) {
      setState(() {
        _programmesDuJour = filtrageJour;
        _selectedProgrammeIndex = indexEnCours;
        _isLoadingProgrammes = false;
      });

      if (_programmesDuJour.isNotEmpty) {
        _fetchPlaylistVideos(_programmesDuJour[indexEnCours]['playlistId']);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          Future.delayed(const Duration(milliseconds: 400), () {
            _scrollToSelectedProgramme(indexEnCours);
          });
        });
      }
    }
  }

  Future<void> _fetchPlaylistVideos(String playlistId) async {
    if (!mounted) {
      return;
    }
    setState(() => _isLoadingVideos = true);

    try {
      final url = Uri.parse(
        'https://www.youtube.com/feeds/videos.xml?playlist_id=$playlistId',
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final document = xml.XmlDocument.parse(response.body);
        final entries = document.findAllElements('entry');
        final List<YoutubeVideo> parsedVideos = [];

        for (var entry in entries) {
          final title = entry.findElements('title').first.innerText;
          final xmlVideoId = entry.findElements('yt:videoId').first.innerText;
          final publishedDate = entry.findElements('published').first.innerText;
          final thumbUrl =
              "https://img.youtube.com/vi/$xmlVideoId/mqdefault.jpg";

          parsedVideos.add(
            YoutubeVideo(
              title: title,
              thumbnailUrl: thumbUrl,
              videoId: xmlVideoId,
              date: publishedDate,
            ),
          );
        }

        if (mounted) {
          setState(() {
            _videos = parsedVideos;
            _isLoadingVideos = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _videos = [];
          _isLoadingVideos = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return VisibilityDetector(
      key: const Key('tv-page-visibility-key'),
      onVisibilityChanged: (visibilityInfo) {
        final visiblePercentage = visibilityInfo.visibleFraction * 100;
        if (visiblePercentage > 50) {
          if (!_isPageVisible) {
            _isPageVisible = true;
            if (!_isPlayingReplay) {
              _webController.loadRequest(Uri.parse(_tvUrl));
            } else {
              _youtubeController?.play();
            }
          }
        } else {
          if (_isPageVisible) {
            _isPageVisible = false;
            _webController.loadRequest(Uri.parse("about:blank"));
            _youtubeController?.pause();
          }
        }
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          if (orientation == Orientation.landscape &&
              !_isLandscapeOpened &&
              !_isPlayingReplay &&
              _isPageVisible) {
            _isLandscapeOpened = true;

            SystemChrome.setPreferredOrientations([
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]);

            WidgetsBinding.instance.addPostFrameCallback((_) async {
              await _webController.loadRequest(Uri.parse("about:blank"));

              if (!context.mounted) {
                return;
              }

              await Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (context) =>
                      _DirectTvFullScreen(tvUrl: _tvUrl, userAgent: _userAgent),
                ),
              );

              // REINITIALISATION COMPLÈTE DU GESTIONNAIRE AVANT LE PORTRAIT
              await SystemChrome.setPreferredOrientations(
                DeviceOrientation.values,
              );
              await SystemChrome.setPreferredOrientations([
                DeviceOrientation.portraitUp,
              ]);

              if (mounted) {
                setState(() {
                  _isLandscapeOpened = false;
                });
              }

              if (_isPageVisible && !_isPlayingReplay) {
                _webController.loadRequest(Uri.parse(_tvUrl));
              }
            });
          }

          return Scaffold(
            backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
            body: SafeArea(
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Container(
                      color: Colors.black,
                      child: _isPlayingReplay && _youtubeController != null
                          ? YoutubePlayerBuilder(
                              player: YoutubePlayer(
                                controller: _youtubeController!,
                                showVideoProgressIndicator: true,
                                progressIndicatorColor: const Color(0xFFD21C0F),
                              ),
                              builder: (context, player) => player,
                            )
                          : WebViewWidget(controller: _webController),
                    ),
                  ),

                  if (_isPlayingReplay)
                    Container(
                      color: Colors.red.withValues(alpha: 0.1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 4,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.play_circle_fill,
                            color: Color(0xFFD21C0F),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _currentVideoTitle ?? "",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _closeVideo,
                            child: const Text(
                              "Retour au Direct",
                              style: TextStyle(
                                color: Color(0xFFD21C0F),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 15),

                  if (!_isLoadingProgrammes)
                    SizedBox(
                      height: 38,
                      child: ListView.builder(
                        controller: _programmesScrollController,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _programmesDuJour.length,
                        itemBuilder: (context, index) {
                          final isSelected = index == _selectedProgrammeIndex;
                          return Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: ChoiceChip(
                              label: Text(_programmesDuJour[index]['name']!),
                              selected: isSelected,
                              selectedColor: Colors.red,
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                          ? Colors.white70
                                          : Colors.black87),
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              backgroundColor: isDark
                                  ? const Color(0xFF1E1E26)
                                  : Colors.grey[200],
                              checkmarkColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? Colors.red
                                      : (isDark
                                            ? Colors.grey[800]!
                                            : Colors.grey[300]!),
                                ),
                              ),
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _selectedProgrammeIndex = index;
                                  });
                                  _fetchPlaylistVideos(
                                    _programmesDuJour[index]['playlistId'],
                                  );
                                  _scrollToSelectedProgramme(index);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 15),

                  Expanded(
                    child: _isLoadingVideos
                        ? const Center(
                            child: CircularProgressIndicator(color: Colors.red),
                          )
                        : _videos.isEmpty
                        ? const Center(child: Text("Aucun replay disponible"))
                        : ListView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _videos.length,
                            itemBuilder: (context, index) {
                              final video = _videos[index];
                              return TvPlaylistCard(
                                title: video.title,
                                imageUrl: video.thumbnailUrl,
                                onTap: () =>
                                    _playVideo(video.videoId, video.title),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DirectTvFullScreen extends StatefulWidget {
  final String tvUrl;
  final String userAgent;
  const _DirectTvFullScreen({required this.tvUrl, required this.userAgent});

  @override
  State<_DirectTvFullScreen> createState() => _DirectTvFullScreenState();
}

class _DirectTvFullScreenState extends State<_DirectTvFullScreen> {
  late final WebViewController _fullScreenController;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    _fullScreenController = WebViewController();
    _fullScreenController.setJavaScriptMode(JavaScriptMode.unrestricted);
    _fullScreenController.setUserAgent(widget.userAgent);
    _fullScreenController.setBackgroundColor(Colors.black);

    if (_fullScreenController.platform is AndroidWebViewController) {
      (_fullScreenController.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    _fullScreenController.setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (String url) {
          _fullScreenController.runJavaScript('''
            var style = document.createElement('style');
            style.innerHTML = 'video, iframe, object, embed { width: 100vw !important; height: 100vh !important; position: fixed !important; top: 0 !important; left: 0 !important; z-index: 999999 !important; }';
            document.head.appendChild(style);
          ''');

          _forceAutoPlayFullScreen();
        },
      ),
    );

    _fullScreenController.loadRequest(Uri.parse(widget.tvUrl));
  }

  void _forceAutoPlayFullScreen() {
    _fullScreenController.runJavaScript('''
      function tryPlay() {
        var videos = document.querySelectorAll('video');
        videos.forEach(function(video) {
          video.setAttribute('playsinline', 'true');
          video.setAttribute('webkit-playsinline', 'true');
          video.muted = false;
          
          var playPromise = video.play();
          if (playPromise !== undefined) {
            playPromise.catch(function() {
              video.muted = true;
              video.play();
            });
          }
        });
        var playBtn = document.querySelector('.play-button, .vjs-play-control, [aria-label="Play"], .vjs-big-play-button');
        if (playBtn) {
          playBtn.click();
        }
      }
      tryPlay();
      setTimeout(tryPlay, 800);
      setTimeout(tryPlay, 2000);
    ''');
  }

  void _safeExit() async {
    await _fullScreenController.loadRequest(Uri.parse("about:blank"));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    if (isPortrait) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pop(context);
      });
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: WebViewWidget(controller: _fullScreenController),
          ),
          Positioned(
            top: 15,
            left: 15,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.black38,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.fullscreen_exit,
                  color: Colors.white,
                  size: 26,
                ),
                onPressed: _safeExit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TvPlaylistCard extends StatelessWidget {
  final String title;
  final String imageUrl;
  final VoidCallback onTap;

  const TvPlaylistCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E26) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black54 : const Color(0xFFF0F0F0),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[800],
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : Container(
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.play_circle_fill,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF111116),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}*/

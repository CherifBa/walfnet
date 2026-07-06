import 'dart:io';
import 'dart:async';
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

class _TvPageState extends State<TvPage> with WidgetsBindingObserver {
  late final WebViewController _webController;
  final String _tvUrl = dotenv.env['WALF_TV_URL'] ?? "";

  final ScrollController _programmesScrollController = ScrollController();
  Timer? _grilleTimer;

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

  // État du lecteur en direct (Play / Pause)
  bool _isLivePlaying = true;

  String get _userAgent {
    if (Platform.isIOS) {
      return 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1';
    }
    return 'Mozilla/5.0 (Linux; Android 13; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Mobile Safari/537.36';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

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
            setState(() => _isLivePlaying = true);
          }
        },
      ),
    );

    _setupDynamicProgramming();

    _grilleTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (mounted && _isPageVisible && !_isPlayingReplay) {
        _checkAndUpdateCurrentProgramme();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _grilleTimer?.cancel();
    _programmesScrollController.dispose();
    _youtubeController?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _webController.loadRequest(Uri.parse("about:blank"));
      _youtubeController?.pause();
    } else if (state == AppLifecycleState.resumed && _isPageVisible) {
      if (!_isPlayingReplay) {
        _webController.loadRequest(Uri.parse(_tvUrl));
        setState(() => _isLivePlaying = true);
      } else {
        _youtubeController?.play();
      }
    }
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

  void _checkAndUpdateCurrentProgramme() {
    if (_programmesDuJour.isEmpty) {
      return;
    }

    final maintenant = DateTime.now().toUtc();
    final minutesActuelles = (maintenant.hour * 60) + maintenant.minute;

    int nouvelIndex = 0;
    for (int i = 0; i < _programmesDuJour.length; i++) {
      final prog = _programmesDuJour[i];
      if (minutesActuelles >= (prog['start'] as int) &&
          minutesActuelles < (prog['end'] as int)) {
        nouvelIndex = i;
        break;
      }
    }

    if (nouvelIndex != _selectedProgrammeIndex) {
      setState(() {
        _selectedProgrammeIndex = nouvelIndex;
      });
      _fetchPlaylistVideos(_programmesDuJour[nouvelIndex]['playlistId']);
      _scrollToSelectedProgramme(nouvelIndex);
    }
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
            playPromise.catch(function() {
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
        if (playBtn) {
          playBtn.click();
        }
      }
      tryPlay();
      setTimeout(tryPlay, 1000);
      setTimeout(tryPlay, 2500);
    ''');
  }

  void _toggleLivePlayPause() {
    setState(() {
      _isLivePlaying = !_isLivePlaying;
    });

    if (_isLivePlaying) {
      _webController.runJavaScript('''
        var videos = document.querySelectorAll('video');
        videos.forEach(function(video) { video.play(); });
        var playBtn = document.querySelector('.play-button, .vjs-play-control, [aria-label="Play"], .vjs-big-play-button');
        if (playBtn && playBtn.classList.contains('vjs-paused')) { playBtn.click(); }
      ''');
    } else {
      _webController.runJavaScript('''
        var videos = document.querySelectorAll('video');
        videos.forEach(function(video) { video.pause(); });
        var pauseBtn = document.querySelector('.vjs-play-control, [aria-label="Pause"]');
        if (pauseBtn && !pauseBtn.classList.contains('vjs-paused')) { pauseBtn.click(); }
      ''');
    }
  }

  // Permet de basculer manuellement en mode plein écran paysage
  void _openManualFullScreen() async {
    if (_isLandscapeOpened) return;

    setState(() {
      _isLandscapeOpened = true;
    });

    await _webController.loadRequest(Uri.parse("about:blank"));

    // Correction linter : Utilisation de 'mounted' natif au lieu de 'context.mounted'
    if (!mounted) return;

    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (context) =>
            _DirectTvFullScreen(tvUrl: _tvUrl, userAgent: _userAgent),
      ),
    );

    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    if (mounted) {
      setState(() => _isLandscapeOpened = false);
    }

    if (_isPageVisible && !_isPlayingReplay) {
      _webController.loadRequest(Uri.parse(_tvUrl));
      setState(() => _isLivePlaying = true);
    }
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

    _programmesScrollController.animateTo(
      targetOffset.clamp(0.0, maxScroll),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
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
      setState(() => _isLivePlaying = true);
    }
    setState(() {
      _isPlayingReplay = false;
      _currentVideoTitle = null;
    });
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

        if (visiblePercentage < 10) {
          if (_isPageVisible) {
            setState(() => _isPageVisible = false);
            _webController.loadRequest(Uri.parse("about:blank"));
            _youtubeController?.pause();
          }
        } else if (visiblePercentage > 80) {
          if (!_isPageVisible) {
            setState(() => _isPageVisible = true);
            if (!_isPlayingReplay) {
              _webController.loadRequest(Uri.parse(_tvUrl));
              setState(() => _isLivePlaying = true);
            } else {
              _youtubeController?.play();
            }
          }
        }
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          if (!_isPageVisible) {
            return Scaffold(
              backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
              body: const SizedBox.shrink(),
            );
          }

          if (orientation == Orientation.landscape &&
              !_isLandscapeOpened &&
              !_isPlayingReplay) {
            _isLandscapeOpened = true;

            WidgetsBinding.instance.addPostFrameCallback((_) async {
              await _webController.loadRequest(Uri.parse("about:blank"));

              // Correction linter : Utilisation de 'mounted' natif au lieu de 'context.mounted'
              if (!mounted) return;

              await Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (context) =>
                      _DirectTvFullScreen(tvUrl: _tvUrl, userAgent: _userAgent),
                ),
              );

              await SystemChrome.setPreferredOrientations([
                DeviceOrientation.portraitUp,
              ]);

              if (mounted) {
                setState(() => _isLandscapeOpened = false);
              }

              if (_isPageVisible && !_isPlayingReplay) {
                _webController.loadRequest(Uri.parse(_tvUrl));
                setState(() => _isLivePlaying = true);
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
                          : Stack(
                              children: [
                                Positioned.fill(
                                  child: WebViewWidget(
                                    controller: _webController,
                                  ),
                                ),
                                // Bouton Play/Pause à GAUCHE
                                Positioned(
                                  bottom: 10,
                                  left: 10,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.6,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      icon: Icon(
                                        _isLivePlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                      onPressed: _toggleLivePlayPause,
                                    ),
                                  ),
                                ),
                                // Bouton Plein Écran à DROITE
                                Positioned(
                                  bottom: 10,
                                  right: 10,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.6,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.fullscreen_rounded,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                      onPressed: _openManualFullScreen,
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
                                  setState(
                                    () => _selectedProgrammeIndex = index,
                                  );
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
    // Correction ici : vérification du mounted natif avant le pop
    if (mounted) {
      Navigator.of(context).pop();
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
        // Correction ici : vérification du mounted natif dans le callback
        if (mounted) {
          Navigator.of(context).maybePop();
        }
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
import 'dart:async';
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

class _TvPageState extends State<TvPage> with WidgetsBindingObserver {
  late final WebViewController _webController;
  final String _tvUrl = dotenv.env['WALF_TV_URL'] ?? "";

  final ScrollController _programmesScrollController = ScrollController();
  Timer? _grilleTimer;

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
    WidgetsBinding.instance.addObserver(this);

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

    _grilleTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (mounted && _isPageVisible && !_isPlayingReplay) {
        _checkAndUpdateCurrentProgramme();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _grilleTimer?.cancel();
    _programmesScrollController.dispose();
    _youtubeController?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _webController.loadRequest(Uri.parse("about:blank"));
      _youtubeController?.pause();
    } else if (state == AppLifecycleState.resumed && _isPageVisible) {
      if (!_isPlayingReplay) {
        _webController.loadRequest(Uri.parse(_tvUrl));
      } else {
        _youtubeController?.play();
      }
    }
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

  void _checkAndUpdateCurrentProgramme() {
    if (_programmesDuJour.isEmpty) {
      return;
    }

    final maintenant = DateTime.now().toUtc();
    final minutesActuelles = (maintenant.hour * 60) + maintenant.minute;

    int nouvelIndex = 0;
    for (int i = 0; i < _programmesDuJour.length; i++) {
      final prog = _programmesDuJour[i];
      if (minutesActuelles >= (prog['start'] as int) &&
          minutesActuelles < (prog['end'] as int)) {
        nouvelIndex = i;
        break;
      }
    }

    if (nouvelIndex != _selectedProgrammeIndex) {
      setState(() {
        _selectedProgrammeIndex = nouvelIndex;
      });
      _fetchPlaylistVideos(_programmesDuJour[nouvelIndex]['playlistId']);
      _scrollToSelectedProgramme(nouvelIndex);
    }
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
            playPromise.catch(function() {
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
        if (playBtn) {
          playBtn.click();
        }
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

    _programmesScrollController.animateTo(
      targetOffset.clamp(0.0, maxScroll),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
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

        if (visiblePercentage < 10) {
          if (_isPageVisible) {
            setState(() => _isPageVisible = false);
            _webController.loadRequest(Uri.parse("about:blank"));
            _youtubeController?.pause();
          }
        } else if (visiblePercentage > 80) {
          if (!_isPageVisible) {
            setState(() => _isPageVisible = true);
            if (!_isPlayingReplay) {
              _webController.loadRequest(Uri.parse(_tvUrl));
            } else {
              _youtubeController?.play();
            }
          }
        }
      },
      child: OrientationBuilder(
        builder: (context, orientation) {
          if (!_isPageVisible) {
            return Scaffold(
              backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
              body: const SizedBox.shrink(),
            );
          }

          // FIX: Protected context lifecycle inside Orientation updates
          if (orientation == Orientation.landscape &&
              !_isLandscapeOpened &&
              !_isPlayingReplay) {
            _isLandscapeOpened = true;

            WidgetsBinding.instance.addPostFrameCallback((_) async {
              await _webController.loadRequest(Uri.parse("about:blank"));

              if (!context.mounted) return;

              // Force direct layout routing safely
              await Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(
                  builder: (context) =>
                      _DirectTvFullScreen(tvUrl: _tvUrl, userAgent: _userAgent),
                ),
              );

              // Reset to allow natural system handling upon target closure
              await SystemChrome.setPreferredOrientations([
                DeviceOrientation.portraitUp,
              ]);

              if (mounted) {
                setState(() => _isLandscapeOpened = false);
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
                                  setState(
                                    () => _selectedProgrammeIndex = index,
                                  );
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
    // Rely on the parent widget to reset orientations cleanly on pop callback
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    // FIX: Moved the auto-pop loop trigger out of direct layout building execution context
    if (isPortrait) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.maybePop(context);
        }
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
*/

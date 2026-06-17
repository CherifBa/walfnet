import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart' as xml;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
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

  List<Map<String, dynamic>> _programmesDuJour = [];
  List<YoutubeVideo> _videos = [];

  int _selectedProgrammeIndex = 0;
  bool _isLoadingProgrammes = true;
  bool _isLoadingVideos = false;

  // Gestion du lecteur unique fusionné
  YoutubePlayerController? _youtubeController;
  bool _isPlayingReplay = false;
  String? _currentVideoTitle;

  bool _isLandscapeOpened = false;

  @override
  void initState() {
    super.initState();

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFBFBFD))
      ..loadRequest(Uri.parse(_tvUrl));

    _setupDynamicProgramming();
  }

  @override
  void dispose() {
    _youtubeController?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  // Se déclenche au clic sur un replay : Coupe le direct et charge YouTube dans la même zone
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

  // Ferme le replay et recharge le flux Webview du direct
  void _closeVideo() {
    _youtubeController?.pause();
    _webController.loadRequest(Uri.parse(_tvUrl));
    setState(() {
      _isPlayingReplay = false;
      _currentVideoTitle = null;
    });
  }

  void _openLandscapeFullScreen() async {
    _isLandscapeOpened = true;
    await _webController.loadRequest(Uri.parse("about:blank"));

    if (!mounted) return;

    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (context) => _DirectTvFullScreen(tvUrl: _tvUrl),
      ),
    );

    _isLandscapeOpened = false;
    _webController.loadRequest(Uri.parse(_tvUrl));
  }

  void _setupDynamicProgramming() {
    final maintenant = DateTime.now().toUtc();
    final jourSemaine = maintenant.weekday;
    final minutesActuelles = (maintenant.hour * 60) + maintenant.minute;

    final List<Map<String, dynamic>> grilleComplete = [
      {
        'name': 'Réveil',
        'start': 8 * 60 + 0,
        'end': 10 * 60 + 0,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkJoWaD60PyrU4BuyoPKt_DA',
      },
      {
        'name': 'Matinale+',
        'start': 10 * 60 + 0,
        'end': 12 * 60 + 30,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkJH2Q6kNlSK_YT3fSAoUZ6D',
      },
      {
        'name': 'JT Walf',
        'start': 13 * 60 + 0,
        'end': 15 * 60 + 0,
        'jours': [1, 2, 3, 4, 5, 6, 7],
        'playlistId': 'PL0OucuwDrrkJH7Jsuo91sPxT7JP8BgXv9',
      },
      {
        'name': 'Ettu transport',
        'start': 16 * 60 + 0,
        'end': 17 * 60 + 0,
        'jours': [1],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Jakarlo Askan wi',
        'start': 16 * 60 + 0,
        'end': 17 * 60 + 0,
        'jours': [2],
        'playlistId': 'PL0OucuwDrrkIzBxF7VajnNNSGmoTBT428',
      },
      {
        'name': 'Keur Gui',
        'start': 16 * 60 + 0,
        'end': 17 * 60 + 0,
        'jours': [3],
        'playlistId': 'PL0OucuwDrrkI_8p4CRxHhlzdJo44pPDZU',
      },
      {
        'name': 'Taku Show',
        'start': 17 * 60 + 0,
        'end': 18 * 60 + 0,
        'jours': [1, 2, 3, 4],
        'playlistId': 'PL0OucuwDrrkIFhF3VfUqhM-mGzIHBHZNd',
      },
      {
        'name': 'Édition du soir',
        'start': 19 * 60 + 0,
        'end': 20 * 60 + 0,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkLVDOWnEcW5fkGvbwWGR-ow',
      },
      {
        'name': 'Walf Sport',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [1],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Balance',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [2],
        'playlistId': 'PL0OucuwDrrkKrsjCDiSGn3UATuXfS42K4',
      },
      {
        'name': 'Grand Palace',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [3],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Diné ak Diamono',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [4],
        'playlistId': 'PL0OucuwDrrkJvhLr5BMwXM9d_RWYHRwGo',
      },
      {
        'name': 'Fatwa',
        'start': 10 * 60 + 0,
        'end': 11 * 60 + 0,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkJUY04BQjrYCt-dJ5KltT7s',
      },
      {
        'name': 'Tente yii',
        'start': 11 * 60 + 0,
        'end': 13 * 60 + 0,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkKHAfDtTVjkM2Oy8FtsuwNj',
      },
      {
        'name': 'Pencoo',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkKjRRujyCcHpujTba1hFNWZ',
      },
      {
        'name': 'Actu en 7',
        'start': 19 * 60 + 0,
        'end': 20 * 60 + 0,
        'jours': [6],
        'playlistId': 'PL0OucuwDrrkLNHaVFiO940s66G7f64irq',
      },
      {
        'name': 'Walf Show',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [6],
        'playlistId': 'PL0OucuwDrrkIRxCkiWZmnPUtv1Ax7U8mv',
      },
      {
        'name': 'Selebé Yoon',
        'start': 10 * 60 + 0,
        'end': 12 * 60 + 0,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkLn6MqOWbEJSltcKseyowYd',
      },
      {
        'name': 'Opinion',
        'start': 15 * 60 + 0,
        'end': 16 * 60 + 0,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkL03HEz1pvZVeLhlE304xME',
      },
      {
        'name': 'Lamb Ji',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkLBNEzbUFYJkABXO3RFKg_D',
      },
    ];

    final filtrageJour = grilleComplete.where((prog) {
      final List<int> jours = prog['jours'];
      return jours.contains(jourSemaine);
    }).toList();

    filtrageJour.sort((a, b) => a['start'].compareTo(b['start']));

    int indexEnCours = 0;
    for (int i = 0; i < filtrageJour.length; i++) {
      final prog = filtrageJour[i];
      if (minutesActuelles >= prog['start'] && minutesActuelles < prog['end']) {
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
      }
    }
  }

  Future<void> _fetchPlaylistVideos(String playlistId) async {
    if (!mounted) return;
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
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    if (isLandscape && !_isLandscapeOpened && !_isPlayingReplay) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openLandscapeFullScreen();
      });
    }

    // PLUS DE SCAFFOLD ICI : Un Container simple pour s'insérer proprement dans l'IndexedStack global
    return PopScope(
      canPop: !_isPlayingReplay,
      onPopInvokedWithResult: (didPop, result) {
        if (_isPlayingReplay) {
          _closeVideo();
        }
      },
      child: Container(
        color: isDark ? const Color(0xFF111116) : Colors.white,
        child: SafeArea(
          child: Column(
            children: [
              // LECTEUR UNIQUE EN HAUT (Flippe entre WebView Direct et Lecteur Replay)
              AspectRatio(
                aspectRatio: 16 / 9,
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

              // Bandeau d'information et de fermeture si un Replay est actif
              if (_isPlayingReplay)
                Container(
                  color: const Color.fromARGB(255, 241, 88, 77),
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

              // Chips des catégories de Programmes
              if (!_isLoadingProgrammes)
                SizedBox(
                  height: 38,
                  child: ListView.builder(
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
                                : (isDark ? Colors.white70 : Colors.black87),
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
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),

              const SizedBox(height: 15),

              // Liste des vidéos Replays en dessous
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
                            onTap: () => _playVideo(video.videoId, video.title),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DirectTvFullScreen extends StatefulWidget {
  final String tvUrl;
  const _DirectTvFullScreen({required this.tvUrl});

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

    _fullScreenController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            _fullScreenController.runJavaScript('''
              var style = document.createElement('style');
              style.innerHTML = 'video, iframe, object, embed { width: 100vw !important; height: 100vh !important; position: fixed !important; top: 0 !important; left: 0 !important; z-index: 999999 !important; }';
              document.head.appendChild(style);
            ''');
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.tvUrl));
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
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
                onPressed: () => Navigator.pop(context),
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


/*import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart' as xml;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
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

  List<Map<String, dynamic>> _programmesDuJour = [];
  List<YoutubeVideo> _videos = [];

  int _selectedProgrammeIndex = 0;
  bool _isLoadingProgrammes = true;
  bool _isLoadingVideos = false;

  String? _currentVideoId;
  String? _currentVideoTitle;
  bool _isShowingPlayerPage = false;

  bool _isLandscapeOpened = false;

  @override
  void initState() {
    super.initState();

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFBFBFD))
      ..loadRequest(Uri.parse(_tvUrl));

    _setupDynamicProgramming();
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  void _setupDynamicProgramming() {
    final maintenant = DateTime.now().toUtc();
    final jourSemaine = maintenant.weekday;
    final minutesActuelles = (maintenant.hour * 60) + maintenant.minute;

    final List<Map<String, dynamic>> grilleComplete = [
      {
        'name': 'Réveil',
        'start': 8 * 60 + 0,
        'end': 10 * 60 + 0,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkJoWaD60PyrU4BuyoPKt_DA',
      },
      {
        'name': 'Matinale+',
        'start': 10 * 60 + 0,
        'end': 12 * 60 + 30,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkJH2Q6kNlSK_YT3fSAoUZ6D',
      },
      {
        'name': 'JT Walf',
        'start': 13 * 60 + 0,
        'end': 15 * 60 + 0,
        'jours': [1, 2, 3, 4, 5, 6, 7],
        'playlistId': 'PL0OucuwDrrkJH7Jsuo91sPxT7JP8BgXv9',
      },
      {
        'name': 'Ettu transport',
        'start': 16 * 60 + 0,
        'end': 17 * 60 + 0,
        'jours': [1],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Jakarlo Askan wi',
        'start': 16 * 60 + 0,
        'end': 17 * 60 + 0,
        'jours': [2],
        'playlistId': 'PL0OucuwDrrkIzBxF7VajnNNSGmoTBT428',
      },
      {
        'name': 'Keur Gui',
        'start': 16 * 60 + 0,
        'end': 17 * 60 + 0,
        'jours': [3],
        'playlistId': 'PL0OucuwDrrkI_8p4CRxHhlzdJo44pPDZU',
      },
      {
        'name': 'Taku Show',
        'start': 17 * 60 + 0,
        'end': 18 * 60 + 0,
        'jours': [1, 2, 3, 4],
        'playlistId': 'PL0OucuwDrrkIFhF3VfUqhM-mGzIHBHZNd',
      },
      {
        'name': 'Édition du soir',
        'start': 19 * 60 + 0,
        'end': 20 * 60 + 0,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkLVDOWnEcW5fkGvbwWGR-ow',
      },
      {
        'name': 'Walf Sport',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [1],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Balance',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [2],
        'playlistId': 'PL0OucuwDrrkKrsjCDiSGn3UATuXfS42K4',
      },
      {
        'name': 'Grand Palace',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [3],
        'playlistId': 'PL0OucuwDrrkJ_IHN6sY0NRKheMKbe0JIv',
      },
      {
        'name': 'Diné ak Diamono',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [4],
        'playlistId': 'PL0OucuwDrrkJvhLr5BMwXM9d_RWYHRwGo',
      },
      {
        'name': 'Fatwa',
        'start': 10 * 60 + 0,
        'end': 11 * 60 + 0,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkJUY04BQjrYCt-dJ5KltT7s',
      },
      {
        'name': 'Tente yii',
        'start': 11 * 60 + 0,
        'end': 13 * 60 + 0,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkKHAfDtTVjkM2Oy8FtsuwNj',
      },
      {
        'name': 'Pencoo',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkKjRRujyCcHpujTba1hFNWZ',
      },
      {
        'name': 'Actu en 7',
        'start': 19 * 60 + 0,
        'end': 20 * 60 + 0,
        'jours': [6],
        'playlistId': 'PL0OucuwDrrkLNHaVFiO940s66G7f64irq',
      },
      {
        'name': 'Walf Show',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [6],
        'playlistId': 'PL0OucuwDrrkIRxCkiWZmnPUtv1Ax7U8mv',
      },
      {
        'name': 'Selebé Yoon',
        'start': 10 * 60 + 0,
        'end': 12 * 60 + 0,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkLn6MqOWbEJSltcKseyowYd',
      },
      {
        'name': 'Opinion',
        'start': 15 * 60 + 0,
        'end': 16 * 60 + 0,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkL03HEz1pvZVeLhlE304xME',
      },
      {
        'name': 'Lamb Ji',
        'start': 21 * 60 + 0,
        'end': 23 * 60 + 0,
        'jours': [7],
        'playlistId': 'PL0OucuwDrrkLBNEzbUFYJkABXO3RFKg_D',
      },
    ];

    final filtrageJour = grilleComplete.where((prog) {
      final List<int> jours = prog['jours'];
      return jours.contains(jourSemaine);
    }).toList();

    filtrageJour.sort((a, b) => a['start'].compareTo(b['start']));

    int indexEnCours = 0;
    for (int i = 0; i < filtrageJour.length; i++) {
      final prog = filtrageJour[i];
      if (minutesActuelles >= prog['start'] && minutesActuelles < prog['end']) {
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
      }
    }
  }

  Future<void> _fetchPlaylistVideos(String playlistId) async {
    if (!mounted) return;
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
      } else {
        throw Exception();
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

  // Coupe le direct TV local et ouvre le Replay YouTube
  void _playVideo(String videoId, String title) {
    _webController.loadRequest(Uri.parse("about:blank"));

    setState(() {
      _currentVideoId = videoId;
      _currentVideoTitle = title;
      _isShowingPlayerPage = true;
    });
  }

  // Ferme le lecteur YouTube Replay et recharge la TV en direct
  void _closeVideo() {
    setState(() {
      _isShowingPlayerPage = false;
    });
    _webController.loadRequest(Uri.parse(_tvUrl));
  }

  // Ouvre le direct web sur un écran isolé sans barres ni menus lors du passage en paysage
  void _openLandscapeFullScreen() async {
    _isLandscapeOpened = true;

    // Met en pause l'iFrame de cette page pour économiser la bande passante
    await _webController.loadRequest(Uri.parse("about:blank"));

    if (!mounted) return;

    // Ouvre la vue plein écran (Racine du navigateur pour bypasser la BottomNavigationBar)
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (context) => _DirectTvFullScreen(tvUrl: _tvUrl),
      ),
    );

    // Au retour en mode portrait
    _isLandscapeOpened = false;
    _webController.loadRequest(Uri.parse(_tvUrl)); // Relance le direct local
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    // Déclenchement automatique du plein écran isolé en cas de rotation physique
    if (isLandscape && !_isLandscapeOpened && !_isShowingPlayerPage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _openLandscapeFullScreen();
      });
    }

    return PopScope(
      canPop: !_isShowingPlayerPage,
      onPopInvokedWithResult: (didPop, result) {
        if (_isShowingPlayerPage) {
          _closeVideo();
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
        body: SafeArea(
          child: Stack(
            children: [
              // Interface principale TV (Portrait)
              Column(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: WebViewWidget(controller: _webController),
                  ),
                  const SizedBox(height: 15),
                  _isLoadingProgrammes
                      ? const SizedBox(height: 38)
                      : SizedBox(
                          height: 38,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            physics: const BouncingScrollPhysics(),
                            itemCount: _programmesDuJour.length,
                            itemBuilder: (context, index) {
                              final isSelected =
                                  index == _selectedProgrammeIndex;
                              return Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: ChoiceChip(
                                  label: Text(
                                    _programmesDuJour[index]['name']!,
                                  ),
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

              // Superposition de l'écran Replay YouTube
              if (_isShowingPlayerPage && _currentVideoId != null)
                Positioned.fill(
                  child: _InternalVideoPlayerScreen(
                    videoId: _currentVideoId!,
                    title: _currentVideoTitle ?? "",
                    onClose: _closeVideo,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DirectTvFullScreen extends StatefulWidget {
  final String tvUrl;
  const _DirectTvFullScreen({required this.tvUrl});

  @override
  State<_DirectTvFullScreen> createState() => _DirectTvFullScreenState();
}

class _DirectTvFullScreenState extends State<_DirectTvFullScreen> {
  late final WebViewController _fullScreenController;

  @override
  void initState() {
    super.initState();

    // Activer le mode plein écran immersif total de l'appareil
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    _fullScreenController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            // Injection de règles CSS pour forcer le lecteur HTML5 de la page à s'étirer à 100%
            _fullScreenController.runJavaScript('''
              var style = document.createElement('style');
              style.innerHTML = 'video, iframe, object, embed { width: 100vw !important; height: 100vh !important; position: fixed !important; top: 0 !important; left: 0 !important; z-index: 999999 !important; }';
              document.head.appendChild(style);
            ''');
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.tvUrl));
  }

  @override
  void dispose() {
    // Restitution des configurations par défaut lors de la fermeture
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;

    // Si le smartphone est redressé verticalement, l'écran se ferme tout seul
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
          // Petit bouton d'échappement discret au cas où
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
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InternalVideoPlayerScreen extends StatefulWidget {
  final String videoId;
  final String title;
  final VoidCallback onClose;

  const _InternalVideoPlayerScreen({
    required this.videoId,
    required this.title,
    required this.onClose,
  });

  @override
  State<_InternalVideoPlayerScreen> createState() =>
      _InternalVideoPlayerScreenState();
}

class _InternalVideoPlayerScreenState
    extends State<_InternalVideoPlayerScreen> {
  late YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      initialVideoId: widget.videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        disableDragSeek: false,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayerBuilder(
      onEnterFullScreen: () {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      },
      onExitFullScreen: () {
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: SystemUiOverlay.values,
        );
        SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      },
      player: YoutubePlayer(
        controller: _controller,
        showVideoProgressIndicator: true,
        progressIndicatorColor: const Color(0xFFD21C0F),
      ),
      builder: (context, player) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                if (_controller.value.isFullScreen) {
                  _controller.toggleFullScreenMode();
                } else {
                  widget.onClose();
                }
              },
            ),
          ),
          body: Center(
            child: AspectRatio(aspectRatio: 16 / 9, child: player),
          ),
        );
      },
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
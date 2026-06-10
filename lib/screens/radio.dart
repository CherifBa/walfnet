// lib/screens/radio_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:xml/xml.dart' as xml;
import 'package:youtube_player_flutter/youtube_player_flutter.dart'; // 🚀 AJOUT

class RadioPage extends StatefulWidget {
  const RadioPage({super.key});

  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage>
    with AutomaticKeepAliveClientMixin {
  final _player = AudioPlayer();
  bool _isPlaying = false;

  List<Map<String, String>> _videos = [];
  bool _isLoadingPlaylist = true;
  bool _hasPlaylistError = false;

  final List<Map<String, String>> _playlists = [
    {'name': 'Diométe', 'id': 'PL0OucuwDrrkIlfSwK_XNlc9GSPpC3oddw'},
    {'name': 'Képar Gui', 'id': 'PL0OucuwDrrkKYyrgYt27H0f1kT6Ow7ZSP'},
    {'name': 'Wax Sa Xalat', 'id': 'PL0OucuwDrrkIs08vMKYLQdgwUyTs0CvUt'},
    {'name': 'Walf Aurore', 'id': 'PL0OucuwDrrkIISNeRkNEo1u34qYqmS1ca'},
  ];

  int _selectedPlaylistIndex = 0;

  // 🚀 VARIABLES POUR LA GESTION DU LECTEUR YOUTUBE EN SUPERPOSITION
  String? _currentVideoId;
  String? _currentVideoTitle;
  bool _isShowingPlayerPage = false;
  bool _wasRadioPlayingBeforeVideo = false; // Mémorise si la radio tournait

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initRadio();
    _resetAndAllowRotation();
    _fetchYoutubePlaylistRSS(_playlists[_selectedPlaylistIndex]['id']!);

    _player.playingStream.listen((playing) {
      if (mounted) {
        setState(() {
          _isPlaying = playing;
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resetAndAllowRotation();
  }

  void _resetAndAllowRotation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _initRadio() async {
    try {
      await _player.setAudioSource(
        AudioSource.uri(
          Uri.parse("http://10gb1.acangroup.org:1980/walffm"),
          tag: MediaItem(
            id: 'walffm_stream',
            album: "Walf Groupe",
            title: "Walf FM - En Direct",
            artist: "La voix de ceux qui n'ont pas de voix",
            artUri: Uri.parse(
              "https://walf-groupe.com/wp-content/uploads/2024/logo.png",
            ),
          ),
        ),
        preload: false,
      );
    } catch (e) {
      debugPrint("Erreur radio : $e");
    }
  }

  Future<void> _fetchYoutubePlaylistRSS(String playlistId) async {
    if (!mounted) return;
    setState(() {
      _isLoadingPlaylist = true;
      _hasPlaylistError = false;
      _videos.clear();
    });

    final String url =
        "https://www.youtube.com/feeds/videos.xml?playlist_id=$playlistId";

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200 && mounted) {
        final document = xml.XmlDocument.parse(response.body);
        final entries = document.findAllElements('entry');
        final List<Map<String, String>> parsedVideos = [];

        for (var entry in entries) {
          final title = entry.findElements('title').first.innerText;
          final videoId = entry.findElements('yt:videoId').first.innerText;
          final thumbnailUrl =
              "https://img.youtube.com/vi/$videoId/hqdefault.jpg";

          parsedVideos.add({
            'title': title,
            'image': thumbnailUrl,
            'id': videoId,
          });
        }

        if (mounted) {
          setState(() {
            _videos = parsedVideos;
            _isLoadingPlaylist = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _hasPlaylistError = true;
            _isLoadingPlaylist = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasPlaylistError = true;
          _isLoadingPlaylist = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    try {
      if (_isPlaying) {
        await _player.pause();
      } else {
        if (_player.audioSource == null) {
          await _initRadio();
        }
        _player.play();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Le flux radio est indisponible.")),
      );
    }
  }

  void _playVideo(String videoId, String title) async {
    _wasRadioPlayingBeforeVideo =
        _isPlaying; // On retient si la radio était active

    if (_isPlaying) {
      await _player.pause(); // Coupe le son du direct radio immédiatement
    }

    setState(() {
      _currentVideoId = videoId;
      _currentVideoTitle = title;
      _isShowingPlayerPage = true;
    });
  }

  void _closeVideo() {
    setState(() {
      _isShowingPlayerPage = false;
    });

    if (_wasRadioPlayingBeforeVideo) {
      _player.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: !_isShowingPlayerPage,
      onPopInvokedWithResult: (didPop, result) {
        if (_isShowingPlayerPage) {
          _closeVideo();
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
        body: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E1E26)
                            : Colors.grey[50],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: _togglePlay,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.red,
                              ),
                              child: Icon(
                                _isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isPlaying ? "EN DIRECT" : "RADIO ARRÊTÉE",
                                  style: TextStyle(
                                    color: _isPlaying
                                        ? Colors.red
                                        : Colors.grey,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _isPlaying
                                      ? "La voix de ceux qui n'ont pas de voix"
                                      : "Cliquez pour écouter",
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white60
                                        : Colors.black54,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_isPlaying)
                            const LiveWaveIndicator()
                          else
                            Row(
                              children: List.generate(
                                4,
                                (index) => Container(
                                  width: 3.5,
                                  height: 4,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E1E26)
                            : Colors.grey[100],
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 25),
                          SizedBox(
                            height: 38,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              physics: const BouncingScrollPhysics(),
                              itemCount: _playlists.length,
                              itemBuilder: (context, index) {
                                final isSelected =
                                    index == _selectedPlaylistIndex;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: ChoiceChip(
                                    label: Text(_playlists[index]['name']!),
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
                                        ? Colors.grey[900]
                                        : Colors.white,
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
                                          _selectedPlaylistIndex = index;
                                        });
                                        _fetchYoutubePlaylistRSS(
                                          _playlists[index]['id']!,
                                        );
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 20),

                          Expanded(
                            child: _isLoadingPlaylist
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.red,
                                    ),
                                  )
                                : _hasPlaylistError
                                ? const Center(
                                    child: Text(
                                      "Impossible de charger les vidéos.",
                                    ),
                                  )
                                : ListView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    itemCount: _videos.length,
                                    itemBuilder: (context, index) {
                                      final video = _videos[index];
                                      return PlaylistCard(
                                        title: video['title'] ?? '',
                                        imageUrl: video['image'] ?? '',
                                        videoId: video['id'] ?? '',
                                        // 🚀 ON PASSE L'ACTION DE LECTURE MODIFIÉE ICI
                                        onTap: () => _playVideo(
                                          video['id']!,
                                          video['title']!,
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ---------------- PAGE 2 : NOUVELLE PAGE PLEIN ÉCRAN SUPERPOSÉE ----------------
            if (_isShowingPlayerPage && _currentVideoId != null)
              Positioned.fill(
                child: _InternalRadioVideoPlayerScreen(
                  videoId: _currentVideoId!,
                  title: _currentVideoTitle ?? "",
                  onClose: _closeVideo,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// 🍿 LE LECTEUR PLEIN ÉCRAN EN SUPERPOSITION POUR LES REPLAYS DE LA RADIO
class _InternalRadioVideoPlayerScreen extends StatefulWidget {
  final String videoId;
  final String title;
  final VoidCallback onClose;

  const _InternalRadioVideoPlayerScreen({
    required this.videoId,
    required this.title,
    required this.onClose,
  });

  @override
  State<_InternalRadioVideoPlayerScreen> createState() =>
      _InternalRadioVideoPlayerScreenState();
}

class _InternalRadioVideoPlayerScreenState
    extends State<_InternalRadioVideoPlayerScreen> {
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

class LiveWaveIndicator extends StatefulWidget {
  const LiveWaveIndicator({super.key});

  @override
  State<LiveWaveIndicator> createState() => _LiveWaveIndicatorState();
}

class _LiveWaveIndicatorState extends State<LiveWaveIndicator>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;
  final int _barCount = 5;
  final List<int> _durations = [450, 600, 350, 500, 400];

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      _barCount,
      (index) => AnimationController(
        vsync: this,
        duration: Duration(milliseconds: _durations[index]),
      ),
    );

    _animations = _controllers.map((controller) {
      return Tween<double>(
        begin: 4.0,
        end: 26.0,
      ).animate(CurvedAnimation(parent: controller, curve: Curves.easeInOut));
    }).toList();

    for (var controller in _controllers) {
      controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(_barCount, (index) {
          return AnimatedBuilder(
            animation: _animations[index],
            builder: (context, child) {
              return Container(
                width: 3.5,
                height: _animations[index].value,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

class PlaylistCard extends StatelessWidget {
  final String title;
  final String imageUrl;
  final String videoId;
  final VoidCallback onTap; // 🚀 AJOUT

  const PlaylistCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.videoId,
    required this.onTap, // 🚀 AJOUT
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap:
          onTap, // 🚀 Modifié pour utiliser la fonction interne au lieu de url_launcher
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16, top: 5),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black54
                  : const Color.fromARGB(255, 244, 242, 242),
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

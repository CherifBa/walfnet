// lib/screens/radio_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart' as xml;

class RadioPage extends StatefulWidget {
  const RadioPage({super.key});

  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage> {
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

  @override
  void initState() {
    super.initState();
    _initRadio();
    _resetAndAllowRotation();
    _fetchYoutubePlaylistRSS(_playlists[_selectedPlaylistIndex]['id']!);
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
        AudioSource.uri(Uri.parse("http://10gb1.acangroup.org:1980/walffm")),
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
        await _player.stop();
      } else {
        await _initRadio();
        _player.play();
      }
      if (mounted) {
        setState(() {
          _isPlaying = !_isPlaying;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Le flux radio est indisponible.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
      /*appBar: AppBar(
        title: const Text(
          "Walf FM",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),*/
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 10),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E26) : Colors.grey[50],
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
                              color: _isPlaying ? Colors.red : Colors.grey,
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
                              color: isDark ? Colors.white60 : Colors.black54,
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
                            margin: const EdgeInsets.symmetric(horizontal: 2),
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
                  color: isDark ? const Color(0xFF1E1E26) : Colors.grey[100],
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
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _playlists.length,
                        itemBuilder: (context, index) {
                          final isSelected = index == _selectedPlaylistIndex;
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
                              child: Text("Impossible de charger les vidéos."),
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

  const PlaylistCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.videoId,
  });

  Future<void> _openVideo() async {
    final Uri url = Uri.parse("https://www.youtube.com/watch?v=$videoId");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: _openVideo,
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

/*import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart' as xml;

class RadioPage extends StatefulWidget {
  const RadioPage({super.key});

  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage> {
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

  @override
  void initState() {
    super.initState();
    _initRadio();
    _resetAndAllowRotation();
    _fetchYoutubePlaylistRSS(_playlists[_selectedPlaylistIndex]['id']!);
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
        AudioSource.uri(Uri.parse("http://10gb1.acangroup.org:1980/walffm")),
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
        await _player.stop();
      } else {
        _initRadio();
        _player.play();
      }
      if (mounted) {
        setState(() {
          _isPlaying = !_isPlaying;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Le flux radio est indisponible.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
      appBar: AppBar(
        title: const Text(
          "Walf FM",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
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
                    color: isDark ? const Color(0xFF1E1E26) : Colors.grey[50],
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
                                color: _isPlaying ? Colors.red : Colors.grey,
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
                                color: isDark ? Colors.white60 : Colors.black54,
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
                              margin: const EdgeInsets.symmetric(horizontal: 2),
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

              Container(
                width: double.infinity,
                height: isLandscape ? 280 : 350,
                padding: const EdgeInsets.only(top: 25, bottom: 10),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E26) : Colors.grey[100],
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 38,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _playlists.length,
                        itemBuilder: (context, index) {
                          final isSelected = index == _selectedPlaylistIndex;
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
                              child: Text("Impossible de charger les vidéos."),
                            )
                          : ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              physics: const BouncingScrollPhysics(),
                              itemCount: _videos.length,
                              itemBuilder: (context, index) {
                                final video = _videos[index];
                                return PlaylistCard(
                                  title: video['title'] ?? '',
                                  imageUrl: video['image'] ?? '',
                                  videoId: video['id'] ?? '',
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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

  const PlaylistCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.videoId,
  });

  Future<void> _openVideo() async {
    final Uri url = Uri.parse("https://www.youtube.com/watch?v=$videoId");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: _openVideo,
      child: Container(
        width: 250,
        margin: const EdgeInsets.only(right: 16, bottom: 20, top: 5),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black54 : Colors.grey.withAlpha(100),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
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
                          size: 30,
                        ),
                      ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF111116),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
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

/*import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart' as xml;

class RadioPage extends StatefulWidget {
  const RadioPage({super.key});

  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage> {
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

  @override
  void initState() {
    super.initState();
    _initRadio();
    _resetAndAllowRotation();
    _fetchYoutubePlaylistRSS(_playlists[_selectedPlaylistIndex]['id']!);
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
        AudioSource.uri(Uri.parse("http://10gb1.acangroup.org:1980/walffm")),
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
        await _player.stop();
      } else {
        _initRadio();
        _player.play();
      }
      if (mounted) {
        setState(() {
          _isPlaying = !_isPlaying;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Le flux radio est indisponible.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
      appBar: AppBar(
        title: const Text(
          "Walf FM",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E26) : Colors.grey[50],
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
                            color: _isPlaying ? Colors.red : Colors.grey,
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
                            color: isDark ? Colors.white60 : Colors.black54,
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
                          margin: const EdgeInsets.symmetric(horizontal: 2),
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
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.only(top: 25, bottom: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E1E26)
                    : const Color.fromARGB(255, 255, 255, 255),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _playlists.length,
                      itemBuilder: (context, index) {
                        final isSelected = index == _selectedPlaylistIndex;
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: ChoiceChip(
                            label: Text(_playlists[index]['name']!),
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
                            child: CircularProgressIndicator(color: Colors.red),
                          )
                        : _hasPlaylistError
                        ? const Center(
                            child: Text("Impossible de charger les vidéos."),
                          )
                        : ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            physics: const BouncingScrollPhysics(),
                            itemCount: _videos.length,
                            itemBuilder: (context, index) {
                              final video = _videos[index];
                              return PlaylistCard(
                                title: video['title'] ?? '',
                                imageUrl: video['image'] ?? '',
                                videoId: video['id'] ?? '',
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

  const PlaylistCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.videoId,
  });

  Future<void> _openVideo() async {
    final Uri url = Uri.parse("https://www.youtube.com/watch?v=$videoId");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: _openVideo,
      child: Container(
        width: 250,
        margin: const EdgeInsets.only(right: 16, bottom: 25, top: 5),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black54 : Colors.grey,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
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
                          size: 30,
                        ),
                      ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF111116),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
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

/*import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart' as xml;

class RadioPage extends StatefulWidget {
  const RadioPage({super.key});

  @override
  State<RadioPage> createState() => _RadioPageState();
}

class _RadioPageState extends State<RadioPage> {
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

  @override
  void initState() {
    super.initState();
    _initRadio();
    _fetchYoutubePlaylistRSS(_playlists[_selectedPlaylistIndex]['id']!);
  }

  Future<void> _initRadio() async {
    try {
      await _player.setAudioSource(
        AudioSource.uri(Uri.parse("http://10gb1.acangroup.org:1980/walffm")),
        preload: false,
      );
    } catch (e) {
      debugPrint("Erreur radio : $e");
    }
  }

  Future<void> _fetchYoutubePlaylistRSS(String playlistId) async {
    setState(() {
      _isLoadingPlaylist = true;
      _hasPlaylistError = false;
      _videos.clear();
    });

    final String url =
        "https://www.youtube.com/feeds/videos.xml?playlist_id=$playlistId";

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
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

        setState(() {
          _videos = parsedVideos;
          _isLoadingPlaylist = false;
        });
      } else {
        setState(() {
          _hasPlaylistError = true;
          _isLoadingPlaylist = false;
        });
      }
    } catch (e) {
      setState(() {
        _hasPlaylistError = true;
        _isLoadingPlaylist = false;
      });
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
        await _player.stop();
      } else {
        _initRadio();
        _player.play();
      }
      setState(() {
        _isPlaying = !_isPlaying;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Le flux radio est indisponible.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
      appBar: AppBar(
        title: const Text(
          "Walf FM",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E26) : Colors.grey[50],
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
                            color: _isPlaying ? Colors.red : Colors.grey,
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
                            color: isDark ? Colors.white60 : Colors.black54,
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
                          margin: const EdgeInsets.symmetric(horizontal: 2),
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
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.only(top: 25, bottom: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E26) : Colors.grey[100],
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _playlists.length,
                      itemBuilder: (context, index) {
                        final isSelected = index == _selectedPlaylistIndex;
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: ChoiceChip(
                            label: Text(_playlists[index]['name']!),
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
                            child: CircularProgressIndicator(color: Colors.red),
                          )
                        : _hasPlaylistError
                        ? const Center(
                            child: Text("Impossible de charger les vidéos."),
                          )
                        : ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            physics: const BouncingScrollPhysics(),
                            itemCount: _videos.length,
                            itemBuilder: (context, index) {
                              final video = _videos[index];
                              return PlaylistCard(
                                title: video['title'] ?? '',
                                imageUrl: video['image'] ?? '',
                                videoId: video['id'] ?? '',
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

  const PlaylistCard({
    super.key,
    required this.title,
    required this.imageUrl,
    required this.videoId,
  });

  Future<void> _openVideo() async {
    final Uri url = Uri.parse("https://www.youtube.com/watch?v=$videoId");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: _openVideo,
      child: Container(
        width: 250,
        margin: const EdgeInsets.only(right: 16, bottom: 25, top: 5),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.white70 : Colors.black87,
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.play_circle_fill,
                          color: Colors.red,
                          size: 30,
                        ),
                      ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF111116),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      //const SizedBox(height: 2),
                      /*const Text(
                        "Regarder l'émission sur Walf TV",
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),*/
                    ],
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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart' as xml;
import '../models/tv.dart';

class TvPage extends StatefulWidget {
  const TvPage({super.key});

  @override
  State<TvPage> createState() => _TvPageState();
}

class _TvPageState extends State<TvPage> {
  late final WebViewController _webController;

  List<Map<String, dynamic>> _programmesDuJour = [];
  List<YoutubeVideo> _videos = [];

  int _selectedProgrammeIndex = 0;
  bool _isLoadingProgrammes = true;
  bool _isLoadingVideos = false;

  @override
  void initState() {
    super.initState();

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFBFBFD))
      ..loadRequest(Uri.parse("https://acangroup.org/aar/walftv_iframe.php"));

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
        'name': 'Saf Sape',
        'start': 10 * 60 + 0,
        'end': 12 * 60 + 30,
        'jours': [1, 2, 3, 4],
        'playlistId': 'PL0OucuwDrrkLuURotfEtVJaH6v1Kux42o',
      },
      {
        'name': 'JT Walf',
        'start': 13 * 60 + 0,
        'end': 15 * 60 + 0,
        'jours': [1, 2, 3, 4, 5],
        'playlistId': 'PL0OucuwDrrkLBPvSQYwdSrRHymfcEYMnR',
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
        'end': 12 * 60 + 30,
        'jours': [5],
        'playlistId': 'PL0OucuwDrrkJUY04BQjrYCt-dJ5KltT7s',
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
          final videoId = entry.findElements('yt:videoId').first.innerText;
          final publishedDate = entry.findElements('published').first.innerText;
          final thumbUrl = "https://img.youtube.com/vi/$videoId/mqdefault.jpg";

          parsedVideos.add(
            YoutubeVideo(
              title: title,
              thumbnailUrl: thumbUrl,
              id: videoId,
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

  Future<void> _openVideo(String videoId) async {
    if (videoId.isEmpty) return;
    final Uri url = Uri.parse("https://www.youtube.com/watch?v=$videoId");

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible d'ouvrir la vidéo")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
      body: SafeArea(
        child: Column(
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

            // SEULE CETTE ZONE DE VIDÉOS INTERNES EST SCROLLABLE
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
                          onTap: () => _openVideo(video.id),
                        );
                      },
                    ),
            ),
          ],
        ),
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

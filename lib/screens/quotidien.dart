import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as parser;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';

class QuotidienPage extends StatefulWidget {
  const QuotidienPage({super.key});

  @override
  State<QuotidienPage> createState() => _QuotidienPageState();
}

class _QuotidienPageState extends State<QuotidienPage>
    with AutomaticKeepAliveClientMixin {
  String? _localPdfPath;
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = "";

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetchAndLoadDearFlipPdf();
  }

  Future<void> _fetchAndLoadDearFlipPdf() async {
    try {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });

      final Map<String, String> headers = {
        "User-Agent":
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
        "Accept":
            "text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8",
      };

      final response = await http.get(
        Uri.parse("https://walf-groupe.com/le-quotidien-du-jour"),
        headers: headers,
      );

      if (response.statusCode == 200) {
        String? pdfUrl;

        if (response.body.contains('"source"')) {
          RegExp regExp = RegExp(r'https?:\\?/\\?/[^\s"\?<>]*\.pdf');
          var match = regExp.firstMatch(response.body);

          if (match != null) {
            pdfUrl = match.group(0)!.replaceAll(r'\/', '/');
          }
        }

        if (pdfUrl == null) {
          var document = parser.parse(response.body);
          var dfElements = document.querySelectorAll(
            '.df-book, .df-lite, [data-source]',
          );
          for (var element in dfElements) {
            String? source =
                element.attributes['data-source'] ??
                element.attributes['source'];
            if (source != null && source.contains('.pdf')) {
              pdfUrl = source;
              break;
            }
          }
        }

        if (pdfUrl == null) {
          var document = parser.parse(response.body);
          var links = document.querySelectorAll('a');
          for (var link in links) {
            var href = link.attributes['href'];
            if (href != null && href.contains('.pdf')) {
              pdfUrl = href;
              break;
            }
          }
        }

        if (pdfUrl != null) {
          debugPrint("URL du PDF trouvée : $pdfUrl");

          final request = http.Request('GET', Uri.parse(pdfUrl));
          request.headers.addAll(headers);

          final streamedResponse = await http.Client().send(request);

          if (streamedResponse.statusCode == 200) {
            final dir = await getTemporaryDirectory();
            final file = File("${dir.path}/walf_journal.pdf");

            if (await file.exists()) {
              await file.delete();
            }

            final IOSink sink = file.openWrite();
            await streamedResponse.stream.forEach((chunk) {
              sink.add(chunk);
            });
            await sink.close();

            if (mounted) {
              setState(() {
                _localPdfPath = file.path;
                _isLoading = false;
              });
            }
          } else {
            throw Exception(
              "Le serveur de Walf a refusé le téléchargement du PDF (Erreur ${streamedResponse.statusCode}).",
            );
          }
        } else {
          throw Exception(
            "Le journal PDF n'est pas disponible ou introuvable sur la page aujourd'hui.",
          );
        }
      } else {
        throw Exception(
          "Impossible de charger la page (Erreur ${response.statusCode}).",
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _isLoading = false;
          _errorMessage = e.toString().replaceAll("Exception:", "");
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF111116) : Colors.white,
      appBar: AppBar(
        title: const Text(
          "Journal Quotidien",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchAndLoadDearFlipPdf,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.red))
          : _hasError
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.menu_book_rounded,
                      size: 54,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _fetchAndLoadDearFlipPdf,
                      icon: const Icon(Icons.replay, size: 16),
                      label: const Text("Réessayer"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : PDFView(
              filePath: _localPdfPath,
              enableSwipe: true,
              swipeHorizontal: true,
              autoSpacing: true,
              pageFling: true,
              pageSnap: true,
              onError: (error) {
                setState(() {
                  _hasError = true;
                  _errorMessage = "Erreur d'affichage de la liseuse : $error";
                });
              },
            ),
    );
  }
}

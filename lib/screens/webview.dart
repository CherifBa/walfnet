/*import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebviewPage extends StatefulWidget {
  final String url;

  const WebviewPage({super.key, required this.url});

  @override
  State<WebviewPage> createState() => _WebviewPageState();
}

class _WebviewPageState extends State<WebviewPage> {
  late final WebViewController controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // Modification des couleurs de chargement si nécessaire
      ..setBackgroundColor(const Color(0xFF111116))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });

            // INJECTION JAVASCRIPT : On nettoie le site Walf pour masquer les éléments polluants
            _cleanWalfPage();
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  void _cleanWalfPage() {
    // Ce script s'exécute en boucle toutes les 200 millisecondes pendant 2 secondes
    // pour nettoyer agressivement la page au fur et à mesure de son affichage.
    final String jsCode = """
    (function() {
      var count = 0;
      var interval = setInterval(function() {
        count++;
        
        // 1. Liste ultra-complète des éléments à masquer (Header, menus, pubs, barres latérales, pied de page)
        var selectorsToHide = [
          'header', '.site-header', '#masthead', '.top-bar', '.navbar', '.nav',
          'footer', '.site-footer', '#colophon', '.footer-wrap',
          'aside', '.sidebar', '#secondary', '.widget-area', '.right-sidebar',
          '.adsbygoogle', '.banner-ads', '.wp-block-ads', '.advertisement', '[id*="google_ads"]',
          '.mobile-menu', '.menu-toggle', '.td-header-wrap', '.td-footer-wrapper'
        ];
        
        selectorsToHide.forEach(function(selector) {
          var elements = document.querySelectorAll(selector);
          elements.forEach(function(el) {
            el.style.setProperty('display', 'none', 'important');
          });
        });

        // 2. Isoler la zone de lecture et la forcer à prendre 100% de l'écran
        var mainContainerSelectors = ['main', '#primary', '.site-main', '#content', '.content-area', '.page-content'];
        mainContainerSelectors.forEach(function(selector) {
          var element = document.querySelector(selector);
          if (element) {
            element.style.setProperty('width', '100%', 'important');
            element.style.setProperty('max-width', '100%', 'important');
            element.style.setProperty('margin', '0', 'important');
            element.style.setProperty('padding', '10px', 'important');
          }
        });

        // Supprimer les marges sur le body global pour éviter les bandes blanches
        document.body.style.setProperty('margin', '0', 'important');
        document.body.style.setProperty('padding', '0', 'important');

        // Arrêter le nettoyage après 10 exécutions (2 secondes)
        if (count >= 10) {
          clearInterval(interval);
        }
      }, 200);
    })();
  """;

    controller.runJavaScript(jsCode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111116),
      appBar: AppBar(
        title: const Text("Journal Quotidien"),
        elevation: 0,
        // Bouton pour rafraîchir en cas de problème
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Le site web épuré
          WebViewWidget(controller: controller),

          // Indicateur de chargement élégant au milieu de l'écran pendant le chargement
          if (_isLoading)
            Container(
              // <-- Sans le 'const' ici
              color: const Color(
                0xFF111116,
              ), // Tu peux le mettre ici si tu veux optimiser la couleur
              child: const Center(
                // Et ici sur le Center qui est totalement statique
                child: CircularProgressIndicator(color: Colors.red),
              ),
            ),
        ],
      ),
    );
  }
}
*/
/*import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebviewPage extends StatefulWidget {
  final String url;

  const WebviewPage({super.key, required this.url});

  @override
  State<WebviewPage> createState() => _WebviewPageState();
}

class _WebviewPageState extends State<WebviewPage> {
  late final WebViewController controller;

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Lecture")),
      body: WebViewWidget(controller: controller),
    );
  }
}
*/

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PdfViewer extends StatelessWidget {
  final String url;

  const PdfViewer({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    final controller = WebViewController()..loadRequest(Uri.parse(url));

    return Scaffold(
      appBar: AppBar(title: const Text("Lecture Journal")),
      body: WebViewWidget(controller: controller),
    );
  }
}

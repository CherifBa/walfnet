import 'package:flutter/material.dart';
import 'quotidien.dart';
import 'news.dart';
import 'radio.dart';
import 'tv.dart';
import 'youtube.dart';

/*class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('À propos de Walfadjri'));
  }
}*/

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int currentIndex = 0;

  final List<Widget> pages = const [
    NewsPage(),
    TvPage(),
    RadioPage(),
    QuotidienPage(),
    YoutubePage(),
    //AboutPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Image.asset(
          'assets/logo/Logo_walfadjri.png',
          height: 200,
          errorBuilder: (context, error, stackTrace) {
            return const Text(
              'WALFADJRI',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                letterSpacing: 1.2,
              ),
            );
          },
        ),
        /*actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Ouvrir la barre de recherche globale
            },
          ),
        ],*/
      ),

      // Menu latéral
      drawer: Drawer(
        child: Column(
          children: [
            SafeArea(bottom: false, child: Container()),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ListTile(
                    leading: const Icon(Icons.article),
                    title: const Text('Actualités'),
                    selected: currentIndex == 0,
                    selectedColor: const Color(0xFFD21C0F),
                    onTap: () {
                      setState(() => currentIndex = 0);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.tv),
                    title: const Text('Walf TV'),
                    selected: currentIndex == 1,
                    selectedColor: const Color(0xFFD21C0F),
                    onTap: () {
                      setState(() => currentIndex = 1);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.radio),
                    title: const Text('Walf FM'),
                    selected: currentIndex == 2,
                    selectedColor: const Color(0xFFD21C0F),
                    onTap: () {
                      setState(() => currentIndex = 2);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.newspaper),
                    title: const Text('Walf quotidien'),
                    selected: currentIndex == 3,
                    selectedColor: const Color(0xFFD21C0F),
                    onTap: () {
                      setState(() => currentIndex = 3);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.play_circle),
                    title: const Text('YouTube'),
                    selected: currentIndex == 4,
                    selectedColor: const Color(0xFFD21C0F),
                    onTap: () {
                      setState(() => currentIndex = 4);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('À propos de Walfadjri'),
                    selected: currentIndex == 5,
                    selectedColor: const Color(0xFFD21C0F),
                    onTap: () {
                      setState(() => currentIndex = 5);
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      body: IndexedStack(
        index: currentIndex >= 6 ? 5 : currentIndex,
        children: pages,
      ),

      bottomNavigationBar: currentIndex < 5
          ? BottomNavigationBar(
              currentIndex: currentIndex,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: const Color(0xFFD21C0F),
              unselectedItemColor: Colors.grey,
              backgroundColor: isDark ? const Color(0xFF1E1E26) : Colors.white,
              onTap: (index) {
                setState(() {
                  currentIndex = index;
                });
              },
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.article),
                  label: 'News',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.tv),
                  label: 'Replay TV',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.radio),
                  label: 'Radio',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.newspaper),
                  label: 'Quotidien',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.play_circle),
                  label: 'YouTube',
                ),
              ],
            )
          : null,
    );
  }
}

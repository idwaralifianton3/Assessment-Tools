import 'package:flutter/material.dart';

import 'ekspor_page.dart';
import 'kelola_page.dart';
import 'penilaian_page.dart';
import 'store.dart';

const krem = Color(0xFFF5ECD7);
const kremMuda = Color(0xFFFFFAF0);
const biruTua = Color(0xFF14324F);
const hitam = Color(0xFF111111);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.muat();
  runApp(const IatApp());
}

class IatApp extends StatelessWidget {
  const IatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IAT v1.3',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: krem,
        colorScheme: ColorScheme.fromSeed(seedColor: biruTua).copyWith(
          primary: biruTua,
          onPrimary: Colors.white,
          surface: krem,
          onSurface: hitam,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(elevation: 5),
        ),
        appBarTheme: const AppBarTheme(
          elevation: 8,
          shadowColor: Colors.black,
          backgroundColor: biruTua,
          foregroundColor: Colors.white,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(),
        ),
      ),
      home: const Beranda(),
    );
  }
}

class Beranda extends StatefulWidget {
  const Beranda({super.key});

  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text(
            "Idwar's Assessment Tools v1.3",
            style: TextStyle(fontFamily: 'DancingScript', fontSize: 20),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(20),
            child: Text(
              'Tahun ${store.periode.label}',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ),
        body: tab == 1
            ? KelolaPage()
            : store.galatMuat != null
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Data tersimpan gagal dibaca dan TIDAK ditimpa. '
                      'Pulihkan dari file backup di tab Kelola.\n\n${store.galatMuat}',
                    ),
                  )
                : tab == 0
                    ? PenilaianPage()
                    : EksporPage(),
        bottomNavigationBar: NavigationBar(
          backgroundColor: kremMuda,
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.edit_note), label: 'Penilaian'),
            NavigationDestination(icon: Icon(Icons.groups), label: 'Kelola'),
            NavigationDestination(icon: Icon(Icons.ios_share), label: 'Ekspor'),
          ],
        ),
      ),
    );
  }
}

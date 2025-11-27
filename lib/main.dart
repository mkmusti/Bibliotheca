import 'package:bibliotheca/core/theme/theme_provider.dart'; // Tema Provider yolu
import 'package:bibliotheca/features/library/presentation/library_screen.dart';
import 'package:easy_localization/easy_localization.dart'; // Dil Paketi
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await MobileAds.instance.initialize();
  await EasyLocalization.ensureInitialized(); // Dil motorunu başlat

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('tr'), Locale('en')], // Desteklenen diller
      path: 'assets/translations', // JSON dosyalarının yolu
      fallbackLocale: const Locale('en'), // Hata olursa İngilizce aç
      child: const ProviderScope(child: BibliothecaApp()),
    ),
  );
}

class BibliothecaApp extends ConsumerWidget {
  const BibliothecaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Tema durumunu dinle
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      title: 'Bibliotheca',
      debugShowCheckedModeBanner: false,

      // --- DİL AYARLARI ---
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale, // Seçili dil

      // --- TEMA AYARLARI ---
      themeMode: themeMode,

      // 1. AYDINLIK TEMA (LIGHT)
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.grey[100],
        primaryColor: const Color(0xFF6200EE),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.light().textTheme),
      ),

      // 2. KARANLIK TEMA (DARK)
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: const Color(0xFFBB86FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      ),

      home: const LibraryScreen(),
    );
  }
}
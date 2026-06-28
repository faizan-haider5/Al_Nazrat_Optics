import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'data/database_helper.dart';
import 'providers/app_state.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Pre-initialize database on startup to avoid delays during screens loading
  await DatabaseHelper.instance.database;

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppStateNotifier(),
      child: const AlNazaratApp(),
    ),
  );
}

class AlNazaratApp extends StatelessWidget {
  const AlNazaratApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'النظرات - Al-Nazarat Optics',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0A1628),
          primary: const Color(0xFF0A1628),
          secondary: const Color(0xFFC9A84C),
          background: const Color(0xFFF5F6FA),
          surface: Colors.white,
          error: const Color(0xFFE74C3C),
        ),
        textTheme: GoogleFonts.poppinsTextTheme(
          Theme.of(context).textTheme,
        ).copyWith(
          displayLarge: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
          displayMedium: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
          displaySmall: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
          headlineMedium: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFF0A1628),
          foregroundColor: Colors.white,
          titleTextStyle: GoogleFonts.playfairDisplay(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.white,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE5E7EB),
          thickness: 1,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/tour_list_screen.dart';

void main() {
  runApp(const MyApp());
}

// CONTROLADOR GLOBAL DEL TEMA
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Wonderful Tours',
          themeMode: mode, // Aquí cambia la magia
          
          // --- TEMA CLARO (Clean White) ---
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
            textTheme: GoogleFonts.interTextTheme(),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFF8FAFC),
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.black),
            ),
            // Nota: Quitamos cardTheme aquí para evitar errores, lo manejamos manual
          ),

          // --- TEMA OSCURO (Slate Professional) ---
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF020617), // Slate 950
            textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF020617),
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.white),
            ),
          ),

          // IDIOMA
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('es')],
          home: const TourListScreen(),
        );
      },
    );
  }
}
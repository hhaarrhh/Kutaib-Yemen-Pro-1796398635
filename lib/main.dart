import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'data/universities_data.dart';
import 'screens/book_3d_screen.dart';

void main() {
  runApp(const KutaibProApp());
}

class KutaibProApp extends StatelessWidget {
  const KutaibProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'YE'),
      supportedLocales: const [Locale('ar', 'YE')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF080B12),
        textTheme: GoogleFonts.almaraiTextTheme(ThemeData.dark().textTheme),
      ),
      home: const HomeUniversitiesScreen(),
    );
  }
}

class HomeUniversitiesScreen extends StatelessWidget {
  const HomeUniversitiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1624),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('بوابة التأهيل الجامعي اليمني', style: GoogleFonts.almarai(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
            Text('اختر جامعتك وتخصصك للبدء', style: GoogleFonts.almarai(fontSize: 12, color: Colors.amber)),
          ],
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: yemenUniversities.length,
        itemBuilder: (context, index) {
          final univ = yemenUniversities[index];
          return GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MajorsScreen(university: univ))),
            child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Color(univ.colorHex).withOpacity(0.4), width: 1.2),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))],
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(color: Color(univ.colorHex).withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                    child: Icon(Icons.account_balance_rounded, color: Color(univ.colorHex), size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(univ.name, style: GoogleFonts.almarai(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text('${univ.city} • ${univ.type}', style: GoogleFonts.almarai(fontSize: 12, color: Colors.white60)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.amber, size: 18),
                ],
              ),
            ).animate().fadeIn(delay: (index * 80).ms).slideX(begin: 0.1),
          );
        },
      ),
    );
  }
}

class MajorsScreen extends StatelessWidget {
  final UniversityItem university;
  const MajorsScreen({super.key, required this.university});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1624),
        title: Text(university.name, style: GoogleFonts.almarai(fontWeight: FontWeight.bold)),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: university.majors.length,
        itemBuilder: (context, index) {
          final major = university.majors[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(major.name, style: GoogleFonts.almarai(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.amber)),
                const SizedBox(height: 4),
                Text(major.college, style: GoogleFonts.almarai(fontSize: 12, color: Colors.white54)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: major.subjects.map((s) => Chip(
                    label: Text(s, style: GoogleFonts.almarai(fontSize: 11, color: Colors.lightBlueAccent)),
                    backgroundColor: Colors.blue.withOpacity(0.15),
                  )).toList(),
                ),
                const Divider(color: Colors.white12, height: 24),
                ...major.books.map((book) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.menu_book_rounded, color: Colors.amber, size: 30),
                  title: Text(book.title, style: GoogleFonts.almarai(fontSize: 14, fontWeight: FontWeight.bold)),
                  subtitle: Text('${book.subtitle} • ${book.pagesCount} صفحة', style: GoogleFonts.almarai(fontSize: 12, color: Colors.white54)),
                  trailing: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Book3DScreen(title: book.title, pdfAsset: book.pdfAsset))),
                    child: Text('تصفح 3D', style: GoogleFonts.almarai(fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                )),
              ],
            ),
          );
        },
      ),
    );
  }
}

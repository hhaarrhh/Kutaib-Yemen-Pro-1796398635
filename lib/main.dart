import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:page_flip/page_flip.dart';

void main() => runApp(const KutaibProApp());

class KutaibProApp extends StatelessWidget {
  const KutaibProApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF080B12),
        textTheme: GoogleFonts.almaraiTextTheme(ThemeData.dark().textTheme),
      ),
      home: const Directionality(textDirection: TextDirection.rtl, child: HomeScreen()),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  static const univs = [
    {'name': 'جامعة إب', 'city': 'إب • حكومية', 'color': 0xFF1D4ED8},
    {'name': 'جامعة الجزيرة', 'city': 'إب • أهلية', 'color': 0xFFB45309},
    {'name': 'جامعة صنعاء', 'city': 'صنعاء • حكومية', 'color': 0xFF047857},
    {'name': 'جامعة تعز', 'city': 'تعز • حكومية', 'color': 0xFF6D28D9},
    {'name': 'الجامعة الوطنية', 'city': 'إب • أهلية', 'color': 0xFF991B1B},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1624),
        title: Text('بوابة التأهيل الجامعي اليمني', style: GoogleFonts.almarai(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: univs.length,
        itemBuilder: (ctx, i) => Card(
          color: const Color(0xFF111827),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            leading: Icon(Icons.account_balance_rounded, color: Color(univs[i]['color'] as int), size: 32),
            title: Text(univs[i]['name'] as String, style: GoogleFonts.almarai(fontSize: 17, fontWeight: FontWeight.bold)),
            subtitle: Text(univs[i]['city'] as String, style: GoogleFonts.almarai(color: Colors.amber)),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.amber, size: 18),
            onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: Book3DScreen(title: univs[i]['name'] as String)))),
          ),
        ),
      ),
    );
  }
}

class Book3DScreen extends StatefulWidget {
  final String title;
  const Book3DScreen({super.key, required this.title});
  @override
  State<Book3DScreen> createState() => _Book3DScreenState();
}

class _Book3DScreenState extends State<Book3DScreen> {
  final _key = GlobalKey<PageFlipWidgetState>();
  @override
  Widget build(BuildContext context) {
    final pages = [
      {'u': 'الوحدة الأولى', 't': 'قواعد اللغة الإنجليزية للقبول', 'b': 'المبني للمجهول (Passive Voice) وصيغ السببية (Causative) والقلب النحوي (Inversion) من أهم محاور اختبارات المفاضلة.'},
      {'u': 'الوحدة الثانية', 't': 'أساسيات الحاسوب والأمن السيبراني', 'b': 'التشفير غير المتماثل يعتمد على مفتاح عام للتشفير ومفتاح خاص لفك التشفير، والجدار الناري يراقب حركة الشبكة.'},
      {'u': 'الوحدة الثالثة', 't': 'نماذج اختبارات القبول المحلولة', 'b': 'نماذج مجمعة من اختبارات القبول في جامعة إب وصنعاء وتعز مع الحلول النموذجية.'},
    ];
    return Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xFF111827), title: Text(widget.title, style: GoogleFonts.almarai(fontSize: 16, fontWeight: FontWeight.w800))),
      body: PageFlipWidget(
        key: _key,
        backgroundColor: const Color(0xFF090D16),
        lastPage: Center(child: Text('نهاية الملزمة • بالتوفيق!', style: GoogleFonts.almarai(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.w800))),
        children: pages.map((p) => Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: const Color(0xFF161E2E), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.amber.withOpacity(0.4))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p['u']!, style: GoogleFonts.almarai(color: Colors.amber, fontSize: 13, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Text(p['t']!, style: GoogleFonts.almarai(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            const Divider(color: Colors.white12, height: 28),
            Text(p['b']!, style: GoogleFonts.almarai(color: Colors.white70, fontSize: 16, height: 1.8)),
          ]),
        )).toList(),
      ),
    );
  }
}

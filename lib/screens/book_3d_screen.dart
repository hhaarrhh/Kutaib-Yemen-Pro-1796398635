import 'package:flutter/material.dart';
import 'package:page_flip/page_flip.dart';
import 'package:google_fonts/google_fonts.dart';

class Book3DScreen extends StatefulWidget {
  final String title;
  final String pdfAsset;
  const Book3DScreen({super.key, required this.title, required this.pdfAsset});

  @override
  State<Book3DScreen> createState() => _Book3DScreenState();
}

class _Book3DScreenState extends State<Book3DScreen> {
  final _controller = GlobalKey<PageFlipWidgetState>();

  final List> _samplePages = [
    {
      'unit': 'الوحدة الأولى • أساسيات القبول',
      'heading': 'قواعد اللغة الإنجليزية المكثفة',
      'body': 'تعتمد اختبارات القبول في الجامعات اليمنية (إب، صنعاء، تعز) على قياس الفهم الدقيق للأزمنة، المبني للمجهول (Passive Voice)، وصيغ السببية (Causative).\n\nقاعدة ذهبية:\nعند وجود ظرف نفي في بداية الجملة مثل (Never / Rarely)، يتم تقديم الفعل المساعد على الفاعل مباشرة.',
      'tip': 'سؤال متكرر: Never have I seen such a well-organized book.'
    },
    {
      'unit': 'الوحدة الثانية • نماذج محلولة',
      'heading': 'تجميعات اختبارات المفاضلة (2025 - 2026)',
      'body': '1. If she _____ harder, she would have passed the entrance exam.\nالإجابة الصحيحة: had studied (الحالة الشرطية الثالثة).\n\n2. The new AI lab _____ by the university president yesterday.\nالإجابة الصحيحة: was opened (مبني للمجهول في الماضي البسيط).',
      'tip': 'نصيحة: اسحب زاوية الصفحة بإصبعك لطيّها بتقنية 3D.'
    },
    {
      'unit': 'الوحدة الثالثة • الحاسوب والمنطق',
      'heading': 'مفاهيم الأمن السيبراني والذكاء الاصطناعي',
      'body': '• التشفير غير المتماثل (Asymmetric): يعتمد على مفتاح عام للتشفير ومفتاح خاص لفك التشفير.\n• الجدار الناري (Firewall): يراقب حركة البيانات الداخلة والخارجة بناءً على قواعد الأمان.\n• التعلم الآلي (Machine Learning): قدرة الأنظمة على التعلم من البيانات دون برمجة صريحة.',
      'tip': 'أتممت مراجعة هذا الجزء بنجاح ✔'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        elevation: 0,
        title: Text(widget.title, style: GoogleFonts.almarai(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.amber),
      ),
      body: PageFlipWidget(
        key: _controller,
        backgroundColor: const Color(0xFF090D16),
        lastPage: Container(
          color: const Color(0xFF111827),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.verified_rounded, color: Colors.amber, size: 64),
                const SizedBox(height: 16),
                Text('نهاية الملزمة التفاعلية', style: GoogleFonts.almarai(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('بالتوفيق في اختبار القبول الجامعي!', style: GoogleFonts.almarai(color: Colors.amber, fontSize: 15)),
              ],
            ),
          ),
        ),
        children: _samplePages.map((p) => Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF161E2E), Color(0xFF0F1522)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.amber.withOpacity(0.35), width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 20, offset: const Offset(-6, 10))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.amber.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                child: Text(p['unit']!, style: GoogleFonts.almarai(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 18),
              Text(p['heading']!, style: GoogleFonts.almarai(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800, height: 1.4)),
              const Divider(color: Colors.white12, height: 28),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(p['body']!, style: GoogleFonts.almarai(color: Colors.white70, fontSize: 15.5, height: 1.85)),
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.12), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.blue.withOpacity(0.3))),
                child: Text(p['tip']!, style: GoogleFonts.almarai(color: Colors.lightBlueAccent, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }
}

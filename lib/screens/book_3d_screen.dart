import 'package:flutter/material.dart';
import 'package:page_flip/page_flip.dart';
import 'package:pdfx/pdfx.dart';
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
  PdfDocument? _pdfDoc;
  int _totalPages = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    try {
      final doc = await PdfDocument.openAsset(widget.pdfAsset);
      setState(() {
        _pdfDoc = doc;
        _totalPages = doc.pagesCount;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'ضع ملف PDF في المسار ${widget.pdfAsset} لعرضه بتقنية 3D';
        _loading = false;
      });
    }
  }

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
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text(_error!, textAlign: TextAlign.center, style: GoogleFonts.almarai(color: Colors.white70, fontSize: 16)),
                  ),
                )
              : PageFlipWidget(
                  key: _controller,
                  backgroundColor: const Color(0xFF090D16),
                  lastPage: Container(
                    color: const Color(0xFF111827),
                    child: Center(
                      child: Text('نهاية الملزمة • بالتوفيق في اختبار القبول!', style: GoogleFonts.almarai(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  children: List.generate(_totalPages, (index) => _PdfPageTile(pdfDoc: _pdfDoc!, pageNumber: index + 1)),
                ),
    );
  }
}

class _PdfPageTile extends StatelessWidget {
  final PdfDocument pdfDoc;
  final int pageNumber;
  const _PdfPageTile({required this.pdfDoc, required this.pageNumber});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: FutureBuilder<PdfPageImage?>(
        future: _renderPage(),
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data != null) {
            return InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: Image.memory(snapshot.data!.bytes, fit: BoxFit.contain),
            );
          }
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }

  Future<PdfPageImage?> _renderPage() async {
    final page = await pdfDoc.getPage(pageNumber);
    final img = await page.render(width: page.width * 2, height: page.height * 2, format: PdfPageImageFormat.png);
    await page.close();
    return img;
  }
}

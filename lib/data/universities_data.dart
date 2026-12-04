class BookItem {
  final String title;
  final String subtitle;
  final String pdfAsset;
  final int pagesCount;
  const BookItem({required this.title, required this.subtitle, required this.pdfAsset, required this.pagesCount});
}

class MajorItem {
  final String name;
  final String college;
  final List<String> subjects;
  final List<BookItem> books;
  const MajorItem({required this.name, required this.college, required this.subjects, required this.books});
}

class UniversityItem {
  final String id;
  final String name;
  final String city;
  final String type;
  final int colorHex;
  final List<MajorItem> majors;
  const UniversityItem({required this.id, required this.name, required this.city, required this.type, required this.colorHex, required this.majors});
}

const List<UniversityItem> yemenUniversities = [
  UniversityItem(
    id: 'ibb',
    name: 'جامعة إب',
    city: 'إب',
    type: 'حكومية • نظام التنسيق الموحد',
    colorHex: 0xFF1D4ED8,
    majors: [
      MajorItem(
        name: 'الذكاء الاصطناعي والأمن السيبراني',
        college: 'كلية الهندسة وتقنية المعلومات',
        subjects: ['اللغة الإنجليزية', 'الرياضيات', 'أساسيات الحاسوب'],
        books: [
          BookItem(title: 'حقيبة القبول الشاملة - إنجليزي جامعة إب', subtitle: 'نماذج وزارية + قواعد مكثفة', pdfAsset: 'assets/pdfs/sample.pdf', pagesCount: 45),
          BookItem(title: 'بنك أسئلة الحاسوب والمنطق', subtitle: 'اختبارات محاكية للقبول', pdfAsset: 'assets/pdfs/sample.pdf', pagesCount: 38),
        ],
      ),
      MajorItem(
        name: 'الطب البشري وطب الأسنان',
        college: 'كلية الطب والعلوم الصحية',
        subjects: ['الأحياء', 'الكيمياء', 'اللغة الإنجليزية'],
        books: [
          BookItem(title: 'تجميعات القبول الطبي - جامعة إب', subtitle: 'نماذج محلولة بالكامل', pdfAsset: 'assets/pdfs/sample.pdf', pagesCount: 80),
        ],
      ),
    ],
  ),
  UniversityItem(
    id: 'aljazeera',
    name: 'جامعة الجزيرة',
    city: 'إب',
    type: 'أهلية • رائدة في التقنية',
    colorHex: 0xFFB45309,
    majors: [
      MajorItem(
        name: 'الأمن السيبراني والشبكات',
        college: 'كلية الهندسة وتقنية المعلومات',
        subjects: ['اللغة الإنجليزية', 'الرياضيات', 'الحاسوب'],
        books: [
          BookItem(title: 'دليل اختبار المفاضلة - جامعة الجزيرة', subtitle: 'ملخص شامل', pdfAsset: 'assets/pdfs/sample.pdf', pagesCount: 40),
        ],
      ),
    ],
  ),
  UniversityItem(
    id: 'sanaa',
    name: 'جامعة صنعاء',
    city: 'صنعاء',
    type: 'حكومية • الجامعة الأم',
    colorHex: 0xFF047857,
    majors: [
      MajorItem(
        name: 'هندسة البرمجيات ونظم المعلومات',
        college: 'كلية الحاسوب وتكنولوجيا المعلومات',
        subjects: ['الرياضيات', 'الفيزياء', 'اللغة الإنجليزية'],
        books: [
          BookItem(title: 'موسوعة القبول الهندسي - جامعة صنعاء', subtitle: 'شامل مع الحلول', pdfAsset: 'assets/pdfs/sample.pdf', pagesCount: 95),
        ],
      ),
    ],
  ),
  UniversityItem(
    id: 'taiz',
    name: 'جامعة تعز',
    city: 'تعز',
    type: 'حكومية',
    colorHex: 0xFF6D28D9,
    majors: [
      MajorItem(
        name: 'الهندسة وتقنية المعلومات',
        college: 'كلية الهندسة',
        subjects: ['الرياضيات', 'الفيزياء', 'الإنجليزية'],
        books: [
          BookItem(title: 'ملخصات القبول والمفاضلة - جامعة تعز', subtitle: 'تجميعات حديثة', pdfAsset: 'assets/pdfs/sample.pdf', pagesCount: 60),
        ],
      ),
    ],
  ),
  UniversityItem(
    id: 'national_ibb',
    name: 'الجامعة الوطنية - فرع إب',
    city: 'إب',
    type: 'أهلية',
    colorHex: 0xFF991B1B,
    majors: [
      MajorItem(
        name: 'تقنية المعلومات وعلوم الحاسوب',
        college: 'كلية الحاسوب',
        subjects: ['اللغة الإنجليزية', 'الحاسوب'],
        books: [
          BookItem(title: 'نموذج اختبار تحديد المستوى', subtitle: 'تدريبي', pdfAsset: 'assets/pdfs/sample.pdf', pagesCount: 30),
        ],
      ),
    ],
  ),
];

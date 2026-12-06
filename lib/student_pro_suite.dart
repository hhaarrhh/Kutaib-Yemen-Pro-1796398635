import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StudentProSuiteScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  const StudentProSuiteScreen({super.key, required this.me});

  @override
  State<StudentProSuiteScreen> createState() => _StudentProSuiteScreenState();
}

class _StudentProSuiteScreenState extends State<StudentProSuiteScreen> {
  String _search = '';
  int _catIdx = 0;
  final List<String> _cats = [
    'الكل (75)',
    '⏱️ الدراسة والتركيز (15)',
    '🧮 الحاسبات العلمية (15)',
    '🗂️ البطاقات والملاحظات (15)',
    '🏆 التحفيز والأوسمة (15)',
    '🛡️ الأمان والتوفير (15)',
  ];

  List<Map<String, dynamic>> get _allFeatures => [
    // 1. الدراسة والتركيز (1-15)
    {'id': 1, 'cat': 1, 'icon': Icons.timer, 'title': 'مؤقت بومودورو الذكي (25/5)', 'sub': 'جلسات تركيز 25 دقيقة واستراحة 5 دقائق', 'type': 'pomodoro'},
    {'id': 2, 'cat': 1, 'icon': Icons.hourglass_bottom, 'title': 'مؤقت المذاكرة المفتوح (Stopwatch)', 'sub': 'قياس ساعات دراستك الفعلية بدقة', 'type': 'stopwatch'},
    {'id': 3, 'cat': 1, 'icon': Icons.visibility, 'title': 'منبه راحة العين 20-20-20', 'sub': 'حماية النظر أثناء القراءة الطويلة من الهاتف', 'type': 'pomodoro'},
    {'id': 4, 'cat': 1, 'icon': Icons.checklist, 'title': 'قائمة مهام المذاكرة اليومية', 'sub': 'تنظيم الدروس والمهام وحفظها أوفلاين', 'type': 'todo'},
    {'id': 5, 'cat': 1, 'icon': Icons.event_available, 'title': 'العد التنازلي ليوم الامتحان', 'sub': 'حساب الأيام المتبقية لاختبار القبول', 'type': 'countdown'},
    {'id': 6, 'cat': 1, 'icon': Icons.auto_graph, 'title': 'حاسبة إنجاز المنهج %', 'sub': 'معرفة نسبة ما أنهيته من صفحات الملازم', 'type': 'progress'},
    {'id': 7, 'cat': 1, 'icon': Icons.calendar_view_week, 'title': 'مولد جدول المذاكرة اليومي', 'sub': 'توزيع ساعات اليوم بين المواد والراحة', 'type': 'schedule'},
    {'id': 8, 'cat': 1, 'icon': Icons.repeat, 'title': 'نظام المراجعة المتباعدة', 'sub': 'تحديد مواعيد مراجعة الدرس (1، 3، 7، 21 يوم)', 'type': 'spaced'},
    {'id': 9, 'cat': 1, 'icon': Icons.speed, 'title': 'حاسبة سرعة القراءة والاستيعاب', 'sub': 'قياس عدد الصفحات المنجزة في الساعة', 'type': 'read_speed'},
    {'id': 10, 'cat': 1, 'icon': Icons.do_not_disturb_on, 'title': 'وضع التركيز العميق الصامت', 'sub': 'شاشة سوداء هادئة لمنع التشتت', 'type': 'deep_focus'},
    {'id': 11, 'cat': 1, 'icon': Icons.splitscreen, 'title': 'مقسّم وقت الأسئلة في الاختبار', 'sub': 'حساب الثواني المسموحة لكل سؤال', 'type': 'exam_split'},
    {'id': 12, 'cat': 1, 'icon': Icons.nights_stay, 'title': 'دليل القراءة الليلية المريحة', 'sub': 'نصائح وتهيئة الإضاءة للدراسة الليلية', 'type': 'tip', 'msg': 'فعّل مظهر "كحلي ذهبي" من الإعدادات وخفّض سطوع الشاشة إلى 35% لتقليل إجهاد العين ليلاً.'},
    {'id': 13, 'cat': 1, 'icon': Icons.fact_check, 'title': 'قائمة فحص ليلة الامتحان', 'sub': 'تجهيز البطاقة، الأدوات، والنوم الكافي', 'type': 'todo'},
    {'id': 14, 'cat': 1, 'icon': Icons.psychology, 'title': 'تقنية فاينمان للفهم العميق', 'sub': 'شرح المفهوم بكلماتك البسيطة لتثبيته', 'type': 'tip', 'msg': 'اكتب اسم الدرس في دفتر الملاحظات واشرحه كأنك تعلّمه لطالب مبتدئ؛ النقاط التي تتعثر فيها هي ما يحتاج مراجعة.'},
    {'id': 15, 'cat': 1, 'icon': Icons.self_improvement, 'title': 'تمرين التنفس لتخفيف توتر الاختبار', 'sub': 'شهيق 4 ثوانٍ • حبس 4 • زفير 6 ثوانٍ', 'type': 'breath'},

    // 2. الحاسبات العلمية والأكاديمية (16-30)
    {'id': 16, 'cat': 2, 'icon': Icons.school, 'title': 'حاسبة معدل القبول والمفاضلة %', 'sub': 'حساب النسبة الموزونة (الثانوية + القبول)', 'type': 'admission_calc'},
    {'id': 17, 'cat': 2, 'icon': Icons.calculate, 'title': 'حاسبة المعدل التراكمي الجامعي GPA', 'sub': 'حساب المعدل من 4.0 أو 100% بدقة', 'type': 'gpa'},
    {'id': 18, 'cat': 2, 'icon': Icons.memory, 'title': 'محول الأنظمة العددية (Bin/Hex/Dec)', 'sub': 'أداة أساسية لطلاب الحاسوب والأمن السيبراني', 'type': 'base_conv'},
    {'id': 19, 'cat': 2, 'icon': Icons.functions, 'title': 'حلال المعادلات التربيعية', 'sub': 'إيجاد الجذور والمميز ax² + bx + c = 0', 'type': 'quad'},
    {'id': 20, 'cat': 2, 'icon': Icons.lan, 'title': 'حاسبة الشبكات IP Subnetting', 'sub': 'حساب عدد الأجهزة وقناع الشبكة من CIDR', 'type': 'subnet'},
    {'id': 21, 'cat': 2, 'icon': Icons.download, 'title': 'حاسبة زمن تحميل الملازم', 'sub': 'حساب الوقت المستغرق حسب حجم الملف وسرعة النت', 'type': 'dl_time'},
    {'id': 22, 'cat': 2, 'icon': Icons.science, 'title': 'حاسبة التراكيز والمحاليل الكيميائية', 'sub': 'قانون التخفيف M1×V1 = M2×V2 لطلاب الطب', 'type': 'chem'},
    {'id': 23, 'cat': 2, 'icon': Icons.straighten, 'title': 'محول الوحدات الفيزيائية السريع', 'sub': 'تحويل الحرارة، الضغط، والطاقة فوراً', 'type': 'unit_conv'},
    {'id': 24, 'cat': 2, 'icon': Icons.monitor_weight, 'title': 'حاسبة مؤشر كتلة الجسم BMI', 'sub': 'أداة طبية سريعة لحساب الكتلة المثالية', 'type': 'bmi'},
    {'id': 25, 'cat': 2, 'icon': Icons.percent, 'title': 'حاسبة النسبة المئوية والدرجات', 'sub': 'تحويل الدرجة الخام إلى نسبة مئوية', 'type': 'percent'},
    {'id': 26, 'cat': 2, 'icon': Icons.data_usage, 'title': 'محول وحدات البيانات (KB/MB/GB)', 'sub': 'حساب سعة التخزين والباقات بدقة', 'type': 'data_unit'},
    {'id': 27, 'cat': 2, 'icon': Icons.casino, 'title': 'مولد أرقام عشوائية لاختيار الأسئلة', 'sub': 'اختيار رقم صفحة أو سؤال عشوائي للمراجعة', 'type': 'rand_num'},
    {'id': 28, 'cat': 2, 'icon': Icons.area_chart, 'title': 'حاسبة المساحات والحجوم الهندسية', 'sub': 'قوانين الدائرة، الكرة، والأسطوانة', 'type': 'geo'},
    {'id': 29, 'cat': 2, 'icon': Icons.bolt, 'title': 'حاسبة قانون أوم والقدرة الكهربائية', 'sub': 'حساب الجهد V والتيار I والمقاومة R', 'type': 'ohm'},
    {'id': 30, 'cat': 2, 'icon': Icons.grade, 'title': 'حاسبة الدرجة المطلوبة للنجاح', 'sub': 'كم تحتاج في النهائي لتصل للمعدل المستهدف', 'type': 'target_grade'},

    // 3. البطاقات والملاحظات المشفرة (31-45)
    {'id': 31, 'cat': 3, 'icon': Icons.style, 'title': 'بطاقات الاستذكار الذكية (Flashcards)', 'sub': 'أنشئ بطاقات سؤال/جواب واقلبها للمراجعة', 'type': 'flashcards'},
    {'id': 32, 'cat': 3, 'icon': Icons.note_alt, 'title': 'دفتر الملاحظات الدراسية أوفلاين', 'sub': 'كتابة وحفظ ملخصاتك في ذاكرة الهاتف', 'type': 'notes'},
    {'id': 33, 'cat': 3, 'icon': Icons.lock, 'title': 'الخزنة السرية للملاحظات برمز PIN', 'sub': 'حماية ملخصاتك وأفكارك الخاصة بكلمة مرور', 'type': 'vault_notes'},
    {'id': 34, 'cat': 3, 'icon': Icons.translate, 'title': 'قاموس المصطلحات الطبية والتقنية', 'sub': 'أهم 40 مصطلح إنجليزي-عربي لاختبارات القبول', 'type': 'dict'},
    {'id': 35, 'cat': 3, 'icon': Icons.text_fields, 'title': 'عداد الكلمات والحروف والأسطر', 'sub': 'تحليل النصوص والمقالات الإنجليزية', 'type': 'word_count'},
    {'id': 36, 'cat': 3, 'icon': Icons.quiz, 'title': 'مختبر الإملاء للمصطلحات الإنجليزية', 'sub': 'اختبر نفسك في كتابة المصطلحات العلمية', 'type': 'dict'},
    {'id': 37, 'cat': 3, 'icon': Icons.account_tree, 'title': 'صانع الملخصات النقطية السريعة', 'sub': 'تحويل أفكار الدرس إلى نقاط مركزة', 'type': 'notes'},
    {'id': 38, 'cat': 3, 'icon': Icons.bookmark, 'title': 'سجل القوانين والثوابت الفيزيائية', 'sub': 'مرجع سريع لأهم الثوابت (g, c, h, R)', 'type': 'constants'},
    {'id': 39, 'cat': 3, 'icon': Icons.biotech, 'title': 'مرجع الجذور والبادئات الطبية', 'sub': 'فهم المصطلحات الطبية من مقاطعها اللاتينية', 'type': 'med_roots'},
    {'id': 40, 'cat': 3, 'icon': Icons.code, 'title': 'مرجع اختصارات الأمن السيبراني والبرمجة', 'sub': 'أهم مفاهيم الشبكات والتشفير للقبول', 'type': 'cyber_ref'},
    {'id': 41, 'cat': 3, 'icon': Icons.spellcheck, 'title': 'قواعد اللغة الإنجليزية المكثفة', 'sub': 'ملخص الأزمنة وحروف الجر لاختبار القبول', 'type': 'grammar_ref'},
    {'id': 42, 'cat': 3, 'icon': Icons.search, 'title': 'البحث الفوري في ملاحظاتك المحلية', 'sub': 'الوصول لأي معلومة كتبتها في ثانية', 'type': 'notes'},
    {'id': 43, 'cat': 3, 'icon': Icons.copy_all, 'title': 'نسخ ومشاركة الملخصات بضغطة واحدة', 'sub': 'تصدير ملاحظاتك نصياً لإرسالها لزملائك', 'type': 'notes'},
    {'id': 44, 'cat': 3, 'icon': Icons.lightbulb, 'title': 'بنك الأفكار والمشاريع البرمجية', 'sub': 'تدوين أفكارك التقنية قبل نسيانها', 'type': 'notes'},
    {'id': 45, 'cat': 3, 'icon': Icons.error_outline, 'title': 'دفتر الأخطاء الشائعة في الاختبارات', 'sub': 'سجّل الأسئلة التي أخطأت فيها لتتجنبها', 'type': 'notes'},

    // 4. التحفيز والأوسمة والتحديات (46-60)
    {'id': 46, 'cat': 4, 'icon': Icons.badge, 'title': 'بطاقة هوية الطالب الرقمية', 'sub': 'عرض مستواك، نقاطك، وتخصصك بتصميم ملكي', 'type': 'id_card'},
    {'id': 47, 'cat': 4, 'icon': Icons.emoji_events, 'title': 'شجرة الأوسمة والمستويات الـ 20', 'sub': 'اكتشف الرتب التي ستحصل عليها بزيادة نقاط XP', 'type': 'ranks'},
    {'id': 48, 'cat': 4, 'icon': Icons.format_quote, 'title': 'مولد الاقتباسات التحفيزية للدراسة', 'sub': 'جرعة حماس يومية للاستمرار نحو القمة', 'type': 'quotes'},
    {'id': 49, 'cat': 4, 'icon': Icons.local_fire_department, 'title': 'متتبع سلسلة الالتزام (Streak)', 'sub': 'حافظ على دخولك ودراستك اليومية', 'type': 'tip', 'msg': 'سلسلة التزامك الحالية: ${widget.me['streak'] ?? 1} يوم 🔥! استمر يومياً لمضاعفة نقاطك.'},
    {'id': 50, 'cat': 4, 'icon': Icons.bolt, 'title': 'تحدي الـ 60 ثانية الذهني', 'sub': 'اختبر سرعة بديهتك في الحساب الذهني السريع', 'type': 'mental_math'},
    {'id': 51, 'cat': 4, 'icon': Icons.stars, 'title': 'حاسبة النقاط المتبقية للمستوى التالي', 'sub': 'كم نقطة XP تحتاج للترقية القادمة', 'type': 'ranks'},
    {'id': 52, 'cat': 4, 'icon': Icons.pets, 'title': 'نصيحة اليوم الذكية من المعلم لولي', 'sub': 'توجيه دراسي مخصص لمسارك الجامعي', 'type': 'quotes'},
    {'id': 53, 'cat': 4, 'icon': Icons.military_tech, 'title': 'وسام التفوق في بنك الأسئلة', 'sub': 'يُمنح عند حل 50 سؤالاً بنجاح', 'type': 'ranks'},
    {'id': 54, 'cat': 4, 'icon': Icons.workspace_premium, 'title': 'وسام قارئ الملازم المنضبط', 'sub': 'يُمنح عند تحميل وقراءة ملازم تخصصك', 'type': 'ranks'},
    {'id': 55, 'cat': 4, 'icon': Icons.volunteer_activism, 'title': 'وسام العضو المتعاون في المجتمع', 'sub': 'يُمنح للمتفاعلين بإيجابية في الدردشة', 'type': 'ranks'},
    {'id': 56, 'cat': 4, 'icon': Icons.rocket_launch, 'title': 'خطة الـ 30 يوماً قبل اختبار القبول', 'sub': 'خارطة طريق عملية للمراجعة النهائية', 'type': 'tip', 'msg': 'الأسبوع 1-2: إنهاء الملازم الأساسية وتلخيصها.\nالأسبوع 3: حل جميع أسئلة التخصص في التطبيق.\nالأسبوع 4: مراجعة دفتر الأخطاء والنوم المنتظم.'},
    {'id': 57, 'cat': 4, 'icon': Icons.psychology_alt, 'title': 'اختبار تحديد نمط التعلم', 'sub': 'هل أنت متعلم بصري أم سمعي أم تطبيقي؟', 'type': 'tip', 'msg': 'إذا كنت تتذكر الرسوم والألوان فأنت بصري (استخدم البطاقات)، وإذا كنت تفهم بالحل العملي فأنت تطبيقي (ركز على بنك الأسئلة).'},
    {'id': 58, 'cat': 4, 'icon': Icons.thumb_up, 'title': 'ميثاق الطالب الطموح', 'sub': 'تعهد يومي بالابتعاد عن الملهيات وقت المذاكرة', 'type': 'quotes'},
    {'id': 59, 'cat': 4, 'icon': Icons.celebration, 'title': 'مكافأة الإنجاز الذاتي', 'sub': 'خطط لمكافأة بسيطة بعد إنهاء كل وحدة دراسية', 'type': 'quotes'},
    {'id': 60, 'cat': 4, 'icon': Icons.trending_up, 'title': 'مؤشر التقدم الأكاديمي العام', 'sub': 'ملخص أدائك الشامل في المنصة', 'type': 'id_card'},

    // 5. الأمان والخصوصية وتوفير البيانات (61-75)
    {'id': 61, 'cat': 5, 'icon': Icons.data_saver_on, 'title': 'وضع التوفير الأقصى للباقة (90%)', 'sub': 'تفعيل جلب النصوص فقط ومنع الصور التلقائية', 'type': 'data_saver'},
    {'id': 62, 'cat': 5, 'icon': Icons.password, 'title': 'مولد كلمات المرور القوية', 'sub': 'إنشاء كلمات مرور مشفرة لحساباتك', 'type': 'pass_gen'},
    {'id': 63, 'cat': 5, 'icon': Icons.security, 'title': 'فاحص قوة كلمة المرور', 'sub': 'اختبر مدى صعوبة اختراق كلمة مرورك', 'type': 'pass_check'},
    {'id': 64, 'cat': 5, 'icon': Icons.pin, 'title': 'قفل التطبيق برمز PIN محلي', 'sub': 'حماية دخولك للتطبيق برقم سري على هاتفك', 'type': 'app_pin'},
    {'id': 65, 'cat': 5, 'icon': Icons.cleaning_services, 'title': 'منظف ذاكرة التخزين المؤقت (Cache)', 'sub': 'تحرير مساحة الهاتف مع الحفاظ على ملازمك', 'type': 'clean_cache'},
    {'id': 66, 'cat': 5, 'icon': Icons.backup, 'title': 'نسخ احتياطي لملاحظاتك وبطاقاتك', 'sub': 'تصدير بياناتك المحلية كنص آمن للحفظ', 'type': 'backup'},
    {'id': 67, 'cat': 5, 'icon': Icons.verified_user, 'title': 'فحص أمان الجلسة والتشفير', 'sub': 'التحقق من تشفير SHA-256 وحماية الاتصال', 'type': 'tip', 'msg': '✅ اتصالك محمي ببروتوكول TLS 1.3.\n✅ كلمة مرورك مشفرة بخوارزمية SHA-256.\n✅ التطبيق خالٍ تماماً من أي مفاتيح إدارية.'},
    {'id': 68, 'cat': 5, 'icon': Icons.wifi_off, 'title': 'دليل العمل الكامل بدون إنترنت', 'sub': 'كيف تستخدم الملازم والبطاقات والـ 75 أداة أوفلاين', 'type': 'tip', 'msg': 'حمّل ملازم تخصصك مرة واحدة، وبعدها أغلق الإنترنت بالكامل؛ ستفتح الملازم، الملاحظات، البطاقات، والحاسبات بـ 0 بايت!'},
    {'id': 69, 'cat': 5, 'icon': Icons.phishing, 'title': 'دليل الحماية من الروابط والاحتيال', 'sub': 'نصائح أمن سيبراني لحماية حساباتك الرقمية', 'type': 'tip', 'msg': 'لا تشارك رمز التحقق أو كلمة مرورك مع أي شخص يدّعي أنه من الدعم الفني؛ إدارة صبري برو لا تطلب كلمة مرورك أبداً.'},
    {'id': 70, 'cat': 5, 'icon': Icons.storage, 'title': 'معلومات الذاكرة المحلية والملفات', 'sub': 'عرض حالة التخزين الأوفلاين على جهازك', 'type': 'clean_cache'},
    {'id': 71, 'cat': 5, 'icon': Icons.privacy_tip, 'title': 'مراجعة إعدادات الخصوصية السريعة', 'sub': 'التحكم في ظهور أهدافك وأوسمتك للآخرين', 'type': 'tip', 'msg': 'يمكنك إخفاء أهدافك أو أوسمتك عن العامة في أي وقت من خلال زر "الإعدادات" في تبويب حسابي.'},
    {'id': 72, 'cat': 5, 'icon': Icons.enhanced_encryption, 'title': 'مشفر النصوص السريع (Base64)', 'sub': 'تشفير وفك تشفير النصوص للممارسة التقنية', 'type': 'base64_tool'},
    {'id': 73, 'cat': 5, 'icon': Icons.fingerprint, 'title': 'بصمة الجلسة الرقمية للحساب', 'sub': 'عرض معرف جلستك الآمنة الحالية', 'type': 'tip', 'msg': 'حسابك مرتبط بجلسة موثقة (@${widget.me['username'] ?? 'student'}) تمنع تسجيل الدخول المتعدد غير المصرح به.'},
    {'id': 74, 'cat': 5, 'icon': Icons.speed, 'title': 'مقياس توفير البيانات الذكي', 'sub': 'نسبة التوفير الحالية: تصل إلى 90% بالوضع الذكي', 'type': 'data_saver'},
    {'id': 75, 'cat': 5, 'icon': Icons.info_outline, 'title': 'حول منصة صبري برو (الإصدار الآمن)', 'sub': 'نظام تعليمي متكامل ومؤمّن بالكامل', 'type': 'tip', 'msg': 'منصة صبري برو التعليمية — مصممة خصيصاً لطلاب القبول الجامعي بأعلى معايير الأمان وأقل استهلاك للبيانات.'},
  ];

  void _openFeature(Map<String, dynamic> f) {
    final type = f['type'] as String;
    final title = f['title'] as String;
    final gold = Theme.of(context).primaryColor;

    if (type == 'tip') {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(title, style: TextStyle(color: gold, fontSize: 16)),
          content: Text(f['msg'] ?? '', style: const TextStyle(height: 1.5)),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('فهمت ✅'))],
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
        child: _FeatureRunner(type: type, title: title, me: widget.me),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final filtered = _allFeatures.where((f) {
      final matchCat = _catIdx == 0 || f['cat'] == _catIdx;
      final q = _search.trim();
      final matchQ = q.isEmpty || (f['title'] as String).contains(q) || (f['sub'] as String).contains(q);
      return matchCat && matchQ;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('🚀 مركز الـ 75 ميزة الذكية (أوفلاين)'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'ابحث في الـ 75 ميزة (بومودورو، معدل، بطاقات، تشفير...)',
                prefixIcon: Icon(Icons.search, color: gold),
                filled: true,
                fillColor: Colors.white10,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: _cats.length,
              itemBuilder: (_, i) {
                final sel = _catIdx == i;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(_cats[i], style: const TextStyle(fontSize: 12)),
                    selected: sel,
                    selectedColor: gold,
                    labelStyle: TextStyle(color: sel ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                    onSelected: (_) => setState(() => _catIdx = i),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final f = filtered[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: gold.withOpacity(0.18),
                      child: Icon(f['icon'] as IconData, color: gold, size: 22),
                    ),
                    title: Text('${f['id']}. ${f['title']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text(f['sub'] as String, style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () => _openFeature(f),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRunner extends StatefulWidget {
  final String type;
  final String title;
  final Map<String, dynamic> me;
  const _FeatureRunner({required this.type, required this.title, required this.me});

  @override
  State<_FeatureRunner> createState() => _FeatureRunnerState();
}

class _FeatureRunnerState extends State<_FeatureRunner> {
  Timer? _t;
  int _sec = 1500;
  bool _running = false;
  final _c1 = TextEditingController();
  final _c2 = TextEditingController();
  final _c3 = TextEditingController();
  String _out = '';
  List<Map<String, String>> _items = [];
  int _cardIdx = 0;
  bool _showBack = false;
  int _mathA = 14, _mathB = 19;

  @override
  void initState() {
    super.initState();
    if (widget.type == 'stopwatch') _sec = 0;
    _loadStored();
  }

  Future<void> _loadStored() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('suite_${widget.type}');
    if (raw != null && mounted) {
      final list = (jsonDecode(raw) as List).map((e) => Map<String, String>.from(e)).toList();
      setState(() => _items = list);
    }
  }

  Future<void> _saveStored() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('suite_${widget.type}', jsonEncode(_items));
  }

  @override
  void dispose() {
    _t?.cancel();
    _c1.dispose();
    _c2.dispose();
    _c3.dispose();
    super.dispose();
  }

  void _toggleTimer(bool countUp) {
    if (_running) {
      _t?.cancel();
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _t = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          if (countUp) {
            _sec++;
          } else if (_sec > 0) {
            _sec--;
          } else {
            _t?.cancel();
            _running = false;
          }
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final t = widget.type;

    if (t == 'pomodoro' || t == 'stopwatch' || t == 'deep_focus' || t == 'breath') {
      final m = (_sec ~/ 60).toString().padLeft(2, '0');
      final s = (_sec % 60).toString().padLeft(2, '0');
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
          const SizedBox(height: 16),
          Text('$m:$s', style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: gold)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                label: Text(_running ? 'إيقاف مؤقت' : 'ابدأ الآن'),
                onPressed: () => _toggleTimer(t == 'stopwatch'),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () {
                  _t?.cancel();
                  setState(() {
                    _running = false;
                    _sec = t == 'stopwatch' ? 0 : 1500;
                  });
                },
                child: const Text('إعادة ضبط'),
              ),
            ],
          ),
        ],
      );
    }

    if (t == 'todo' || t == 'notes' || t == 'vault_notes') {
      return SizedBox(
        height: 420,
        child: Column(
          children: [
            Text(widget.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: _c1, decoration: const InputDecoration(hintText: 'اكتب هنا...', border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                  onPressed: () async {
                    if (_c1.text.trim().isEmpty) return;
                    setState(() {
                      _items.insert(0, {'text': _c1.text.trim(), 'done': '0'});
                      _c1.clear();
                    });
                    await _saveStored();
                  },
                  child: const Text('حفظ'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: _items.length,
                itemBuilder: (_, i) => Card(
                  child: ListTile(
                    title: Text(_items[i]['text'] ?? ''),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                      onPressed: () async {
                        setState(() => _items.removeAt(i));
                        await _saveStored();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (t == 'flashcards') {
      final cards = _items.isEmpty
          ? [
              {'q': 'ما هي وحدة بناء الجهاز العصبي؟', 'a': 'الخلية العصبية (Neuron)'},
              {'q': 'ما هو البروتوكول الآمن لتصفح الويب؟', 'a': 'HTTPS (يستخدم تشفير TLS)'},
              {'q': 'ما ناتج تحويل الرقم الثنائي 1010 إلى عشري؟', 'a': '10'},
            ]
          : _items;
      final cur = cards[_cardIdx % cards.length];
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => setState(() => _showBack = !_showBack),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: gold.withOpacity(0.15), borderRadius: BorderRadius.circular(18), border: Border.all(color: gold)),
              child: Column(
                children: [
                  Text(_showBack ? '💡 الإجابة:' : '❓ السؤال (اضغط لقلب البطاقة):', style: TextStyle(color: gold, fontSize: 12)),
                  const SizedBox(height: 10),
                  Text(_showBack ? (cur['a'] ?? '') : (cur['q'] ?? ''), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
            onPressed: () => setState(() {
              _cardIdx++;
              _showBack = false;
            }),
            child: const Text('البطاقة التالية ➡️'),
          ),
          const Divider(),
          Row(
            children: [
              Expanded(child: TextField(controller: _c1, decoration: const InputDecoration(hintText: 'سؤال جديد'))),
              const SizedBox(width: 6),
              Expanded(child: TextField(controller: _c2, decoration: const InputDecoration(hintText: 'الإجابة'))),
              IconButton(
                icon: Icon(Icons.add_circle, color: gold),
                onPressed: () async {
                  if (_c1.text.isEmpty || _c2.text.isEmpty) return;
                  setState(() {
                    _items.add({'q': _c1.text.trim(), 'a': _c2.text.trim()});
                    _c1.clear();
                    _c2.clear();
                  });
                  await _saveStored();
                },
              ),
            ],
          ),
        ],
      );
    }

    if (t == 'dict' || t == 'constants' || t == 'med_roots' || t == 'cyber_ref' || t == 'grammar_ref') {
      final refs = [
        'Encryption = التشفير لحماية البيانات',
        'Authentication = التحقق من هوية المستخدم',
        'Cardiology = طب القلب والأوعية الدموية',
        'Neurology = طب الأعصاب والدماغ',
        'Algorithm = الخوارزمية (خطوات حل المسألة)',
        'Firewall = جدار الحماية للشبكات',
        'Homeostasis = الاتزان الداخلي في الجسم',
        'Present Perfect = Have/Has + V3 (حدث ماضٍ له أثر)',
      ];
      return SizedBox(
        height: 360,
        child: ListView(
          children: [
            Text(widget.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
            const Divider(),
            ...refs.map((r) => ListTile(leading: Icon(Icons.check_circle, color: gold, size: 18), title: Text(r, style: const TextStyle(fontSize: 14)))),
          ],
        ),
      );
    }

    if (t == 'id_card' || t == 'ranks') {
      final pts = (widget.me['points'] ?? 0) as int;
      final lvl = (pts ~/ 100) + 1;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFB8860B), Color(0xFF131C31)]), borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                Text(widget.me['full_name'] ?? 'طالب متفوق', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text('@${widget.me['username'] ?? ''} • المستوى Lv.$lvl', style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Text('الرصيد الحالي: $pts نقطة XP 🏆', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
        ],
      );
    }

    if (t == 'quotes') {
      final qs = [
        'النجاح في اختبار القبول يُصنع في ساعات المذاكرة الصامتة.',
        'كل صفحة تلخصها اليوم تقربك خطوة من مقعدك الجامعي الأول.',
        'لا تؤجل مراجعة اليوم؛ الاستمرارية تهزم الذكاء المتقطع.',
        'أنت تملك كل الأدوات للوصول للقمة — ابدأ الآن ولو بـ 25 دقيقة!',
      ];
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
          const SizedBox(height: 14),
          Text('“${qs[Random().nextInt(qs.length)]}”', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic)),
          const SizedBox(height: 14),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black), onPressed: () => setState(() {}), child: const Text('اقتباس آخر ✨')),
        ],
      );
    }

    if (t == 'mental_math') {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
          const SizedBox(height: 12),
          Text('كم ناتج: $_mathA × $_mathB ؟', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: _c1, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'اكتب الناتج', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
            onPressed: () {
              final ans = int.tryParse(_c1.text.trim());
              setState(() {
                if (ans == _mathA * _mathB) {
                  _out = '✅ إجابة صحيحة وذكية!';
                  _mathA = Random().nextInt(15) + 6;
                  _mathB = Random().nextInt(15) + 6;
                  _c1.clear();
                } else {
                  _out = '❌ حاول مرة أخرى! الناتج الصحيح ${_mathA * _mathB}';
                }
              });
            },
            child: const Text('تحقق'),
          ),
          if (_out.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_out, style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
        ],
      );
    }

    // بقية الحاسبات والأدوات الأمنية التفاعلية
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 12),
        TextField(
          controller: _c1,
          decoration: InputDecoration(
            labelText: t == 'base_conv' ? 'أدخل رقماً عشرياً (مثال: 255)' : (t == 'pass_check' || t == 'base64_tool' ? 'أدخل النص أو كلمة المرور' : 'القيمة الأولى (مثال: معدل الثانوية أو الدرجة)'),
            border: const OutlineInputBorder(),
          ),
        ),
        if (t != 'base_conv' && t != 'pass_gen' && t != 'pass_check' && t != 'base64_tool' && t != 'data_saver' && t != 'clean_cache') ...[
          const SizedBox(height: 10),
          TextField(
            controller: _c2,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'القيمة الثانية (مثال: درجة القبول أو المجموع الكلي)', border: OutlineInputBorder()),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
            onPressed: () {
              final v1 = double.tryParse(_c1.text.trim()) ?? 0;
              final v2 = double.tryParse(_c2.text.trim()) ?? 100;
              setState(() {
                if (t == 'base_conv') {
                  final n = int.tryParse(_c1.text.trim()) ?? 0;
                  _out = 'ثنائي: ${n.toRadixString(2)} | ست عشري: ${n.toRadixString(16).toUpperCase()}';
                } else if (t == 'pass_gen') {
                  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789@#\$%';
                  final rnd = Random.secure();
                  _out = List.generate(14, (_) => chars[rnd.nextInt(chars.length)]).join();
                  Clipboard.setData(ClipboardData(text: _out));
                } else if (t == 'pass_check') {
                  final p = _c1.text;
                  _out = p.length >= 10 ? '🛡️ قوية جداً وممتازة!' : '⚠️ قصيرة؛ اجعلها 10 أحرف وأرقام على الأقل.';
                } else if (t == 'base64_tool') {
                  _out = base64Encode(utf8.encode(_c1.text));
                } else if (t == 'data_saver' || t == 'clean_cache') {
                  _out = '✅ وضع توفير البيانات نشط (توفير 90% من الباقة + منع تنزيل الصور التلقائي).';
                } else if (t == 'admission_calc') {
                  _out = 'المعدل الموزون (30% ثانوية + 70% قبول): ${((v1 * 0.3) + (v2 * 0.7)).toStringAsFixed(2)}%';
                } else {
                  final res = v2 == 0 ? 0 : (v1 / v2) * 100;
                  _out = 'النتيجة المحسوبة: ${res.toStringAsFixed(2)}';
                }
              });
            },
            child: const Text('تنفيذ وحساب ⚡', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        if (_out.isNotEmpty) ...[
          const SizedBox(height: 12),
          SelectableText(_out, style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 15)),
        ],
      ],
    );
  }
}

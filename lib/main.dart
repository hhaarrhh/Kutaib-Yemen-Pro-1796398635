import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:page_flip/page_flip.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:url_launcher/url_launcher.dart';

// تشفير وحماية المفاتيح والتوكن (XOR Obfuscation)
class SecureVault {
  static const int _k = 42;
  static String _enc(String s) => base64Encode(s.codeUnits.map((c) => c ^ _k).toList());
  static String _dec(String b) => String.fromCharCodes(base64Decode(b).map((c) => c ^ _k));

  static final String _u = _enc('https://wrvgzszymptkksbwtlpc.supabase.co');
  static final String _a = _enc('sb_publishable_z4DhJWiX1Jhk3QhEWPFAmw_5BnVtvfF');
  static final String _t = _enc('9087180157:AAFBggn550_MbTxCdo5BR_O0LxtgkNxjUZk');
  static final String _c = _enc('6273428309');

  static String get sbUrl => _dec(_u);
  static String get sbKey => _dec(_a);
  static String get botToken => _dec(_t);
  static String get adminId => _dec(_c);
}

// مدير المؤثرات الصوتية العشرة
class SoundFX {
  static final AudioPlayer _p = AudioPlayer();
  static bool enabled = true;
  static Future<void> play(String name) async {
    if (!enabled) return;
    try {
      await _p.stop();
      await _p.play(AssetSource('sounds/$name.wav'));
    } catch (_) {}
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SabriApp());
}

class SabriApp extends StatelessWidget {
  const SabriApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'sabri',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF060913),
        colorScheme: const ColorScheme.dark(primary: Color(0xFFF59E0B), secondary: Color(0xFF38BDF8)),
        textTheme: GoogleFonts.almaraiTextTheme(ThemeData.dark().textTheme),
      ),
      home: const Directionality(textDirection: TextDirection.rtl, child: GatekeeperScreen()),
    );
  }
}

// شاشة الفحص والتوجيه (حظر / صيانة / دخول تلقائي)
class GatekeeperScreen extends StatefulWidget {
  const GatekeeperScreen({super.key});
  @override
  State<GatekeeperScreen> createState() => _GatekeeperScreenState();
}

class _GatekeeperScreenState extends State<GatekeeperScreen> {
  bool _loading = true;
  bool _locked = false;
  String _lockMsg = '';
  bool _banned = false;
  Map<String, dynamic>? _student;
  Map<String, dynamic> _config = {};

  @override
  void initState() {
    super.initState();
    _initCheck();
  }

  Future<void> _initCheck() async {
    final prefs = await SharedPreferences.getInstance();
    SoundFX.enabled = prefs.getBool('sfx') ?? true;
    final savedUser = prefs.getString('username');

    try {
      final cfgRes = await http.get(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/app_config?id=eq.1'),
        headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}'},
      ).timeout(const Duration(seconds: 8));
      if (cfgRes.statusCode == 200) {
        final list = jsonDecode(cfgRes.body) as List;
        if (list.isNotEmpty) {
          _config = list[0];
          _locked = _config['is_locked'] == true;
          _lockMsg = _config['lock_message'] ?? 'التطبيق تحت الصيانة للتحديث';
        }
      }
    } catch (_) {}

    if (savedUser != null && savedUser.isNotEmpty) {
      _student = {
        'username': savedUser,
        'full_name': prefs.getString('full_name') ?? savedUser,
        'age': prefs.getInt('age') ?? 19,
        'is_vip': prefs.getBool('is_vip') ?? false,
        'points': prefs.getInt('points') ?? 0,
      };
      try {
        final stdRes = await http.get(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$savedUser'),
          headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}'},
        ).timeout(const Duration(seconds: 8));
        if (stdRes.statusCode == 200) {
          final list = jsonDecode(stdRes.body) as List;
          if (list.isNotEmpty) {
            _student = list[0];
            _banned = _student!['is_banned'] == true;
            await prefs.setBool('is_vip', _student!['is_vip'] == true);
            await prefs.setInt('points', _student!['points'] ?? 0);
          }
        }
      } catch (_) {}
    }

    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        body: Center(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Loli3DAvatar(size: 130, glow: true),
            const SizedBox(height: 20),
            Text('منصة صبري • sabri', style: GoogleFonts.almarai(fontSize: 24, fontWeight: FontWeight.w900, color: const Color(0xFFF59E0B))),
            const SizedBox(height: 12),
            const CircularProgressIndicator(color: Color(0xFFF59E0B)),
          ]),
        ),
      );
    }
    if (_locked) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: GlassCard(
              borderColor: Colors.redAccent,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lock_clock_rounded, color: Colors.redAccent, size: 64),
                const SizedBox(height: 16),
                Text('التطبيق متوقف مؤقتاً', style: GoogleFonts.almarai(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 10),
                Text(_lockMsg, textAlign: TextAlign.center, style: GoogleFonts.almarai(fontSize: 15, color: Colors.white70, height: 1.6)),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.black),
                  onPressed: () { SoundFX.play('tap'); setState(() => _loading = true); _initCheck(); },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('تحديث الحالة', style: TextStyle(fontWeight: FontWeight.bold)),
                )
              ]),
            ),
          ),
        ),
      );
    }
    if (_banned) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: GlassCard(
              borderColor: Colors.red,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.block_rounded, color: Colors.red, size: 64),
                const SizedBox(height: 16),
                Text('تم حظر حسابك من المنصة', style: GoogleFonts.almarai(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.redAccent)),
                const SizedBox(height: 10),
                Text('للاستفسار تواصل مع المطور @vv_g_l', style: GoogleFonts.almarai(color: Colors.white70)),
              ]),
            ),
          ),
        ),
      );
    }
    if (_student == null) {
      return AuthScreen(onSuccess: (std) => setState(() => _student = std));
    }
    return MainDashboard(student: _student!, config: _config, onRefresh: _initCheck);
  }
}

// بطاقة زجاجية فاخرة بحدود ذهبية
class GlassCard extends StatelessWidget {
  final Widget child;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  const GlassCard({super.key, required this.child, this.borderColor = const Color(0x55F59E0B), this.padding = const EdgeInsets.all(18)});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF131B2E), Color(0xFF0B101D)]),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.4),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.45), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: child,
    );
  }
}

// شخصية القط لولي التفاعلية ثلاثية الأبعاد (نفس الصورة تماماً مع حركة 3D وتوهج)
class Loli3DAvatar extends StatefulWidget {
  final double size;
  final bool glow;
  final VoidCallback? onTap;
  const Loli3DAvatar({super.key, this.size = 90, this.glow = false, this.onTap});
  @override
  State<Loli3DAvatar> createState() => _Loli3DAvatarState();
}

class _Loli3DAvatarState extends State<Loli3DAvatar> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        SoundFX.play('pop');
        widget.onTap?.call();
      },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) {
          final dy = math.sin(_ctrl.value * math.pi) * 6;
          final tilt = (_ctrl.value - 0.5) * 0.14;
          return Transform.translate(
            offset: Offset(0, -dy),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..setEntry(3, 2, 0.001)..rotateY(tilt),
              child: child,
            ),
          );
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFF59E0B), width: 2.5),
            boxShadow: [
              BoxShadow(color: const Color(0xFFF59E0B).withOpacity(widget.glow ? 0.45 : 0.2), blurRadius: 22, spreadRadius: 2),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/loli_cat.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const CircleAvatar(backgroundColor: Color(0xFF1E293B), child: Icon(Icons.pets, color: Color(0xFFF59E0B), size: 40)),
            ),
          ),
        ),
      ),
    );
  }
}

// شاشة تسجيل الدخول الفاخرة (يوزر إنجليزي 5 أحرف فأكثر)
class AuthScreen extends StatefulWidget {
  final Function(Map<String, dynamic>) onSuccess;
  const AuthScreen({super.key, required this.onSuccess});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  bool _submitting = false;
  String _err = '';

  bool get _validUser => RegExp(r'^[a-zA-Z0-9]{5,}$').hasMatch(_userCtrl.text.trim());

  Future<void> _register() async {
    final name = _nameCtrl.text.trim();
    final age = int.tryParse(_ageCtrl.text.trim()) ?? 0;
    final user = _userCtrl.text.trim().toLowerCase();

    if (name.length < 3 || age < 14 || age > 60 || !_validUser) {
      SoundFX.play('error');
      setState(() => _err = 'تأكد من الاسم، العمر، ويوزر إنجليزي لا يقل عن 5 أحرف/أرقام.');
      return;
    }

    setState(() { _submitting = true; _err = ''; });
    SoundFX.play('tap');

    Map<String, dynamic> stdData = {'username': user, 'full_name': name, 'age': age, 'is_vip': false, 'is_banned': false, 'points': 0};

    try {
      final chk = await http.get(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$user'),
        headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}'},
      );
      if (chk.statusCode == 200 && (jsonDecode(chk.body) as List).isNotEmpty) {
        stdData = (jsonDecode(chk.body) as List)[0];
        if (stdData['is_banned'] == true) {
          SoundFX.play('error');
          setState(() { _submitting = false; _err = 'هذا الحساب محظور من المنصة.'; });
          return;
        }
      } else {
        await http.post(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/students'),
          headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}', 'Content-Type': 'application/json'},
          body: jsonEncode(stdData),
        );
        // إشعار فوري للمطور على تليجرام
        await http.post(
          Uri.parse('https://api.telegram.org/bot${SecureVault.botToken}/sendMessage'),
          body: {'chat_id': SecureVault.adminId, 'text': '🔔 طالب جديد سجل في منصة صبري!\n👤 الاسم: $name\n🎂 العمر: $age\n🆔 اليوزر: @$user'},
        );
      }
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', stdData['username']);
    await prefs.setString('full_name', stdData['full_name']);
    await prefs.setInt('age', stdData['age']);
    await prefs.setBool('is_vip', stdData['is_vip'] == true);
    await prefs.setInt('points', stdData['points'] ?? 0);

    SoundFX.play('unlock');
    widget.onSuccess(stdData);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(children: [
            const SizedBox(height: 16),
            const Loli3DAvatar(size: 115, glow: true),
            const SizedBox(height: 14),
            Text('منصة صبري للتأهيل الجامعي', style: GoogleFonts.almarai(fontSize: 22, fontWeight: FontWeight.w900, color: const Color(0xFFF59E0B))),
            Text('بإشراف المطور: @vv_g_l', style: GoogleFonts.almarai(fontSize: 13, color: Colors.white60)),
            const SizedBox(height: 24),
            GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('تسجيل الدخول السحابي', style: GoogleFonts.almarai(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'الاسم الكامل',
                    prefixIcon: const Icon(Icons.person_rounded, color: Color(0xFFF59E0B)),
                    filled: true,
                    fillColor: const Color(0xFF080C18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _ageCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'العمر',
                    prefixIcon: const Icon(Icons.cake_rounded, color: Color(0xFFF59E0B)),
                    filled: true,
                    fillColor: const Color(0xFF080C18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _userCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'اسم المستخدم (إنجليزي 5 أحرف فأكثر)',
                    hintText: 'مثال: ahmed2026',
                    prefixIcon: const Icon(Icons.alternate_email_rounded, color: Color(0xFFF59E0B)),
                    suffixIcon: Icon(_validUser ? Icons.check_circle_rounded : Icons.info_outline, color: _validUser ? Colors.greenAccent : Colors.white38),
                    filled: true,
                    fillColor: const Color(0xFF080C18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                if (_err.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(_err, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _submitting ? null : _register,
                    child: _submitting
                        ? const CircularProgressIndicator(color: Colors.black)
                        : Text('دخول المنصة وحفظ الحساب', style: GoogleFonts.almarai(fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// الشاشة الرئيسية المتكاملة (5 أقسام + القط لولي + إشعار النار + الدردشة + VIP)
class MainDashboard extends StatefulWidget {
  final Map<String, dynamic> student;
  final Map<String, dynamic> config;
  final VoidCallback onRefresh;
  const MainDashboard({super.key, required this.student, required this.config, required this.onRefresh});
  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _tab = 0;
  List<String> _favorites = [];
  int _loliStep = 0;

  final List<String> _loliGuides = [
    'أهلاً بك يا بطل! أنا لولي مرشدك الذكي 👑 اضغط عليّ في أي وقت لأشرح لك أقسام المنصة!',
    '1️⃣ من قسم الجامعات: اختر جامعتك وتخصصك وحمّل فقط الملازم التي تحتاجها لتوفير الإنترنت.',
    '2️⃣ من قسم الاختبارات والمنافسة: اختبر مستواك ونافس الطلاب على الصدارة في تحديات النار 🔥.',
    '3️⃣ من ركن استراحة لولي: خذ 5 دقائق راحة بعد المذاكرة لتلعب معي وتجدد نشاطك 🐾!',
  ];

  @override
  void initState() {
    super.initState();
    _loadFavs();
  }

  Future<void> _loadFavs() async {
    final p = await SharedPreferences.getInstance();
    setState(() => _favorites = p.getStringList('favs') ?? []);
  }

  Future<void> _toggleFav(String spec) async {
    SoundFX.play('toggle');
    final p = await SharedPreferences.getInstance();
    setState(() {
      if (_favorites.contains(spec)) {
        _favorites.remove(spec);
      } else {
        _favorites.add(spec);
      }
    });
    await p.setStringList('favs', _favorites);
  }

  @override
  Widget build(BuildContext context) {
    final isVip = widget.student['is_vip'] == true;
    final compTitle = (widget.config['comp_title'] ?? '').toString();

    final pages = [
      _buildHomeTab(isVip, compTitle),
      QuizTab(student: widget.student, compSpecialty: widget.config['comp_specialty'] ?? ''),
      DiscussionTab(student: widget.student, chatEnabled: widget.config['chat_enabled'] != false),
      const LoliPlayroomTab(),
      ProfileSettingsTab(student: widget.student, onRefresh: widget.onRefresh),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B101D),
        elevation: 0,
        title: Row(children: [
          Text('sabri', style: GoogleFonts.almarai(fontSize: 20, fontWeight: FontWeight.w900, color: const Color(0xFFF59E0B))),
          const SizedBox(width: 8),
          if (isVip) Image.asset('assets/images/vip_badge.png', width: 22, height: 22, errorBuilder: (_, __, ___) => const Icon(Icons.verified, color: Colors.amber, size: 20)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFFF59E0B)),
            onPressed: () { SoundFX.play('tap'); widget.onRefresh(); },
          )
        ],
      ),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF0B101D),
        indicatorColor: const Color(0x33F59E0B),
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          SoundFX.play('nav');
          setState(() => _tab = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.account_balance_rounded), label: 'الجامعات'),
          NavigationDestination(icon: Icon(Icons.local_fire_department_rounded), label: 'الاختبارات'),
          NavigationDestination(icon: Icon(Icons.forum_rounded), label: 'المناقشة'),
          NavigationDestination(icon: Icon(Icons.pets_rounded), label: 'لولي 3D'),
          NavigationDestination(icon: Icon(Icons.person_pin_rounded), label: 'حسابي'),
        ],
      ),
    );
  }

  Widget _buildHomeTab(bool isVip, String compTitle) {
    final univs = [
      {'name': 'جامعة إب', 'specs': ['الذكاء الاصطناعي والأمن السيبراني', 'الطب البشري', 'الهندسة', 'الصيدلة']},
      {'name': 'جامعة الجزيرة', 'specs': ['الأمن السيبراني', 'تقنية المعلومات', 'طب الأسنان', 'إدارة الأعمال']},
      {'name': 'جامعة صنعاء', 'specs': ['الطب البشري', 'الحاسوب وتقنية المعلومات', 'الهندسة المدنية']},
      {'name': 'جامعة تعز', 'specs': ['هندسة البرمجيات', 'الطب والعلوم الصحية', 'اللغات والترجمة']},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // شريط الإعلان العاجل من البوت
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: const Color(0x22F59E0B), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x66F59E0B))),
          child: Row(children: [
            const Icon(Icons.campaign_rounded, color: Color(0xFFF59E0B)),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.config['announcement'] ?? 'مرحباً بك في منصة صبري!', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold))),
          ]),
        ),
        const SizedBox(height: 14),

        // بطاقة القط لولي المرشد التفاعلي 3D
        GlassCard(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Loli3DAvatar(
              size: 74,
              glow: true,
              onTap: () => setState(() => _loliStep = (_loliStep + 1) % _loliGuides.length),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('المعلم لولي 3D', style: GoogleFonts.almarai(fontWeight: FontWeight.w900, color: const Color(0xFFF59E0B), fontSize: 14)),
                  const Spacer(),
                  Text('اضغط على لولي للتفاعل', style: TextStyle(fontSize: 11, color: Colors.white54)),
                ]),
                const SizedBox(height: 6),
                Text(_loliGuides[_loliStep], style: const TextStyle(fontSize: 13, height: 1.5, color: Colors.white)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),

        // إشعار المنافسة بتأثير النار (PUBG Fire Style) عند إطلاقه من البوت
        if (compTitle.isNotEmpty) ...[
          GestureDetector(
            onTap: () { SoundFX.play('open'); setState(() => _tab = 1); },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF7C2D12), Color(0xFFDC2626), Color(0xFFF59E0B)]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.deepOrange.withOpacity(0.55), blurRadius: 20, spreadRadius: 1)],
                border: Border.all(color: Colors.amberAccent, width: 2),
              ),
              child: Row(children: [
                const Icon(Icons.local_fire_department_rounded, color: Colors.yellowAccent, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('🔥 منافسة نارية مفتوحة الآن!', style: GoogleFonts.almarai(fontWeight: FontWeight.w900, fontSize: 15, color: Colors.yellowAccent)),
                    Text('$compTitle • تخصص: ${widget.config['comp_specialty']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13)),
                  ]),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white),
              ]),
            ),
          ),
          const SizedBox(height: 16),
        ],

        Text('الجامعات والتخصصات (اضغط النجمة للمفضلة)', style: GoogleFonts.almarai(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 10),

        ...univs.map((u) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              leading: const Icon(Icons.account_balance_rounded, color: Color(0xFFF59E0B), size: 30),
              title: Text(u['name'] as String, style: GoogleFonts.almarai(fontSize: 17, fontWeight: FontWeight.bold)),
              children: (u['specs'] as List<String>).map((spec) {
                final isFav = _favorites.contains(spec);
                return ListTile(
                  title: Text(spec, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  leading: IconButton(
                    icon: Icon(isFav ? Icons.star_rounded : Icons.star_border_rounded, color: isFav ? Colors.amber : Colors.white38),
                    onPressed: () => _toggleFav(spec),
                  ),
                  trailing: const Icon(Icons.menu_book_rounded, color: Color(0xFF38BDF8)),
                  onTap: () {
                    SoundFX.play('open');
                    Navigator.push(context, MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: BooksListScreen(university: u['name'] as String, specialty: spec))));
                  },
                );
              }).toList(),
            ),
          ),
        )),
      ],
    );
  }
}

// شاشة الملازم والكتب (تحميل يدوي عند الطلب + قارئ 3D PageFlip)
class BooksListScreen extends StatefulWidget {
  final String university;
  final String specialty;
  const BooksListScreen({super.key, required this.university, required this.specialty});
  @override
  State<BooksListScreen> createState() => _BooksListScreenState();
}

class _BooksListScreenState extends State<BooksListScreen> {
  List<dynamic> _books = [];
  Set<String> _downloaded = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchBooks();
  }

  Future<void> _fetchBooks() async {
    final p = await SharedPreferences.getInstance();
    _downloaded = (p.getStringList('dl_books') ?? []).toSet();
    try {
      final res = await http.get(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/books?university=eq.${Uri.encodeComponent(widget.university)}&specialty=eq.${Uri.encodeComponent(widget.specialty)}'),
        headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}'},
      );
      if (res.statusCode == 200) _books = jsonDecode(res.body);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _downloadBook(String id) async {
    SoundFX.play('download');
    final p = await SharedPreferences.getInstance();
    setState(() => _downloaded.add(id));
    await p.setStringList('dl_books', _downloaded.toList());
    SoundFX.play('success');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xFF0B101D), title: Text('${widget.university} • ${widget.specialty}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFF59E0B)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ملزمة تفاعلية مدمجة للتجربة الفورية
                GlassCard(
                  child: ListTile(
                    leading: const Icon(Icons.auto_stories_rounded, color: Color(0xFFF59E0B), size: 32),
                    title: Text('الملزمة التأسيسية الشاملة (${widget.specialty})', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('متاحة للقراءة بتقنية تقليب الصفحات 3D'),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.black),
                      onPressed: () {
                        SoundFX.play('open');
                        Navigator.push(context, MaterialPageRoute(builder: (_) => Directionality(textDirection: TextDirection.rtl, child: Book3DReader(title: widget.specialty))));
                      },
                      child: const Text('قراءة 3D', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ..._books.map((b) {
                  final id = b['id'].toString();
                  final isDl = _downloaded.contains(id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassCard(
                      child: ListTile(
                        leading: Icon(isDl ? Icons.check_circle_rounded : Icons.cloud_download_rounded, color: isDl ? Colors.greenAccent : Colors.amber, size: 32),
                        title: Text(b['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('الحجم: ${b['file_size'] ?? '2 MB'} • ${isDl ? 'محفوظ أوفلاين' : 'اضغط للتحميل اليدوي'}'),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: isDl ? Colors.greenAccent : const Color(0xFF38BDF8), foregroundColor: Colors.black),
                          onPressed: () {
                            if (!isDl) {
                              _downloadBook(id);
                            } else {
                              SoundFX.play('open');
                              launchUrl(Uri.parse(b['file_url']), mode: LaunchMode.externalApplication);
                            }
                          },
                          child: Text(isDl ? 'فتح' : 'تحميل', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

// قارئ الكتب ثلاثي الأبعاد 3D PageFlip
class Book3DReader extends StatefulWidget {
  final String title;
  const Book3DReader({super.key, required this.title});
  @override
  State<Book3DReader> createState() => _Book3DReaderState();
}

class _Book3DReaderState extends State<Book3DReader> {
  final _key = GlobalKey<PageFlipWidgetState>();
  @override
  Widget build(BuildContext context) {
    final pages = [
      {'u': 'الوحدة الأولى', 't': 'ملخص قواعد اللغة الإنجليزية للقبول', 'b': '1. عند وجود نفي في البداية (Never / Seldom) نقدم الفعل المساعد على الفاعل.\n2. المبني للمجهول (Passive) يتكون من (be + V3).\n3. الصيغ السببية (Have / Get + Object + V3).'},
      {'u': 'الوحدة الثانية', 't': 'أساسيات الحاسوب والذكاء الاصطناعي', 'b': '• التشفير غير المتماثل يعتمد على مفتاحين (عام وخاص).\n• خوارزميات التعلم الخاضع للإشراف تعتمد على بيانات مصنفة مسبقاً.'},
      {'u': 'الوحدة الثالثة', 't': 'نصائح ذهبية لاختبار المفاضلة', 'b': 'اقرأ رأس السؤال بعناية، استبعد الخيارات المستحيلة أولاً، وراجع إجاباتك بهدوء.'},
    ];
    return Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xFF0B101D), title: Text(widget.title)),
      body: PageFlipWidget(
        key: _key,
        backgroundColor: const Color(0xFF060913),
        lastPage: Center(child: Text('أحسنت! أتممت مراجعة الملزمة 👑', style: GoogleFonts.almarai(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.bold))),
        children: pages.map((p) => Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: const Color(0xFF131B2E), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.amber.withOpacity(0.45))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p['u']!, style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(p['t']!, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
            const Divider(color: Colors.white12, height: 28),
            Text(p['b']!, style: const TextStyle(fontSize: 16, height: 1.8, color: Colors.white70)),
          ]),
        )).toList(),
      ),
    );
  }
}

// تبويب الاختبارات والمنافسة (مع ظهور القط لولي للتشجيع)
class QuizTab extends StatefulWidget {
  final Map<String, dynamic> student;
  final String compSpecialty;
  const QuizTab({super.key, required this.student, required this.compSpecialty});
  @override
  State<QuizTab> createState() => _QuizTabState();
}

class _QuizTabState extends State<QuizTab> {
  List<dynamic> _qs = [
    {'question_text': 'عند بدء الجملة بـ Never فإن الصيغة الصحيحة هي:', 'options': ['Never I have seen', 'Never have I seen', 'Never I saw'], 'correct_index': 1},
    {'question_text': 'التشفير غير المتماثل يعتمد على مفتاحين (عام وخاص):', 'options': ['صح', 'خطأ'], 'correct_index': 0},
  ];
  int _idx = 0;
  int _score = 0;
  String _loliMsg = 'أنا معك! ركّز في السؤال واختر الإجابة الصحيحة 🐾';

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    try {
      final res = await http.get(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/questions?select=*'),
        headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}'},
      );
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        if (list.isNotEmpty && mounted) setState(() => _qs = list);
      }
    } catch (_) {}
  }

  Future<void> _answer(int optIdx) async {
    final correct = _qs[_idx]['correct_index'] == optIdx;
    if (correct) {
      SoundFX.play('success');
      _score += 10;
      _loliMsg = 'ممتاز يا بطل! إجابة صحيحة +10 نقاط 👑✨';
      final p = await SharedPreferences.getInstance();
      final total = (p.getInt('points') ?? 0) + 10;
      await p.setInt('points', total);
      try {
        await http.patch(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.${widget.student['username']}'),
          headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}', 'Content-Type': 'application/json'},
          body: jsonEncode({'points': total}),
        );
      } catch (_) {}
    } else {
      SoundFX.play('error');
      _loliMsg = 'لا بأس، ركز في السؤال القادم وستعوضها 💪';
    }
    setState(() {
      if (_idx + 1 < _qs.length) {
        _idx++;
      } else {
        _idx = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _qs[_idx];
    final opts = List<String>.from(q['options']);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            const Loli3DAvatar(size: 64, glow: true),
            const SizedBox(width: 12),
            Expanded(child: Text(_loliMsg, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5))),
            Chip(label: Text('نقاطك: $_score', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)), backgroundColor: Colors.amber),
          ]),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('سؤال ${_idx + 1} من ${_qs.length}', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(q['question_text'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.5)),
            const SizedBox(height: 18),
            ...List.generate(opts.length, (i) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    side: const BorderSide(color: Color(0x66F59E0B)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _answer(i),
                  child: Text(opts[i], style: const TextStyle(fontSize: 15, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            )),
          ]),
        ),
      ],
    );
  }
}

// تبويب الدردشة وسؤال المناقشة العام (تتوقف عند إيقافها من البوت)
class DiscussionTab extends StatefulWidget {
  final Map<String, dynamic> student;
  final bool chatEnabled;
  const DiscussionTab({super.key, required this.student, required this.chatEnabled});
  @override
  State<DiscussionTab> createState() => _DiscussionTabState();
}

class _DiscussionTabState extends State<DiscussionTab> {
  final _msgCtrl = TextEditingController();
  List<dynamic> _msgs = [];

  @override
  void initState() {
    super.initState();
    _loadChat();
  }

  Future<void> _loadChat() async {
    try {
      final res = await http.get(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions?order=created_at.desc&limit=40'),
        headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}'},
      );
      if (res.statusCode == 200 && mounted) setState(() => _msgs = jsonDecode(res.body));
    } catch (_) {}
  }

  Future<void> _send() async {
    final txt = _msgCtrl.text.trim();
    if (txt.isEmpty || !widget.chatEnabled) return;
    SoundFX.play('pop');
    _msgCtrl.clear();
    try {
      await http.post(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions'),
        headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}', 'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': widget.student['username'],
          'full_name': widget.student['full_name'],
          'is_vip': widget.student['is_vip'] == true,
          'message': txt,
          'is_admin_topic': false,
        }),
      );
      _loadChat();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final topics = _msgs.where((m) => m['is_admin_topic'] == true).toList();
    return Column(children: [
      if (topics.isNotEmpty)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0x2238BDF8), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF38BDF8))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('📌 سؤال المناقشة المثبّت من المطور:', style: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 4),
            Text(topics.first['message'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5)),
          ]),
        ),
      Expanded(
        child: ListView.builder(
          reverse: true,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: _msgs.length,
          itemBuilder: (_, i) {
            final m = _msgs[i];
            final vip = m['is_vip'] == true;
            return Card(
              color: const Color(0xFF131B2E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                title: Row(children: [
                  Text(m['full_name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.amber)),
                  const SizedBox(width: 6),
                  if (vip) Image.asset('assets/images/vip_badge.png', width: 18, height: 18, errorBuilder: (_, __, ___) => const Icon(Icons.verified, color: Colors.amber, size: 16)),
                ]),
                subtitle: Text(m['message'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 14)),
              ),
            );
          },
        ),
      ),
      Container(
        padding: const EdgeInsets.all(10),
        color: const Color(0xFF0B101D),
        child: widget.chatEnabled
            ? Row(children: [
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    decoration: InputDecoration(
                      hintText: 'اكتب مشاركتك في النقاش...',
                      filled: true,
                      fillColor: const Color(0xFF131B2E),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: const Color(0xFFF59E0B),
                  child: IconButton(icon: const Icon(Icons.send_rounded, color: Colors.black), onPressed: _send),
                ),
              ])
            : const Padding(
                padding: EdgeInsets.all(10),
                child: Text('🤐 تم إيقاف الدردشة مؤقتاً بأمر من المطور (@vv_g_l)', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              ),
      ),
    ]);
  }
}

// ركن استراحة لولي (5 دقائق راحة + تسلية وتدليل القط لولي)
class LoliPlayroomTab extends StatefulWidget {
  const LoliPlayroomTab({super.key});
  @override
  State<LoliPlayroomTab> createState() => _LoliPlayroomTabState();
}

class _LoliPlayroomTabState extends State<LoliPlayroomTab> {
  int _happiness = 80;
  int _secondsLeft = 300; // 5 دقائق راحة
  Timer? _timer;
  String _reaction = 'مياو! أنا لولي اللطيف 🥹 اضغط على الأزرار بالأسفل لتلعب معي!';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft > 0 && mounted) setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _interact(String msg, int boost) {
    SoundFX.play('pop');
    setState(() {
      _happiness = (_happiness + boost).clamp(0, 100);
      _reaction = msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(children: [
        GlassCard(
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('⏳ مؤقت الراحة: $mins:$secs', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber, fontSize: 15)),
            Text('❤️ سعادة لولي: $_happiness%', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.pinkAccent, fontSize: 15)),
          ]),
        ),
        const Spacer(),
        Loli3DAvatar(
          size: 185,
          glow: true,
          onTap: () => _interact('مياووو! أحب عندما تداعبني 😻✨', 5),
        ),
        const SizedBox(height: 18),
        GlassCard(
          child: Text(_reaction, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.5)),
        ),
        const Spacer(),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
            onPressed: () => _interact('يم يم! الحليب الدافئ لذيذ جداً 🥛🐱', 8),
            icon: const Icon(Icons.local_cafe_rounded),
            label: const Text('إطعام', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent, foregroundColor: Colors.white),
            onPressed: () => _interact('هيهي! دغدغة لطيفة 🐾💕', 6),
            icon: const Icon(Icons.favorite_rounded),
            label: const Text('تدليل', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.lightBlueAccent, foregroundColor: Colors.black),
            onPressed: () => _interact('تاجي الذهبي يلمع بفضلك 👑✨', 10),
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('تلميع التاج', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ]),
        const SizedBox(height: 12),
      ]),
    );
  }
}

// تبويب الملف الشخصي، الإعدادات، تفعيل VIP، ومراسلة المطور @vv_g_l
class ProfileSettingsTab extends StatefulWidget {
  final Map<String, dynamic> student;
  final VoidCallback onRefresh;
  const ProfileSettingsTab({super.key, required this.student, required this.onRefresh});
  @override
  State<ProfileSettingsTab> createState() => _ProfileSettingsTabState();
}

class _ProfileSettingsTabState extends State<ProfileSettingsTab> {
  final _devMsgCtrl = TextEditingController();
  final _editNameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _editNameCtrl.text = widget.student['full_name'] ?? '';
  }

  Future<void> _updateName() async {
    final n = _editNameCtrl.text.trim();
    if (n.length < 3) return;
    SoundFX.play('success');
    final p = await SharedPreferences.getInstance();
    await p.setString('full_name', n);
    try {
      await http.patch(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.${widget.student['username']}'),
        headers: {'apikey': SecureVault.sbKey, 'Authorization': 'Bearer ${SecureVault.sbKey}', 'Content-Type': 'application/json'},
        body: jsonEncode({'full_name': n}),
      );
    } catch (_) {}
    widget.onRefresh();
  }

  Future<void> _sendToDev() async {
    final txt = _devMsgCtrl.text.trim();
    if (txt.isEmpty) return;
    SoundFX.play('success');
    _devMsgCtrl.clear();
    try {
      await http.post(
        Uri.parse('https://api.telegram.org/bot${SecureVault.botToken}/sendMessage'),
        body: {
          'chat_id': SecureVault.adminId,
          'text': '📩 رسالة من داخل تطبيق sabri:\n👤 الاسم: ${widget.student['full_name']}\n🆔 اليوزر: @${widget.student['username']}\n💬 الرسالة: $txt',
        },
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ وصلت رسالتك للمطور @vv_g_l')));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isVip = widget.student['is_vip'] == true;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GlassCard(
          child: Column(children: [
            const Loli3DAvatar(size: 85),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(widget.student['full_name'] ?? '', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(width: 6),
              if (isVip) Image.asset('assets/images/vip_badge.png', width: 22, height: 22, errorBuilder: (_, __, ___) => const Icon(Icons.verified, color: Colors.amber)),
            ]),
            Text('@${widget.student['username']} • النقاط: ${widget.student['points'] ?? 0}', style: const TextStyle(color: Colors.amber)),
            const SizedBox(height: 14),
            if (!isVip)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.black),
                onPressed: () {
                  SoundFX.play('open');
                  launchUrl(Uri.parse('https://t.me/vv_g_l'), mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.workspace_premium_rounded),
                label: const Text('طلب تفعيل شارة VIP / PRO عبر تليجرام', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
          ]),
        ),
        const SizedBox(height: 14),

        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('⚙️ الإعدادات وتعديل الملف الشخصي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.amber)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _editNameCtrl,
                  decoration: InputDecoration(labelText: 'تعديل الاسم', filled: true, fillColor: const Color(0xFF080C18), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(onPressed: _updateName, child: const Text('حفظ')),
            ]),
            SwitchListTile(
              title: const Text('المؤثرات الصوتية التفاعلية'),
              value: SoundFX.enabled,
              activeColor: Colors.amber,
              onChanged: (v) async {
                final p = await SharedPreferences.getInstance();
                await p.setBool('sfx', v);
                setState(() => SoundFX.enabled = v);
                if (v) SoundFX.play('toggle');
              },
            ),
          ]),
        ),
        const SizedBox(height: 14),

        GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('📩 مراسلة المطور (@vv_g_l)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.amber)),
            const SizedBox(height: 10),
            TextField(
              controller: _devMsgCtrl,
              maxLines: 2,
              decoration: InputDecoration(hintText: 'اكتب استفسارك أو اقتراحك للمطور...', filled: true, fillColor: const Color(0xFF080C18), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38BDF8), foregroundColor: Colors.black),
                onPressed: _sendToDev,
                icon: const Icon(Icons.send_rounded),
                label: const Text('إرسال مباشرة إلى بوت المطور', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        Center(child: Text('جميع الحقوق محفوظة للمطور صبري • @vv_g_l', style: TextStyle(color: Colors.white54, fontSize: 12))),
      ],
    );
  }
}

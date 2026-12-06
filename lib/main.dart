import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'student_pro_suite.dart';

// ==================== الخزنة الآمنة والاتصال بالسحابة ====================
class SecureVault {
  static const String sbUrl = 'https://wrvgzszymptkksbwtlpc.supabase.co';
  static const String sbKey = 'sb_publishable_z4DhJWiX1Jhk3QhEWPFAmw_5BnVtvfF';

  static Map<String, String> get headers => {
        'apikey': sbKey,
        'Authorization': 'Bearer $sbKey',
        'Content-Type': 'application/json',
        'Prefer': 'return=representation',
      };

  static String hashPass(String raw) {
    return sha256.convert(utf8.encode('sabri_salt_$raw')).toString();
  }

  static Future<void> notifyAdmin(String text) async {
    try {
      await http.post(
        Uri.parse('$sbUrl/rest/v1/support_chat'),
        headers: headers,
        body: jsonEncode({
          'sender_role': 'student',
          'username': 'system_app',
          'full_name': 'إشعار التطبيق',
          'message': text,
        }),
      );
    } catch (_) {}
  }
}

// ==================== نظام الإشعارات الحية في الهاتف ====================
class LocalNotifService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool enabled = true;

  static Future<void> init() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: androidInit));
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  static Future<void> show(int id, String title, String body) async {
    if (!enabled) return;
    const androidDetails = AndroidNotificationDetails(
      'sabri_live_channel',
      'إشعارات منصة صبري',
      channelDescription: 'تنبيهات الإعلانات والردود والمتابعين',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
    await _plugin.show(id, title, body, const NotificationDetails(android: androidDetails));
  }
}

// ==================== المؤثرات الحسية والصوتية ====================
class SoundFX {
  static bool enabled = true;
  static void tap() {
    if (enabled) HapticFeedback.lightImpact();
  }

  static void success() {
    if (enabled) HapticFeedback.mediumImpact();
  }

  static void alert() {
    if (enabled) HapticFeedback.heavyImpact();
  }
}

// ==================== مدير التحميل الذكي والمستمر في الخلفية ====================
class DownloadTaskInfo {
  final int bookId;
  final String title;
  final String url;
  int downloadedBytes;
  int totalBytes;
  bool isDownloading;
  bool isCompleted;
  String? error;

  DownloadTaskInfo({
    required this.bookId,
    required this.title,
    required this.url,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.isDownloading = false,
    this.isCompleted = false,
    this.error,
  });

  double get progress => totalBytes > 0 ? (downloadedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;
  String get remainingText {
    if (totalBytes <= 0) return 'جاري الحساب...';
    final remMb = max(0, totalBytes - downloadedBytes) / (1024 * 1024);
    final doneMb = downloadedBytes / (1024 * 1024);
    return 'تم ${doneMb.toStringAsFixed(1)} MB • متبقي ${remMb.toStringAsFixed(1)} MB';
  }
}

class GlobalDownloadManager extends ChangeNotifier {
  static final GlobalDownloadManager instance = GlobalDownloadManager._();
  GlobalDownloadManager._();

  final Map<int, DownloadTaskInfo> tasks = {};
  final Set<int> _cancelled = {};

  bool get hasActiveDownloads => tasks.values.any((t) => t.isDownloading);
  double get overallProgress {
    final active = tasks.values.where((t) => t.isDownloading).toList();
    if (active.isEmpty) return 0.0;
    final sum = active.fold<double>(0.0, (a, b) => a + b.progress);
    return (sum / active.length).clamp(0.01, 1.0);
  }

  Future<void> initFromDisk() async {
    final dir = await getApplicationDocumentsDirectory();
    final prefs = await SharedPreferences.getInstance();
    final savedMeta = prefs.getStringList('dl_meta_list') ?? [];
    for (final raw in savedMeta) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        final id = m['id'] as int;
        final finalFile = File('${dir.path}/book_$id.pdf');
        final partFile = File('${dir.path}/book_$id.part');
        if (await finalFile.exists() && await finalFile.length() > 100) {
          final len = await finalFile.length();
          tasks[id] = DownloadTaskInfo(
            bookId: id,
            title: m['title'] ?? 'ملزمة',
            url: m['url'] ?? '',
            downloadedBytes: len,
            totalBytes: len,
            isCompleted: true,
          );
        } else if (await partFile.exists()) {
          final partLen = await partFile.length();
          tasks[id] = DownloadTaskInfo(
            bookId: id,
            title: m['title'] ?? 'ملزمة',
            url: m['url'] ?? '',
            downloadedBytes: partLen,
            totalBytes: m['total'] ?? (partLen * 2),
            isCompleted: false,
          );
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _persistMeta() async {
    final prefs = await SharedPreferences.getInstance();
    final list = tasks.values
        .map((t) => jsonEncode({
              'id': t.bookId,
              'title': t.title,
              'url': t.url,
              'total': t.totalBytes,
            }))
        .toList();
    await prefs.setStringList('dl_meta_list', list);
  }

  Future<bool> isBookCompleted(int bookId) async {
    if (tasks[bookId]?.isCompleted == true) return true;
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/book_$bookId.pdf');
    if (await f.exists() && await f.length() > 100) {
      return true;
    }
    return false;
  }

  Future<void> startOrResume(int bookId, String title, String url) async {
    if (url.isEmpty) return;
    if (tasks[bookId]?.isDownloading == true) return;
    _cancelled.remove(bookId);

    final dir = await getApplicationDocumentsDirectory();
    final finalFile = File('${dir.path}/book_$bookId.pdf');
    final partFile = File('${dir.path}/book_$bookId.part');

    if (await finalFile.exists() && await finalFile.length() > 100) {
      final len = await finalFile.length();
      tasks[bookId] = DownloadTaskInfo(
        bookId: bookId,
        title: title,
        url: url,
        downloadedBytes: len,
        totalBytes: len,
        isCompleted: true,
      );
      notifyListeners();
      return;
    }

    int existingBytes = 0;
    if (await partFile.exists()) {
      existingBytes = await partFile.length();
    }

    final task = tasks[bookId] ??
        DownloadTaskInfo(
          bookId: bookId,
          title: title,
          url: url,
          downloadedBytes: existingBytes,
        );
    task.isDownloading = true;
    task.error = null;
    tasks[bookId] = task;
    await _persistMeta();
    notifyListeners();

    IOSink? sink;
    try {
      final req = http.Request('GET', Uri.parse(url));
      if (existingBytes > 0) {
        req.headers['Range'] = 'bytes=$existingBytes-';
      }
      final client = http.Client();
      final resp = await client.send(req);

      if (resp.statusCode == 206) {
        final contentLen = resp.contentLength ?? 0;
        task.totalBytes = existingBytes + contentLen;
        task.downloadedBytes = existingBytes;
        sink = partFile.openWrite(mode: FileMode.append);
      } else if (resp.statusCode == 200) {
        existingBytes = 0;
        task.downloadedBytes = 0;
        task.totalBytes = resp.contentLength ?? (2 * 1024 * 1024);
        sink = partFile.openWrite(mode: FileMode.write);
      } else {
        throw Exception('رمز الخادم: ${resp.statusCode}');
      }

      int lastNotifyMs = 0;
      await for (final chunk in resp.stream) {
        if (_cancelled.contains(bookId)) {
          await sink.flush();
          await sink.close();
          task.isDownloading = false;
          notifyListeners();
          return;
        }
        sink.add(chunk);
        task.downloadedBytes += chunk.length;
        if (task.downloadedBytes > task.totalBytes) {
          task.totalBytes = task.downloadedBytes + 102400;
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now - lastNotifyMs > 250) {
          lastNotifyMs = now;
          notifyListeners();
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      if (await partFile.exists()) {
        if (await finalFile.exists()) await finalFile.delete();
        await partFile.rename(finalFile.path);
      }

      task.isDownloading = false;
      task.isCompleted = true;
      task.totalBytes = task.downloadedBytes;
      await _persistMeta();
      SoundFX.success();
      LocalNotifService.show(bookId, '✅ اكتمل تحميل الملزمة', 'تم حفظ "$title" في جهازك وهي جاهزة للقراءة أوفلاين.');
      notifyListeners();
    } catch (e) {
      try {
        await sink?.flush();
        await sink?.close();
      } catch (_) {}
      task.isDownloading = false;
      task.error = 'توقف مؤقتاً (اضغط للاستكمال)';
      await _persistMeta();
      notifyListeners();
    }
  }

  void pauseDownload(int bookId) {
    _cancelled.add(bookId);
    if (tasks[bookId] != null) {
      tasks[bookId]!.isDownloading = false;
      notifyListeners();
    }
  }

  Future<String> openBookFile(int bookId) async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/book_$bookId.pdf');
    if (!await file.exists()) {
      return 'الملف غير موجود، يرجى إعادة التحميل.';
    }
    final res = await OpenFilex.open(file.path);
    if (res.type != ResultType.done) {
      return 'تم حفظ الملف في: ${file.path} (تأكد من وجود قارئ PDF في جهازك)';
    }
    return 'OK';
  }

  Future<void> clearAllFiles() async {
    final dir = await getApplicationDocumentsDirectory();
    if (await dir.exists()) {
      for (final entity in dir.listSync()) {
        if (entity is File && (entity.path.endsWith('.pdf') || entity.path.endsWith('.part'))) {
          await entity.delete();
        }
      }
    }
    tasks.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('dl_meta_list');
    notifyListeners();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  SoundFX.enabled = prefs.getBool('sound_fx') ?? true;
  LocalNotifService.enabled = prefs.getBool('notifs_enabled') ?? true;
  await LocalNotifService.init();
  await GlobalDownloadManager.instance.initFromDisk();
  runApp(const SabriApp());
}

class SabriApp extends StatefulWidget {
  const SabriApp({super.key});
  static _SabriAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_SabriAppState>();

  @override
  State<SabriApp> createState() => _SabriAppState();
}

class _SabriAppState extends State<SabriApp> {
  double _fontScale = 1.0;
  int _themeIdx = 0;

  final List<List<Color>> themes = [
    [const Color(0xFF0A0F1E), const Color(0xFF131C31), const Color(0xFFFFC107)], // كحلي ملكي وذهبي
    [const Color(0xFF000000), const Color(0xFF121212), const Color(0xFF00E5FF)], // ليلي فاحم وسماوي
    [const Color(0xFF071A14), const Color(0xFF0F2E24), const Color(0xFF10B981)], // زمردي فاخر
    [const Color(0xFF180A24), const Color(0xFF28123B), const Color(0xFFE040FB)], // بنفسجي ملكي
  ];

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _fontScale = p.getDouble('font_scale') ?? 1.0;
      _themeIdx = p.getInt('theme_idx') ?? 0;
    });
  }

  void updateSettings({double? fontScale, int? themeIdx}) async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      if (fontScale != null) {
        _fontScale = fontScale;
        p.setDouble('font_scale', fontScale);
      }
      if (themeIdx != null) {
        _themeIdx = themeIdx;
        p.setInt('theme_idx', themeIdx);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = themes[_themeIdx % themes.length];
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'صبري - المنصة التعليمية',
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(_fontScale),
            ),
            child: child!,
          ),
        );
      },
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: t[0],
        cardColor: t[1],
        primaryColor: t[2],
        colorScheme: ColorScheme.dark(primary: t[2], secondary: t[2]),
      ),
      home: const GatekeeperScreen(),
    );
  }
}

class GatekeeperScreen extends StatefulWidget {
  const GatekeeperScreen({super.key});
  @override
  State<GatekeeperScreen> createState() => _GatekeeperScreenState();
}

class _GatekeeperScreenState extends State<GatekeeperScreen> {
  bool _loading = true;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final p = await SharedPreferences.getInstance();
    final u = p.getString('username') ?? '';
    setState(() {
      _loggedIn = u.isNotEmpty;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _loggedIn ? const MainShell() : const AuthScreen();
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = true;
  bool _obscure = true;
  bool _busy = false;
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController(text: '19');
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _validPassword(String p) {
    if (p.length < 9) return false;
    return RegExp(r'[A-Za-z]').hasMatch(p) && RegExp(r'[0-9]').hasMatch(p);
  }

  void _msg(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> _submit() async {
    SoundFX.tap();
    final u = _userCtrl.text.trim().toLowerCase();
    final pass = _passCtrl.text.trim();
    final name = _nameCtrl.text.trim();

    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(u)) {
      _msg('اليوزر يجب أن يكون أحرف إنجليزية وأرقام فقط (3-20 خانة)');
      return;
    }
    if (!_validPassword(pass)) {
      _msg('كلمة المرور يجب أن لا تقل عن 9 خانات وتحتوي على حروف إنجليزية وأرقام معاً!');
      return;
    }
    if (_isRegister && name.isEmpty) {
      _msg('يرجى إدخال اسمك الكامل');
      return;
    }

    setState(() => _busy = true);
    final hash = SecureVault.hashPass(pass);
    final sessionToken = '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';
    final deviceName = 'Android (${Platform.operatingSystemVersion.split(' ').first})';

    try {
      final checkRes = await http.get(
        Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'),
        headers: SecureVault.headers,
      );
      final list = jsonDecode(checkRes.body) as List;

      if (_isRegister) {
        if (list.isNotEmpty) {
          _msg('هذا اليوزر محجوز مسبقاً! اختر يوزر آخر أو سجّل الدخول.');
          setState(() => _busy = false);
          return;
        }
        final age = int.tryParse(_ageCtrl.text.trim()) ?? 19;
        await http.post(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/students'),
          headers: SecureVault.headers,
          body: jsonEncode({
            'username': u,
            'full_name': name,
            'age': age,
            'password_hash': hash,
            'session_token': sessionToken,
            'device_info': deviceName,
            'points': 50,
            'loli_coins': 100,
          }),
        );
        await SecureVault.notifyAdmin('🆕 **طالب جديد انضم للمنصة!**\n👤 الاسم: $name\n🆔 اليوزر: `$u`\n🎂 العمر: $age');
      } else {
        if (list.isEmpty) {
          _msg('الحساب غير موجود! أنشئ حساباً جديداً أولاً.');
          setState(() => _busy = false);
          return;
        }
        final st = list.first;
        if (st['is_banned'] == true) {
          _msg('⛔ تم إيقاف هذا الحساب من قبل الإدارة.');
          setState(() => _busy = false);
          return;
        }
        if (st['password_hash'] != hash) {
          _msg('كلمة المرور غير صحيحة!');
          setState(() => _busy = false);
          return;
        }
        await http.patch(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'),
          headers: SecureVault.headers,
          body: jsonEncode({'session_token': sessionToken, 'device_info': deviceName}),
        );
      }

      final p = await SharedPreferences.getInstance();
      await p.setString('username', u);
      await p.setString('session_token', sessionToken);

      SoundFX.success();
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainShell()));
      }
    } catch (e) {
      _msg('خطأ في الاتصال بالشبكة: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: gold.withOpacity(0.5))),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/loli_cat.png', height: 85, errorBuilder: (_, __, ___) => Icon(Icons.school, size: 70, color: gold)),
                  const SizedBox(height: 10),
                  Text('منصة صبري للقبول الجامعي', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: gold)),
                  const SizedBox(height: 6),
                  Text(_isRegister ? 'أنشئ حسابك الجامعي الذكي الآن' : 'مرحباً بعودتك يا بطل!', style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 18),
                  if (_isRegister) ...[
                    TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الكامل', prefixIcon: Icon(Icons.badge), border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: _ageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'العمر', prefixIcon: Icon(Icons.cake), border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                  ],
                  TextField(controller: _userCtrl, decoration: const InputDecoration(labelText: 'اسم المستخدم (إنجليزي)', prefixIcon: Icon(Icons.alternate_email), border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور (9+ أحرف وأرقام)',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => _obscure = !_obscure)),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const CircularProgressIndicator(color: Colors.black)
                          : Text(_isRegister ? 'إنشاء الحساب والدخول 🚀' : 'تسجيل الدخول ⚡', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _isRegister = !_isRegister),
                    child: Text(_isRegister ? 'لديك حساب بالفعل؟ سجّل الدخول' : 'طالب جديد؟ أنشئ حسابك الآن', style: TextStyle(color: gold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== الإطار الرئيسي مع سهم التحميل العلوي والإشعارات ====================
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0;
  String _username = '';
  Map<String, dynamic> _me = {};
  Map<String, dynamic> _cfg = {};
  List<dynamic> _notifs = [];
  Timer? _syncTimer;
  int _lastNotifId = 0;
  String _lastAnnouncement = '';

  @override
  void initState() {
    super.initState();
    _initUser();
  }

  Future<void> _initUser() async {
    final p = await SharedPreferences.getInstance();
    _username = p.getString('username') ?? '';
    _lastNotifId = p.getInt('last_notif_id') ?? 0;
    _lastAnnouncement = p.getString('last_announcement') ?? '';
    final cachedMe = p.getString('cached_me');
    if (cachedMe != null) {
      setState(() => _me = jsonDecode(cachedMe));
    }
    await _syncAll();
    _syncTimer = Timer.periodic(const Duration(seconds: 25), (_) => _syncAll());
  }

  Future<void> _syncAll() async {
    if (_username.isEmpty) return;
    try {
      final p = await SharedPreferences.getInstance();
      final localToken = p.getString('session_token') ?? '';

      final uRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$_username'), headers: SecureVault.headers);
      if (uRes.statusCode == 200) {
        final list = jsonDecode(uRes.body) as List;
        if (list.isNotEmpty) {
          final st = list.first;
          if (st['is_banned'] == true || (localToken.isNotEmpty && st['session_token'] != null && st['session_token'] != localToken)) {
            await p.remove('username');
            if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
            return;
          }
          await p.setString('cached_me', jsonEncode(st));
          if (mounted) setState(() => _me = st);
        }
      }

      final cRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/app_config?id=eq.1'), headers: SecureVault.headers);
      if (cRes.statusCode == 200) {
        final cl = jsonDecode(cRes.body) as List;
        if (cl.isNotEmpty) {
          final newCfg = cl.first;
          final ann = (newCfg['announcement'] ?? '').toString();
          if (ann.isNotEmpty && ann != _lastAnnouncement) {
            _lastAnnouncement = ann;
            await p.setString('last_announcement', ann);
            LocalNotifService.show(999, '📢 إعلان هام من منصة صبري', ann);
          }
          if (mounted) setState(() => _cfg = newCfg);
        }
      }

      final nRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_notifications?target_username=eq.$_username&order=id.desc&limit=25'), headers: SecureVault.headers);
      if (nRes.statusCode == 200) {
        final nl = jsonDecode(nRes.body) as List;
        if (nl.isNotEmpty) {
          final topId = (nl.first['id'] ?? 0) as int;
          if (topId > _lastNotifId) {
            _lastNotifId = topId;
            await p.setInt('last_notif_id', topId);
            LocalNotifService.show(topId, nl.first['title'] ?? 'إشعار جديد', nl.first['body'] ?? '');
          }
        }
        if (mounted) setState(() => _notifs = nl);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  void _showDownloadsSheet(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => AnimatedBuilder(
        animation: GlobalDownloadManager.instance,
        builder: (_, __) {
          final items = GlobalDownloadManager.instance.tasks.values.toList().reversed.toList();
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.downloading, color: gold),
                    const SizedBox(width: 8),
                    const Text('مركز التحميلات والملفات المحفوظة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Divider(),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('لا توجد تحميلات جارية أو محفوظة حالياً.', style: TextStyle(color: Colors.white60)),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final t = items[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: t.isCompleted ? Colors.green.withOpacity(0.2) : gold.withOpacity(0.2),
                              child: Icon(t.isCompleted ? Icons.check_circle : Icons.arrow_downward, color: t.isCompleted ? Colors.greenAccent : gold),
                            ),
                            title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                if (!t.isCompleted) ...[
                                  LinearProgressIndicator(value: t.progress, color: gold),
                                  const SizedBox(height: 4),
                                  Text('${(t.progress * 100).toInt()}% • ${t.remainingText}', style: const TextStyle(fontSize: 11)),
                                ] else
                                  const Text('مكتمل ومحفوظ في ذاكرة الهاتف ✅', style: TextStyle(fontSize: 11, color: Colors.greenAccent)),
                              ],
                            ),
                            trailing: t.isCompleted
                                ? ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                    onPressed: () async {
                                      final msg = await GlobalDownloadManager.instance.openBookFile(t.bookId);
                                      if (msg != 'OK' && context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                                      }
                                    },
                                    child: const Text('فتح 📖'),
                                  )
                                : IconButton(
                                    icon: Icon(t.isDownloading ? Icons.pause_circle : Icons.play_circle, color: gold, size: 30),
                                    onPressed: () {
                                      if (t.isDownloading) {
                                        GlobalDownloadManager.instance.pauseDownload(t.bookId);
                                      } else {
                                        GlobalDownloadManager.instance.startOrResume(t.bookId, t.title, t.url);
                                      }
                                    },
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showNotifications(BuildContext context) async {
    await http.patch(
      Uri.parse('${SecureVault.sbUrl}/rest/v1/user_notifications?target_username=eq.$_username'),
      headers: SecureVault.headers,
      body: jsonEncode({'is_read': true}),
    );
    _syncAll();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('🔔 الإشعارات والتفاعلات الحية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(),
          if (_notifs.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('لا توجد إشعارات حالياً.')),
          ..._notifs.map((n) {
                final combined = '${n['sender_name'] ?? ''} ${n['body'] ?? ''}';
                final mUser = RegExp(r'@([a-zA-Z0-9_]+)').firstMatch(combined)?.group(1);
                return ListTile(
                  leading: const Icon(Icons.auto_awesome, color: Colors.amber),
                  title: Text(n['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(n['body'] ?? ''),
                  trailing: mUser != null ? const Icon(Icons.person_search, color: Colors.lightBlueAccent) : null,
                  onTap: mUser == null ? null : () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(targetUsername: mUser, me: _me)));
                  },
                );
              }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final unread = _notifs.where((n) => n['is_read'] != true).length;

    final pages = [
      HomeTab(me: _me, cfg: _cfg, notifs: _notifs, onRefresh: _syncAll),
      ExamsTab(me: _me, onRefresh: _syncAll),
      ChatTab(me: _me, cfg: _cfg),
      LoliGameTab(me: _me, onRefresh: _syncAll),
      MyProfileHubTab(me: _me, onRefresh: _syncAll),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.school, color: gold),
            const SizedBox(width: 8),
            const Text('صبري برو', style: TextStyle(fontWeight: FontWeight.bold)),
            if (_me['is_vip'] == true) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(8)),
                child: const Text('VIP 👑', style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
        actions: [
          // سهم التحميل العلوي التفاعلي مع النسبة والمتبقي
          AnimatedBuilder(
            animation: GlobalDownloadManager.instance,
            builder: (_, __) {
              final dm = GlobalDownloadManager.instance;
              final active = dm.hasActiveDownloads;
              final pct = (dm.overallProgress * 100).toInt();
              return InkWell(
                onTap: () => _showDownloadsSheet(context),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: active ? gold.withOpacity(0.2) : Colors.white10,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: active ? gold : Colors.white24),
                  ),
                  child: Row(
                    children: [
                      Icon(active ? Icons.downloading : Icons.download_for_offline, color: active ? gold : Colors.white70, size: 20),
                      if (active) ...[
                        const SizedBox(width: 4),
                        Text('$pct%', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          // زر الإشعارات
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_active),
                onPressed: () => _showNotifications(context),
              ),
              if (unread > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: CircleAvatar(radius: 8, backgroundColor: Colors.red, child: Text('$unread', style: const TextStyle(fontSize: 10, color: Colors.white))),
                ),
            ],
          ),
          IconButton(
            tooltip: 'مركز الـ 75 ميزة',
            icon: Icon(Icons.rocket_launch, color: gold),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StudentProSuiteScreen(me: _me))),
          ),
          // محادثة المطور المباشرة
          IconButton(
            icon: Icon(Icons.support_agent, color: gold),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupportChatScreen(me: _me))),
          ),
        ],
      ),
      body: IndexedStack(index: _idx, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: gold,
        unselectedItemColor: Colors.white54,
        onTap: (i) {
          SoundFX.tap();
          setState(() => _idx = i);
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.school), label: 'الملازم'),
          BottomNavigationBarItem(icon: Icon(Icons.quiz), label: 'الاختبارات'),
          BottomNavigationBarItem(icon: Icon(Icons.forum), label: 'المجتمع'),
          BottomNavigationBarItem(icon: Icon(Icons.videogame_asset), label: 'استراحة لولي'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
    );
  }
}

// ==================== 1. تبويب الجامعات والملازم (مع التحميل المستمر وفتح الملفات) ====================
class HomeTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final Map<String, dynamic> cfg;
  final List<dynamic> notifs;
  final VoidCallback onRefresh;
  const HomeTab({super.key, required this.me, required this.cfg, required this.notifs, required this.onRefresh});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final List<String> _yemenUnis = ['جامعة إب', 'جامعة صنعاء', 'جامعة تعز', 'جامعة العلوم والتكنولوجيا', 'جامعة الجزيرة'];
  String _selectedUni = 'جامعة إب';

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final compTitle = (widget.cfg['comp_title'] ?? '').toString();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: gold.withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: gold)),
          child: Row(
            children: [
              Icon(Icons.campaign, color: gold),
              const SizedBox(width: 8),
              Expanded(child: Text(widget.cfg['announcement'] ?? 'مرحباً بك في منصة صبري التعليمية!', style: const TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (compTitle.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFB71C1C), Color(0xFFFF6F00)]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.4), blurRadius: 12)],
            ),
            child: Row(
              children: [
                const Icon(Icons.local_fire_department, color: Colors.yellow, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🔥 منافسة نارية جارية الآن!', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.yellow)),
                      Text('$compTitle (${widget.cfg['comp_specialty'] ?? ''})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              Image.asset('assets/images/loli_cat.png', height: 54, errorBuilder: (_, __, ___) => Icon(Icons.pets, size: 40, color: gold)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('أهلاً ${widget.me['full_name'] ?? 'بطل'}! 🔥 سلسلة ${widget.me['streak'] ?? 1} يوم', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                    const Text('حمّل ملازمك الآن؛ التحميل يستمر في الخلفية ويُحفظ أوفلاين!', style: TextStyle(fontSize: 12, color: Colors.white70)),
                  ],
                ),
              ),
              Column(
                children: [
                  Text('${widget.me['points'] ?? 0}', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
                  const Text('نقطة XP', style: TextStyle(fontSize: 10, color: Colors.white54)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _yemenUnis.map((u) {
              final sel = u == _selectedUni;
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(u),
                  selected: sel,
                  selectedColor: gold,
                  labelStyle: TextStyle(color: sel ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                  onSelected: (_) {
                    SoundFX.tap();
                    setState(() => _selectedUni = u);
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        ...[
          ['الطب البشري وطب الأسنان', 'كلية الطب والعلوم الصحية'],
          ['الذكاء الاصطناعي والأمن السيبراني', 'كلية الحاسوب وتقنية المعلومات'],
          ['الأمن السيبراني والشبكات', 'كلية الحاسوب وتقنية المعلومات'],
          ['الهندسة وتقنية المعلومات', 'كلية الهندسة'],
          ['تقنية المعلومات وعلوم الحاسوب', 'كلية العلوم التطبيقية'],
          ['هندسة البرمجيات ونظم المعلومات', 'كلية الحاسوب وتقنية المعلومات'],
        ].map((m) {
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: gold.withOpacity(0.2), child: Icon(Icons.menu_book, color: gold)),
              title: Text(m[0], style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$_selectedUni • ${m[1]}'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                SoundFX.tap();
                Navigator.push(context, MaterialPageRoute(builder: (_) => BooksListScreen(university: _selectedUni, specialty: m[0])));
              },
            ),
          );
        }),
      ],
    );
  }
}

class BooksListScreen extends StatefulWidget {
  final String university;
  final String specialty;
  const BooksListScreen({super.key, required this.university, required this.specialty});

  @override
  State<BooksListScreen> createState() => _BooksListScreenState();
}

class _BooksListScreenState extends State<BooksListScreen> {
  List<dynamic> _books = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'books_${widget.university}_${widget.specialty}';
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      setState(() {
        _books = jsonDecode(cached) as List;
        _loading = false;
      });
    }
    try {
      final url = '${SecureVault.sbUrl}/rest/v1/books?university=eq.${Uri.encodeComponent(widget.university)}&specialty=eq.${Uri.encodeComponent(widget.specialty)}&order=id.desc';
      final res = await http.get(Uri.parse(url), headers: SecureVault.headers);
      if (res.statusCode == 200) {
        await prefs.setString(cacheKey, res.body);
        if (mounted) {
          setState(() {
            _books = jsonDecode(res.body) as List;
            _loading = false;
          });
        }
      }
    } catch (_) {
      if (_books.isEmpty) {
        final offlineBooks = GlobalDownloadManager.instance.tasks.values
            .where((t) => t.isCompleted)
            .map((t) => {'id': t.bookId, 'title': t.title, 'file_size': 'محفوظ أوفلاين', 'file_url': t.url})
            .toList();
        if (mounted) setState(() => _books = offlineBooks);
      }
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.specialty),
        actions: [
          AnimatedBuilder(
            animation: GlobalDownloadManager.instance,
            builder: (_, __) {
              final dm = GlobalDownloadManager.instance;
              if (!dm.hasActiveDownloads) return const SizedBox();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  child: Row(
                    children: [
                      Icon(Icons.downloading, color: gold, size: 18),
                      const SizedBox(width: 4),
                      Text('${(dm.overallProgress * 100).toInt()}%', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _books.isEmpty
              ? const Center(child: Text('لا توجد ملازم منشورة في هذا التخصص بعد.'))
              : AnimatedBuilder(
                  animation: GlobalDownloadManager.instance,
                  builder: (_, __) {
                    final dm = GlobalDownloadManager.instance;
                    return ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: _books.length,
                      itemBuilder: (_, i) {
                        final b = _books[i];
                        final id = b['id'] as int;
                        final task = dm.tasks[id];
                        final isDone = task?.isCompleted == true;
                        final isDownloading = task?.isDownloading == true;
                        final hasPartial = task != null && !isDone && task.downloadedBytes > 0;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.picture_as_pdf, color: isDone ? Colors.greenAccent : gold, size: 34),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(b['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                          Text(
                                            'الحجم: ${b['file_size'] ?? 'PDF'} • ${isDone ? 'محفوظ أوفلاين في جهازك ✅' : (hasPartial ? 'محفوظ ${(task.progress * 100).toInt()}% (جاهز للاستكمال)' : 'متاح للتحميل')}',
                                            style: TextStyle(fontSize: 12, color: isDone ? Colors.greenAccent : Colors.white60),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (isDownloading || hasPartial) ...[
                                  LinearProgressIndicator(value: task!.progress, color: gold, backgroundColor: Colors.white12),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('${(task.progress * 100).toInt()}% • ${task.remainingText}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                                      if (isDownloading)
                                        TextButton.icon(
                                          icon: const Icon(Icons.pause, size: 16),
                                          label: const Text('إيقاف مؤقت'),
                                          onPressed: () => dm.pauseDownload(id),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                ],
                                if (!isDownloading)
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: isDone ? Colors.green : gold,
                                        foregroundColor: isDone ? Colors.white : Colors.black,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                      icon: Icon(isDone ? Icons.menu_book : (hasPartial ? Icons.play_arrow : Icons.download)),
                                      label: Text(
                                        isDone
                                            ? 'فتح وقراءة الملزمة الآن 📖'
                                            : (hasPartial ? 'استكمال التحميل من ${(task.progress * 100).toInt()}% ▶️' : 'تحميل وحفظ في الجهاز ⬇️'),
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      onPressed: () async {
                                        SoundFX.tap();
                                        if (isDone) {
                                          final msg = await dm.openBookFile(id);
                                          if (msg != 'OK' && context.mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                                          }
                                        } else {
                                          dm.startOrResume(id, b['title'] ?? 'ملزمة', (b['file_url'] ?? '').toString());
                                        }
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}

// ==================== 2. تبويب الاختبارات التفاعلية مع المعلم لولي ====================
class ExamsTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback onRefresh;
  const ExamsTab({super.key, required this.me, required this.onRefresh});

  @override
  State<ExamsTab> createState() => _ExamsTabState();
}

class _ExamsTabState extends State<ExamsTab> {
  List<dynamic> _allQuestions = [];
  Set<int> _solvedIds = {};
  String _filterMode = 'all'; // all, general, spec
  bool _hideSolved = true;
  int _qIdx = 0;
  int? _picked;
  int _sessionCorrect = 0;
  int _sessionWrong = 0;
  bool _showSummary = false;
  String _loliFeedback = 'اختر الإجابة الصحيحة وسأشجعك!';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final p = await SharedPreferences.getInstance();
    final u = widget.me['username'] ?? 'student';
    final saved = p.getStringList('solved_qs_$u') ?? [];
    _solvedIds = saved.map((e) => int.tryParse(e) ?? -1).toSet();

    final cachedQ = p.getString('cached_questions_bank');
    if (cachedQ != null && mounted) {
      setState(() {
        _allQuestions = jsonDecode(cachedQ) as List;
        _loading = false;
      });
    }

    try {
      final res = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/questions?select=*&order=id.desc&limit=100'), headers: SecureVault.headers);
      if (res.statusCode == 200) {
        await p.setString('cached_questions_bank', res.body);
        if (mounted) {
          setState(() {
            _allQuestions = jsonDecode(res.body) as List;
            _loading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<dynamic> get _filteredQuestions {
    final mySpec = (widget.me['specialty'] ?? '').toString().trim();
    return _allQuestions.where((q) {
      final qId = (q['id'] ?? 0) as int;
      if (_hideSolved && _solvedIds.contains(qId)) return false;
      final qSpec = (q['specialty'] ?? 'عام').toString().trim();
      if (_filterMode == 'general') return qSpec == 'عام' || qSpec.isEmpty;
      if (_filterMode == 'spec') return mySpec.isEmpty ? true : qSpec.contains(mySpec);
      return true;
    }).toList();
  }

  Future<void> _answer(int i, List<dynamic> list) async {
    if (_picked != null) return;
    final q = list[_qIdx % list.length];
    final qId = (q['id'] ?? 0) as int;
    final correct = q['correct_index'] ?? 0;
    final isRight = i == correct;

    final p = await SharedPreferences.getInstance();
    final u = widget.me['username'] ?? 'student';
    _solvedIds.add(qId);
    await p.setStringList('solved_qs_$u', _solvedIds.map((e) => e.toString()).toList());

    setState(() {
      _picked = i;
      if (isRight) {
        _sessionCorrect++;
        _loliFeedback = '🎉 مبدع يا بطل! إجابة صحيحة 100%!';
      } else {
        _sessionWrong++;
        _loliFeedback = '💡 الإجابة الصحيحة هي رقم ${correct + 1}، تم تسجيل السؤال كمحلول.';
      }
    });

    if (isRight) {
      SoundFX.success();
      final mult = (widget.me['is_vip'] == true) ? 2 : 1;
      final newPts = (widget.me['points'] ?? 0) + (10 * mult);
      if (widget.me['username'] != null) {
        await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'), headers: SecureVault.headers, body: jsonEncode({'points': newPts}));
        widget.onRefresh();
      }
    } else {
      SoundFX.alert();
    }
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    if (_loading) return const Center(child: CircularProgressIndicator());

    final list = _filteredQuestions;
    final totalDone = _sessionCorrect + _sessionWrong;

    if (_showSummary) {
      final pct = totalDone == 0 ? 0 : ((_sessionCorrect / totalDone) * 100).round();
      return Center(
        child: Card(
          margin: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events, color: gold, size: 56),
                const SizedBox(height: 10),
                const Text('📊 تقرير نتيجة الاختبار النهائية', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const Divider(),
                Text('✅ الإجابات الصحيحة: $_sessionCorrect', style: const TextStyle(fontSize: 16, color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('❌ الإجابات الخاطئة: $_sessionWrong', style: const TextStyle(fontSize: 16, color: Colors.redAccent, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('🎯 النسبة المئوية: $pct%', style: TextStyle(fontSize: 18, color: gold, fontWeight: FontWeight.bold)),
                const SizedBox(height: 18),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                  onPressed: () => setState(() {
                    _showSummary = false;
                    _sessionCorrect = 0;
                    _sessionWrong = 0;
                    _picked = null;
                    _qIdx = 0;
                  }),
                  child: const Text('بدء جولة جديدة 🔄', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(label: const Text('الكل'), selected: _filterMode == 'all', selectedColor: gold, labelStyle: TextStyle(color: _filterMode == 'all' ? Colors.black : Colors.white), onSelected: (_) => setState(() { _filterMode = 'all'; _qIdx = 0; _picked = null; })),
                const SizedBox(width: 6),
                ChoiceChip(label: const Text('🌍 أسئلة عامة'), selected: _filterMode == 'general', selectedColor: gold, labelStyle: TextStyle(color: _filterMode == 'general' ? Colors.black : Colors.white), onSelected: (_) => setState(() { _filterMode = 'general'; _qIdx = 0; _picked = null; })),
                const SizedBox(width: 6),
                ChoiceChip(label: const Text('🎯 حسب تخصصي'), selected: _filterMode == 'spec', selectedColor: gold, labelStyle: TextStyle(color: _filterMode == 'spec' ? Colors.black : Colors.white), onSelected: (_) => setState(() { _filterMode = 'spec'; _qIdx = 0; _picked = null; })),
                const SizedBox(width: 6),
                FilterChip(label: const Text('إخفاء المحلولة'), selected: _hideSolved, onSelected: (v) => setState(() { _hideSolved = v; _qIdx = 0; _picked = null; })),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🎉 لقد حللت جميع الأسئلة المتاحة في هذا القسم!', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (totalDone > 0)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                        onPressed: () => setState(() => _showSummary = true),
                        child: const Text('عرض النتيجة النهائية 📊'),
                      ),
                    TextButton(
                      onPressed: () => setState(() => _hideSolved = false),
                      child: const Text('إظهار الأسئلة المحلولة مسبقاً للمراجعة'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14), border: Border.all(color: gold.withOpacity(0.5))),
              child: Row(
                children: [
                  Image.asset('assets/images/loli_cat.png', height: 42, errorBuilder: (_, __, ___) => Icon(Icons.pets, color: gold)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_loliFeedback, style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 13))),
                  if (totalDone > 0)
                    TextButton(
                      onPressed: () => setState(() => _showSummary = true),
                      child: const Text('النتيجة 📊', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Builder(builder: (_) {
              final q = list[_qIdx % list.length];
              final opts = (q['options'] as List?) ?? [];
              final alreadyDone = _solvedIds.contains(q['id']);
              return Expanded(
                child: ListView(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('القسم: ${q['specialty'] ?? 'عام'}', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                        if (alreadyDone) const Text('✅ تم حله مسبقاً', style: TextStyle(color: Colors.greenAccent, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
                      child: Text(q['question_text'] ?? '', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(opts.length, (i) {
                      Color bg = Theme.of(context).cardColor;
                      if (_picked != null) {
                        if (i == (q['correct_index'] ?? 0)) {
                          bg = Colors.green.shade700;
                        } else if (i == _picked) {
                          bg = Colors.red.shade700;
                        }
                      }
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: bg, padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14), alignment: Alignment.centerRight),
                          onPressed: () => _answer(i, list),
                          child: Text('${i + 1}. ${opts[i]}', style: const TextStyle(fontSize: 15, color: Colors.white)),
                        ),
                      );
                    }),
                    if (_picked != null)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                        onPressed: () {
                          if (_qIdx + 1 >= list.length) {
                            setState(() => _showSummary = true);
                          } else {
                            setState(() {
                              _qIdx++;
                              _picked = null;
                              _loliFeedback = 'هيا للسؤال التالي! 💪';
                            });
                          }
                        },
                        child: Text(_qIdx + 1 >= list.length ? 'إنهاء وعرض النتيجة النهائية 📊' : 'السؤال التالي ➡️', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

// ==================== 3. تبويب المجتمع والدردشة (تحديث كل ثانية + بدون تعليق + مجموعات + صور من الاستديو) ====================
class ChatTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final Map<String, dynamic> cfg;
  const ChatTab({super.key, required this.me, required this.cfg});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<dynamic> _msgs = [];
  Map<String, String> _activeStories = {};
  Map<String, dynamic>? _replyTo;
  Map<String, dynamic>? _editingMsg;
  String _selectedBase64Img = '';
  String _activeRoom = 'general';
  Timer? _timer;
  bool _sending = false;
  bool _isFetching = false;
  int _lastMsgId = 0;

  final List<Map<String, String>> _rooms = [
    {'id': 'general', 'name': '💬 النقاش العام'},
    {'id': 'med', 'name': '🩺 الطب والعلوم'},
    {'id': 'eng', 'name': '💻 الهندسة والحاسوب'},
    {'id': 'english', 'name': '🇬🇧 اللغة الإنجليزية'},
  ];

  @override
  void initState() {
    super.initState();
    _loadLocalCache();
    _fetchMsgs(scrollToBottom: true);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _fetchMsgs());
  }

  Future<void> _loadLocalCache() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('tg_chat_cache_$_activeRoom');
    if (raw != null && mounted) {
      final list = jsonDecode(raw) as List;
      if (list.isNotEmpty) {
        _lastMsgId = (list.last['id'] ?? 0) as int;
        setState(() => _msgs = list);
      }
    }
  }

  Future<void> _saveLocalCache(List<dynamic> list) async {
    final p = await SharedPreferences.getInstance();
    final trimmed = list.length > 60 ? list.sublist(list.length - 60) : list;
    await p.setString('tg_chat_cache_$_activeRoom', jsonEncode(trimmed));
  }

  void _jumpBottom() {
    if (!_scrollCtrl.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _fetchMsgs({bool scrollToBottom = false, bool forceFull = false}) async {
    if (_isFetching) return;
    _isFetching = true;
    try {
      const cols = 'id,username,full_name,is_vip,specialty,message,is_admin_topic,created_at,reply_to_name,reply_to_text,is_edited';
      final filter = 'order=id.desc&limit=45';
      final res = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions?select=$cols&$filter'), headers: SecureVault.headers);
      if (res.statusCode == 200 && mounted) {
        var fetched = jsonDecode(res.body) as List;
        if (forceFull || _lastMsgId == 0) fetched = fetched.reversed.toList();

        if (fetched.isNotEmpty) {
          final maxId = fetched.map((e) => (e['id'] ?? 0) as int).reduce(max);
          if (maxId > _lastMsgId) _lastMsgId = maxId;

          final now = DateTime.now().toUtc();
          final stories = Map<String, String>.from(_activeStories);
          final chatOnly = <dynamic>[];

          for (final m in fetched) {
            final txt = (m['message'] ?? '').toString();
            if (txt.startsWith('[STORY_24H]')) {
              final created = DateTime.tryParse((m['created_at'] ?? '').toString());
              if (created != null && now.difference(created).inHours < 24) {
                stories[(m['username'] ?? '').toString()] = txt.replaceFirst('[STORY_24H]', '').trim();
              }
              continue;
            }
            if (_activeRoom == 'general' && !txt.startsWith('[ROOM:')) {
              chatOnly.add(m);
            } else if (_activeRoom != 'general' && txt.startsWith('[ROOM:$_activeRoom]')) {
              chatOnly.add(m);
            }
          }

          setState(() {
            _activeStories = stories;
            if (forceFull || _msgs.isEmpty) {
              _msgs = chatOnly;
            } else {
              final byId = <dynamic, dynamic>{};
              for (final m in _msgs) {
                if (m is Map && m['id'] != null) byId[m['id']] = m;
              }
              final recentIds = fetched.map((e) => e is Map ? e['id'] : null).where((id) => id != null).toSet();
              final chatOnlyIds = chatOnly.map((e) => e is Map ? e['id'] : null).where((id) => id != null).toSet();
              byId.removeWhere((id, _) => recentIds.contains(id) && !chatOnlyIds.contains(id));
              for (final item in chatOnly) {
                if (item is Map && item['id'] != null) byId[item['id']] = item;
              }
              _msgs = byId.values.toList();
            }
          });
          await _saveLocalCache(_msgs);
          if (scrollToBottom) _jumpBottom();
        }
      }
    } catch (_) {}
    _isFetching = false;
  }

  Future<void> _pickImageFromGallery() async {
    SoundFX.tap();
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 45, maxWidth: 800);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() => _selectedBase64Img = 'data:image/jpeg;base64,${base64Encode(bytes)}');
  }

  Future<void> _send() async {
    final rawTxt = _msgCtrl.text.trim();
    if ((rawTxt.isEmpty && _selectedBase64Img.isEmpty) || _sending) return;
    SoundFX.tap();
    setState(() => _sending = true);

    final prefix = _activeRoom == 'general' ? '' : '[ROOM:$_activeRoom] ';
    final imgTag = _selectedBase64Img.isNotEmpty ? ' [IMG]' : '';
    final finalMsg = '$prefix$rawTxt$imgTag';

    try {
      if (_editingMsg != null) {
        await http.patch(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions?id=eq.${_editingMsg!['id']}'),
          headers: SecureVault.headers,
          body: jsonEncode({'message': finalMsg, 'is_edited': true}),
        );
        _editingMsg = null;
        _msgCtrl.clear();
        await _fetchMsgs(forceFull: true);
      } else {
        await http.post(
          Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions'),
          headers: SecureVault.headers,
          body: jsonEncode({
            'username': widget.me['username'] ?? 'student',
            'full_name': widget.me['full_name'] ?? 'طالب',
            'is_vip': widget.me['is_vip'] == true,
            'message': finalMsg,
            'reply_to_name': _replyTo?['full_name'] ?? '',
            'reply_to_text': (_replyTo?['message'] ?? '').toString().replaceFirst(RegExp(r'^\[ROOM:[a-z]+\]\s*'), '').replaceAll('[IMG]', '').trim(),
            'image_url': _selectedBase64Img,
          }),
        );

        if (_replyTo != null && _replyTo!['username'] != widget.me['username']) {
          final myU = widget.me['username'] ?? '';
          await http.post(
            Uri.parse('${SecureVault.sbUrl}/rest/v1/user_notifications'),
            headers: SecureVault.headers,
            body: jsonEncode({
              'target_username': _replyTo!['username'],
              'sender_name': '${widget.me['full_name'] ?? 'طالب'} (@$myU)',
              'title': '💬 رد جديد على رسالتك!',
              'body': '${widget.me['full_name']}: $rawTxt',
            }),
          );
        }
        _msgCtrl.clear();
        setState(() {
          _replyTo = null;
          _selectedBase64Img = '';
        });
        await _fetchMsgs(scrollToBottom: true);
      }
    } catch (_) {}
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _deleteMsg(int id) async {
    await http.delete(Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions?id=eq.$id'), headers: SecureVault.headers);
    setState(() => _msgs.removeWhere((m) => m['id'] == id));
    await _saveLocalCache(_msgs);
  }

  void _onAvatarTap(String username, String fullName) {
    if (username.isEmpty) return;
    final story = _activeStories[username];
    if (story != null && story.isNotEmpty) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Row(children: [const Icon(Icons.auto_awesome, color: Colors.amber), const SizedBox(width: 6), Expanded(child: Text('حالة $fullName (24 ساعة)'))]),
          content: Text(story, style: const TextStyle(fontSize: 16, height: 1.5)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(targetUsername: username, me: widget.me)));
              },
              child: const Text('فتح الملف الشخصي 👤'),
            ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
          ],
        ),
      );
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(targetUsername: username, me: widget.me)));
    }
  }

  String _fmtTime(dynamic iso) {
    final dt = DateTime.tryParse((iso ?? '').toString())?.toLocal();
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final chatOpen = widget.cfg['chat_enabled'] != false;
    final pinned = _msgs.where((m) => m['is_admin_topic'] == true).toList();
    final normal = _msgs.where((m) => m['is_admin_topic'] != true).toList();

    return Column(
      children: [
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: _rooms.map((r) {
                    final sel = r['id'] == _activeRoom;
                    return Padding(
                      padding: const EdgeInsets.only(left: 6, top: 4, bottom: 4),
                      child: ChoiceChip(
                        label: Text(r['name']!, style: const TextStyle(fontSize: 12)),
                        selected: sel,
                        selectedColor: gold,
                        labelStyle: TextStyle(color: sel ? Colors.black : Colors.white, fontWeight: FontWeight.bold),
                        onSelected: (_) {
                          SoundFX.tap();
                          setState(() {
                            _activeRoom = r['id']!;
                            _msgs = [];
                            _lastMsgId = 0;
                          });
                          _loadLocalCache();
                          _fetchMsgs(scrollToBottom: true, forceFull: true);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              IconButton(
                tooltip: 'تحديث الرسائل',
                icon: Icon(Icons.refresh, size: 20, color: gold),
                onPressed: () => _fetchMsgs(scrollToBottom: true, forceFull: true),
              ),
            ],
          ),
        ),
        if (pinned.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            color: gold.withOpacity(0.2),
            child: Row(
              children: [
                Icon(Icons.push_pin, color: gold, size: 16),
                const SizedBox(width: 6),
                Expanded(child: Text('مثبت: ${pinned.last['message']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
              ],
            ),
          ),
        Expanded(
          child: normal.isEmpty
              ? const Center(child: Text('لا توجد رسائل في هذه الغرفة بعد. ابدأ المحادثة! 💬', style: TextStyle(color: Colors.white60)))
              : ListView.builder(
                  controller: _scrollCtrl,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  itemCount: normal.length,
                  itemBuilder: (_, i) {
                    final m = normal[i];
                    final u = (m['username'] ?? '').toString();
                    final isMe = u == widget.me['username'];
                    final isVip = m['is_vip'] == true || u == 'haroon' || u == 'admin';
                    final hasStory = _activeStories.containsKey(u);
                    final rawMsg = (m['message'] ?? '').toString();
                    final hasImg = rawMsg.contains('[IMG]');
                    final cleanText = rawMsg.replaceFirst(RegExp(r'^\[ROOM:[a-z]+\]\s*'), '').replaceAll('[IMG]', '').trim();

                    return GestureDetector(
                      onLongPress: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (_) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.reply),
                                title: const Text('رد على الرسالة (تليجرام)'),
                                onTap: () {
                                  Navigator.pop(context);
                                  setState(() => _replyTo = m);
                                },
                              ),
                              if (isMe) ...[
                                ListTile(
                                  leading: const Icon(Icons.edit),
                                  title: const Text('تعديل الرسالة'),
                                  onTap: () {
                                    Navigator.pop(context);
                                    setState(() {
                                      _editingMsg = m;
                                      _msgCtrl.text = cleanText;
                                    });
                                  },
                                ),
                                ListTile(
                                  leading: const Icon(Icons.delete, color: Colors.redAccent),
                                  title: const Text('حذف الرسالة'),
                                  onTap: () {
                                    Navigator.pop(context);
                                    _deleteMsg(m['id']);
                                  },
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (!isMe) ...[
                              InkWell(
                                onTap: () => _onAvatarTap(u, (m['full_name'] ?? 'طالب').toString()),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: hasStory ? const LinearGradient(colors: [Colors.amber, Colors.pinkAccent, Colors.cyan]) : null,
                                  ),
                                  child: CircleAvatar(
                                    radius: 16,
                                    backgroundColor: gold,
                                    child: Text((m['full_name'] ?? 'ط')[0], style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: Container(
                                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.76),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isMe ? const Color(0xFF2B5278) : const Color(0xFF182533),
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(16),
                                    topRight: const Radius.circular(16),
                                    bottomLeft: Radius.circular(isMe ? 16 : 4),
                                    bottomRight: Radius.circular(isMe ? 4 : 16),
                                  ),
                                  border: Border.all(color: isVip ? gold.withOpacity(0.5) : Colors.white10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (!isMe)
                                      InkWell(
                                        onTap: () => _onAvatarTap(u, (m['full_name'] ?? 'طالب').toString()),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(m['full_name'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: gold)),
                                            if (isVip) ...[
                                              const SizedBox(width: 4),
                                              const Icon(Icons.verified, color: Colors.lightBlueAccent, size: 14),
                                            ],
                                          ],
                                        ),
                                      ),
                                    if ((m['reply_to_text'] ?? '').toString().isNotEmpty)
                                      Container(
                                        margin: const EdgeInsets.only(top: 4, bottom: 4),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.black26,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border(right: BorderSide(color: gold, width: 3)),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('↩️ ${m['reply_to_name'] ?? 'رسالة'}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: gold)),
                                            Text('${m['reply_to_text']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white70)),
                                          ],
                                        ),
                                      ),
                                    if (hasImg) _ManualChatImage(msgId: m['id'] as int),
                                    if (cleanText.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(cleanText, style: const TextStyle(fontSize: 14.5, height: 1.35)),
                                      ),
                                    const SizedBox(height: 3),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (m['is_edited'] == true) const Text('معدّلة • ', style: TextStyle(fontSize: 10, color: Colors.white54)),
                                        Text(_fmtTime(m['created_at']), style: const TextStyle(fontSize: 10, color: Colors.white54)),
                                        if (isMe) ...[
                                          const SizedBox(width: 4),
                                          const Icon(Icons.done_all, size: 14, color: Colors.lightBlueAccent),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_selectedBase64Img.isNotEmpty)
          Container(
            color: Colors.black54,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.photo, color: Colors.greenAccent),
                const SizedBox(width: 8),
                const Expanded(child: Text('صورة جاهزة للإرسال (لن تُحمّل تلقائياً لتوفير النت) ✅', style: TextStyle(fontSize: 12))),
                IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _selectedBase64Img = '')),
              ],
            ),
          ),
        if (_replyTo != null || _editingMsg != null)
          Container(
            color: Colors.black45,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Expanded(child: Text(_editingMsg != null ? '✏️ تعديل الرسالة...' : '↩️ رد على ${_replyTo!['full_name']}: ${(_replyTo!['message'] ?? '').toString().replaceAll('[IMG]', '')}', maxLines: 1, overflow: TextOverflow.ellipsis)),
                IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() { _replyTo = null; _editingMsg = null; })),
              ],
            ),
          ),
        if (!chatOpen)
          const Padding(padding: EdgeInsets.all(12), child: Text('🤐 الدردشة مغلقة حالياً من قبل الإدارة.'))
        else
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(tooltip: 'إرفاق صورة من الاستديو', icon: Icon(Icons.photo_library, color: gold), onPressed: _pickImageFromGallery),
                Expanded(child: TextField(controller: _msgCtrl, decoration: const InputDecoration(hintText: 'اكتب رسالتك...', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)))),
                const SizedBox(width: 6),
                CircleAvatar(
                  backgroundColor: gold,
                  child: IconButton(
                    icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)) : const Icon(Icons.send, color: Colors.black, size: 20),
                    onPressed: _send,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ManualChatImage extends StatefulWidget {
  final int msgId;
  const _ManualChatImage({required this.msgId});
  @override
  State<_ManualChatImage> createState() => _ManualChatImageState();
}

class _ManualChatImageState extends State<_ManualChatImage> {
  String? _b64;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _checkDisk();
  }

  Future<void> _checkDisk() async {
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/chat_img_${widget.msgId}.txt');
    if (await f.exists() && mounted) {
      setState(() => _b64 = f.readAsStringSync());
    }
  }

  Future<void> _downloadOnce() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final res = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions?id=eq.${widget.msgId}&select=image_url'), headers: SecureVault.headers);
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        if (list.isNotEmpty) {
          final img = (list.first['image_url'] ?? '').toString();
          if (img.isNotEmpty) {
            final dir = await getApplicationDocumentsDirectory();
            await File('${dir.path}/chat_img_${widget.msgId}.txt').writeAsString(img);
            if (mounted) setState(() => _b64 = img);
          }
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_b64 != null && _b64!.startsWith('data:image')) {
      try {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(base64Decode(_b64!.split(',').last), height: 180, fit: BoxFit.cover),
          ),
        );
      } catch (_) {}
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: OutlinedButton.icon(
        icon: _loading ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download, size: 16),
        label: Text(_loading ? 'جاري التحميل...' : '🖼️ صورة مرفقة • اضغط للتحميل والحفظ', style: const TextStyle(fontSize: 12)),
        onPressed: _downloadOnce,
      ),
    );
  }
}

// ==================== البروفايل العام التفاعلي مع الإعجاب المتكرر السريع (Rapid Tap Likes) ====================
class PublicProfileScreen extends StatefulWidget {
  final String targetUsername;
  final Map<String, dynamic> me;
  const PublicProfileScreen({super.key, required this.targetUsername, required this.me});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  Map<String, dynamic>? _user;
  bool _isFollowing = false;
  bool _hasLiked = false;
  String? _storyText;
  int _sessionTapLikes = 0;
  final List<int> _floatingHearts = [];
  Timer? _flushLikesTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.${widget.targetUsername}'), headers: SecureVault.headers);
    if (uRes.statusCode == 200) {
      final list = jsonDecode(uRes.body) as List;
      if (list.isNotEmpty && mounted) setState(() => _user = list.first);
    }
    final myU = widget.me['username'];
    final rRes = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_relations?follower_username=eq.$myU&target_username=eq.${widget.targetUsername}'), headers: SecureVault.headers);
    if (rRes.statusCode == 200 && mounted) {
      final rels = jsonDecode(rRes.body) as List;
      setState(() {
        _isFollowing = rels.any((r) => r['rel_type'] == 'follow');
        _hasLiked = rels.any((r) => r['rel_type'] == 'like');
      });
    }
  }

  Future<void> _rapidTapLike() async {
    if (_user == null) return;
    final myU = widget.me['username'];
    if (myU == widget.targetUsername) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚠️ لا يمكنك الإعجاب بملفك الشخصي!')));
      return;
    }
    if (_hasLiked) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❤️ لقد أعجبت بهذا الملف مسبقاً (إعجاب واحد لكل شخص).')));
      return;
    }
    SoundFX.success();
    final newCount = ((_user!['likes_count'] ?? 0) as int) + 1;
    setState(() {
      _hasLiked = true;
      _user!['likes_count'] = newCount;
    });
    await http.post(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_relations'), headers: SecureVault.headers, body: jsonEncode({'follower_username': myU, 'target_username': widget.targetUsername, 'rel_type': 'like'}));
    await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.${widget.targetUsername}'), headers: SecureVault.headers, body: jsonEncode({'likes_count': newCount}));
    await http.post(
      Uri.parse('${SecureVault.sbUrl}/rest/v1/user_notifications'),
      headers: SecureVault.headers,
      body: jsonEncode({
        'target_username': widget.targetUsername,
        'sender_name': '${widget.me['full_name'] ?? myU} (@$myU)',
        'title': '❤️ إعجاب جديد بملفك!',
        'body': '${widget.me['full_name']} (@$myU) أعجب بملفك الشخصي (اضغط للعرض).',
      }),
    );
  }

  Future<void> _toggleFollow() async {
    if (_user == null) return;
    SoundFX.success();
    final myU = widget.me['username'];
    int count = (_user!['followers_count'] ?? 0) as int;

    if (_isFollowing) {
      await http.delete(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_relations?follower_username=eq.$myU&target_username=eq.${widget.targetUsername}&rel_type=eq.follow'), headers: SecureVault.headers);
      count = max(0, count - 1);
    } else {
      await http.post(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_relations'), headers: SecureVault.headers, body: jsonEncode({'follower_username': myU, 'target_username': widget.targetUsername, 'rel_type': 'follow'}));
      count += 1;
      await http.post(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_notifications'), headers: SecureVault.headers, body: jsonEncode({
        'target_username': widget.targetUsername,
        'sender_name': widget.me['full_name'] ?? myU,
        'title': '👥 متابع جديد!',
        'body': '${widget.me['full_name']} (@$myU) بدأ بمتابعتك الآن (اضغط للعرض).',
      }));
    }

    await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.${widget.targetUsername}'), headers: SecureVault.headers, body: jsonEncode({'followers_count': count}));
    _load();
  }

  @override
  void dispose() {
    _flushLikesTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    if (_user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final isVip = _user!['is_vip'] == true;
    final vipGradients = [
      [const Color(0xFFB8860B), const Color(0xFF1A1A2E)],
      [const Color(0xFF00B4DB), const Color(0xFF0083B0)],
      [const Color(0xFF8E2DE2), const Color(0xFF4A00E0)],
      [const Color(0xFF11998E), const Color(0xFF38EF7D)],
    ];
    final grad = isVip ? vipGradients[(_user!['vip_theme'] ?? 0) % vipGradients.length] : [Theme.of(context).cardColor, Theme.of(context).scaffoldBackgroundColor];

    return Scaffold(
      appBar: AppBar(title: Text('@${_user!['username']}')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GestureDetector(
                onDoubleTap: _rapidTapLike,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: grad),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isVip ? gold : Colors.white24, width: 2),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(radius: 42, backgroundColor: gold, child: Text((_user!['full_name'] ?? 'ط')[0], style: const TextStyle(fontSize: 34, color: Colors.black, fontWeight: FontWeight.bold))),
                      const SizedBox(height: 10),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${_user!['full_name']}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), if (isVip || _user!['username'] == 'haroon') ...[const SizedBox(width: 6), const Icon(Icons.verified, color: Colors.lightBlueAccent, size: 20)]]),
                      Text(_user!['bio'] ?? 'طالب طموح في منصة صبري', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _statBox('${_user!['followers_count'] ?? 0}', 'متابع'),
                          _statBox('${_user!['likes_count'] ?? 0}', 'إعجاب ❤️'),
                          _statBox('${_user!['points'] ?? 0}', 'نقاط XP'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: _isFollowing ? Colors.white24 : gold, foregroundColor: _isFollowing ? Colors.white : Colors.black),
                              icon: Icon(_isFollowing ? Icons.check : Icons.person_add),
                              label: Text(_isFollowing ? 'تتابعه ✓' : 'متابعة'),
                              onPressed: _toggleFollow,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent, foregroundColor: Colors.white),
                              icon: const Icon(Icons.favorite),
                              label: const Text('اضغط بسرعة ❤️'),
                              onPressed: _rapidTapLike,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_user!['show_goals'] != false)
                Card(
                  child: ListTile(
                    leading: Icon(Icons.flag, color: gold),
                    title: const Text('الأهداف الدراسية'),
                    subtitle: Text(_user!['goals'] ?? 'التفوق والقبول الجامعي الأول'),
                  ),
                ),
              if (_user!['show_achievements'] != false)
                Card(
                  child: ListTile(
                    leading: Icon(Icons.emoji_events, color: gold),
                    title: const Text('الأوسمة والإنجازات'),
                    subtitle: Text((_user!['points'] ?? 0) >= 100 ? '🏅 وسام الطالب المتفوق • 🔥 وسام المثابرة' : '🌱 وسام البداية الطموحة'),
                  ),
                ),
            ],
          ),
          // قلوب متطايرة عند الضغط السريع
          ..._floatingHearts.asMap().entries.map((entry) {
            final idx = entry.key;
            return Positioned(
              bottom: 120.0 + (idx * 24) % 180,
              left: 40.0 + (idx * 37) % 240,
              child: const Icon(Icons.favorite, color: Colors.pinkAccent, size: 34),
            );
          }),
        ],
      ),
    );
  }

  Widget _statBox(String num, String label) => Column(
        children: [
          Text(num, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ],
      );
}

// ==================== 4. لعبة استراحة لولي المتطورة (مستويات + متجر + لوحة المتصدرين) ====================
class LoliGameTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback onRefresh;
  const LoliGameTab({super.key, required this.me, required this.onRefresh});

  @override
  State<LoliGameTab> createState() => _LoliGameTabState();
}

class _LoliGameTabState extends State<LoliGameTab> {
  double _catX = 0.0;
  double _starX = 0.3;
  double _starY = -0.8;
  bool _isGoldenStar = false;
  int _sessionScore = 0;
  int _combo = 0;
  int _hunger = 80;
  int _happiness = 90;
  bool _hasCrown = false;
  bool _hasWings = false;
  Timer? _gameLoop;

  @override
  void initState() {
    super.initState();
    _gameLoop = Timer.periodic(const Duration(milliseconds: 55), (_) {
      if (!mounted) return;
      final speed = 0.045 + min(0.04, _combo * 0.003);
      setState(() {
        _starY += speed;
        if (_starY >= 0.7 && (_starX - _catX).abs() < 0.36) {
          _combo += 1;
          final pts = (_isGoldenStar ? 15 : 5) + (_combo >= 5 ? 5 : 0);
          _sessionScore += pts;
          SoundFX.success();
          _starY = -0.9;
          _starX = (Random().nextDouble() * 1.6) - 0.8;
          _isGoldenStar = Random().nextInt(4) == 0;
        } else if (_starY > 1.0) {
          _combo = 0;
          _starY = -0.9;
          _starX = (Random().nextDouble() * 1.6) - 0.8;
          _isGoldenStar = Random().nextInt(4) == 0;
        }
      });
    });
  }

  Future<void> _saveCoins(int delta) async {
    final u = widget.me['username'];
    if (u == null) return;
    final cur = (widget.me['loli_coins'] ?? 100) as int;
    await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'), headers: SecureVault.headers, body: jsonEncode({'loli_coins': max(0, cur + delta)}));
    widget.onRefresh();
  }

  void _showLeaderboard() async {
    final gold = Theme.of(context).primaryColor;
    final res = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?select=full_name,username,points,is_vip&order=points.desc&limit=15'), headers: SecureVault.headers);
    if (!mounted) return;
    final top = res.statusCode == 200 ? (jsonDecode(res.body) as List) : [];
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: top.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('🏆 لوحة أبطال منصة صبري (الأعلى نقاطاً)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
            );
          }
          final st = top[i - 1];
          return ListTile(
            leading: CircleAvatar(backgroundColor: i <= 3 ? gold : Colors.white12, child: Text('#$i', style: TextStyle(color: i <= 3 ? Colors.black : Colors.white, fontWeight: FontWeight.bold))),
            title: Text('${st['full_name']} ${st['is_vip'] == true ? '👑' : ''}'),
            subtitle: Text('@${st['username']}'),
            trailing: Text('${st['points'] ?? 0} XP', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _gameLoop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final coins = (widget.me['loli_coins'] ?? 100) as int;
    final level = ((widget.me['points'] ?? 0) ~/ 100) + 1;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('🪙 $coins • المستوى $level', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 15)),
              TextButton.icon(
                icon: Icon(Icons.leaderboard, color: gold, size: 18),
                label: Text('المتصدرون', style: TextStyle(color: gold)),
                onPressed: _showLeaderboard,
              ),
            ],
          ),
          Expanded(
            child: GestureDetector(
              onHorizontalDragUpdate: (d) {
                setState(() => _catX = (_catX + d.delta.dx / 150).clamp(-0.85, 0.85));
              },
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF141E30), Color(0xFF243B55)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: gold),
                ),
                child: Stack(
                  children: [
                    Positioned(top: 12, right: 12, child: Text('الرصيد: +$_sessionScore • كومبو x$_combo 🔥', style: const TextStyle(color: Colors.white70, fontSize: 12))),
                    Positioned(top: 12, left: 12, child: Text('🍖 $_hunger% • 💖 $_happiness%', style: const TextStyle(color: Colors.white70, fontSize: 12))),
                    Align(
                      alignment: Alignment(_starX, _starY),
                      child: Icon(_isGoldenStar ? Icons.auto_awesome : Icons.star, color: _isGoldenStar ? Colors.pinkAccent : Colors.amber, size: _isGoldenStar ? 42 : 34),
                    ),
                    Align(
                      alignment: Alignment(_catX, 0.85),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_hasCrown) const Text('👑', style: TextStyle(fontSize: 22)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_hasWings) const Text('🪽', style: TextStyle(fontSize: 22)),
                              Image.asset('assets/images/loli_cat.png', height: 75, errorBuilder: (_, __, ___) => Icon(Icons.pets, size: 50, color: gold)),
                              if (_hasWings) const Text('🪽', style: TextStyle(fontSize: 22)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.savings, size: 18),
                  label: Text('حفظ ($_sessionScore)', style: const TextStyle(fontSize: 12)),
                  onPressed: _sessionScore == 0
                      ? null
                      : () {
                          _saveCoins(_sessionScore);
                          setState(() => _sessionScore = 0);
                        },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.restaurant, size: 18),
                  label: const Text('إطعام (20)', style: TextStyle(fontSize: 12)),
                  onPressed: coins < 20
                      ? null
                      : () {
                          _saveCoins(-20);
                          setState(() {
                            _hunger = min(100, _hunger + 20);
                            _happiness = min(100, _happiness + 10);
                          });
                        },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.workspace_premium, size: 18),
                  label: Text(_hasCrown ? 'أجنحة (80)' : 'تاج (50)', style: const TextStyle(fontSize: 12)),
                  onPressed: (!_hasCrown && coins >= 50)
                      ? () {
                          _saveCoins(-50);
                          setState(() => _hasCrown = true);
                        }
                      : (_hasCrown && !_hasWings && coins >= 80)
                          ? () {
                              _saveCoins(-80);
                              setState(() => _hasWings = true);
                            }
                          : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==================== 5. تبويب الملف الشخصي العام (انستغرام/تليجرام) + زر الإعدادات المستقل ====================
class MyProfileHubTab extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback onRefresh;
  const MyProfileHubTab({super.key, required this.me, required this.onRefresh});

  @override
  State<MyProfileHubTab> createState() => _MyProfileHubTabState();
}

class _MyProfileHubTabState extends State<MyProfileHubTab> {
  List<dynamic> _followersList = [];
  String? _localAvatarPath;
  String? _myStory;

  @override
  void initState() {
    super.initState();
    _loadMyFollowers();
    _loadLocalAvatar();
  }

  Future<void> _loadLocalAvatar() async {
    final u = widget.me['username'] ?? 'student';
    final dir = await getApplicationDocumentsDirectory();
    final f = File('${dir.path}/avatar_$u.jpg');
    final p = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        if (f.existsSync()) _localAvatarPath = f.path;
        _myStory = p.getString('my_story_$u');
      });
    }
  }

  Future<void> _pickLocalAvatar() async {
    final picker = ImagePicker();
    final XFile? img = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 500);
    if (img == null) return;
    final u = widget.me['username'] ?? 'student';
    final dir = await getApplicationDocumentsDirectory();
    final dest = File('${dir.path}/avatar_$u.jpg');
    await File(img.path).copy(dest.path);
    if (mounted) setState(() => _localAvatarPath = dest.path);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ تم حفظ صورتك محلياً في الهاتف (لن تستهلك نت أبداً)!')));
  }

  void _post24hStory() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('✨ نشر حالة نصية لمدة 24 ساعة'),
        content: TextField(controller: ctrl, maxLength: 140, decoration: const InputDecoration(hintText: 'اكتب حالتك الدراسية اليوم...', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final txt = ctrl.text.trim();
              if (txt.isEmpty) return;
              final u = widget.me['username'] ?? 'student';
              final p = await SharedPreferences.getInstance();
              await p.setString('my_story_$u', txt);
              await http.post(Uri.parse('${SecureVault.sbUrl}/rest/v1/discussions'), headers: SecureVault.headers, body: jsonEncode({
                'username': u,
                'full_name': widget.me['full_name'] ?? 'طالب',
                'is_vip': widget.me['is_vip'] == true,
                'message': '[STORY_24H] $txt',
              }));
              if (mounted) setState(() => _myStory = txt);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('نشر للجميع 🚀'),
          ),
        ],
      ),
    );
  }

  Future<void> _loadMyFollowers() async {
    final u = widget.me['username'];
    if (u == null) return;
    try {
      final res = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/user_relations?target_username=eq.$u&rel_type=eq.follow'), headers: SecureVault.headers);
      if (res.statusCode == 200 && mounted) {
        setState(() => _followersList = jsonDecode(res.body) as List);
      }
    } catch (_) {}
  }

  void _showFollowersSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('👥 قائمة متابعيك (${_followersList.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(),
          if (_followersList.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('لا يوجد متابعون بعد، شارك في المجتمع ليتابعك الطلاب!')),
          ..._followersList.map((f) {
            final followerUser = (f['follower_username'] ?? '').toString();
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text('@$followerUser'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 15),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(targetUsername: followerUser, me: widget.me)));
              },
            );
          }),
        ],
      ),
    );
  }

  void _openQuickEditProfile() {
    final gold = Theme.of(context).primaryColor;
    final nameCtrl = TextEditingController(text: widget.me['full_name'] ?? '');
    final bioCtrl = TextEditingController(text: widget.me['bio'] ?? '');
    final goalsCtrl = TextEditingController(text: widget.me['goals'] ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('✏️ تعديل الملف الشخصي الظاهر للطلاب', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: gold)),
            const SizedBox(height: 12),
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'الاسم الظاهر للناس', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: bioCtrl, decoration: const InputDecoration(labelText: 'النبذة التعريفية (Bio)', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: goalsCtrl, decoration: const InputDecoration(labelText: 'أهدافي الدراسية', border: OutlineInputBorder())),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                onPressed: () async {
                  final u = widget.me['username'];
                  if (u != null) {
                    await http.patch(
                      Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'),
                      headers: SecureVault.headers,
                      body: jsonEncode({
                        'full_name': nameCtrl.text.trim(),
                        'bio': bioCtrl.text.trim(),
                        'goals': goalsCtrl.text.trim(),
                      }),
                    );
                    widget.onRefresh();
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('حفظ التعديلات ✅', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final isVip = widget.me['is_vip'] == true;
    final level = ((widget.me['points'] ?? 0) ~/ 100) + 1;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // بطاقة الملف الشخصي العام كما يراه الناس (Instagram + Telegram Style)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isVip ? [const Color(0xFFB8860B), const Color(0xFF131C31)] : [Theme.of(context).cardColor, Theme.of(context).scaffoldBackgroundColor],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: isVip ? gold : Colors.white24, width: 2),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('@${widget.me['username'] ?? ''}', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                  // زر الإعدادات المستقل تماماً عن البروفايل
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white12, foregroundColor: Colors.white),
                    icon: const Icon(Icons.settings, size: 18),
                    label: const Text('الإعدادات'),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AppSettingsScreen(me: widget.me, onRefresh: widget.onRefresh))),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: _pickLocalAvatar,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: (_myStory != null && _myStory!.isNotEmpty) ? const LinearGradient(colors: [Colors.amber, Colors.pinkAccent, Colors.cyan]) : null,
                  ),
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: gold,
                    backgroundImage: _localAvatarPath != null ? FileImage(File(_localAvatarPath!)) : null,
                    child: _localAvatarPath == null ? Text((widget.me['full_name'] ?? 'ط')[0], style: const TextStyle(fontSize: 36, color: Colors.black, fontWeight: FontWeight.bold)) : null,
                  ),
                ),
              ),
              TextButton.icon(onPressed: _post24hStory, icon: const Icon(Icons.auto_awesome, size: 16), label: Text(_myStory != null ? 'حالتي: $_myStory' : 'إضافة حالة نصية (24 ساعة)')),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${widget.me['full_name'] ?? 'طالب'}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)), if (isVip || widget.me['username'] == 'haroon') ...[const SizedBox(width: 6), const Icon(Icons.verified, color: Colors.lightBlueAccent, size: 20)]]),
              const SizedBox(height: 4),
              Text(widget.me['bio'] ?? 'طالب طموح في منصة صبري للقبول الجامعي', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  InkWell(
                    onTap: _showFollowersSheet,
                    child: Column(
                      children: [
                        Text('${widget.me['followers_count'] ?? _followersList.length}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                        const Text('متابع (اضغط للعرض)', style: TextStyle(fontSize: 11, color: Colors.white70)),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text('${widget.me['likes_count'] ?? 0}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                      const Text('إعجاب ❤️', style: TextStyle(fontSize: 11, color: Colors.white70)),
                    ],
                  ),
                  Column(
                    children: [
                      Text('Lv.$level', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: gold)),
                      Text('${widget.me['points'] ?? 0} XP', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                      icon: const Icon(Icons.edit),
                      label: const Text('تعديل الملف الشخصي', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: _openQuickEditProfile,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white12, foregroundColor: Colors.white),
                    icon: const Icon(Icons.visibility),
                    label: const Text('معاينة'),
                    onPressed: () {
                      final u = widget.me['username'];
                      if (u != null) {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => PublicProfileScreen(targetUsername: u, me: widget.me)));
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            leading: Icon(Icons.flag, color: gold),
            title: const Text('أهدافي الدراسية المعلنة'),
            subtitle: Text(widget.me['goals'] ?? 'تحقيق أعلى معدل في اختبارات القبول'),
          ),
        ),
        Card(
          child: ListTile(
            leading: Icon(Icons.emoji_events, color: gold),
            title: const Text('أوسمتي وإنجازاتي'),
            subtitle: Text((widget.me['points'] ?? 0) >= 100 ? '🏅 وسام الطالب المتفوق • 🔥 وسام المثابرة' : '🌱 وسام الانطلاقة الذكية'),
          ),
        ),
      ],
    );
  }
}

// ==================== شاشة الإعدادات المستقلة والشاملة (تليجرام + انستغرام Style) ====================
class AppSettingsScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback onRefresh;
  const AppSettingsScreen({super.key, required this.me, required this.onRefresh});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  double _fontScale = 1.0;
  int _themeIdx = 0;

  @override
  void initState() {
    super.initState();
    _loadLocal();
  }

  Future<void> _loadLocal() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _fontScale = p.getDouble('font_scale') ?? 1.0;
      _themeIdx = p.getInt('theme_idx') ?? 0;
    });
  }

  Future<void> _updateRemoteField(Map<String, dynamic> data) async {
    final u = widget.me['username'];
    if (u == null) return;
    await http.patch(Uri.parse('${SecureVault.sbUrl}/rest/v1/students?username=eq.$u'), headers: SecureVault.headers, body: jsonEncode(data));
    widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    final isVip = widget.me['is_vip'] == true;

    return Scaffold(
      appBar: AppBar(title: const Text('⚙️ إعدادات التطبيق والخصوصية')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. الإشعارات والأصوات
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.notifications_active, color: gold),
                  title: const Text('إشعارات النظام الحية (Push)'),
                  subtitle: const Text('تنبيهات الإعلانات، الردود، والمتابعين'),
                  value: LocalNotifService.enabled,
                  onChanged: (v) async {
                    final p = await SharedPreferences.getInstance();
                    await p.setBool('notifs_enabled', v);
                    setState(() => LocalNotifService.enabled = v);
                    if (v) LocalNotifService.show(1, '🔔 تم تفعيل الإشعارات', 'ستصلك الآن كافة التنبيهات الحية من منصة صبري.');
                  },
                ),
                SwitchListTile(
                  secondary: Icon(Icons.vibration, color: gold),
                  title: const Text('المؤثرات الحسية والصوتية'),
                  value: SoundFX.enabled,
                  onChanged: (v) async {
                    final p = await SharedPreferences.getInstance();
                    await p.setBool('sound_fx', v);
                    setState(() => SoundFX.enabled = v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. المظهر وحجم الخط
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🎨 المظهر الملكي وحجم الخط', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ['كحلي ذهبي', 0],
                      ['ليلي سماوي', 1],
                      ['زمردي فاخر', 2],
                      ['بنفسجي ملكي', 3],
                    ].map((t) {
                      final idx = t[1] as int;
                      return ChoiceChip(
                        label: Text(t[0] as String),
                        selected: _themeIdx == idx,
                        selectedColor: gold,
                        labelStyle: TextStyle(color: _themeIdx == idx ? Colors.black : Colors.white),
                        onSelected: (_) {
                          setState(() => _themeIdx = idx);
                          SabriApp.of(context)?.updateSettings(themeIdx: idx);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text('حجم الخط: ${(_fontScale * 100).toInt()}%'),
                  Slider(
                    value: _fontScale,
                    min: 0.85,
                    max: 1.35,
                    divisions: 5,
                    activeColor: gold,
                    onChanged: (v) {
                      setState(() => _fontScale = v);
                      SabriApp.of(context)?.updateSettings(fontScale: v);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3. إعدادات الخصوصية
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.flag, color: gold),
                  title: const Text('إظهار أهدافي الدراسية للطلاب'),
                  value: widget.me['show_goals'] != false,
                  onChanged: (v) => _updateRemoteField({'show_goals': v}),
                ),
                SwitchListTile(
                  secondary: Icon(Icons.emoji_events, color: gold),
                  title: const Text('إظهار أوسمتي وإنجازاتي'),
                  value: widget.me['show_achievements'] != false,
                  onChanged: (v) => _updateRemoteField({'show_achievements': v}),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 4. قسم VIP الحصري
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.workspace_premium, color: gold),
                      const SizedBox(width: 6),
                      Text(isVip ? '👑 عضويتك VIP مفعّلة بالكامل' : '⭐ ترقية إلى عضوية VIP الملكية', style: TextStyle(color: gold, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('• مضاعفة نقاط الاختبارات x2\n• إطار ذهبي متوهج في الدردشة والملف الشخصي\n• ألقاب وشارات ملكية حصرية\n• أولوية قصوى في الرد من المطور صبري', style: TextStyle(fontSize: 12, color: Colors.white70)),
                  if (isVip) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: ['👑', '💎', '🔥', '🚀', '⚡'].map((e) => ActionChip(
                            label: Text(e, style: const TextStyle(fontSize: 18)),
                            onPressed: () => _updateRemoteField({'vip_status_emoji': e}),
                          )).toList(),
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SupportChatScreen(me: widget.me))),
                        child: const Text('طلب تفعيل VIP من المطور صبري 👑', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 5. إدارة الذاكرة والتخزين
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.delete_sweep, color: Colors.orangeAccent),
                  title: const Text('حذف الملازم المحملة من ذاكرة الهاتف'),
                  subtitle: const Text('توفير مساحة التخزين (يمكنك إعادة تحميلها لاحقاً)'),
                  onTap: () async {
                    await GlobalDownloadManager.instance.clearAllFiles();
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ تم تفريغ ذاكرة الملازم المحملة.')));
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.redAccent),
                  title: const Text('تسجيل الخروج من الحساب', style: TextStyle(color: Colors.redAccent)),
                  onTap: () async {
                    final p = await SharedPreferences.getInstance();
                    await p.remove('username');
                    if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const AuthScreen()), (_) => false);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== شاشة محادثة الدعم الفني الثنائية مع المطور صبري ====================
class SupportChatScreen extends StatefulWidget {
  final Map<String, dynamic> me;
  const SupportChatScreen({super.key, required this.me});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  List<dynamic> _msgs = [];
  final _ctrl = TextEditingController();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 2), (_) => _load());
  }

  Future<void> _load() async {
    final u = widget.me['username'];
    if (u == null) return;
    final res = await http.get(Uri.parse('${SecureVault.sbUrl}/rest/v1/support_chat?username=eq.$u&order=id.asc'), headers: SecureVault.headers);
    if (res.statusCode == 200 && mounted) {
      final list = jsonDecode(res.body) as List;
      if (list.length != _msgs.length) {
        setState(() => _msgs = list);
      }
    }
  }

  Future<void> _send() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    final u = widget.me['username'] ?? 'student';
    final name = widget.me['full_name'] ?? 'طالب';
    _ctrl.clear();

    await http.post(Uri.parse('${SecureVault.sbUrl}/rest/v1/support_chat'), headers: SecureVault.headers, body: jsonEncode({
      'username': u,
      'full_name': name,
      'sender_role': 'student',
      'message': txt,
    }));
    _load();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = Theme.of(context).primaryColor;
    return Scaffold(
      appBar: AppBar(title: const Text('💬 محادثة المطور صبري المباشرة')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _msgs.length,
              itemBuilder: (_, i) {
                final m = _msgs[i];
                final isAdmin = m['sender_role'] == 'admin';
                return Align(
                  alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isAdmin ? gold.withOpacity(0.25) : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isAdmin ? gold : Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isAdmin ? '👑 المطور صبري' : 'أنت', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isAdmin ? gold : Colors.white70)),
                        const SizedBox(height: 4),
                        Text(m['message'] ?? ''),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _ctrl, decoration: const InputDecoration(hintText: 'اكتب رسالتك للمطور صبري...', border: OutlineInputBorder()))),
                IconButton(icon: Icon(Icons.send, color: gold), onPressed: _send),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

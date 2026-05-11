import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http_parser/http_parser.dart';
import 'package:lottie/lottie.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CompletedTask {
  final String title;
  final String field;
  final String level;
  final String score;
  final String analysis;

  CompletedTask({
    required this.title,
    required this.field,
    required this.level,
    required this.score,
    required this.analysis,
  });

  Map<String, dynamic> toJson() {
    return {
      "title": title,
      "field": field,
      "level": level,
      "score": score,
      "analysis": analysis,
    };
  }

  factory CompletedTask.fromJson(Map<String, dynamic> json) {
    return CompletedTask(
      title: json["title"] ?? "",
      field: json["field"] ?? "",
      level: json["level"] ?? "",
      score: json["score"] ?? "",
      analysis: json["analysis"] ?? "",
    );
  }
}

class UserAccount {
  final String username;
  final String email;
  final String password;

  UserAccount({
    required this.username,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      "username": username,
      "email": email,
      "password": password,
    };
  }

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      username: json["username"] ?? "",
      email: json["email"] ?? "",
      password: json["password"] ?? "",
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => InternshipProvider(),
      child: const PathfinderApp(),
    ),
  );
}

class PathfinderApp extends StatelessWidget {
  const PathfinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<InternshipProvider>(
      builder: (context, app, _) {
        return MaterialApp(
          title: 'Pathfinder AI',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, fontFamily: 'Arial'),
          home: app.currentUser == null ? const AuthPage() : const MainShell(),
        );
      },
    );
  }
}

class C {
  static const bg = Color(0xFF070B12);
  static const panel = Color(0xFF0D1320);
  static const card = Color(0xFF111827);
  static const card2 = Color(0xFF172033);
  static const line = Color(0xFF223047);
  static const text = Color(0xFFEAF0F7);
  static const muted = Color(0xFF7B8BA4);
  static const cyan = Color(0xFF38BDF8);
  static const teal = Color(0xFF2DD4BF);
  static const violet = Color(0xFF8B5CF6);
  static const amber = Color(0xFFF59E0B);
  static const green = Color(0xFF22C55E);
  static const red = Color(0xFFEF4444);
}
const String baseUrl = "https://pathfinder-ai-backend-gmwx.onrender.com";

class InternshipProvider extends ChangeNotifier {
  List<UserAccount> users = [];
  UserAccount? currentUser;

  String selectedField = "Backend";
  String selectedLevel = "Orta";
  int duration = 20;
  int currentDay = 1;
  int xp = 0;

  String? currentTask;
  String? taskSource;
  String? lastAnalysis;
  String? analysisSource;

  int changeRight = 1;
  int? taskCreatedDay;
  List<CompletedTask> completedTasks = [];

  InternshipProvider() {
    loadUsers();
  }

  String get userKey {
    if (currentUser == null) return "guest";
    return currentUser!.username;
  }

  bool get canCreateTask {
    return currentTask == null && taskCreatedDay != currentDay;
  }

  bool get hasStartedInternship {
    return currentDay > 1 || completedTasks.isNotEmpty || currentTask != null;
  }

  bool get isInternshipFinished {
    return currentTask == null && completedTasks.length >= duration;
  }

  bool get canChooseDuration {
    return !hasStartedInternship || isInternshipFinished;
  }

  double get progress {
    if (duration == 0) return 0;
    return currentDay / duration;
  }


  String? get firebaseUid {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  DocumentReference<Map<String, dynamic>>? get firestoreUserDoc {
    final uid = firebaseUid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection("users").doc(uid);
  }

  Map<String, dynamic> cloudData() {
    return {
      "username": currentUser?.username ?? "",
      "email": currentUser?.email ?? FirebaseAuth.instance.currentUser?.email ?? "",
      "selectedField": selectedField,
      "selectedLevel": selectedLevel,
      "duration": duration,
      "currentDay": currentDay,
      "xp": xp,
      "changeRight": changeRight,
      "taskCreatedDay": taskCreatedDay,
      "currentTask": currentTask,
      "taskSource": taskSource,
      "lastAnalysis": lastAnalysis,
      "analysisSource": analysisSource,
      "completedTasks": completedTasks.map((e) => e.toJson()).toList(),
      "updatedAt": FieldValue.serverTimestamp(),
    };
  }

  Future<void> saveDataToFirestore() async {
    final doc = firestoreUserDoc;
    if (doc == null || currentUser == null) return;

    try {
      await doc.set(cloudData(), SetOptions(merge: true));
    } catch (e) {
      debugPrint("Firestore kayıt hatası: $e");
    }
  }

  Future<bool> loadDataFromFirestore() async {
    final doc = firestoreUserDoc;
    if (doc == null) return false;

    try {
      final snapshot = await doc.get();
      if (!snapshot.exists || snapshot.data() == null) return false;

      final data = snapshot.data()!;

      selectedField = data["selectedField"]?.toString() ?? selectedField;
      selectedLevel = data["selectedLevel"]?.toString() ?? selectedLevel;
      duration = data["duration"] is int ? data["duration"] as int : duration;
      currentDay = data["currentDay"] is int ? data["currentDay"] as int : currentDay;
      xp = data["xp"] is int ? data["xp"] as int : xp;
      changeRight = data["changeRight"] is int ? data["changeRight"] as int : changeRight;
      taskCreatedDay = data["taskCreatedDay"] is int ? data["taskCreatedDay"] as int : taskCreatedDay;

      currentTask = data["currentTask"]?.toString();
      taskSource = data["taskSource"]?.toString();
      lastAnalysis = data["lastAnalysis"]?.toString();
      analysisSource = data["analysisSource"]?.toString();

      final rawCompleted = data["completedTasks"];
      if (rawCompleted is List) {
        completedTasks = rawCompleted
            .whereType<Map>()
            .map((e) => CompletedTask.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      return true;
    } catch (e) {
      debugPrint("Firestore okuma hatası: $e");
      return false;
    }
  }

  Future<void> loadUsers() async {
    final prefs = await SharedPreferences.getInstance();

    final usersJson = prefs.getStringList("users") ?? [];

    users = usersJson
        .map((e) => UserAccount.fromJson(jsonDecode(e)))
        .toList();

    final currentUsername = prefs.getString("current_user");

    if (currentUsername != null) {
      try {
        currentUser = users.firstWhere((u) => u.username == currentUsername);
        await loadData();
      } catch (e) {
        currentUser = null;
      }
    }

    notifyListeners();
  }

  Future<void> saveUsers() async {
    final prefs = await SharedPreferences.getInstance();

    final usersJson = users.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList("users", usersJson);

    if (currentUser != null) {
      await prefs.setString("current_user", currentUser!.username);
    } else {
      await prefs.remove("current_user");
    }
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final key = userKey;

    selectedField = prefs.getString("${key}_selectedField") ?? "Backend";
    selectedLevel = prefs.getString("${key}_selectedLevel") ?? "Orta";
    duration = prefs.getInt("${key}_duration") ?? 20;
    currentDay = prefs.getInt("${key}_currentDay") ?? 1;
    xp = prefs.getInt("${key}_xp") ?? 0;
    changeRight = prefs.getInt("${key}_changeRight") ?? 1;
    taskCreatedDay = prefs.getInt("${key}_taskCreatedDay");

    currentTask = prefs.getString("${key}_currentTask");
    taskSource = prefs.getString("${key}_taskSource");
    lastAnalysis = prefs.getString("${key}_lastAnalysis");
    analysisSource = prefs.getString("${key}_analysisSource");

    final completedJson = prefs.getStringList("${key}_completedTasks") ?? [];

    completedTasks = completedJson
        .map((e) => CompletedTask.fromJson(jsonDecode(e)))
        .toList();

    final loadedFromCloud = await loadDataFromFirestore();

    if (loadedFromCloud) {
      await saveDataLocalOnly();
    }

    notifyListeners();
  }

  Future<void> saveDataLocalOnly() async {
    final prefs = await SharedPreferences.getInstance();
    final key = userKey;

    await prefs.setString("${key}_selectedField", selectedField);
    await prefs.setString("${key}_selectedLevel", selectedLevel);
    await prefs.setInt("${key}_duration", duration);
    await prefs.setInt("${key}_currentDay", currentDay);
    await prefs.setInt("${key}_xp", xp);
    await prefs.setInt("${key}_changeRight", changeRight);

    if (taskCreatedDay != null) {
      await prefs.setInt("${key}_taskCreatedDay", taskCreatedDay!);
    } else {
      await prefs.remove("${key}_taskCreatedDay");
    }

    if (currentTask != null) {
      await prefs.setString("${key}_currentTask", currentTask!);
    } else {
      await prefs.remove("${key}_currentTask");
    }

    if (taskSource != null) {
      await prefs.setString("${key}_taskSource", taskSource!);
    } else {
      await prefs.remove("${key}_taskSource");
    }

    if (lastAnalysis != null) {
      await prefs.setString("${key}_lastAnalysis", lastAnalysis!);
    } else {
      await prefs.remove("${key}_lastAnalysis");
    }

    if (analysisSource != null) {
      await prefs.setString("${key}_analysisSource", analysisSource!);
    } else {
      await prefs.remove("${key}_analysisSource");
    }

    final completedJson =
        completedTasks.map((e) => jsonEncode(e.toJson())).toList();

    await prefs.setStringList("${key}_completedTasks", completedJson);
  }

  Future<void> saveData() async {
    await saveDataLocalOnly();
    await saveDataToFirestore();
  }

  Future<bool> registerUser({
    required String username,
    required String email,
    required String password,
  }) async {
    final exists = users.any((u) => u.username == username || u.email == email);

    if (exists) return false;

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await credential.user?.updateDisplayName(username);

      final user = UserAccount(
        username: username,
        email: email,
        password: password,
      );

      users.add(user);
      currentUser = user;

      selectedField = "Backend";
      selectedLevel = "Orta";
      duration = 20;
      currentDay = 1;
      xp = 0;
      changeRight = 1;
      taskCreatedDay = null;
      currentTask = null;
      taskSource = null;
      lastAnalysis = null;
      analysisSource = null;
      completedTasks = [];

      await saveUsers();
      await saveData();

      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint("Firebase kayıt hatası: ${e.code} - ${e.message}");
      return false;
    } catch (e) {
      debugPrint("Kayıt hatası: $e");
      return false;
    }
  }

  Future<bool> loginUser({
    required String username,
    required String password,
  }) async {
    try {
      String emailForLogin = username;

      final localMatches = users.where(
        (u) => u.username == username || u.email == username,
      );

      if (localMatches.isNotEmpty) {
        emailForLogin = localMatches.first.email;
      }

      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailForLogin,
        password: password,
      );

      final firebaseUser = credential.user;

      if (firebaseUser == null || firebaseUser.email == null) {
        return false;
      }

      try {
        currentUser = users.firstWhere(
          (u) => u.email == firebaseUser.email || u.username == username,
        );
      } catch (e) {
        final newUser = UserAccount(
          username: firebaseUser.displayName ?? firebaseUser.email!.split("@").first,
          email: firebaseUser.email!,
          password: password,
        );

        users.add(newUser);
        currentUser = newUser;
      }

      await saveUsers();
      await loadData();

      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint("Firebase giriş hatası: ${e.code} - ${e.message}");
      return false;
    } catch (e) {
      debugPrint("Giriş hatası: $e");
      return false;
    }
  }

  Future<void> logoutUser() async {
    await FirebaseAuth.instance.signOut();

    currentUser = null;
    await saveUsers();
    notifyListeners();
  }

  Future<void> deleteCurrentUser() async {
    if (currentUser == null) return;

    final username = currentUser!.username;

    users.removeWhere((u) => u.username == username);

    final prefs = await SharedPreferences.getInstance();

    await prefs.remove("current_user");
    await prefs.remove("${username}_selectedField");
    await prefs.remove("${username}_selectedLevel");
    await prefs.remove("${username}_duration");
    await prefs.remove("${username}_currentDay");
    await prefs.remove("${username}_xp");
    await prefs.remove("${username}_changeRight");
    await prefs.remove("${username}_taskCreatedDay");
    await prefs.remove("${username}_currentTask");
    await prefs.remove("${username}_taskSource");
    await prefs.remove("${username}_lastAnalysis");
    await prefs.remove("${username}_analysisSource");
    await prefs.remove("${username}_completedTasks");

    final doc = firestoreUserDoc;
    if (doc != null) {
      try {
        await doc.delete();
      } catch (e) {
        debugPrint("Firestore kullanıcı silme hatası: $e");
      }
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      try {
        await firebaseUser.delete();
      } on FirebaseAuthException catch (e) {
        if (e.code == "requires-recent-login") {
          debugPrint("Firebase kullanıcı silme için tekrar giriş gerekli.");
        } else {
          debugPrint("Firebase kullanıcı silme hatası: ${e.code} - ${e.message}");
        }
      } catch (e) {
        debugPrint("Firebase kullanıcı silme hatası: $e");
      }
    }

    currentUser = null;

    await saveUsers();
    notifyListeners();
  }

  bool isUsernameValid(String username) {
    final regex = RegExp(r'^[a-zA-Z0-9_]{3,}$');
    return regex.hasMatch(username);
  }

  bool isPasswordValid(String password) {
    final hasLetter = RegExp(r'[a-zA-Z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    return password.length >= 6 && hasLetter && hasNumber;
  }

  bool isEmailValid(String email) {
    return email.contains("@") && email.contains(".") && email.length >= 5;
  }

  Future<String?> updateAccount({
    required String username,
    required String email,
    required String password,
  }) async {
    if (currentUser == null) return "Aktif kullanıcı bulunamadı.";

    if (!isUsernameValid(username)) {
      return "Kullanıcı adı en az 3 karakter olmalı; sadece harf, sayı ve _ içermeli.";
    }

    if (!isEmailValid(email)) {
      return "Geçerli bir email adresi gir.";
    }

    if (!isPasswordValid(password)) {
      return "Şifre en az 6 karakter, en az 1 harf ve 1 rakam içermeli.";
    }

    final oldUsername = currentUser!.username;
    final oldEmail = currentUser!.email;

    final usernameTaken = users.any(
      (u) => u.username == username && u.username != oldUsername,
    );

    if (usernameTaken) {
      return "Bu kullanıcı adı başka bir hesapta kullanılıyor.";
    }

    final emailTaken = users.any(
      (u) => u.email == email && u.email != oldEmail,
    );

    if (emailTaken) {
      return "Bu email başka bir hesapta kullanılıyor.";
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;

    try {
      if (firebaseUser != null) {
        if (firebaseUser.displayName != username) {
          await firebaseUser.updateDisplayName(username);
        }

        if (firebaseUser.email != email) {
          await firebaseUser.verifyBeforeUpdateEmail(email);
        }

        await firebaseUser.updatePassword(password);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == "requires-recent-login") {
        return "Güvenlik için bilgileri değiştirmeden önce çıkış yapıp tekrar giriş yapmalısın.";
      }
      if (e.code == "email-already-in-use") {
        return "Bu email Firebase üzerinde başka bir hesapta kullanılıyor.";
      }
      if (e.code == "invalid-email") {
        return "Firebase bu email adresini geçerli kabul etmedi.";
      }
      if (e.code == "weak-password") {
        return "Firebase şifreyi zayıf buldu. Daha güçlü bir şifre dene.";
      }
      return "Firebase hesap güncelleme hatası: ${e.message ?? e.code}";
    } catch (e) {
      return "Hesap güncelleme hatası: $e";
    }

    final updatedUser = UserAccount(
      username: username,
      email: email,
      password: password,
    );

    final index = users.indexWhere((u) => u.username == oldUsername);
    if (index != -1) {
      users[index] = updatedUser;
    }

    if (oldUsername != username) {
      final prefs = await SharedPreferences.getInstance();
      final keys = [
        "selectedField",
        "selectedLevel",
        "duration",
        "currentDay",
        "xp",
        "changeRight",
        "taskCreatedDay",
        "currentTask",
        "taskSource",
        "lastAnalysis",
        "analysisSource",
        "completedTasks",
      ];

      for (final keyName in keys) {
        final oldKey = "${oldUsername}_$keyName";
        final newKey = "${username}_$keyName";
        final valueString = prefs.getString(oldKey);
        final valueInt = prefs.getInt(oldKey);
        final valueList = prefs.getStringList(oldKey);

        if (valueString != null) await prefs.setString(newKey, valueString);
        if (valueInt != null) await prefs.setInt(newKey, valueInt);
        if (valueList != null) await prefs.setStringList(newKey, valueList);

        await prefs.remove(oldKey);
      }
    }

    currentUser = updatedUser;
    await saveUsers();
    await saveData();
    notifyListeners();
    return null;
  }

  void updateField(String value) {
    if (currentTask != null || taskCreatedDay == currentDay) return;

    selectedField = value;
    currentTask = null;
    lastAnalysis = null;
    changeRight = 1;
    saveData();
    notifyListeners();
  }

  void updateLevel(String value) {
    if (currentTask != null || taskCreatedDay == currentDay) return;

    selectedLevel = value;
    currentTask = null;
    lastAnalysis = null;
    changeRight = 1;
    saveData();
    notifyListeners();
  }

  void updateDuration(int value) {
    if (!canChooseDuration) return;

    duration = value;

    if (isInternshipFinished) {
      currentDay = 1;
      xp = 0;
      completedTasks = [];
    }

    currentTask = null;
    taskSource = null;
    taskCreatedDay = null;
    lastAnalysis = null;
    analysisSource = null;
    changeRight = 1;
    saveData();
    notifyListeners();
  }

  Future<bool> setTask(String task, String? source) async {
    if (currentTask != null || taskCreatedDay == currentDay) {
      return false;
    }

    currentTask = task;
    taskSource = source;
    taskCreatedDay = currentDay;
    changeRight = 0;
    lastAnalysis = null;
    analysisSource = null;

    await saveData();
    notifyListeners();

    return true;
  }

  void setAnalysis(String analysis, String? source) {
    lastAnalysis = analysis;
    analysisSource = source;
    saveData();
    notifyListeners();
  }


  int get levelNumber {
    final calculated = (xp ~/ 500) + 1;
    return calculated < 1 ? 1 : calculated;
  }

  int get currentLevelXp {
    return xp % 500;
  }

  double get levelProgress {
    return currentLevelXp / 500;
  }

  String get levelTitle {
    if (levelNumber >= 10) return "AI Master";
    if (levelNumber >= 7) return "Senior Intern";
    if (levelNumber >= 4) return "Project Builder";
    return "AI Explorer";
  }

  String get activeBadge {
    if (completedTasks.length >= 10) return "10 Görev Rozeti";
    if (completedTasks.length >= 5) return "5 Günlük Seri";
    if (completedTasks.isNotEmpty) return "İlk Görev";
    return "Başlangıç";
  }

  Future<void> completeCurrentTask() async {
    if (currentTask == null) return;

    completedTasks.add(
      CompletedTask(
        title: currentTask!,
        field: selectedField,
        level: selectedLevel,
        score: "AI",
        analysis: lastAnalysis ?? "Analiz yok",
      ),
    );

    xp += 150;

    if (currentDay < duration) {
      currentDay++;
    }

    currentTask = null;
    taskSource = null;
    taskCreatedDay = null;
    lastAnalysis = null;
    analysisSource = null;
    changeRight = 1;

    await saveData();
    notifyListeners();
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool isLogin = true;

  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  String? message;

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final app = context.read<InternshipProvider>();

    final username = usernameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      setState(() => message = "Kullanıcı adı ve şifre gerekli.");
      return;
    }

    if (!isLogin) {
      if (!app.isUsernameValid(username)) {
        setState(() => message = "Kullanıcı adı en az 3 karakter olmalı; sadece harf, sayı ve _ içermeli.");
        return;
      }
      if (!app.isEmailValid(email)) {
        setState(() => message = "Geçerli bir email gir.");
        return;
      }
      if (!app.isPasswordValid(password)) {
        setState(() => message = "Şifre en az 6 karakter, en az 1 harf ve 1 rakam içermeli.");
        return;
      }
    }

    if (isLogin) {
      final ok = await app.loginUser(
        username: username,
        password: password,
      );

      if (!ok) {
        setState(() => message = "Kullanıcı adı veya şifre hatalı.");
      }
    } else {
      if (email.isEmpty) {
        setState(() => message = "Email gerekli.");
        return;
      }

      final ok = await app.registerUser(
        username: username,
        email: email,
        password: password,
      );

      if (!ok) {
        setState(() => message = "Bu kullanıcı adı zaten var.");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: C.panel,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: C.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.explore_rounded, color: C.cyan, size: 48),
                  const SizedBox(height: 18),
                  Text(
                    isLogin ? "Giriş Yap" : "Kayıt Ol",
                    style: const TextStyle(
                      color: C.text,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "AI destekli sanal staj platformuna devam et.",
                    style: TextStyle(
                      color: C.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 24),
                  AuthInput(
                    controller: usernameController,
                    hint: isLogin ? "Email veya kullanıcı adı" : "Kullanıcı adı",
                    icon: Icons.person_rounded,
                  ),
                  if (!isLogin) ...[
                    const SizedBox(height: 12),
                    AuthInput(
                      controller: emailController,
                      hint: "Email",
                      icon: Icons.email_rounded,
                    ),
                  ],
                  const SizedBox(height: 12),
                  AuthInput(
                    controller: passwordController,
                    hint: "Şifre",
                    icon: Icons.lock_rounded,
                    obscure: true,
                  ),
                  if (!isLogin) ...[
                    const SizedBox(height: 12),
                    const RuleText("Kullanıcı adı: en az 3 karakter; sadece harf, sayı ve _"),
                    const RuleText("Şifre: en az 6 karakter, en az 1 harf ve 1 rakam"),
                  ],
                  if (message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      message!,
                      style: const TextStyle(
                        color: C.red,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  MainButton(
                    text: isLogin ? "Giriş Yap" : "Hesap Oluştur",
                    icon: isLogin
                        ? Icons.login_rounded
                        : Icons.person_add_rounded,
                    onTap: submit,
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        isLogin = !isLogin;
                        message = null;
                      });
                    },
                    child: Center(
                      child: Text(
                        isLogin
                            ? "Hesabın yok mu? Kayıt ol"
                            : "Zaten hesabın var mı? Giriş yap",
                        style: const TextStyle(
                          color: C.cyan,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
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

class AuthInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;

  const AuthInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: C.text),
        decoration: InputDecoration(
          icon: Icon(icon, color: C.muted),
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(color: C.muted),
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  final pages = const [
    HomePage(),
    TaskPage(),
    DeliveryPage(),
    AnalysisPage(),
    ProfilePage(),
  ];

  final nav = const [
    [Icons.home_rounded, "Ana"],
    [Icons.code_rounded, "Görev"],
    [Icons.upload_file_rounded, "Teslim"],
    [Icons.analytics_rounded, "Analiz"],
    [Icons.person_rounded, "Profil"],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(child: pages[index]),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
        decoration: const BoxDecoration(
          color: C.bg,
          border: Border(top: BorderSide(color: C.line)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(nav.length, (i) {
            final selected = index == i;
            return GestureDetector(
              onTap: () => setState(() => index = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color:
                      selected ? C.cyan.withOpacity(.12) : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      nav[i][0] as IconData,
                      color: selected ? C.cyan : C.muted,
                      size: selected ? 24 : 21,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      nav[i][1] as String,
                      style: TextStyle(
                        color: selected ? C.cyan : C.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class ShellPage extends StatelessWidget {
  final String pageTitle;
  final List<Widget> children;

  const ShellPage({
    super.key,
    required this.pageTitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TopBar(),
          const SizedBox(height: 18),
          Text(
            pageTitle,
            style: const TextStyle(
              color: C.text,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -.4,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class TopBar extends StatefulWidget {
  const TopBar({super.key});

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<InternshipProvider>(
      builder: (context, app, _) {
        return Row(
          children: [
            AnimatedBuilder(
              animation: controller,
              builder: (_, child) {
                return Transform.translate(
                  offset: Offset(0, -2 * controller.value),
                  child: child,
                );
              },
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [C.cyan, C.teal],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child:
                    const Icon(Icons.explore_rounded, color: C.bg, size: 27),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Pathfinder AI",
                    style: TextStyle(
                      color: C.text,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    app.currentUser?.username ?? "Kullanıcı",
                    style: const TextStyle(
                      color: C.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            ChipMini("G${app.currentDay}", C.cyan),
          ],
        );
      },
    );
  }
}

class Field {
  final String name;
  final IconData icon;
  final Color color;

  const Field(this.name, this.icon, this.color);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool isLoading = false;
  String? message;

  final fields = const [
    Field("Yapay Zeka", Icons.psychology_alt_rounded, C.violet),
    Field("Siber", Icons.shield_rounded, C.teal),
    Field("Backend", Icons.dns_rounded, C.cyan),
    Field("Mobil", Icons.phone_iphone_rounded, C.amber),
    Field("Veri", Icons.query_stats_rounded, Color(0xFFEC4899)),
    Field("Gömülü", Icons.memory_rounded, Color(0xFF94A3B8)),
  ];

  Future<void> createInternshipRoute() async {
    final app = context.read<InternshipProvider>();

    if (!app.canCreateTask) {
      setState(() {
        message = "Bugünkü 1 görev hakkın kullanıldı.";
      });
      return;
    }

    setState(() {
      isLoading = true;
      message = null;
    });

    try {
      final previous = app.completedTasks.map((e) => e.title).join("\n");

      final response = await http.post(
        Uri.parse("$baseUrl/generate-task"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "field": app.selectedField,
          "level": app.selectedLevel,
          "duration": app.duration,
          "previousTasks": previous,
          "day": app.currentDay,
        }),
      );

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      final ok = await app.setTask(
        data["response"]?.toString() ?? "Görev alınamadı.",
        data["source"]?.toString(),
      );

      if (!ok) {
        setState(() {
          message = "Bugünkü 1 görev hakkın kullanıldı.";
        });
      }
    } catch (e) {
      await app.setTask(
        "Backend bağlantısı kurulamadı. Backend açık mı kontrol et.\n\nHata: $e",
        "error",
      );
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<InternshipProvider>(
      builder: (context, app, _) {
        return ShellPage(
          pageTitle: "Staj Rotası",
          children: [
            currentPlanCard(app),
            const SizedBox(height: 18),
            fieldGrid(app),
            const SizedBox(height: 18),
            segmented(
              items: const ["Başlangıç", "Orta", "İleri"],
              selected: app.selectedLevel,
              onTap: app.updateLevel,
            ),
            const SizedBox(height: 18),
            app.canChooseDuration
                ? durationRow(app)
                : lockedDurationCard(app),
            const SizedBox(height: 22),
            MainButton(
              text: app.currentTask == null
                  ? (isLoading ? "Rota hazırlanıyor..." : "Rotayı Oluştur")
                  : "Bugünkü Görev Alındı",
              icon: isLoading
                  ? Icons.hourglass_top_rounded
                  : Icons.arrow_forward_rounded,
              onTap: isLoading ? () {} : createInternshipRoute,
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(
                message!,
                style: const TextStyle(
                  color: C.amber,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
            if (app.currentTask != null) ...[
              const SizedBox(height: 18),
              HomeTaskPreviewCard(task: app.currentTask!),
            ],
          ],
        );
      },
    );
  }

  Widget currentPlanCard(InternshipProvider app) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              ChipMini(app.selectedField, C.cyan),
              ChipMini(app.selectedLevel, C.violet),
              ChipMini("${app.duration} Gün", C.teal),
              ChipMini("Gün ${app.currentDay}", C.amber),
              ChipMini("${app.xp} XP", C.green),
              ChipMini("Değişim: ${app.changeRight}", C.violet),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: app.progress,
              minHeight: 8,
              backgroundColor: C.card2,
              valueColor: const AlwaysStoppedAnimation<Color>(C.cyan),
            ),
          ),
        ],
      ),
    );
  }

  Widget fieldGrid(InternshipProvider app) {
    return GridView.builder(
      itemCount: fields.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: .95,
      ),
      itemBuilder: (_, i) {
        final f = fields[i];
        final selected = app.selectedField == f.name;
        return GestureDetector(
          onTap: () => app.updateField(f.name),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: selected ? f.color.withOpacity(.16) : C.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? f.color : C.line,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(f.icon, color: f.color, size: 29),
                const SizedBox(height: 9),
                Text(
                  f.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? C.text : C.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget segmented({
    required List<String> items,
    required String selected,
    required ValueChanged<String> onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: Row(
        children: items.map((item) {
          final active = selected == item;
          return Expanded(
            child: GestureDetector(
              onTap: () => onTap(item),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  color: active ? C.cyan : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    item,
                    style: TextStyle(
                      color: active ? C.bg : C.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget lockedDurationCard(InternshipProvider app) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: C.line),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: C.amber.withOpacity(.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.lock_clock_rounded, color: C.amber),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Staj süresi kilitli",
                  style: TextStyle(
                    color: C.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${app.duration} günlük rota tamamlanmadan süre tekrar seçilmez.",
                  style: const TextStyle(
                    color: C.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget durationRow(InternshipProvider app) {
    return Row(
      children: [20, 30].map((d) {
        final selected = app.duration == d;
        return Expanded(
          child: GestureDetector(
            onTap: () => app.updateDuration(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: selected ? C.violet.withOpacity(.18) : C.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: selected ? C.violet : C.line),
              ),
              child: Center(
                child: Text(
                  "$d Gün",
                  style: const TextStyle(
                    color: C.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}


class TaskPage extends StatefulWidget {
  const TaskPage({super.key});

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  final TextEditingController codeController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController mentorController = TextEditingController();

  XFile? selectedImage;
  bool isAnalyzing = false;
  bool analysisReady = false;
  bool isMentorLoading = false;

  final List<Map<String, String>> mentorMessages = [
    {
      "role": "bot",
      "text": "Merhaba 👋 Ben CENG AI. Nasıl yardımcı olabilirim?"
    },
  ];

  String clean(String value) {
    return value
        .replaceAll("**", "")
        .replaceAll("*", "")
        .replaceAll("\\n", "\n")
        .trim();
  }

  String getSection(String text, String key) {
    final cleaned = clean(text);
    final labels = [
      "Başlık:",
      "Açıklama:",
      "Teknolojiler:",
      "Teslim:",
      "Zorluk:"
    ];

    final startIndex = cleaned.indexOf(key);
    if (startIndex == -1) return "";

    final contentStart = startIndex + key.length;
    int contentEnd = cleaned.length;

    for (final label in labels) {
      if (label == key) continue;

      final nextIndex = cleaned.indexOf(label, contentStart);
      if (nextIndex != -1 && nextIndex < contentEnd) {
        contentEnd = nextIndex;
      }
    }

    return cleaned.substring(contentStart, contentEnd).trim();
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();

    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() {
        selectedImage = image;
      });
    }
  }

  Future<void> analyzeSubmission() async {
    final app = context.read<InternshipProvider>();

    if (codeController.text.trim().isEmpty &&
        descriptionController.text.trim().isEmpty &&
        selectedImage == null) {
      app.setAnalysis("Kod, açıklama veya görsel eklemelisin.", "warning");
      return;
    }

    setState(() {
      isAnalyzing = true;
      analysisReady = false;
    });

    try {
      final request = http.MultipartRequest(
        "POST",
        Uri.parse("$baseUrl/analyze-submission"),
      );

      request.fields["task"] = app.currentTask ?? "Genel yazılım görevi";
      request.fields["description"] = descriptionController.text;
      request.fields["code"] = codeController.text;

      if (selectedImage != null) {
        final bytes = await selectedImage!.readAsBytes();

        request.files.add(
          http.MultipartFile.fromBytes(
            "image",
            bytes,
            filename: selectedImage!.name,
            contentType: MediaType("image", "png"),
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      app.setAnalysis(
        data["analysis"]?.toString() ?? "Analiz alınamadı.",
        data["source"]?.toString(),
      );

      setState(() {
        analysisReady = true;
      });
    } catch (e) {
      app.setAnalysis(
        "Teslim analizi yapılamadı. Backend açık mı kontrol et.\n\nHata: $e",
        "error",
      );
    }

    setState(() => isAnalyzing = false);
  }


Future<void> sendMentorMessage(String message) async {
  final app = context.read<InternshipProvider>();
  final text = message.trim();

  if (text.isEmpty || isMentorLoading) return;

  setState(() {
    mentorMessages.add({
      "role": "user",
      "text": text,
    });
    isMentorLoading = true;
  });

  mentorController.clear();

  try {
    final history = app.completedTasks
        .map((e) => "${e.title}\nAnaliz: ${e.analysis}")
        .join("\n\n");

    final response = await http.post(
      Uri.parse("$baseUrl/mentor-chat"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "message": text,
        "field": app.selectedField,
        "level": app.selectedLevel,
        "day": app.currentDay,
        "currentTask": app.currentTask ?? "",
        "lastAnalysis": app.lastAnalysis ?? "",
        "history": history,
      }),
    );

    final data = jsonDecode(utf8.decode(response.bodyBytes));

    setState(() {
      mentorMessages.add({
        "role": "bot",
        "text": data["response"]?.toString() ??
            "CENG AI şu an cevap veremedi. Backend bağlantısını kontrol et.",
      });
    });
  } catch (e) {
    setState(() {
      mentorMessages.add({
        "role": "bot",
        "text":
            "Backend bağlantısı kurulamadı. Backend açık mı kontrol et.\n\nHata: $e",
      });
    });
  }

  setState(() {
    isMentorLoading = false;
  });
}

@override
void dispose() {
  codeController.dispose();
  descriptionController.dispose();
  mentorController.dispose();
  super.dispose();
}

  @override
  Widget build(BuildContext context) {
    return Consumer<InternshipProvider>(
      builder: (context, app, _) {
        final rawTask = app.currentTask ?? "Henüz görev oluşturulmadı.";

        final title = getSection(rawTask, "Başlık:");
        final description = getSection(rawTask, "Açıklama:");
        final technologies = getSection(rawTask, "Teknolojiler:");
        final delivery = getSection(rawTask, "Teslim:");
        final difficulty = getSection(rawTask, "Zorluk:");

      return ShellPage(
  pageTitle: "Görev Merkezi",
  children: [
    NovaMentorChatCard(
      controller: mentorController,
      messages: mentorMessages,
      isLoading: isMentorLoading,
      onSend: sendMentorMessage,
    ),

    const SizedBox(height: 18),

    Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            C.panel,
            C.cyan.withOpacity(.10),
            C.violet.withOpacity(.08),
          ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: C.cyan.withOpacity(.45)),
                boxShadow: [
                  BoxShadow(
                    color: C.cyan.withOpacity(.10),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChipMini("Gün ${app.currentDay}", C.cyan),
                      ChipMini(app.selectedField, C.violet),
                      ChipMini(app.selectedLevel, C.teal),
                      if (difficulty.isNotEmpty) ChipMini(difficulty, C.amber),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title.isEmpty ? clean(rawTask) : title,
                    style: const TextStyle(
                      color: C.text,
                      fontSize: 24,
                      height: 1.25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      description,
                      style: const TextStyle(
                        color: C.muted,
                        fontSize: 14,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (technologies.isNotEmpty)
                    TaskInfoRow(
                      icon: Icons.memory_rounded,
                      title: "Teknolojiler",
                      value: technologies,
                      color: C.teal,
                    ),
                  if (delivery.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    TaskInfoRow(
                      icon: Icons.upload_file_rounded,
                      title: "Teslim Beklentisi",
                      value: delivery,
                      color: C.amber,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: C.card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: C.line),
              ),
              child: const Row(
                children: [
                  Icon(Icons.upload_file_rounded, color: C.cyan),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Teslim işlemleri için alt menüden Teslim sekmesine geç.",
                      style: TextStyle(
                        color: C.text,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class DeliveryPage extends StatefulWidget {
  const DeliveryPage({super.key});

  @override
  State<DeliveryPage> createState() => _DeliveryPageState();
}

class _DeliveryPageState extends State<DeliveryPage> {
  final TextEditingController codeController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  XFile? selectedImage;
  bool isAnalyzing = false;
  bool analysisReady = false;

  Future<void> pickImage() async {
    final picker = ImagePicker();

    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() {
        selectedImage = image;
      });
    }
  }

  Future<void> analyzeSubmission() async {
    final app = context.read<InternshipProvider>();

    if (codeController.text.trim().isEmpty &&
        descriptionController.text.trim().isEmpty &&
        selectedImage == null) {
      app.setAnalysis("Kod, açıklama veya görsel eklemelisin.", "warning");
      return;
    }

    setState(() {
      isAnalyzing = true;
      analysisReady = false;
    });

    try {
      final request = http.MultipartRequest(
        "POST",
        Uri.parse("$baseUrl/analyze-submission"),
      );

      request.fields["task"] = app.currentTask ?? "Genel yazılım görevi";
      request.fields["description"] = descriptionController.text;
      request.fields["code"] = codeController.text;

      if (selectedImage != null) {
        final bytes = await selectedImage!.readAsBytes();

        request.files.add(
          http.MultipartFile.fromBytes(
            "image",
            bytes,
            filename: selectedImage!.name,
            contentType: MediaType("image", "png"),
          ),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      app.setAnalysis(
        data["analysis"]?.toString() ?? "Analiz alınamadı.",
        data["source"]?.toString(),
      );

      setState(() {
        analysisReady = true;
      });
    } catch (e) {
      app.setAnalysis(
        "Teslim analizi yapılamadı. Backend açık mı kontrol et.\n\nHata: $e",
        "error",
      );
    }

    setState(() => isAnalyzing = false);
  }

  @override
  void dispose() {
    codeController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<InternshipProvider>(
      builder: (context, app, _) {
        return ShellPage(
          pageTitle: "Teslim Merkezi",
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    C.panel,
                    C.cyan.withOpacity(.10),
                    C.violet.withOpacity(.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: C.cyan.withOpacity(.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChipMini("Gün ${app.currentDay}", C.cyan),
                      ChipMini(app.selectedField, C.violet),
                      ChipMini(app.selectedLevel, C.teal),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Görev Teslimi",
                    style: TextStyle(
                      color: C.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    app.currentTask == null
                        ? "Henüz görev oluşturulmadı. Önce Ana sayfadan rota/görev oluştur."
                        : "Kodunu, kısa açıklamanı veya devre/ekran görüntünü yükle.",
                    style: const TextStyle(
                      color: C.muted,
                      fontSize: 13,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: C.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: C.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Teslim Paneli",
                    style: TextStyle(
                      color: C.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Açıklama, kod veya görsel ekleyerek AI değerlendirmesi al.",
                    style: TextStyle(
                      color: C.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Container(
                    height: 105,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: C.bg.withOpacity(.35),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: C.line),
                    ),
                    child: TextField(
                      controller: descriptionController,
                      maxLines: null,
                      expands: true,
                      style: const TextStyle(color: C.text, fontSize: 13),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: "Teslim açıklaması yaz...",
                        hintStyle: TextStyle(color: C.muted),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    height: 170,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: C.bg.withOpacity(.35),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: C.line),
                    ),
                    child: TextField(
                      controller: codeController,
                      maxLines: null,
                      expands: true,
                      style: const TextStyle(color: C.text, fontSize: 13),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: "Kodunu buraya yapıştır...",
                        hintStyle: TextStyle(color: C.muted),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  MainButton(
                    text: selectedImage == null
                        ? "Fotoğraf / Şema Yükle"
                        : "Görsel Seçildi: ${selectedImage!.name}",
                    icon: Icons.image_rounded,
                    onTap: pickImage,
                  ),

                  const SizedBox(height: 12),

                  MainButton(
                    text: isAnalyzing
                        ? "Teslim analiz ediliyor..."
                        : "Teslimi Değerlendir",
                    icon: isAnalyzing
                        ? Icons.hourglass_top_rounded
                        : Icons.check_rounded,
                    onTap: isAnalyzing ? () {} : analyzeSubmission,
                  ),
                ],
              ),
            ),

            if (analysisReady || app.lastAnalysis != null) ...[
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: C.green.withOpacity(.10),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: C.green.withOpacity(.45)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.analytics_rounded, color: C.green),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "Analiz hazır. Detaylı sonucu Analiz sekmesinden görüntüleyebilirsin.",
                        style: TextStyle(
                          color: C.text,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              MainButton(
                text: "Görevi Tamamla",
                icon: Icons.done_all_rounded,
                onTap: () async {
                  await app.completeCurrentTask();
                  codeController.clear();
                  descriptionController.clear();
                  setState(() {
                    selectedImage = null;
                    analysisReady = false;
                  });
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class AnalysisPage extends StatelessWidget {
  const AnalysisPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<InternshipProvider>(
      builder: (context, app, _) {
        return ShellPage(
          pageTitle: "Analiz Merkezi",
          children: [
            GamifiedProgressPanel(app: app),
            const SizedBox(height: 16),
            Row(
              children: [
                StatBox(value: "${app.currentDay}/${app.duration}", label: "Gün", icon: Icons.calendar_month_rounded, color: C.cyan),
                const SizedBox(width: 10),
                StatBox(value: "${app.completedTasks.length}", label: "Görev", icon: Icons.task_alt_rounded, color: C.green),
                const SizedBox(width: 10),
                StatBox(value: "${app.changeRight}", label: "Hak", icon: Icons.change_circle_rounded, color: C.amber),
              ],
            ),
            const SizedBox(height: 16),
            AchievementStrip(app: app),
            const SizedBox(height: 16),
            if (app.lastAnalysis != null)
              AnalysisResultCard(
                text: app.lastAnalysis!,
                source: app.analysisSource,
              )
            else
              const EmptyBox(
                title: "Henüz analiz yok",
                subtitle: "Görev sekmesinden teslimi değerlendirince rapor burada kartlara ayrılmış şekilde görünecek.",
              ),
          ],
        );
      },
    );
  }
}

class GamifiedProgressPanel extends StatefulWidget {
  final InternshipProvider app;

  const GamifiedProgressPanel({
    super.key,
    required this.app,
  });

  @override
  State<GamifiedProgressPanel> createState() => _GamifiedProgressPanelState();
}

class _GamifiedProgressPanelState extends State<GamifiedProgressPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                C.panel,
                C.cyan.withOpacity(.10 + controller.value * .05),
                C.violet.withOpacity(.10 + controller.value * .05),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: C.cyan.withOpacity(.35 + controller.value * .22)),
            boxShadow: [
              BoxShadow(
                color: C.cyan.withOpacity(.10 + controller.value * .08),
                blurRadius: 24 + controller.value * 14,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: child,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: C.amber.withOpacity(.16),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: C.amber.withOpacity(.38)),
                ),
                child: const Icon(Icons.workspace_premium_rounded, color: C.amber, size: 34),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Seviye ${app.levelNumber} · ${app.levelTitle}",
                      style: const TextStyle(
                        color: C.text,
                        fontSize: 20,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "${app.currentLevelXp} / 500 XP · Rozet: ${app.activeBadge}",
                      style: const TextStyle(
                        color: C.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              ChipMini("${app.xp} XP", C.green),
            ],
          ),
          const SizedBox(height: 18),
          AnimatedProgressBar(value: app.levelProgress, color: C.green),
          const SizedBox(height: 12),
          AnimatedProgressBar(value: app.progress, color: C.cyan),
          const SizedBox(height: 8),
          Text(
            "Staj ilerlemesi: %${(app.progress * 100).round()}",
            style: const TextStyle(
              color: C.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedProgressBar extends StatelessWidget {
  final double value;
  final Color color;

  const AnimatedProgressBar({
    super.key,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, _) {
          return LinearProgressIndicator(
            value: animatedValue,
            minHeight: 10,
            backgroundColor: C.bg.withOpacity(.45),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          );
        },
      ),
    );
  }
}

class AchievementStrip extends StatelessWidget {
  final InternshipProvider app;

  const AchievementStrip({
    super.key,
    required this.app,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: RewardBadge(icon: Icons.local_fire_department_rounded, title: "Seri", value: "${app.completedTasks.length} gün", color: C.amber)),
        const SizedBox(width: 10),
        Expanded(child: RewardBadge(icon: Icons.emoji_events_rounded, title: "Rozet", value: app.activeBadge, color: C.violet)),
      ],
    );
  }
}

class RewardBadge extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const RewardBadge({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .96, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withOpacity(.34)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withOpacity(.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.text, fontSize: 12, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<InternshipProvider>(
      builder: (context, app, _) {
        return ShellPage(
          pageTitle: "Geçmiş",
          children: app.completedTasks.isEmpty
              ? [
                  const EmptyBox(
                    title: "Henüz geçmiş yok",
                    subtitle: "Görev tamamlayınca burada görünecek.",
                  )
                ]
              : app.completedTasks.reversed.map((task) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: HistoryTile(
                      day: task.field,
                      title: task.title.length > 40
                          ? "${task.title.substring(0, 40)}..."
                          : task.title,
                      score: task.score,
                    ),
                  );
                }).toList(),
        );
      },
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController usernameController;
  late final TextEditingController emailController;
  late final TextEditingController passwordController;

  String? message;
  bool success = false;
  bool isEditing = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<InternshipProvider>();
    usernameController = TextEditingController(text: app.currentUser?.username ?? "");
    emailController = TextEditingController(text: app.currentUser?.email ?? "");
    passwordController = TextEditingController(text: app.currentUser?.password ?? "");
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void refreshControllers(InternshipProvider app) {
    usernameController.text = app.currentUser?.username ?? "";
    emailController.text = app.currentUser?.email ?? "";
    passwordController.text = app.currentUser?.password ?? "";
  }

  Future<void> saveProfile() async {
    final app = context.read<InternshipProvider>();

    final error = await app.updateAccount(
      username: usernameController.text.trim(),
      email: emailController.text.trim(),
      password: passwordController.text.trim(),
    );

    setState(() {
      success = error == null;
      message = error ?? "Hesap bilgileri güncellendi.";
      if (error == null) {
        isEditing = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<InternshipProvider>(
      builder: (context, app, _) {
        final firstLetter = (app.currentUser?.username ?? "U").substring(0, 1).toUpperCase();

        return ShellPage(
          pageTitle: "Profil",
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [C.panel, C.violet.withOpacity(.12), C.cyan.withOpacity(.08)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: C.violet.withOpacity(.35)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: C.violet.withOpacity(.18),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: C.violet.withOpacity(.35)),
                    ),
                    child: Center(
                      child: Text(
                        firstLetter,
                        style: const TextStyle(
                          color: C.text,
                          fontWeight: FontWeight.w900,
                          fontSize: 24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.currentUser?.username ?? "Kullanıcı",
                          style: const TextStyle(
                            color: C.text,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          app.currentUser?.email ?? "",
                          style: const TextStyle(
                            color: C.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                StatBox(value: "${app.xp}", label: "XP"),
                const SizedBox(width: 10),
                StatBox(value: "${app.currentDay}/${app.duration}", label: "Gün"),
                const SizedBox(width: 10),
                StatBox(value: "${app.completedTasks.length}", label: "Görev"),
              ],
            ),

            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: C.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: C.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Kullanıcı İşlemleri",
                    style: TextStyle(
                      color: C.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "Hesap bilgilerini yalnızca düzenlemek istediğinde açabilirsin.",
                    style: TextStyle(
                      color: C.muted,
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (!isEditing) ...[
                    MainButton(
                      text: "Hesap Bilgilerini Düzenle",
                      icon: Icons.manage_accounts_rounded,
                      onTap: () {
                        refreshControllers(app);
                        setState(() {
                          isEditing = true;
                          message = null;
                          success = false;
                        });
                      },
                    ),
                  ] else ...[
                    AccountInput(
                      controller: usernameController,
                      hint: "Kullanıcı adı",
                      icon: Icons.person_rounded,
                    ),
                    const SizedBox(height: 10),
                    AccountInput(
                      controller: emailController,
                      hint: "Email",
                      icon: Icons.email_rounded,
                    ),
                    const SizedBox(height: 10),
                    AccountInput(
                      controller: passwordController,
                      hint: "Yeni şifre",
                      icon: Icons.lock_rounded,
                      obscure: true,
                    ),
                    const SizedBox(height: 14),
                    const RuleText("Kullanıcı adı: en az 3 karakter; sadece harf, sayı ve _"),
                    const RuleText("Şifre: en az 6 karakter, en az 1 harf ve 1 rakam"),
                    if (message != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        message!,
                        style: TextStyle(
                          color: success ? C.green : C.red,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    MainButton(
                      text: "Bilgileri Güncelle",
                      icon: Icons.save_rounded,
                      onTap: saveProfile,
                    ),
                    const SizedBox(height: 10),
                    DangerButton(
                      text: "Vazgeç",
                      icon: Icons.close_rounded,
                      onTap: () {
                        refreshControllers(app);
                        setState(() {
                          isEditing = false;
                          message = null;
                          success = false;
                        });
                      },
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),
            AnalysisTile(
              icon: Icons.category_rounded,
              title: "Aktif Alan",
              value: app.selectedField,
              color: C.cyan,
            ),
            const SizedBox(height: 10),
            AnalysisTile(
              icon: Icons.workspace_premium_rounded,
              title: "Aktif Seviye",
              value: app.selectedLevel,
              color: C.violet,
            ),
            const SizedBox(height: 18),
            MainButton(
              text: "Çıkış Yap",
              icon: Icons.logout_rounded,
              onTap: () async {
                await app.logoutUser();
              },
            ),
            const SizedBox(height: 10),
            DangerButton(
              text: "Hesabı Sil",
              icon: Icons.delete_rounded,
              onTap: () async {
                await app.deleteCurrentUser();
              },
            ),
          ],
        );
      },
    );
  }
}
class GeneratedTaskCard extends StatefulWidget {
  final String text;
  final String? source;

  const GeneratedTaskCard({
    super.key,
    required this.text,
    required this.source,
  });

  @override
  State<GeneratedTaskCard> createState() => _GeneratedTaskCardState();
}

class _GeneratedTaskCardState extends State<GeneratedTaskCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  String clean(String value) {
    return value
        .replaceAll("**", "")
        .replaceAll("*", "")
        .replaceAll("\\n", "\n")
        .trim();
  }

  String getSection(String key) {
    final cleaned = clean(widget.text);
    final labels = [
      "Başlık:",
      "Açıklama:",
      "Teknolojiler:",
      "Teslim:",
      "Zorluk:"
    ];

    final startIndex = cleaned.indexOf(key);
    if (startIndex == -1) return "";

    final contentStart = startIndex + key.length;
    int contentEnd = cleaned.length;

    for (final label in labels) {
      if (label == key) continue;

      final nextIndex = cleaned.indexOf(label, contentStart);
      if (nextIndex != -1 && nextIndex < contentEnd) {
        contentEnd = nextIndex;
      }
    }

    return cleaned.substring(contentStart, contentEnd).trim();
  }

  @override
  Widget build(BuildContext context) {
    final isGemini = widget.source == "gemini";

    final title = getSection("Başlık:");
    final description = getSection("Açıklama:");
    final technologies = getSection("Teknolojiler:");
    final delivery = getSection("Teslim:");
    final difficulty = getSection("Zorluk:");

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                C.card,
                C.cyan.withOpacity(.10 + controller.value * .05),
                C.violet.withOpacity(.08 + controller.value * .04),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isGemini
                  ? C.cyan.withOpacity(.55 + controller.value * .25)
                  : C.amber.withOpacity(.65),
            ),
            boxShadow: [
              BoxShadow(
                color: C.cyan.withOpacity(.10 + controller.value * .08),
                blurRadius: 24 + controller.value * 12,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: child,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              ChipMini("GÖREV HAZIR", C.green),
              ChipMini(
                isGemini ? "DİNAMİK AI" : "YEDEK",
                isGemini ? C.cyan : C.amber,
              ),
              if (difficulty.isNotEmpty) ChipMini(difficulty, C.violet),
            ],
          ),
          const SizedBox(height: 18),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: C.cyan.withOpacity(.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: C.cyan,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title.isEmpty ? "AI Görevi" : title,
                  style: const TextStyle(
                    color: C.text,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),

          if (description.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              description,
              style: const TextStyle(
                color: C.muted,
                fontSize: 14,
                height: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],

          const SizedBox(height: 16),

          if (technologies.isNotEmpty)
            TaskInfoRow(
              icon: Icons.memory_rounded,
              title: "Teknolojiler",
              value: technologies,
              color: C.teal,
            ),

          if (delivery.isNotEmpty) ...[
            const SizedBox(height: 10),
            TaskInfoRow(
              icon: Icons.upload_file_rounded,
              title: "Teslim Beklentisi",
              value: delivery,
              color: C.amber,
            ),
          ],
        ],
      ),
    );
  }
}
class TaskInfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const TaskInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.bg.withOpacity(.38),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    color: C.text,
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HomeTaskPreviewCard extends StatelessWidget {
  final String task;

  const HomeTaskPreviewCard({
    super.key,
    required this.task,
  });

  String clean(String value) {
    return value.replaceAll("**", "").replaceAll("*", "").replaceAll("\\n", "\n").trim();
  }

  String getTitle() {
    final cleaned = clean(task);
    final start = cleaned.indexOf("Başlık:");
    if (start == -1) return cleaned.split("\n").where((e) => e.trim().isNotEmpty).first;
    final after = cleaned.substring(start + "Başlık:".length).trim();
    final endLabels = ["Açıklama:", "Teknolojiler:", "Teslim:", "Zorluk:"];
    int end = after.length;
    for (final label in endLabels) {
      final i = after.indexOf(label);
      if (i != -1 && i < end) end = i;
    }
    return after.substring(0, end).trim();
  }

  @override
  Widget build(BuildContext context) {
    final title = getTitle();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: C.line),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: C.green.withOpacity(.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.check_circle_rounded, color: C.green, size: 30),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Bugünkü görev hazır",
                  style: TextStyle(
                    color: C.green,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title.isEmpty ? "Görev detayını Görev sekmesinde görüntüle." : title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: C.text,
                    fontSize: 16,
                    height: 1.35,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  "Detay ve teslim için Görev sekmesine geç.",
                  style: TextStyle(
                    color: C.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(Icons.arrow_forward_ios_rounded, color: C.muted, size: 18),
        ],
      ),
    );
  }
}

class AccountInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;

  const AccountInput({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: C.bg.withOpacity(.35),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: C.text),
        decoration: InputDecoration(
          icon: Icon(icon, color: C.muted),
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(color: C.muted),
        ),
      ),
    );
  }
}

class RuleText extends StatelessWidget {
  final String text;
  const RuleText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.verified_rounded, color: C.teal, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: C.muted,
                fontSize: 11,
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AnalysisResultCard extends StatelessWidget {
  final String text;
  final String? source;

  const AnalysisResultCard({
    super.key,
    required this.text,
    required this.source,
  });

  String clean(String value) {
    return value
        .replaceAll("**", "")
        .replaceAll("*", "")
        .replaceAll("\\n", "\n")
        .trim();
  }

  String getSection(String key) {
    final cleaned = clean(text);
    final labels = ["Puan:", "Güçlü Yönler:", "Eksikler:", "Görsel/Şema Yorumu:", "Öneriler:", "Hata:"];
    final startIndex = cleaned.indexOf(key);
    if (startIndex == -1) return "";
    final contentStart = startIndex + key.length;
    int contentEnd = cleaned.length;

    for (final label in labels) {
      if (label == key) continue;
      final nextIndex = cleaned.indexOf(label, contentStart);
      if (nextIndex != -1 && nextIndex < contentEnd) {
        contentEnd = nextIndex;
      }
    }

    return cleaned.substring(contentStart, contentEnd).trim();
  }

  int extractScore() {
    final scoreText = getSection("Puan:");
    final match = RegExp(r'(\d{1,3})').firstMatch(scoreText);
    if (match == null) return 0;
    final value = int.tryParse(match.group(1) ?? "0") ?? 0;
    return value.clamp(0, 100);
  }

  @override
  Widget build(BuildContext context) {
    final isGemini = source == "gemini";
    final score = extractScore();
    final strong = getSection("Güçlü Yönler:");
    final missing = getSection("Eksikler:");
    final visual = getSection("Görsel/Şema Yorumu:");
    final suggestions = getSection("Öneriler:");
    final fallback = clean(text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [C.card, C.green.withOpacity(.10), C.cyan.withOpacity(.07)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: isGemini ? C.green.withOpacity(.48) : C.amber.withOpacity(.48)),
            boxShadow: [
              BoxShadow(
                color: C.green.withOpacity(.08),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              ScoreRing(score: score),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        ChipMini("AI RAPOR", C.green),
                        ChipMini(isGemini ? "DİNAMİK" : "YEDEK", isGemini ? C.cyan : C.amber),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Mentor Değerlendirmesi",
                      style: TextStyle(
                        color: C.text,
                        fontSize: 20,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      "Teslimin teknik kalite, eksik ve öneri bazında ayrıştırıldı.",
                      style: TextStyle(color: C.muted, fontSize: 12, fontWeight: FontWeight.w700, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (strong.isNotEmpty)
          ReportSectionCard(icon: Icons.thumb_up_alt_rounded, title: "Güçlü Yönler", value: strong, color: C.green),
        if (missing.isNotEmpty) ...[
          const SizedBox(height: 10),
          ReportSectionCard(icon: Icons.warning_amber_rounded, title: "Eksikler", value: missing, color: C.amber),
        ],
        if (visual.isNotEmpty) ...[
          const SizedBox(height: 10),
          ReportSectionCard(icon: Icons.image_search_rounded, title: "Görsel / Şema Yorumu", value: visual, color: C.cyan),
        ],
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 10),
          ReportSectionCard(icon: Icons.tips_and_updates_rounded, title: "Öneriler", value: suggestions, color: C.violet),
        ],
        if (strong.isEmpty && missing.isEmpty && visual.isEmpty && suggestions.isEmpty) ...[
          ReportSectionCard(icon: Icons.article_rounded, title: "Analiz", value: fallback, color: C.cyan),
        ],
      ],
    );
  }
}

class ScoreRing extends StatelessWidget {
  final int score;

  const ScoreRing({
    super.key,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: score / 100),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeOutBack,
      builder: (context, value, _) {
        return SizedBox(
          width: 76,
          height: 76,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: CircularProgressIndicator(
                  value: value.clamp(0, 1),
                  strokeWidth: 8,
                  backgroundColor: C.bg.withOpacity(.55),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    score >= 80 ? C.green : score >= 60 ? C.amber : C.red,
                  ),
                ),
              ),
              Text(
                score == 0 ? "AI" : "$score",
                style: const TextStyle(
                  color: C.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ReportSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const ReportSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, opacity, child) {
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - opacity)),
            child: child,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withOpacity(.34)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 23),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(
                      color: C.text,
                      fontSize: 13,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyBox extends StatelessWidget {
  final String title;
  final String subtitle;

  const EmptyBox({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: C.line),
      ),
      child: Column(
        children: [
          const Icon(Icons.inbox_rounded, color: C.muted, size: 36),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(color: C.text, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(color: C.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class SmallTitle extends StatelessWidget {
  final String text;
  const SmallTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class ChipMini extends StatelessWidget {
  final String text;
  final Color color;
  const ChipMini(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.13),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withOpacity(.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class MainButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback onTap;

  const MainButton({
    super.key,
    required this.text,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: C.cyan,
          foregroundColor: C.bg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}

class DangerButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback onTap;

  const DangerButton({
    super.key,
    required this.text,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: C.red.withOpacity(.16),
          foregroundColor: C.red,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
class CompactTaskCard extends StatelessWidget {
  final String day;
  final String title;
  final String field;
  final String level;

  const CompactTaskCard({
    super.key,
    required this.day,
    required this.title,
    required this.field,
    required this.level,
  });

  String clean(String value) {
    return value
        .replaceAll("**", "")
        .replaceAll("*", "")
        .replaceAll("\\n", "\n")
        .trim();
  }

  String getSection(String key) {
    final cleaned = clean(title);
    final labels = [
      "Başlık:",
      "Açıklama:",
      "Teknolojiler:",
      "Teslim:",
      "Zorluk:"
    ];

    final startIndex = cleaned.indexOf(key);
    if (startIndex == -1) return "";

    final contentStart = startIndex + key.length;
    int contentEnd = cleaned.length;

    for (final label in labels) {
      if (label == key) continue;

      final nextIndex = cleaned.indexOf(label, contentStart);
      if (nextIndex != -1 && nextIndex < contentEnd) {
        contentEnd = nextIndex;
      }
    }

    return cleaned.substring(contentStart, contentEnd).trim();
  }

  @override
  Widget build(BuildContext context) {
    final taskTitle = getSection("Başlık:");
    final description = getSection("Açıklama:");
    final technologies = getSection("Teknolojiler:");

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            C.panel,
            C.cyan.withOpacity(.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: C.cyan.withOpacity(.35)),
        boxShadow: [
          BoxShadow(
            color: C.cyan.withOpacity(.08),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              ChipMini(day, C.cyan),
              ChipMini(field, C.violet),
              ChipMini(level, C.teal),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: C.cyan.withOpacity(.15),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.task_alt_rounded,
                  color: C.cyan,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  taskTitle.isEmpty ? clean(title) : taskTitle,
                  style: const TextStyle(
                    color: C.text,
                    fontSize: 19,
                    height: 1.3,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),

          if (description.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              description,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: C.muted,
                fontSize: 13,
                height: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],

          if (technologies.isNotEmpty) ...[
            const SizedBox(height: 14),
            TaskInfoRow(
              icon: Icons.memory_rounded,
              title: "Kullanılacak Teknolojiler",
              value: technologies,
              color: C.teal,
            ),
          ],
        ],
      ),
    );
  }
}

class Requirement extends StatelessWidget {
  final String text;
  const Requirement(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.line),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: C.green, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: C.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatBox extends StatelessWidget {
  final String value;
  final String label;
  final IconData? icon;
  final Color? color;

  const StatBox({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final usedColor = color ?? C.cyan;

    return Expanded(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: .96, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) {
          return Transform.scale(scale: scale, child: child);
        },
        child: Container(
          height: 98,
          decoration: BoxDecoration(
            color: C.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: usedColor.withOpacity(.30)),
            boxShadow: [
              BoxShadow(
                color: usedColor.withOpacity(.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: usedColor, size: 22),
                const SizedBox(height: 5),
              ],
              Text(
                value,
                style: TextStyle(
                  color: usedColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  color: C.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AnalysisTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const AnalysisTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: C.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: C.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HistoryTile extends StatelessWidget {
  final String day;
  final String title;
  final String score;

  const HistoryTile({
    super.key,
    required this.day,
    required this.title,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: Row(
        children: [
          ChipMini(day, C.cyan),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: C.text,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Text(
            score,
            style: const TextStyle(
              color: C.muted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class NovaMentorChatCard extends StatefulWidget {
  final TextEditingController controller;
  final List<Map<String, String>> messages;
  final bool isLoading;
  final Future<void> Function(String message) onSend;

  const NovaMentorChatCard({
    super.key,
    required this.controller,
    required this.messages,
    required this.isLoading,
    required this.onSend,
  });

  @override
  State<NovaMentorChatCard> createState() => _NovaMentorChatCardState();
}

class _NovaMentorChatCardState extends State<NovaMentorChatCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController floatController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  final quickQuestions = const [
    "Görevimde yardım et",
    "Takıldığım hatayı çöz",
    "Kurulum problemi",
    "Teknoloji öner",
    "Kariyer tavsiyesi",
    "Mini challenge",
    "Serbest soru sorma",
  ];

  @override
  void dispose() {
    floatController.dispose();
    super.dispose();
  }

  String cleanMentorText(String value) {
    return value
        .replaceAll("Nova AI", "CENG AI")
        .replaceAll("Nova", "CENG AI")
        .replaceAll("###", "")
        .replaceAll("##", "")
        .replaceAll("#", "")
        .replaceAll("**", "")
        .replaceAll("\n", "\n")
        .split("\n")
        .map((line) {
          final trimmed = line.trim();

          if (trimmed.startsWith("* ")) {
            return "• ${trimmed.substring(2)}";
          }

          if (trimmed.startsWith("- ")) {
            return "• ${trimmed.substring(2)}";
          }

          return trimmed;
        })
        .where((line) => line.isNotEmpty)
        .join("\n\n")
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final chatMessages = widget.messages.length <= 1
        ? <Map<String, String>>[]
        : widget.messages.sublist(1);

    return AnimatedBuilder(
      animation: floatController,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: C.card,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: C.line,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(.28),
                blurRadius: 22,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: child,
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Transform.translate(
            offset: Offset(0, -5 * floatController.value),
            child: SizedBox(
              height: 120,
              child: Lottie.asset(
                "assets/animations/chatbot.json",
                fit: BoxFit.contain,
                repeat: true,
              ),
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            "CENG AI Mentor",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: C.text,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 14),

          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: C.bg.withOpacity(.55),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: C.line),
              ),
              child: const Text(
                "Merhaba 👋 Ben CENG AI. Nasıl yardımcı olabilirim?",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: C.text,
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: quickQuestions.map((q) {
              return GestureDetector(
                onTap: widget.isLoading ? null : () => widget.onSend(q),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: C.cyan.withOpacity(.08),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: C.cyan.withOpacity(.35),
                    ),
                  ),
                  child: Text(
                    q,
                    style: const TextStyle(
                      color: C.cyan,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          if (chatMessages.isNotEmpty) ...[
            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              constraints: const BoxConstraints(
                maxHeight: 280,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: C.bg.withOpacity(.35),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: C.line),
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: chatMessages.map((message) {
                    final isUser = message["role"] == "user";
                    final rawText = message["text"] ?? "";
                    final text = isUser ? rawText : cleanMentorText(rawText);

                    return Align(
                      alignment: isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * .78,
                        ),
                        decoration: BoxDecoration(
                          color: isUser
                              ? C.cyan.withOpacity(.16)
                              : C.card2.withOpacity(.95),
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: Radius.circular(isUser ? 20 : 6),
                            bottomRight: Radius.circular(isUser ? 6 : 20),
                          ),
                          border: Border.all(
                            color: isUser
                                ? C.cyan.withOpacity(.45)
                                : C.violet.withOpacity(.30),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isUser ? "Sen" : "CENG AI",
                              style: TextStyle(
                                color: isUser ? C.cyan : C.violet,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              text,
                              style: const TextStyle(
                                color: C.text,
                                fontSize: 13,
                                height: 1.55,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],

          if (widget.isLoading) ...[
            const SizedBox(height: 10),
            const Text(
              "CENG AI düşünüyor...",
              style: TextStyle(
                color: C.amber,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: C.bg.withOpacity(.55),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: C.line),
                  ),
                  child: TextField(
                    controller: widget.controller,
                    style: const TextStyle(
                      color: C.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    minLines: 1,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: "CENG AI'ya soru sor...",
                      hintStyle: TextStyle(
                        color: C.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onSubmitted: widget.isLoading
                        ? null
                        : (value) => widget.onSend(value),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: widget.isLoading
                    ? null
                    : () => widget.onSend(widget.controller.text),
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: C.cyan,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: C.cyan.withOpacity(.22),
                        blurRadius: 14,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.isLoading
                        ? Icons.hourglass_top_rounded
                        : Icons.send_rounded,
                    color: C.bg,
                    size: 26,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

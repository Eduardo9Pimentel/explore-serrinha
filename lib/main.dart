import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'screens/home_page.dart';
import 'screens/partner_login.dart';

// --- 1. SUAS CREDENCIAIS DO FIREBASE (Constante para usar em tudo) ---
const myFirebaseOptions = FirebaseOptions(
  apiKey: "AIzaSyDkljZL-IdUkAef2cMLMKbePdLvIC-9hCI",
  authDomain: "explore-serrinha.firebaseapp.com",
  projectId: "explore-serrinha",
  storageBucket: "explore-serrinha.firebasestorage.app",
  messagingSenderId: "805646315269",
  appId: "1:805646315269:web:a73a28a9303675c831916c",
);

// --- 2. HANDLER DE BACKGROUND (Para quando o app estiver fechado/segundo plano) ---
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Inicializa o Firebase aqui também, usando as mesmas opções
  await Firebase.initializeApp(options: myFirebaseOptions);
  print("Notificação em Background recebida: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // --- 3. INICIA SUPABASE ---
  await Supabase.initialize(
    url: 'https://djlxtajdfuusybalflqz.supabase.co', // <--- MANTENHA SUA URL AQUI
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRqbHh0YWpkZnV1c3liYWxmbHF6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzAzMzU4NTUsImV4cCI6MjA4NTkxMTg1NX0.2dImfWUpD4Yoj34Epg85Z0ZifwrD4pFkD_ekh8PAA5U',  // <--- MANTENHA SUA KEY AQUI
  );

  // --- 4. INICIA FIREBASE (NO APP PRINCIPAL) ---
  // Aqui é onde a mágica acontece para o PWA
  await Firebase.initializeApp(
    options: myFirebaseOptions, // Usa a constante que criamos lá em cima
  );

  // Configura o handler de background
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  
  @override
  void initState() {
    super.initState();
    _setupFirebaseMessaging();
  }

  void _setupFirebaseMessaging() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    // Pede permissão (Essencial para Web e iOS)
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('Permissão concedida!');
      
      // Pega o Token
      String? token = await messaging.getToken(
        vapidKey: "BMn8rlIZp0NL9CpB5nXN2stSoRbbeXHjizGehCuOv8hjzAnpy32nuglCsTaCbUUvpeKrE6FjFpZGW5bwBqTtY-Q", // Opcional: Se precisar da VapidKey depois, coloca aqui. Por enquanto pode deixar sem.
      );
      print("MEU TOKEN FIREBASE: $token"); 

      // Ouve mensagens com App Aberto
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('Mensagem recebida com app aberto: ${message.notification?.title}');
        if (message.notification != null) {
           ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
               content: Text("🔔 ${message.notification!.title}: ${message.notification!.body}"),
               backgroundColor: const Color(0xFF2D5A27),
               duration: const Duration(seconds: 5),
             )
           );
        }
      });
    } else {
      print('Permissão negada');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Explore Serrinha',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2D5A27)),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}
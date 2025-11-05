import 'dart:io';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'core/notifications/notification_service.dart';
import 'firebase_messaging_handler.dart';
import 'features/home/home_page.dart';
import 'features/promo/promo_detail_page.dart';
import 'core/providers/destinos_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final rootContainer = ProviderContainer();

  final notificationService = NotificationService();
  await notificationService.init();
  await _ensureFcmDefaultChannel();
  await _requestPermissions();

  try {
    await FirebaseMessaging.instance.subscribeToTopic('ofertas');
  } catch (e) {
    final token = await FirebaseMessaging.instance.getToken();
    print('FCM token: $token');
  }

  _configureForegroundHandlers(notificationService, rootContainer);

  runApp(ProviderScope(parent: rootContainer, child: const MyApp()));
}

Future<void> _requestPermissions() async {
  final messaging = FirebaseMessaging.instance;
  if (Platform.isIOS) {
    await messaging.requestPermission(alert: true, badge: true, sound: true);
  } else if (Platform.isAndroid) {
    final androidImpl = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();
  }
}

void _configureForegroundHandlers(
  NotificationService local,
  ProviderContainer container,
) {
  FirebaseMessaging.onMessage.listen((message) async {
    final title = message.notification?.title ?? 'Mensaje';
    final body = message.notification?.body ?? 'Tienes una notificación';

    final imageUrl = message.data['image'];

    if (imageUrl != null && imageUrl.isNotEmpty) {
      await local.showBigPicture(title: title, body: body, imageUrl: imageUrl);
      return;
    }

    if (message.notification == null && message.data.isNotEmpty) {
      log('Silent data-message received: ${message.data}');
      try {
        await container.read(destinosProvider.notifier).refreshData();
      } catch (e) {
        log('Error refreshing destinos: $e');
      }
      return;
    }

    await local.showLocal(title: title, body: body);
  });

  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    log('onMessageOpenedApp: ${message.data}');
    final promoId = message.data['promoId'];
    if (promoId != null) {
      _NavigationHelper.pendingPromoId = promoId;
    }
  });
}

class _NavigationHelper {
  static String? pendingPromoId;
}

Future<void> _ensureFcmDefaultChannel() async {
  const channel = AndroidNotificationChannel(
    'default_channel_fcm',
    'General (FCM)',
    description: 'Canal por defecto para mensajes FCM',
    importance: Importance.high,
    playSound: true,
  );
  final plugin = FlutterLocalNotificationsPlugin()
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  await plugin?.createNotificationChannel(channel);
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  //NAVEGACIÓN DE LA PROMOCIONES
  @override
  void initState() {
    super.initState();
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null && message.data['promoId'] != null) {
        _navigatorKey.currentState?.pushNamed(
          '/promo',
          arguments: message.data['promoId'],
        );
      }
    });

    if (_NavigationHelper.pendingPromoId != null) {
      final pending = _NavigationHelper.pendingPromoId!;
      // Limpia la variable después de consumirla
      _NavigationHelper.pendingPromoId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigatorKey.currentState?.pushNamed('/promo', arguments: pending);
      });
    }

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final promoId = message.data['promoId'];
      if (promoId != null) {
        _navigatorKey.currentState?.pushNamed('/promo', arguments: promoId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Demo FCM Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      initialRoute: '/',
      routes: {
        '/': (_) => const HomePage(),
        '/promo': (context) {
          final promoId = ModalRoute.of(context)!.settings.arguments as String;
          return PromoDetailPage(promoId: promoId);
        },
      },
    );
  }
}

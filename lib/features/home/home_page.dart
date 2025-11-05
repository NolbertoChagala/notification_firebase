import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../../core/notifications/notification_service.dart';
import '../../core/providers/destinos_provider.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _service = NotificationService();
  String? token;

  @override
  void initState() {
    super.initState();
    _getToken();
  }

  Future<void> _getToken() async {
    token = await FirebaseMessaging.instance.getToken();
    setState(() {});
  }

  /// 🔹 Función para construir la notificación con imagen remota correctamente
  Future<BigPictureStyleInformation?> _buildBigPicture(String imageUrl) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        final bitmap = ByteArrayAndroidBitmap.fromBase64String(base64Encode(bytes));
        return BigPictureStyleInformation(bitmap);
      }
    } catch (e) {
      debugPrint('Error cargando imagen remota: $e');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final destinosState = ref.watch(destinosProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Demo FCM Flutter')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: () {
                _service.showLocal(
                  title: 'Notificación local',
                  body: 'Hola desde Flutter 🚀',
                );
              },
              child: const Text('Mostrar notificación local'),
            ),
            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: () async {
                await FirebaseMessaging.instance.subscribeToTopic('ofertas');
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✅ Suscrito al tópico "ofertas"')),
                );
              },
              child: const Text('Suscribirse a tópico "ofertas"'),
            ),
            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: () async {
                await FirebaseMessaging.instance.unsubscribeFromTopic('ofertas');
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('❌ Anulada suscripción a "ofertas"')),
                );
              },
              child: const Text('Anular suscripción a "ofertas"'),
            ),
            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: () async {
                const imageUrl = 'https://escapadas.mexicodesconocido.com.mx/wp-content/uploads/2023/12/Parque-de-Xcaret-PORTADA.png';
                final bigPicture = await _buildBigPicture(imageUrl);

                if (bigPicture != null) {
                  final androidDetails = AndroidNotificationDetails(
                    'promo_channel',
                    'Promociones',
                    importance: Importance.max,
                    priority: Priority.high,
                    styleInformation: bigPicture,
                  );

                  final details = NotificationDetails(android: androidDetails);
                  await FlutterLocalNotificationsPlugin().show(
                    1,
                    '🌴 Promo del día',
                    'Mira nuestra nueva promoción!',
                    details,
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No se pudo cargar la imagen 😔')),
                  );
                }
              },
              child: const Text('Probar notificación con imagen (local remota)'),
            ),
            const SizedBox(height: 16),

            Text(
              '🔑 Token FCM:\n${token ?? "Cargando..."}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            Text('🗺️ Destinos (cache):',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),

            Expanded(
              child: ListView.builder(
                itemCount: destinosState.items.length,
                itemBuilder: (context, idx) => ListTile(
                  title: Text(destinosState.items[idx]),
                ),
              ),
            ),

            Text('Último refresh: ${destinosState.lastRefreshed.toLocal()}'),
            const SizedBox(height: 8),

            ElevatedButton(
              onPressed: () async {
                await ref.read(destinosProvider.notifier).refreshData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('🔄 Destinos refrescados')),
                );
              },
              child: const Text('Refrescar cache (manual)'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

class PromoDetailPage extends StatelessWidget {
  final String promoId;
  const PromoDetailPage({super.key, required this.promoId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Detalle Promoción')),
      body: Center(
        child: Text(
          'Mostrando detalles de la promoción con ID: $promoId',
          style: const TextStyle(fontSize: 18),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

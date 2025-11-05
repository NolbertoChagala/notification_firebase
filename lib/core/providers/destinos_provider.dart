import 'package:flutter_riverpod/flutter_riverpod.dart';

class DestinosState {
  final List<String> items;
  final DateTime lastRefreshed;

  DestinosState({required this.items, required this.lastRefreshed});

  DestinosState copyWith({List<String>? items, DateTime? lastRefreshed}) =>
      DestinosState(
        items: items ?? this.items,
        lastRefreshed: lastRefreshed ?? this.lastRefreshed,
      );
}

class DestinosNotifier extends StateNotifier<DestinosState> {
  DestinosNotifier()
      : super(DestinosState(items: ['Destino A', 'Destino B'], lastRefreshed: DateTime.now()));

  /// Simulate fetching new data and updating the state.
  Future<void> refreshData() async {
    // Simulate network / cache refresh delay
    await Future.delayed(const Duration(milliseconds: 250));
    final now = DateTime.now();
    state = state.copyWith(
      items: ['Destino A', 'Destino B', 'Destino C - updated ${now.toIso8601String()}'],
      lastRefreshed: now,
    );
  }
}

final destinosProvider = StateNotifierProvider<DestinosNotifier, DestinosState>((ref) {
  return DestinosNotifier();
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jivodsr/features/items/presentation/screens/items_screen.dart';

class Salesentry extends ConsumerWidget {
  const Salesentry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ItemsScreen();
  }
}

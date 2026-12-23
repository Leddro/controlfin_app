import 'package:material_ui/material_ui.dart';

/// Cores do app. Verde e vermelho só para ganho, perda e avisos: um gasto
/// comum não é um erro, então aparece na cor normal do texto.
abstract final class AppColors {
  /// Dourado da logo.
  static const gold = Color(0xFFE5AE3B);
  static const gain = Color(0xFF7CC49A);
  static const loss = Color(0xFFE5806F);
  static const background = Color(0xFF0A0A0A);
}

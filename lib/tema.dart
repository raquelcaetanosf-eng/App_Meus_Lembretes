import 'package:flutter/material.dart';

// Paleta de cores definida no protótipo do Figma.
const Color corRoxo = Color(0xFF6750A4);
const Color corVermelho = Color(0xFFB3261E);
const Color corFundoDialogo = Color(0xFFF3EDF7);
const Color corTextoTitulo = Color(0xFF1D1B20);
const Color corTextoSecundario = Color(0xFF49454F);
const Color corAppBar = Color(0xFFEADDFF);

// Configuração do tema principal do aplicativo.
final ThemeData temaApp = ThemeData(
  useMaterial3: true,

  colorScheme: ColorScheme.fromSeed(seedColor: corRoxo),

  appBarTheme: const AppBarTheme(
    backgroundColor: corAppBar,
    foregroundColor: corTextoTitulo,
  ),

  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: corRoxo,
    foregroundColor: Colors.white,
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: corRoxo,
      foregroundColor: Colors.white,
    ),
  ),

  inputDecorationTheme: const InputDecorationTheme(
    border: OutlineInputBorder(),
  ),
);

// Estilo dos botões de confirmação e cancelamento.
// Preserva o comportamento visual desenvolvido pela Andressa.
ButtonStyle estiloBotaoTexto(Color cor) {
  return ButtonStyle(
    foregroundColor: WidgetStatePropertyAll(cor),

    textStyle: const WidgetStatePropertyAll(
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),

    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    ),

    shape: const WidgetStatePropertyAll(StadiumBorder()),

    backgroundColor: WidgetStateProperty.resolveWith((estados) {
      if (estados.contains(WidgetState.pressed)) {
        return cor.withAlpha(41);
      }

      if (estados.contains(WidgetState.hovered) ||
          estados.contains(WidgetState.focused)) {
        return cor.withAlpha(31);
      }

      return Colors.transparent;
    }),

    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
  );
}

import 'package:flutter/material.dart';

import 'tema.dart';
import 'tela_bloqueio.dart';
import 'tela_notas.dart';

// Ponto de entrada do aplicativo.
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MeusLembretesApp());
}

class MeusLembretesApp extends StatelessWidget {
  const MeusLembretesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'Meus Lembretes',

      // Identidade visual do aplicativo.
      theme: temaApp,

      // A tela principal somente será disponibilizada
      // após a autenticação do usuário.
      home: const TelaBloqueio(paginaProtegida: TelaNotas()),
    );
  }
}

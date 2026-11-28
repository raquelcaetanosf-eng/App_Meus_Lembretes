import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class AutenticacaoService {
  final LocalAuthentication _auth = LocalAuthentication();

  // Verifica se o dispositivo suporta autenticação local.
  Future<bool> dispositivoSuportaAutenticacao() async {
    try {
      return await _auth.isDeviceSupported();
    } on PlatformException {
      return false;
    }
  }

  // Solicita autenticação antes de acessar os relatos.
  Future<bool> autenticar() async {
    try {
      final bool dispositivoSuportado =
          await dispositivoSuportaAutenticacao();

      if (!dispositivoSuportado) {
        return false;
      }

      final bool autenticado = await _auth.authenticate(
        localizedReason:
            'Confirme sua identidade para acessar seus lembretes.',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      return autenticado;
    } on PlatformException {
      return false;
    } catch (e) {
      return false;
    }
  }
}

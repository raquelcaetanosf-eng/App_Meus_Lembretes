import 'package:flutter/material.dart';
import 'services/autenticacao_service.dart';

class TelaBloqueio extends StatefulWidget {
  final Widget paginaProtegida;
  const TelaBloqueio({super.key, required this.paginaProtegida});

  @override
  State<TelaBloqueio> createState() => _TelaBloqueioState();
}

class _TelaBloqueioState extends State<TelaBloqueio>
    with WidgetsBindingObserver {
  final AutenticacaoService _servico = AutenticacaoService();
  bool _autenticado = false;
  bool _autenticando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Não bloquear enquanto o diálogo do sistema está autenticando.
    if (_autenticando) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (mounted) setState(() => _autenticado = false);
    }
  }

  Future<void> _desbloquear() async {
  if (_autenticando || _autenticado) return;

  setState(() {
    _autenticando = true;
    _erro = null;
  });

  try {
    final ok = await _servico.autenticar();

    if (!mounted) return;

    setState(() {
      _autenticado = ok;

      if (!ok) {
        _erro = 'Não foi possível autenticar. Tente novamente.';
      }
    });
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _autenticado = false;
      _erro = 'Erro durante a autenticação. Tente novamente.';
    });
  } finally {
    if (mounted) {
      setState(() {
        _autenticando = false;
      });
    }
  }
}

  @override
  Widget build(BuildContext context) {
    if (_autenticado) return widget.paginaProtegida;
    return Scaffold(
      appBar: AppBar(title: const Text('Meus Lembretes')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 76, color: Colors.deepPurple),
              const SizedBox(height: 20),
              const Text('Seus relatos estão protegidos',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20)),
              const SizedBox(height: 12),
              const Text('Use a biometria ou a senha do dispositivo.'),
              if (_erro != null) ...[
                const SizedBox(height: 16),
                Text(_erro!, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _autenticando ? null : _desbloquear,
                icon: const Icon(Icons.fingerprint),
                label: Text(_autenticando ? 'Autenticando...' : 'Desbloquear'),
              ),
              if (_autenticando) ...[
                const SizedBox(height: 16),
                const CircularProgressIndicator(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

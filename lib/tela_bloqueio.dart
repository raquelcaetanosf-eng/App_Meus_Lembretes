import 'package:flutter/material.dart';

import 'services/autenticacao_service.dart';

class TelaBloqueio extends StatefulWidget {
  final Widget paginaProtegida;

  const TelaBloqueio({super.key, required this.paginaProtegida});

  // Permite bloquear o aplicativo a partir das telas internas.
  static void bloquear(BuildContext context) {
    context.findAncestorStateOfType<_TelaBloqueioState>()?._bloquear();
  }

  // Gerencia a abertura de aplicativos externos,
  // como a galeria de fotos e vídeos.
  static Future<T?> abrirGaleria<T>(
    BuildContext context,
    Future<T?> Function() selecionar,
  ) async {
    final estado = context.findAncestorStateOfType<_TelaBloqueioState>();

    if (estado == null) return null;

    return estado._executarSelecao<T>(selecionar);
  }

  @override
  State<TelaBloqueio> createState() => _TelaBloqueioState();
}

class _TelaBloqueioState extends State<TelaBloqueio>
    with WidgetsBindingObserver {
  final AutenticacaoService _servico = AutenticacaoService();

  bool _autenticado = false;
  bool _autenticando = false;
  bool _selecionandoMidia = false;
  bool _reautenticarAoRetornar = false;
  String? _erro;

  static const Color _corRoxo = Color(0xFF6750A4);
  static const Color _corFundo = Color(0xFFF3EDF7);
  static const Color _corVermelho = Color(0xFFB3261E);

  @override
  void initState() {
    super.initState();

    // Monitora o ciclo de vida do aplicativo.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Bloqueia o acesso às telas protegidas.
  void _bloquear() {
    if (!mounted) return;

    setState(() {
      _autenticado = false;
      _erro = null;
    });
  }

  // Bloqueia o aplicativo quando enviado ao segundo plano.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_autenticando) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      // Preserva o formulário durante a seleção de mídia.
      if (_selecionandoMidia) {
        _reautenticarAoRetornar = true;
        return;
      }

      _bloquear();
    }
  }

  // Executa a seleção de mídia preservando o formulário.
  Future<T?> _executarSelecao<T>(Future<T?> Function() selecionar) async {
    if (!_autenticado || _selecionandoMidia) {
      return null;
    }

    setState(() {
      _selecionandoMidia = true;
      _reautenticarAoRetornar = false;
    });

    try {
      final resultado = await selecionar();

      if (!mounted) return null;

      // Solicita uma nova autenticação caso o aplicativo
      // tenha sido enviado ao segundo plano.
      if (_reautenticarAoRetornar) {
        _autenticando = true;

        final autorizado = await _servico.autenticar();

        if (!mounted) return null;

        if (!autorizado) {
          _bloquear();
          return null;
        }
      }

      return resultado;
    } catch (_) {
      if (mounted && _reautenticarAoRetornar) {
        _bloquear();
      }

      rethrow;
    } finally {
      if (mounted) {
        setState(() {
          _selecionandoMidia = false;
          _reautenticarAoRetornar = false;
          _autenticando = false;
        });
      }
    }
  }

  // Solicita a autenticação real do dispositivo.
  Future<void> _desbloquear() async {
    if (_autenticando || _autenticado) return;

    setState(() {
      _autenticando = true;
      _erro = null;
    });

    try {
      final autenticado = await _servico.autenticar();

      if (!mounted) return;

      setState(() {
        _autenticado = autenticado;

        if (!autenticado) {
          _erro = 'Não foi possível autenticar. Tente novamente.';
        }
      });
    } catch (_) {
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
    // As telas internas ficam disponíveis somente
    // após a autenticação bem-sucedida.

    if (_autenticado) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Navigator(
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => widget.paginaProtegida),
          ),

          // Oculta o conteúdo protegido durante a seleção
          // externa e a eventual reautenticação.
          if (_selecionandoMidia)
            const Positioned.fill(
              child: AbsorbPointer(
                child: ColoredBox(
                  color: Colors.white,
                  child: Center(
                    child: Icon(Icons.lock_rounded, size: 64, color: _corRoxo),
                  ),
                ),
              ),
            ),
        ],
      );
    }

    // Interface baseada no protótipo desenvolvido no Figma.
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Ícone de segurança.
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: _corFundo,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 64,
                    color: _corRoxo,
                  ),
                ),

                const SizedBox(height: 24),

                // Nome do aplicativo.
                const Text(
                  'Meus Lembretes',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Seus lembretes e mídias protegidos '
                  'por biometria ou senha do dispositivo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),

                const SizedBox(height: 48),

                // Botão conectado à autenticação real.
                ElevatedButton.icon(
                  onPressed: _autenticando ? null : _desbloquear,

                  icon: const Icon(Icons.fingerprint_rounded),

                  label: Text(
                    _autenticando
                        ? 'Autenticando...'
                        : 'Desbloquear aplicativo',
                  ),

                  style: ElevatedButton.styleFrom(
                    backgroundColor: _corRoxo,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                // Indicador de carregamento.
                if (_autenticando) ...[
                  const SizedBox(height: 20),
                  const CircularProgressIndicator(color: _corRoxo),
                ],

                // Mensagem de falha na autenticação.
                if (_erro != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _erro!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _corVermelho, fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

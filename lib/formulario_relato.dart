import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'database/database_helper.dart';
import 'models/relato.dart';
import 'tema.dart';
import 'tela_bloqueio.dart';

class FormularioRelato extends StatefulWidget {
  // Quando existe um relato, o formulário funciona
  // no modo de edição.
  final Relato? relato;

  const FormularioRelato({super.key, this.relato});

  @override
  State<FormularioRelato> createState() => _FormularioRelatoState();
}

class _FormularioRelatoState extends State<FormularioRelato> {
  late final TextEditingController _tituloCtrl;
  late final TextEditingController _conteudoCtrl;

  final ImagePicker _picker = ImagePicker();

  XFile? _fotoSelecionada;
  XFile? _videoSelecionado;

  bool _removerFoto = false;
  bool _removerVideo = false;
  bool _salvando = false;

  String? _erro;

  // Identifica se o formulário está editando um relato.
  bool get _editando => widget.relato != null;

  @override
  void initState() {
    super.initState();

    // Carrega os dados existentes durante a edição.
    _tituloCtrl = TextEditingController(text: widget.relato?.titulo ?? '');

    _conteudoCtrl = TextEditingController(text: widget.relato?.texto ?? '');
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _conteudoCtrl.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // SELEÇÃO DE MÍDIAS
  // --------------------------------------------------

  Future<void> _selecionarFoto() async {
    try {
      final foto = await TelaBloqueio.abrirGaleria<XFile>(
        context,
        () => _picker.pickImage(source: ImageSource.gallery),
      );

      if (!mounted || foto == null) return;

      setState(() {
        _fotoSelecionada = foto;
        _removerFoto = false;
        _erro = null;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível selecionar a foto.';
      });
    }
  }

  Future<void> _selecionarVideo() async {
    try {
      final video = await TelaBloqueio.abrirGaleria<XFile>(
        context,
        () => _picker.pickVideo(source: ImageSource.gallery),
      );

      if (!mounted || video == null) return;

      setState(() {
        _videoSelecionado = video;
        _removerVideo = false;
        _erro = null;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _erro = 'Não foi possível selecionar o vídeo.';
      });
    }
  }

  // --------------------------------------------------
  // ARMAZENAMENTO LOCAL
  // --------------------------------------------------

  // Copia a mídia para o armazenamento interno do app.
  Future<String> _salvarArquivoLocal(XFile arquivo, String tipo) async {
    final diretorio = await getApplicationDocumentsDirectory();

    final pastaMidias = Directory('${diretorio.path}/midias');

    if (!await pastaMidias.exists()) {
      await pastaMidias.create(recursive: true);
    }

    final extensao = arquivo.path.contains('.')
        ? arquivo.path.substring(arquivo.path.lastIndexOf('.'))
        : '';

    final nomeArquivo =
        '${tipo}_${DateTime.now().microsecondsSinceEpoch}$extensao';

    final novoCaminho = '${pastaMidias.path}/$nomeArquivo';

    await File(arquivo.path).copy(novoCaminho);

    return novoCaminho;
  }

  // Remove arquivos que não estão mais associados
  // aos relatos.
  Future<void> _apagarArquivo(String? caminho) async {
    if (caminho == null) return;

    try {
      final arquivo = File(caminho);

      if (await arquivo.exists()) {
        await arquivo.delete();
      }
    } catch (_) {
      // Uma falha na exclusão não deve travar o app.
    }
  }

  // --------------------------------------------------
  // VALIDAÇÃO E PERSISTÊNCIA
  // --------------------------------------------------

  Future<void> _salvarRelato() async {
    if (_salvando) return;

    final titulo = _tituloCtrl.text.trim();
    final texto = _conteudoCtrl.text.trim();

    final temFoto =
        _fotoSelecionada != null ||
        (!_removerFoto && widget.relato?.caminhoFoto != null);

    final temVideo =
        _videoSelecionado != null ||
        (!_removerVideo && widget.relato?.caminhoVideo != null);

    // Valida o preenchimento do título.
    if (titulo.isEmpty) {
      setState(() {
        _erro = 'Informe o título do lembrete.';
      });
      return;
    }

    // Exige pelo menos texto ou uma mídia.
    if (texto.isEmpty && !temFoto && !temVideo) {
      setState(() {
        _erro = 'Digite um relato ou adicione uma mídia.';
      });
      return;
    }

    setState(() {
      _salvando = true;
      _erro = null;
    });

    String? novaFoto;
    String? novoVideo;

    try {
      // Armazena as novas mídias selecionadas.
      if (_fotoSelecionada != null) {
        novaFoto = await _salvarArquivoLocal(_fotoSelecionada!, 'foto');
      }

      if (_videoSelecionado != null) {
        novoVideo = await _salvarArquivoLocal(_videoSelecionado!, 'video');
      }

      // Mantém as mídias anteriores quando não
      // houver solicitação de remoção ou substituição.
      final caminhoFoto = _removerFoto
          ? null
          : novaFoto ?? widget.relato?.caminhoFoto;

      final caminhoVideo = _removerVideo
          ? null
          : novoVideo ?? widget.relato?.caminhoVideo;

      final relato = Relato(
        id: widget.relato?.id,
        titulo: titulo,
        texto: texto,

        // Preserva a data original durante a edição.
        criadoEm: widget.relato?.criadoEm ?? DateTime.now(),

        caminhoFoto: caminhoFoto,
        caminhoVideo: caminhoVideo,
      );

      if (_editando) {
        // Atualiza um registro existente.
        final atualizados = await DatabaseHelper.instance.atualizarRelato(
          relato,
        );

        if (atualizados == 0) {
          throw StateError('Relato não encontrado.');
        }
      } else {
        // Insere um novo registro.
        await DatabaseHelper.instance.inserirRelato(relato);
      }
    } catch (_) {
      // Remove as novas cópias caso a gravação falhe.
      await _apagarArquivo(novaFoto);
      await _apagarArquivo(novoVideo);

      if (!mounted) return;

      setState(() {
        _salvando = false;
        _erro = 'Não foi possível salvar o lembrete.';
      });

      return;
    }

    // Remove as mídias antigas somente após
    // a atualização bem-sucedida do banco.
    if (_editando) {
      if (_removerFoto || novaFoto != null) {
        await _apagarArquivo(widget.relato?.caminhoFoto);
      }

      if (_removerVideo || novoVideo != null) {
        await _apagarArquivo(widget.relato?.caminhoVideo);
      }
    }

    if (!mounted) return;

    // Retorna true para atualizar a tela principal.
    Navigator.pop(context, true);
  }

  // --------------------------------------------------
  // MODAL DE CARREGAMENTO DE MÍDIAS
  // --------------------------------------------------

  Future<void> _abrirCarregarMidia() async {
    final tipo = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: false,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),

      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Voltar',
                    onPressed: () => Navigator.pop(ctx),
                  ),

                  const Text(
                    'Carregar mídia',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),

                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(
                  color: corFundoDialogo,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(Icons.upload, size: 40, color: corRoxo),
              ),

              const SizedBox(height: 16),

              const Text(
                'Adicione uma foto ou vídeo',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),

              const SizedBox(height: 8),

              const Text(
                'Selecione uma mídia da galeria do '
                'seu dispositivo para anexar ao lembrete.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,

                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, 'foto'),

                  icon: const Icon(Icons.photo_outlined),
                  label: const Text('Selecionar foto'),
                ),
              ),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,

                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, 'video'),

                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Selecionar vídeo'),
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'Uma cópia da mídia será armazenada '
                'localmente no aplicativo.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;

    if (tipo == 'foto') {
      await _selecionarFoto();
    }

    if (tipo == 'video') {
      await _selecionarVideo();
    }
  }

  // --------------------------------------------------
  // PRÉVIA DOS ANEXOS
  // --------------------------------------------------

  Widget _previaFoto(String caminho) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),

          child: Image.file(
            File(caminho),
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,

            errorBuilder: (_, _, _) => const SizedBox(
              height: 120,
              child: Center(child: Icon(Icons.broken_image)),
            ),
          ),
        ),

        Positioned(
          top: 4,
          right: 4,

          child: IconButton.filledTonal(
            tooltip: 'Remover foto',
            icon: const Icon(Icons.close),

            onPressed: _salvando
                ? null
                : () {
                    setState(() {
                      _fotoSelecionada = null;
                      _removerFoto = true;
                    });
                  },
          ),
        ),
      ],
    );
  }

  Widget _previaVideo() {
    return Container(
      padding: const EdgeInsets.all(8),

      decoration: BoxDecoration(
        color: corFundoDialogo,
        borderRadius: BorderRadius.circular(12),
      ),

      child: Row(
        children: [
          const Icon(Icons.videocam, color: corRoxo),

          const SizedBox(width: 8),

          const Expanded(child: Text('Vídeo anexado')),

          IconButton(
            tooltip: 'Remover vídeo',
            icon: const Icon(Icons.close),

            onPressed: _salvando
                ? null
                : () {
                    setState(() {
                      _videoSelecionado = null;
                      _removerVideo = true;
                    });
                  },
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // INTERFACE DO FORMULÁRIO
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final caminhoFoto = _removerFoto
        ? null
        : _fotoSelecionada?.path ?? widget.relato?.caminhoFoto;

    final temVideo =
        _videoSelecionado != null ||
        (!_removerVideo && widget.relato?.caminhoVideo != null);

    return PopScope(
      canPop: !_salvando,

      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  Text(
                    _editando ? 'Editar lembrete' : 'Meus lembretes',

                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Fechar',

                    onPressed: _salvando ? null : () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Campo de título.
              TextField(
                controller: _tituloCtrl,
                enabled: !_salvando,

                decoration: const InputDecoration(
                  hintText: 'Título do lembrete',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              // Campo de conteúdo.
              TextField(
                controller: _conteudoCtrl,
                enabled: !_salvando,
                maxLines: 4,

                decoration: const InputDecoration(
                  hintText: 'Descreva com detalhes...',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              // Botão de anexação.
              OutlinedButton.icon(
                onPressed: _salvando ? null : _abrirCarregarMidia,

                icon: const Icon(Icons.camera_alt_outlined),

                label: const Text('Anexar foto/vídeo'),
              ),

              if (caminhoFoto != null) ...[
                const SizedBox(height: 12),
                _previaFoto(caminhoFoto),
              ],

              if (temVideo) ...[const SizedBox(height: 12), _previaVideo()],

              if (_erro != null) ...[
                const SizedBox(height: 12),

                Text(
                  _erro!,
                  textAlign: TextAlign.center,

                  style: const TextStyle(color: corVermelho, fontSize: 14),
                ),
              ],

              const SizedBox(height: 12),

              // Botão de cadastro ou atualização.
              ElevatedButton(
                onPressed: _salvando ? null : _salvarRelato,

                style: ElevatedButton.styleFrom(
                  backgroundColor: corRoxo,
                  foregroundColor: Colors.white,
                ),

                child: _salvando
                    ? const SizedBox(
                        width: 20,
                        height: 20,

                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_editando ? 'Salvar alterações' : 'Salvar Lembrete'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

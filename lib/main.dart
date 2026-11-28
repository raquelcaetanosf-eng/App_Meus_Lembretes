import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'database/database_helper.dart';
import 'models/relato.dart';
import 'tela_bloqueio.dart';
import 'visualizador_midia.dart';

void main() {
  runApp(const MeusLembretesApp());
}

class MeusLembretesApp extends StatelessWidget {
  const MeusLembretesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Meus Lembretes',
      theme: ThemeData(useMaterial3: true),
      home: const TelaBloqueio(paginaProtegida: HomePage()),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _controller = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  XFile? _fotoSelecionada;
  XFile? _videoSelecionado;

  // Lista que armazena os relatos vindos do banco.
  List<Relato> _relatos = [];

  // Evita toques repetidos no botão Salvar enquanto grava.
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregarRelatos();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Utilitários
  // ---------------------------------------------------------------------------

  void _mostrarMensagem(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  // Apaga um arquivo do armazenamento interno, ignorando falhas.
  Future<void> _apagarArquivo(String? caminho) async {
    if (caminho == null) return;

    try {
      final arquivo = File(caminho);
      if (await arquivo.exists()) {
        await arquivo.delete();
      }
    } catch (_) {
      // Se não conseguir apagar, não deve travar o app.
    }
  }

  // Formata a data e o horário para exibição.
  String _formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year;
    final hora = data.hour.toString().padLeft(2, '0');
    final minuto = data.minute.toString().padLeft(2, '0');

    return '$dia/$mes/$ano • $hora:$minuto';
  }

  // ---------------------------------------------------------------------------
  // Mídia
  // ---------------------------------------------------------------------------

  // Abre a galeria para selecionar uma foto.
  Future<void> _selecionarFoto() async {
    try {
      final XFile? foto = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      // Se o usuário cancelar, não faz nada.
      if (foto == null) return;

      if (!mounted) return;
      setState(() {
        _fotoSelecionada = foto;
      });
    } catch (_) {
      _mostrarMensagem('Não foi possível selecionar a foto.');
    }
  }

  // Abre a galeria para selecionar um vídeo.
  Future<void> _selecionarVideo() async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: ImageSource.gallery,
      );

      // Se o usuário cancelar, não faz nada.
      if (video == null) return;

      if (!mounted) return;
      setState(() {
        _videoSelecionado = video;
      });
    } catch (_) {
      _mostrarMensagem('Não foi possível selecionar o vídeo.');
    }
  }

  // Copia uma foto ou vídeo para o armazenamento interno do aplicativo.
  Future<String> _salvarArquivoLocal(XFile arquivo, String tipo) async {
    final diretorio = await getApplicationDocumentsDirectory();

    // Pasta exclusiva para as mídias dos relatos.
    final pastaMidias = Directory('${diretorio.path}/midias');

    if (!await pastaMidias.exists()) {
      await pastaMidias.create(recursive: true);
    }

    // Extensão original do arquivo.
    final extensao = arquivo.path.contains('.')
        ? arquivo.path.substring(arquivo.path.lastIndexOf('.'))
        : '';

    // Nome único para evitar arquivos repetidos.
    final nomeArquivo =
        '${tipo}_${DateTime.now().microsecondsSinceEpoch}$extensao';

    final novoCaminho = '${pastaMidias.path}/$nomeArquivo';

    await File(arquivo.path).copy(novoCaminho);

    return novoCaminho;
  }

  // ---------------------------------------------------------------------------
  // Banco de dados
  // ---------------------------------------------------------------------------

  // Busca os relatos no SQLite.
  Future<void> _carregarRelatos() async {
    try {
      final relatos = await DatabaseHelper.instance.buscarRelatos();

      if (!mounted) return;

      setState(() {
        _relatos = relatos;
      });
    } catch (_) {
      _mostrarMensagem('Erro ao carregar os relatos.');
    }
  }

  // Salva um novo relato.
  Future<void> _salvarRelato() async {
    if (_salvando) return;

    final texto = _controller.text.trim();

    // O relato precisa ter pelo menos texto, foto ou vídeo.
    if (texto.isEmpty &&
        _fotoSelecionada == null &&
        _videoSelecionado == null) {
      _mostrarMensagem('Digite um relato ou adicione uma foto/vídeo.');
      return;
    }

    setState(() {
      _salvando = true;
    });

    String? caminhoFoto;
    String? caminhoVideo;
    var gravou = false;

    try {
      // Copia as mídias para o armazenamento interno.
      if (_fotoSelecionada != null) {
        caminhoFoto = await _salvarArquivoLocal(_fotoSelecionada!, 'foto');
      }

      if (_videoSelecionado != null) {
        caminhoVideo = await _salvarArquivoLocal(_videoSelecionado!, 'video');
      }

      final relato = Relato(
        texto: texto,
        criadoEm: DateTime.now(),
        caminhoFoto: caminhoFoto,
        caminhoVideo: caminhoVideo,
      );

      await DatabaseHelper.instance.inserirRelato(relato);
      gravou = true;
    } catch (_) {
      // Se algo falhou, remove as cópias para não deixar arquivos órfãos.
      await _apagarArquivo(caminhoFoto);
      await _apagarArquivo(caminhoVideo);

      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }

      _mostrarMensagem('Erro ao salvar o relato. Tente novamente.');
      return;
    }

    if (!mounted) return;

    if (gravou) {
      _controller.clear();

      setState(() {
        _fotoSelecionada = null;
        _videoSelecionado = null;
        _salvando = false;
      });

      await _carregarRelatos();

      _mostrarMensagem('Relato salvo com sucesso!');
    }
  }

  // Permite editar o texto e substituir/remover anexos.
  Future<void> _editarRelato(Relato relato) async {
    final resultado = await showDialog<_EdicaoResultado>(
      context: context,
      builder: (_) => _EditarRelatoDialog(relato: relato),
    );
    if (resultado == null) return;

    String? novaFoto;
    String? novoVideo;
    try {
      if (resultado.foto != null) {
        novaFoto = await _salvarArquivoLocal(resultado.foto!, 'foto');
      }
      if (resultado.video != null) {
        novoVideo = await _salvarArquivoLocal(resultado.video!, 'video');
      }
      final caminhoFoto = resultado.removerFoto
          ? null
          : (novaFoto ?? relato.caminhoFoto);
      final caminhoVideo = resultado.removerVideo
          ? null
          : (novoVideo ?? relato.caminhoVideo);

      await DatabaseHelper.instance.atualizarRelato(Relato(
        id: relato.id,
        texto: resultado.texto,
        criadoEm: relato.criadoEm,
        caminhoFoto: caminhoFoto,
        caminhoVideo: caminhoVideo,
      ));
      if (relato.caminhoFoto != caminhoFoto) {
        await _apagarArquivo(relato.caminhoFoto);
      }
      if (relato.caminhoVideo != caminhoVideo) {
        await _apagarArquivo(relato.caminhoVideo);
      }
      await _carregarRelatos();
      _mostrarMensagem('Relato atualizado com sucesso!');
    } catch (_) {
      await _apagarArquivo(novaFoto);
      await _apagarArquivo(novoVideo);
      _mostrarMensagem('Erro ao atualizar o relato.');
    }
  }

  Future<void> _abrirMidia(Relato relato) async {
    if (relato.caminhoFoto == null && relato.caminhoVideo == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisualizadorMidia(
          caminhoFoto: relato.caminhoFoto,
          caminhoVideo: relato.caminhoVideo,
        ),
      ),
    );
  }

  // Pede confirmação e exclui o relato junto com suas mídias.
  Future<void> _excluirRelato(Relato relato) async {
    if (relato.id == null) return;

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Excluir relato'),
          content: const Text(
            'Tem certeza que deseja excluir este relato? '
            'Essa ação não pode ser desfeita.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmou != true) return;

    try {
      await DatabaseHelper.instance.excluirRelato(relato.id!);

      // Só apaga os arquivos depois que o registro saiu do banco.
      await _apagarArquivo(relato.caminhoFoto);
      await _apagarArquivo(relato.caminhoVideo);

      await _carregarRelatos();

      _mostrarMensagem('Relato excluído com sucesso!');
    } catch (_) {
      _mostrarMensagem('Erro ao excluir o relato.');
    }
  }

  // ---------------------------------------------------------------------------
  // Interface
  // ---------------------------------------------------------------------------

  // Prévia da foto selecionada, com botão para remover.
  Widget _previaFoto() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(_fotoSelecionada!.path),
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton.filledTonal(
              tooltip: 'Remover foto',
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _fotoSelecionada = null;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  // Indicador do vídeo selecionado, com botão para remover.
  Widget _previaVideo() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          const Icon(Icons.check_circle),
          const SizedBox(width: 8),
          const Expanded(child: Text('Vídeo selecionado')),
          IconButton(
            tooltip: 'Remover vídeo',
            icon: const Icon(Icons.close),
            onPressed: () {
              setState(() {
                _videoSelecionado = null;
              });
            },
          ),
        ],
      ),
    );
  }

  // Miniatura exibida no início de cada item da lista.
  Widget? _miniatura(Relato relato) {
    if (relato.caminhoFoto != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.file(
          File(relato.caminhoFoto!),
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          // Se o arquivo não existir mais, mostra um ícone no lugar.
          errorBuilder: (context, error, stackTrace) => const SizedBox(
            width: 56,
            height: 56,
            child: Icon(Icons.broken_image),
          ),
        ),
      );
    }

    if (relato.caminhoVideo != null) {
      return const SizedBox(
        width: 56,
        height: 56,
        child: Icon(Icons.videocam),
      );
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus Lembretes'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Campo para escrever o relato.
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Novo relato',
                hintText: 'Digite aqui...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 12),

            // Botões para adicionar foto ou vídeo.
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selecionarFoto,
                    icon: const Icon(Icons.photo),
                    label: const Text('Foto'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selecionarVideo,
                    icon: const Icon(Icons.videocam),
                    label: const Text('Vídeo'),
                  ),
                ),
              ],
            ),

            if (_fotoSelecionada != null) _previaFoto(),
            if (_videoSelecionado != null) _previaVideo(),

            const SizedBox(height: 12),

            // Botão salvar.
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _salvando ? null : _salvarRelato,
                child: _salvando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Salvar'),
              ),
            ),

            const SizedBox(height: 20),

            // Lista dos relatos cadastrados.
            Expanded(
              child: _relatos.isEmpty
                  ? const Center(
                      child: Text('Nenhum relato registrado.'),
                    )
                  : ListView.builder(
                      itemCount: _relatos.length,
                      itemBuilder: (context, index) {
                        final relato = _relatos[index];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () => _abrirMidia(relato),
                            leading: _miniatura(relato),
                            title: Text(
                              relato.texto.isEmpty
                                  ? '(sem texto)'
                                  : relato.texto,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: relato.texto.isEmpty
                                  ? const TextStyle(
                                      fontStyle: FontStyle.italic,
                                    )
                                  : null,
                            ),
                            subtitle: Text(_formatarData(relato.criadoEm)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Editar',
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => _editarRelato(relato),
                                ),
                                IconButton(
                                  tooltip: 'Excluir',
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => _excluirRelato(relato),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// Resultado da edição: só altera os anexos quando solicitado.
class _EdicaoResultado {
  final String texto;
  final XFile? foto;
  final XFile? video;
  final bool removerFoto;
  final bool removerVideo;

  const _EdicaoResultado({
    required this.texto,
    required this.foto,
    required this.video,
    required this.removerFoto,
    required this.removerVideo,
  });
}

class _EditarRelatoDialog extends StatefulWidget {
  final Relato relato;
  const _EditarRelatoDialog({required this.relato});

  @override
  State<_EditarRelatoDialog> createState() => _EditarRelatoDialogState();
}

class _EditarRelatoDialogState extends State<_EditarRelatoDialog> {
  late final TextEditingController _controller;
  final ImagePicker _picker = ImagePicker();
  XFile? _foto;
  XFile? _video;
  bool _removerFoto = false;
  bool _removerVideo = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.relato.texto);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _escolherFoto() async {
    try {
      final foto = await _picker.pickImage(source: ImageSource.gallery);
      if (!mounted || foto == null) return;
      setState(() {
        _foto = foto;
        _removerFoto = false;
      });
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível selecionar a foto.');
    }
  }

  Future<void> _escolherVideo() async {
    try {
      final video = await _picker.pickVideo(source: ImageSource.gallery);
      if (!mounted || video == null) return;
      setState(() {
        _video = video;
        _removerVideo = false;
      });
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não foi possível selecionar o vídeo.');
    }
  }

  void _salvar() {
    final texto = _controller.text.trim();
    final temFoto = _foto != null ||
        (!_removerFoto && widget.relato.caminhoFoto != null);
    final temVideo = _video != null ||
        (!_removerVideo && widget.relato.caminhoVideo != null);
    if (texto.isEmpty && !temFoto && !temVideo) {
      setState(() => _erro = 'O relato não pode ficar vazio.');
      return;
    }
    Navigator.pop(context, _EdicaoResultado(
      texto: texto,
      foto: _foto,
      video: _video,
      removerFoto: _removerFoto,
      removerVideo: _removerVideo,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final temFoto = _foto != null ||
        (!_removerFoto && widget.relato.caminhoFoto != null);
    final temVideo = _video != null ||
        (!_removerVideo && widget.relato.caminhoVideo != null);
    return AlertDialog(
      title: const Text('Editar relato'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              maxLines: 4,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: 'Relato',
                errorText: _erro,
              ),
              onChanged: (_) {
                if (_erro != null) setState(() => _erro = null);
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _escolherFoto,
              icon: const Icon(Icons.photo),
              label: Text(temFoto ? 'Substituir foto' : 'Adicionar foto'),
            ),
            if (temFoto)
              TextButton.icon(
                onPressed: () => setState(() {
                  _foto = null;
                  _removerFoto = true;
                }),
                icon: const Icon(Icons.close),
                label: const Text('Remover foto'),
              ),
            OutlinedButton.icon(
              onPressed: _escolherVideo,
              icon: const Icon(Icons.videocam),
              label: Text(temVideo ? 'Substituir vídeo' : 'Adicionar vídeo'),
            ),
            if (temVideo)
              TextButton.icon(
                onPressed: () => setState(() {
                  _video = null;
                  _removerVideo = true;
                }),
                icon: const Icon(Icons.close),
                label: const Text('Remover vídeo'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _salvar, child: const Text('Salvar')),
      ],
    );
  }
}

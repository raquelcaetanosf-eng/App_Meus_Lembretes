import 'dart:io';

import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'models/relato.dart';
import 'tela_bloqueio.dart';
import 'visualizador_midia.dart';
import 'tema.dart';
import 'formulario_relato.dart';

class TelaNotas extends StatefulWidget {
  const TelaNotas({super.key});

  @override
  State<TelaNotas> createState() => _TelaNotasState();
}

class _TelaNotasState extends State<TelaNotas> {
  // Lista de relatos recuperados do SQLite.
  List<Relato> _relatos = [];

  // Identifica o relato que está expandido.
  int? _notaExpandida;

  bool _carregando = true;
  bool _excluindo = false;
  bool _erroCarregamento = false;

  @override
  void initState() {
    super.initState();
    _carregarRelatos();
  }

  // --------------------------------------------------
  // UTILITÁRIOS
  // --------------------------------------------------

  // Exibe mensagens de sucesso ou erro.
  void _mostrarMensagem(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Formata a data e o horário do relato.
  String _formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year;
    final hora = data.hour.toString().padLeft(2, '0');
    final minuto = data.minute.toString().padLeft(2, '0');

    return '$dia/$mes/$ano • $hora:$minuto';
  }

  // Remove um arquivo do armazenamento interno.
  Future<void> _apagarArquivo(String? caminho) async {
    if (caminho == null) return;

    try {
      final arquivo = File(caminho);

      if (await arquivo.exists()) {
        await arquivo.delete();
      }
    } catch (_) {
      // Uma falha na remoção não deve travar o aplicativo.
    }
  }

  // --------------------------------------------------
  // BANCO DE DADOS
  // --------------------------------------------------

  // Recupera os relatos cadastrados no SQLite.
  Future<void> _carregarRelatos() async {
    if (!mounted) return;

    setState(() {
      _carregando = true;
      _erroCarregamento = false;
    });

    try {
      final relatos = await DatabaseHelper.instance.buscarRelatos();

      if (!mounted) return;

      setState(() {
        _relatos = relatos;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _carregando = false;
        _erroCarregamento = true;
      });

      _mostrarMensagem('Erro ao carregar os relatos.');
    }
  }

  // --------------------------------------------------
  // EXCLUSÃO DE RELATOS
  // --------------------------------------------------

  // Exibe o diálogo de confirmação desenvolvido
  // no front-end.
  Future<void> _confirmarExclusao(Relato relato) async {
    if (relato.id == null || _excluindo) return;

    final confirmou = await showDialog<bool>(
      context: context,
      useRootNavigator: false,

      builder: (ctx) {
        return AlertDialog(
          backgroundColor: corFundoDialogo,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),

          title: const Text(
            'Excluir lembrete?',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w500,
              color: corTextoTitulo,
            ),
          ),

          content: const Text(
            'Tem certeza que quer excluir esse lembrete?',
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: corTextoSecundario,
            ),
          ),

          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              style: estiloBotaoTexto(corRoxo),
              child: const Text('Cancelar'),
            ),

            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: estiloBotaoTexto(corVermelho),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmou != true || _excluindo) {
      return;
    }

    setState(() {
      _excluindo = true;
    });

    try {
      // Exclui o registro do SQLite.
      final removidos = await DatabaseHelper.instance.excluirRelato(relato.id!);

      if (removidos == 0) {
        throw StateError('Relato não encontrado.');
      }

      // Remove os arquivos após a exclusão do registro.
      await _apagarArquivo(relato.caminhoFoto);
      await _apagarArquivo(relato.caminhoVideo);

      if (!mounted) return;

      setState(() {
        _notaExpandida = null;
      });

      await _carregarRelatos();

      _mostrarMensagem('Excluído com sucesso!');
    } catch (_) {
      _mostrarMensagem('Erro ao excluir o relato.');
    } finally {
      if (mounted) {
        setState(() {
          _excluindo = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // VISUALIZAÇÃO DE MÍDIAS
  // --------------------------------------------------

  Future<void> _abrirMidia(Relato relato) async {
    if (relato.caminhoFoto == null && relato.caminhoVideo == null) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisualizadorMidia(
          caminhoFoto: relato.caminhoFoto,
          caminhoVideo: relato.caminhoVideo,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // CADASTRO E EDIÇÃO
  // --------------------------------------------------

  // Estes métodos serão conectados ao formulário
  // na próxima etapa da integração.

  // Abre o formulário para cadastrar um novo relato.
  Future<void> _abrirCriacaoNota() async {
    final salvou = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: false,
      isDismissible: false,
      enableDrag: false,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),

      builder: (_) => const FormularioRelato(),
    );

    if (!mounted) return;

    if (salvou == true) {
      await _carregarRelatos();

      _mostrarMensagem('Lembrete salvo com sucesso!');
    }
  }

  // Abre o formulário com os dados do relato existente.
  Future<void> _editarRelato(Relato relato) async {
    final salvou = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: false,
      isDismissible: false,
      enableDrag: false,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),

      builder: (_) => FormularioRelato(relato: relato),
    );

    if (!mounted) return;

    if (salvou == true) {
      await _carregarRelatos();

      _mostrarMensagem('Lembrete atualizado com sucesso!');
    }
  }
  // --------------------------------------------------
  // INTERFACE
  // --------------------------------------------------

  // Exibe os botões de edição e exclusão.
  Widget _acoesRelato(Relato relato) {
    return Container(
      decoration: BoxDecoration(
        color: corFundoDialogo,
        borderRadius: BorderRadius.circular(24),

        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: corRoxo),
            tooltip: 'Editar Lembrete',
            hoverColor: corRoxo.withAlpha(31),
            onPressed: _excluindo ? null : () => _editarRelato(relato),
          ),

          IconButton(
            icon: const Icon(Icons.delete_outline, color: corVermelho),
            tooltip: 'Apagar Lembrete',
            hoverColor: corVermelho.withAlpha(31),
            onPressed: _excluindo ? null : () => _confirmarExclusao(relato),
          ),
        ],
      ),
    );
  }

  // Constrói o card de cada relato.
  Widget _cardRelato(Relato relato) {
    final expandido = _notaExpandida == relato.id;

    final possuiMidia =
        relato.caminhoFoto != null || relato.caminhoVideo != null;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),

      child: ListTile(
        onTap: () {
          setState(() {
            _notaExpandida = expandido ? null : relato.id;
          });
        },

        leading: const Icon(Icons.note_alt, color: corRoxo),

        title: Text(
          relato.titulo,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),

        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const SizedBox(height: 4),

            if (relato.texto.isNotEmpty)
              Text(
                relato.texto,
                maxLines: expandido ? null : 3,
                overflow: expandido
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
              ),

            const SizedBox(height: 6),

            Text(
              _formatarData(relato.criadoEm),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),

            // Indica a existência de mídias anexadas.
            if (possuiMidia) ...[
              const SizedBox(height: 8),

              TextButton.icon(
                onPressed: () => _abrirMidia(relato),
                icon: const Icon(Icons.attach_file, size: 18),
                label: const Text('Visualizar mídias'),
                style: estiloBotaoTexto(corRoxo),
              ),
            ],
          ],
        ),

        trailing: expandido ? _acoesRelato(relato) : null,
      ),
    );
  }

  // Exibe o conteúdo principal da tela.
  Widget _conteudoTela() {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator(color: corRoxo));
    }

    if (_erroCarregamento) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Não foi possível carregar os relatos.'),
            TextButton(
              onPressed: _carregarRelatos,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    if (_relatos.isEmpty) {
      return const Center(child: Text('Nenhum registro armazenado.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _relatos.length,

      itemBuilder: (context, index) {
        return _cardRelato(_relatos[index]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meus Lembretes'),
        backgroundColor: corAppBar,

        actions: [
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Bloquear Aplicativo',

            onPressed: () {
              TelaBloqueio.bloquear(context);
            },
          ),
        ],
      ),

      body: _conteudoTela(),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirCriacaoNota,
        backgroundColor: corRoxo,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Adicionar Lembrete'),
      ),
    );
  }
}

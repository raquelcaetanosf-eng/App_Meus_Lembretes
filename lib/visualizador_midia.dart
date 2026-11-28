import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VisualizadorMidia extends StatefulWidget {
  final String? caminhoFoto;
  final String? caminhoVideo;
  const VisualizadorMidia({super.key, this.caminhoFoto, this.caminhoVideo});

  @override
  State<VisualizadorMidia> createState() => _VisualizadorMidiaState();
}

class _VisualizadorMidiaState extends State<VisualizadorMidia> {
  VideoPlayerController? _video;
  String? _erroVideo;

  @override
  void initState() {
    super.initState();
    if (widget.caminhoVideo != null) _iniciarVideo();
  }

  Future<void> _iniciarVideo() async {
    final controller = VideoPlayerController.file(File(widget.caminhoVideo!));

    _video = controller;

    try {
      await controller.initialize();

      if (!mounted) return;

      controller.addListener(_atualizarVideo);

      setState(() {});
    } catch (_) {
      if (mounted) {
        setState(() {
          _erroVideo = 'Não foi possível abrir o vídeo.';
        });
      }
    }
  }

  void _atualizarVideo() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _video?.removeListener(_atualizarVideo);
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _video;
    return Scaffold(
      appBar: AppBar(title: const Text('Anexos do relato')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.caminhoFoto != null) ...[
            const Text('Foto', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            Image.file(
              File(widget.caminhoFoto!),
              errorBuilder: (context, error, stackTrace) =>
                  const Text('Foto não encontrada.'),
            ),
            const SizedBox(height: 24),
          ],
          if (widget.caminhoVideo != null) ...[
            const Text('Vídeo', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 8),
            if (_erroVideo != null)
              Text(_erroVideo!)
            else if (controller == null || !controller.value.isInitialized)
              const Center(child: CircularProgressIndicator())
            else ...[
              AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
              IconButton.filledTonal(
                onPressed: () async {
                  if (controller.value.isPlaying) {
                    await controller.pause();
                  } else {
                    await controller.play();
                  }
                  if (mounted) setState(() {});
                },
                icon: Icon(
                  controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

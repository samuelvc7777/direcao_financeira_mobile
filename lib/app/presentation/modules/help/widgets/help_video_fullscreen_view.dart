import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../../domain/entities/help_video_entity.dart';

class HelpVideoFullscreenView extends StatefulWidget {
  const HelpVideoFullscreenView({super.key, required this.video});

  final HelpVideoEntity video;

  @override
  State<HelpVideoFullscreenView> createState() =>
      _HelpVideoFullscreenViewState();
}

class _HelpVideoFullscreenViewState extends State<HelpVideoFullscreenView> {
  YoutubePlayerController? _controller;
  String? _externalOpenError;
  bool _isOpeningExternalVideo = false;

  @override
  void initState() {
    super.initState();
    if (widget.video.isYoutubeVideo) {
      _controller = YoutubePlayerController.fromVideoId(
        videoId: widget.video.youtubeVideoId,
        autoPlay: true,
        params: const YoutubePlayerParams(
          showControls: true,
          showFullscreenButton: false,
          playsInline: true,
          enableCaption: true,
        ),
      );
      _enterImmersiveVideoMode();
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openExternalVideo();
    });
  }

  @override
  void dispose() {
    _controller?.close();
    _restoreAppMode();
    super.dispose();
  }

  Future<void> _enterImmersiveVideoMode() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _restoreAppMode() async {
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _openExternalVideo() async {
    final rawUrl = widget.video.resolvedVideoUrl;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !uri.hasScheme) {
      if (!mounted) return;
      setState(() {
        _externalOpenError = 'Link de video invalido.';
      });
      return;
    }

    setState(() {
      _isOpeningExternalVideo = true;
      _externalOpenError = null;
    });

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        setState(() {
          _externalOpenError = 'Nao foi possivel abrir este link.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _externalOpenError = 'Nao foi possivel abrir este link.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningExternalVideo = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.video.isYoutubeVideo) {
      return _ExternalVideoView(
        video: widget.video,
        isOpening: _isOpeningExternalVideo,
        error: _externalOpenError,
        onOpen: _openExternalVideo,
      );
    }

    final size = MediaQuery.sizeOf(context);
    final aspectRatio = size.width / size.height;
    final controller = _controller;

    return PopScope(
      onPopInvokedWithResult: (_, _) => _restoreAppMode(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: YoutubePlayer(
                  controller: controller!,
                  aspectRatio: aspectRatio,
                  backgroundColor: Colors.black,
                  autoFullScreen: false,
                ),
              ),
              Positioned(
                top: MediaQuery.paddingOf(context).top + 10,
                left: 12,
                child: _CloseButton(onTap: () => Navigator.of(context).pop()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExternalVideoView extends StatelessWidget {
  const _ExternalVideoView({
    required this.video,
    required this.isOpening,
    required this.error,
    required this.onOpen,
  });

  final HelpVideoEntity video;
  final bool isOpening;
  final String? error;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: const Icon(
                    Icons.play_circle_fill_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  video.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    height: 1.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Este video sera aberto pelo navegador ou app do seu aparelho.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.66),
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFCA5A5),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: isOpening ? null : onOpen,
                    icon: isOpening
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.open_in_new_rounded),
                    label: Text(isOpening ? 'Abrindo...' : 'Abrir video'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.54),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.close_rounded, color: Colors.white),
        ),
      ),
    );
  }
}

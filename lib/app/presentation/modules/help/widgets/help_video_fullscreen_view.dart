import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../../../core/theme/app_color_tokens.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_radius.dart';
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

    final colors = context.colors;
    final size = MediaQuery.sizeOf(context);
    final aspectRatio = size.width / size.height;
    final controller = _controller;

    return PopScope(
      onPopInvokedWithResult: (_, _) => _restoreAppMode(),
      child: Scaffold(
        backgroundColor: colors.mediaBackground,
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
                  backgroundColor: colors.mediaBackground,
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
    final colors = context.colors;
    final textTheme = context.appTextTheme;

    return Scaffold(
      backgroundColor: colors.mediaBackground,
      appBar: AppBar(
        backgroundColor: colors.mediaBackground,
        foregroundColor: colors.onMedia,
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
                    color: colors.onMediaChip,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.onMediaDivider),
                  ),
                  child: AppIcon(
                    AppIcons.playCircle,
                    color: colors.onMedia,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  video.title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    color: colors.onMedia,
                    height: 1.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Este video sera aberto pelo navegador ou app do seu aparelho.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onMediaMuted,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColorTokens.dark.negative,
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
                        : const AppIcon(AppIcons.openInNew),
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
    final colors = context.colors;
    return Material(
      color: colors.mediaBackground.withValues(alpha: 0.54),
      borderRadius: AppRadius.pillAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: SizedBox(
          width: 44,
          height: 44,
          child: AppIcon(AppIcons.close, color: colors.onMedia),
        ),
      ),
    );
  }
}

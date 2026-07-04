class HelpVideoEntity {
  HelpVideoEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.youtubeVideoId,
    required this.sortOrder,
    this.videoUrl = '',
    this.category = '',
    this.durationLabel = '',
    this.thumbnailUrl = '',
    this.isFeatured = false,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError('O id do video de ajuda nao pode ser vazio.');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError('O titulo do video de ajuda nao pode ser vazio.');
    }
    if (youtubeVideoId.trim().isEmpty && videoUrl.trim().isEmpty) {
      throw ArgumentError('Informe o link ou ID do video de ajuda.');
    }
  }

  final String id;
  final String title;
  final String description;
  final String youtubeVideoId;
  final String videoUrl;
  final String category;
  final String durationLabel;
  final String thumbnailUrl;
  final bool isFeatured;
  final int sortOrder;

  String get resolvedThumbnailUrl {
    final customThumbnail = thumbnailUrl.trim();
    if (customThumbnail.isNotEmpty) {
      return customThumbnail;
    }

    final youtubeId = youtubeVideoId.trim();
    if (youtubeId.isNotEmpty) {
      return 'https://img.youtube.com/vi/$youtubeId/hqdefault.jpg';
    }

    return '';
  }

  bool get isYoutubeVideo => youtubeVideoId.trim().isNotEmpty;

  String get resolvedVideoUrl {
    final customUrl = videoUrl.trim();
    if (customUrl.isNotEmpty) {
      return customUrl;
    }

    final youtubeId = youtubeVideoId.trim();
    return youtubeId.isEmpty
        ? ''
        : 'https://www.youtube.com/watch?v=$youtubeId';
  }
}

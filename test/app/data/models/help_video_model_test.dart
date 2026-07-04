import 'package:direcao_financeira_mobile/app/data/models/help_video_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('usa youtubeVideoId explicito', () {
    final model = HelpVideoModel.fromMap({
      'id': 'teste',
      'title': 'Video teste',
      'description': 'Descricao',
      'youtubeVideoId': 'HxgGW_ECu0w',
      'sortOrder': 1,
    });

    expect(model.youtubeVideoId, 'HxgGW_ECu0w');
    expect(model.resolvedThumbnailUrl, contains('HxgGW_ECu0w'));
  });

  test('normaliza url watch do YouTube para id', () {
    final model = HelpVideoModel.fromMap({
      'id': 'teste',
      'title': 'Video teste',
      'url': 'https://www.youtube.com/watch?v=HxgGW_ECu0w',
    });

    expect(model.youtubeVideoId, 'HxgGW_ECu0w');
    expect(model.videoUrl, 'https://www.youtube.com/watch?v=HxgGW_ECu0w');
  });

  test('aceita link de video fora do YouTube', () {
    final model = HelpVideoModel.fromMap({
      'id': 'externo',
      'title': 'Video externo',
      'description': 'Descricao',
      'video_url': 'https://vimeo.com/123456789',
    });

    expect(model.youtubeVideoId, isEmpty);
    expect(model.videoUrl, 'https://vimeo.com/123456789');
    expect(model.resolvedVideoUrl, 'https://vimeo.com/123456789');
    expect(model.resolvedThumbnailUrl, isEmpty);
  });

  test('nao trata URL externa em youtube_video_id como YouTube', () {
    final model = HelpVideoModel.fromMap({
      'id': 'externo',
      'title': 'Video externo',
      'description': 'Descricao',
      'video_url': 'https://vimeo.com/123456789',
      'youtube_video_id': 'https://vimeo.com/123456789',
    });

    expect(model.youtubeVideoId, isEmpty);
    expect(model.isYoutubeVideo, isFalse);
    expect(model.resolvedVideoUrl, 'https://vimeo.com/123456789');
  });

  test('le campo is_featured vindo do banco', () {
    final model = HelpVideoModel.fromMap({
      'id': 'demo',
      'title': 'Video demonstrativo',
      'youtube_video_id': 'HxgGW_ECu0w',
      'is_featured': true,
      'sort_order': 3,
    });

    expect(model.isFeatured, isTrue);
    expect(model.sortOrder, 3);
  });
}

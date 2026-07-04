alter table public.videos
  drop constraint if exists videos_youtube_video_id_not_empty;

alter table public.videos
  drop constraint if exists videos_video_url_not_empty;

alter table public.videos
  add constraint videos_video_url_not_empty
  check (length(trim(coalesce(video_url, ''))) > 0);

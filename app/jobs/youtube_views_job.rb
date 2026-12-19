class YoutubeViewsJob < ApplicationJob
  queue_as :default

  # The most videos YouTube answers for in one request
  BATCH_SIZE = 50

  def perform
    Episode.where(youtube_url: nil).where.not(youtube_views: nil)
      .update_all(youtube_views: nil, youtube_views_fetched_at: nil)
    Episode.where.not(youtube_url: nil).find_in_batches(batch_size: BATCH_SIZE) { |episodes| store_views(episodes) }
  end

  private

  # update_columns, because a view count must not depend on whether the rest of an episode is still valid
  def store_views(episodes)
    views = FetchYoutubeViews.call(video_ids: episodes.map(&:youtube_video_id))
    fetched_at = Time.current
    episodes.each do |episode|
      episode.update_columns(youtube_views: views[episode.youtube_video_id], youtube_views_fetched_at: fetched_at)
    end
  end
end

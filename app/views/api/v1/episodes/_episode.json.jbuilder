json.extract! episode, :id, :number, :slug, :title, :published_on, :active, :visible, :tags, :duration,
              :downloads_count, :youtube_url, :youtube_views, :youtube_views_fetched_at
json.preview_url EpisodePresenter.new(episode).episode_url

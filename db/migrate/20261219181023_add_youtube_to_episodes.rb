class AddYoutubeToEpisodes < ActiveRecord::Migration[8.1]
  def change
    add_column :episodes, :youtube_url, :string
    add_column :episodes, :youtube_views, :integer
    add_column :episodes, :youtube_views_fetched_at, :datetime
  end
end

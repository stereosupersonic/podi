module Admin
  class YoutubeViewsController < BaseController
    def create
      YoutubeViewsJob.perform_later
      redirect_to admin_episodes_path, notice: "Fetching the YouTube views of all episodes."
    end
  end
end

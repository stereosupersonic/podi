class FetchYoutubeViews < BaseService
  class Error < StandardError; end

  ENDPOINT = URI("https://www.googleapis.com/youtube/v3/videos")
  CONNECTION_OPTIONS = { use_ssl: true, open_timeout: 5, read_timeout: 10 }.freeze

  attr_accessor :video_ids

  # Returns the views per video id. YouTube leaves out deleted and private videos, so they are missing.
  def call
    videos.to_h { |video| [ video.fetch("id"), video.dig("statistics", "viewCount").to_i ] }
  end

  private

  def videos
    response = request
    unless response.is_a?(Net::HTTPSuccess)
      raise Error, "YouTube answered #{response.code}: #{error_message(response)}"
    end

    JSON.parse(response.body).fetch("items")
  end

  # The key goes in a header, so it never shows up in a logged URL.
  def request
    Net::HTTP.start(ENDPOINT.host, ENDPOINT.port, **CONNECTION_OPTIONS) do |http|
      http.get("#{ENDPOINT.path}?#{query}", "X-goog-api-key" => api_key)
    end
  end

  def query
    { part: "statistics", id: video_ids.join(",") }.to_query
  end

  def api_key
    ENV["YOUTUBE_API_KEY"].presence || raise(Error, "YOUTUBE_API_KEY is not set")
  end

  def error_message(response)
    JSON.parse(response.body).dig("error", "message")
  rescue JSON::ParserError
    response.body.to_s.truncate(200)
  end
end

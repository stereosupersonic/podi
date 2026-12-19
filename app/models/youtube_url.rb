class YoutubeUrl
  SHORT_LINK_HOST = "youtu.be".freeze
  HOSTS = [ "youtube.com", "www.youtube.com", "m.youtube.com", SHORT_LINK_HOST ].freeze
  VIDEO_PATH = %r{\A/(?:shorts|live|embed)/([^/]+)}
  VIDEO_ID = /\A[\w-]{11}\z/

  def initialize(url)
    @url = url.to_s
  end

  # Nil unless the URL links a single YouTube video.
  def video_id
    uri = URI.parse(@url)
    return unless uri.is_a?(URI::HTTP) && HOSTS.include?(uri.host)

    candidate = id_in(uri)
    candidate if VIDEO_ID.match?(candidate.to_s)
  rescue URI::InvalidURIError
    nil
  end

  private

  def id_in(uri)
    return uri.path.delete_prefix("/") if uri.host == SHORT_LINK_HOST

    Rack::Utils.parse_query(uri.query)["v"] || uri.path[VIDEO_PATH, 1]
  end
end

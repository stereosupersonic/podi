class BotDetector < BaseService
  # Bots DeviceDetector doesn't know, found in the download events.
  BOT_USER_AGENTS = /SOND-LinkCheck|GuzzleHttp|podchaser-language-downloader|PodcastFeedReader/i

  attr_accessor :user_agent

  def call
    DeviceDetector.new(user_agent).bot? || BOT_USER_AGENTS.match?(user_agent.to_s)
  end
end

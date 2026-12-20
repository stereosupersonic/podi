class Mp3EventJob < ApplicationJob
  # Bots DeviceDetector doesn't know, found in the download events.
  BOT_USER_AGENTS = /SOND-LinkCheck|GuzzleHttp|podchaser-language-downloader|PodcastFeedReader/i

  def perform(payload)
    episode = Episode.find payload[:episode_id]
    data = payload[:data]

    client = DeviceDetector.new(data[:user_agent])
    data[:client_name] = client.name
    data[:client_full_version] = client.full_version
    data[:client_os_name] = client.os_name
    data[:client_os_full_version] = client.os_full_version
    data[:client_device_name] = client.device_name
    data[:client_device_brand] = client.device_brand
    data[:client_device_type] = client.device_type
    data[:client_bot] = client.bot? || BOT_USER_AGENTS.match?(data[:user_agent].to_s)

    episode.increment! :downloads_count unless data[:client_bot]
    Event.create! data: data, episode: episode, downloaded_at: payload[:downloaded_at]
  end
end

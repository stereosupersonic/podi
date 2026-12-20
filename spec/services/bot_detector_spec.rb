require "rails_helper"

RSpec.describe BotDetector do
  it "recognises a bot DeviceDetector knows" do
    expect(described_class.call(user_agent: "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)"))
      .to be(true)
  end

  it "recognises the SOND link checker" do
    expect(described_class.call(user_agent: "SOND-LinkCheck/1.0 (+https://sond.com/link-check)")).to be(true)
  end

  it "recognises the Guzzle HTTP library" do
    expect(described_class.call(user_agent: "GuzzleHttp/7")).to be(true)
  end

  it "recognises the Podchaser language downloader" do
    expect(described_class.call(user_agent: "podchaser-language-downloader/1.0")).to be(true)
  end

  it "recognises a podcast feed reader" do
    expect(described_class.call(user_agent: "Mozilla/5.0 (compatible; PodcastFeedReader/1.0)")).to be(true)
  end

  context "with a podcast app" do
    it "is no bot" do
      expect(described_class.call(user_agent: "Podcasts/4027.110.2 CFNetwork/3896.100.1.2.1 Darwin/27.0.0")).to be(false)
    end
  end

  context "without a user agent" do
    it "is no bot" do
      expect(described_class.call(user_agent: nil)).to be(false)
    end
  end
end

require "rails_helper"

RSpec.describe FetchYoutubeViews do
  let(:http) { instance_double(Net::HTTP) }
  let(:request_path) { "/youtube/v3/videos?id=aaaaaaaaaaa%2Cbbbbbbbbbbb&part=statistics" }

  before do
    stub_const("ENV", ENV.to_h.merge("YOUTUBE_API_KEY" => "secret"))
    allow(Net::HTTP).to receive(:start)
      .with("www.googleapis.com", 443, use_ssl: true, open_timeout: 5, read_timeout: 10)
      .and_yield(http)
  end

  def youtube_answers(response_class, code, body)
    response = response_class.new("1.1", code, "")
    allow(response).to receive(:body).and_return(body)
    allow(http).to receive(:get).with(request_path, "X-goog-api-key" => "secret").and_return(response)
  end

  it "returns the views per video id" do
    youtube_answers Net::HTTPOK, "200", {
      items: [
        { id: "aaaaaaaaaaa", statistics: { viewCount: "1234" } },
        { id: "bbbbbbbbbbb", statistics: { viewCount: "5" } }
      ]
    }.to_json

    expect(described_class.call(video_ids: %w[aaaaaaaaaaa bbbbbbbbbbb]))
      .to eq("aaaaaaaaaaa" => 1234, "bbbbbbbbbbb" => 5)
  end

  context "with a video YouTube does not know" do
    it "leaves it out" do
      youtube_answers Net::HTTPOK, "200", { items: [ { id: "aaaaaaaaaaa", statistics: { viewCount: "1" } } ] }.to_json

      expect(described_class.call(video_ids: %w[aaaaaaaaaaa bbbbbbbbbbb])).to eq("aaaaaaaaaaa" => 1)
    end
  end

  context "when YouTube rejects the request" do
    it "raises with YouTube's message" do
      youtube_answers Net::HTTPForbidden, "403", { error: { message: "API key not valid" } }.to_json

      expect { described_class.call(video_ids: %w[aaaaaaaaaaa bbbbbbbbbbb]) }
        .to raise_error(FetchYoutubeViews::Error, "YouTube answered 403: API key not valid")
    end
  end

  context "when YouTube fails without a JSON body" do
    it "raises with the body" do
      youtube_answers Net::HTTPBadGateway, "502", "<html>Bad Gateway</html>"

      expect { described_class.call(video_ids: %w[aaaaaaaaaaa bbbbbbbbbbb]) }
        .to raise_error(FetchYoutubeViews::Error, "YouTube answered 502: <html>Bad Gateway</html>")
    end
  end

  context "without an API key" do
    it "raises" do
      stub_const("ENV", ENV.to_h.merge("YOUTUBE_API_KEY" => ""))

      expect { described_class.call(video_ids: %w[aaaaaaaaaaa]) }.to raise_error("YOUTUBE_API_KEY is not set")
    end
  end
end

require "jobs_helper"

RSpec.describe Mp3EventJob, type: :job do
  subject(:job) do
    described_class.perform_later payload
  end

  let!(:setting) { create(:setting) }
  let(:episode) { create(:episode) }
  let(:payload) do
    { data: {
        user_agent: "my ua",
        remote_ip: "127.0.0.2"
      },
      episode_id: episode.id,
      downloaded_at: Time.current }
  end

  it "queues the job" do
    expect { job }.to have_enqueued_job(described_class).on_queue("default")
  end

  it "creates an event without looking up geo data" do
    client = double(DeviceDetector,
                    name: "ios",
                    full_version: "test",
                    os_name: "macOS",
                    os_full_version: "",
                    device_name: "",
                    device_brand: "",
                    device_type: "",
                    bot?: false)
    expect(DeviceDetector).to receive(:new).with("my ua").and_return(client)
    expect(GeoDataJob).not_to receive(:perform_later)
    expect do
      perform_enqueued_jobs do
        job
      end
    end.to change(Event, :count).by 1
  end

  describe "counting downloads" do
    subject(:perform) { described_class.perform_now(payload.merge(data: { user_agent: user_agent, remote_ip: "127.0.0.2" })) }

    context "with a podcast app" do
      let(:user_agent) { "Podcasts/4027.110.2 CFNetwork/3896.100.1.2.1 Darwin/27.0.0" }

      it "counts the download", :aggregate_failures do
        expect { perform }.to change { episode.reload.downloads_count }.by(1)
        expect(Event.last.data["client_bot"]).to be(false)
      end
    end

    context "with a bot DeviceDetector knows" do
      let(:user_agent) { "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)" }

      it "stores the event as a bot without counting it", :aggregate_failures do
        expect { perform }.not_to(change { episode.reload.downloads_count })
        expect(Event.last.data["client_bot"]).to be(true)
      end
    end

    context "with the SOND link checker" do
      let(:user_agent) { "SOND-LinkCheck/1.0 (+https://sond.com/link-check)" }

      it "stores the event as a bot without counting it", :aggregate_failures do
        expect { perform }.not_to(change { episode.reload.downloads_count })
        expect(Event.last.data["client_bot"]).to be(true)
      end
    end

    context "with the Guzzle HTTP library" do
      let(:user_agent) { "GuzzleHttp/7" }

      it "does not count the download" do
        expect { perform }.not_to(change { episode.reload.downloads_count })
      end
    end

    context "with the Podchaser language downloader" do
      let(:user_agent) { "podchaser-language-downloader/1.0" }

      it "does not count the download" do
        expect { perform }.not_to(change { episode.reload.downloads_count })
      end
    end

    context "with a podcast feed reader" do
      let(:user_agent) { "Mozilla/5.0 (compatible; PodcastFeedReader/1.0)" }

      it "does not count the download" do
        expect { perform }.not_to(change { episode.reload.downloads_count })
      end
    end
  end
end

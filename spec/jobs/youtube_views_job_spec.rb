require "jobs_helper"

RSpec.describe YoutubeViewsJob, type: :job do
  subject(:perform) { described_class.perform_now }

  let!(:setting) { create(:setting) }

  it "queues the job" do
    expect { described_class.perform_later }.to have_enqueued_job(described_class).on_queue("default")
  end

  it "stores the views of every linked video", :aggregate_failures do
    first = create(:episode, number: 1, youtube_url: "https://youtu.be/aaaaaaaaaaa")
    second = create(:episode, number: 2, youtube_url: "https://www.youtube.com/watch?v=bbbbbbbbbbb")
    allow(FetchYoutubeViews).to receive(:call)
      .with(video_ids: %w[aaaaaaaaaaa bbbbbbbbbbb])
      .and_return("aaaaaaaaaaa" => 1234, "bbbbbbbbbbb" => 5)

    freeze_time do
      perform

      expect(first.reload).to have_attributes(youtube_views: 1234, youtube_views_fetched_at: Time.current)
      expect(second.reload).to have_attributes(youtube_views: 5, youtube_views_fetched_at: Time.current)
    end
  end

  it "asks YouTube for at most 50 videos at once" do
    stub_const("YoutubeViewsJob::BATCH_SIZE", 1)
    create(:episode, number: 1, youtube_url: "https://youtu.be/aaaaaaaaaaa")
    create(:episode, number: 2, youtube_url: "https://youtu.be/bbbbbbbbbbb")
    allow(FetchYoutubeViews).to receive(:call).and_return({})

    perform

    expect(FetchYoutubeViews).to have_received(:call).twice
  end

  context "with a video YouTube does not know any more" do
    it "clears its views" do
      episode = create(:episode, youtube_url: "https://youtu.be/aaaaaaaaaaa", youtube_views: 12)
      allow(FetchYoutubeViews).to receive(:call).and_return({})

      perform

      expect(episode.reload.youtube_views).to be_nil
    end
  end

  context "with an episode whose link was removed" do
    it "clears its views", :aggregate_failures do
      episode = create(:episode, youtube_views: 12, youtube_views_fetched_at: 1.day.ago)
      allow(FetchYoutubeViews).to receive(:call)

      perform

      expect(episode.reload).to have_attributes(youtube_views: nil, youtube_views_fetched_at: nil)
      expect(FetchYoutubeViews).not_to have_received(:call)
    end
  end
end

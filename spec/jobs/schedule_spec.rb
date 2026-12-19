require "rails_helper"

RSpec.describe "config/schedule.yml" do
  let(:schedule) { YAML.load_file(Rails.root.join("config/schedule.yml")) }

  describe "youtube_views" do
    let(:entry) { schedule.fetch("youtube_views") }

    it "runs YoutubeViewsJob through Active Job", :aggregate_failures do
      expect(entry.fetch("class").constantize).to eq(YoutubeViewsJob)
      expect(entry.fetch("active_job")).to be(true)
    end

    it "runs once a day at 5 in the morning" do
      expect(Fugit.parse_cron(entry.fetch("cron")).next_time(Time.zone.parse("2026-12-19 12:00 CET")).to_t)
        .to eq(Time.zone.parse("2026-12-20 05:00 CET"))
    end
  end
end

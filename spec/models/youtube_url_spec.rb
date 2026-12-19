require "rails_helper"

RSpec.describe YoutubeUrl do
  describe "#video_id" do
    it "reads the id from a watch URL" do
      expect(described_class.new("https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=42").video_id).to eq("dQw4w9WgXcQ")
    end

    it "reads the id from a short link" do
      expect(described_class.new("https://youtu.be/dQw4w9WgXcQ?si=abc").video_id).to eq("dQw4w9WgXcQ")
    end

    it "reads the id from a shorts URL" do
      expect(described_class.new("https://youtube.com/shorts/dQw4w9WgXcQ").video_id).to eq("dQw4w9WgXcQ")
    end

    it "reads the id from a live URL" do
      expect(described_class.new("https://m.youtube.com/live/dQw4w9WgXcQ").video_id).to eq("dQw4w9WgXcQ")
    end

    context "with a URL of another host" do
      it "is nil" do
        expect(described_class.new("https://vimeo.com/watch?v=dQw4w9WgXcQ").video_id).to be_nil
      end
    end

    context "with a YouTube URL that names no video" do
      it "is nil" do
        expect(described_class.new("https://www.youtube.com/@wartenberger").video_id).to be_nil
      end
    end

    context "with text that is no URL" do
      it "is nil" do
        expect(described_class.new("not a url at all").video_id).to be_nil
      end
    end

    context "without a URL" do
      it "is nil" do
        expect(described_class.new(nil).video_id).to be_nil
      end
    end
  end
end

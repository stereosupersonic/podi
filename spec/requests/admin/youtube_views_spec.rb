require "rails_helper"

RSpec.describe "admin YouTube views", type: :request do
  before { create(:setting) }

  describe "POST /admin/youtube_views" do
    context "when logged in as admin" do
      before do
        post "/login", params: { email: create(:user, :admin).email, password: LoginHelpers::DEFAULT_TEST_PASSWORD }
      end

      it "fetches the views of all episodes in the background", :aggregate_failures do
        expect { post "/admin/youtube_views" }.to have_enqueued_job(YoutubeViewsJob)
        expect(response).to redirect_to("/admin/episodes")
      end
    end

    context "when logged in as user" do
      before do
        post "/login", params: { email: create(:user).email, password: LoginHelpers::DEFAULT_TEST_PASSWORD }
      end

      it "denies access", :aggregate_failures do
        expect { post "/admin/youtube_views" }.not_to have_enqueued_job(YoutubeViewsJob)
        expect(flash[:alert]).to eq("Access Denied")
      end
    end

    context "when not logged in" do
      it "denies access", :aggregate_failures do
        expect { post "/admin/youtube_views" }.not_to have_enqueued_job(YoutubeViewsJob)
        expect(flash[:alert]).to eq("Access Denied")
      end
    end
  end
end

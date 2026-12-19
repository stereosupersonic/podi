require "capybara_helper"

describe "Administrate Episodes", type: :system do
  let!(:setting) { create(:setting) }
  let(:last_episode) { EpisodePresenter.new Episode.last }

  context "when logged in as admin" do
    let(:admin) { create(:user, :admin) }

    before { login_as admin }

    it "overview page" do
      episode = create(:episode, title: "Soli Wartenberg", number: 1)

      visit "/"
      click_on "Administration"
      expect(page).to have_selector "h1", text: "Episodes"

      expect(page).to have_table_with_exact_data([
                                                   [ "Published",
                                                     "Visible",
                                                     "RSS-Feed",
                                                     "Epsiode",
                                                     "Cover",
                                                     "Title",
                                                     "Size",
                                                     "Duration",
                                                     "Filename",
                                                     "Downloads",
                                                     "YouTube",
                                                     "Published on",
                                                     "",
                                                     "" ],
                                                   [ "",
                                                     "Yes",
                                                     "Yes",
                                                     "001",
                                                     "",
                                                     "Soli Wartenberg",
                                                     "51.4 KB",
                                                     "00:00:03",
                                                     "test-001.mp3",
                                                     "1",
                                                     "",
                                                     episode.published_on.strftime("%d.%m.%Y"),
                                                     "Edit",
                                                     "Show" ]
                                                 ])
    end

    it "create a new episode" do
      published_on = Date.current

      visit "/"
      click_on "Administration"

      click_on "Add"

      expect(page).to have_text "New Episode"
      expect(page).to have_no_field "Artwork url"

      click_on "Save"
      expect(page).to have_content "Title can't be blank"
      expect(page).to have_content "Description can't be blank"
      expect(page).to have_content "Published on can't be blank"
      expect(page).to have_content "Audio can't be blank"

      fill_in "Title", with: "Talk about shit"
      fill_in "Description", with: "more alk about shit"
      fill_in "Nodes", with: "* some thing"
      fill_in "Published on", with: published_on

      fill_in "Chapter marks", with: %(
        00:00:01 Intro
        00:00:41 Begrüßung der Mannschaft
        00:01:30 Vorstellung
      )

      attach_file "Audio", Rails.root.join("spec/fixtures/test-002.mp3")

      click_on "Save"
      perform_enqueued_jobs_now!

      expect(page).to have_content "Episode was successfully created."
      expect(page).to have_current_path "/admin/episodes"

      expect(last_episode.duration).to eq 8
      expect(last_episode.audio_size).to eq 114_031

      visit "/admin/episodes"
      expect(page).to have_table_with_exact_data([
                                                   [ "Published",
                                                     "Visible",
                                                     "RSS-Feed",
                                                     "Epsiode",
                                                     "Cover",
                                                     "Title",
                                                     "Size",
                                                     "Duration",
                                                     "Filename",
                                                     "Downloads",
                                                     "YouTube",
                                                     "Published on",
                                                     "",
                                                     "" ],
                                                   [ "Draft",
                                                     "Yes",
                                                     "Yes",
                                                     "001",
                                                     "",
                                                     "Talk about shit",
                                                     "111 KB",
                                                     "00:00:08",
                                                     "test-002.mp3",
                                                     "0",
                                                     "",
                                                     published_on.strftime("%d.%m.%Y"),
                                                     "Edit",
                                                     "Show" ]
                                                 ])
      expect(last_episode.active).to be(false)

      expect(last_episode.chapter_marks.squish).to eq %(00:00:01 Intro
        00:00:41 Begrüßung der Mannschaft
        00:01:30 Vorstellung).squish
    end

    it "rejects a cover that is not square" do
      episode = create(:episode)

      visit "/admin/episodes/#{episode.slug}/edit"
      attach_file "Image", Rails.root.join("spec/fixtures/image-1400x1120.png")
      click_on "Save"

      expect(page).to have_content "Image must be square (1:1), this image is 1400×1120 px"
    end

    it "edits a existin episode" do
      create(:episode, title: "balh", number: 1)
      episode2 = create(:episode, title: "foo", number: 2, description: "should be foo")

      visit "/"
      click_on "Administration"

      within "#episode-#{episode2.id}" do
        click_on "Edit"
      end

      expect(page).to have_text "Editing Episode"

      fill_in "Title", with: ""
      click_on "Save"

      expect(page).to have_content "Title can't be blank"

      fill_in "Title", with: "balh"
      fill_in "Nodes", with: "# my notes here *there*"

      click_on "Save"
      expect(page).to have_content "Title has already been taken"

      fill_in "Title", with: "test"
      fill_in "Nodes", with: "# my notes here *there*"
      uncheck "Visible"
      uncheck "Rss feed"
      fill_in "Published on", with: 1.day.ago
      fill_in "Description", with: "should be foo changed"
      fill_in "Chapter marks", with: %(
        00:00:01 Intro
        00:00:41 Begrüßung der Leute
        00:01:30 Bereitstellung
      )

      attach_file "Audio", Rails.root.join("spec/fixtures/test-002.mp3")
      # attach_file "Image", Rails.root.join("spec/fixtures/001-vorstellung.jpg")

      click_on "Save"
      perform_enqueued_jobs_now!

      expect(page).to have_content "Episode was successfully updated."
      expect(page).to have_current_path "/admin/episodes"

      expect(episode2.reload.duration).to eq 8
      expect(episode2.reload.audio_size).to eq 114_031

      visit "/admin/episodes"
      expect(page).to have_table_with_exact_data([
                                                   [ "Published",
                                                     "Visible",
                                                     "RSS-Feed",
                                                     "Epsiode",
                                                     "Cover",
                                                     "Title",
                                                     "Size",
                                                     "Duration",
                                                     "Filename",
                                                     "Downloads",
                                                     "YouTube",
                                                     "Published on",
                                                     "",
                                                     "" ],
                                                   [ "",
                                                     "No",
                                                     "No",
                                                     "002",
                                                     "",
                                                     "test",
                                                     "111 KB",
                                                     "00:00:08",
                                                     "test-002.mp3",
                                                     "1",
                                                     "",
                                                     1.day.ago.strftime("%d.%m.%Y"),
                                                     "Edit",
                                                     "Show" ],
                                                   [ "",
                                                     "Yes",
                                                     "Yes",
                                                     "001",
                                                     "",
                                                     "balh",
                                                     "51.4 KB",
                                                     "00:00:03",
                                                     "test-001.mp3",
                                                     "1",
                                                     "",
                                                     Time.current.strftime("%d.%m.%Y"),
                                                     "Edit",
                                                     "Show" ]
                                                 ])

      expect(episode2.reload.slug).to eq "002-test"
      expect(episode2.chapter_marks.squish).to eq %(00:00:01 Intro
        00:00:41 Begrüßung der Leute
        00:01:30 Bereitstellung).squish
    end

    it "links a YouTube video and fetches the views of all episodes", :aggregate_failures do
      episode = create(:episode, number: 1)

      visit "/admin/episodes/#{episode.slug}/edit"
      fill_in "Youtube url", with: "https://youtu.be/notavideo"
      click_on "Save"
      expect(page).to have_content "Youtube url is not a YouTube video URL"

      fill_in "Youtube url", with: "https://youtu.be/dQw4w9WgXcQ"
      click_on "Save"
      expect(page).to have_content "Episode was successfully updated."
      within("#episode-#{episode.id}") { expect(page).to have_link "not fetched", href: "https://youtu.be/dQw4w9WgXcQ" }

      allow(FetchYoutubeViews).to receive(:call).and_return("dQw4w9WgXcQ" => 12_345)
      click_on "Fetch all YouTube views"
      expect(page).to have_content "Fetching the YouTube views of all episodes."
      perform_enqueued_jobs_now!

      visit "/admin/episodes"
      within("#episode-#{episode.id}") { expect(page).to have_link "12,345", href: "https://youtu.be/dQw4w9WgXcQ" }
    end

    it "edits tags on an episode" do
      episode = create(:episode, title: "Tag Test", number: 1, tags: [ "Interview" ])

      visit "/admin/episodes"

      within "#episode-#{episode.id}" do
        click_on "Edit"
      end

      expect(page).to have_field("Tag list", with: "Interview")

      fill_in "Tag list", with: "Geschichte, Technik, Interview"
      click_on "Save"

      expect(page).to have_content "Episode was successfully updated."
      expect(episode.reload.tags).to eq([ "Geschichte", "Technik", "Interview" ])
    end
  end

  context "when logged in as user" do
    let(:user) { create(:user) }

    before { login_as user }

    it "does not have Adminstration link" do
      visit "/"

      expect(page).to have_no_link "Administration"
    end

    it "gets Access Denied for admin functions" do
      visit "/admin/episodes"
      expect(page).to have_content "Access Denied"
    end
  end

  context "when not logged in" do
    it "does not have Adminstration link" do
      visit "/"

      expect(page).to have_no_link "Administration"
    end

    it "gets Access Denied for admin functions" do
      visit "/admin/episodes"
      expect(page).to have_content "Access Denied"
    end

    it "hack: get redirected to episode when admin show page is called" do
      episode = create(:episode, title: "balh", number: 1)

      visit "/admin/episodes/#{episode.slug}"

      expect(page).to have_current_path("/episodes/#{episode.slug}")
    end
  end
end

require "rails_helper"

RSpec.describe EpisodeFeedPresenter, type: :model do
  let!(:setting) { create(:setting) }

  let!(:nodes) do
    <<~MARKDOWN
      * [link](https://test.com)
      * [link2](https://test.com)
    MARKDOWN
  end

  let!(:chapter_marks) do
    <<~MARKDOWN
      00:00:00.001 	Intro
      00:01:00.001 	Begrüßung
      00:04:34.001 	Outro
    MARKDOWN
  end

  let(:episode) { create(:episode, nodes: nodes, chapter_marks: chapter_marks) }
  let(:presenter) { described_class.new(episode) }

  it "generate a valid markdown chapter_list" do
    expect(presenter.chapter_list).to eq(
      <<~MARKDOWN.strip
        (00:00:00) Intro
        (00:01:00) Begrüßung
        (00:04:34) Outro
      MARKDOWN
    )
  end

  it "generate a valid html description" do
    expected_html = <<~HTML.strip
      <p>we talk about bikes and things</p>
      <br /><p>(00:00:00) Intro<br />
      (00:01:00) Begrüßung<br />
      (00:04:34) Outro</p>
      <br /><h3>Show Notes</h3>
      <ul>
      <li><a href="https://test.com">link</a></li>
      <li><a href="https://test.com">link2</a></li>
      </ul>
      <br />
      <h2>Kontakt</h2>
      <p>
        <br />
        <b>Schreibt uns!</b>
        <br />
        Schickt uns eure Themenwünsche und euer Feedback.<br />
        <a href='mailto:admin@wartenberger.de'>admin@wartenberger.de</a>
        <br />
        <br />
        <b>Folgt uns!</b>
        <br />
        Bleibt auf dem Laufenden über zukünftige Folgen
        <br />
        <a href='https://twitter.com/WartenbergerPod'>Twitter</a>
        <br />
        <a href='https://www.instagram.com/wartenbergerpodcast'>Instagram</a>
        <br />
        <a href='https://www.facebook.com/Wartenberger-Der-Podcast-102909105061563'>Facebook</a>
        <br />
        <a href='https://www.youtube.com/channel/UCfnC8JiraR8N8QUkqzDsQFg'>YouTube</a>
        <br />
      </p>
    HTML

    expect(presenter.description_with_show_notes_html.squish).to match_html(expected_html)
  end

  it "strips scripts, event handlers and javascript links from the html description", :aggregate_failures do
    # Saved without validation: rendering must stay safe for texts the link validation never saw.
    episode.update_columns(description: "<script>alert(1)</script><img src=x onerror=alert(2)>[link](javascript:alert(3))",
                           nodes: "<script>alert(4)</script>")

    html = presenter.description_with_show_notes_html

    expect(html).not_to include("<script>")
    expect(html).not_to include("onerror")
    expect(html).not_to include('href="javascript:')
  end

  it "generate a valid text description" do
    expected_text = <<~TEXT.strip
      we talk about bikes and things

      (00:00:00) Intro
      (00:01:00) Begrüßung
      (00:04:34) Outro

      Show Notes
      link (https://test.com)
      link2 (https://test.com)

      Kontakt
      Schreibt uns!
      Schickt uns eure Themenwünsche und euer Feedback.
      admin@wartenberger.de (mailto:admin@wartenberger.de)
      Folgt uns!
      Bleibt auf dem Laufenden über zukünftige Folgen
      Twitter (https://twitter.com/WartenbergerPod)
      Instagram (https://www.instagram.com/wartenbergerpodcast)
      Facebook (https://www.facebook.com/Wartenberger-Der-Podcast-102909105061563)
      YouTube (https://www.youtube.com/channel/UCfnC8JiraR8N8QUkqzDsQFg)
    TEXT

    expect(presenter.description_with_show_notes_text.strip).to eq(expected_text.strip)
  end

  it "keeps the plain text description within Apple's 4000 bytes", :aggregate_failures do
    # Saved without validation: episodes from before the feed size check can still be this long.
    episode.update_columns(description: "Grüße " * 1000)

    expect(presenter.description_with_show_notes_text.bytesize).to be <= 4000
    expect(presenter.description_with_show_notes_text).to be_valid_encoding
  end

  context "with show notes that make the description too long for Apple" do
    let(:nodes) { "* [Ein langer Link](https://www.wartenberger.de/#{'a' * 100})\n" * 40 }
    let(:show_notes_link) { "http://wartenberger.test.com/episodes/#{episode.slug}" }

    it "links the show notes on the website instead", :aggregate_failures do
      html = presenter.description_with_show_notes_html

      expect(html).to include(%(<h3>Show Notes</h3>\n\n<p><a href="#{show_notes_link}">#{show_notes_link}</a></p>))
      expect(html).not_to include("Ein langer Link")
      expect(html.bytesize).to be <= 4000
    end

    it "keeps the description, chapters and contact block", :aggregate_failures do
      html = presenter.description_with_show_notes_html

      expect(html).to include("we talk about bikes and things", "(00:01:00) Begrüßung", "<h2>Kontakt</h2>")
    end

    it "links the show notes in the plain text description too", :aggregate_failures do
      text = presenter.description_with_show_notes_text

      expect(text).to include(show_notes_link)
      expect(text).not_to include("Ein langer Link")
    end
  end

  context "without a Twitter URL in the settings" do
    before { setting.update!(twitter_url: "") }

    it "leaves Twitter out of the contact links", :aggregate_failures do
      expect(presenter.description_with_show_notes_html).not_to include("Twitter")
      expect(presenter.description_with_show_notes_text).not_to include("Twitter")
      expect(presenter.description_with_show_notes_html).to include("Instagram")
    end
  end
end

require "redcarpet/render_strip"
class EpisodeFeedPresenter < EpisodePresenter
  include ActionView::Helpers::SanitizeHelper

  SOCIAL_LINKS = { "Twitter" => :twitter_url, "Instagram" => :instagram_url,
                   "Facebook" => :facebook_url, "YouTube" => :youtube_url }.freeze
  # Apple shows at most this many bytes of an episode description.
  MAX_DESCRIPTION_BYTES = 4000

  delegate :author, to: :current_setting

  def artwork_url
    super(size: 1400)
  end

  def audio_type
    "audio/mpeg"
  end

  # File size in bytes
  def length
    o.audio_size
  end

  # Must never change, or podcast apps show the episode twice.
  def guid
    mp3_url
  end

  # Apple allows up to 4000 bytes and some HTML (<p>, <ol>, <ul>, <li>, <a>), wrapped in CDATA.
  # Show notes that don't fit are replaced by a link to the episode page.
  def description_with_show_notes_html
    (show_notes_fit? ? description_html(show_notes) : description_html(show_notes_link)).html_safe
  end

  # Apple allows up to 4000 bytes, and umlauts take two bytes each.
  def description_with_show_notes_text
    [].tap do |result|
      result << render_markdown_to_plain_text(o.description)
      result << render_markdown_to_plain_text(chapter_list) if chapter_marks.present?

      result << render_markdown_to_plain_text(show_notes_fit? ? show_notes : show_notes_link) if o.nodes.present?

      result << render_markdown_to_plain_text(stay_in_contact_markdown)
    end.join("\n").truncate_bytes(MAX_DESCRIPTION_BYTES)
  end

  def chapter_list
    sanitized_chapter_marks.join("\n")
  end

  def chapter_list_html
    sanitized_chapter_marks.join("<br />")
  end

  def show_notes
    [ "### Show Notes", o.nodes.presence ].join("\n")
  end

  def show_notes_link
    "### Show Notes\n[#{episode_url}](#{episode_url})"
  end

  def sanitized_chapter_marks
    @sanitized_chapter_marks ||= ConvertChaptersToText.call(chapters: o.chapter_marks)
  end

  def chapter_objects
    @chapter_objects ||= ConvertChapters.call(chapters: o.chapter_marks)
  end

  def stay_in_contact_html
    <<~HTML.strip
      <h2>Kontakt</h2>
      <p>
        <br />
        <b>Schreibt uns!</b>
        <br />
        Schickt uns eure Themenwünsche und euer Feedback.<br />
        <a href='mailto:#{current_setting.email}'>#{current_setting.email}</a>
        <br />
        <br />
        <b>Folgt uns!</b>
        <br />
        Bleibt auf dem Laufenden über zukünftige Folgen
        <br />
        #{social_links.map { |name, url| "<a href='#{url}'>#{name}</a>\n<br />" }.join("\n")}
      </p>
    HTML
  end

  def stay_in_contact_markdown
    <<~MARKDOWN.strip
      ## Kontakt

      **Schreibt uns!**
      Schickt uns eure Themenwünsche und euer Feedback.
      [#{current_setting.email}](mailto:#{current_setting.email})

      **Folgt uns!**
      Bleibt auf dem Laufenden über zukünftige Folgen
      #{social_links.map { |name, url| "[#{name}](#{url})" }.join("\n")}
    MARKDOWN
  end

  # Links without a URL in the settings would lead nowhere in podcast apps.
  def social_links
    SOCIAL_LINKS.filter_map do |name, attribute|
      url = current_setting.public_send(attribute)
      [ name, url ] if url.present?
    end
  end

  def pub_date
    o.published_on.to_date.rfc822
  end

  def number
    o.number.to_i
  end

  private

  def show_notes_fit?
    return @show_notes_fit if defined?(@show_notes_fit)

    @show_notes_fit = description_html(show_notes).bytesize <= MAX_DESCRIPTION_BYTES
  end

  def description_html(show_notes_markdown)
    [].tap do |result|
      result << render_markdown_to_html(o.description)
      result << render_markdown_to_html(chapter_list_html) if chapter_marks.present?

      result << render_markdown_to_html(show_notes_markdown) if o.nodes.present?

      result << stay_in_contact_html
    end.join("<br />")
  end

  def render_markdown_to_html(text)
    sanitize(markdown_processor.render(text), tags: ApplicationHelper::MARKDOWN_TAGS)
  end

  def render_markdown_to_plain_text(text)
    markdown_text_processor.render(text)
  end

  def markdown_processor
    @markdown_processor ||= Redcarpet::Markdown.new(Redcarpet::Render::HTML)
  end

  def markdown_text_processor
    @markdown_text_processor ||= Redcarpet::Markdown.new(Redcarpet::Render::StripDown, autolink: true, tables: true)
  end
end

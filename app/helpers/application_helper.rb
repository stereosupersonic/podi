module ApplicationHelper
  MARKDOWN_TAGS = (Rails::HTML5::SafeListSanitizer.allowed_tags.to_a + %w[table thead tbody tr th td]).freeze

  # date/time
  def format_date(date)
    date&.strftime("%d.%m.%Y").to_s
  end

  def format_datetime(datetime)
    datetime&.strftime("%d.%m.%Y %H:%M").to_s
  end

  def format_duration(seconds:)
    Time.at(seconds).utc.strftime("%H:%M:%S") if seconds.present?
  end

  # buttons
  def icon_tag(icon, options = {})
    html_class = "fa fa-#{icon} " + options[:class].to_s
    tag.i("&nbsp;".html_safe, class: html_class)
  end

  def button_with_icon(link, text, icon, options = {})
    options.reverse_merge! class: "btn btn-default"
    link_to icon_tag(icon) + text, link, options
  end

  def show_button(link, text = "Show", options = {})
    options.reverse_merge! class: "btn btn-info"
    button_with_icon link, text, "link", options
  end

  def add_button(link, text = "Add", options = {})
    options.reverse_merge! class: "btn btn-primary add-button"
    button_with_icon link, text, "plus", options
  end

  def edit_button(link, text = "Edit", options = {})
    options.reverse_merge! class: "btn btn-primary"
    button_with_icon link, text, "pencil-alt", options
  end

  def submit_button(text = "Save", options = {})
    options.reverse_merge! class: "btn btn-success", type: "submit"
    button_tag options do
      icon_tag(:check) + safe_join([ text ])
    end
  end

  def back_button(link = :back, text = "Back", options = {})
    options.reverse_merge! class: "btn btn-default"
    button_with_icon link, text, "arrow-left", options
  end

  def show_boolean_value(value)
    if value
      icon_tag :check, class: "text-success"
    else
      icon_tag :times, class: "text-danger"
    end
  end

  def render_markdown(text)
    return "" if text.blank?

    # Descriptions and show notes can come from API tokens, so rendered HTML is sanitized.
    sanitize(markdown_processor.render(text.to_s), tags: MARKDOWN_TAGS)
  end

  def markdown_processor
    @markdown_processor ||= Redcarpet::Markdown.new(Redcarpet::Render::HTML, autolink: true, tables: true)
  end

  # Open Graph wants language_TERRITORY (https://ogp.me/#optional), but the setting may be a bare "de".
  # The language code then doubles as the territory, except for English. A language whose country has
  # another code needs the region in the setting ("sv-SE").
  def og_locale(language_tag)
    language, _, territory = language_tag.downcase.partition(/[-_]/)
    territory = territory.presence || (language == "en" ? "us" : language)

    "#{language}_#{territory.upcase}"
  end
end

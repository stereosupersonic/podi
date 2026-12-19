# Measures the feed description exactly as podcast apps get it. Show notes that don't fit become a link,
# so only the description and chapters can still push it over Apple's limit.
class FeedDescriptionSizeValidator < ActiveModel::Validator
  def validate(episode)
    return if episode.description.blank?

    size = EpisodeFeedPresenter.new(episode).description_with_show_notes_html.bytesize
    limit = EpisodeFeedPresenter::MAX_DESCRIPTION_BYTES
    return if size <= limit

    episode.errors.add(:description, "makes the RSS feed description #{size} bytes, #{size - limit} more " \
                                     "than Apple allows (#{limit}). Shorten the description or the chapters")
  end
end

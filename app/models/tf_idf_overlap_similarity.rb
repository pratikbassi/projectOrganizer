# Flags a pair when titles are at least a little similar and contents confirm the match.
class TfIdfOverlapSimilarity < OverlapSimilarity
  TITLE_GATE = 0.20
  CONTENT_GATE = 0.35

  def self.content_for(ticket)
    [ ticket.description, *ticket.comments.map(&:body) ].compact_blank.join(" ")
  end

  def matches(ticket, candidates)
    tickets = [ ticket, *candidates ]
    corpus = corpus_for(ticket)
    title_vectors = TfIdf.vectors(tickets.map(&:title), counts: corpus&.dig(:titles), size: corpus&.dig(:size))
    content_vectors = TfIdf.vectors(tickets.map { self.class.content_for(it) }, counts: corpus&.dig(:contents), size: corpus&.dig(:size))
    ticket_title = title_vectors.first
    ticket_content = content_vectors.first

    candidates.filter_map.with_index do |other, index|
      next if TfIdf.cosine(ticket_title, title_vectors[index + 1]) < TITLE_GATE

      score = TfIdf.cosine(ticket_content, content_vectors[index + 1])
      { ticket: other, score: } if score >= CONTENT_GATE
    end
  end

  private
    def corpus_for(ticket)
      organization_id = ticket.team&.organization_id
      OverlapCorpus.for(organization_id) if organization_id
    end
end

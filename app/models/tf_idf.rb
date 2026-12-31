# Sparse TF-IDF vectors and cosine similarity for short ticket text.
class TfIdf
  STOPWORDS = %w[
    a an the and or of to for in on with is are be this that it as at by from
  ].freeze

  def self.tokenize(text)
    text.to_s.downcase.scan(/[a-z0-9]+/).reject { STOPWORDS.include?(it) }
  end

  def self.vectors(documents, counts: nil, size: nil)
    token_lists = documents.map { tokenize(it) }
    idf = counts ? corpus_idf(token_lists, counts, size) : inverse_document_frequency(token_lists)
    token_lists.map { normalize(term_frequency(it), idf) }
  end

  def self.cosine(left, right)
    return 0.0 if left.empty? || right.empty?

    left.sum { |term, weight| weight * right.fetch(term, 0.0) }
  end

  def self.inverse_document_frequency(token_lists)
    frequencies = Hash.new(0)
    token_lists.each { |tokens| tokens.uniq.each { |term| frequencies[term] += 1 } }
    corpus_idf(token_lists, frequencies, token_lists.size)
  end
  private_class_method :inverse_document_frequency

  def self.corpus_idf(token_lists, counts, size)
    token_lists.flatten.uniq.index_with { |term| Math.log((size + 1.0) / (counts.fetch(term, 0) + 1.0)) + 1.0 }
  end
  private_class_method :corpus_idf

  def self.term_frequency(tokens)
    tokens.tally
  end
  private_class_method :term_frequency

  def self.normalize(term_counts, idf)
    weights = term_counts.to_h { |term, count| [ term, count * idf.fetch(term, 0.0) ] }
    length = Math.sqrt(weights.values.sum { it * it })
    return {} if length.zero?

    weights.transform_values { it / length }
  end
  private_class_method :normalize
end

# Scores candidate tickets for overlap detection. Swap `.current` to replace the checker.
class OverlapSimilarity
  class << self
    attr_accessor :checker

    def current
      checker || TfIdfOverlapSimilarity.new
    end
  end

  def matches(_ticket, _candidates)
    raise NotImplementedError, "#{self.class} must return matching candidates"
  end
end

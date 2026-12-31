# Word counts for one organization, so a short candidate list does not change TF-IDF weights.
class OverlapCorpus
  def self.for(organization_id)
    Rails.cache.fetch([ "overlap-corpus", organization_id ], expires_in: 1.hour) { build(organization_id) }
  end

  def self.build(organization_id)
    titles, contents, size = Hash.new(0), Hash.new(0), 0
    Ticket.where(project: Project.active, team: Team.where(organization_id:)).includes(:comments).find_each do |ticket|
      size += 1
      TfIdf.tokenize(ticket.title).uniq.each { titles[it] += 1 }
      TfIdf.tokenize(TfIdfOverlapSimilarity.content_for(ticket)).uniq.each { contents[it] += 1 }
    end
    { size:, titles: titles.to_h, contents: contents.to_h }
  end
  private_class_method :build
end

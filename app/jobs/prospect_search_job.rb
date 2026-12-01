# Cherche les personnes a demarcher dans une entreprise (Prospects::Finder).
# La table prospect_searches fait foi : la page sonde le statut jusqu'a done ou failed.
class ProspectSearchJob < ApplicationJob
  queue_as :default

  discard_on ActiveRecord::RecordNotFound

  def perform(search_id, finder: Prospects.default_finder)
    search = ProspectSearch.find(search_id)
    return unless search.status == "pending"

    search.update!(status: "running")
    roles = search.roles.to_s.split(/[,;\n]/).map(&:squish).compact_blank
    result = finder.call(search.prospect, roles: roles)
    search.update!(status: "done", candidates: result[:candidates], warnings: result[:warnings], stats: result[:stats],
                   error: nil, finished_at: Time.current)
  rescue ActiveRecord::RecordNotFound
    raise
  rescue StandardError => e
    Rails.logger.error "[ProspectSearchJob] recherche ##{search_id} en echec : #{e.class}: #{e.message}"
    search&.update!(status: "failed", error: "Erreur inattendue (#{e.class.name})", finished_at: Time.current)
  end
end

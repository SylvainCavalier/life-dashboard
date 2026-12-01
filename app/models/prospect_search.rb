# == Schema Information
#
# Table name: prospect_searches
#
#  id          :bigint           not null, primary key
#  candidates  :jsonb            default([]), not null
#  error       :text
#  finished_at :datetime
#  roles       :string
#  stats       :jsonb            default({}), not null
#  status      :string           default("pending"), not null
#  warnings    :jsonb            default([]), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  prospect_id :bigint           not null
#
# Indexes
#
#  index_prospect_searches_on_prospect_id  (prospect_id)
#
# Foreign Keys
#
#  fk_rails_...  (prospect_id => prospects.id) ON DELETE => cascade
#

# Recherche des personnes a demarcher dans une entreprise de la liste (bouton
# « Chercher des prospects ») : dirigeants du registre, puis recherche web et
# extraction par Mistral (Prospects::Finder, dans ProspectSearchJob). Les candidats
# restent dans `candidates` jusqu'a la relecture : `confirm!` cree les Prospect
# cochés puis la recherche disparait. La table fait foi pour l'etat du job (sondage).
# == Schema Information
#
# Table name: prospect_searches
#
#  id          :bigint           not null, primary key
#  candidates  :jsonb            not null
#  error       :text
#  finished_at :datetime
#  roles       :string
#  stats       :jsonb            not null
#  status      :string           default("pending"), not null
#  warnings    :jsonb            not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  prospect_id :bigint           not null
#
# Indexes
#
#  index_prospect_searches_on_prospect_id  (prospect_id)
#
# Foreign Keys
#
#  fk_rails_...  (prospect_id => prospects.id) ON DELETE => cascade
#
class ProspectSearch < ApplicationRecord
  STATUSES = %w[pending running done failed].freeze
  STALE_AFTER = 7.days
  STUCK_AFTER = 10.minutes

  CANDIDATE_FIELDS = %w[name role email email_status phone linkedin_url source source_url notes].freeze

  belongs_to :prospect

  validates :status, inclusion: { in: STATUSES }
  validate :prospect_is_company

  scope :stale, -> { where(created_at: ...STALE_AFTER.ago) }

  def self.purge_stale!
    stale.find_each(&:destroy)
  end

  # Une recherche abandonnee en cours de route (dyno redemarre) ne bloque pas la suivante.
  def in_progress?
    status.in?(%w[pending running]) && updated_at > STUCK_AFTER.ago
  end

  def start!
    ProspectSearchJob.perform_later(id)
  end

  # `selected` : candidats coches, relus (CANDIDATE_FIELDS). Cree les personnes sous
  # l'entreprise ; renvoie la liste des Prospect crees.
  def confirm!(selected)
    transaction do
      created = Array(selected).map do |attrs|
        attrs = attrs.to_h.stringify_keys.slice(*CANDIDATE_FIELDS)
        prospect.people.create!(
          attrs.merge("kind" => "person", "prospect_list_id" => prospect.prospect_list_id,
                      "source" => attrs["source"].presence_in(Prospect::SOURCES) || "web",
                      "email_status" => attrs["email"].present? ? attrs["email_status"].presence_in(Prospect::EMAIL_STATUSES) : nil,
                      "collected_on" => Date.current)
        )
      end
      destroy!
      created
    end
  end

  def api_attributes
    {
      id: id, prospect_id: prospect_id, status: status, in_progress: in_progress?, roles: roles,
      candidates: candidates, warnings: warnings, stats: stats, error: error,
      created_at: created_at, finished_at: finished_at
    }
  end

  private

  def prospect_is_company
    errors.add(:prospect, "doit etre une entreprise") unless prospect&.company?
  end
end

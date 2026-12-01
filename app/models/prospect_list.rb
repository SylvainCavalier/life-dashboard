# == Schema Information
#
# Table name: prospect_lists
#
#  id           :bigint           not null, primary key
#  description  :text
#  name         :string           not null
#  target_roles :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  project_id   :bigint
#
# Indexes
#
#  index_prospect_lists_on_project_id  (project_id)
#
# Foreign Keys
#
#  fk_rails_...  (project_id => projects.id) ON DELETE => nullify
#

# Liste de prospects (page Prospects) : entreprises et personnes a demarcher pour un
# projet. `target_roles` = fonctions recherchees dans les entreprises de la liste
# (« DRH, responsable RH, juriste ») : c'est la cible du bouton « Chercher des
# prospects » (ProspectSearch).
# == Schema Information
#
# Table name: prospect_lists
#
#  id           :bigint           not null, primary key
#  description  :text
#  name         :string           not null
#  target_roles :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  project_id   :bigint
#
# Indexes
#
#  index_prospect_lists_on_project_id  (project_id)
#
# Foreign Keys
#
#  fk_rails_...  (project_id => projects.id) ON DELETE => nullify
#
class ProspectList < ApplicationRecord
  belongs_to :project, optional: true
  has_many :prospects, dependent: :destroy

  validates :name, presence: true, length: { maximum: 120 }
  validates :target_roles, length: { maximum: 300 }

  scope :ordered, -> { order(:name) }

  # « DRH, responsable RH ; juriste » -> ["DRH", "responsable RH", "juriste"]
  def target_role_list
    target_roles.to_s.split(/[,;\n]/).map(&:squish).compact_blank.uniq
  end

  def api_attributes
    counts = prospects.group(:kind).count
    {
      id: id, name: name, description: description, project_id: project_id, target_roles: target_roles,
      project: project && { id: project.id, name: project.name },
      companies_count: counts["company"].to_i, people_count: counts["person"].to_i,
      created_at: created_at
    }
  end
end

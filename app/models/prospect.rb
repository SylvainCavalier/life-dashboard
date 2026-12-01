# == Schema Information
#
# Table name: prospects
#
#  id                    :bigint           not null, primary key
#  activity              :string
#  address               :string
#  city                  :string
#  collected_on          :date
#  commercial_opposition :boolean          default(FALSE), not null
#  email                 :string
#  email_status          :string
#  headcount             :string
#  kind                  :string           default("company"), not null
#  linkedin_url          :string
#  naf_code              :string
#  name                  :string           not null
#  notes                 :text
#  phone                 :string
#  role                  :string
#  siren                 :string
#  siret                 :string
#  source                :string           default("manual"), not null
#  source_url            :string
#  status                :string           default("new"), not null
#  website               :string
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  contact_id            :bigint
#  parent_id             :bigint
#  prospect_list_id      :bigint           not null
#
# Indexes
#
#  index_prospects_on_contact_id        (contact_id)
#  index_prospects_on_parent_id         (parent_id)
#  index_prospects_on_prospect_list_id  (prospect_list_id)
#  index_prospects_on_siren             (siren)
#  index_prospects_on_status            (status)
#
# Foreign Keys
#
#  fk_rails_...  (contact_id => contacts.id) ON DELETE => nullify
#  fk_rails_...  (parent_id => prospects.id) ON DELETE => nullify
#  fk_rails_...  (prospect_list_id => prospect_lists.id) ON DELETE => cascade
#

# Un prospect d'une liste (page Prospects) : une entreprise ou une personne, avec les
# seules informations utiles pour la demarcher. Une personne trouvee dans une
# entreprise de la liste y est rattachee par `parent_id`.
#
# email_status : « verified » (saisi a la main ou trouve tel quel dans une source),
# « guessed » (deduit du format des adresses de l'entreprise, a verifier), vide sans email.
# `commercial_opposition` : l'entreprise s'est opposee a l'usage commercial de ses
# donnees au repertoire Sirene (repris de l'API Recherche d'entreprises).
# Convertir (Prospects::Converter) cree le Contact et sa fiche CRM, puis pose contact_id.
# == Schema Information
#
# Table name: prospects
#
#  id                    :bigint           not null, primary key
#  activity              :string
#  address               :string
#  city                  :string
#  collected_on          :date
#  commercial_opposition :boolean          default(FALSE), not null
#  email                 :string
#  email_status          :string
#  headcount             :string
#  kind                  :string           default("company"), not null
#  linkedin_url          :string
#  naf_code              :string
#  name                  :string           not null
#  notes                 :text
#  phone                 :string
#  role                  :string
#  siren                 :string
#  siret                 :string
#  source                :string           default("manual"), not null
#  source_url            :string
#  status                :string           default("new"), not null
#  website               :string
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  contact_id            :bigint
#  parent_id             :bigint
#  prospect_list_id      :bigint           not null
#
# Indexes
#
#  index_prospects_on_contact_id        (contact_id)
#  index_prospects_on_parent_id         (parent_id)
#  index_prospects_on_prospect_list_id  (prospect_list_id)
#  index_prospects_on_siren             (siren)
#  index_prospects_on_status            (status)
#
# Foreign Keys
#
#  fk_rails_...  (contact_id => contacts.id) ON DELETE => nullify
#  fk_rails_...  (parent_id => prospects.id) ON DELETE => nullify
#  fk_rails_...  (prospect_list_id => prospect_lists.id) ON DELETE => cascade
#
class Prospect < ApplicationRecord
  KINDS = %w[company person].freeze
  STATUSES = %w[new to_contact contacted converted discarded].freeze
  EMAIL_STATUSES = %w[verified guessed].freeze
  SOURCES = %w[manual registry web].freeze

  belongs_to :prospect_list
  belongs_to :parent, class_name: "Prospect", optional: true
  belongs_to :contact, optional: true
  has_many :people, class_name: "Prospect", foreign_key: :parent_id, dependent: :nullify, inverse_of: :parent
  has_many :prospect_searches, dependent: :destroy

  normalizes :email, with: ->(value) { value.to_s.strip.downcase.presence }
  normalizes :siren, :siret, with: ->(value) { value.to_s.gsub(/\s/, "").presence }
  normalizes :website, :linkedin_url, with: ->(value) { Prospect.normalize_url(value) }

  before_validation :sync_email_status
  before_validation :inherit_list_from_parent

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }
  validates :source, inclusion: { in: SOURCES }
  validates :email_status, inclusion: { in: EMAIL_STATUSES }, allow_nil: true
  validates :name, presence: true, length: { maximum: 200 }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_nil: true
  validates :siren, format: { with: /\A\d{9}\z/, message: "doit compter 9 chiffres" }, allow_nil: true
  validates :siret, format: { with: /\A\d{14}\z/, message: "doit compter 14 chiffres" }, allow_nil: true
  validate :parent_is_company

  scope :companies, -> { where(kind: "company") }
  scope :people_only, -> { where(kind: "person") }
  scope :ordered, -> { order(Arel.sql("LOWER(name)")) }

  def self.normalize_url(value)
    value = value.to_s.strip
    return nil if value.blank?

    value.match?(%r{\Ahttps?://}i) ? value : "https://#{value}"
  end

  def company? = kind == "company"
  def person? = kind == "person"
  def converted? = contact_id.present?

  # Nom de domaine du site (« michelin.com »), pour deviner le format des emails.
  def email_domain
    return email.split("@").last if company? && email.present? && website.blank?

    URI.parse(website.to_s).host.to_s.sub(/\Awww\./, "").presence
  rescue URI::InvalidURIError
    nil
  end

  # Entreprise de rattachement : la sienne pour une personne, elle-meme pour une entreprise.
  def company_name
    company? ? name : parent&.name
  end

  def latest_search
    prospect_searches.max_by(&:created_at)
  end

  def api_attributes
    search = company? ? latest_search : nil
    as_json(except: %i[updated_at]).merge(
      "parent_name" => parent&.name,
      "contact" => contact && { id: contact.id, name: [contact.first_name, contact.last_name].compact_blank.join(" ") },
      "search" => search && { id: search.id, status: search.status, in_progress: search.in_progress?,
                              candidates_count: search.candidates.size }
    )
  end

  private

  def sync_email_status
    self.email_status = nil if email.blank?
    self.email_status ||= "verified" if email.present?
  end

  def inherit_list_from_parent
    self.prospect_list_id ||= parent&.prospect_list_id
  end

  def parent_is_company
    return if parent.nil?

    errors.add(:parent, "doit etre une entreprise") unless parent.company? && parent.id != id
    errors.add(:kind, "une entreprise ne se rattache pas a une autre") if company?
  end
end

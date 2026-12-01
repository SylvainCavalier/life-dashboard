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
FactoryBot.define do
  factory :prospect_list do
    name { "DRH de PME" }
    target_roles { "DRH, responsable RH" }
  end

  factory :prospect do
    prospect_list
    kind { "company" }
    name { "Acme" }

    trait :person do
      kind { "person" }
      name { "Jeanne Martin" }
      role { "DRH" }
    end
  end
end

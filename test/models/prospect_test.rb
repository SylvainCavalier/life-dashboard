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
require "test_helper"

class ProspectTest < ActiveSupport::TestCase
  test "normalise email, site et SIREN, et pose le statut de l'email" do
    prospect = create(:prospect, email: " Contact@Acme.FR ", website: "www.acme.fr", siren: "123 456 789")
    assert_equal "contact@acme.fr", prospect.email
    assert_equal "verified", prospect.email_status
    assert_equal "https://www.acme.fr", prospect.website
    assert_equal "acme.fr", prospect.email_domain
    assert_equal "123456789", prospect.siren

    prospect.update!(email: "")
    assert_nil prospect.email_status
  end

  test "une personne se rattache a une entreprise de la liste et en herite la liste" do
    company = create(:prospect)
    person = Prospect.create!(kind: "person", name: "Jeanne Martin", parent: company)
    assert_equal company.prospect_list_id, person.prospect_list_id
    assert_equal "Acme", person.company_name

    other = Prospect.new(kind: "person", name: "X", parent: person, prospect_list: company.prospect_list)
    assert_not other.valid?
    assert other.errors[:parent].any?
  end

  test "refuse un SIREN mal forme et un statut inconnu" do
    prospect = build(:prospect, siren: "12345", status: "perdu")
    assert_not prospect.valid?
    assert prospect.errors[:siren].any?
    assert prospect.errors[:status].any?
  end

  test "les fonctions visees d'une liste" do
    list = build(:prospect_list, target_roles: "DRH, responsable RH ;juriste\n DRH")
    assert_equal ["DRH", "responsable RH", "juriste"], list.target_role_list
  end
end

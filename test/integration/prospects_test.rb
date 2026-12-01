require "test_helper"
require "minitest/mock"

class ProspectsTest < ActionDispatch::IntegrationTest
  JSON_HEADERS = { "Content-Type" => "application/json", "Accept" => "application/json" }.freeze
  ACCEPT_JSON = { "Accept" => "application/json" }.freeze

  class FakeFinder
    def initialize(result = nil, error: nil)
      @result = result
      @error = error
    end

    def call(_company, roles:)
      raise @error if @error

      @result.merge(stats: { "roles" => roles })
    end
  end

  class FakeRegistry
    def search(query, limit:) = [{ siren: "123456789", name: query.upcase, leaders: [], limit: limit }]
  end

  setup do
    sign_in_owner
    @project = Project.create!(name: "Prudo", category: "business")
    @list = create(:prospect_list, project: @project)
  end

  test "listes : creation, compteurs, modification, suppression" do
    post api_prospect_lists_path, params: { prospect_list: { name: "Avocats", target_roles: "associé" } }.to_json, headers: JSON_HEADERS
    assert_response :created
    created = response.parsed_body
    create(:prospect, prospect_list_id: created["id"])

    get api_prospect_lists_path, headers: ACCEPT_JSON
    avocats = response.parsed_body.find { |l| l["id"] == created["id"] }
    assert_equal [1, 0], avocats.values_at("companies_count", "people_count")

    patch api_prospect_list_path(created["id"]), params: { prospect_list: { name: "" } }.to_json, headers: JSON_HEADERS
    assert_response :unprocessable_entity

    assert_difference ["ProspectList.count", "Prospect.count"], -1 do
      delete api_prospect_list_path(created["id"]), headers: ACCEPT_JSON
    end
  end

  test "prospects : creation, filtre par liste, mise a jour" do
    other = create(:prospect)
    post api_prospects_path,
         params: { prospect: { prospect_list_id: @list.id, kind: "company", name: "Acme", siren: "123456789", email: "" } }.to_json,
         headers: JSON_HEADERS
    assert_response :created
    company = response.parsed_body
    assert_equal Date.current.to_s, company["collected_on"]
    assert_nil company["email_status"]

    get api_prospects_path(prospect_list_id: @list.id), headers: ACCEPT_JSON
    assert_equal [company["id"]], response.parsed_body.map { |p| p["id"] }
    assert_not_includes response.parsed_body.map { |p| p["id"] }, other.id

    patch api_prospect_path(company["id"]), params: { prospect: { status: "to_contact" } }.to_json, headers: JSON_HEADERS
    assert_equal "to_contact", response.parsed_body["status"]
  end

  test "recherche au registre" do
    Prospects::Registry.stub(:new, FakeRegistry.new) do
      get lookup_api_prospects_path(q: "acme"), headers: ACCEPT_JSON
    end
    assert_response :success
    assert_equal "ACME", response.parsed_body.first["name"]
  end

  test "recherche de prospects : lancement, job, confirmation des candidats coches" do
    company = create(:prospect, prospect_list: @list, name: "Acme")
    assert_enqueued_with(job: ProspectSearchJob) do
      post api_prospect_searches_path, params: { prospect_id: company.id, roles: "DRH, juriste" }.to_json, headers: JSON_HEADERS
    end
    assert_response :created
    search_id = response.parsed_body["id"]

    # Une recherche en cours est reprise plutot que doublee.
    post api_prospect_searches_path, params: { prospect_id: company.id }.to_json, headers: JSON_HEADERS
    assert_equal search_id, response.parsed_body["id"]

    candidates = [{ "name" => "Jeanne Martin", "role" => "DRH", "email" => "j.martin@acme.fr", "email_status" => "guessed",
                    "source" => "web", "source_url" => "https://acme.fr/equipe", "matches_target" => true }]
    ProspectSearchJob.perform_now(search_id, finder: FakeFinder.new({ candidates: candidates, warnings: ["!"] }))

    get api_prospect_search_path(search_id), headers: ACCEPT_JSON
    json = response.parsed_body
    assert_equal "done", json["status"]
    assert_equal({ "roles" => ["DRH", "juriste"] }, json["stats"])

    assert_difference "Prospect.count", 1 do
      post confirm_api_prospect_search_path(search_id), params: { candidates: candidates }.to_json, headers: JSON_HEADERS
    end
    assert_response :created
    person = company.people.first
    assert_equal ["person", "DRH", "guessed", @list.id, "web"],
                 [person.kind, person.role, person.email_status, person.prospect_list_id, person.source]
    assert_not ProspectSearch.exists?(search_id)
  end

  test "un job en echec laisse un message" do
    search = create(:prospect, prospect_list: @list).prospect_searches.create!
    ProspectSearchJob.perform_now(search.id, finder: FakeFinder.new(error: RuntimeError.new("boom")))
    assert_equal "failed", search.reload.status
    assert_match "RuntimeError", search.error
  end

  test "une personne ne se cherche pas" do
    person = create(:prospect, :person, prospect_list: @list)
    post api_prospect_searches_path, params: { prospect_id: person.id }.to_json, headers: JSON_HEADERS
    assert_response :unprocessable_entity
  end

  test "conversion : contact prospect, fiche CRM, lien au projet, contact existant repris" do
    company = create(:prospect, prospect_list: @list, name: "Acme", website: "acme.fr", city: "Lyon")
    jeanne = create(:prospect, :person, parent: company, prospect_list: @list, email: "j.martin@acme.fr",
                                        email_status: "guessed", linkedin_url: "linkedin.com/in/jm")
    known = Contact.create!(first_name: "Paul", last_name: "Roux", email: "paul@acme.fr")
    paul = create(:prospect, :person, parent: company, prospect_list: @list, name: "Paul Roux", email: "paul@acme.fr")

    assert_difference -> { Contact.count } => 1, -> { CrmProfile.count } => 2, -> { ProjectContact.count } => 2 do
      post convert_api_prospects_path, params: { ids: [jeanne.id, paul.id] }.to_json, headers: JSON_HEADERS
    end
    assert_response :success
    results = response.parsed_body["results"].index_by { |r| r["prospect_id"] }
    assert results[jeanne.id]["created"]
    assert_not results[paul.id]["created"]
    assert_equal known.id, results[paul.id]["contact_id"]

    contact = jeanne.reload.contact
    assert_equal ["Jeanne", "Martin", "prospect", nil, "DRH - Acme", "Lyon"],
                 [contact.first_name, contact.last_name, contact.relationship_type, contact.email, contact.occupation, contact.city]
    assert_match "Email supposé (non vérifié) : j.martin@acme.fr", contact.notes
    assert_equal "https://linkedin.com/in/jm", contact.social_linkedin
    assert_equal "converted", jeanne.status
    assert_equal "DRH", @project.project_contacts.find_by(contact: contact).role
  end
end

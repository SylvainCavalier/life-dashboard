require "test_helper"

class Prospects::FinderTest < ActiveSupport::TestCase
  class FakeRegistry
    def initialize(record) = @record = record
    def find(_siren) = @record
  end

  class FakeWebSearch
    def initialize(sources) = @sources = sources
    def call(*, **) = [@sources, []]
  end

  class FakeExtractor
    def initialize(people) = @people = people
    def call(**) = @people
  end

  SOURCES = [
    { url: "https://acme.fr/equipe", title: "L'équipe Acme",
      text: "Jeanne Martin, directrice des ressources humaines (j.martin@acme.fr, 01 23 45 67 89). Luc Petit, comptable." },
    { url: "https://fr.linkedin.com/in/paul-roux", title: "Paul Roux - Responsable RH - Acme | LinkedIn",
      text: "Paul Roux - Responsable RH - Acme. Contact : paul.roux@gmail.com" }
  ].freeze

  def person(name, role, source, email: "", phone: "", target: true)
    { "name" => name, "role" => role, "email" => email, "phone" => phone, "linkedin_url" => "",
      "source" => source, "evidence" => "...", "matches_target" => target }
  end

  setup do
    ENV["TAVILY_API_KEY"] = "test"
    @previous_mistral = ENV["MISTRAL_API_KEY"]
    ENV["MISTRAL_API_KEY"] = "test"
    @company = create(:prospect, name: "Acme", siren: "123456789", website: "acme.fr")
  end

  teardown do
    ENV.delete("TAVILY_API_KEY")
    ENV["MISTRAL_API_KEY"] = @previous_mistral
  end

  def finder(people, leaders: [{ name: "Jean Dupont", role: "Président", source_url: "https://registre/1" }])
    Prospects::Finder.new(
      registry: FakeRegistry.new({ leaders: leaders, commercial_opposition: false }),
      web_search: FakeWebSearch.new(SOURCES), extractor: FakeExtractor.new(people)
    )
  end

  test "ne garde que ce que les sources contiennent et suppose les emails manquants" do
    people = [
      person("Jeanne Martin", "DRH", 1, email: "j.martin@acme.fr", phone: "01 23 45 67 89"),
      person("Paul Roux", "Responsable RH", 2, email: "paul.roux@gmail.com"),
      person("Sophie Inventee", "DRH", 1),                       # absente de la source citee
      person("Luc Petit", "Comptable", 1, email: "luc@acme.fr", target: false), # email absent de la source
      person("Marc Fantome", "DRH", 9)                            # source inexistante
    ]
    result = finder(people).call(@company, roles: ["DRH", "responsable RH"])
    by_name = result[:candidates].index_by { |c| c["name"] }

    assert_equal ["Jeanne Martin", "Paul Roux", "Jean Dupont", "Luc Petit"], result[:candidates].map { |c| c["name"] }
    assert_equal({ "registry" => 1, "web_sources" => 2, "web_people" => 3, "rejected" => 2 }, result[:stats])

    assert_equal ["j.martin@acme.fr", "verified"], by_name["Jeanne Martin"].values_at("email", "email_status")
    assert_equal "01 23 45 67 89", by_name["Jeanne Martin"]["phone"]
    # Adresse personnelle ecartee, puis email suppose au format de l'entreprise (initiale.nom).
    assert_equal ["p.roux@acme.fr", "guessed"], by_name["Paul Roux"].values_at("email", "email_status")
    assert_equal "https://fr.linkedin.com/in/paul-roux", by_name["Paul Roux"]["linkedin_url"]
    assert_equal ["l.petit@acme.fr", "guessed"], by_name["Luc Petit"].values_at("email", "email_status")
    assert_equal "registry", by_name["Jean Dupont"]["source"]
    assert_not by_name["Jean Dupont"]["matches_target"]
  end

  test "fusionne une personne vue au registre et sur le web, et ecarte les prospects deja connus" do
    create(:prospect, :person, name: "Luc Petit", parent: @company)
    contact = Contact.create!(first_name: "Jeanne", last_name: "Martin")
    people = [person("Jeanne Martin", "DRH", 1, email: "j.martin@acme.fr"), person("Luc Petit", "Comptable", 1, target: false)]
    result = finder(people, leaders: [{ name: "Jeanne MARTIN", role: "Directrice générale", source_url: "https://registre/1" }])
             .call(@company, roles: ["DRH"])

    assert_equal ["Jeanne MARTIN"], result[:candidates].map { |c| c["name"] }
    jeanne = result[:candidates].first
    assert_equal "registry", jeanne["source"]
    assert_equal "j.martin@acme.fr", jeanne["email"]
    assert jeanne["matches_target"]
    assert_equal contact.id, jeanne["existing_contact_id"]
  end

  test "sans SIREN ni recherche web : avertissements, pas d'echec" do
    ENV.delete("TAVILY_API_KEY")
    @company.update!(siren: nil)
    result = finder([]).call(@company, roles: [])
    assert_empty result[:candidates]
    assert_equal 2, result[:warnings].size
  end
end

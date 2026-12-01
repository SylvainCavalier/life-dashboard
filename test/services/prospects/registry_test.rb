require "test_helper"

class Prospects::RegistryTest < ActiveSupport::TestCase
  RAW = {
    "siren" => "794949917", "nom_complet" => "LE WAGON", "activite_principale" => "85.59A",
    "tranche_effectif_salarie" => "12", "etat_administratif" => "A", "opposition_diffusion_commerciale" => true,
    "siege" => { "siret" => "79494991700023", "adresse" => "24 RUE LOUIS BLANC 75010 PARIS",
                 "libelle_commune" => "PARIS", "code_postal" => "75010" },
    "dirigeants" => [
      { "type_dirigeant" => "personne physique", "nom" => "DUPONT", "prenoms" => "JEAN-MARC PIERRE", "qualite" => "Président" },
      { "type_dirigeant" => "personne physique", "nom" => "MARTIN", "prenoms" => "LUC", "qualite" => "Commissaire aux comptes titulaire" },
      { "type_dirigeant" => "personne morale", "denomination" => "HOLDING", "qualite" => "Président" }
    ]
  }.freeze

  class FakeHttp
    attr_reader :params

    def initialize(results) = @results = results

    def get(_url, params:, **)
      @params = params
      { "results" => @results }.to_json
    end
  end

  test "range une entreprise du registre et ses dirigeants personnes physiques" do
    company = Prospects::Registry.company(RAW)
    assert_equal "LE WAGON", company[:name]
    assert_equal "Enseignement", company[:activity]
    assert_equal "20 à 49 salariés", company[:headcount]
    assert_equal "Paris", company[:city]
    assert company[:commercial_opposition]
    assert_equal [{ name: "Jean-Marc Dupont", role: "Président",
                    source_url: "https://annuaire-entreprises.data.gouv.fr/dirigeants/794949917" }], company[:leaders]
  end

  test "find ne garde que le SIREN demande" do
    http = FakeHttp.new([RAW.merge("siren" => "111111111"), RAW])
    assert_equal "794949917", Prospects::Registry.new(http: http).find("794 949 917")[:siren]
    assert_equal "794949917", http.params[:q]
    assert_nil Prospects::Registry.new(http: FakeHttp.new([])).find("794949917")
    assert_equal [], Prospects::Registry.new(http: http).search("a")
  end
end

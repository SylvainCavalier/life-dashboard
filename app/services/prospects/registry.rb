module Prospects
  # API Recherche d'entreprises (https://recherche-entreprises.api.gouv.fr), le service
  # derriere annuaire-entreprises.data.gouv.fr : gratuite, sans cle, 7 appels/s.
  # Meilleure que l'API Sirene de l'INSEE pour chercher par nom, et elle donne les
  # dirigeants inscrits au registre (RNE). Les entreprises en diffusion partielle ne
  # renvoient pas leurs dirigeants personnes physiques : on n'insiste pas.
  class Registry
    ENDPOINT = "https://recherche-entreprises.api.gouv.fr/search".freeze
    PUBLIC_PAGE = "https://annuaire-entreprises.data.gouv.fr/entreprise/%s".freeze
    DIRIGEANTS_PAGE = "https://annuaire-entreprises.data.gouv.fr/dirigeants/%s".freeze

    def initialize(http: Sentinel::Http)
      @http = http
    end

    # Entreprises correspondant a un nom (ou un SIREN/SIRET), actives d'abord.
    def search(query, limit: 8)
      query = query.to_s.squish
      return [] if query.length < 2

      results(q: query, per_page: limit.clamp(1, 25)).map { |raw| self.class.company(raw) }
                                                    .sort_by { |company| company[:active] ? 0 : 1 }
    end

    # Fiche d'une entreprise par son SIREN, avec ses dirigeants ; nil si inconnue.
    def find(siren)
      siren = siren.to_s.gsub(/\D/, "")[0, 9]
      return nil unless siren.length == 9

      raw = results(q: siren, per_page: 1).find { |entry| entry["siren"] == siren }
      raw && self.class.company(raw)
    end

    def self.company(raw)
      siege = raw["siege"] || {}
      naf = raw["activite_principale"].presence || siege["activite_principale"]
      {
        siren: raw["siren"],
        siret: siege["siret"],
        name: raw["nom_complet"].presence || raw["nom_raison_sociale"],
        naf_code: naf,
        activity: Naf.label(naf),
        headcount: Naf.headcount(raw["tranche_effectif_salarie"]),
        category: raw["categorie_entreprise"],
        address: siege["adresse"],
        city: siege["libelle_commune"].presence && Prospects.titleize_name(siege["libelle_commune"]),
        postal_code: siege["code_postal"],
        created_on: raw["date_creation"],
        active: raw["etat_administratif"] == "A",
        commercial_opposition: raw["opposition_diffusion_commerciale"] == true,
        url: format(PUBLIC_PAGE, raw["siren"]),
        leaders: leaders(raw)
      }
    end

    # Qualites inscrites au registre qui ne sont pas des dirigeants a demarcher.
    NOT_LEADERS = /commissaire aux comptes|liquidateur|mandataire judiciaire|administrateur judiciaire/i

    # Dirigeants personnes physiques : « Fabien Brosse », qualite telle qu'au registre.
    def self.leaders(raw)
      Array(raw["dirigeants"]).filter_map do |leader|
        next unless leader["type_dirigeant"] == "personne physique" && leader["nom"].present?
        next if leader["qualite"].to_s.match?(NOT_LEADERS)

        first_name = leader["prenoms"].to_s.split(/\s+/).first
        { name: Prospects.titleize_name([first_name, leader["nom"]].compact_blank.join(" ")),
          role: leader["qualite"].to_s.squish.presence || "Dirigeant",
          source_url: format(DIRIGEANTS_PAGE, raw["siren"]) }
      end
    end

    private

    def results(params)
      body = @http.get(ENDPOINT, params: params, headers: { "Accept" => "application/json" }, timeout: 15)
      JSON.parse(body.dup.force_encoding(Encoding::UTF_8))["results"] || []
    rescue Sentinel::Http::Error, JSON::ParserError => e
      raise Error, "Registre des entreprises injoignable : #{e.message.truncate(200)}"
    end
  end
end

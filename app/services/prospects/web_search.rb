module Prospects
  # Recherche Tavily des personnes en poste dans une entreprise : une requete par
  # fonction visee (trois au plus) et une requete generale sur l'equipe dirigeante.
  # Tavily renvoie le texte des pages (`include_raw_content`) : pas de navigateur ni de
  # crawl a heberger. LinkedIn ne livre que l'extrait du resultat (« Prenom Nom - DRH -
  # Entreprise | LinkedIn »), ce qui suffit a reperer une personne et son profil.
  class WebSearch
    ENDPOINT = "https://api.tavily.com/search".freeze
    MAX_ROLES = 3
    RESULTS_PER_QUERY = 6
    MAX_SOURCES = 14
    MAX_CHARS_PER_SOURCE = 6_000

    def initialize(http: Sentinel::Http, api_key: ENV["TAVILY_API_KEY"])
      @http = http
      @api_key = api_key
    end

    def configured?
      @api_key.present?
    end

    def queries(company_name, roles, city: nil)
      name = %("#{company_name.to_s.squish}")
      list = roles.first(MAX_ROLES).map { |role| "#{name} #{role}" }
      list << [name, "équipe direction dirigeants", city].compact_blank.join(" ")
      list.uniq
    end

    # Renvoie [sources, erreurs]. Source : { url:, title:, text: }. Une requete en
    # echec n'empeche pas les autres.
    def call(company_name, roles, city: nil)
      raise Error, "TAVILY_API_KEY absente" unless configured?

      sources = {}
      errors = []
      queries(company_name, roles, city: city).each do |query|
        search(query).each do |result|
          url = result["url"].to_s
          next if url.blank? || sources.key?(url) || sources.size >= MAX_SOURCES

          text = [result["title"], result["content"], result["raw_content"]].compact_blank.join("\n").squish
          sources[url] = { url: url, title: result["title"].to_s.squish, text: text.truncate(MAX_CHARS_PER_SOURCE) }
        end
      rescue Sentinel::Http::Error, JSON::ParserError => e
        errors << "Recherche web « #{query} » : #{e.message.truncate(200)}"
      end
      [sources.values, errors]
    end

    private

    def search(query)
      body = @http.post_json(
        ENDPOINT,
        { query: query, topic: "general", search_depth: "basic", max_results: RESULTS_PER_QUERY, include_raw_content: true },
        headers: { "Authorization" => "Bearer #{@api_key}" }, timeout: 60
      )
      JSON.parse(body.dup.force_encoding(Encoding::UTF_8))["results"] || []
    end
  end
end

module Prospects
  # Pages trouvees par WebSearch -> personnes en poste dans l'entreprise, par un appel
  # de chat Mistral en JSON Schema strict. Le modele cite la source (numero) et un
  # extrait ; Finder ecarte ensuite tout nom, email ou profil absent de la source citee.
  class Extractor
    DEFAULT_MODEL = "mistral-medium-latest".freeze
    BASE_URL = "https://api.mistral.ai".freeze
    TIMEOUT = 120

    SCHEMA = {
      type: "object",
      properties: {
        "people" => {
          type: "array",
          items: {
            type: "object",
            properties: {
              "name" => { type: "string" }, "role" => { type: "string" }, "email" => { type: "string" },
              "phone" => { type: "string" }, "linkedin_url" => { type: "string" }, "source" => { type: "integer" },
              "evidence" => { type: "string" }, "matches_target" => { type: "boolean" }
            },
            required: %w[name role email phone linkedin_url source evidence matches_target],
            additionalProperties: false
          }
        }
      },
      required: %w[people],
      additionalProperties: false
    }.freeze

    PROMPT = <<~TEXT.freeze
      Tu aides à préparer une prospection commerciale B2B. Tu reçois des pages web numérotées [S1], [S2]... trouvées en cherchant les personnes qui travaillent dans une entreprise donnée, et la liste des fonctions recherchées.
      Relève les personnes qui occupent ACTUELLEMENT un poste dans cette entreprise précise (pas une homonyme, pas une filiale lointaine, pas un ancien salarié, pas un journaliste ou un client cité).
      Règle absolue : n'invente rien. Chaque personne doit être nommée (prénom et nom) dans la source que tu cites.
      - name : prénom et nom tels qu'écrits, sans civilité ni titre.
      - role : la fonction dans l'entreprise, en français, telle que la source la donne (« Directrice des ressources humaines »).
      - email, phone : seulement s'ils sont écrits dans la source et appartiennent à cette personne ; sinon chaîne vide. Jamais d'adresse devinée.
      - linkedin_url : l'URL du profil LinkedIn de la personne si elle figure dans la source (ou si la source est ce profil) ; sinon chaîne vide.
      - source : le numéro de la page (1 pour [S1]) ; evidence : l'extrait exact, une phrase au plus, qui montre la personne et sa fonction.
      - matches_target : true si sa fonction correspond à l'une des fonctions recherchées (synonymes et abréviations compris : DRH = directeur des ressources humaines).
      Une même personne n'apparaît qu'une fois (garde la source la plus précise). Liste vide si aucune page ne nomme quelqu'un.
    TEXT

    def initialize(api_key: ENV["MISTRAL_API_KEY"], model: ENV.fetch("PROSPECT_SEARCH_MODEL", DEFAULT_MODEL))
      @api_key = api_key
      @model = model
    end

    def call(company_name:, roles:, sources:)
      raise Error, "MISTRAL_API_KEY absente" if @api_key.blank?
      return [] if sources.empty?

      user = +"Entreprise : #{company_name}\nFonctions recherchées : #{roles.presence&.join(', ') || 'décideurs'}\n\n"
      sources.each_with_index { |source, index| user << "[S#{index + 1}] #{source[:title]} (#{source[:url]})\n#{source[:text]}\n\n" }

      response = connection.post("/v1/chat/completions") do |req|
        req.body = {
          model: @model, temperature: 0,
          messages: [{ role: "system", content: PROMPT }, { role: "user", content: user }],
          response_format: { type: "json_schema", json_schema: { name: "prospects", schema: SCHEMA, strict: true } }
        }
      end
      raise Error, "Mistral #{response.status} : #{response.body.to_s.truncate(300)}" unless response.success?

      Array(JSON.parse(response.body.dig("choices", 0, "message", "content").to_s)["people"])
    rescue Faraday::Error => e
      raise Error, "Mistral injoignable (#{e.class.name.demodulize})"
    rescue JSON::ParserError
      raise Error, "Reponse de Mistral illisible"
    end

    private

    def connection
      @connection ||= Faraday.new(url: BASE_URL) do |f|
        f.request :json
        f.response :json
        f.headers["Authorization"] = "Bearer #{@api_key}"
        f.options.timeout = TIMEOUT
      end
    end
  end
end

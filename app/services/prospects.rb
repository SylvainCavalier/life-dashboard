# Page Prospects : listes d'entreprises et de personnes a demarcher. Les services :
#   Registry      API Recherche d'entreprises (data.gouv, sans cle) : SIREN, activite, dirigeants
#   WebSearch     Tavily, recherche des personnes en poste dans une entreprise
#   Extractor     Mistral en JSON Schema strict, personnes citees par les pages trouvees
#   EmailGuesser  format des adresses d'une entreprise -> email suppose
#   Finder        enchaine le tout pour ProspectSearchJob (service pur : le job ecrit)
#   Converter     prospects -> Contact + CrmProfile (+ ProjectContact)
module Prospects
  class Error < StandardError; end

  def self.web_search_enabled?
    ENV["TAVILY_API_KEY"].present? && ENV["MISTRAL_API_KEY"].present?
  end

  def self.default_finder
    Finder.new
  end

  # « Jean-Marc », « DE LA TOUR » -> « De La Tour » ; garde les tirets.
  def self.titleize_name(value)
    value.to_s.squish.downcase.gsub(/(\A|[\s\-'’])(\p{L})/) { "#{Regexp.last_match(1)}#{Regexp.last_match(2).upcase}" }
  end

  # Comparaison de noms sans accents, casse ni ponctuation.
  def self.fold(value)
    I18n.transliterate(value.to_s).downcase.gsub(/[^a-z0-9@.\s]/, " ").squish
  end
end

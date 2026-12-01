module Prospects
  # Email suppose d'une personne : format deduit des adresses connues de l'entreprise
  # (« j.dupont@x.fr » -> initiale.nom), sinon prenom.nom, le plus repandu. Toujours
  # marque « guessed » : a verifier avant tout envoi.
  module EmailGuesser
    FORMATS = {
      "prenom.nom" => ->(f, l) { "#{f}.#{l}" },
      "p.nom" => ->(f, l) { "#{f[0]}.#{l}" },
      "pnom" => ->(f, l) { "#{f[0]}#{l}" },
      "prenomnom" => ->(f, l) { "#{f}#{l}" },
      "prenom-nom" => ->(f, l) { "#{f}-#{l}" },
      "prenom_nom" => ->(f, l) { "#{f}_#{l}" },
      "nom.prenom" => ->(f, l) { "#{l}.#{f}" },
      "prenom" => ->(f, _l) { f },
      "nom" => ->(_f, l) { l }
    }.freeze
    DEFAULT_FORMAT = "prenom.nom".freeze
    FREE_DOMAINS = %w[gmail.com yahoo.fr yahoo.com hotmail.fr hotmail.com outlook.fr outlook.com orange.fr free.fr
                      wanadoo.fr laposte.net sfr.fr icloud.com live.fr protonmail.com].freeze

    module_function

    def free?(domain)
      FREE_DOMAINS.include?(domain.to_s.downcase)
    end

    # « Jean-Marc De La Tour » -> ["jean-marc", "delatour"] ; nil sans prenom et nom.
    # Le tiret du prenom compose est garde : c'est l'usage le plus courant (jean-marc.dupont@).
    def parts(name)
      words = I18n.transliterate(name.to_s).downcase.split(/\s+/).map { |word| word.gsub(/[^a-z-]/, "").gsub(/\A-+|-+\z/, "") }.compact_blank
      return nil if words.size < 2

      [words.first, words.drop(1).join]
    end

    # known : [[nom complet, email]] des personnes dont l'adresse est connue.
    def detect_format(known, domain)
      votes = known.filter_map do |name, email|
        local, email_domain = email.to_s.downcase.split("@")
        next unless email_domain == domain && (names = parts(name))

        variants = [names, names.map { |part| part.delete("-") }].uniq
        FORMATS.find { |_key, builder| variants.any? { |variant| builder.call(*variant) == local } }&.first
      end
      votes.tally.max_by(&:last)&.first
    end

    def guess(name, domain, format = nil)
      names = parts(name)
      return nil if names.nil? || domain.blank? || free?(domain)

      "#{FORMATS.fetch(format || DEFAULT_FORMAT).call(*names)}@#{domain}"
    end
  end
end

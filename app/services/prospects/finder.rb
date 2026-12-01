module Prospects
  # Personnes a demarcher dans une entreprise de la liste. Service pur : ProspectSearchJob ecrit.
  #   1. registre : dirigeants personnes physiques (SIREN connu), source officielle ;
  #   2. web : Tavily sur les fonctions visees, puis extraction Mistral ;
  #   3. garde-fous Ruby : un nom, un email, un telephone ou un profil LinkedIn absent du
  #      texte de la source citee est ecarte (le modele ne cite que ce qu'il a lu) ;
  #   4. email suppose pour les autres, au format deduit des adresses trouvees ;
  #   5. doublons : une personne deja prospect de l'entreprise n'est pas reproposee,
  #      un contact du meme nom est signale.
  # Renvoie { candidates:, warnings:, stats: } ; les candidats sont des Hash a cles String.
  class Finder
    def initialize(registry: Registry.new, web_search: WebSearch.new, extractor: Extractor.new)
      @registry = registry
      @web_search = web_search
      @extractor = extractor
    end

    def call(company, roles: company.prospect_list.target_role_list)
      @warnings = []
      @stats = { "registry" => 0, "web_sources" => 0, "web_people" => 0, "rejected" => 0 }
      candidates = registry_candidates(company, roles) + web_candidates(company, roles)
      candidates = merge(candidates)
      guess_emails(company, candidates)
      candidates = mark_existing(company, candidates)
      candidates.sort_by! { |c| [c["matches_target"] ? 0 : 1, c["source"] == "registry" ? 0 : 1, c["name"]] }
      { candidates: candidates, warnings: @warnings, stats: @stats }
    end

    private

    def registry_candidates(company, roles)
      if company.siren.blank?
        @warnings << "SIREN inconnu : identifiez l'entreprise au registre pour obtenir ses dirigeants."
        return []
      end

      record = @registry.find(company.siren)
      if record.nil?
        @warnings << "SIREN #{company.siren} introuvable au registre."
        return []
      end

      @warnings << "Cette entreprise s'est opposée à l'usage commercial de ses données (Sirene)." if record[:commercial_opposition]
      leaders = record[:leaders]
      @warnings << "Aucun dirigeant personne physique publié au registre." if leaders.empty?
      @stats["registry"] = leaders.size
      leaders.map do |leader|
        candidate(name: leader[:name], role: leader[:role], source: "registry", source_url: leader[:source_url],
                  source_title: "Registre national des entreprises", matches_target: matches?(leader[:role], roles))
      end
    rescue Error => e
      @warnings << e.message
      []
    end

    def web_candidates(company, roles)
      unless Prospects.web_search_enabled?
        @warnings << "Recherche web indisponible (TAVILY_API_KEY ou MISTRAL_API_KEY manquante) : dirigeants du registre seulement."
        return []
      end

      sources, errors = @web_search.call(company.name, roles, city: company.city)
      @warnings.concat(errors)
      @stats["web_sources"] = sources.size
      return [] if sources.empty?

      people = @extractor.call(company_name: company.name, roles: roles, sources: sources)
      kept = people.filter_map { |person| verified(person, sources, roles) }
      @stats["web_people"] = kept.size
      @stats["rejected"] = people.size - kept.size
      kept
    rescue Error => e
      @warnings << e.message
      []
    end

    # Ce que le modele dit d'une personne, ramene a ce que la source contient vraiment.
    def verified(person, sources, roles)
      source = sources[person["source"].to_i - 1] if person["source"].to_i.positive?
      name = person["name"].to_s.squish
      return nil if source.nil? || EmailGuesser.parts(name).nil?

      folded = Prospects.fold(source[:text])
      return nil unless Prospects.fold(name).split.all? { |word| folded.include?(word) }

      email = person["email"].to_s.strip.downcase
      # Une adresse personnelle (gmail...) n'est pas un contact professionnel : ecartee.
      email = "" unless email.match?(URI::MailTo::EMAIL_REGEXP) && source[:text].downcase.include?(email) &&
                        !EmailGuesser.free?(email.split("@").last)
      phone = person["phone"].to_s.squish
      phone_digits = phone.gsub(/\D/, "")
      phone = "" unless phone_digits.length >= 9 && source[:text].gsub(/\D/, "").include?(phone_digits)
      linkedin = linkedin_url(person["linkedin_url"], source)

      candidate(name: name, role: person["role"].to_s.squish, email: email.presence, phone: phone.presence,
                linkedin_url: linkedin, source: "web", source_url: source[:url], source_title: source[:title],
                evidence: person["evidence"].to_s.squish.truncate(300),
                matches_target: person["matches_target"] == true || matches?(person["role"], roles))
    end

    def linkedin_url(value, source)
      return source[:url] if source[:url].match?(%r{linkedin\.com/in/}i)

      url = value.to_s.strip
      url if url.match?(%r{linkedin\.com/in/}i) && source[:text].include?(url.sub(%r{\Ahttps?://(www\.)?}i, ""))
    end

    def candidate(name:, role:, source:, source_url:, source_title:, matches_target:, email: nil, phone: nil,
                  linkedin_url: nil, evidence: nil)
      {
        "name" => name, "role" => role, "email" => email, "email_status" => email && "verified", "phone" => phone,
        "linkedin_url" => linkedin_url, "source" => source, "source_url" => source_url, "source_title" => source_title,
        "evidence" => evidence, "matches_target" => matches_target
      }
    end

    # Une personne vue au registre et sur le web : la fiche du registre, completee.
    def merge(candidates)
      candidates.group_by { |c| Prospects.fold(c["name"]) }.map do |_key, group|
        group.reduce do |kept, other|
          kept.merge(other.slice("email", "email_status", "phone", "linkedin_url", "evidence").compact) do |_k, mine, theirs|
            mine.presence || theirs
          end.merge("matches_target" => kept["matches_target"] || other["matches_target"])
        end
      end
    end

    def guess_emails(company, candidates)
      known = candidates.select { |c| c["email"] }.map { |c| [c["name"], c["email"]] } +
              company.people.where(email_status: "verified").pluck(:name, :email)
      domain = company.email_domain || dominant_domain(known)
      return if domain.blank?

      format = EmailGuesser.detect_format(known, domain)
      candidates.each do |c|
        next if c["email"]

        c["email"] = EmailGuesser.guess(c["name"], domain, format)
        c["email_status"] = "guessed" if c["email"]
      end
    end

    def dominant_domain(known)
      domains = known.map { |_name, email| email.to_s.split("@").last }.compact - EmailGuesser::FREE_DOMAINS
      domains.tally.max_by(&:last)&.first
    end

    def mark_existing(company, candidates)
      taken = company.people.pluck(:name).map { |name| Prospects.fold(name) }
      contacts = Contact.pluck(:id, :first_name, :last_name).to_h do |id, first, last|
        [Prospects.fold("#{first} #{last}"), id]
      end
      candidates.reject { |c| taken.include?(Prospects.fold(c["name"])) }
                .each { |c| c["existing_contact_id"] = contacts[Prospects.fold(c["name"])] }
    end

    def matches?(role, roles)
      folded = Prospects.fold(role)
      return false if folded.blank?

      roles.any? { |target| (target = Prospects.fold(target)).present? && folded.include?(target) }
    end
  end
end

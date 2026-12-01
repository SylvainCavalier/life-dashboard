# Page Prospects, hors interface (Alfred, debogage). Pas de `def` dans ce fichier :
# elle atterrirait sur Object (voir CLAUDE.md).
namespace :prospects do
  desc "Cherche une entreprise au registre (Q=nom, SIREN ou SIRET)"
  task lookup: :environment do
    abort "Q= requis" if ENV["Q"].blank?

    Prospects::Registry.new.search(ENV["Q"]).each do |company|
      puts "#{company[:name]} - SIREN #{company[:siren]}#{' (fermee)' unless company[:active]}"
      puts "  #{[company[:activity], company[:headcount], company[:address]].compact_blank.join(' | ')}"
      puts "  Opposition a l'usage commercial (Sirene)" if company[:commercial_opposition]
      company[:leaders].each { |leader| puts "  - #{leader[:name]} : #{leader[:role]}" }
    end
  end

  desc "Cherche les personnes a demarcher dans une entreprise (ID= du prospect, ROLES= facultatif) ; n'enregistre rien"
  task search: :environment do
    company = Prospect.companies.find(ENV.fetch("ID"))
    roles = ENV["ROLES"].presence&.split(",")&.map(&:squish) || company.prospect_list.target_role_list
    result = Prospects.default_finder.call(company, roles: roles)
    result[:warnings].each { |warning| puts "! #{warning}" }
    puts "Statistiques : #{result[:stats].to_json}"
    result[:candidates].each do |c|
      email = c["email"] && "#{c['email']} (#{c['email_status'] == 'guessed' ? 'suppose' : 'trouve'})"
      puts "- #{c['name']} : #{c['role']}#{' [fonction visee]' if c['matches_target']}"
      puts "  #{[email, c['phone'], c['linkedin_url']].compact.join(' | ')}" if email || c["phone"] || c["linkedin_url"]
      puts "  Source (#{c['source']}) : #{c['source_url']}"
      puts "  Deja dans les contacts (Contact ##{c['existing_contact_id']})" if c["existing_contact_id"]
    end
  end

  desc "Ajoute des prospects aux contacts et au CRM (IDS=12,13)"
  task convert: :environment do
    ids = ENV.fetch("IDS").split(",").map(&:strip)
    Prospects::Converter.new.call(Prospect.where(id: ids).includes(:prospect_list, :parent, :contact)).each do |result|
      puts "Prospect ##{result[:prospect_id]} -> Contact ##{result[:contact_id]} (#{result[:created] ? 'cree' : 'existant'})"
    end
  end
end

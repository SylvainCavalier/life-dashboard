module Prospects
  # Prospects choisis -> Contact (relation « prospect ») + fiche CRM, et lien au projet
  # de la liste (ProjectContact, mini-CRM de la page du projet). Un contact deja present
  # (meme email, ou meme prenom et nom) est repris plutot que double. Un email suppose
  # ne va pas dans le champ email du contact : il est note, a verifier.
  # Renvoie [{ prospect_id:, contact_id:, created: true|false }].
  class Converter
    def call(prospects)
      prospects.map { |prospect| convert(prospect) }
    end

    private

    def convert(prospect)
      Prospect.transaction do
        contact = existing_contact(prospect)
        created = contact.nil?
        contact ||= Contact.create!(contact_attributes(prospect))
        contact.crm_profile || contact.create_crm_profile!(notes: crm_note(prospect))
        project = prospect.prospect_list.project
        if project && !project.project_contacts.exists?(contact_id: contact.id)
          project.project_contacts.create!(contact: contact, role: prospect.role.presence&.truncate(120) || "Prospect")
        end
        prospect.update!(contact: contact, status: "converted")
        { prospect_id: prospect.id, contact_id: contact.id, created: created }
      end
    end

    def existing_contact(prospect)
      if prospect.email.present? && prospect.email_status == "verified"
        found = Contact.where("LOWER(email) = ?", prospect.email).first
        return found if found
      end
      return prospect.contact if prospect.contact

      first, last = split_name(prospect)
      Contact.where("LOWER(first_name) = ? AND LOWER(COALESCE(last_name, '')) = ?", first.downcase, last.to_s.downcase).first
    end

    def split_name(prospect)
      return [prospect.name, nil] if prospect.company?

      words = prospect.name.squish.split
      [words.first, words.drop(1).join(" ").presence]
    end

    def contact_attributes(prospect)
      first, last = split_name(prospect)
      occupation = if prospect.person?
                     [prospect.role, prospect.company_name].compact_blank.join(" - ")
                   else
                     prospect.activity
                   end
      {
        first_name: first, last_name: last, relationship_type: "prospect",
        email: (prospect.email if prospect.email_status == "verified"),
        phone: prospect.phone, occupation: occupation.presence, city: prospect.city || prospect.parent&.city,
        social_linkedin: prospect.linkedin_url, met_through: "Prospection - #{prospect.prospect_list.name}",
        notes: contact_notes(prospect)
      }
    end

    def contact_notes(prospect)
      [
        ("Email supposé (non vérifié) : #{prospect.email}" if prospect.email_status == "guessed"),
        ("Site : #{prospect.website || prospect.parent&.website}" if (prospect.website || prospect.parent&.website).present?),
        ("SIREN : #{prospect.siren}" if prospect.siren.present?),
        ("Source : #{prospect.source_url}" if prospect.source_url.present?),
        prospect.notes.presence
      ].compact.join("\n").presence
    end

    def crm_note(prospect)
      "Prospect de la liste « #{prospect.prospect_list.name} »#{" (#{prospect.company_name})" if prospect.person? && prospect.company_name}"
    end
  end
end

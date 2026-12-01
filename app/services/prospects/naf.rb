module Prospects
  # Libelles des divisions de la NAF rev. 2 (deux premiers chiffres du code APE) :
  # assez precis pour dire ce que fait une entreprise, sans embarquer les 732 sous-classes.
  module Naf
    DIVISIONS = {
      "01" => "Agriculture, chasse", "02" => "Sylviculture et exploitation forestière", "03" => "Pêche et aquaculture",
      "05" => "Extraction de houille et de lignite", "06" => "Extraction d'hydrocarbures", "07" => "Extraction de minerais métalliques",
      "08" => "Autres industries extractives", "09" => "Services de soutien aux industries extractives",
      "10" => "Industries alimentaires", "11" => "Fabrication de boissons", "12" => "Fabrication de produits à base de tabac",
      "13" => "Fabrication de textiles", "14" => "Industrie de l'habillement", "15" => "Industrie du cuir et de la chaussure",
      "16" => "Travail du bois", "17" => "Industrie du papier et du carton", "18" => "Imprimerie et reproduction d'enregistrements",
      "19" => "Cokéfaction et raffinage", "20" => "Industrie chimique", "21" => "Industrie pharmaceutique",
      "22" => "Fabrication de produits en caoutchouc et en plastique", "23" => "Fabrication d'autres produits minéraux non métalliques",
      "24" => "Métallurgie", "25" => "Fabrication de produits métalliques", "26" => "Fabrication de produits informatiques, électroniques et optiques",
      "27" => "Fabrication d'équipements électriques", "28" => "Fabrication de machines et équipements",
      "29" => "Industrie automobile", "30" => "Fabrication d'autres matériels de transport", "31" => "Fabrication de meubles",
      "32" => "Autres industries manufacturières", "33" => "Réparation et installation de machines et d'équipements",
      "35" => "Production et distribution d'électricité, de gaz, de vapeur", "36" => "Captage, traitement et distribution d'eau",
      "37" => "Collecte et traitement des eaux usées", "38" => "Collecte, traitement et élimination des déchets",
      "39" => "Dépollution et autres services de gestion des déchets",
      "41" => "Construction de bâtiments", "42" => "Génie civil", "43" => "Travaux de construction spécialisés",
      "45" => "Commerce et réparation d'automobiles et de motocycles", "46" => "Commerce de gros", "47" => "Commerce de détail",
      "49" => "Transports terrestres", "50" => "Transports par eau", "51" => "Transports aériens",
      "52" => "Entreposage et services auxiliaires des transports", "53" => "Activités de poste et de courrier",
      "55" => "Hébergement", "56" => "Restauration", "58" => "Édition", "59" => "Production audiovisuelle et musicale",
      "60" => "Programmation et diffusion", "61" => "Télécommunications", "62" => "Programmation, conseil et autres activités informatiques",
      "63" => "Services d'information", "64" => "Activités des services financiers", "65" => "Assurance",
      "66" => "Activités auxiliaires de services financiers et d'assurance", "68" => "Activités immobilières",
      "69" => "Activités juridiques et comptables", "70" => "Activités des sièges sociaux ; conseil de gestion",
      "71" => "Architecture et ingénierie ; contrôle et analyses techniques", "72" => "Recherche-développement scientifique",
      "73" => "Publicité et études de marché", "74" => "Autres activités spécialisées, scientifiques et techniques",
      "75" => "Activités vétérinaires", "77" => "Activités de location et location-bail", "78" => "Activités liées à l'emploi",
      "79" => "Agences de voyage, voyagistes", "80" => "Enquêtes et sécurité", "81" => "Services relatifs aux bâtiments et aménagement paysager",
      "82" => "Activités administratives et autres activités de soutien aux entreprises", "84" => "Administration publique",
      "85" => "Enseignement", "86" => "Activités pour la santé humaine", "87" => "Hébergement médico-social et social",
      "88" => "Action sociale sans hébergement", "90" => "Activités créatives, artistiques et de spectacle",
      "91" => "Bibliothèques, archives, musées", "92" => "Organisation de jeux de hasard et d'argent",
      "93" => "Activités sportives, récréatives et de loisirs", "94" => "Activités des organisations associatives",
      "95" => "Réparation d'ordinateurs et de biens personnels", "96" => "Autres services personnels",
      "97" => "Activités des ménages en tant qu'employeurs", "98" => "Activités indifférenciées des ménages",
      "99" => "Activités des organisations extraterritoriales"
    }.freeze

    # Tranches d'effectif salarie de l'INSEE.
    HEADCOUNTS = {
      "00" => "0 salarié", "01" => "1 à 2 salariés", "02" => "3 à 5 salariés", "03" => "6 à 9 salariés",
      "11" => "10 à 19 salariés", "12" => "20 à 49 salariés", "21" => "50 à 99 salariés", "22" => "100 à 199 salariés",
      "31" => "200 à 249 salariés", "32" => "250 à 499 salariés", "41" => "500 à 999 salariés",
      "42" => "1 000 à 1 999 salariés", "51" => "2 000 à 4 999 salariés", "52" => "5 000 à 9 999 salariés",
      "53" => "10 000 salariés et plus"
    }.freeze

    module_function

    def label(code)
      DIVISIONS[code.to_s[0, 2]]
    end

    def headcount(code)
      HEADCOUNTS[code.to_s]
    end
  end
end

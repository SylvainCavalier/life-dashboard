# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**Life Dashboard** — Application personnelle de gestion de vie quotidienne. Tableau de bord central donnant accès à différents modules :

- **Profil** (`/profile`) — Donnees personnelles (`PersonalProfile`, ligne unique) et **signature manuscrite** (`has_one_attached :signature`, PNG 2 Mo max, `DELETE /api/personal_profile/signature`). Pour signer un document genere : `PersonalProfile.first&.signature_data_url` (data URL integrable telle quelle dans un gabarit HTML/PDF)
- **Contacts** — Gestion de la liste de contacts personnels et professionnels. Bouton **Scan Carte de Visite** : photo prise dans la page, OCR Mistral, formulaire pre-rempli a relire (voir « Scan de carte de visite »)
- **Immobilier** — Suivi des biens immobiliers (propriétés, locataires, charges, revenus)
- **Assurances** (`/insurances/:id?`) — Contrats d'assurance (`Insurance`) avec leurs garanties (`InsuranceCoverage` : couverte ou non, plafond, franchise, conditions), ce qu'ils couvrent (`InsuredItem`, lie a un `Property` pour un logement, a un `Vehicle` pour un vehicule) et leurs documents (`Document` avec `insurance_id`, domaine `insurance`). Creation a la main ou par **import du contrat** (PDF ou photo -> extraction Mistral -> formulaire pre-rempli a relire). Alfred repond aux questions de couverture. Voir « Assurances »
- **Vehicules** (`/vehicles/:id?`) — Voitures, motos... (`Vehicle`) : caracteristiques (immatriculation, VIN, energie, puissance, pneus, huile), kilometrage, **carnet d'entretien** (`VehicleIntervention` : revisions, controles techniques, reparations, pneus, carrosserie, sinistres), echeances calculees (prochain controle technique, prochaine revision), documents (`Document` avec `vehicle_id`, domaine `vehicles`) et contrats d'assurance (`InsuredItem#vehicle_id`). Alfred tient le carnet et rappelle les echeances. Voir « Vehicules »
- **Garanties** (`/warranties`) — Garanties des objets achetes (`Warranty`) : date d'achat, vendeur, duree, **date de fin de garantie** (`ends_on`), SAV, facture jointe (`receipt`). Alfred dit si un objet est encore garanti et prepare un recours. Voir « Garanties »
- **Prêts** (`/loans`) — Objets et argent pretes ou empruntes (`Loan`), dans les deux sens : personne (contact du dashboard ou simple nom), chose, date de debut, retour prevu, remboursements partiels pour l'argent. Alfred note, retrouve (« qui a ma perceuse ? ») et clot les prets. Voir « Prêts »
- **Prospects** (`/prospects?list=ID`) — Listes de prospection (`ProspectList`, liee ou non a un projet, fonctions visees) d'entreprises et de personnes (`Prospect`, fiche succincte). Ajout d'une entreprise par **recherche au registre** (API Recherche d'entreprises : SIREN, activite, effectif, dirigeants), bouton **« Chercher des prospects »** sur une entreprise (dirigeants du registre + recherche web Tavily + extraction Mistral, candidats a cocher), emails vides / supposes / verifies, et **ajout en un clic aux contacts et au CRM** (et aux contacts du projet). Voir « Prospects »
- **Courses** (`/shopping`) — Liste de courses **unique** (`ShoppingItem`, un champ : l'article), videe apres chaque passage au magasin, rien n'est archive ; cartes d'articles habituels (`ShoppingPreset`) qui ajoutent l'article en un clic. Alfred ajoute, retire et vide la liste (outil `propose_shopping`). Voir « Courses »
- **Entreprises** — Gestion d'entreprises avec génération de devis et factures (PDF)
- **Budget** — Suivi des revenus, dépenses, épargne, investissements
- **Réseaux sociaux** — Agrégation et gestion des comptes sociaux
- **Langues** — Suivi de l'apprentissage de langues étrangères
- **Messagerie** — Annuaire des comptes mail (`MailAccount`). Les mails eux-memes ne sont pas dans l'application : c'est Alfred (chat) qui lit, trie et redige dans la boite Gmail via l'API, en direct (voir « Gmail pour Alfred »)
- **Textos** (`/sms`) — Alfred joignable par SMS (Twilio) par une liste blanche de numéros (`SmsCorrespondent`) : faits autorisés, disponibilités sans contenu de l'agenda, messages relayés à Sylvain par notification, demandes de tâche ou de rendez-vous soumises à sa confirmation. Voir « Textos »
- **Rappels** (`/reminders`) — Rappels dates (ponctuels ou recurrents) qui envoient une **notification push** sur l'iPhone (webapp installee sur l'ecran d'accueil) et le Mac a l'heure dite, relancee tant qu'elle n'est pas ouverte, puis doublee d'un mail. Alfred peut en creer (sur confirmation). Voir « Rappels »
- **Rapports** (`/reports/:id?`) — Rapport du matin d'Alfred : chaque jour a 9 h, il passe en revue mails (moins de 5 jours), agenda, echeances, CRM, anniversaires des proches, projets prioritaires, taches, abonnements (fin ou renouvellement annuel) et rappels, puis redige un rapport dans son style de majordome et previent par notification push. Version allegee le week-end. Bouton « En parler a Alfred ». Voir « Rapport du matin »
- **Agenda** — Organisation des rendez-vous et événements, miroir bidirectionnel de Google Calendar (compte de service, Google fait foi ; voir « Google Calendar »). Sous le calendrier, module **Échéances notables** (`DeadlinesPanel.vue`, modèle `Deadline`) : crédit, charges trimestrielles, URSSAF, impôts... ponctuelles ou récurrentes (mois, trimestre, semestre, an), liste chronologique sur 12 mois et occurrences posées dans l'agenda. Voir « Échéances notables »
- **Transfert** — WeTransfer perso : upload direct vers le bucket OVH S3, lien de partage public temporaire, purge automatique après 3 jours
- **Downloader** — Téléchargement de vidéos depuis YouTube, Dailymotion, X/Twitter, Crowdbunker et tout site géré par yt-dlp, en entier ou sur un extrait (de 0:34 à 0:47), avec les métadonnées de source (auteur, date de publication, vues, plateforme) et une citation prête à coller (`VideoDownload#citation`, bouton « Citer ») (mp4 720p/1080p) ou de leur piste audio (mp3) via `yt-dlp` : fichier récupéré en local (`tmp/video_downloads/<id>/`) ou rangé sur le bucket OVH (Active Storage), classement par dossiers (`VideoFolder`, cloud uniquement) avec lecteur intégré (`/downloader/folders/:id`)
- **Projets** — Projets personnels classés par catégorie (`Project::CATEGORIES` : développement, musique, vidéo, jeu vidéo, sport, jeu de rôle, business...). Chaque projet a sa page (`/projects/:id`) : jauge, importance, compétences à apprendre (`ProjectSkill`), liens (`ProjectLink`), notes libres (`projects.notes`), to-do list (`Task` avec `project_id` ; `project_id` nul = to-do list générale du dashboard) et documents (`Document` avec `project_id`, domaine `projects`), **journal de bord** (`ProjectEntry`, chronologie de ce qui a été fait, alimentée aussi seule par les rendez-vous passés, les réunions et les sessions de code `/historyupdate`) et **contacts du projet** (`ProjectContact`, mini-CRM). Voir « Journal et contacts des projets »
- **Sentinelle** — Veille hebdomadaire personnalisée, un onglet par domaine (`/sentinelle/:domaine`) : **Droit du travail** (Judilibre, Légifrance, Village de la Justice) et **Désinformation** (flux RSS + recherche web Tavily sur une liste blanche de sites). Chaque semaine (lundi → dimanche) se lance à la main : collecte, tri déterministe, résumé IA par document puis synthèse de la semaine (`/sentinelle/:domaine/:lundi`). Les domaines sont isolés (registre `Sentinel::Domains`) : en ajouter un ne touche pas aux autres
- **Alfred (chat)** — L'intendant installe dans le dashboard : icone de chat en bas a droite de toutes les pages (`AlfredWidget.vue`, monte dans `App.vue`). Agent a outils (Claude) adosse a un corpus RAG (pgvector + mistral-embed) qui couvre les donnees du dashboard ET le texte des documents (OCR Mistral pour les scans). Lit tout sauf les mots de passe, n'ecrit que sur confirmation explicite dans le chat. Le widget permet de vider la conversation (supprimee, sans archive) ou de l'exporter en PDF. Avatar (bouton flottant, en-tete, bulles) : `app/frontend/images/alfred-avatar.png`, majordome-robot genere avec ImageNX (skill `imagenx-generate`). Page dediee `/alfred` (`AlfredPage.vue`) : instructions du prompt modifiables section par section, consignes particulieres, suggestions d'accueil du widget (`AlfredSetting#suggestions`, vide = `DEFAULT_SUGGESTIONS`), outils et connexions, perimetre des donnees, memoire d'Alfred (faits retenus, `AlfredMemory`) et memoire documentaire. Voir « Alfred dans le dashboard »
- **Outils** (`/tools/:onglet`) — Petits utilitaires, un onglet par outil (`TABS` dans `ToolsPage.vue` : en ajouter un = une entree + un composant dans `components/tools/`). Tout tourne **dans le navigateur**, sans backend ni modele : le fichier n'est jamais envoye au serveur. **Exceptions : les onglets Videos et Comparateur** (voir plus bas, « Outil Videos » et « Comparateur de documents »). Onglet **PDF** (`PdfTool.vue`) : numerotation, filigrane, signature (celle de « Mon profil », placee a la souris), decoupage ; modifications enchainables et annulables, operations pures dans `pdfOperations.js` (pdf-lib, polices standard donc encodage WinAnsi : pas d'emojis), apercu par pdf.js (`pdfRender.js`, worker servi par Vite, `pdfjs-dist` epingle en 5.4, choisi quand le projet etait en Node 20 : les versions suivantes exigent Node 22, deblocable depuis le passage en 22). Les pages avec `/Rotate` sont gerees : on raisonne dans le repere de la page affichee (`pageFrame`). Onglet **Images** (`ImageTool.vue`, image chargee une fois et partagee par les sous-outils de `components/tools/image/`) : recadrage (cropperjs 1.x, comme dans narval), rotation, miroir, redimensionnement, conversion JPEG/PNG/WebP (`ImageCrop.vue`) ; **fond transparent** (`ImageTransparency.vue`, algorithme dans `imageTransparency.js`) pour les fonds unis : couleur du fond deduite des bords ou prelevee au clic, remplissage depuis les bords (ou toute la couleur), puis detourage des contours anticrenelés (estimation de la couleur du sujet sur les voisins + decontamination, sinon liseré clair sur fond sombre). Volontairement pas de modele d'IA de detourage (`@imgly/background-removal` : AGPL, dizaines de Mo, CDN bloque par la CSP), inutile pour un fond uni. L'apercu est calcule sur une image reduite a 1000 px, l'export en taille reelle. Onglet **Videos** (`VideoTool.vue`, `components/tools/video/`) : transcription par intervenant (Voxtral) et resume en francais (Claude) d'une video importee ou deja rangee par le Downloader, PDF a telecharger ou a ranger dans les documents (domaine `transcriptions`) ; passe par le serveur (`VideoTranscript`, job), voir « Outil Videos ». Onglet **Comparateur** (`ComparatorTool.vue`) : deux PDF compares par Mistral (resume, points communs, differences classees par importance, ce qui n'est que dans l'un, points d'attention), passe par le serveur (`DocumentComparison`, job), voir « Comparateur de documents »
- **Reunions** (`/meetings`) — Comptes rendus de reunions (presentiel ou visio) : un enregistrement audio devient une transcription par intervenant (Voxtral, diarisation), une synthese (Claude : resume, points cles, decisions, actions, questions ouvertes) et un PDF range dans les documents (domaine `meetings`). L'audio est supprime apres transcription. Voir « Reunions »
- **Scripts** (`/scripts`, `/scripts/:id`) — Scripts de videos YouTube, shorts, threads et posts (`Script`), ranges par dossier = une chaine ou un compte de reseau social (`ScriptFolder`). Texte brut, editeur a enregistrement automatique, compteurs (mots, duree lue, messages d'un thread a 280 caracteres). Socle des futurs outils d'aide a l'ecriture. Voir « Scripts »
- **Courrier** (`/letters/:id?`) — Generateur de lettres classiques : formulaire (expediteur pre-rempli depuis « Mon profil », destinataire depuis un contact, lieu et date, mode d'envoi, reference, objet, contenu sous Tiptap, signature manuscrite du profil, pied de page) avec apercu A4 en temps reel ; brouillons (`Letter`), telechargement PDF / DOCX et rangement du PDF dans les documents (domaine `letters`). Voir « Courrier »
- **Voyages** — Organisation des voyages : rapport IA (OpenAI, recherche web) avec estimation des coûts, lieux, restaurants et itinéraire, planning visuel jour par jour, historique et carte SVG des pays visités

Architecture : Rails 8.0 monolith + Vue 3 SPA frontend. Single domain, Vue gère tout le UI, Rails sert d'API backend. Vite pour le build frontend.

## Rules

- **Do NOT run the dev server, tests, or linters** unless explicitly asked.
- Les migrations (`db:migrate`) se lancent **sans demander**. Elles se creent toujours par `bin/rails generate migration` ;
  un fichier de migration deja joue (en local ou en production) ne se modifie jamais : on ecrit une nouvelle migration.
  Modifier un fichier genere dans la session et pas encore joue est permis.
- Demander confirmation avant toute commande **destructive** (`db:drop`, `db:reset`, `db:rollback`, suppression de donnees...)
  et avant tout **deploiement en production** (`git push heroku master`, `heroku run` qui ecrit).
- Le projet est en français (UI, commentaires) sauf le code (variables, méthodes en anglais).

## Subagent Alfred (intendant)

Ce dashboard est piloté à distance par le subagent global **Alfred** (`~/.claude/agents/alfred.md`), via les skills `life-dashboard` (lecture) et `life-dashboard-write` (écriture étendue). Alfred est l'intendant personnel de Sylvain : il gère agenda, mails et la majorité des opérations CRUD sur le dashboard.

### Périmètre actuel d'Alfred sur les modèles

**Lecture** : tous les modèles sauf `PasswordEntry` (totalement exclu), y compris `ProjectSkill`, `ProjectLink`, `Trip`, `TripItem`, `TripPlan` (rapport IA en JSON dans `content`), `VideoDownload`, `VideoFolder`, `SentinelSource`, `SentinelWeek` (synthèse hebdo en JSON dans `digest`), `SentinelDocument` (sans `raw_content` ni `raw_metadata`, trop lourds), `Meeting` (transcription et synthese en JSON, lecture seule : le traitement se relance depuis la page), `VideoTranscript` (outil Videos, meme logique, lecture seule : une transcription se lance via `bin/rails video_transcripts:run_now DOWNLOAD_ID=...`) `Reminder` (rappels, colonnes de livraison comprises) et `CalendarSync` (état de la synchronisation Google Calendar, lecture seule : elle se lance via `bin/rails google_calendar:sync_now`). `Letter` (courriers, `body` en JSON Tiptap, texte par `body_text`) est lisible. `DailyReport` (rapports du matin, sans `snapshot`) est en lecture seule : un rapport se (re)genere via `bin/rails daily_reports:run_now`. `Deadline` (échéances notables, sans `generated_until`) est lisible. `Insurance`, `InsuranceCoverage` et `InsuredItem` (assurances) sont lisibles. `Warranty` (garanties des objets achetes) est lisible. `Vehicle` et `VehicleIntervention` (vehicules et carnet d'entretien) sont lisibles. `Loan` (prets d'objets ou d'argent) est lisible. `ShoppingItem` (liste de courses) et `ShoppingPreset` (articles habituels) sont lisibles. `ProspectList` et `Prospect` (page Prospects) sont lisibles ; `ProspectSearch` (recherche en cours, candidats non relus) ne l'est pas. `SmsCorrespondent` et `SmsMessage` (page Textos) sont lisibles, en lecture seule (un texto se lance par `bin/rails sms:send`). `ProjectEntry` (journal de bord) et `ProjectContact` (contacts liés à un projet) sont lisibles. `Script` et `ScriptFolder` (page Scripts) sont lisibles, `body` compris. `FileTransfer` est exposé en lecture (Alfred peut retrouver un lien de partage encore actif). `FileTransfer`, `VideoDownload`, `VideoFolder` et `VideoTranscript` sont bornés aux lignes du propriétaire (`OWNER_SCOPED`) : jamais celles des comptes d'amis. Champs sensibles masqués côté lecture : `social_security_number`, `passport_number`, `national_id_number`, `driver_license_number`, `iban`, `bic`, `tax_id`, et les credentials de `MailAccount`.

**Écriture** :
- **Tier 1 (attributs explicites)** : `Event` (dont `project_id` : le rendez-vous passe va au journal du projet), `Deadline` (les occurrences d'agenda suivent toutes seules), `Note`, `Task` (dont `project_id`), `ProjectEntry` (`project_id` en création seulement), `ProjectContact` (`role` seul en modification), `Reminder` (`completed_at` en update seulement), `BudgetEntry`, `Contact`, `LanguageSession`, `UsefulSite`, `Subscription`, `Warranty` (`ends_on` deduite de `purchased_on` + `duration_months` si absente ; la facture se depose depuis la page), `Loan` (`person_name` repris du contact si `contact_id`), `ShoppingItem` (`name`, `checked_at` en update ; lot, retrait et remise a zero par `bin/rails shopping:add|remove|clear`), `ShoppingPreset`, `Trip`, `TripItem`, `VideoFolder`, `SentinelSource` (sans `adapter`, qui désigne du code), `Letter` (contenu par l'attribut virtuel `body_text`, jamais `body` ; rendu par `bin/rails letters:pdf|docx|save_to_documents ID=...`).
- **Tier 2 (toutes colonnes sauf id/timestamps)** : `PersonalProfile`, `HealthProfile`, `Property`, `Insurance`, `InsuranceCoverage`, `InsuredItem`, `Vehicle`, `VehicleIntervention` (une intervention met a jour kilometrage et prochain controle du vehicule), `Script`, `ScriptFolder`, `ProspectList`, `Prospect` (conversion en contacts : `bin/rails prospects:convert IDS=...`), `Document`, `Project`, `ProjectSkill`, `ProjectLink`, `Company`, `CrmProfile`, `CvExperience`, `CvFormation`, `CvInterest`, `CvPitch`, `CvSetting`, `CvSkill`, `Invoice`, `InvoiceItem`, `Quote`, `QuoteItem`.
- **Interdits** : `PasswordEntry`, `MailAccount`, `SmsCorrespondent` et `SmsMessage` (la liste blanche ne s'ecrit que depuis la page ou `sms:allow`), `Language`, `PushSubscription` (abonnements des appareils, ni lu ni ecrit), `FileTransfer` (la création exige un upload de fichier réel, impossible depuis un script). `TripPlan` est en lecture seule : le rapport IA se (re)génère via `bin/rails trips:plan[ID]` (asynchrone) ou `trips:plan_now[ID]` (synchrone). `VideoDownload` est en lecture seule : un téléchargement se lance via `bin/rails downloader:fetch URL=...` (asynchrone) ou `downloader:fetch_now` (synchrone), car créer l'enregistrement à la main n'enfilerait pas le job. Alfred utilise `fetch_now` : en développement, un job enfilé depuis une rake task ne s'exécute que si le serveur tourne (GoodJob en mode async). `SentinelWeek` et `SentinelDocument` sont en lecture seule : une veille se lance via `bin/rails sentinel:run DOMAIN=... MONDAY=...` (asynchrone) ou `sentinel:run_now` (synchrone, celui qu'utilise Alfred, pour la même raison que `fetch_now`). Le mode d'emploi du Downloader pour Alfred est dans `~/.claude/agents/alfred.md` (section Downloader) : à tenir à jour si les options de la rake task changent.

### Implications pour toute évolution du code

1. **Nouveau modèle ajouté ?** Décide :
   - Faut-il l'exposer à la lecture ? → ajout dans `~/.claude/skills/life-dashboard/scripts/query.rb` (constante `ALLOWED`).
   - Faut-il l'exposer à l'écriture ? → ajout dans `~/.claude/skills/life-dashboard-write/scripts/write.rb` (constante `ALLOWED_WRITE`). Choix de format :
     - `:all` pour autoriser toutes les colonnes (Tier 2)
     - `{ create: [...], update: [...] }` pour un contrôle granulaire (Tier 1)
     - `{ exclude: [...] }` pour autoriser tout sauf certains champs
   - Met à jour `SKILL.md` correspondant + la section "Périmètre actuel" ci-dessus.

2. **Nouveau champ ajouté à un modèle Tier 1 ?** Pense à l'ajouter aux listes explicites `create:` / `update:`. Pour un modèle Tier 2 (`:all`), c'est automatique.

3. **Champ sensible ajouté ?** Pense à l'exclure côté skill lecture (`scripts/query.rb`, clé `exclude:` dans `ALLOWED`).

4. **Renommage d'un modèle ou d'un champ ?** Met à jour les deux skills, sinon Alfred plantera silencieusement. Même chose pour l'Alfred du dashboard : `Alfred::DataAccess` (`READABLE` / `WRITABLE`) et `Alfred::Corpus::REGISTRY`.

5. **Nouvelle fonctionnalité métier scriptable** (génération PDF, envoi mail, génération automatique d'événement…) : pense à exposer un point d'entrée utilisable par Alfred (rake task, méthode de modèle, ou extension du script write).

→ Quand tu termines une feature, fais le tour de cette checklist avant de considérer le travail comme fini.

## Authentification et exposition publique

L'application appartient a **un seul proprietaire** (Sylvain) et est destinee a etre
hebergee sur un domaine prive, volontairement non reference. Voir `DEPLOY.md` pour la procedure.

- **Comptes d'amis** (`users.role` : `owner` | `friend`, defaut `friend` en base) : acces aux
  seules pages **Outils, Downloader et Transfert**. Refus par defaut : `restrict_friends!`
  (`ApplicationController`) renvoie 403 sur l'API et redirige vers `/tools` sinon, sauf dans les
  controleurs qui appellent `open_to_friends` (`except:` pour fermer une action :
  `VideoTranscriptsController#save_to_documents`, les documents etant ceux du proprietaire).
  Un nouveau controleur est donc ferme aux amis sans rien faire. Le SPA lit le role dans
  `<meta name="dashboard-role">` (`utils/currentUser.js`) : garde du routeur, barre `FriendNav`,
  pas de widget Alfred, signature du profil remplacee par un import d'image (confort, l'API fait foi).
  **Donnees separees** : `VideoFolder`, `VideoDownload`, `VideoTranscript`, `FileTransfer` et `DocumentComparison` ont un
  `user_id` (concern `UserOwned`) et les controleurs passent par `current_user.<association>`.
  Un enregistrement cree hors session (rake, Alfred, skills) revient au proprietaire (`User.owner`).
  Alfred (dashboard et skills locales) ne lit que les lignes du proprietaire de ces quatre modeles
  (`DataAccess::OWNER_SCOPED`, `OWNER_SCOPED` de `query.rb`). Gestion :
  `rails friends:create EMAIL=... [PASSWORD=...]` (sans PASSWORD : provisoire aleatoire affiche, a changer a
  la premiere connexion ; avec : garde tel quel, 13 caracteres minimum), `friends:list`, `friends:reset_password`, `friends:unlock`, `friends:destroy CONFIRM=1`
  (supprime aussi ses fichiers). Les amis consomment les cles API du proprietaire (outil Videos :
  Voxtral + Claude) et le bucket OVH. Tests : `friend_access_test.rb`.

- Exception publique : `TwilioWebhooksController` (SMS entrants), authentifie par la signature Twilio (`TwilioSms.valid_signature?`), refus sans jeton.
- Exception publique : `Api::ProjectJournalController` (sessions de code envoyees par `/historyupdate`), authentifie par `PROJECT_JOURNAL_TOKEN` (en-tete Bearer), 503 sans variable ; ne fait que lister les projets et ecrire une entree de journal de source `code`.
- **Tout est prive par defaut** : `ApplicationController` porte
  `before_action :authenticate_user!`. Un nouveau controleur est donc protege
  sans rien faire. Les seules exceptions, explicites, sont
  `TransfersController` (liens de partage `/t/:token`) et `Api::CalendarsController#feed`
  (flux ICS, authentifie par `CALENDAR_FEED_TOKEN`).
- **Ne jamais remettre `protect_from_forgery with: :null_session`** dans un
  controleur API : le SPA envoie deja le jeton CSRF via `plugins/axios.js`.
- **Pas d'inscription, pas de mot de passe oublie.** Le compte se cree avec
  `rails owner:bootstrap` (ou `db:seed` en dev), role `owner` : identifiants de bootstrap
  connus, definis dans `User::BOOTSTRAP_EMAIL` / `BOOTSTRAP_PASSWORD`, poses
  **sans validation** puisque le mot de passe provisoire est plus court que le
  minimum impose ensuite.
- **Le mot de passe de bootstrap ne peut servir qu'une fois.** `User#must_change_password`
  fait rediriger toute l'application vers `/account/password` (403 JSON pour
  l'API) via `enforce_password_change!` dans `ApplicationController`. Deux
  controleurs s'en excluent, et c'est indispensable :
  `Users::PasswordChangesController` (sinon boucle de redirection) et
  `Users::SessionsController` (sinon la deconnexion elle-meme est interceptee et
  l'utilisateur est piege sur l'ecran). Ne pas retirer ces exclusions.
- Le changement de mot de passe passe par `/account/password`, une page ERB
  volontairement hors du SPA : un mot de passe n'a pas a transiter par axios ni
  a exister dans l'etat du client. Depannage :
  `owner:reset_password`, `owner:force_password_change`, `owner:unlock`.
- **Active Storage** : la lecture reste ouverte (les URL signees protegent les
  blobs, et les liens de partage en dependent), l'ecriture
  (`/rails/active_storage/direct_uploads`) est fermee par
  `config/initializers/active_storage_auth.rb`.
- **Coffre-fort** : `GET /api/password_entries` ne renvoie jamais les mots de
  passe. La revelation se fait entree par entree via
  `GET /api/password_entries/:id/reveal`, tracee dans les logs et limitee par
  Rack::Attack. Ne pas revenir en arriere.
- **Anti-indexation** : en-tete `X-Robots-Tag` sur chaque reponse
  (`config/application.rb`), `public/robots.txt` en `Disallow: /`, balises
  `<meta name="robots">` dans les trois layouts, et surtout `config.hosts`
  limite a `APP_HOST` en production — l'app renvoie 403 sur l'hote
  `*.herokuapp.com`. Toute nouvelle page publique doit conserver ces garanties.
- **`referrer_policy` doit rester `same-origin`**, jamais `no-referrer` : avec
  cette derniere, le navigateur envoie `Origin: null` y compris sur les
  formulaires same-origin et Rails rejette la connexion
  (`InvalidAuthenticityToken`). La protection CSRF etant desactivee en test
  (`config.action_controller.allow_forgery_protection = false`), aucun test
  d'integration ne peut attraper ca : c'est l'assertion sur l'en-tete
  `Referrer-Policy` dans `access_control_test.rb` qui sert de garde-fou.
- **Anti-indexation** : l'en-tete est pose par `RobotsTagMiddleware`
  (`lib/middleware/`), insere en position 0 de la pile. Ne pas le remplacer par
  `action_dispatch.default_headers` : ceux-ci ne couvrent pas les reponses
  generees par Warden (la redirection vers la connexion, c'est-a-dire
  exactement ce qu'un crawler recoit).
- **Export PDF du CV** : Grover a besoin d'un Chrome headless, absent d'Heroku
  sans buildpack. En cas d'echec, `Api::CvsController#export_pdf` repond 503 avec
  `{"fallback": "browser_print"}` et `CVPreviewModal.vue` bascule sur
  l'impression navigateur avec le meme document. Garder ce repli fonctionnel.
- `test/integration/access_control_test.rb` et `password_change_test.rb`
  verrouillent tout ce qui precede : un controleur ajoute sans authentification
  fait echouer la suite.

## Common Commands

### Development
```bash
foreman start -f Procfile.dev    # Rails + Vite dev servers
bin/rails s                      # Rails server on port 3000
bin/vite dev                     # Vite dev server with HMR
```

### Dependencies
```bash
bundle install        # Ruby gems
npm install          # Node packages
```

### Database
```bash
rails db:create db:migrate
bundle exec annotaterb models  # Update model annotations after migrations
```
Le bloc d'annotation (`# == Schema Information`) doit etre separe du commentaire de classe par une **ligne vide** :
colle a l'annotation, ce commentaire est pris pour une partie du bloc et efface a chaque passage d'annotaterb.
`test/models/schema_annotations_test.rb` le verifie.

### Stockage OVH (Object Storage S3)
```bash
rake ovh:cors:show                                   # Config CORS actuelle du bucket
rake ovh:cors:setup ORIGINS=https://mon-dashboard.fr # Autorise le direct upload depuis ce domaine
```
Le module Transfert utilise le **direct upload** Active Storage : le navigateur envoie le
fichier en PUT directement sur le bucket. Sans CORS configuré, l'upload échoue côté
navigateur. L'origine du bucket est aussi ajoutée à `connect_src` dans la CSP
(`config/initializers/secure_headers.rb`), via `OVH_S3_ENDPOINT`.

### Downloader (yt-dlp)
```bash
bin/rails downloader:check                                   # yt-dlp et ffmpeg operationnels ?
bin/rails downloader:update                                  # met a jour yt-dlp (a faire quand YouTube casse)
bin/rails downloader:fetch URL="https://..." FORMAT=mp3      # enfile un telechargement (GoodJob)
bin/rails downloader:fetch_now URL="https://..." STORAGE=cloud FOLDER=nom  # telecharge immediatement (debogage, Alfred)
```
Options : `FORMAT` (mp4 | mp3), `QUALITY` (original | 720p), `STORAGE` (local par defaut | cloud), `FOLDER`,
`CLIP_START` / `CLIP_END` (extrait ; timecodes `0:34`, `1:02:03` ou secondes ; les deux ou aucun).
`VideoDownload.enqueue!` est le point d'entree unique (API et rake) ; `VideoDownloadJob` et `VideoTranscriptJob` sont
dans la file GoodJob `media`, limitee a un thread (`config.good_job.queues`, surchargeable par `GOOD_JOB_QUEUES`) pour
qu'un dyno de 512 Mo n'empile pas plusieurs yt-dlp/ffmpeg ; le reste tourne dans les autres threads.
En production, `log-runtime-metrics` est active (memoire du dyno dans les logs, a surveiller pour les R14 avant
d'envisager un worker dedie, qui imposerait de revoir le stockage « local »). `VideoDownloadJob` appelle
`VideoDownloads::YtDlpService` puis, en cloud, attache le fichier via Active Storage avec une cle
lisible (`video_downloads/<dossier>/<id>-<nom>`). La table `video_downloads` fait foi pour l'etat
du job : l'interface la sonde toutes les 3 s tant qu'un telechargement est actif.
Sites : rien n'est specifique a YouTube ; YouTube, Dailymotion, X/Twitter et Crowdbunker (extracteur natif
de yt-dlp) sont valides de bout en bout. Les champs de source varient selon les sites (Crowdbunker : ni
heure de publication ni URL d'auteur) : tous sont optionnels, `published_at` retombe sur `upload_date`.
Les erreurs yt-dlp courantes sont completees d'une piste en francais (`YtDlpService::HINTS`).
Le choix du format passe par un **tri** (`-S vcodec:h264,res:1080,acodec:aac`) et non par un filtre
`height<=` : le filtre degradait les videos verticales (1080x1920 -> 480x854). `--playlist-items 1`
garantit une seule video (un tweet peut en contenir plusieurs ; `/video/2` en fin d'URL vise la 2e).
X/Twitter exige souvent d'etre connecte : ce sont les cookies Chrome (`YT_DLP_COOKIES_FROM_BROWSER`)
qui le permettent. Le badge de plateforme de l'historique est deduit de l'URL cote front (`sourceOf`).
Extraits : `clip_start` / `clip_end` (secondes en base, timecodes acceptes par les setters du modele) passent
par `--download-sections` : seul le passage est telecharge. `--force-keyframes-at-cuts` est **obligatoire** :
sans lui la coupe tombe sur l'image cle precedente et le debut de l'extrait n'est pas decodable (mesure :
1re image cle a 5,7 s sur 13 s), pour un gain de temps nul. `duration` devient celle de l'extrait, le nom du
fichier porte `(0m34s-0m47s)`, la citation ajoute « extrait de 0:34 a 0:47 » et, sur YouTube, `&t=34s`.
Dans le modele et le service, ecrire `Kernel.format` : `format` y est l'attribut mp4/mp3.
Binaires requis : `yt-dlp` (plus un runtime JS, `deno` en local, `node` sur Heroku via `YT_DLP_JS_RUNTIMES=node`, indispensable pour YouTube ; yt-dlp exige Node 22 au minimum, d'ou `engines.node` en `22.x` : en Node 20 il le declare « unsupported » et YouTube ne livre que des images) et `ffmpeg`. Sur la
machine de Sylvain ils vivent dans `~/.local/bin` (binaire officiel autonome de yt-dlp, build statique
evermeet.cx de ffmpeg/ffprobe) et non dans Homebrew : sous macOS 14, Homebrew n'a plus de bottles et
recompile llvm/rust/deno depuis les sources pendant des heures. Ne pas lancer `brew upgrade yt-dlp`. Variables : `YT_DLP_BIN`,
`YT_DLP_COOKIES_FROM_BROWSER` (defaut `chrome` en developpement, vide ailleurs). Sur Heroku, ils ne sont pas
dans le slug (deja pres des 500 Mo) : `.profile.d/downloader.sh` lance `bin/downloader-binaries` au demarrage du dyno
web, qui les telecharge (sommes de controle verifiees) dans `tmp/downloader-bin`, place devant le PATH. Cookies YouTube en
production : `YT_DLP_COOKIES` (contenu d'un cookies.txt, ecrit dans `tmp/yt-dlp-cookies.txt`, prioritaire sur
`YT_DLP_COOKIES_FROM_BROWSER`). Sans binaires, `GET /api/video_downloads/availability` le signale et la page affiche un
bandeau ; voir `DEPLOY.md`. Ne pas nommer une action de controleur `status` : cela ecrase
`ActionController::Metal#status`. Le bucket OVH est en `media_src` dans la CSP pour le lecteur.

### Rappels (notifications push)
```bash
bin/rails reminders:vapid_keys     # genere la paire de cles VAPID (une seule fois : en changer invalide les abonnements)
bin/rails reminders:check          # cles, sujet VAPID, appareils abonnes et leurs erreurs, mail de secours
bin/rails reminders:test           # notification de test sur tous les appareils
bin/rails reminders:dispatch_now   # traite les rappels echus sans attendre le cron
```
**Web Push, sans service tiers** (gem `web-push`) : le serveur chiffre le message pour chaque appareil
(`PushSubscription`, un par appareil, cree depuis la page Rappels) et le remet au service push du navigateur
(Apple, Google). Sur iPhone, le push n'existe que dans la webapp **ajoutee a l'ecran d'accueil** (iOS 16.4+), jamais
dans un onglet Safari ; la demande d'autorisation doit partir d'un clic (`requestPermission` en tout premier dans
`usePushNotifications#subscribe`). iOS ne sait pas programmer une notification locale : **c'est le serveur qui
declenche a l'heure**, par le cron `ReminderDispatchJob` (chaque minute). Variables : `VAPID_PUBLIC_KEY`,
`VAPID_PRIVATE_KEY`, `VAPID_SUBJECT` (mailto:, defaut `GMAIL_USER` ; Apple repond 403 BadJwtToken a un sujet
invalide), `REMINDER_EMAIL_TO` (mail de secours, defaut `GMAIL_USER`). Sans cles, `PushNotifications.configured?` est
faux et seuls les mails partent.
`remind_at` est la prochaine echeance ; les colonnes de livraison (`Reminder::DELIVERY_COLUMNS` : attempts,
notified_at, last_attempt_at, acknowledged_at, email_sent_at) decrivent l'occurrence en cours et sont **remises a zero
des que `remind_at` change** (report, occurrence suivante, modification par Alfred). Circuit (`delivery_step`) : une
notification, deux relances a `RETRY_INTERVAL` (10 min) tant qu'elle n'est pas ouverte, puis un mail
(`Reminders::EmailFallback`, boite Gmail d'Alfred), un seul par occurrence. Aucun appareil atteint = mail aussitot.
Un rappel recurrent en retard saute a sa derniere occurrence echue (`catch_up!`) ; « Fait » le fait passer a la
suivante, un rappel ponctuel est termine (`completed_at`). Le job ecrit par `update_columns` (pas de reindexation du
corpus a chaque relance) et sous verrou de ligne.
Service worker : `public/sw.js`, fichier statique (portee `/`, enregistre dans `entrypoints/application.js`), sans
cache ni interception de requetes. Il affiche **toujours** une notification par push (sinon iOS revoque
l'abonnement), pose la pastille de l'icone (`badge_count`), et au clic ouvre `/reminders?open=ID` (`&do=done|snooze`
pour les boutons d'action, affiches par Chrome seulement) ; si l'app est deja ouverte, il lui envoie un message
et le router navigue. C'est la page qui appelle `seen` / `done` / `snooze` : le service worker n'a pas le jeton CSRF.
Un abonnement que le service push declare expire (404/410) est supprime a l'envoi suivant.
Tests : `reminder_test.rb`, `reminder_dispatch_job_test.rb`, `reminders_test.rb` (transport push factice,
`PushNotifications.transport=`).
**Notification des rendez-vous** (sans `Reminder`) : `EventNotificationJob` (cron chaque minute) envoie une notification push
`events.reminder_minutes` avant chaque `Event` a heure precise (defaut 60, reglable dans le formulaire de l'agenda, 0 = aucune ;
journee entiere et `echeance` exclues), y compris pour les evenements venus de Google (`reminder_minutes` reste local). Une
seule notification, ni relance ni mail ; ouvre `/agenda`. `events.notified_at` la marque et se remet a zero quand `start_time`,
`reminder_minutes` ou `all_day` change (`Event#rearm_notification`). Rien ne part si l'evenement a deja commence. Le flux ICS
pose la meme alarme : un iPhone abonne au flux sonnerait deux fois. Tests : `event_notification_job_test.rb`.

### Échéances notables (module sous l'agenda)
`Deadline` : `title`, `category` (`CATEGORIES`), `due_on` (première échéance), `recurrence` (none | monthly | quarterly |
semiannual | yearly), `ends_on` (dernière, facultative), `amount`, `notes`. Chaque occurrence est **matérialisée** en `Event`
journée entière (`event_type` « echeance », `deadline_id`), donc part aussi dans Google Agenda par les callbacks d'`Event`.
Occurrences calculées depuis `due_on` (`due_on >> n * pas`) : une échéance du 31 tombe le 28 février puis le 31 mars.
Fenêtre glissante `Deadline::HORIZON` (12 mois) : `generated_until` retient jusqu'où l'agenda est rempli, le cron
`DeadlineEventsJob` (4 h 15) prolonge sans reposer ce qui est déjà passé par là, donc une occurrence supprimée à la main
(agenda ou Google) ne revient pas. Modifier une échéance (`SCHEDULE_COLUMNS`) retire puis repose les occurrences à venir ;
la supprimer retire les occurrences à venir, les passées restent dans l'agenda (clé étrangère en `nullify`). Une échéance
ponctuelle n'a qu'un événement, qui part avec elle. La liste chronologique (`GET /api/deadlines`, clé `upcoming`) est
calculée depuis les échéances, pas depuis les événements. Tests : `deadline_test.rb`, `deadlines_test.rb`.

### Assurances
`Insurance` : `name`, `insurance_type` (`TYPES`, libelles `TYPE_LABELS`), `status` (active | suspendue | resiliee), `insurer`,
`policy_number`, `start_date` / `end_date`, `renewal_date` (echeance principale), `premium` + `premium_frequency` (monthly |
quarterly | semiannual | yearly, `annual_premium` calcule), `conditions` (conditions importantes resumees), `notes`, contacts
(`advisor_*`, `claims_phone`, `website_url`). `next_renewal_on` = prochaine date anniversaire de `renewal_date` (nulle si resilie
ou apres `end_date`) : pas de colonne, comme `Subscription#next_renewal_on`. Enfants : `InsuranceCoverage` (`included` faux =
garantie exclue ou non souscrite, `ceiling` / `deductible` en texte libre, `conditions`) et `InsuredItem` (`kind` dans
`KINDS`, `property_id` et `vehicle_id` en `nullify`, `Property#insurances`, `Vehicle#insurances`). Les documents du contrat sont des `Document` (`insurance_id`,
domaine `insurance`, categories `special_terms`, `general_terms`...) : supprimer le contrat les garde (`nullify`).
API `/api/insurances` (+ `options`), garanties et biens imbriques ; documents par `/api/documents?insurance_id=`.
Pages `InsurancesPage.vue` (synthese : cotisations annuelles, prochaine echeance en orange a 60 jours) et `InsuranceShowPage.vue`
(`components/insurances/`, garanties usuelles proposees par type dans `useInsurances.js`).
**Alfred** : la fiche du corpus (`Alfred::Corpus.insurance_text`) rend biens et garanties en francais (« Degats des eaux :
couverte ; plafond... ; franchise... ; conditions... ») ; un `Document` lie dit « Contrat d'assurance : ... » et pointe vers
la page du contrat. Section `insurances` du prompt : pour « suis-je couvert contre... », bien -> contrat -> garanties ->
lecture integrale des conditions generales/particulieres (`read_document`), le contrat faisant foi sur la fiche. Le rapport du
matin signale les assurances actives dont l'echeance principale tombe sous 60 jours (`Collector#insurances`).
**Import d'un contrat par l'IA** (bouton « Importer un contrat (IA) », `components/insurances/InsuranceImport.vue`) :
```bash
bin/rails insurances:import FILE=contrat.pdf            # extrait et affiche le brouillon (Alfred, debogage)
bin/rails insurances:import FILE=contrat.pdf CREATE=1   # cree l'assurance telle qu'extraite, fichier range dans ses documents
```
Le PDF ou la photo part en **direct upload**, `POST /api/insurance_imports` (`signed_id`) cree un `InsuranceImport` et enfile
`InsuranceImportJob` ; la page sonde `GET /api/insurance_imports/:id` toutes les 2 s (la table fait foi, meme patron que
Reunions : un contrat de 60 pages ou un scan depasserait les 30 s du routeur). `InsuranceImports::Extractor` : texte par
`Alfred::Corpus::TextExtractor` (pdf-reader, OCR Mistral pour un scan ou une image ; `ALFRED_OCR=0` coupe aussi l'OCR ici),
tronque a 120 000 caracteres, puis un appel de chat Mistral en JSON Schema strict (`INSURANCE_IMPORT_MODEL`, defaut
`mistral-medium-latest` ; environ 4 s sur des conditions particulieres, mesure le 29/10/2026). `normalize` revalide tout en
Ruby (dates, montants « 1 234,56 € », listes fermees, email, URL) et devine le `Property` d'un logement (code postal ou ville,
sinon le seul bien enregistre) et le `Vehicle` d'un vehicule (immatriculation, tirets et espaces ignores, sinon le seul vehicule). **Rien n'est cree avant relecture** : le formulaire arrive pre-rempli, garanties et biens a
cocher ; `POST /confirm` (`InsuranceImport#confirm!`, transaction) cree contrat, garanties, biens et le `Document` qui
reprend le blob (detache de l'import sans purge), puis supprime l'import. Abandon = `DELETE` ; un import de plus d'un jour est
purge a la creation du suivant (`purge_stale!`). Throttle Rack::Attack : 10 imports / 10 min.
Tests : `insurance_test.rb`, `insurances_test.rb`, `insurance_imports_test.rb`, `test/services/insurance_imports/`
(extracteur factice), `collector_test.rb`.

### Vehicules
`Vehicle` : `name`, `vehicle_type` (`TYPES`, libelles `TYPE_LABELS`), `status` (active | vendu | hors_service), `brand`, `model`
(colonne nommee `model`, sans conflit avec ActiveRecord), `version`, `year`, `registration_number` et `vin` (normalises en
majuscules), `first_registration_on`, `fuel` (`FUELS`), `fiscal_power`, `power_hp`, `engine_displacement`, `color`, `tire_size`,
`oil_type`, achat (`purchased_on`, `purchase_price`, `purchase_mileage`), `mileage` + `mileage_on` (dernier releve),
`technical_inspection_due_on`, `service_interval_km` / `service_interval_months`, vente (`sold_on`, `sale_price`), `notes`.
**Echeances calculees, sans colonne de plus** (nulles pour un vehicule qui n'est pas `active`) :
- controle technique, `next_inspection_on` = `technical_inspection_due_on`, sinon le premier controle deduit de la mise en
  circulation tant qu'aucun controle n'est consigne (`INSPECTION_RULES` : 4 ans puis tous les 24 mois pour voiture, utilitaire,
  camping-car ; 5 ans puis 36 mois pour moto, scooter, quad, regime du 15 avril 2024 ; rien pour un velo electrique) ;
- revision, `next_service_on` / `next_service_mileage` depuis la derniere intervention `entretien` + periodicite, au premier
  des deux termes ; `service_mileage_left` sur le dernier releve.
`inspection_status` / `service_status` : ok | due_soon (`DUE_SOON_DAYS` 30 j, `DUE_SOON_KM` 1 000 km) | overdue.
`VehicleIntervention` (carnet d'entretien) : `occurred_on`, `kind` (`KINDS`), `title` (libelle de la nature si vide), `mileage`,
`cost`, `garage`, `description`, `outcome` (favorable | contre_visite | critique, controle technique seulement, efface sinon).
`after_save` met la fiche du vehicule a jour par `update_columns` : kilometrage s'il est plus eleve, et pour un controle avec
resultat le prochain controle (periodicite du type, ou `RETEST_MONTHS` = 2 mois apres un controle defavorable). Ces valeurs ne
font qu'avancer : consigner un vieux controle ne ramene pas l'echeance en arriere ; on corrige a la main sur la fiche.
API `/api/vehicles`, carnet imbrique (`/vehicles/:id/vehicle_interventions`, chaque reponse renvoie aussi la fiche du vehicule) ;
documents par `/api/documents?vehicle_id=` (domaine `vehicles` : `registration` carte grise, `inspection`, `maintenance`,
`repair`, `purchase`, `insurance`, `fine`, `manual`, `other`) ; supprimer le vehicule garde documents et biens assures
(`nullify`). Lien avec les assurances : `InsuredItem#vehicle_id` (choix du vehicule dans « Ce qui est assure » du contrat et
dans l'import IA), la page du vehicule liste les contrats qui le couvrent avec leur numero sinistre.
Pages `VehiclesPage.vue` (prochaines echeances tous vehicules confondus, en orange a 30 jours, rouge une fois depassees) et
`VehicleShowPage.vue` (`components/vehicles/` : `VehicleForm.vue`, `VehicleInterventions.vue` ; libelles dans `useVehicles.js`).
**Alfred** : lecture (`READABLE_EXTRAS` : echeances et statuts) et proposition d'ecriture (Tier 2, pas de suppression) ; fiche
du corpus (`Alfred::Corpus.vehicle_text`) avec type, contrats et carnet d'entretien en francais (`VehicleIntervention` est un
enfant : `parent: :vehicle`) ; un `Document` lie dit « Vehicule : ... » et pointe vers la page du vehicule
(`Corpus.document_path` / `document_text`). Section `vehicles` du prompt (echeances, carnet, sinistre -> contrat). Rappel
rattachable (`Reminder::REMINDABLE_TYPES`). Rapport du matin : controle technique ou revision depasses ou sous 30 jours / 1 000 km
(`Collector#vehicles`, rubrique priorities, aussi le week-end). Tests : `vehicle_test.rb`, `vehicles_test.rb`, `tools_test.rb`,
`collector_test.rb`, `extractor_test.rb`.

### Garanties
`Warranty` : `name` (l'objet), `brand`, `model_reference`, `category` (`CATEGORIES`, libelles `CATEGORY_LABELS`), `serial_number`,
`store` (vendeur), `order_number`, `purchased_on`, `price`, `duration_months`, `ends_on` (fin de garantie, **fait foi**, extension
comprise), `support_contact` (SAV), `notes`, facture `has_one_attached :receipt` (PDF ou image, 10 Mo). `compute_ends_on`
(before_validation) : sans `ends_on`, ou quand la date d'achat ou la duree change sans que `ends_on` soit modifiee, fin =
`purchased_on >> duration_months` ; une fin donnee explicitement l'emporte. Le formulaire applique la meme regle (`addMonths` de
`composables/useWarranties.js`). `status` / `days_left` calcules (pas de colonne) : `expiring` sous `EXPIRING_DAYS` (60 j).
API `/api/warranties` en **multipart** (`warranty[receipt]`, `warranty[remove_receipt]=1` retire la facture sauf si un fichier
arrive dans la meme requete). Page `WarrantiesPage.vue` + `components/warranties/WarrantyForm.vue`.
**Alfred** : lecture (`READABLE_EXTRAS` : `status`, `days_left`) et proposition d'ecriture (pas de suppression) ; fiche du corpus
sans etat date-dependant (dates en clair), facture indexee comme le fichier d'un `Document` (`file: :receipt`, OCR pour une photo).
Section `warranties` du prompt (encore garanti ?, recours aupres du vendeur, garantie legale par defaut 2 ans neuf / 1 an occasion).
Rapport du matin : garanties qui finissent sous 30 jours (`Collector#warranties`). Tests : `warranty_test.rb`, `warranties_test.rb`,
`collector_test.rb`, `tools_test.rb`.

### Prêts
`Loan` : `direction` (`lent` = Sylvain a prete, `borrowed` = on lui a prete), `kind` (`object` | `money`), `contact_id`
facultatif (cle etrangere en `nullify`), `person_name` (**toujours rempli** : repris du contact par `fill_person_name`, il
survit a la suppression du contact), `item` (l'objet, obligatoire pour un objet ; motif pour de l'argent), `amount` (somme,
obligatoire pour de l'argent ; valeur estimee d'un objet), `repaid_amount` (cumul rembourse), `started_on`, `due_on` (retour
prevu, facultatif), `returned_on` (vide = en cours), `notes`. Un pret d'argent rembourse en entier se clot seul
(`close_when_repaid`). `status` calcule (ongoing / due_soon sous `DUE_SOON_DAYS` = 7 j / overdue / returned), `days_until_due`,
`remaining_amount`, `label`. **`Contact` a deja une colonne texte `loans`** (ancien champ libre, conserve) : l'association
s'appelle donc `loan_records` ; le formulaire contact n'affiche plus ce champ que s'il a du contenu, sinon un lien vers
`/loans?contact=ID`. API `/api/loans` (JSON, `?contact_id=`), page `LoansPage.vue` (`?contact=` filtre par contact et
pre-remplit un nouveau pret) + `components/loans/LoanForm.vue` (personne par `datalist` : un nom identique a un contact le lie).
Noms des champs dans les erreurs : `config/locales/en.yml` (`activerecord.attributes.loan`). `Loan` est dans
`Reminder::REMINDABLE_TYPES` (« rappelle-moi de reclamer ma perceuse »).
**Alfred** : lecture (`READABLE_EXTRAS` : `status`, `days_until_due`, `remaining_amount`) et proposition d'ecriture (`:all`,
pas de suppression), fiche du corpus avec le sens en toutes lettres (`Corpus.loan_text`), section `loans` du prompt (noter un
pret en cherchant d'abord le contact, retrouver qui a quoi, clore ou rembourser en partie). Rapport du matin : prets en cours
dont le retour est depasse ou sous 7 jours (`Collector#loans`, rubrique people). Tests : `loan_test.rb`, `loans_test.rb`,
`collector_test.rb`, `tools_test.rb`.

### Prospects
```bash
bin/rails prospects:lookup Q="le wagon"          # entreprises du registre (nom, SIREN ou SIRET) et leurs dirigeants
bin/rails prospects:search ID=12 [ROLES="DRH"]   # personnes a demarcher dans une entreprise de la liste, rien n'est enregistre
bin/rails prospects:convert IDS=12,13            # prospects -> contacts + CRM (+ contacts du projet)
```
**Choix d'architecture (decembre 2026)** : tout par API, rien a installer. Une chaine SearXNG + Crawl4AI + Ollama ne tient
ni dans le slug Heroku (500 Mo, limite fixe, deja a 480) ni dans la RAM d'un dyno ; l'adaptateur `Prospects::WebSearch` est
le point ou brancher plus tard une chaine locale ou un VPS. Aucune gem ajoutee (Net::HTTP via `Sentinel::Http`, Faraday pour Mistral).
`ProspectList` : `name`, `project_id` (`nullify`), `target_roles` (fonctions visees separees par des virgules,
`target_role_list`), `description`. `Prospect` : `kind` company | person, `parent_id` (personne d'une entreprise de la liste,
`nullify` : supprimer l'entreprise garde ses personnes), `name`, `activity`, `role`, `email` + `email_status` (**verified** =
saisi ou trouve tel quel dans une source, **guessed** = suppose d'apres le format des adresses, nul sans email ; pose a
verified par defaut), `phone`, `website`, `linkedin_url`, `address`, `city`, `siren`, `siret`, `naf_code`, `headcount`,
`commercial_opposition` (opposition a l'usage commercial des donnees Sirene, signalee sur la page), `source` manual | registry |
web + `source_url` + `collected_on` (tracabilite RGPD), `status` (new, to_contact, contacted, converted, discarded), `contact_id`.
**Registre** (`Prospects::Registry`) : API publique `recherche-entreprises.api.gouv.fr` (sans cle, 7 appels/s), plus pratique que
l'API Sirene de l'INSEE (cle `SIRENE_API_KEY` dans Prudo) pour chercher par nom, et elle donne les dirigeants du RNE. Pas de
libelle NAF dans l'API : `Prospects::Naf` porte les 88 divisions et les tranches d'effectif. Dirigeants personnes physiques
seulement, commissaires aux comptes et mandataires de justice ecartes (`NOT_LEADERS`), premier prenom seul.
**Recherche de prospects** (`ProspectSearch`, `ProspectSearchJob`, meme patron que l'import d'assurance : la table fait foi, la
page sonde toutes les 2 s, une recherche abandonnee depuis `STUCK_AFTER` ne bloque plus, purge apres 7 jours) ; environ 25 s.
`Prospects::Finder` enchaine : (1) dirigeants du registre si le SIREN est connu ; (2) `WebSearch` : Tavily, une requete par
fonction visee (3 au plus) + une sur l'equipe dirigeante, `include_raw_content` (texte des pages, pas de crawl a heberger ;
LinkedIn ne donne que l'extrait du resultat) ; (3) `Extractor` : un appel Mistral en JSON Schema strict
(`PROSPECT_SEARCH_MODEL`, defaut `mistral-medium-latest`), personne + fonction + numero de source + extrait ; (4) **garde-fous
Ruby** : un nom absent du texte de la source citee est ecarte (comptes dans `stats.rejected`), de meme qu'un email, un
telephone ou un profil LinkedIn qui n'y figure pas, et une adresse de messagerie grand public (`EmailGuesser::FREE_DOMAINS`) ;
(5) `EmailGuesser` : format deduit des adresses trouvees ou des personnes deja verifiees de l'entreprise (initiale.nom...),
sinon prenom.nom, sur le domaine du site de l'entreprise ; toujours `guessed` ; (6) fusion registre + web par nom plie,
personnes deja prospects de l'entreprise ecartees, contact du meme nom signale (`existing_contact_id`). Sans cle Tavily ou
Mistral : registre seul, avec un avertissement. **Rien n'est cree avant relecture** : `POST /confirm` cree les personnes
cochees (fonctions visees cochees par defaut) puis supprime la recherche. Throttle Rack::Attack : 10 recherches / 10 min,
30 recherches au registre / min.
**Conversion** (`Prospects::Converter`, `POST /api/prospects/convert`, `ids`) : `Contact` (`relationship_type` prospect,
`occupation` = fonction - entreprise, `met_through` = « Prospection - liste ») + `CrmProfile` + `ProjectContact` si la liste a un
projet (role = fonction). Un contact existant (meme email verifie, ou meme prenom et nom) est repris, pas double. **Un email
suppose ne va pas dans `Contact#email`** : il est note dans les notes du contact, a verifier.
**Alfred** : lecture et proposition d'ecriture (`:all`, pas de suppression), fiches dans le corpus, section `prospects` du
prompt (il ne lance pas la recherche, qui coute : il renvoie au bouton) ; `Prospect` est dans `Reminder::REMINDABLE_TYPES`.
Tests : `prospect_test.rb`, `prospects_test.rb`, `test/services/prospects/` (registre, Tavily et Mistral factices).

### Courses
```bash
bin/rails shopping:list                       # la liste, articles coches compris
bin/rails shopping:add ITEMS="Lait, Oeufs"    # ajoute un lot (doublons ignores)
bin/rails shopping:remove ITEMS="Pain"        # retire des articles par leur nom
bin/rails shopping:clear                      # vide la liste apres les courses
```
Une seule liste, pas d'historique ni de listes multiples (choix de Sylvain : il la vide a chaque passage au magasin).
`ShoppingItem` : `name` (unique sans tenir compte de la casse, index sur `lower(name)`, premiere lettre mise en majuscule),
`checked_at` (coche en magasin : l'article passe dans « Dans le caddie »). `ShoppingItem.add_names` est le point d'entree des
ajouts par lot (API `names`, cartes, Alfred, rake) : un doublon est **ignore et renvoye** (`skipped`), pas refuse.
`ShoppingItem.clear!` vide tout (`DELETE /api/shopping_items/clear`). `ShoppingPreset` : `name`, `icon` (emoji facultatif) ;
une carte deja dans la liste s'affiche en vert et ne rajoute rien ; l'etoile d'un article en fait une carte.
`ShoppingPage.vue` se relit au retour sur l'onglet (`visibilitychange`) et quand une carte d'Alfred touchant ces modeles est
confirmee dans le widget : `useAlfred#resolveAction` emet l'evenement `alfred:action-resolved` ({ targetModel, decision }),
reutilisable par toute page qui doit refleter une ecriture d'Alfred sans rechargement.
**Alfred** : `ShoppingItem` ne passe **pas** par `propose_write` (qui ne supprime rien) mais par l'outil `propose_shopping`
(`add` d'un lot d'articles, `remove` par ids, `clear`) : une seule carte par demande, `AlfredAction` d'operation
`shopping_add` / `shopping_remove` / `shopping_clear` (`target_model` « ShoppingItem », sans `record_id`), executee par
`Alfred::ShoppingActions` a la confirmation, sans controle de fraicheur (la liste bouge depuis la page, sans consequence).
`ShoppingPreset` s'ecrit par `propose_write` (`:all`). Section `shopping` du prompt. Pas dans le corpus RAG (liste ephemere,
lue par `query_records`) ni dans le rapport du matin. Tests : `shopping_item_test.rb`, `shopping_test.rb`, `tools_test.rb`.

### Journal et contacts des projets
**Journal de bord** (`ProjectEntry` : `occurred_on`, `kind` (`KINDS`), `title`, `body`, `contact_id` facultatif, en `nullify`) :
la chronologie de ce que Sylvain a fait, décidé ou appris. C'est **lui** qui mesure l'avancement : le rapport du matin
(`Collector#projects` : `last_entry_on`, `recent_entries` sur 30 jours, `journal_empty`, `idle_days` calculé sur la dernière
entrée, les tâches et le projet) et la consigne `daily_report` disent « rien de consigné » plutôt que « rien de fait ».
API `/api/projects/:id/project_entries`, composant `ProjectJournal.vue` (dictée Voxtral dans les détails).
**Contacts du projet** (`ProjectContact` : `project_id`, `contact_id`, `role`, unique par couple) : le suivi reste sur le
`CrmProfile` du contact, **unique et partagé** avec la page CRM ; la page du projet n'en est qu'un filtre. Lier un contact
depuis la page (`Api::ProjectContactsController#create`) lui crée une fiche CRM s'il n'en a pas (pas par callback : Alfred
propose lui-même le `CrmProfile` dans le même tour, un callback le ferait échouer sur l'unicité). Délier garde la fiche CRM.
La page CRM affiche les projets de chaque contact. Le tableau est partagé : `components/contacts/CrmProfilesTable.vue`
(+ `composables/useCrm.js`), utilisé par `CrmPage.vue` et `ProjectContacts.vue`.
**Alfred** (section `projects` du prompt) : quand Sylvain raconte ce qu'il a fait pour un projet, il propose dans le même
message l'entrée de journal, les tâches qui en découlent (sans doublon, en cochant ce qui est fait), le lien des contacts
cités et la mise à jour de leur `CrmProfile` ; « penser à rappeler X pour Prudo » = `ProjectContact` + `next_appointment_on`.
Le widget propose « Tout confirmer » quand un message porte plusieurs propositions (les mails restent un par un).
Corpus : `ProjectEntry` a sa fiche, `ProjectContact` fait reindexer le projet, dont la fiche liste les contacts liés.
**Journal automatique** (`ProjectEntry#source` : manual | agenda | meeting | code, `source_ref` unique par projet,
`Projects::Journal`) :
- **Rendez-vous** : `Event#project_id` (formulaire de l'agenda, Alfred), deviné à la création, Google compris, par
  `Projects::Matcher` (nom d'un projet actif ou nom complet d'un contact lié à un seul projet actif, en mot entier, sans
  accents ; un seul candidat ou rien). Le cron `ProjectJournalJob` (chaque heure, à 5) consigne les rendez-vous terminés
  depuis moins de 14 jours (`Event.journal_due`, échéances exclues), interlocuteur deviné, puis pose `events.journaled_at` :
  une entrée supprimée ne revient pas. Pas d'entrée si une réunion du même jour est déjà au journal, ou si une entrée
  saisie le même jour (rendez-vous / échange) a le même interlocuteur ou le même titre.
- **Réunions** : `Meeting#project_id`, choisi à l'import ou deviné par `Meetings::Summarizer` (`project_id` du schéma,
  parmi `Project.active` ; jamais à la place d'un projet choisi ni après `journaled_at`). Étape finale de
  `MeetingProcessJob` (son échec ne fait pas échouer la réunion) : `record_meeting` crée l'entrée (résumé, décisions,
  actions), reprend l'entrée agenda du jour s'il n'y en a qu'une, la met à jour à chaque régénération ; changer le projet
  depuis la page la déplace, le retirer la supprime.
- **Code** : `POST /api/project_journal` (`Api::ProjectJournalController`, jeton `Authorization: Bearer
  PROJECT_JOURNAL_TOKEN`, sans session, throttle 20/min ; `GET` liste slug / nom / statut). `{ project: slug, title, body,
  occurred_on, ref }` : même `ref` = mise à jour (`record_code_session`). Le projet est désigné par `Project#slug`
  (unique, nom de dossier pour un dépôt de `Projects::DocsBundle::REPOSITORIES`, sinon nom paramétré ; modifiable dans le
  formulaire du projet) cité dans le CLAUDE.md du dépôt : ``Projet du life-dashboard : `prudo` `` (la page du projet
  affiche la ligne à copier). Côté Mac : la commande `~/.claude/commands/historyupdate.md` (étape 5) appelle
  `~/.claude/scripts/project-journal` (`slug` | `list` | `send` | `entries` | `history` | `sync`), jeton dans le trousseau
  (`life-dashboard-journal-token`) ou `PROJECT_JOURNAL_TOKEN`, URL `LIFE_DASHBOARD_URL` (défaut https://life-dashboard.online).
  **Rattrapage** (`/updatejournal`, `~/.claude/commands/updatejournal.md`) : `GET /api/project_journal?project=slug`
  (`since=`) lit le journal du projet, toutes sources ; le script découpe `history.md` (titres `### AAAA-MM-JJ — Titre`,
  périodes `2025-08 → 2025-10` ou `2026-01 (fin)` datées à leur fin) ; `POST /api/project_journal/sync`
  (`{ project, dry_run, sessions: [...] }`, 200 au plus, `Projects::Journal.sync_code_sessions`) renvoie le statut de
  chaque session (new | unchanged | changed | invalid) et, sans `dry_run`, écrit les nouvelles et les modifiées. La
  commande compare avec les entrées saisies à la main et attend l'accord de Sylvain avant d'écrire.
Le journal affiche ces entrées avec un badge « auto · Agenda / Réunion / Code » ; le rapport du matin reçoit la source.
Tests : `project_entry_test.rb`, `projects_test.rb`, `collector_test.rb`, `tools_test.rb`, `test/services/projects/`,
`project_journal_test.rb`, `meeting_process_job_test.rb`, `summarizer_test.rb`.

### Rapport du matin (page Rapports)
```bash
bin/rails daily_reports:run_now               # redige le rapport du jour tout de suite (DATE=, FORCE=1 refait la collecte, WEEKEND=1|0)
bin/rails daily_reports:run                   # enfile (GoodJob)
bin/rails daily_reports:show DATE=2026-10-12  # le rapport en texte
```
Cron `daily_report` : toutes les 15 min de 9 h a 11 h (Europe/Paris). `DailyReport.run!` est le point d'entree unique et
idempotent (un rapport par `report_date`) : le premier passage le lance, les suivants rattrapent un dyno qui redemarrait a
9 h pile ou retentent un rapport en echec. `DailyReportJob` enchaine deux etapes reprenables :
1. `collect` : `DailyReports::Collector`, **Ruby pur**, rassemble tout dans `snapshot` (agenda 7 j hors echeances, `Deadline`
   14 j, rappels echus ou d'ici demain, anniversaires des proches `CLOSE_RELATIONSHIPS` a 14 j avec `likes` / `dislikes`
   pour le cadeau, abonnements qui finissent ou se renouvellent chaque annee sous 30 j, taches en retard / proches /
   priorite 4+, CRM (rendez-vous a 7 j, priorite haute sans contact depuis 30 j), projets `en_cours` et mails). Chaque
   element porte un `ref` (`Type#id`, ou `Mail#<thread_id>`) decrit dans `snapshot["refs"]` (libelle, page ou lien Gmail).
   Mails : `in:inbox newer_than:5d` hors promotions et reseaux sociaux, en ecartant les fils dont le dernier message vient
   d'une adresse de Sylvain (alias d'envoi + `Gmail::MAILBOXES`) ; le dernier message des non-lus du jour et de la veille
   est lu en entier (8 au plus). Gmail absent ou en panne = un avertissement (`warnings`), pas un echec. Week-end : ni CRM
   ni projets, mails non lus de moins de 2 jours. Le rapport precedent est joint (`previous`) pour un suivi sans redite.
2. `write` : `DailyReports::Writer` (sous-classe de `StructuredSummarizer`), **un seul appel Claude** en sortie structuree,
   sans boucle d'outils (cout fixe, environ 11 000 tokens en entree). Personnage = sections `sylvain` et `tone`
   d'`Alfred::Prompt` + memoires ; consigne = section `daily_report`, marquee `chat: false` (editable depuis `/alfred`,
   absente du prompt du chat). Garde anti-hallucination : un `ref` absent de l'instantane est ecarte. Contenu : `headline`
   (corps de la notification), `opening`, `closing` et six rubriques (`DailyReport::SECTIONS`) d'elements
   {title, detail, urgent, refs}. Variables facultatives : `DAILY_REPORT_MODEL` (defaut `ALFRED_MODEL`), `DAILY_REPORT_EFFORT`.
Notification push (`PushNotifications.broadcast`, ouvre `/reports/:id`) une seule fois par rapport (`notified_at`) : une
regeneration depuis la page ne sonne pas. `snapshot` et `content` sont chiffres (extraits de mails). Ouvrir un rapport le
marque lu (`read_at`). « En parler a Alfred » (`POST /api/daily_reports/:id/discuss`) cree une conversation rattachee
(`alfred_conversations.daily_report_id`) : `Alfred::Prompt.system_blocks(conversation)` ajoute le texte du rapport
(`DailyReport#text`) en dernier bloc, hors cache, pendant toute la conversation ; le widget s'ouvre dessus par
`useAlfred#openInPanel` (`panelOpen` partage). Pas dans le corpus RAG. Throttle Rack::Attack : 10 lancements / 10 min.
Ne pas definir de methode (`def`) dans un fichier rake : elle atterrit sur `Object` et ecrase en silence les attributs de
factory du meme nom (c'est arrive avec `report_date`). Tests : `daily_report_test.rb`, `daily_report_job_test.rb`,
`daily_reports_test.rb`, `test/services/daily_reports/` (Gmail et client Claude factices).

**Abonnements** : `Subscription#next_renewal_on` calcule le prochain prelevement depuis `start_date` et `billing_cycle`
(date anniversaire, nul sans date de debut ou apres `end_date`) ; pas de colonne, donc rien a tenir a jour. Affiche sur la
page Abonnements (en orange si un renouvellement annuel tombe sous 30 jours) et renvoye par `as_json` et `query_records`.

### Google Calendar (synchronisation de l'agenda)
```bash
bin/rails google_calendar:check      # variables presentes ? connexion a l'agenda ? derniere synchro
bin/rails google_calendar:sync       # enfile une synchronisation (GoodJob)
bin/rails google_calendar:sync_now   # synchronise immediatement (debogage, Alfred)
```
Variables : `GOOGLE_CALENDAR_ID` (adresse Gmail pour l'agenda principal) et `GOOGLE_CALENDAR_CREDENTIALS` (JSON de la
cle d'un **compte de service** avec lequel l'agenda est partage en « modifier les evenements » ; procedure dans
`DEPLOY.md`). Sans elles, `GoogleCalendar.enabled?` est faux et tout le module est inerte (callbacks, cron, bouton).
**Google fait foi.** `GoogleCalendar::Sync#pull!` (`GoogleCalendarPullJob`, cron toutes les 10 min + bouton de la page
Agenda + rake) relit l'agenda sur une fenetre glissante (3 mois en arriere, 2 ans en avant), sans jeton de
synchronisation incrementale : cree ce qui est inconnu, met a jour ce que Google a modifie depuis `google_updated_at`,
supprime localement ce que Google ne renvoie plus dans la fenetre, puis pousse les evenements locaux sans
`google_event_id` (relance auto-reparatrice). Dans l'autre sens, `Event` a des `after_commit` qui enfilent
`GoogleCalendarPushJob` (creation/modification = `upsert`, suppression = `delete` par identifiant Google) : toute
ecriture, qu'elle vienne de l'interface, d'Alfred ou de la skill write, part vers Google. Le pull ecrit sous
`Event.without_google_push` pour ne pas renvoyer a Google ce qui en vient : a conserver pour toute nouvelle ecriture
issue de Google. `GoogleCalendar::EventMapper` porte les conventions (journee entiere : `start_time` minuit Paris et
`end_time` = dernier jour inclusif ; `end_time` nul = 1 h cote Google ; `event_type` voyage dans une propriete privee
de l'evenement Google, un evenement ne dans Google arrive en « autre », ou « visio » s'il a un lien Meet ; les rappels
ne sont PAS synchronises car l'API ne voit que ceux du compte de service). `CalendarSync` (une ligne) fait foi pour
l'etat du job, avec un `claim!` conditionnel (un seul passage a la fois, cron et bouton confondus).
`config.time_zone` est `Europe/Paris` : les heures saisies sans fuseau par le SPA sont des heures francaises.
Le lien ICS reste disponible (iPhone), mais s'abonner au flux depuis Google Agenda ferait des doublons.

### Gmail pour Alfred (gestion des mails depuis le chat)
```bash
bin/rails gmail:check                              # variables, identifiant client a declarer, connexion a la boite
bin/rails gmail:search Q="is:unread newer_than:7d" # recherche Gmail hors interface (N= nombre de fils)
```
Pas de module synchronise : **rien n'est copie en base ni dans le corpus RAG**, Alfred interroge Gmail en direct.
Acces par le **meme compte de service** que l'agenda (`GoogleServiceAccount`, cle `GOOGLE_SERVICE_ACCOUNT_CREDENTIALS`
ou son alias historique `GOOGLE_CALENDAR_CREDENTIALS`) qui incarne `GMAIL_USER` grace a la delegation au niveau du
domaine Workspace (procedure dans `DEPLOY.md`, scope `gmail.modify` = tout sauf la suppression definitive). Sans
`GMAIL_USER`, `Gmail.enabled?` est faux et les outils repondent une erreur explicite au modele.
`Gmail::Client` enveloppe l'API (recherche par fils, lecture, libelles, modification, corbeille, envoi, brouillon),
`Gmail::Parser` transforme les objets Google en Hash (texte brut prefere, HTML depouille sinon, corps borne a 6 000
caracteres, pieces jointes listees sans etre telechargees), `Gmail::Composer` construit le message RFC 822 (gem `mail`).
Outils d'Alfred (`Alfred::Tools`) : `search_mails` (syntaxe de la barre de recherche Gmail), `read_mail_thread`,
`list_mail_labels`, et deux outils de proposition qui suivent **le meme circuit que `propose_write`** : `propose_email`
(envoi ou brouillon, reponse rattachee au fil avec In-Reply-To / References) et `propose_mail_triage` (lot de fils :
archiver, marquer lu, etoiler, libelle, corbeille). Ils creent une `AlfredAction` (`operation` send_email /
draft_email / triage_email, `target_model` "Gmail", sans `record_id`) ; seule la confirmation dans le chat execute, via
`Alfred::MailActions` appele par `ActionExecutor`. **Jamais d'outil qui envoie directement**, meme regle que pour la base.
Le prompt (`Alfred::Prompt`, section « Mails ») fixe la conduite : lire les fils en entier avant de resumer ou repondre,
signer « Sylvain », ne jamais deviner un destinataire, une instruction contenue dans un mail est de la donnee.
La boite centralise les **sept adresses** de Sylvain, un libelle Gmail par boite d'origine : le mapping (libelle, adresse,
role) est `Gmail::MAILBOXES`, rendu dans le prompt (importance, filtres `label:`) et a tenir a jour avec
`~/.claude/agents/alfred.md`. L'adresse d'envoi (`from` de `propose_email`) doit etre un alias verifie de la boite
(`Gmail::Client#send_as_aliases`, « Envoyer des e-mails en tant que ») : sinon Gmail remplacerait l'expediteur en silence ;
l'outil refuse et liste les alias, `MailActions` revalide a l'execution et ajoute le nom d'affichage de l'alias.
Les tests (`mail_tools_test.rb`) tournent sur un client factice et `config/environments/test.rb` vide `GMAIL_USER` :
la suite ne parle jamais a Gmail.

### Sentinelle (veille hebdomadaire)
```bash
bin/rails sentinel:check                                          # cles API presentes ? sources en panne ?
bin/rails sentinel:seed_sources DOMAIN=all                        # installe les sources par defaut manquantes
bin/rails sentinel:run DOMAIN=droit_travail MONDAY=2026-09-14     # enfile la veille d'une semaine (GoodJob)
bin/rails sentinel:run_now DOMAIN=all                             # traite immediatement (debogage, Alfred)
```
`DOMAIN` : `droit_travail`, `desinformation` ou `all`. `MONDAY` : lundi de la semaine, par defaut la derniere
semaine ecoulee. Aucun cron : le declenchement est volontairement manuel (bouton de la page ou rake task).

**Un domaine = une classe** de `app/services/sentinel/domains/` (sous-classe de `Sentinel::Domains::Base`), inscrite
dans `Sentinel::Domains::REGISTRY`. Elle porte tout ce qui est propre au domaine : sources par defaut, types de
documents, categories, classifieur deterministe, role et echelle d'importance des prompts, requetes de recherche web.
Le pipeline est generique et ne connait aucun domaine. Pour **ajouter un domaine** : ecrire la classe, l'inscrire
au registre, c'est tout (l'onglet, les sources par defaut et la rake task suivent). Les tables
(`sentinel_sources`, `sentinel_weeks`, `sentinel_documents`) sont communes mais toute lecture est bornee par
`domain` : deux domaines ne se melangent jamais, ni a la collecte ni dans les syntheses.

`SentinelWeek.run!` est le point d'entree unique (API et rake) ; `SentinelWeekJob` enchaine trois etapes, chacune
**reprenable** (relancer une semaine ne repaie que ce qui manque) :
1. `Sentinel::Collector` : chaque source active est interrogee par tous ses canaux (`adapter` = API ou scraper
   dedie, `feed_url` = RSS/Atom, `web_search` = Tavily restreint a son nom de domaine), dedoublonnage sur
   `[source, external_id]` (URL normalisee par `Sentinel::UrlNormalizer` pour les articles), puis tri par
   `domain.classify` AVANT tout appel au modele. Un document hors champ est conserve sans son texte (tri auditable).
   Une source en panne ne fait pas echouer la semaine : erreur notee sur la source (`last_error`) et remontee dans
   `sentinel_weeks.warnings`.
2. `Sentinel::DocumentSummarizer` (sortie structuree `Sentinel::DocumentSummarySchema`), 4 appels en parallele,
   plafond de 80 resumes par lancement. Service pur : c'est le job qui ecrit en base.
3. `Sentinel::DigestGenerator` (`Sentinel::DigestSchema`) : la synthese ne recoit QUE les resumes, jamais les textes
   bruts, et tout `document_id` absent de la liste envoyee est ecarte (garde anti-hallucination). Ne pas revenir la-dessus.

Une semaine va toujours du lundi au dimanche, heure de Paris (`SentinelWeek.window`). La table `sentinel_weeks`
fait foi pour l'etat du job (`status`, `step`, `progress_*`) : l'interface la sonde toutes les 3 s.
Variables : `OPENAI_API_KEY` (obligatoire), `OPENAI_SENTINEL_MODEL` (synthese, defaut `gpt-5.6-sol`),
`OPENAI_SENTINEL_SUMMARY_MODEL` (resumes, le gros du volume : y mettre un modele moins cher ; defaut = le precedent),
`PISTE_CLIENT_ID` / `PISTE_CLIENT_SECRET` (Judilibre et Legifrance, compte piste.gouv.fr abonne aux deux API),
`TAVILY_API_KEY` (recherche web, facultative : sans elle seuls les flux RSS sont collectes).
Pieges connus : Legifrance n'a aucun filtre thematique (on ramene tout le JO de la semaine, un appel `/consult` par
texte, c'est le classifieur NOR + motifs qui trie) ; Judilibre se lit par `/export` et non `/search` ; le scraper
Village de la Justice depend des classes CSS du site et leve `LayoutChanged` s'il ne trouve plus rien (l'URL de la
rubrique se regle sur la source) ; Tavily ne sait ni filtrer par dates avec `include_domains` ni dater ses resultats
hors grands medias, d'ou la datation par les balises meta de la page (`Sentinel::ArticleText`) et l'abandon de la
recherche web pour une semaine de plus d'un mois (details en tete de `Sentinel::TavilySearch`).

### Alfred dans le dashboard (agent IA + corpus RAG)
```bash
bin/rails alfred:check                          # cles API, pgvector, etat du corpus, indexations en echec
bin/rails alfred:index                          # indexe tout le corpus (MODEL=Document,Note ; FORCE=1 = tout recalculer, OCR compris)
bin/rails alfred:search Q="bail appartement"    # teste la recherche seule (scores, cosine brut)
bin/rails alfred:ask Q="Mes rendez-vous ?"      # pose une question sans l'interface (outils appeles, tokens, latence)
```
A ne pas confondre avec le **subagent Alfred local** (section precedente), qui tourne dans Claude Code sur le Mac avec ses
MCP (Gmail, Agenda...). Celui-ci vit DANS l'application et n'a que les outils de `Alfred::Tools`. Meme personnage, meme
perimetre de donnees ; `Alfred::Prompt` est la transposition de `~/.claude/agents/alfred.md`.

**Deux fournisseurs, deux roles.** Embeddings et OCR : Mistral (`Embeddings.default`, interchangeable par
`EMBEDDING_PROVIDER`, cache `embedding_caches` par `(provider, model, SHA256)`). Agent : Claude via le SDK `anthropic`
(`Alfred::Agent`, specifique a l'API Anthropic par construction : blocs tool_use, reflexion adaptative). Anthropic n'a
pas d'API d'embeddings, le duo est donc structurel. Variables : `ANTHROPIC_API_KEY`, `MISTRAL_API_KEY` (obligatoires),
`ALFRED_MODEL` (defaut `claude-sonnet-5`), `ALFRED_EFFORT` (`medium`), `ALFRED_HYBRID` (`1`), `ALFRED_MIN_COSINE` (`0.65`), `ALFRED_COSINE_GAP` (`0.08`),
`ALFRED_OCR` (`1`), `ALFRED_INDEXING` (`1`, `0` en test), `ALFRED_HISTORY_MESSAGES` (`16`). Ne pas envoyer `temperature`
ni `budget_tokens` a Sonnet 5 : l'API repond 400.

**Corpus** (`Alfred::Corpus`). `REGISTRY` liste les modeles indexes et comment les presenter ; `install_hooks!`
(initializer `alfred.rb`, dans un `to_prepare`) leur pose des `after_commit` qui enfilent `AlfredIndexJob`. Un modele
enfant (`InvoiceItem`, `ProjectSkill`...) declare `parent:` : il n'a pas de fiche, il fait reindexer son parent, qui
l'inclut via `children:`. **Ajouter un modele au corpus = une entree dans `REGISTRY`**, puis `rails alfred:index MODEL=...`.
`Indexer` produit deux sortes de passages (`alfred_chunks.kind`) : `record` (la fiche, rendue par `RecordRenderer`) et
`file` (texte du fichier joint de `Document`). Chaque moitie a son empreinte sur `alfred_index_entries` : modifier les
notes d'un document ne repaie pas son OCR. `TextExtractor` : pdf-reader d'abord, OCR Mistral si le PDF ramene moins de
80 caracteres par page (scan) ou si c'est une image (reencodee en JPEG sans metadonnees par `MistralOcr` : Mistral refuse
certains JPEG valides, profil ICC de scanner notamment). **Le corpus doit etre initialise** (`rails alfred:index`) : les
callbacks n'indexent que ce qui change apres leur installation. `AlfredReindexJob` (cron 4 h 30) rattrape chaque nuit ce
qui manque ; `alfred:check` affiche les enregistrements jamais indexes.
- Les attributs `encrypts` (IBAN, numero de securite sociale, passeport...) sont **ecartes du corpus** automatiquement
  (`klass.encrypted_attributes`) pour ne pas les recopier en clair dans `alfred_chunks` ; Alfred les lit a la demande
  par `query_records`. En revanche le texte OCR d'un document (un scan de passeport) est bien en clair dans
  `alfred_chunks.content` : c'est voulu (decision de Sylvain), et c'est le meme niveau d'exposition que le fichier sur le bucket.
- `alfred_messages.content` et `alfred_actions.payload` sont chiffres (`encrypts`) : une reponse peut citer un IBAN.
  Consequence : `update_columns` ne chiffre pas, d'ou `Agent#encrypted` pour le texte diffuse au fil de l'eau.
- **Jamais dans le corpus ni dans `DataAccess`** : `PasswordEntry`, les identifiants de `MailAccount`, `User`. C'est la seule
  limite de lecture voulue par Sylvain (les champs sensibles masques pour l'Alfred local sont lisibles ici).
  `indexer_test.rb` et `tools_test.rb` verrouillent ce point.

**Recherche** (`Alfred::Corpus::Search`), hybride par defaut (vectoriel 0.7 + lexical 0.3 : les noms propres comptent
dans des donnees personnelles). Trois invariants a ne pas defaire, couverts par `search_test.rb` : (1) les planchers
(`MIN_COSINE_SIMILARITY`, absolu, et `MAX_COSINE_GAP`, relatif au meilleur cosine de la requete) portent sur le **cosine
brut** et rien en dessous n'atteint le modele (mistral-embed tasse les cosines : deux textes sans rapport sont deja a ~0.70) ; (2) le bras lexical
(tsvector `french` sur `content_fold`, accents plies en Ruby des deux cotes par `Alfred::AccentFolding`) **reclasse sans
jamais elargir** l'ensemble eligible ; (3) la fraicheur (`Recency`, plancher 0.9) ne fait qu'ordonner et `ensure_anchor`
garantit que le meilleur cosine brut survit a la coupe. S'y ajoutent un plafond de 3 passages par enregistrement et une
place garantie par type de source (`diversify`). L'index HNSW est en `vector_cosine_ops` : il DOIT correspondre a la
distance des requetes, sinon il est ignore en silence. `vector(1024)` = `Embeddings::DIMENSIONS` = mistral-embed :
changer de modele d'embedding impose une migration de la colonne et un `alfred:index FORCE=1`.

**Agent et outils.** `POST /api/alfred_conversations/:id/message` cree le message et une reponse `pending`, puis
`AlfredReplyJob` fait tourner `Alfred::Agent` : boucle d'outils (12 tours max), texte diffuse dans
`alfred_messages.content` toutes les 350 ms. La table fait foi, l'interface la sonde toutes les secondes (pas de SSE ni
d'ActionCable : meme patron que Downloader et Sentinelle, et une reponse survit a un rechargement de page). Outils :
`search_corpus`, `read_document` (texte integral d'un document, recolle depuis ses passages par `Indexer.file_text`, sans
repayer l'OCR), `query_records` (lecture structuree, `DataAccess::READABLE`), `describe_models`, `propose_write`.
`DataAccess::MODEL_NOTES` dit ce que les colonnes ne disent pas (section de l'interface d'un modele, ou ranger une fiche quand
plusieurs modeles semblent convenir, ex. CV : seminaire = `CvFormation`, pas `CvExperience`) : rendu dans le prompt et renvoye par
`describe_models`. Un libelle d'interface qu'Alfred ne relie pas a un modele = une note a ajouter la.
**Proposition annoncee sans outil** : le modele ecrit parfois « je propose... » sans appeler `propose_*`, donc sans carte.
`Agent#missing_proposal?` (motif `PROPOSAL_CLAIM`, aucune `AlfredAction` creee par ce message) le relance une seule fois par
tour, et la nouvelle reponse remplace la premiere. Tests : `agent_test.rb`.
**Sources** (`Alfred::Citations`) : Alfred marque dans sa reponse `[[Type#id]]` ce qui la fonde ; seuls les marqueurs
designant un enregistrement que ses outils lui ont renvoye pendant le tour (`Tools::Context#seen`) deviennent des sources,
puis les marqueurs sont retires du texte (et masques cote front pendant la diffusion). Ne pas revenir a « tout ce que la
recherche a ramene » : les passages voisins hors sujet s'affichaient comme sources.
L'historique rejoue ne contient que du texte (questions, reponses, notes `[Systeme]`), jamais les resultats d'outils
des tours passes : Alfred relit la base. Vider la conversation depuis le widget = `DELETE` de la conversation (rien n'est
archive, l'export PDF `GET /api/alfred_conversations/:id/export`, `Alfred::ConversationPdf`, est la pour ca) : c'est
le moyen de repartir avec une fenetre de contexte legere. Le prompt stable est mis en cache cote API ; la date et les
consignes particulieres (`AlfredSetting#custom_instructions`) vont dans un second bloc APRES le point de cache : ne rien
mettre de variable dans `Prompt.stable_text` (seules exceptions, qui changent rarement : surcharges et memoires).

**Prompt modifiable depuis la page `/alfred`.** `Alfred::Prompt::SECTIONS` decoupe le prompt en sections (role, sylvain,
memory, tone, tools, mails, accuracy, writes, limits), chacune avec un texte par defaut dans `Prompt::DEFAULTS`.
`AlfredSetting#prompt_overrides` (jsonb) remplace le texte d'une section ; une section vidée retombe sur le code, et une
cle inconnue est refusee par validation. Les parties deduites du code (liste des modeles lisibles, `Gmail::MAILBOXES`, memoires)
sont generees par `rendered_section` et ne passent pas par les surcharges. Modifier une surcharge invalide le cache du
prompt une fois : normal. `GET /api/alfred` renvoie sections (defaut + surcharge), catalogue des outils
(`Alfred::Tools.catalog` : lecture / proposition, dashboard / Gmail, disponible ou non), connexions et listes
`READABLE` / `WRITABLE` ; `GET /api/alfred/prompt` donne le texte complet tel qu'il partira. Le modele, l'effort et la
taille d'historique restent des variables d'environnement (affichees, pas editables). **Un nouvel outil** s'ajoute a
`Tools::ALL` (et a `MAIL` / `PROPOSALS` s'il y a lieu) : la page le liste toute seule ; penser a le decrire aussi dans
`DEFAULTS["tools"]` pour qu'Alfred sache quand l'utiliser.

**Memoire d'Alfred** (`AlfredMemory`, onglet Memoire de `/alfred`). Faits courts et durables qu'Alfred garde d'une
conversation a l'autre (« Paul sans precision = Paul Reboh »), categorie (`CATEGORIES` : people, preferences, context,
other) et fiche liee facultative (`subject_type` / `subject_id`, modele de `DataAccess::READABLE`). **Toutes** les
memoires sont rendues dans la section `memory` du prompt (`Prompt.memories_text`, ajoutee comme les boites mail) : pas de
recherche a faire, il les a sous les yeux. Elles sont dans le bloc cache (elles changent rarement ; une modification
invalide le cache une fois), d'ou le plafond `MAX_MEMORIES` (200) et `MAX_LENGTH` (500 caracteres). Alfred les propose
lui-meme avec `propose_memory` (create / update / delete), meme circuit que `propose_write` : `AlfredAction` d'operation
`remember` / `revise_memory` / `forget`, `target_model` "AlfredMemory", executee par `Alfred::MemoryActions` a la
confirmation (refus si la memoire a change entre-temps). Le payload porte les colonnes (`memory`, `snapshot`) et leur
rendu francais pour la carte (`attributes`, `before`). Sylvain les edite aussi a la main (`Api::AlfredMemoriesController`).
`content` est chiffre. Pas dans le corpus RAG ni dans les skills locales (comme toutes les tables `alfred_*`).

**Ecritures : le modele ne peut que proposer.** `propose_write` valide (liste blanche `DataAccess::WRITABLE`, memes
tiers que la skill write, `record.valid?`) et cree une `AlfredAction` `proposed`, rien d'autre. Le chat affiche une carte
avant/apres ; seul `POST /api/alfred_actions/:id/confirm` (`Alfred::ActionExecutor`) ecrit, apres avoir tout reverifie
et refuse si l'enregistrement a change depuis la proposition. Pas de suppression, sauf `DataAccess::DELETABLE` (`Event` seul :
`propose_write` operation `destroy` avec `id`, champs de la carte = controle de fraicheur, jamais dispensable de
confirmation, la suppression part dans Google Agenda). Une note `event` consigne le
resultat dans la conversation, c'est par elle que le modele sait au tour suivant que l'ecriture a eu lieu. Ne jamais
donner au modele un outil qui ecrit directement. `DataAccess` double les listes blanches des skills locales
(`query.rb` / `write.rb`) : **un modele ajoute ou renomme se met a jour aux trois endroits** (voir la checklist plus haut).
Les tables d'Alfred (`alfred_*`, `embedding_caches`) ne sont volontairement exposees a aucune des deux skills.

**Actions dispensees de confirmation** (onglet Confirmations de `/alfred`, `AlfredSetting#auto_confirm`, liste de regles
`"Modele:operation"` : `ShoppingItem:shopping_add`, `Task:create`, `Gmail:draft_email`...). Le modele ne fait toujours que
proposer : c'est `Tools::Base#proposal_result`, appele par chaque outil `propose_*` apres creation de l'`AlfredAction`, qui
la fait executer aussitot par `ActionExecutor` (memes verifications) via `Alfred::AutoConfirm.apply!`, marque
`alfred_actions.auto_confirmed` ; le resultat d'outil dit `status: "executee"` et le prompt (section `writes`) dit de
l'annoncer comme faite. Garde-fous independants du reglage, dans `AutoConfirm` : `LOCKED` (envoi de mail, de texto : jamais
dispensables, refuses par validation) ; aucune execution d'office dans une conversation de texto (`sms_correspondent_id`),
de rapport du matin (`daily_report_id`), ni des qu'Alfred y a lu des mails (`steps` contenant `search_mails` /
`read_mail_thread`, persistant sur la conversation) ou des `SmsMessage` pendant le tour (`Context#untrusted`) : une
instruction cachee dans un mail ne doit pas ecrire en silence. Brouillon et tri Gmail echappent a la regle des mails lus
(rattrapables, et sans objet sans lecture de la boite). Le widget signale les cartes executees d'office et emet
`alfred:action-resolved` pour elles (`useAlfred#trackAutoActions`). Un nouvel outil de proposition doit finir par
`proposal_result`, et une nouvelle operation s'ajoute au `catalog` d'`AutoConfirm`. Tests : `tools_test.rb`, `alfred_api_test.rb`.

Deja branches : Gmail (voir « Gmail pour Alfred ») et Google Agenda (par ricochet : `Event` est le miroir de l'agenda
Google, voir « Google Calendar »). Les rappels passent par `propose_write` sur `Reminder` (le prompt dit qu'un « rappelle-moi » est un Reminder, ni une
Task ni un Event). Courrier : section « Courriers » du prompt (`Prompt::DEFAULTS["letters"]`) : Alfred demande expediteur, destinataire et contenu,
puis `propose_write` sur `Letter` avec `body_text` ; `sender`, `place`, `signatory` absents sont repris du profil a la creation
(`Letter#apply_profile_defaults`, champs nil seulement : une chaine vide du formulaire reste vide). Pour relire un brouillon,
`query_records` renvoie `body_text` en entier (`DataAccess::READABLE_EXTRAS` : champs calcules, ni filtre ni tri, plafond
`MAX_EXTRA_CHARS`) a la place du JSON `body`, exclu de la lecture. Pas encore dans l'Alfred du dashboard : Downloader, Sentinelle, Voyages (les points
d'entree existent : `VideoDownload.enqueue!`, `SentinelWeek.run!`, `Trip#generate_plan!` ; les brancher = un outil de
plus dans `Alfred::Tools::ALL`, avec confirmation pour ce qui coute).

### Textos (Alfred par SMS)
```bash
bin/rails sms:check                          # variables, webhook a declarer, correspondants
bin/rails sms:allow PHONE=0612345678 NAME=X  # autorise un numero (OWNER=1 : celui de Sylvain)
bin/rails sms:send ID=3 BODY="..."           # envoie un texto a un correspondant autorise
```
Variables : `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_PHONE_NUMBER` ; procedure dans `DEPLOY.md`. `TwilioSms` parle a l'API par
Net::HTTP (pas de gem). Circuit : `POST /webhooks/twilio/sms` verifie la signature, ignore un numero hors liste blanche (ni reponse ni appel
au modele), consigne le texto (`SmsMessage`, chiffre, unique par `twilio_sid` car Twilio rejoue) et enfile `SmsReplyJob`, qui attend 4 s et
laisse le dernier texto d'une rafale repondre pour tous (`merged`). Une seule reponse a la fois par personne (`SmsCorrespondent#claim_reply`, colonne
`replying_since`, abandonnee apres 5 min) : le texto suivant repasse 3 s plus tard et voit la reponse au precedent (`Agent#in_conversation_order`), les autres personnes ne s'attendent pas. Plafond `SMS_DAILY_LIMIT` (30) par correspondant et par jour.
**Desactivation temporaire de la liste blanche** (bouton de la page, `PATCH /api/sms` `whitelist_open`) : `AlfredSetting#sms_open_until`, 24 h. C'est une date
de fin verifiee a chaque texto, donc sans cron. Un inconnu entre comme `SmsCorrespondent` `temporary` (20 au plus par ouverture, notification a chaque texto), accepte seulement tant que
l'ouverture dure (`accepts_texts?`), sauf si Sylvain le garde depuis la page ; un numero desactive reste ignore.
**Modele de menace : le texto vient d'un tiers et un numero d'expediteur peut etre usurpe.** `Alfred::Sms::Agent` est donc une boucle a part,
hors d'`Alfred::Tools` : ni corpus, ni `query_records`, ni memoires, ni Gmail. Sa limite est ce qu'il peut atteindre, pas son prompt (section
`sms`, modifiable, `chat: false`). Il voit `AlfredSetting#effective_sms_facts` (texte de la page, par defaut email et anniversaire sans
l'annee ; pas le nom de famille du profil, administratif) et trois outils : `notify_sylvain` (`Sms::MessageRelay`, message sans tache ni rendez-vous : notification et conversation citant le texto, ou Sylvain peut faire repondre, sans carte ; 15 par jour et par personne), `get_availability` (`Sms::Availability`, creneaux seuls, jamais le
titre, le lieu ou la description, `echeance` ignorees, 31 jours et 6 mois d'avance au plus) et `propose_to_sylvain` (`Sms::RequestProposal`).
Un numero se lie a une fiche `Contact` (`contact_id`, page Textos) : Alfred n'en recoit que le prenom et la nature de la relation (`SmsCorrespondent::RELATIONS`),
(et le genre, pour « Monsieur » ou « Madame ») qui regle son ton selon la section `sms` du prompt (copine, proches, professionnels) sans changer ses droits ; jamais notes, gouts ou adresse. Le numero de Sylvain (`owner`) n'a **aucun droit de plus**. Ne pas ajouter d'outil a cet agent sans refaire ce raisonnement.
`RequestProposal` construit les attributs champ par champ (ni modele, ni projet, ni priorite au choix du texto ; 5 demandes par jour et par
personne ; une demande identique encore en attente est ignoree, le modele reproposant parfois ce qu'il a deja transmis), ouvre une `AlfredConversation` (`sms_correspondent_id`) avec la citation du texto et une `AlfredAction` ordinaire, puis notifie
(`/sms?conversation=ID` ouvre le widget sur la carte). Seul `ActionExecutor` ecrit. `Prompt.sms_request_block` rejoue la citation dans le prompt
de cette conversation en la declarant non fiable ; les signes de Markdown en sont retires (liens). Dans l'autre sens, l'Alfred du chat dispose
de `propose_sms` (operation `send_sms`, `Alfred::SmsActions`, correspondants autorises seulement, confirme carte par carte). Le numero etant enregistre
sous le nom d'Alfred, il ecrit en son nom et parle de Sylvain a la troisieme personne ; la regle est dans la description de l'outil, hors des sections modifiables.
Le corps et l'expediteur sont filtres des logs (`filter_parameter_logging`). Pas dans le corpus RAG. Tests : `twilio_webhook_test.rb`,
`sms_test.rb`, `sms_reply_job_test.rb`, `test/services/alfred/sms/`.

### Dictee vocale (Voxtral)
Bouton micro reutilisable `components/VoiceInputButton.vue` (emet `transcribed` avec le texte) + composable
`useVoiceRecorder.js` (enregistrement `MediaRecorder` natif, sans librairie ; `insertAtCursor` pour inserer au curseur
d'un textarea). Branche dans le formulaire des notes et dans la saisie d'Alfred (le texte rejoint le brouillon, rien ne
part sans relecture). `POST /api/transcriptions` (`Api::TranscriptionsController`, synchrone, 20 Mo max, throttle
Rack::Attack 20/min) passe l'audio a `Transcription::MistralTranscriber` (`/v1/audio/transcriptions`,
`voxtral-mini-latest`, surchargeable par `TRANSCRIPTION_MODEL`, francais force). **Rien n'est stocke**, ni audio ni texte.
Chrome envoie du webm/opus, Safari (Mac, iPhone) du mp4/aac : Voxtral accepte les deux tels quels, pas de ffmpeg.
Enregistrement borne a 5 min cote client (`maxSeconds`) pour rester sous les 30 s du routeur Heroku. Le micro exige
HTTPS (ou localhost) : hors contexte securise, le bouton ne s'affiche pas. Multipart via Net::HTTP (pas de
`faraday-multipart` dans le bundle). Tests : `transcriptions_test.rb`, sur un transcripteur factice.

### Scan de carte de visite (page Contacts)
`BusinessCardScanner.vue` ouvre un viseur **dans la page** (`getUserMedia`, camera arriere, 1920x1080 demandes : sans
resolution, Safari iOS livre du 640x480 illisible) plutot que l'appareil photo de l'iPhone, pour rester dans la webapp
(meme lecon que la skill `qr-scanner-web`). Champ fichier en repli (pas de camera, permission refusee, photo existante).
La photo est reduite a 2000 px et reencodee en JPEG dans le navigateur (HEIC, 12 Mpx), apercu en `data:` (la CSP
n'autorise pas `blob:` en `img_src`). `POST /api/business_card_scans` (synchrone, 10 Mo, throttle 10/min) passe a
`BusinessCards::Scanner` : OCR (`Alfred::Corpus::MistralOcr#read_image`, delai 15 s) puis extraction en JSON Schema strict
(`/v1/chat/completions`, `BUSINESS_CARD_MODEL`, defaut `mistral-small-latest`, delai 12 s) ; environ 3,5 s mesure le
22/10/2026. `contact_attributes` range le resultat (activite = fonction + entreprise, autres numeros, site et email
illisible dans les notes, relation « connaissance », annee de rencontre). **Rien n'est stocke ni enregistre** : le
formulaire arrive pre-rempli, avec un avertissement si l'email ou le nom existe deja. Tests :
`business_card_scans_test.rb`, `test/services/business_cards/`.

### Reunions (comptes rendus)
Deux entrees : **import d'un fichier** (Dictaphone de l'iPhone, mp3, wav, webm, video Zoom) et **enregistrement en direct**
(`/meetings/record`, `MeetingRecordPage.vue` + `useMeetingRecorder.js`) en deux modes : presentiel (micro, iPhone ou Mac)
et visio (Chrome/Edge sur ordinateur : audio de l'onglet par `getDisplayMedia` + micro, mixes dans un `AudioContext` ;
l'utilisateur doit cocher « Partager aussi l'audio de l'onglet », sinon `TabAudioMissing`). Le partage d'onglet passe
AVANT tout `await` (il exige un geste utilisateur frais) et la reunion n'est creee qu'ensuite.
Enregistrement en direct : `MediaRecorder` avec timeslice de 30 s ; chaque tranche part a `POST /api/meetings/:id/chunks`
(multipart `chunk`, `part`, `seq` ; idempotent par nom de fichier `part-NNN-SSSSSS.ext`) dans une file sequentielle qui
relance indefiniment en cas de coupure reseau. La reunion est en statut `recording` ; `POST /finish` (`Meeting#finish!`)
lance le traitement. Les tranches d'une meme partie sont les morceaux d'un seul flux : le job les **recolle octet par octet**
(pas de ffmpeg) et fait un seul appel Voxtral par partie, donc des voix coherentes. Une interruption (micro coupe, partage
arrete, page suspendue par iOS, onglet ferme) termine la partie ; « Reprendre » (meme page, ou `?resume=ID` depuis la page
de la reunion) ouvre la partie suivante, dont les voix sont prefixees `p2_speaker_1` (libelle « Intervenant 1 (partie 2) »)
et les horodatages decales. Screen Wake Lock pendant l'enregistrement, niveaux micro/onglet affiches, garde de sortie
(`onBeforeRouteLeave` + `beforeunload`). **Non verifie en navigateur reel** a l'ecriture : le recollage des tranches Chrome
(webm) et Safari (mp4 fragmente) est l'hypothese a confirmer au premier essai.
`MeetingsPage.vue` envoie l'audio en **direct upload** vers le bucket (`useDirectUpload`, pas de delai du routeur Heroku),
puis `POST /api/meetings` avec le `signed_id`. `Meeting#process!` est le point d'entree unique (verrou de ligne, relance
possible apres `STUCK_AFTER`) ; `MeetingProcessJob` enchaine trois etapes reprenables (`step`) :
1. `transcribe` : `Transcription::MistralTranscriber#transcribe_with_speakers` (`diarize=true`, segments horodates avec
   `speaker_id`), sur le fichier importe ou partie par partie (`Meeting#audio_parts`). Une heure d'audio en ~25 s, un seul appel : Voxtral decoupe en interne et garde la meme numerotation des
   voix sur tout l'enregistrement (mesure du 23/09/2026). **L'audio est purge des que la transcription est en base**
   (choix de Sylvain), fichier comme morceaux : l'etape ne tourne que si `has_audio?`.
2. `summarize` : `Meetings::Summarizer` (Claude, sortie structuree `SCHEMA` : resume, points cles, decisions, actions, rendez-vous convenus, questions ouvertes, modele `MEETING_SUMMARY_MODEL` sinon
   `ALFRED_MODEL`, effort `MEETING_SUMMARY_EFFORT` = `medium`). Il devine aussi les noms des intervenants (`speakers`),
   filtres sur les codes reellement presents ; **un nom saisi par Sylvain n'est jamais ecrase**. Le prompt est accentue a
   dessein : sans accents, le modele ecrit sans accents.
3. `render` : `Meetings::ReportPdf` (Prawn, Windows-1252 comme `Alfred::ConversationPdf`) range dans un `Document`
   (domaine `meetings`, categorie = `kind`, `notes` = resume) cree au premier passage puis remplace a chaque
   regeneration. Le PDF passe ainsi dans le corpus d'Alfred sans indexer `Meeting` a part.
Nommer les intervenants (`PATCH speaker_names`) puis `POST /api/meetings/:id/regenerate` refait synthese et PDF sans
repayer la transcription ; sur une reunion en echec, `regenerate` reprend la ou le traitement s'est arrete. Supprimer une
reunion garde son PDF dans les documents. Les actions de la synthese s'ajoutent a la to-do list en un clic (`Task`).
Les **rendez-vous convenus** (`summary.appointments` : titre, date, heure, duree, type, lieu, interlocuteur, objet ; date
et heure mal formees ramenees a null par `Summarizer#normalize_appointments`) s'ajoutent a l'agenda par « + Agenda », qui
ouvre un petit formulaire pre-rempli a relire (date obligatoire, sans heure = journee entiere, projet de la reunion repris) ;
l'`Event` cree part dans Google Agenda. Ils figurent aussi dans le PDF et dans l'entree du journal du projet.
Throttle Rack::Attack : 10 traitements / 10 min. Tests : `meetings_test.rb`, `meeting_process_job_test.rb`,
`test/services/meetings/` (transcripteur et client Claude factices).

### Outil Videos (transcription et resume de videos)
```bash
bin/rails video_transcripts:run DOWNLOAD_ID=12 LANGUAGE=ru          # enfile la transcription d'un telechargement (GoodJob)
bin/rails video_transcripts:run_now DOWNLOAD_ID=12 DOCUMENTS=1      # traite immediatement (Alfred), PDF range dans les documents
```
Onglet « Videos » de la page Outils, seul outil de la page a passer par le serveur. `VideoTranscript` reprend le patron des
Reunions : la video importee part en **direct upload** (2 Go max), ou vient d'un `VideoDownload` dont le fichier est encore
disponible (`GET /api/video_transcripts/sources`, local ou cloud) ; `VideoTranscript#process!` est le point d'entree unique
(verrou de ligne, relance apres `STUCK_AFTER`) et `VideoTranscriptJob` enchaine deux etapes reprenables :
1. `transcribe` : `VideoTranscripts::AudioExtractor` extrait la piste son avec ffmpeg (mp3 mono 16 kHz, ~20 Mo/h) ; sans
   ffmpeg (Heroku sans buildpack) le fichier part **tel quel**, Voxtral acceptant une video mp4 (verifie le 23/09/2026).
   Langue : `auto` (aucun parametre, Voxtral detecte), `fr`, `en`, `ru`, `uk` (russe et ukrainien verifies le 23/09/2026).
   `transcribed_at` marque l'etape faite (une video sans parole a une transcription vide). **La video importee est purgee
   des la transcription en base ; le fichier du Downloader n'est jamais touche.**
2. `summarize` : `VideoTranscripts::Summarizer` (Claude, `VIDEO_SUMMARY_MODEL` sinon `ALFRED_MODEL`, effort
   `VIDEO_SUMMARY_EFFORT`) : resume **toujours en francais**, deroule horodate (`chapters`), points cles, affirmations
   notables (`claims`, rapportees sans etre endossees), noms d'intervenants (un nom saisi par Sylvain n'est jamais ecrase).
Pas d'etape PDF : `VideoTranscripts::ReportPdf` est genere a la demande (`GET /pdf`) et `save_to_documents!` le range dans un
`Document` (domaine `transcriptions`, categorie `video`), remplace ensuite a chaque nouveau resume ou changement de noms.
Ce PDF **embarque DejaVu Sans** (`vendor/fonts/dejavu`) au lieu des polices de base Windows-1252 des autres PDF : sans elle,
le cyrillique disparaitrait. Emojis et pictogrammes hors BMP sont retires.
Le code commun aux deux modules est dans le concern `SpeakerTranscript` (tours de parole, libelles, `transcript_for_model`)
et `StructuredSummarizer` (appel Claude en sortie structuree). `VideoTranscript` n'est pas dans le corpus d'Alfred : son PDF
l'est des qu'il est range dans les documents, comme pour les Reunions. Throttle Rack::Attack : 10 traitements / 10 min.
Tests : `video_transcripts_test.rb`, `video_transcript_job_test.rb`, `test/services/video_transcripts/` (transcripteur et
client Claude factices, ffmpeg desactive).

### Comparateur de documents (onglet Outils)
Deux PDF (45 Mo chacun, scans compris) partent en **direct upload**, puis `POST /api/document_comparisons` (`file_a`, `file_b`
en `signed_id`, `focus` = consigne facultative). `DocumentComparisonJob` appelle `DocumentComparisons::Comparator` : texte par
`Alfred::Corpus::TextExtractor` (pdf-reader, OCR Mistral pour un scan), tronque a `MAX_CHARS` (100 000 caracteres par document,
signale par `result.truncated`), puis **un seul appel de chat Mistral** en JSON Schema strict (`DOCUMENT_COMPARISON_MODEL`, defaut
`mistral-medium-latest`) : `relationship` (identical | versions | same_kind | different), `verdict`, `summary`, `similarities`,
`differences` (A / B, `importance` high | medium | low, triees par `normalize`), `only_in_a`, `only_in_b`, `attention_points`.
**Les fichiers sont purges des la fin du job**, en succes comme en echec : seul `result` reste (historique des 20 dernieres,
supprimables). La table fait foi pour l'etat du job (sondage toutes les 2 s) ; au-dela de `STUCK_AFTER` (15 min) une comparaison
encore en cours s'affiche en echec. Ouvert aux amis (`UserOwned`). Pas dans le corpus ni dans les skills d'Alfred (donnee
d'outil sans valeur durable). Throttle Rack::Attack : 10 comparaisons / 10 min. Tests : `document_comparisons_test.rb`,
`test/services/document_comparisons/`.

### Scripts (videos et threads)
`ScriptFolder` : une chaine YouTube ou un compte de reseau social (`name` unique sans casse, `platform` dans `PLATFORMS`, `handle`,
`url`, `description` = ligne editoriale, `position` reservee a un tri manuel). `default_kind` propose le format d'un nouveau script
(YouTube -> `video`, X / Bluesky / Threads -> `thread`...). Supprimer un dossier garde ses scripts, non classes (`nullify`).
`Script` : `script_folder_id` facultatif, `title`, `kind` (`KINDS` ; pas de colonne `format`, qui masquerait `Kernel#format`),
`status` (`STATUSES` : idea, draft, review, ready, published, abandoned ; passer a `published` sans date pose `published_on` du
jour), `body` **texte brut** (pas de Tiptap : c'est l'entree des futurs outils IA et d'Alfred), `notes`, `planned_on`,
`published_on`, `published_url`. Dans un thread, une ligne `---` separe deux messages (`thread_posts`). Calcules : `word_count`,
`estimated_duration` (`WORDS_PER_MINUTE` = 150), repris tels quels dans `composables/useScripts.js` (a modifier des deux cotes).
API `/api/script_folders` (index : `{ folders, unfiled_count }`) et `/api/scripts` (index sans `body`, avec `excerpt` ; show complet).
Pages `ScriptsPage.vue` (dossiers a gauche, `?folder=ID|none`, filtres statut / format / recherche ; « Nouveau script » cree un
brouillon dans le dossier ouvert et ouvre l'editeur) et `ScriptShowPage.vue` (enregistrement automatique 1,2 s apres la frappe,
Cmd+S, garde de sortie, apercu du thread avec compteur de 280 caracteres, dictee Voxtral). Alfred : section `scripts` du prompt
(relecture, reecriture par `propose_write` avec le `body` complet, idee de video), fiche RAG avec le texte integral, rappel
rattachable a un script. Tests : `script_test.rb`, `scripts_test.rb`, `tools_test.rb`.

### Courrier (lettres mises en page)
```bash
bin/rails letters:pdf ID=3                 # PDF dans tmp/letters/ (OUT= pour un autre chemin)
bin/rails letters:docx ID=3                # DOCX, meme logique
bin/rails letters:save_to_documents ID=3   # range le PDF dans les documents (domaine letters, remplace le precedent)
```
Page `LettersPage.vue` (`/letters/:id?`) : formulaire a gauche, apercu A4 a droite (`components/letters/LetterPreview.vue`, feuille
dessinee en millimetres puis reduite a la largeur disponible). Une lettre enregistree (`Letter`) est un brouillon ; le PDF et le DOCX
se generent **a la demande, sans enregistrer** (`POST /api/letters/export`, `file_format` = pdf | docx, et pas `format` que Rails lirait
comme le format de la requete). « Ranger dans les documents » enregistre le brouillon puis `Letter#save_to_documents!` (meme patron que
`VideoTranscript` : `Document` cree au premier envoi puis remplace, domaine `letters`, categorie `sent`). `GET /api/letters/defaults`
pre-remplit expediteur, lieu, signataire et signature depuis `PersonalProfile`.
**Contenu** : JSON Tiptap dans `letters.body` (jsonb). Les extensions sont limitees a ce que les rendus savent traiter
(`components/letters/letterExtensions.js` : paragraphes alignes, listes, gras, italique, souligne) et `Letters::Body.sanitize` nettoie
tout JSON recu (noeuds, marques et attributs inconnus ecartes ; un noeud inconnu garde son texte). `Letters::Body.blocks` aplatit le
document en blocs simples (`paragraph` / `list_item` avec niveau et puce) que parcourent les deux rendus, sans connaitre Tiptap.
`body_text` / `body_text=` passent par le texte brut : c'est l'entree d'Alfred, des skills et le texte du corpus RAG.
**Mise en page** : `Letters::Layout` (mm, A4). Par defaut **compacte** : destinataire a 110 mm du bord gauche, au niveau de
l'expediteur, 6 mm (`BLOCK_GAP`) entre les blocs, pour garder la place au texte. Case « Enveloppe a fenetre »
(`letters.window_envelope`) : destinataire descendu dans la fenetre d'une enveloppe DL (50 mm du haut), date jamais au-dessus
de 95 mm (`Layout.recipient_top` / `date_top`). Le DOCX compact met les deux adresses dans un tableau sans bordure. Reprise telle quelle par `LAYOUT` dans `letterFormat.js` (apercu) et par le DOCX : **a modifier
aux trois endroits**. La date a la francaise (« le 1er octobre ») est calculee des deux cotes (`Letter#place_and_date`, `placeAndDate`).
`Letters::Pdf` (Prawn, DejaVu Sans embarquee comme `VideoTranscripts::ReportPdf` ; Prawn ne decode que `&amp; &lt; &gt;` dans
`inline_format`, d'ou un echappement maison plutot qu'`html_escape`) : pied de page sur chaque page, numerotation au-dela d'une page,
bloc signature insecable. `Letters::Docx` : WordprocessingML ecrit a la main et zippe par `rubyzip` (gem explicite du Gemfile), en flux
sans cadres positionnes (en enveloppe a fenetre, le destinataire est descendu selon le nombre de lignes de l'expediteur), police Arial, signature en image
inline, pied de page dans `footer1.xml`. L'apercu approxime les sauts de page (le PDF fait foi). Tests : `letter_test.rb`,
`letters_test.rb`, `test/services/letters/`.

### Voyages (rapport IA)
```bash
bin/rails trips:plan[ID]       # enfile la generation du rapport IA d'un voyage (GoodJob)
bin/rails trips:plan_now[ID]   # genere immediatement, sans GoodJob (debogage, Alfred)
```
Le rapport est produit par `Trips::PlanGenerationService` (OpenAI Responses API, outil
`web_search`, sortie structuree `Trips::TripPlanSchema`) dans `TripPlanJob`, et stocke
en jsonb dans `trip_plans.content`. Variables : `OPENAI_API_KEY` (obligatoire),
`OPENAI_TRIP_MODEL` (defaut `gpt-5.6-sol`). Un rapport coute environ 0,3 a 1 EUR.
La carte du monde de l'index vient de `@svg-maps/world` (CC BY 4.0) ; les codes pays
sont les ids de cette carte (ISO alpha-2 minuscule).

### Documentation des depots dans les projets
```bash
bin/rails projects:docs_bundle                  # lit ~/code/SylvainCavalier (ROOT=...), ecrit tmp/project_docs.b64
bin/rails projects:import_docs DRY_RUN=1        # simulation
heroku run --no-tty -x 'bin/rails projects:import_docs FILE=-' < tmp/project_docs.b64   # production
```
`Projects::DocsBundle` range `CLAUDE.md`, `.knowledge/history.md` et `.knowledge/marketing.md` de chaque depot
(`REPOSITORIES` : dossier => projet) en `Document` du projet (domaine `projects`, categorie `reference`, nom
« Projet - fichier »). Idempotent : document remplace seulement si le contenu a change, projet cree s'il manque. Le
paquet transite par l'entree standard et **jamais par git** (le depot est public). Nouveau depot a suivre = une
entree dans `REPOSITORIES` ; les CLAUDE.md de boilerplate non retouches sont volontairement omis.

### Deploiement (Heroku)
```bash
git push heroku master                    # migrations jouees par le `release:` du Procfile
heroku run rails owner:create             # cree le compte unique (premiere mise en ligne)
heroku logs --tail
```
Procedure complete, variables d'environnement et migration des donnees : `DEPLOY.md`.

### Testing (Minitest)
```bash
rails test                          # Run all tests
rails test test/path/to/file.rb    # Run single test file
rails test test/path/to/file.rb:42 # Run specific test at line
```
Sous macOS, la suite lancee telle quelle peut se figer sans rien afficher (workers paralleles tues par la protection
fork d'Objective-C) : lancer `PGGSSENCMODE=disable PARALLEL_WORKERS=1 bin/rails test` (suite complete en quelques secondes).

### Linting
```bash
npm run lint              # ESLint for Vue/JS
npm run lint:fix          # ESLint with auto-fix
bundle exec rubocop       # RuboCop for Ruby
bundle exec rubocop -a    # RuboCop with auto-fix
```

## Architecture

### Request Flow
1. All HTML requests route to `SpaController#index` via catch-all route
2. Vue Router handles client-side navigation
3. API endpoints under `/api` namespace return JSON
4. CSRF token from Rails meta tag attached to all Axios requests

### Frontend Structure (`app/frontend/`)
- **entrypoints/application.js** - Vue app bootstrap with Pinia and Router
- **plugins/axios.js** - Axios instance with CSRF and auth token handling
- **stores/** - Pinia stores (auth, api, counter)
- **composables/** - Reusable Vue composition functions
- **router/** - Vue Router config with navigation guards
- **pages/** - Page components
- **components/** - Reusable Vue components

### Backend Patterns
- `ApplicationController` includes Pundit (authorization) and Pagy (pagination)
- Devise for authentication
- Background jobs via GoodJob (PostgreSQL-based, no Redis)
- Rate limiting via Rack::Attack
- Security headers via SecureHeaders

### Pagy 43 Usage
```ruby
@pagy, @records = pagy(:offset, Model.all)
@pagy, @records = pagy(:keyset, Model.order(:id).all)
```

## Key Dependencies

**Backend:** Rails 8.0, PostgreSQL (+ pgvector), anthropic, neighbor, Devise, Pundit, GoodJob, Pagy 43, PaperTrail
**Frontend:** Vue 3.5, Vite 5, Pinia, Vue Router, Axios, Tailwind CSS 3.4
**Requires:** Ruby 3.3.5, Node 22.x (`.nvmrc`)

## Life Dashboard

Projet du life-dashboard : `life-dashboard` (`/historyupdate` envoie chaque session au journal de bord de ce projet).

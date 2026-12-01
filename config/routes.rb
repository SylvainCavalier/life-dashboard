Rails.application.routes.draw do
  # Connexion uniquement : pas d'inscription publique, pas de reinitialisation
  # de mot de passe par mail (aucun mailer n'est configure en production).
  # Le compte proprietaire se gere via `rails owner:create` / `owner:reset_password`.
  devise_for :users, skip: [:registrations, :passwords], controllers: {
    sessions: 'users/sessions'
  }

  # Changement de mot de passe par le proprietaire, une fois connecte.
  get   "account/password", to: "users/password_changes#edit",   as: :account_password
  patch "account/password", to: "users/password_changes#update"

  # Sonde de disponibilite (Heroku, monitoring externe). Herite de
  # ActionController::Base, donc hors du perimetre de authenticate_user!.
  get "up", to: "rails/health#show", as: :rails_health_check

  root to: 'spa#index'

  # Simple API test endpoint used by the dashboard demo
  namespace :api do
    get 'test', to: 'test#index'
    # Jeton CSRF de la session courante (voir Api::CsrfTokensController)
    get 'csrf_token', to: 'csrf_tokens#show'
    resources :contacts, only: [:index, :create, :update, :destroy]
    # Scan de carte de visite : photo -> OCR Mistral -> champs du formulaire (rien n'est stocke)
    resources :business_card_scans, only: [:create]
    resources :crm_profiles, only: [:index, :create, :update, :destroy]
    resources :password_entries, only: [:index, :create, :destroy] do
      member { get :reveal }
    end
    resource :personal_profile, only: [:show, :create, :update] do
      delete :signature, action: :destroy_signature
    end
    resource :health_profile, only: [:show, :create, :update]
    resources :companies do
      member do
        get :budget
      end
      resources :clients, only: [:index, :create, :update, :destroy]
      resources :quotes, only: [:index, :create, :destroy] do
        member do
          patch :accept
          patch :refuse
          get :pdf
        end
      end
      resources :invoices, only: [:index, :create, :destroy] do
        member do
          patch :mark_paid
          get :pdf
        end
        collection do
          post 'from_quote/:quote_id', action: :from_quote, as: :from_quote
        end
      end
    end
    resources :properties do
      member do
        post :add_photos
        delete 'photos/:photo_id', action: :remove_photo, as: :remove_photo
      end
    end
    resources :events, only: [:index, :create, :update, :destroy] do
      collection do
        get :upcoming
      end
    end
    # Echeances notables (sous l'agenda) : chaque occurrence devient un evenement d'agenda
    resources :deadlines, only: [:index, :create, :update, :destroy]
    # Flux ICS : ?token=... pour les clients calendrier, session Devise sinon.
    get "calendar.ics", to: "calendars#feed"
    # Synchronisation Google Calendar : etat (GET) et declenchement (POST)
    resource :calendar_sync, only: [:show, :create]
    resources :tasks, only: [:index, :create, :update, :destroy]
    resources :notes, only: [:index, :create, :update, :destroy]
    # Module Rappels : notification push a l'heure dite (ReminderDispatchJob), relances, mail de secours
    resources :reminders, only: [:index, :create, :update, :destroy] do
      member do
        post :done
        post :snooze
        post :seen
      end
    end
    resources :push_subscriptions, only: [:index, :create, :destroy] do
      collection { post :test_notification }
    end
    # Rapports du matin d'Alfred (cron 9 h, DailyReportJob)
    resources :daily_reports, only: [:index, :show, :create] do
      member do
        post :regenerate
        post :discuss
      end
    end
    # Dictee vocale (Voxtral) : audio en entree, texte en sortie, rien n'est stocke
    resources :transcriptions, only: [:create]
    # Module Reunions : audio (direct upload) -> transcription, synthese, PDF dans les documents
    resources :meetings, only: [:index, :show, :create, :update, :destroy] do
      member do
        post :regenerate
        post :chunks
        post :finish
      end
    end
    # Outil Videos (page Outils) : video (direct upload ou Downloader) -> transcription, resume, PDF
    # Outils, onglet Comparateur : deux PDF compares par Mistral en tache de fond
    resources :document_comparisons, only: [:index, :show, :create, :destroy]
    resources :video_transcripts, only: [:index, :show, :create, :update, :destroy] do
      collection do
        get :availability
        get :sources
      end
      member do
        post :regenerate
        get :pdf
        post :save_to_documents
      end
    end
    # Module Courrier : brouillons de lettres ; PDF / DOCX generes a la demande, sans
    # enregistrer (POST /export), ou PDF range dans les documents (save_to_documents)
    resources :letters, only: [:index, :show, :create, :update, :destroy] do
      collection do
        get :defaults
        post :export
      end
      member { post :save_to_documents }
    end
    resources :subscriptions, only: [:index, :create, :update, :destroy]
    # Module Assurances : garanties et biens assures imbriques ; les documents d'un contrat
    # passent par /documents avec ?insurance_id= (domaine insurance)
    resources :insurances, only: [:index, :show, :create, :update, :destroy] do
      collection { get :options }
      resources :insurance_coverages, only: [:create, :update, :destroy]
      resources :insured_items, only: [:create, :update, :destroy]
    end
    # Import d'un contrat (PDF ou photo) : extraction Mistral en tache de fond, puis
    # creation apres relecture (POST /confirm)
    resources :insurance_imports, only: [:create, :show, :destroy] do
      member { post :confirm }
    end
    # Module Scripts : scripts de videos, threads et posts, ranges par chaine ou compte
    resources :script_folders, only: [:index, :create, :update, :destroy]
    resources :scripts, only: [:index, :show, :create, :update, :destroy]
    # Module Garanties : objets achetes, fin de garantie, facture jointe (multipart)
    resources :warranties, only: [:index, :create, :update, :destroy]
    # Module Vehicules : carnet d'entretien imbrique ; les documents d'un vehicule passent par
    # /documents avec ?vehicle_id= (domaine vehicles), ses assurances par InsuredItem#vehicle_id
    resources :vehicles, only: [:index, :show, :create, :update, :destroy] do
      resources :vehicle_interventions, only: [:create, :update, :destroy]
    end
    # Module Prets : objets et argent pretes ou empruntes, lies ou non a un contact
    resources :loans, only: [:index, :create, :update, :destroy]
    # Module Prospects : listes d'entreprises et de personnes a demarcher. lookup = recherche au
    # registre des entreprises ; convert = ajout aux contacts et au CRM ; prospect_searches =
    # recherche des personnes d'une entreprise (job, puis creation apres relecture)
    resources :prospect_lists, only: [:index, :create, :update, :destroy]
    resources :prospects, only: [:index, :create, :update, :destroy] do
      collection do
        get :lookup
        post :convert
      end
    end
    resources :prospect_searches, only: [:create, :show, :destroy] do
      member { post :confirm }
    end
    # Module Courses : une liste unique, videe apres les courses, et les cartes d'articles habituels
    resources :shopping_items, only: [:index, :create, :update, :destroy] do
      delete :clear, on: :collection
    end
    resources :shopping_presets, only: [:index, :create, :update, :destroy]
    resources :mail_accounts, only: [:index, :create, :update, :destroy]
    # Module Projets : competences a apprendre, liens, journal et contacts imbriques ; la to-do list et les
    # documents d'un projet passent par /tasks et /documents avec ?project_id=
    resources :projects, only: [:index, :show, :create, :update, :destroy] do
      collection { get :categories }
      resources :project_skills, only: [:create, :update, :destroy]
      resources :project_links, only: [:create, :update, :destroy]
      resources :project_entries, only: [:index, :create, :update, :destroy]
      resources :project_contacts, only: [:index, :create, :update, :destroy]
    end
    # Sessions de code envoyees par /historyupdate, rattrapage par /updatejournal
    # (jeton PROJECT_JOURNAL_TOKEN, sans session)
    resource :project_journal, only: [:create], controller: "project_journal" do
      get "/", action: :index
      post :sync
    end
    resources :budget_entries, only: [:index, :create, :update, :destroy] do
      collection do
        get :summary
      end
    end
    resources :languages, only: [:index, :create, :update, :destroy] do
      member do
        post :log_session
        delete :unlog_session
        get :stats
      end
      collection do
        post :sync_langochat
      end
    end
    resources :useful_sites, only: [:index, :create, :update, :destroy] do
      collection do
        post :fetch_meta
      end
    end
    resources :documents, only: [:index, :create, :update, :destroy] do
      member do
        get :download
      end
      collection do
        get :categories
      end
    end

    resources :file_transfers, only: [:index, :create, :destroy]

    # Module Downloader : telechargements yt-dlp (GET /availability = binaires presents ?,
    # GET /:id/file = fichier local ou redirection vers l'URL pre-signee OVH)
    resources :video_folders, only: [:index, :show, :create, :update, :destroy]
    resources :video_downloads, only: [:index, :show, :create, :destroy] do
      collection { get :availability }
      member { get :file }
    end

    # Module Voyages : rapport IA (POST /plan, asynchrone) et planning jour par jour
    resources :trips do
      member { post :plan }
      resources :trip_items, only: [:create, :update, :destroy]
    end

    # Module Sentinelle : veille hebdomadaire par domaine (POST /run, asynchrone).
    # Une semaine est identifiee par son lundi : /api/sentinel_domains/droit_travail/weeks/2026-09-14
    resources :sentinel_domains, only: [:index], param: :key do
      resources :sentinel_weeks, path: "weeks", only: [:index, :show, :destroy], param: :monday do
        member { post :run }
      end
      resources :sentinel_sources, path: "sources", only: [:index, :create] do
        collection { post :restore_defaults }
      end
    end
    resources :sentinel_sources, only: [:update, :destroy]
    resources :sentinel_documents, only: [:show]

    # Textos : Alfred par SMS (Twilio). Le webhook entrant est hors de /api, voir plus bas.
    resource :sms, only: [:show, :update], controller: "sms"
    resources :sms_correspondents, only: [:create, :update, :destroy] do
      member do
        get :messages
        post :send_text
      end
    end

    # Alfred : agent IA du dashboard (chat + corpus RAG). Une ecriture proposee par
    # Alfred ne s'execute que par POST /alfred_actions/:id/confirm.
    resource :alfred, only: [:show, :update], controller: "alfred" do
      get :prompt
      post :reindex
    end
    resources :alfred_conversations, only: [:index, :show, :create, :destroy] do
      member do
        post :message
        get :export
      end
    end
    resources :alfred_actions, only: [] do
      member do
        post :confirm
        post :cancel
      end
    end
    resources :alfred_memories, only: [:index, :create, :update, :destroy]

    # CV module
    resources :cv_experiences, only: [:index, :create, :update, :destroy]
    resources :cv_formations, only: [:index, :create, :update, :destroy]
    resources :cv_skills, only: [:index, :create, :update, :destroy]
    resources :cv_interests, only: [:index, :create, :update, :destroy]
    resources :cv_pitches, only: [:index, :create, :update, :destroy]
    resource :cv_setting, only: [:show, :update] do
      delete :photo, action: :destroy_photo
    end
    get  "cv/data",        to: "cvs#data"
    post "cv/export_pdf",  to: "cvs#export_pdf"
  end

  # Liens publics de partage de fichiers (WeTransfer perso)
  # SMS entrants : public, authentifie par la signature Twilio.
  post 'webhooks/twilio/sms', to: 'twilio_webhooks#sms'

  get 't/:token', to: 'transfers#show', as: :transfer
  get 't/:token/download', to: 'transfers#download', as: :download_transfer

get '*path', to: 'spa#index', constraints: ->(req) { !req.xhr? && req.format.html? }
end

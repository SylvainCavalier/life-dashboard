# Good Job configuration
Rails.application.configure do
  # En test, l'adaptateur de test de Rails : les jobs sont enregistres sans etre
  # executes (assert_enqueued_with...). Avec GoodJob en mode inline, un
  # perform_later dans un test executerait le job pour de vrai, par exemple un
  # appel a l'API OpenAI du module Voyages.
  config.active_job.queue_adapter = Rails.env.test? ? :test : :good_job

  # Configure Good Job to use PostgreSQL for job storage
  # Jobs will be stored in the same database as your application
  config.good_job.enable_cron = true
  config.good_job.cron = {
    langochat_sync: {
      cron: "0 22 * * *",
      class: "LangochatSyncJob",
      description: "Synchronise les sessions Langochat quotidiennement a 22h"
    },
    purge_expired_file_transfers: {
      cron: "15 * * * *",
      class: "PurgeExpiredFileTransfersJob",
      description: "Supprime les fichiers partages expires (bucket OVH + base) toutes les heures"
    },
    google_calendar_pull: {
      cron: "*/10 * * * *",
      class: "GoogleCalendarPullJob",
      description: "Recopie l'agenda Google dans la table events toutes les 10 minutes (sans effet si non configure)"
    },
    reminder_dispatch: {
      cron: "* * * * *",
      class: "ReminderDispatchJob",
      description: "Envoie les rappels echus (notification push, relances, mail de secours) chaque minute"
    },
    event_notification: {
      cron: "* * * * *",
      class: "EventNotificationJob",
      description: "Previent par notification push des rendez-vous a venir (reminder_minutes avant, 1 h par defaut)"
    },
    deadline_events: {
      cron: "15 4 * * *",
      class: "DeadlineEventsJob",
      description: "Prolonge dans l'agenda les occurrences des echeances notables recurrentes (fenetre de 12 mois)"
    },
    # Toutes les 15 min de 9 h a 11 h : un seul rapport par jour (DailyReport.run! est
    # idempotent), les passages suivants rattrapent un dyno qui redemarrait a 9 h pile.
    daily_report: {
      cron: "*/15 9-10 * * * Europe/Paris",
      class: "DailyReportJob",
      description: "Rapport du matin d'Alfred a 9h (rattrapage jusqu'a 11h si le dyno redemarrait)"
    },
    project_journal: {
      cron: "5 * * * *",
      class: "ProjectJournalJob",
      description: "Consigne au journal de bord de leur projet les rendez-vous passes (Event avec project_id)"
    },
    crm_appointments: {
      cron: "5 0 * * * Europe/Paris",
      class: "CrmAppointmentsJob",
      description: "CRM : un prochain rendez-vous passe devient le dernier contact"
    },
    alfred_reindex: {
      cron: "30 4 * * *",
      class: "AlfredReindexJob",
      description: "Rattrape l'index du corpus d'Alfred chaque nuit (enregistrements manquants, echecs, orphelins)"
    }
  }

  # Un seul dyno Heroku Basic : pas de process worker separe, les jobs et les
  # crons tournent dans le process web. Passer GOOD_JOB_EXECUTION_MODE=external
  # et decommenter la ligne `worker:` du Procfile le jour ou un worker dedie
  # est ajoute.
  config.good_job.execution_mode = ENV.fetch("GOOD_JOB_EXECUTION_MODE", "async").to_sym if Rails.env.production?

  # Preserve job records for debugging
  config.good_job.preserve_job_records = true
  
  # Clean up old jobs after 7 days
  config.good_job.cleanup_preserved_jobs_before_seconds_ago = 7.days.to_i
  
  # Set maximum number of threads
  config.good_job.max_threads = ENV.fetch("GOOD_JOB_MAX_THREADS", 5).to_i

  # Deux reserves de threads. "media" (VideoDownloadJob, VideoTranscriptJob : yt-dlp et
  # ffmpeg, une centaine de Mo chacun) n'a qu'un thread : sur un dyno de 512 Mo, des
  # telechargements lances en meme temps (comptes d'amis compris) attendent leur tour
  # au lieu de s'empiler en memoire. Le reste ne passe jamais derriere eux.
  config.good_job.queues = ENV.fetch("GOOD_JOB_QUEUES", "media:1;-media:#{config.good_job.max_threads}")
  
  # LISTEN/NOTIFY : les jobs sont pris en charge immediatement plutot qu'au
  # prochain sondage. Utile en mode async ou le process web fait aussi worker.
  config.good_job.enable_listen_notify = !Rails.env.test?
end

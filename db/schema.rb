# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_12_01_150924) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "vector"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "alfred_actions", force: :cascade do |t|
    t.bigint "alfred_conversation_id", null: false
    t.bigint "alfred_message_id"
    t.string "operation", null: false
    t.string "target_model", null: false
    t.bigint "record_id"
    t.text "payload", null: false
    t.string "summary"
    t.string "status", default: "proposed", null: false
    t.text "error"
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "auto_confirmed", default: false, null: false
    t.index ["alfred_conversation_id"], name: "index_alfred_actions_on_alfred_conversation_id"
    t.index ["alfred_message_id"], name: "index_alfred_actions_on_alfred_message_id"
    t.index ["status"], name: "index_alfred_actions_on_status"
  end

  create_table "alfred_chunks", force: :cascade do |t|
    t.string "source_type", null: false
    t.bigint "source_id", null: false
    t.string "kind", default: "record", null: false
    t.integer "position", default: 0, null: false
    t.string "label", null: false
    t.date "source_date"
    t.text "content", null: false
    t.text "content_fold"
    t.virtual "content_tsv", type: :tsvector, as: "to_tsvector('french'::regconfig, COALESCE(content_fold, ''::text))", stored: true
    t.integer "token_count"
    t.vector "embedding", limit: 1024
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["content_tsv"], name: "index_alfred_chunks_on_content_tsv", using: :gin
    t.index ["embedding"], name: "index_alfred_chunks_on_embedding_hnsw", opclass: :vector_cosine_ops, using: :hnsw
    t.index ["source_type", "source_id", "kind", "position"], name: "index_alfred_chunks_on_source_kind_position", unique: true
    t.index ["source_type", "source_id"], name: "index_alfred_chunks_on_source"
  end

  create_table "alfred_conversations", force: :cascade do |t|
    t.string "title"
    t.datetime "last_message_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "daily_report_id"
    t.bigint "sms_correspondent_id"
    t.index ["daily_report_id"], name: "index_alfred_conversations_on_daily_report_id"
    t.index ["last_message_at"], name: "index_alfred_conversations_on_last_message_at"
    t.index ["sms_correspondent_id"], name: "index_alfred_conversations_on_sms_correspondent_id"
  end

  create_table "alfred_index_entries", force: :cascade do |t|
    t.string "source_type", null: false
    t.bigint "source_id", null: false
    t.string "status", default: "pending", null: false
    t.string "record_digest"
    t.string "file_digest"
    t.string "file_extractor"
    t.integer "chunks_count", default: 0, null: false
    t.text "error"
    t.datetime "indexed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_type", "source_id"], name: "index_alfred_index_entries_on_source", unique: true
    t.index ["status"], name: "index_alfred_index_entries_on_status"
  end

  create_table "alfred_memories", force: :cascade do |t|
    t.text "content", null: false
    t.string "category", default: "other", null: false
    t.string "subject_type"
    t.bigint "subject_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_alfred_memories_on_category"
  end

  create_table "alfred_messages", force: :cascade do |t|
    t.bigint "alfred_conversation_id", null: false
    t.string "role", null: false
    t.string "status", default: "done", null: false
    t.text "content"
    t.jsonb "steps", default: [], null: false
    t.jsonb "sources", default: [], null: false
    t.text "error"
    t.string "model"
    t.integer "input_tokens"
    t.integer "output_tokens"
    t.integer "cached_tokens"
    t.integer "latency_ms"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["alfred_conversation_id"], name: "index_alfred_messages_on_alfred_conversation_id"
  end

  create_table "alfred_settings", force: :cascade do |t|
    t.text "custom_instructions"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "prompt_overrides", default: {}, null: false
    t.jsonb "suggestions", default: [], null: false
    t.text "sms_public_facts"
    t.datetime "sms_open_until"
    t.jsonb "auto_confirm", default: [], null: false
  end

  create_table "budget_entries", force: :cascade do |t|
    t.string "name", null: false
    t.string "entry_type", null: false
    t.string "recurrence", default: "fixed", null: false
    t.string "category"
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.integer "month"
    t.integer "year"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "notes"
    t.index ["entry_type", "recurrence"], name: "index_budget_entries_on_entry_type_and_recurrence"
    t.index ["year", "month"], name: "index_budget_entries_on_year_and_month"
  end

  create_table "calendar_syncs", force: :cascade do |t|
    t.string "status", default: "idle", null: false
    t.datetime "last_synced_at"
    t.datetime "started_at"
    t.text "last_error"
    t.integer "pulled_count", default: 0, null: false
    t.integer "pushed_count", default: 0, null: false
    t.integer "deleted_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "clients", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.string "name"
    t.string "email"
    t.string "phone"
    t.string "siret"
    t.string "vat_number"
    t.string "address_line1"
    t.string "address_line2"
    t.string "postal_code"
    t.string "city"
    t.string "country"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_clients_on_company_id"
  end

  create_table "companies", force: :cascade do |t|
    t.string "trade_name", null: false
    t.string "legal_form"
    t.string "siren"
    t.string "siret"
    t.string "vat_number"
    t.string "activity"
    t.string "status", default: "active"
    t.date "creation_date"
    t.decimal "capital", precision: 12, scale: 2
    t.decimal "revenue", precision: 12, scale: 2
    t.integer "employees_count"
    t.string "address_line1"
    t.string "address_line2"
    t.string "postal_code"
    t.string "city"
    t.string "country", default: "France"
    t.string "website"
    t.string "email"
    t.string "phone"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "rcs"
    t.string "ape_code"
    t.string "idcc"
    t.string "legal_representative_name"
  end

  create_table "contacts", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name", null: false
    t.date "birth_date"
    t.string "gender"
    t.string "occupation"
    t.string "city"
    t.string "phone"
    t.string "email"
    t.date "last_contacted_on"
    t.string "relationship_type", default: "connaissance", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "followed", default: false, null: false
    t.text "notes"
    t.text "likes"
    t.text "dislikes"
    t.text "loans"
    t.string "address"
    t.string "met_through"
    t.integer "met_year"
    t.string "social_instagram"
    t.string "social_linkedin"
    t.string "social_twitter"
    t.string "social_facebook"
    t.string "social_tiktok"
    t.string "social_snapchat"
    t.string "social_youtube"
    t.index ["last_name", "first_name"], name: "index_contacts_on_last_name_and_first_name"
    t.index ["relationship_type"], name: "index_contacts_on_relationship_type"
  end

  create_table "crm_profiles", force: :cascade do |t|
    t.bigint "contact_id", null: false
    t.string "priority", default: "moyenne", null: false
    t.date "last_contact_on"
    t.string "last_contact_method"
    t.date "next_appointment_on"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id"], name: "index_crm_profiles_on_contact_id", unique: true
  end

  create_table "cv_experiences", force: :cascade do |t|
    t.string "title", null: false
    t.string "company", null: false
    t.string "location"
    t.text "description"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "start_year", null: false
    t.integer "end_year"
    t.string "category"
    t.string "domain", default: [], array: true
    t.index ["position"], name: "index_cv_experiences_on_position"
    t.index ["start_year"], name: "index_cv_experiences_on_start_year"
  end

  create_table "cv_formations", force: :cascade do |t|
    t.string "title", null: false
    t.string "institution"
    t.string "category", default: "diplome", null: false
    t.string "location"
    t.text "description"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "start_year"
    t.integer "end_year"
    t.index ["category"], name: "index_cv_formations_on_category"
    t.index ["position"], name: "index_cv_formations_on_position"
    t.index ["start_year"], name: "index_cv_formations_on_start_year"
  end

  create_table "cv_interests", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["position"], name: "index_cv_interests_on_position"
  end

  create_table "cv_pitches", force: :cascade do |t|
    t.string "title", null: false
    t.text "content", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["position"], name: "index_cv_pitches_on_position"
  end

  create_table "cv_settings", force: :cascade do |t|
    t.string "default_template", default: "classic", null: false
    t.string "default_color", default: "indigo", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "active_pitch_id"
    t.index ["active_pitch_id"], name: "index_cv_settings_on_active_pitch_id"
  end

  create_table "cv_skills", force: :cascade do |t|
    t.string "name", null: false
    t.string "category", default: "autre", null: false
    t.string "level"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_cv_skills_on_category"
    t.index ["position"], name: "index_cv_skills_on_position"
  end

  create_table "daily_reports", force: :cascade do |t|
    t.date "report_date", null: false
    t.boolean "weekend", default: false, null: false
    t.string "status", default: "pending", null: false
    t.string "step"
    t.text "snapshot"
    t.text "content"
    t.text "error"
    t.string "model"
    t.integer "input_tokens"
    t.integer "output_tokens"
    t.datetime "requested_at"
    t.datetime "finished_at"
    t.datetime "notified_at"
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["report_date"], name: "index_daily_reports_on_report_date", unique: true
  end

  create_table "deadlines", force: :cascade do |t|
    t.string "title", null: false
    t.string "category", default: "autre", null: false
    t.date "due_on", null: false
    t.string "recurrence", default: "none", null: false
    t.date "ends_on"
    t.decimal "amount", precision: 10, scale: 2
    t.text "notes"
    t.date "generated_until"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["due_on"], name: "index_deadlines_on_due_on"
  end

  create_table "document_comparisons", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "status", default: "pending", null: false
    t.string "name_a"
    t.string "name_b"
    t.text "focus"
    t.jsonb "result"
    t.jsonb "extractors"
    t.text "error"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_document_comparisons_on_user_id"
  end

  create_table "documents", force: :cascade do |t|
    t.string "domain", null: false
    t.string "name", null: false
    t.string "category"
    t.date "document_date"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "company_id"
    t.bigint "project_id"
    t.bigint "insurance_id"
    t.bigint "vehicle_id"
    t.index ["company_id"], name: "index_documents_on_company_id"
    t.index ["domain", "category"], name: "index_documents_on_domain_and_category"
    t.index ["domain"], name: "index_documents_on_domain"
    t.index ["insurance_id"], name: "index_documents_on_insurance_id"
    t.index ["project_id"], name: "index_documents_on_project_id"
    t.index ["vehicle_id"], name: "index_documents_on_vehicle_id"
  end

  create_table "embedding_caches", force: :cascade do |t|
    t.string "provider", null: false
    t.string "model", null: false
    t.string "content_hash", null: false
    t.vector "embedding", limit: 1024, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "model", "content_hash"], name: "index_embedding_caches_on_provider_model_hash", unique: true
  end

  create_table "events", force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.string "event_type", default: "autre", null: false
    t.datetime "start_time", null: false
    t.datetime "end_time"
    t.string "location"
    t.string "color", default: "#6366f1"
    t.boolean "all_day", default: false
    t.integer "reminder_minutes", default: 60
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "google_event_id"
    t.datetime "google_updated_at"
    t.bigint "deadline_id"
    t.datetime "notified_at"
    t.bigint "project_id"
    t.datetime "journaled_at"
    t.index ["deadline_id"], name: "index_events_on_deadline_id"
    t.index ["event_type"], name: "index_events_on_event_type"
    t.index ["google_event_id"], name: "index_events_on_google_event_id", unique: true
    t.index ["project_id"], name: "index_events_on_project_id"
    t.index ["start_time"], name: "index_events_on_start_time"
  end

  create_table "file_transfers", force: :cascade do |t|
    t.string "token", null: false
    t.string "label"
    t.datetime "expires_at", null: false
    t.integer "download_count", default: 0, null: false
    t.datetime "last_downloaded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["expires_at"], name: "index_file_transfers_on_expires_at"
    t.index ["token"], name: "index_file_transfers_on_token", unique: true
    t.index ["user_id"], name: "index_file_transfers_on_user_id"
  end

  create_table "good_job_batches", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "description"
    t.jsonb "serialized_properties"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_discard"
    t.text "callback_queue_name"
    t.integer "callback_priority"
    t.datetime "enqueued_at"
    t.datetime "discarded_at"
    t.datetime "finished_at"
    t.datetime "jobs_finished_at"
  end

  create_table "good_job_executions", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "active_job_id", null: false
    t.text "job_class"
    t.text "queue_name"
    t.jsonb "serialized_params"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.text "error"
    t.integer "error_event", limit: 2
    t.text "error_backtrace", array: true
    t.uuid "process_id"
    t.interval "duration"
    t.index ["active_job_id", "created_at"], name: "index_good_job_executions_on_active_job_id_and_created_at"
    t.index ["process_id", "created_at"], name: "index_good_job_executions_on_process_id_and_created_at"
  end

  create_table "good_job_processes", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "state"
    t.integer "lock_type", limit: 2
  end

  create_table "good_job_settings", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "key"
    t.jsonb "value"
    t.index ["key"], name: "index_good_job_settings_on_key", unique: true
  end

  create_table "good_jobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.text "queue_name"
    t.integer "priority"
    t.jsonb "serialized_params"
    t.datetime "scheduled_at"
    t.datetime "performed_at"
    t.datetime "finished_at"
    t.text "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.uuid "active_job_id"
    t.text "concurrency_key"
    t.text "cron_key"
    t.uuid "retried_good_job_id"
    t.datetime "cron_at"
    t.uuid "batch_id"
    t.uuid "batch_callback_id"
    t.boolean "is_discrete"
    t.integer "executions_count"
    t.text "job_class"
    t.integer "error_event", limit: 2
    t.text "labels", array: true
    t.uuid "locked_by_id"
    t.datetime "locked_at"
    t.index ["active_job_id", "created_at"], name: "index_good_jobs_on_active_job_id_and_created_at"
    t.index ["batch_callback_id"], name: "index_good_jobs_on_batch_callback_id", where: "(batch_callback_id IS NOT NULL)"
    t.index ["batch_id"], name: "index_good_jobs_on_batch_id", where: "(batch_id IS NOT NULL)"
    t.index ["concurrency_key", "created_at"], name: "index_good_jobs_on_concurrency_key_and_created_at"
    t.index ["concurrency_key"], name: "index_good_jobs_on_concurrency_key_when_unfinished", where: "(finished_at IS NULL)"
    t.index ["cron_key", "created_at"], name: "index_good_jobs_on_cron_key_and_created_at_cond", where: "(cron_key IS NOT NULL)"
    t.index ["cron_key", "cron_at"], name: "index_good_jobs_on_cron_key_and_cron_at_cond", unique: true, where: "(cron_key IS NOT NULL)"
    t.index ["finished_at"], name: "index_good_jobs_jobs_on_finished_at", where: "((retried_good_job_id IS NULL) AND (finished_at IS NOT NULL))"
    t.index ["labels"], name: "index_good_jobs_on_labels", where: "(labels IS NOT NULL)", using: :gin
    t.index ["locked_by_id"], name: "index_good_jobs_on_locked_by_id", where: "(locked_by_id IS NOT NULL)"
    t.index ["priority", "created_at"], name: "index_good_job_jobs_for_candidate_lookup", where: "(finished_at IS NULL)"
    t.index ["priority", "created_at"], name: "index_good_jobs_jobs_on_priority_created_at_when_unfinished", order: { priority: "DESC NULLS LAST" }, where: "(finished_at IS NULL)"
    t.index ["priority", "scheduled_at"], name: "index_good_jobs_on_priority_scheduled_at_unfinished_unlocked", where: "((finished_at IS NULL) AND (locked_by_id IS NULL))"
    t.index ["queue_name", "scheduled_at"], name: "index_good_jobs_on_queue_name_and_scheduled_at", where: "(finished_at IS NULL)"
    t.index ["scheduled_at"], name: "index_good_jobs_on_scheduled_at", where: "(finished_at IS NULL)"
  end

  create_table "health_profiles", force: :cascade do |t|
    t.string "blood_type"
    t.text "allergies"
    t.text "current_medications"
    t.text "medical_history"
    t.string "attending_physician"
    t.string "attending_physician_phone"
    t.text "specialists"
    t.string "social_security_number"
    t.string "health_insurance_name"
    t.string "health_insurance_number"
    t.string "health_insurance_website"
    t.string "ameli_url", default: "https://www.ameli.fr"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "height_cm"
    t.decimal "weight_kg", precision: 5, scale: 1
  end

  create_table "insurance_coverages", force: :cascade do |t|
    t.bigint "insurance_id", null: false
    t.string "name", null: false
    t.boolean "included", default: true, null: false
    t.string "ceiling"
    t.string "deductible"
    t.text "conditions"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["insurance_id"], name: "index_insurance_coverages_on_insurance_id"
  end

  create_table "insurance_imports", force: :cascade do |t|
    t.string "status", default: "pending", null: false
    t.jsonb "draft"
    t.string "extractor"
    t.text "error"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "insurances", force: :cascade do |t|
    t.string "name", null: false
    t.string "insurance_type", null: false
    t.string "insurer"
    t.string "policy_number"
    t.string "status", default: "active", null: false
    t.date "start_date"
    t.date "end_date"
    t.date "renewal_date"
    t.decimal "premium", precision: 10, scale: 2
    t.string "premium_frequency", default: "yearly", null: false
    t.text "conditions"
    t.text "notes"
    t.string "advisor_name"
    t.string "advisor_phone"
    t.string "advisor_email"
    t.string "claims_phone"
    t.string "website_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["insurance_type"], name: "index_insurances_on_insurance_type"
  end

  create_table "insured_items", force: :cascade do |t|
    t.bigint "insurance_id", null: false
    t.bigint "property_id"
    t.string "name", null: false
    t.string "kind", default: "autre", null: false
    t.text "description"
    t.decimal "value", precision: 12, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "vehicle_id"
    t.index ["insurance_id"], name: "index_insured_items_on_insurance_id"
    t.index ["property_id"], name: "index_insured_items_on_property_id"
    t.index ["vehicle_id"], name: "index_insured_items_on_vehicle_id"
  end

  create_table "invoice_items", force: :cascade do |t|
    t.bigint "invoice_id", null: false
    t.string "description", null: false
    t.decimal "quantity", precision: 10, scale: 2, default: "1.0", null: false
    t.string "unit", default: "unite"
    t.decimal "unit_price", precision: 10, scale: 2, null: false
    t.decimal "total_ht", precision: 10, scale: 2, null: false
    t.integer "position", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "discount_type", default: "none"
    t.decimal "discount_value", precision: 10, scale: 2, default: "0.0"
    t.index ["invoice_id"], name: "index_invoice_items_on_invoice_id"
  end

  create_table "invoices", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "quote_id"
    t.string "number", null: false
    t.string "client_name", null: false
    t.string "client_email"
    t.string "client_phone"
    t.string "client_siret"
    t.string "client_vat_number"
    t.string "client_address_line1"
    t.string "client_address_line2"
    t.string "client_postal_code"
    t.string "client_city"
    t.string "client_country", default: "France"
    t.string "subject"
    t.decimal "total_ht", precision: 10, scale: 2, default: "0.0"
    t.decimal "total_tva", precision: 10, scale: 2, default: "0.0"
    t.decimal "total_ttc", precision: 10, scale: 2, default: "0.0"
    t.decimal "tva_rate", precision: 5, scale: 2, default: "20.0"
    t.string "status", default: "pending", null: false
    t.date "issue_date", null: false
    t.date "due_date"
    t.text "notes"
    t.text "conditions"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "payment_method"
    t.date "paid_at"
    t.bigint "client_id"
    t.index ["client_id"], name: "index_invoices_on_client_id"
    t.index ["company_id", "status"], name: "index_invoices_on_company_id_and_status"
    t.index ["company_id"], name: "index_invoices_on_company_id"
    t.index ["number"], name: "index_invoices_on_number", unique: true
    t.index ["quote_id"], name: "index_invoices_on_quote_id"
  end

  create_table "language_sessions", force: :cascade do |t|
    t.bigint "language_id", null: false
    t.date "practiced_on", null: false
    t.string "source", default: "manual"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["language_id"], name: "index_language_sessions_on_language_id"
  end

  create_table "languages", force: :cascade do |t|
    t.string "name", null: false
    t.string "level", default: "A1", null: false
    t.string "color", default: "#6366f1"
    t.string "flag_emoji"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_languages_on_name", unique: true
  end

  create_table "letters", force: :cascade do |t|
    t.text "sender"
    t.text "recipient"
    t.string "place"
    t.date "letter_date"
    t.string "mention"
    t.string "reference"
    t.string "subject"
    t.jsonb "body", default: {}, null: false
    t.string "signatory"
    t.boolean "include_signature", default: true, null: false
    t.text "footer"
    t.bigint "document_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "window_envelope", default: false, null: false
    t.index ["document_id"], name: "index_letters_on_document_id"
  end

  create_table "loans", force: :cascade do |t|
    t.string "direction", null: false
    t.string "kind", default: "object", null: false
    t.bigint "contact_id"
    t.string "person_name", null: false
    t.string "item"
    t.decimal "amount", precision: 10, scale: 2
    t.decimal "repaid_amount", precision: 10, scale: 2
    t.date "started_on", null: false
    t.date "due_on"
    t.date "returned_on"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id"], name: "index_loans_on_contact_id"
    t.index ["returned_on"], name: "index_loans_on_returned_on"
  end

  create_table "mail_accounts", force: :cascade do |t|
    t.string "email", null: false
    t.string "provider", null: false
    t.string "provider_url", null: false
    t.string "password"
    t.string "imap_server"
    t.integer "imap_port"
    t.string "smtp_server"
    t.integer "smtp_port"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_mail_accounts_on_email", unique: true
  end

  create_table "meetings", force: :cascade do |t|
    t.string "title", null: false
    t.string "kind", default: "in_person", null: false
    t.datetime "held_at", null: false
    t.text "participants"
    t.text "context"
    t.string "status", default: "pending", null: false
    t.string "step"
    t.text "error"
    t.integer "duration_seconds"
    t.jsonb "transcript", default: [], null: false
    t.jsonb "speaker_names", default: {}, null: false
    t.jsonb "summary", default: {}, null: false
    t.string "summary_model"
    t.datetime "requested_at"
    t.datetime "finished_at"
    t.bigint "document_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "project_id"
    t.datetime "journaled_at"
    t.index ["document_id"], name: "index_meetings_on_document_id"
    t.index ["held_at"], name: "index_meetings_on_held_at"
    t.index ["project_id"], name: "index_meetings_on_project_id"
  end

  create_table "notes", force: :cascade do |t|
    t.string "title", null: false
    t.text "content"
    t.date "note_date", default: -> { "CURRENT_DATE" }, null: false
    t.boolean "important", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["important"], name: "index_notes_on_important"
    t.index ["note_date"], name: "index_notes_on_note_date"
  end

  create_table "password_entries", force: :cascade do |t|
    t.string "name", null: false
    t.string "login", null: false
    t.string "password", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "personal_profiles", force: :cascade do |t|
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "maiden_name"
    t.date "birth_date"
    t.string "birth_city"
    t.string "birth_country"
    t.string "nationality"
    t.string "gender"
    t.string "email"
    t.string "phone"
    t.string "mobile_phone"
    t.string "address_line1"
    t.string "address_line2"
    t.string "city"
    t.string "postal_code"
    t.string "state"
    t.string "country"
    t.string "social_security_number"
    t.string "passport_number"
    t.date "passport_expiry"
    t.string "national_id_number"
    t.date "national_id_expiry"
    t.string "driver_license_number"
    t.date "driver_license_expiry"
    t.string "tax_id"
    t.string "occupation"
    t.string "employer"
    t.string "employer_address"
    t.string "professional_email"
    t.string "professional_phone"
    t.string "siret_number"
    t.string "marital_status"
    t.string "spouse_name"
    t.integer "number_of_children"
    t.string "emergency_contact_name"
    t.string "emergency_contact_phone"
    t.string "emergency_contact_relationship"
    t.string "bank_name"
    t.string "iban"
    t.string "bic"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "project_contacts", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "contact_id", null: false
    t.string "role"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id"], name: "index_project_contacts_on_contact_id"
    t.index ["project_id", "contact_id"], name: "index_project_contacts_on_project_id_and_contact_id", unique: true
    t.index ["project_id"], name: "index_project_contacts_on_project_id"
  end

  create_table "project_entries", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "contact_id"
    t.date "occurred_on", null: false
    t.string "kind", default: "travail", null: false
    t.string "title", null: false
    t.text "body"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source", default: "manual", null: false
    t.string "source_ref"
    t.index ["contact_id"], name: "index_project_entries_on_contact_id"
    t.index ["project_id", "occurred_on"], name: "index_project_entries_on_project_id_and_occurred_on"
    t.index ["project_id", "source_ref"], name: "index_project_entries_on_project_id_and_source_ref", unique: true, where: "(source_ref IS NOT NULL)"
    t.index ["project_id"], name: "index_project_entries_on_project_id"
  end

  create_table "project_links", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.string "title", null: false
    t.string "url", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_project_links_on_project_id"
  end

  create_table "project_skills", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.string "name", null: false
    t.string "status", default: "a_apprendre", null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_project_skills_on_project_id"
  end

  create_table "projects", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.string "status", default: "en_cours"
    t.integer "priority", default: 0
    t.integer "progress", default: 0
    t.string "github_url"
    t.string "site_url"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "category", default: "developpement", null: false
    t.string "slug"
    t.index ["category"], name: "index_projects_on_category"
    t.index ["slug"], name: "index_projects_on_slug", unique: true
  end

  create_table "properties", force: :cascade do |t|
    t.string "name", null: false
    t.string "property_type", null: false
    t.string "address_line1"
    t.string "address_line2"
    t.string "postal_code"
    t.string "city"
    t.string "country", default: "France"
    t.decimal "surface", precision: 10, scale: 2
    t.integer "rooms"
    t.integer "bedrooms"
    t.integer "bathrooms"
    t.integer "floors"
    t.integer "construction_year"
    t.date "purchase_date"
    t.decimal "purchase_price", precision: 12, scale: 2
    t.decimal "current_value", precision: 12, scale: 2
    t.decimal "loan_remaining", precision: 12, scale: 2
    t.decimal "monthly_payment", precision: 10, scale: 2
    t.integer "months_remaining"
    t.decimal "monthly_charges", precision: 10, scale: 2
    t.decimal "property_tax", precision: 10, scale: 2
    t.decimal "rental_income", precision: 10, scale: 2
    t.boolean "rented", default: false
    t.string "tenant_name"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "prospect_lists", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.bigint "project_id"
    t.string "target_roles"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_prospect_lists_on_project_id"
  end

  create_table "prospect_searches", force: :cascade do |t|
    t.bigint "prospect_id", null: false
    t.string "status", default: "pending", null: false
    t.string "roles"
    t.jsonb "candidates", default: [], null: false
    t.jsonb "warnings", default: [], null: false
    t.jsonb "stats", default: {}, null: false
    t.text "error"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["prospect_id"], name: "index_prospect_searches_on_prospect_id"
  end

  create_table "prospects", force: :cascade do |t|
    t.bigint "prospect_list_id", null: false
    t.bigint "parent_id"
    t.string "kind", default: "company", null: false
    t.string "name", null: false
    t.string "activity"
    t.string "role"
    t.string "email"
    t.string "email_status"
    t.string "phone"
    t.string "website"
    t.string "linkedin_url"
    t.string "address"
    t.string "city"
    t.string "siren"
    t.string "siret"
    t.string "naf_code"
    t.string "headcount"
    t.boolean "commercial_opposition", default: false, null: false
    t.string "source", default: "manual", null: false
    t.string "source_url"
    t.date "collected_on"
    t.string "status", default: "new", null: false
    t.bigint "contact_id"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id"], name: "index_prospects_on_contact_id"
    t.index ["parent_id"], name: "index_prospects_on_parent_id"
    t.index ["prospect_list_id"], name: "index_prospects_on_prospect_list_id"
    t.index ["siren"], name: "index_prospects_on_siren"
    t.index ["status"], name: "index_prospects_on_status"
  end

  create_table "push_subscriptions", force: :cascade do |t|
    t.text "endpoint", null: false
    t.string "p256dh", null: false
    t.string "auth", null: false
    t.string "user_agent"
    t.datetime "last_success_at"
    t.datetime "last_failure_at"
    t.string "last_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["endpoint"], name: "index_push_subscriptions_on_endpoint", unique: true
  end

  create_table "quote_items", force: :cascade do |t|
    t.bigint "quote_id", null: false
    t.string "description", null: false
    t.decimal "quantity", precision: 10, scale: 2, default: "1.0", null: false
    t.string "unit", default: "unite"
    t.decimal "unit_price", precision: 10, scale: 2, null: false
    t.decimal "total_ht", precision: 10, scale: 2, null: false
    t.integer "position", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "discount_type", default: "none"
    t.decimal "discount_value", precision: 10, scale: 2, default: "0.0"
    t.index ["quote_id"], name: "index_quote_items_on_quote_id"
  end

  create_table "quotes", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.string "number", null: false
    t.string "client_name", null: false
    t.string "client_email"
    t.string "client_phone"
    t.string "client_siret"
    t.string "client_vat_number"
    t.string "client_address_line1"
    t.string "client_address_line2"
    t.string "client_postal_code"
    t.string "client_city"
    t.string "client_country", default: "France"
    t.string "subject"
    t.decimal "total_ht", precision: 10, scale: 2, default: "0.0"
    t.decimal "total_tva", precision: 10, scale: 2, default: "0.0"
    t.decimal "total_ttc", precision: 10, scale: 2, default: "0.0"
    t.decimal "tva_rate", precision: 5, scale: 2, default: "20.0"
    t.string "status", default: "pending", null: false
    t.date "issue_date", null: false
    t.date "validity_date"
    t.text "notes"
    t.text "conditions"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "client_id"
    t.index ["client_id"], name: "index_quotes_on_client_id"
    t.index ["company_id", "status"], name: "index_quotes_on_company_id_and_status"
    t.index ["company_id"], name: "index_quotes_on_company_id"
    t.index ["number"], name: "index_quotes_on_number", unique: true
  end

  create_table "reminders", force: :cascade do |t|
    t.string "title", null: false
    t.text "notes"
    t.datetime "remind_at", null: false
    t.string "recurrence", default: "none", null: false
    t.string "remindable_type"
    t.bigint "remindable_id"
    t.integer "attempts", default: 0, null: false
    t.datetime "notified_at"
    t.datetime "last_attempt_at"
    t.datetime "acknowledged_at"
    t.datetime "email_sent_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["completed_at"], name: "index_reminders_on_completed_at"
    t.index ["remind_at"], name: "index_reminders_on_remind_at"
    t.index ["remindable_type", "remindable_id"], name: "index_reminders_on_remindable"
  end

  create_table "script_folders", force: :cascade do |t|
    t.string "name", null: false
    t.string "platform", default: "youtube", null: false
    t.string "handle"
    t.string "url"
    t.text "description"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_script_folders_on_lower_name", unique: true
  end

  create_table "scripts", force: :cascade do |t|
    t.bigint "script_folder_id"
    t.string "title", null: false
    t.string "kind", default: "video", null: false
    t.string "status", default: "idea", null: false
    t.text "body", default: "", null: false
    t.text "notes"
    t.date "planned_on"
    t.date "published_on"
    t.string "published_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["script_folder_id"], name: "index_scripts_on_script_folder_id"
    t.index ["status"], name: "index_scripts_on_status"
    t.index ["updated_at"], name: "index_scripts_on_updated_at"
  end

  create_table "sentinel_documents", force: :cascade do |t|
    t.bigint "sentinel_source_id", null: false
    t.string "domain", null: false
    t.date "monday", null: false
    t.string "external_id", null: false
    t.string "kind", null: false
    t.string "title", null: false
    t.string "url"
    t.string "author"
    t.datetime "published_at"
    t.text "raw_content"
    t.jsonb "raw_metadata", default: {}, null: false
    t.boolean "relevant"
    t.string "relevance_reason"
    t.string "display_title"
    t.text "tldr"
    t.jsonb "key_points", default: [], null: false
    t.string "importance"
    t.jsonb "categories", default: [], null: false
    t.string "summary_model"
    t.datetime "summarized_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["domain", "monday"], name: "index_sentinel_documents_on_domain_and_monday"
    t.index ["sentinel_source_id", "external_id"], name: "index_sentinel_documents_on_sentinel_source_id_and_external_id", unique: true
    t.index ["sentinel_source_id"], name: "index_sentinel_documents_on_sentinel_source_id"
  end

  create_table "sentinel_sources", force: :cascade do |t|
    t.string "domain", null: false
    t.string "name", null: false
    t.string "slug", null: false
    t.string "url"
    t.string "adapter"
    t.string "feed_url"
    t.boolean "web_search", default: false, null: false
    t.boolean "on_topic", default: false, null: false
    t.string "language", default: "fr", null: false
    t.boolean "active", default: true, null: false
    t.datetime "last_collected_at"
    t.integer "last_documents_count"
    t.text "last_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["domain", "slug"], name: "index_sentinel_sources_on_domain_and_slug", unique: true
  end

  create_table "sentinel_weeks", force: :cascade do |t|
    t.string "domain", null: false
    t.date "monday", null: false
    t.string "status", default: "pending", null: false
    t.string "step"
    t.integer "progress_done", default: 0, null: false
    t.integer "progress_total", default: 0, null: false
    t.text "error"
    t.jsonb "warnings", default: [], null: false
    t.datetime "requested_at"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.jsonb "digest", default: {}, null: false
    t.string "digest_model"
    t.datetime "digest_generated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["domain", "monday"], name: "index_sentinel_weeks_on_domain_and_monday", unique: true
  end

  create_table "shopping_items", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "checked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_shopping_items_on_lower_name", unique: true
  end

  create_table "shopping_presets", force: :cascade do |t|
    t.string "name", null: false
    t.string "icon"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_shopping_presets_on_lower_name", unique: true
  end

  create_table "sms_correspondents", force: :cascade do |t|
    t.string "name", null: false
    t.string "phone", null: false
    t.bigint "contact_id"
    t.boolean "owner", default: false, null: false
    t.boolean "enabled", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "replying_since"
    t.boolean "temporary", default: false, null: false
    t.index ["contact_id"], name: "index_sms_correspondents_on_contact_id"
    t.index ["phone"], name: "index_sms_correspondents_on_phone", unique: true
  end

  create_table "sms_messages", force: :cascade do |t|
    t.bigint "sms_correspondent_id", null: false
    t.string "direction", null: false
    t.text "body", null: false
    t.string "status", null: false
    t.string "twilio_sid"
    t.text "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["sms_correspondent_id", "created_at"], name: "index_sms_messages_on_sms_correspondent_id_and_created_at"
    t.index ["sms_correspondent_id"], name: "index_sms_messages_on_sms_correspondent_id"
    t.index ["twilio_sid"], name: "index_sms_messages_on_twilio_sid", unique: true
  end

  create_table "subscriptions", force: :cascade do |t|
    t.string "name", null: false
    t.decimal "cost", precision: 8, scale: 2, null: false
    t.string "billing_cycle", default: "monthly", null: false
    t.string "category"
    t.date "start_date"
    t.date "end_date"
    t.string "url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "tasks", force: :cascade do |t|
    t.string "description", null: false
    t.integer "priority", default: 3, null: false
    t.date "deadline"
    t.boolean "completed", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "project_id"
    t.index ["completed"], name: "index_tasks_on_completed"
    t.index ["priority"], name: "index_tasks_on_priority"
    t.index ["project_id"], name: "index_tasks_on_project_id"
  end

  create_table "trip_items", force: :cascade do |t|
    t.bigint "trip_id", null: false
    t.date "day", null: false
    t.string "kind", default: "autre", null: false
    t.string "title", null: false
    t.string "url"
    t.time "start_time"
    t.decimal "cost", precision: 10, scale: 2
    t.text "notes"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["trip_id", "day"], name: "index_trip_items_on_trip_id_and_day"
    t.index ["trip_id"], name: "index_trip_items_on_trip_id"
  end

  create_table "trip_plans", force: :cascade do |t|
    t.bigint "trip_id", null: false
    t.string "status", default: "pending", null: false
    t.jsonb "content", default: {}, null: false
    t.string "model"
    t.text "error"
    t.datetime "requested_at"
    t.datetime "started_at"
    t.datetime "generated_at"
    t.decimal "estimated_total_eur", precision: 10, scale: 2
    t.string "input_fingerprint"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["trip_id"], name: "index_trip_plans_on_trip_id", unique: true
  end

  create_table "trips", force: :cascade do |t|
    t.string "destination", null: false
    t.string "country_code", limit: 2, null: false
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.integer "travelers", default: 1, null: false
    t.string "departure_city", default: "Paris"
    t.string "status", default: "envisage", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["country_code"], name: "index_trips_on_country_code"
    t.index ["start_date"], name: "index_trips_on_start_date"
    t.index ["status"], name: "index_trips_on_status"
  end

  create_table "useful_sites", force: :cascade do |t|
    t.string "name", null: false
    t.string "url", null: false
    t.string "description"
    t.string "category", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_useful_sites_on_category"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "must_change_password", default: false, null: false
    t.string "role", default: "friend", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  create_table "vehicle_interventions", force: :cascade do |t|
    t.bigint "vehicle_id", null: false
    t.date "occurred_on", null: false
    t.string "kind", default: "entretien", null: false
    t.string "title", null: false
    t.integer "mileage"
    t.decimal "cost", precision: 10, scale: 2
    t.string "garage"
    t.string "outcome"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["vehicle_id", "occurred_on"], name: "index_vehicle_interventions_on_vehicle_id_and_occurred_on"
    t.index ["vehicle_id"], name: "index_vehicle_interventions_on_vehicle_id"
  end

  create_table "vehicles", force: :cascade do |t|
    t.string "name", null: false
    t.string "vehicle_type", default: "voiture", null: false
    t.string "status", default: "active", null: false
    t.string "brand"
    t.string "model"
    t.string "version"
    t.integer "year"
    t.string "registration_number"
    t.string "vin"
    t.date "first_registration_on"
    t.string "fuel"
    t.integer "fiscal_power"
    t.integer "power_hp"
    t.integer "engine_displacement"
    t.string "color"
    t.string "tire_size"
    t.string "oil_type"
    t.date "purchased_on"
    t.decimal "purchase_price", precision: 10, scale: 2
    t.integer "purchase_mileage"
    t.integer "mileage"
    t.date "mileage_on"
    t.date "technical_inspection_due_on"
    t.integer "service_interval_km"
    t.integer "service_interval_months"
    t.date "sold_on"
    t.decimal "sale_price", precision: 10, scale: 2
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "video_downloads", force: :cascade do |t|
    t.bigint "video_folder_id"
    t.string "url", null: false
    t.string "format", null: false
    t.string "quality"
    t.string "storage", null: false
    t.string "status", default: "pending", null: false
    t.string "title"
    t.string "filename"
    t.bigint "file_size"
    t.string "thumbnail_url"
    t.text "description"
    t.integer "duration"
    t.text "error_message"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "platform"
    t.string "canonical_url"
    t.string "uploader"
    t.string "uploader_handle"
    t.string "uploader_url"
    t.datetime "published_at"
    t.bigint "view_count"
    t.integer "clip_start"
    t.integer "clip_end"
    t.bigint "user_id", null: false
    t.index ["created_at"], name: "index_video_downloads_on_created_at"
    t.index ["status"], name: "index_video_downloads_on_status"
    t.index ["user_id"], name: "index_video_downloads_on_user_id"
    t.index ["video_folder_id"], name: "index_video_downloads_on_video_folder_id"
  end

  create_table "video_folders", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index "user_id, lower((name)::text)", name: "index_video_folders_on_user_and_lower_name", unique: true
    t.index ["user_id"], name: "index_video_folders_on_user_id"
  end

  create_table "video_transcripts", force: :cascade do |t|
    t.string "title", null: false
    t.string "language", default: "auto", null: false
    t.string "status", default: "pending", null: false
    t.string "step"
    t.text "source_citation"
    t.text "error"
    t.integer "duration_seconds"
    t.datetime "transcribed_at"
    t.jsonb "transcript", default: [], null: false
    t.jsonb "speaker_names", default: {}, null: false
    t.jsonb "summary", default: {}, null: false
    t.string "summary_model"
    t.datetime "requested_at"
    t.datetime "finished_at"
    t.bigint "video_download_id"
    t.bigint "document_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["created_at"], name: "index_video_transcripts_on_created_at"
    t.index ["document_id"], name: "index_video_transcripts_on_document_id"
    t.index ["user_id"], name: "index_video_transcripts_on_user_id"
    t.index ["video_download_id"], name: "index_video_transcripts_on_video_download_id"
  end

  create_table "warranties", force: :cascade do |t|
    t.string "name", null: false
    t.string "brand"
    t.string "model_reference"
    t.string "category", default: "autre", null: false
    t.string "serial_number"
    t.string "store"
    t.string "order_number"
    t.date "purchased_on", null: false
    t.decimal "price", precision: 10, scale: 2
    t.integer "duration_months"
    t.date "ends_on", null: false
    t.string "support_contact"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ends_on"], name: "index_warranties_on_ends_on"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "alfred_actions", "alfred_conversations"
  add_foreign_key "alfred_actions", "alfred_messages"
  add_foreign_key "alfred_conversations", "daily_reports", on_delete: :nullify
  add_foreign_key "alfred_conversations", "sms_correspondents", on_delete: :nullify
  add_foreign_key "alfred_messages", "alfred_conversations"
  add_foreign_key "clients", "companies"
  add_foreign_key "crm_profiles", "contacts"
  add_foreign_key "cv_settings", "cv_pitches", column: "active_pitch_id", on_delete: :nullify
  add_foreign_key "document_comparisons", "users"
  add_foreign_key "documents", "companies"
  add_foreign_key "documents", "insurances", on_delete: :nullify
  add_foreign_key "documents", "projects"
  add_foreign_key "documents", "vehicles", on_delete: :nullify
  add_foreign_key "events", "deadlines", on_delete: :nullify
  add_foreign_key "events", "projects", on_delete: :nullify
  add_foreign_key "file_transfers", "users"
  add_foreign_key "insurance_coverages", "insurances"
  add_foreign_key "insured_items", "insurances"
  add_foreign_key "insured_items", "properties", on_delete: :nullify
  add_foreign_key "insured_items", "vehicles", on_delete: :nullify
  add_foreign_key "invoice_items", "invoices"
  add_foreign_key "invoices", "clients"
  add_foreign_key "invoices", "companies"
  add_foreign_key "invoices", "quotes"
  add_foreign_key "language_sessions", "languages"
  add_foreign_key "letters", "documents", on_delete: :nullify
  add_foreign_key "loans", "contacts", on_delete: :nullify
  add_foreign_key "meetings", "documents", on_delete: :nullify
  add_foreign_key "meetings", "projects", on_delete: :nullify
  add_foreign_key "project_contacts", "contacts"
  add_foreign_key "project_contacts", "projects"
  add_foreign_key "project_entries", "contacts", on_delete: :nullify
  add_foreign_key "project_entries", "projects"
  add_foreign_key "project_links", "projects"
  add_foreign_key "project_skills", "projects"
  add_foreign_key "prospect_lists", "projects", on_delete: :nullify
  add_foreign_key "prospect_searches", "prospects", on_delete: :cascade
  add_foreign_key "prospects", "contacts", on_delete: :nullify
  add_foreign_key "prospects", "prospect_lists", on_delete: :cascade
  add_foreign_key "prospects", "prospects", column: "parent_id", on_delete: :nullify
  add_foreign_key "quote_items", "quotes"
  add_foreign_key "quotes", "clients"
  add_foreign_key "quotes", "companies"
  add_foreign_key "scripts", "script_folders", on_delete: :nullify
  add_foreign_key "sentinel_documents", "sentinel_sources"
  add_foreign_key "sms_correspondents", "contacts", on_delete: :nullify
  add_foreign_key "sms_messages", "sms_correspondents", on_delete: :cascade
  add_foreign_key "tasks", "projects"
  add_foreign_key "trip_items", "trips"
  add_foreign_key "trip_plans", "trips"
  add_foreign_key "vehicle_interventions", "vehicles"
  add_foreign_key "video_downloads", "users"
  add_foreign_key "video_downloads", "video_folders"
  add_foreign_key "video_folders", "users"
  add_foreign_key "video_transcripts", "documents", on_delete: :nullify
  add_foreign_key "video_transcripts", "users"
  add_foreign_key "video_transcripts", "video_downloads", on_delete: :nullify
end

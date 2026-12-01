require "test_helper"

class Meetings::SummarizerTest < ActiveSupport::TestCase
  # Client Anthropic factice : renvoie un message dont le texte est le JSON donne.
  class FakeClient
    Block = Struct.new(:type, :text)
    Message = Struct.new(:content, :stop_reason, :model)

    attr_reader :params

    def initialize(json, stop_reason: :end_turn)
      @json = json
      @stop_reason = stop_reason
    end

    def messages = self

    def create(**params)
      @params = params
      Message.new([Block.new(:text, @json.to_json)], @stop_reason, "claude-test")
    end
  end

  SUMMARY = {
    "project_id" => nil,
    "overview" => "Point sur le bail.", "key_points" => [], "decisions" => [],
    "action_items" => [], "appointments" => [], "open_questions" => [],
    "speakers" => [{ "speaker" => "speaker_2", "name" => "Marie" }, { "speaker" => "speaker_9", "name" => "Fantome" },
                   { "speaker" => "speaker_1", "name" => nil }]
  }.freeze

  test "renvoie la synthese et ne garde que les noms d'intervenants existants" do
    client = FakeClient.new(SUMMARY)
    result = Meetings::Summarizer.new(build(:meeting, :transcribed), client: client).call

    assert_equal "Point sur le bail.", result[:content]["overview"]
    assert_not result[:content].key?("speakers")
    assert_equal({ "speaker_2" => "Marie" }, result[:speaker_names])
    assert_equal "claude-test", result[:model]
    assert_equal :json_schema, client.params.dig(:output_config, :format_, :type)
    assert_match "[speaker_2] J'envoie", client.params[:messages].first[:content]
    assert_match "mardi 2026-09-22 à 10:00", client.params[:messages].first[:content]
  end

  test "devine le projet parmi les projets actifs, jamais hors de la liste" do
    prudo = create(:project, name: "Prudo", description: "SaaS prud'homal")
    client = FakeClient.new(SUMMARY.merge("project_id" => prudo.id))
    result = Meetings::Summarizer.new(build(:meeting, :transcribed), client: client).call

    assert_equal prudo.id, result[:project_id]
    assert_not result[:content].key?("project_id")
    assert_match "- #{prudo.id} : Prudo — SaaS prud'homal", client.params[:messages].first[:content]

    client = FakeClient.new(SUMMARY.merge("project_id" => prudo.id + 1000))
    assert_nil Meetings::Summarizer.new(build(:meeting, :transcribed), client: client).call[:project_id]
  end

  test "les rendez-vous convenus sont normalises" do
    appointments = [
      { "title" => "Revoir Marie", "date" => "2026-09-29", "time" => "9:30", "duration_minutes" => 45, "event_type" => "rdv",
        "location" => " Cabinet ", "with_whom" => "Marie", "details" => nil },
      { "title" => "Appel avec le bailleur", "date" => "mardi prochain", "time" => "14h", "duration_minutes" => 0,
        "event_type" => "fete", "location" => "", "with_whom" => nil, "details" => "Apporter le bail" },
      { "title" => "  ", "date" => nil, "time" => nil, "duration_minutes" => nil, "event_type" => "rdv",
        "location" => nil, "with_whom" => nil, "details" => nil }
    ]
    client = FakeClient.new(SUMMARY.merge("appointments" => appointments))
    result = Meetings::Summarizer.new(build(:meeting, :transcribed), client: client).call[:content]["appointments"]

    assert_equal 2, result.size
    assert_equal({ "title" => "Revoir Marie", "date" => "2026-09-29", "time" => "09:30", "duration_minutes" => 45,
                   "event_type" => "rdv", "location" => "Cabinet", "with_whom" => "Marie", "details" => nil }, result.first)
    assert_nil result.last["date"]
    assert_nil result.last["time"]
    assert_nil result.last["duration_minutes"]
    assert_equal "rdv", result.last["event_type"]
    assert_equal "Apporter le bail", result.last["details"]
  end

  test "une synthese tronquee est une erreur" do
    client = FakeClient.new(SUMMARY, stop_reason: :max_tokens)

    assert_raises(Meetings::Summarizer::Error) { Meetings::Summarizer.new(build(:meeting, :transcribed), client: client).call }
  end
end

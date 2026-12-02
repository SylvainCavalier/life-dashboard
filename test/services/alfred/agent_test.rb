require "test_helper"

# Boucle d'agent sur un client Anthropic factice : aucun appel reseau.
class AlfredAgentTest < ActiveSupport::TestCase
  Block = Struct.new(:type, :text, :id, :name, :input, keyword_init: true)
  Response = Struct.new(:content, :stop_reason, :usage, keyword_init: true)
  Stream = Struct.new(:text, :accumulated_message)

  class FakeClient
    attr_reader :requests

    def initialize(*turns)
      @turns = turns
      @requests = []
    end

    def messages = self

    def stream(**params)
      @requests << params[:messages].dup
      @turns.shift || raise("appel au modele inattendu")
    end
  end

  setup do
    @conversation = AlfredConversation.create!
    @conversation.messages.create!(role: "user", status: "done", content: "Ajoute Cyprien, partenaire")
    @message = @conversation.messages.create!(role: "assistant", status: "processing", content: "")
  end

  def say(text)
    Stream.new([text], Response.new(content: [Block.new(type: :text, text: text)], stop_reason: :end_turn))
  end

  def propose_contact
    input = { "operation" => "create", "model" => "Contact", "summary" => "Créer Cyprien",
              "attributes" => { "first_name" => "Cyprien", "relationship_type" => "partenaire" } }
    block = Block.new(type: :tool_use, id: "t1", name: "propose_write", input: input)
    Stream.new([], Response.new(content: [block], stop_reason: :tool_use))
  end

  def reply(*turns)
    client = FakeClient.new(*turns)
    Alfred::Agent.new(@message, client: client).call
    client
  end

  test "une proposition annoncee sans outil est relancee et sa reponse remplacee" do
    client = reply(say("Je propose la création du contact."), propose_contact, say("La carte vous attend, Monsieur."))

    assert_equal 3, client.requests.size
    assert_equal Alfred::Agent::MISSING_PROPOSAL_NOTE, client.requests.second.last[:content]
    assert_equal "La carte vous attend, Monsieur.", @message.reload.content
    assert_equal "partenaire", JSON.parse(@conversation.actions.sole.payload).dig("attributes", "relationship_type")
  end

  test "une seule relance par tour" do
    client = reply(say("J’ai proposé la création."), say("Je vous propose le restaurant du coin."))

    assert_equal 2, client.requests.size
    assert_equal "Je vous propose le restaurant du coin.", @message.reload.content
  end

  test "une relance sans texte garde la premiere reponse" do
    reply(say("Je propose de patienter."), say(""))

    assert_equal "Je propose de patienter.", @message.reload.content
  end

  test "pas de relance quand la proposition existe ou que rien n'est annonce" do
    assert_equal 2, reply(propose_contact, say("Je propose la création du contact.")).requests.size

    @message = @conversation.messages.create!(role: "assistant", status: "processing", content: "")
    assert_equal 1, reply(say("Voulez-vous que je propose un rendez-vous ?")).requests.size
  end
end

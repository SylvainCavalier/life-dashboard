require "test_helper"

class Prospects::EmailGuesserTest < ActiveSupport::TestCase
  test "deduit le format des adresses connues" do
    known = [["Jean Dupont", "j.dupont@acme.fr"], ["Marie Curie", "m.curie@acme.fr"], ["Paul Durand", "paul@autre.fr"]]
    assert_equal "p.nom", Prospects::EmailGuesser.detect_format(known, "acme.fr")
    assert_equal "j.martin@acme.fr", Prospects::EmailGuesser.guess("Jeanne Martin", "acme.fr", "p.nom")
  end

  test "prenom.nom par defaut, tiret garde, particules collees" do
    assert_equal "jean-marc.delatour@acme.fr", Prospects::EmailGuesser.guess("Jean-Marc De La Tour", "acme.fr")
    assert_equal "prenomnom", Prospects::EmailGuesser.detect_format([["Jean-Marc Roux", "jeanmarcroux@acme.fr"]], "acme.fr")
  end

  test "rien sans nom complet ni pour une messagerie grand public" do
    assert_nil Prospects::EmailGuesser.guess("Madonna", "acme.fr")
    assert_nil Prospects::EmailGuesser.guess("Jean Dupont", "gmail.com")
    assert_nil Prospects::EmailGuesser.guess("Jean Dupont", nil)
  end
end

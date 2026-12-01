require "test_helper"

# Jeton CSRF perime cote SPA (webapp iPhone restauree, session recreee par le cookie
# « se souvenir de moi ») : l'API doit repondre un 422 reconnaissable et fournir un
# jeton frais, que `plugins/axios.js` utilise pour rejouer la requete.
class CsrfTokenTest < ActionDispatch::IntegrationTest
  ACCEPT_JSON = { "Accept" => "application/json" }.freeze

  setup do
    @forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    sign_in_owner
  end

  teardown { ActionController::Base.allow_forgery_protection = @forgery_protection }

  test "un jeton perime renvoie un 422 marque invalid_csrf_token" do
    post api_meetings_path, params: { recording: true, meeting: { kind: "in_person" } },
                            headers: ACCEPT_JSON.merge("X-CSRF-Token" => "perime"), as: :json

    assert_response :unprocessable_entity
    assert_equal "invalid_csrf_token", response.parsed_body["code"]
  end

  test "le jeton fourni par /api/csrf_token est accepte" do
    get api_csrf_token_path, headers: ACCEPT_JSON
    assert_response :success
    token = response.parsed_body["token"]
    assert token.present?

    post api_meetings_path, params: { recording: true, meeting: { kind: "in_person" } },
                            headers: ACCEPT_JSON.merge("X-CSRF-Token" => token), as: :json

    assert_response :created
  end
end

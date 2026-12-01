module Api
  # Jeton CSRF frais pour le SPA. Le jeton du <meta> est celui de la session qui a
  # servi la page ; quand cette session disparait (cookie de session perdu, webapp
  # iPhone tuee puis restauree depuis son instantane sans recharger le HTML), Devise
  # en recree une par le cookie « se souvenir de moi » : les GET passent, mais tout
  # POST echoue en 422 InvalidAuthenticityToken. `plugins/axios.js` vient alors
  # chercher ici le jeton de la nouvelle session, met le <meta> a jour et rejoue.
  class CsrfTokensController < ApplicationController
    open_to_friends

    def show
      render json: { token: form_authenticity_token }
    end
  end
end

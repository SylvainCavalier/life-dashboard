module Api
  # Recherche des personnes a demarcher dans une entreprise de la liste. Le job tourne
  # en tache de fond (ProspectSearchJob), la page sonde `show`, puis `confirm` cree les
  # candidats coches. Voir ProspectSearch et Prospects::Finder.
  class ProspectSearchesController < ApplicationController
    before_action :set_search, only: [:show, :confirm, :destroy]

    def create
      ProspectSearch.purge_stale!
      prospect = Prospect.find(params.require(:prospect_id))
      running = prospect.prospect_searches.detect(&:in_progress?)
      return render json: running.api_attributes if running

      prospect.prospect_searches.destroy_all
      search = prospect.prospect_searches.new(roles: params[:roles].presence || prospect.prospect_list.target_roles)
      if search.save
        search.start!
        render json: search.api_attributes, status: :created
      else
        render json: { errors: search.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def show
      render json: @search.api_attributes
    end

    # POST /api/prospect_searches/:id/confirm { candidates: [...] }
    def confirm
      selected = params.permit(candidates: ProspectSearch::CANDIDATE_FIELDS)[:candidates] || []
      prospect = @search.prospect
      created = @search.confirm!(selected.map(&:to_h))
      render json: { created: created.map(&:api_attributes), prospect_id: prospect.id }, status: :created
    rescue ActiveRecord::RecordInvalid => e
      render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
    end

    def destroy
      @search.destroy
      head :no_content
    end

    private

    def set_search
      @search = ProspectSearch.find(params[:id])
    end
  end
end

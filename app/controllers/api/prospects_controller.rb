module Api
  # Prospects d'une liste (?prospect_list_id=). `lookup` interroge le registre des
  # entreprises (formulaire d'ajout) ; `convert` cree contacts et fiches CRM.
  class ProspectsController < ApplicationController
    PERMITTED = %i[
      prospect_list_id parent_id kind name activity role email email_status phone website linkedin_url
      address city siren siret naf_code headcount commercial_opposition source source_url status notes
    ].freeze

    before_action :set_prospect, only: [:update, :destroy]

    def index
      prospects = Prospect.ordered.includes(:parent, :contact, :prospect_searches)
      prospects = prospects.where(prospect_list_id: params[:prospect_list_id]) if params[:prospect_list_id].present?
      render json: prospects.map(&:api_attributes)
    end

    def create
      prospect = Prospect.new(prospect_params)
      prospect.collected_on ||= Date.current
      if prospect.save
        render json: prospect.api_attributes, status: :created
      else
        render json: { errors: prospect.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def update
      if @prospect.update(prospect_params)
        render json: @prospect.reload.api_attributes
      else
        render json: { errors: @prospect.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def destroy
      @prospect.destroy
      head :no_content
    end

    # GET /api/prospects/lookup?q=michelin
    def lookup
      render json: Prospects::Registry.new.search(params[:q], limit: 8)
    rescue Prospects::Error => e
      render json: { errors: [e.message] }, status: :bad_gateway
    end

    # POST /api/prospects/convert { ids: [...] }
    def convert
      prospects = Prospect.where(id: Array(params[:ids])).includes(:prospect_list, :parent, :contact)
      return render json: { errors: ["Aucun prospect choisi"] }, status: :unprocessable_entity if prospects.empty?

      render json: { results: Prospects::Converter.new.call(prospects) }
    rescue ActiveRecord::RecordInvalid => e
      render json: { errors: ["#{e.record.class.model_name.human} : #{e.record.errors.full_messages.to_sentence}"] },
             status: :unprocessable_entity
    end

    private

    def set_prospect
      @prospect = Prospect.find(params[:id])
    end

    def prospect_params
      params.require(:prospect).permit(*PERMITTED)
    end
  end
end

module Api
  # Listes de la page Prospects. Supprimer une liste supprime ses prospects, pas les
  # contacts qui en sont issus.
  class ProspectListsController < ApplicationController
    PERMITTED = %i[name description project_id target_roles].freeze

    before_action :set_list, only: [:update, :destroy]

    def index
      render json: ProspectList.ordered.includes(:project).map(&:api_attributes)
    end

    def create
      list = ProspectList.new(list_params)
      if list.save
        render json: list.api_attributes, status: :created
      else
        render json: { errors: list.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def update
      if @list.update(list_params)
        render json: @list.api_attributes
      else
        render json: { errors: @list.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def destroy
      @list.destroy
      head :no_content
    end

    private

    def set_list
      @list = ProspectList.find(params[:id])
    end

    def list_params
      params.require(:prospect_list).permit(*PERMITTED)
    end
  end
end

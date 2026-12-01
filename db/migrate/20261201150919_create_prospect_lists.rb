class CreateProspectLists < ActiveRecord::Migration[8.0]
  def change
    create_table :prospect_lists do |t|
      t.string :name, null: false
      t.text :description
      t.references :project, foreign_key: { on_delete: :nullify }
      # Fonctions recherchees dans les entreprises de la liste (« DRH, responsable RH »).
      t.string :target_roles
      t.timestamps
    end
  end
end

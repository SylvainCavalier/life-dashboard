class CreateProspects < ActiveRecord::Migration[8.0]
  def change
    create_table :prospects do |t|
      t.references :prospect_list, null: false, foreign_key: { on_delete: :cascade }
      # Personne trouvee dans une entreprise de la liste.
      t.references :parent, foreign_key: { to_table: :prospects, on_delete: :nullify }
      t.string :kind, null: false, default: "company"
      t.string :name, null: false
      t.string :activity
      t.string :role
      t.string :email
      t.string :email_status
      t.string :phone
      t.string :website
      t.string :linkedin_url
      t.string :address
      t.string :city
      t.string :siren
      t.string :siret
      t.string :naf_code
      t.string :headcount
      t.boolean :commercial_opposition, null: false, default: false
      t.string :source, null: false, default: "manual"
      t.string :source_url
      t.date :collected_on
      t.string :status, null: false, default: "new"
      t.references :contact, foreign_key: { on_delete: :nullify }
      t.text :notes
      t.timestamps
    end
    add_index :prospects, :siren
    add_index :prospects, :status
  end
end

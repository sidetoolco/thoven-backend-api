class AddAddressAndIntroToProfiles < ActiveRecord::Migration[7.2]
  def change
    add_column :profiles, :street_address, :string
    add_column :profiles, :city, :string
    add_column :profiles, :state, :string
    add_column :profiles, :zip_code, :string
    add_column :profiles, :intro_paragraph, :text
  end
end

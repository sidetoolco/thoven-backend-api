class AddDiscoveryToProfiles < ActiveRecord::Migration[7.2]
  def change
    add_column :profiles, :discovery, :integer, default: 0, null: false
    add_index :profiles, :discovery
  end
end

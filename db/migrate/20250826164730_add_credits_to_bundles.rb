class AddCreditsToBundles < ActiveRecord::Migration[7.2]
  def change
    add_column :bundles, :credits, :integer, null: false, default: 1
    add_index :bundles, :credits
  end
end

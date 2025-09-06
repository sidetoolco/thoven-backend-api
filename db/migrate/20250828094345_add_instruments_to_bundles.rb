class AddInstrumentsToBundles < ActiveRecord::Migration[7.2]
  def change
    add_column :bundles, :instruments, :text
    # Add a regular index for text search instead of GIN
    add_index :bundles, :instruments if connection.adapter_name == 'PostgreSQL'
  end
end

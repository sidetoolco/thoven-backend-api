class CreateGoogleCalendarIntegrations < ActiveRecord::Migration[7.2]
  def change
    create_table :google_calendar_integrations, id: :uuid do |t|
      t.references :calendar_owner, polymorphic: true, null: false, type: :uuid
      t.string :google_calendar_id, null: false
      t.string :google_access_token, null: false
      t.string :google_refresh_token, null: false
      t.datetime :token_expires_at, null: false
      t.boolean :is_active, default: true, null: false

      t.timestamps
    end

    # Add indexes for performance and uniqueness
    add_index :google_calendar_integrations, [ :calendar_owner_type, :calendar_owner_id ],
              name: 'index_google_calendar_integrations_on_owner', unique: true
    add_index :google_calendar_integrations, :is_active
    add_index :google_calendar_integrations, :token_expires_at
  end
end

class AddGoogleEmailToGoogleCalendarIntegrations < ActiveRecord::Migration[7.2]
  def change
    add_column :google_calendar_integrations, :google_email, :string
  end
end

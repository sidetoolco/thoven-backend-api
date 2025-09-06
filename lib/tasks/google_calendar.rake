namespace :google_calendar do
  desc "Refresh expiring Google Calendar tokens"
  task refresh_tokens: :environment do
    puts "Refreshing expiring Google Calendar tokens..."

    expiring_integrations = GoogleCalendarIntegration.active.expiring_soon

    puts "Found #{expiring_integrations.count} integrations with expiring tokens"

    expiring_integrations.find_each do |integration|
      puts "Refreshing token for #{integration.owner_name}"
      GoogleTokenRefreshJob.perform_later(integration)
    end

    puts "Token refresh jobs queued successfully"
  end

  desc "Clean up inactive Google Calendar integrations"
  task cleanup_inactive: :environment do
    puts "Cleaning up inactive Google Calendar integrations..."

    inactive_count = GoogleCalendarIntegration.where(is_active: false)
                                            .where("updated_at < ?", 30.days.ago)
                                            .count

    if inactive_count > 0
      puts "Found #{inactive_count} old inactive integrations"

      GoogleCalendarIntegration.where(is_active: false)
                              .where("updated_at < ?", 30.days.ago)
                              .destroy_all

      puts "Cleaned up #{inactive_count} inactive integrations"
    else
      puts "No inactive integrations to clean up"
    end
  end

  desc "Test Google Calendar API connection"
  task test_connection: :environment do
    puts "Testing Google Calendar API connection..."

    active_integration = GoogleCalendarIntegration.active.first

    if active_integration.nil?
      puts "No active Google Calendar integrations found"
      exit
    end

    puts "Testing connection for #{active_integration.owner_name}..."

    begin
      service = GoogleCalendarService.send(:google_calendar_client, active_integration)

      if service
        calendar = service.get_calendar("primary")
        puts "✅ Successfully connected to Google Calendar: #{calendar.summary}"
      else
        puts "❌ Failed to create Google Calendar client"
      end

    rescue StandardError => e
      puts "❌ Connection test failed: #{e.message}"
    end
  end
end

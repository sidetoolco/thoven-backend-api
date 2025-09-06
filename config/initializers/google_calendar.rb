# Google Calendar API Configuration
require "google/apis/calendar_v3"
require "signet/oauth_2/client"

Google::Apis.logger = Rails.logger

# Google OAuth 2.0 Configuration
GOOGLE_OAUTH_CONFIG = {
  client_id: ENV["GOOGLE_CLIENT_ID"],
  client_secret: ENV["GOOGLE_CLIENT_SECRET"],
  redirect_uri: "#{ENV['FRONTEND_URL'] || 'http://localhost:3001'}/auth/google/callback",
  scope: [
    "https://www.googleapis.com/auth/calendar",
    "https://www.googleapis.com/auth/calendar.events"
  ],
  access_type: "offline",
  approval_prompt: "force"
}.freeze

# Validate required environment variables
if Rails.env.production?
  required_vars = %w[GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET]
  missing_vars = required_vars.select { |var| ENV[var].blank? }

  if missing_vars.any?
    Rails.logger.error "Missing required Google Calendar environment variables: #{missing_vars.join(', ')}"
  end
end

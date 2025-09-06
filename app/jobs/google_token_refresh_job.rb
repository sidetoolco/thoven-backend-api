class GoogleTokenRefreshJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :exponentially_longer, attempts: 3

  def perform(integration)
    return unless integration.needs_refresh?

    Rails.logger.info "Refreshing Google Calendar token for #{integration.owner_name}"

    auth_client = Signet::OAuth2::Client.new(
      client_id: GOOGLE_OAUTH_CONFIG[:client_id],
      client_secret: GOOGLE_OAUTH_CONFIG[:client_secret],
      token_credential_uri: "https://oauth2.googleapis.com/token",
      refresh_token: integration.google_refresh_token
    )

    auth_client.refresh!

    integration.refresh_tokens!(
      auth_client.access_token,
      auth_client.refresh_token,
      auth_client.expires_in || 3600
    )

    Rails.logger.info "Successfully refreshed Google Calendar token for #{integration.owner_name}"

  rescue Signet::AuthorizationError => e
    Rails.logger.error "Google token refresh authorization error for #{integration.owner_name}: #{e.message}"
    integration.deactivate!

    # Notify user that they need to reconnect
    NotifyCalendarReconnectionJob.perform_later(integration)

  rescue StandardError => e
    Rails.logger.error "Failed to refresh Google Calendar token for #{integration.owner_name}: #{e.message}"
    raise e
  end
end

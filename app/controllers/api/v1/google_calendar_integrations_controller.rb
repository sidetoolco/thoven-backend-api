class Api::V1::GoogleCalendarIntegrationsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_profile
  before_action :set_integration, only: [ :show, :destroy ]

  # GET /api/v1/google_calendar_integrations
  def show
    if @integration
      render json: GoogleCalendarIntegrationSerializer.new(@integration).serializable_hash
    else
      render json: {
        error: "No Google Calendar integration found",
        connected: false
      }, status: :not_found
    end
  end

  # GET /api/v1/google_calendar_integrations/auth_url
  def auth_url
    auth_client = Signet::OAuth2::Client.new(
      client_id: GOOGLE_OAUTH_CONFIG[:client_id],
      client_secret: GOOGLE_OAUTH_CONFIG[:client_secret],
      redirect_uri: GOOGLE_OAUTH_CONFIG[:redirect_uri],
      scope: GOOGLE_OAUTH_CONFIG[:scope],
      access_type: GOOGLE_OAUTH_CONFIG[:access_type],
      approval_prompt: GOOGLE_OAUTH_CONFIG[:approval_prompt],
      state: generate_state_token
    )

    authorization_url = auth_client.authorization_uri.to_s

    render json: {
      authorization_url: authorization_url,
      state: session[:google_oauth_state]
    }
  end

  # POST /api/v1/google_calendar_integrations/callback
  def callback
    unless valid_state_token?
      render json: { error: "Invalid state token" }, status: :bad_request
      return
    end

    auth_client = Signet::OAuth2::Client.new(
      client_id: GOOGLE_OAUTH_CONFIG[:client_id],
      client_secret: GOOGLE_OAUTH_CONFIG[:client_secret],
      redirect_uri: GOOGLE_OAUTH_CONFIG[:redirect_uri],
      code: params[:code]
    )

    begin
      auth_client.fetch_access_token!

      # Get calendar info to store calendar ID
      calendar_service = Google::Apis::CalendarV3::CalendarService.new
      calendar_service.authorization = auth_client
      primary_calendar = calendar_service.get_calendar("primary")

      # Create or update the integration
      @integration = @profile.google_calendar_integration || @profile.build_google_calendar_integration

      @integration.assign_attributes(
        google_calendar_id: primary_calendar.id,
        google_access_token: auth_client.access_token,
        google_refresh_token: auth_client.refresh_token,
        token_expires_at: Time.current + (auth_client.expires_in || 3600).seconds,
        is_active: true
      )

      if @integration.save
        Rails.logger.info "Google Calendar connected for #{@profile.first_name} #{@profile.last_name}"
        render json: {
          message: "Google Calendar connected successfully",
          integration: GoogleCalendarIntegrationSerializer.new(@integration).serializable_hash
        }, status: :created
      else
        render json: {
          error: "Failed to save Google Calendar integration",
          errors: @integration.errors.full_messages
        }, status: :unprocessable_entity
      end

    rescue Google::Apis::Error => e
      Rails.logger.error "Google Calendar OAuth error: #{e.message}"
      render json: {
        error: "Failed to connect to Google Calendar",
        message: e.message
      }, status: :unprocessable_entity
    rescue StandardError => e
      Rails.logger.error "Google Calendar integration error: #{e.message}"
      render json: {
        error: "An unexpected error occurred",
        message: e.message
      }, status: :internal_server_error
    end
  end

  # DELETE /api/v1/google_calendar_integrations
  def destroy
    if @integration&.destroy
      Rails.logger.info "Google Calendar disconnected for #{@profile.first_name} #{@profile.last_name}"
      render json: { message: "Google Calendar disconnected successfully" }
    else
      render json: { error: "No integration found to disconnect" }, status: :not_found
    end
  end

  private

  def ensure_profile
    @profile = current_user.profiles.first
    unless @profile
      render json: { error: "Profile required" }, status: :forbidden
    end
  end

  def set_integration
    @integration = @profile.google_calendar_integration
  end

  def generate_state_token
    state_token = SecureRandom.hex(32)
    session[:google_oauth_state] = state_token
    state_token
  end

  def valid_state_token?
    params[:state].present? &&
    session[:google_oauth_state].present? &&
    params[:state] == session[:google_oauth_state]
  end
end

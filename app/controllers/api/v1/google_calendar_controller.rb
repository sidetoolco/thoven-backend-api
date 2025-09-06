class Api::V1::GoogleCalendarController < ApplicationController
  before_action :authenticate_user!

  # POST /api/v1/google_calendar/connect
  # Exchange authorization code for tokens and store integration
  def connect
    authorization_code = params[:code]

    if authorization_code.blank?
      render json: {
        error: "Authorization code missing",
        message: "Authorization code is required"
      }, status: :bad_request
      return
    end

    begin
      # Exchange code for tokens
      tokens = exchange_code_for_tokens(authorization_code)

      # Get user info from Google
      user_info = get_google_user_info(tokens[:access_token])
      Rails.logger.info "Google user info response: #{user_info.inspect}"

      # Get the user's profile (assuming they have one active profile)
      profile = current_user.profiles.first
      unless profile
        render json: { error: "No profile found", message: "User must have a profile to connect calendar" }, status: :bad_request
        return
      end

      # Create or update the integration
      integration = profile.google_calendar_integration
      if integration
        # Update existing integration
        integration.update!(
          google_access_token: tokens[:access_token],
          google_refresh_token: tokens[:refresh_token],
          token_expires_at: tokens[:expires_at],
          google_email: user_info&.dig("email"),
          is_active: true
        )
      else
        # Create new integration
        integration = profile.create_google_calendar_integration!(
          google_calendar_id: "primary",
          google_access_token: tokens[:access_token],
          google_refresh_token: tokens[:refresh_token],
          token_expires_at: tokens[:expires_at],
          google_email: user_info&.dig("email"),
          is_active: true
        )
      end

      render json: {
        message: "Google Calendar successfully connected!",
        connected: true,
        google_email: user_info&.dig("email")
      }

    rescue => e
      Rails.logger.error "Google Calendar connection failed: #{e.message}"
      render json: {
        error: "Connection failed",
        message: "Failed to connect Google Calendar"
      }, status: :internal_server_error
    end
  end

  # GET /api/v1/google_calendar/status
  # Check if current user has Google Calendar connected
  def status
    profile = current_user.profiles.first
    integration = profile&.google_calendar_integration

    render json: {
      connected: integration&.is_active? || false,
      google_email: integration&.google_email
    }
  end

  # DELETE /api/v1/google_calendar/disconnect
  # Disconnect Google Calendar
  def disconnect
    profile = current_user.profiles.first
    integration = profile&.google_calendar_integration

    if integration
      integration.destroy
      render json: {
        message: "Google Calendar disconnected",
        connected: false
      }
    else
      render json: {
        error: "No connection found",
        message: "Google Calendar is not connected"
      }, status: :not_found
    end
  end

  private

  def exchange_code_for_tokens(authorization_code)
    uri = URI("https://oauth2.googleapis.com/token")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true

    request = Net::HTTP::Post.new(uri)
    request.set_form_data({
      "code" => authorization_code,
      "client_id" => ENV["GOOGLE_CLIENT_ID"],
      "client_secret" => ENV["GOOGLE_CLIENT_SECRET"],
      "redirect_uri" => ENV["GOOGLE_REDIRECT_URI"],
      "grant_type" => "authorization_code"
    })

    response = http.request(request)

    if response.code == "200"
      data = JSON.parse(response.body)
      {
        access_token: data["access_token"],
        refresh_token: data["refresh_token"],
        expires_at: Time.current + data["expires_in"].seconds
      }
    else
      Rails.logger.error "Google token exchange failed: #{response.body}"
      raise StandardError.new("Token exchange failed")
    end
  end

  def get_google_user_info(access_token)
    uri = URI("https://www.googleapis.com/oauth2/v2/userinfo")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true

    request = Net::HTTP::Get.new(uri)
    request["Authorization"] = "Bearer #{access_token}"

    response = http.request(request)
    Rails.logger.info "Google userinfo API response: #{response.code} - #{response.body}"

    if response.code == "200"
      JSON.parse(response.body)
    else
      Rails.logger.error "Google userinfo API failed: #{response.code} - #{response.body}"
      nil
    end
  rescue => e
    Rails.logger.error "Failed to get Google user info: #{e.message}"
    nil
  end
end

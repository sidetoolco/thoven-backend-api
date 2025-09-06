class GoogleCalendarIntegrationSerializer
  include JSONAPI::Serializer

  attributes :google_calendar_id, :is_active, :token_expires_at, :created_at, :updated_at

  # Security: Never expose the actual tokens
  # attributes :google_access_token, :google_refresh_token  # NEVER expose these!

  # Computed attributes
  attribute :expired do |integration|
    integration.expired?
  end

  attribute :expiring_soon do |integration|
    integration.expiring_soon?
  end

  attribute :needs_refresh do |integration|
    integration.needs_refresh?
  end

  attribute :owner_name do |integration|
    integration.owner_name
  end

  attribute :owner_email do |integration|
    integration.owner_email
  end

  attribute :owner_type do |integration|
    integration.calendar_owner_type
  end

  attribute :is_teacher_profile do |integration|
    integration.teacher_profile?
  end

  attribute :is_parent_profile do |integration|
    integration.parent_profile?
  end

  attribute :is_student do |integration|
    integration.student?
  end

  # Status information
  attribute :status do |integration|
    if integration.is_active?
      if integration.expired?
        "expired"
      elsif integration.expiring_soon?
        "expiring_soon"
      else
        "active"
      end
    else
      "inactive"
    end
  end

  attribute :status_message do |integration|
    if integration.is_active?
      if integration.expired?
        "Your Google Calendar integration has expired and needs to be renewed."
      elsif integration.expiring_soon?
        "Your Google Calendar integration will expire soon and should be renewed."
      else
        "Your Google Calendar integration is active and working properly."
      end
    else
      "Your Google Calendar integration is inactive."
    end
  end
end

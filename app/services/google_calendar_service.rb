class GoogleCalendarService
  include Google::Apis::CalendarV3

  # Create a Google Calendar client for a specific integration
  def self.google_calendar_client(integration)
    return nil unless integration&.is_active?

    service = CalendarService.new
    credentials = Google::Auth::UserRefreshCredentials.new(
      client_id: ENV["GOOGLE_CLIENT_ID"],
      client_secret: ENV["GOOGLE_CLIENT_SECRET"],
      access_token: integration.google_access_token,
      refresh_token: integration.google_refresh_token
    )

    service.authorization = credentials
    service
  end

  # Create calendar event for a confirmed booking (goes to parent's calendar)
  def self.create_event_for_booking(booking)
    # Only create event for parent when booking is approved
    return unless booking.approved?

    parent_integration = booking.student.profile.google_calendar_integration
    return unless parent_integration&.is_active?

    service = google_calendar_client(parent_integration)
    return unless service

    event_data = build_booking_event(booking)

    begin
      response = service.insert_event("primary", event_data)
      booking.update!(google_calendar_event_id: response.id)
      Rails.logger.info "Created booking calendar event for parent: #{response.id}"
    rescue Google::Apis::Error => e
      Rails.logger.error "Failed to create booking calendar event: #{e.message}"
      handle_google_api_error(e, parent_integration)
    end
  end

  # Delete calendar event for a booking
  def self.delete_event_for_booking(booking)
    return unless booking.google_calendar_event_id.present?

    parent_integration = booking.student.profile.google_calendar_integration
    return unless parent_integration&.is_active?

    service = google_calendar_client(parent_integration)
    return unless service

    begin
      service.delete_event("primary", booking.google_calendar_event_id)
      booking.update!(google_calendar_event_id: nil)
      Rails.logger.info "Deleted booking calendar event: #{booking.google_calendar_event_id}"
    rescue Google::Apis::Error => e
      Rails.logger.error "Failed to delete booking calendar event: #{e.message}"
      handle_google_api_error(e, parent_integration)
    end
  end

  # Handle Google API errors and potentially refresh tokens
  def self.handle_google_api_error(error, integration)
    case error.status_code
    when 401
      Rails.logger.error "Google Calendar: Unauthorized - token may be expired"
      integration.deactivate! if integration
    when 403
      Rails.logger.error "Google Calendar: Forbidden - check API quotas and permissions"
    when 404
      Rails.logger.error "Google Calendar: Not found - calendar or event doesn't exist"
    when 429
      Rails.logger.error "Google Calendar: Rate limited - too many requests"
    else
      Rails.logger.error "Google Calendar: Unknown error (#{error.status_code}): #{error.message}"
    end
  end

  private

  # Build Google Calendar event for a booking
  def self.build_booking_event(booking)
    teacher_name = "#{booking.teacher_profile.first_name} #{booking.teacher_profile.last_name}"
    student_name = "#{booking.student.first_name} #{booking.student.last_name}"

    Google::Apis::CalendarV3::Event.new(
      summary: "🎵 Lesson: #{student_name} with #{teacher_name}",
      description: build_booking_description(booking),
      start: Google::Apis::CalendarV3::EventDateTime.new(
        date_time: booking.scheduled_at.iso8601,
        time_zone: booking.time_zone
      ),
      end: Google::Apis::CalendarV3::EventDateTime.new(
        date_time: (booking.scheduled_at + booking.duration_minutes.minutes).iso8601,
        time_zone: booking.time_zone
      ),
      reminders: Google::Apis::CalendarV3::Event::Reminders.new(
        use_default: false,
        overrides: [
          Google::Apis::CalendarV3::EventReminder.new(method: "email", minutes: 24 * 60), # 24 hours before
          Google::Apis::CalendarV3::EventReminder.new(method: "popup", minutes: 30)       # 30 minutes before
        ]
      ),
      color_id: "10" # Green for confirmed lessons
    )
  end

  def self.build_booking_description(booking)
    teacher_name = "#{booking.teacher_profile.first_name} #{booking.teacher_profile.last_name}"
    student_name = "#{booking.student.first_name} #{booking.student.last_name}"

    description = "🎵 Thoven Music Lesson\n\n"
    description += "👩‍🏫 Teacher: #{teacher_name}\n"
    description += "👨‍🎓 Student: #{student_name}\n"
    description += "⏰ Duration: #{booking.duration_minutes} minutes\n"
    description += "📅 Status: #{booking.status.humanize}\n"

    if booking.notes.present?
      description += "\n📝 Student Notes:\n#{booking.notes}\n"
    end

    if booking.teacher_notes.present?
      description += "\n🏫 Teacher Notes:\n#{booking.teacher_notes}\n"
    end

    description += "\n---\n"
    description += "📚 Managed by Thoven Teaching Platform"
    description
  end
end

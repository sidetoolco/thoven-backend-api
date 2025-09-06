class TeacherAvailabilityCalendarSyncJob < ApplicationJob
  queue_as :default

  def perform(teacher_availability)
    return unless teacher_availability.active?

    integration = teacher_availability.teacher_profile.google_calendar_integration
    return unless integration&.is_active?

    Rails.logger.info "Syncing teacher availability #{teacher_availability.id} to Google Calendar"

    event_data = build_availability_event_data(teacher_availability)
    service = GoogleCalendarService.google_calendar_client(integration)
    return unless service

    begin
      if teacher_availability.google_calendar_event_id.present?
        # Update existing event
        response = service.update_event("primary", teacher_availability.google_calendar_event_id, event_data)
        Rails.logger.info "Updated teacher availability event: #{response.id}"
      else
        # Create new event
        response = service.insert_event("primary", event_data)
        teacher_availability.update!(google_calendar_event_id: response.id)
        Rails.logger.info "Created teacher availability event: #{response.id}"
      end
    rescue Google::Apis::Error => e
      Rails.logger.error "Google Calendar API error for teacher availability: #{e.message}"
      GoogleCalendarService.handle_google_api_error(e, integration)
    rescue StandardError => e
      Rails.logger.error "Failed to sync teacher availability to calendar: #{e.message}"
    end
  end

  private

  def build_availability_event_data(availability)
    Google::Apis::CalendarV3::Event.new(
      summary: "Available for Lessons - #{availability.teacher_name}",
      description: build_availability_description(availability),
      start: Google::Apis::CalendarV3::EventDateTime.new(
        date_time: availability.start_time.iso8601,
        time_zone: availability.start_time.time_zone.name
      ),
      end: Google::Apis::CalendarV3::EventDateTime.new(
        date_time: availability.end_time.iso8601,
        time_zone: availability.end_time.time_zone.name
      ),
      transparency: "transparent", # Shows as "Free" in calendar
      visibility: "private",
      color_id: "3" # Light purple for availability blocks
    )
  end

  def build_availability_description(availability)
    description = "📅 Teaching Availability\n\n"
    description += "Duration: #{availability.duration_minutes} minutes\n"
    description += "Max Students: #{availability.max_bookings}\n"
    description += "Status: #{availability.status.humanize}\n"

    if availability.notes.present?
      description += "\nNotes: #{availability.notes}\n"
    end

    description += "\n---\n"
    description += "📚 Managed by Thoven Teaching Platform"

    description
  end
end

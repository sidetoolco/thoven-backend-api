class TeacherAvailabilityCalendarDeleteJob < ApplicationJob
  queue_as :default

  def perform(teacher_profile_id, google_calendar_event_id)
    return unless google_calendar_event_id.present?

    teacher_profile = Profile.find_by(id: teacher_profile_id)
    return unless teacher_profile&.teacher?

    integration = teacher_profile.google_calendar_integration
    return unless integration&.is_active?

    Rails.logger.info "Deleting teacher availability event from Google Calendar: #{google_calendar_event_id}"

    service = GoogleCalendarService.google_calendar_client(integration)
    return unless service

    begin
      service.delete_event("primary", google_calendar_event_id)
      Rails.logger.info "Deleted teacher availability event: #{google_calendar_event_id}"
    rescue Google::Apis::ClientError => e
      if e.status_code == 404 || e.status_code == 410
        Rails.logger.info "Teacher availability event already deleted or not found: #{google_calendar_event_id}"
      else
        Rails.logger.error "Google Calendar API error deleting availability: #{e.message}"
        GoogleCalendarService.handle_google_api_error(e, integration)
      end
    rescue StandardError => e
      Rails.logger.error "Failed to delete teacher availability from calendar: #{e.message}"
    end
  end
end

class GoogleCalendarSyncJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :exponentially_longer, attempts: 3

  def perform(booking)
    case booking.status
    when "approved"
      create_calendar_events(booking)
    when "cancelled", "declined"
      delete_calendar_events(booking)
    else
      Rails.logger.warn "Unexpected booking status for calendar sync: #{booking.status}"
    end
  rescue StandardError => e
    Rails.logger.error "Google Calendar sync failed for booking #{booking.id}: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    raise e
  end

  private

  def create_calendar_events(booking)
    return unless booking.approved?

    Rails.logger.info "Creating calendar events for booking #{booking.id}"

    # Use GoogleCalendarService to create events
    GoogleCalendarService.create_event_for_booking(booking)

    Rails.logger.info "Successfully created calendar events for booking #{booking.id}"
  end

  def delete_calendar_events(booking)
    return unless booking.google_calendar_event_id.present?

    Rails.logger.info "Deleting calendar events for booking #{booking.id}"

    # Use GoogleCalendarService to delete events
    GoogleCalendarService.delete_event_for_booking(booking)

    Rails.logger.info "Successfully deleted calendar events for booking #{booking.id}"
  end
end

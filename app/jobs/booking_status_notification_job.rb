class BookingStatusNotificationJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :exponentially_longer, attempts: 2

  def perform(booking)
    case booking.status
    when "approved"
      notify_booking_approved(booking)
    when "declined"
      notify_booking_declined(booking)
    when "cancelled"
      notify_booking_cancelled(booking)
    else
      Rails.logger.warn "No notification handler for booking status: #{booking.status}"
    end
  rescue StandardError => e
    Rails.logger.error "Booking notification failed for booking #{booking.id}: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    raise e
  end

  private

  def notify_booking_approved(booking)
    Rails.logger.info "Sending approval notification for booking #{booking.id}"

    # TODO: Implement email/push notification logic
    # BookingMailer.approved(booking).deliver_now
    # PushNotificationService.notify_parent_booking_approved(booking)

    Rails.logger.info "Booking approved - Parent: #{booking.student.profile.email}, " \
                      "Student: #{booking.student_name}, Teacher: #{booking.teacher_name}"
  end

  def notify_booking_declined(booking)
    Rails.logger.info "Sending decline notification for booking #{booking.id}"

    # TODO: Implement email/push notification logic
    # BookingMailer.declined(booking).deliver_now
    # PushNotificationService.notify_parent_booking_declined(booking)

    Rails.logger.info "Booking declined - Parent: #{booking.student.profile.email}, " \
                      "Reason: #{booking.decline_reason || 'No reason provided'}"
  end

  def notify_booking_cancelled(booking)
    Rails.logger.info "Sending cancellation notification for booking #{booking.id}"

    # TODO: Implement email/push notification logic
    # BookingMailer.cancelled(booking).deliver_now
    # PushNotificationService.notify_booking_cancelled(booking)

    Rails.logger.info "Booking cancelled - Student: #{booking.student_name}, " \
                      "Teacher: #{booking.teacher_name}"
  end
end

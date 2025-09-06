class BookingSerializer
  include JSONAPI::Serializer

  attributes :scheduled_at, :duration_minutes, :status, :notes, :teacher_notes,
             :decline_reason, :time_zone, :created_at, :updated_at

  # Computed attributes
  attribute :duration_display do |booking|
    booking.duration_display
  end

  attribute :scheduled_end_time do |booking|
    booking.scheduled_end_time
  end

  attribute :total_price_cents do |booking|
    booking.total_price_cents
  end

  attribute :total_price_dollars do |booking|
    booking.total_price_dollars
  end

  attribute :can_be_approved do |booking|
    booking.can_be_approved?
  end

  attribute :can_be_declined do |booking|
    booking.can_be_declined?
  end

  attribute :can_be_cancelled do |booking|
    booking.can_be_cancelled?
  end

  attribute :can_be_updated do |booking|
    booking.can_be_updated?
  end

  # Relationships
  belongs_to :student, serializer: StudentSerializer
  belongs_to :teacher_profile, serializer: ProfileSerializer
  # Note: No bundle relationship - bundles are for purchasing credits

  # Nested attributes for quick access
  attribute :student_name do |booking|
    booking.student_name
  end

  attribute :teacher_name do |booking|
    booking.teacher_name
  end

  attribute :student_email do |booking|
    booking.student.email
  end

  attribute :teacher_email do |booking|
    booking.teacher_profile.email
  end

  attribute :instruments do |booking|
    booking.student.instruments_of_interest
  end

  attribute :student_level do |booking|
    booking.student.playing_level.humanize
  end

  # Credits information
  attribute :credits_cost do |booking|
    booking.credits_cost
  end

  # Calendar integration status
  attribute :has_calendar_event do |booking|
    booking.google_calendar_event_id.present?
  end
end

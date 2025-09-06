class Api::V1::Teachers::BookingsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_teacher_profile
  before_action :set_booking, only: [ :show, :destroy, :approve, :decline ]

  # GET /api/v1/teacher_bookings
  def index
    @bookings = @teacher_profile.bookings_as_teacher
                                .includes(:student)
                                .order(status: :asc, scheduled_at: :asc)

    # Optional filtering by status
    if params[:status].present?
      @bookings = @bookings.where(status: params[:status])
    end

    # Optional filtering for pending approval (common use case)
    if params[:pending_approval] == "true"
      @bookings = @bookings.pending_approval
    end

    # Optional filtering by upcoming/past
    case params[:filter]
    when "upcoming"
      @bookings = @bookings.upcoming
    when "past"
      @bookings = @bookings.past
    end

    render json: BookingSerializer.new(@bookings).serializable_hash
  end

  # GET /api/v1/teacher_bookings/:id
  def show
    render json: BookingSerializer.new(@booking).serializable_hash
  end

  # PATCH /api/v1/teacher_bookings/:id/approve
  def approve
    unless @booking.can_be_approved?
      render json: {
        error: "Booking cannot be approved in its current status",
        current_status: @booking.status
      }, status: :unprocessable_entity
      return
    end

    # Allow teacher to add notes when approving
    teacher_notes = params[:teacher_notes]

    begin
      @booking.update!(teacher_notes: teacher_notes) if teacher_notes.present?
      @booking.approve!

      Rails.logger.info "Booking approved by teacher - ID: #{@booking.id}, Teacher: #{@teacher_profile.first_name}"

      render json: {
        message: "Booking approved successfully",
        booking: BookingSerializer.new(@booking.reload).serializable_hash
      }
    rescue ActiveRecord::RecordInvalid => e
      render json: {
        error: "Failed to approve booking",
        errors: e.record.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # PATCH /api/v1/teacher_bookings/:id/decline
  def decline
    unless @booking.can_be_declined?
      render json: {
        error: "Booking cannot be declined in its current status",
        current_status: @booking.status
      }, status: :unprocessable_entity
      return
    end

    decline_reason = params[:decline_reason]
    teacher_notes = params[:teacher_notes]

    begin
      @booking.decline!(decline_reason, teacher_notes)

      Rails.logger.info "Booking declined by teacher - ID: #{@booking.id}, Reason: #{decline_reason}"

      render json: {
        message: "Booking declined successfully",
        booking: BookingSerializer.new(@booking.reload).serializable_hash
      }
    rescue ActiveRecord::RecordInvalid => e
      render json: {
        error: "Failed to decline booking",
        errors: e.record.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/teacher_bookings/:id
  def destroy
    unless @booking.can_be_cancelled?
      render json: {
        error: "Booking cannot be cancelled in its current status",
        current_status: @booking.status
      }, status: :unprocessable_entity
      return
    end

    begin
      @booking.cancel!

      Rails.logger.info "Booking cancelled by teacher - ID: #{@booking.id}"

      render json: {
        message: "Booking cancelled successfully",
        booking: BookingSerializer.new(@booking.reload).serializable_hash
      }
    rescue ActiveRecord::RecordInvalid => e
      render json: {
        error: "Failed to cancel booking",
        errors: e.record.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  private

  def ensure_teacher_profile
    @teacher_profile = current_user.profiles.teachers.first
    unless @teacher_profile
      render json: { error: "Access denied. Teacher profile required." }, status: :forbidden
    end
  end

  def set_booking
    @booking = @teacher_profile.bookings_as_teacher.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Booking not found." }, status: :not_found
  end
end

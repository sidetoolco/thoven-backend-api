class Api::V1::Parents::BookingsController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_parent_profile
  before_action :ensure_student_belongs_to_parent
  before_action :set_booking, only: [ :show, :update, :destroy ]
  before_action :ensure_booking_belongs_to_parent, only: [ :show, :update, :destroy ]

  # GET /api/v1/students/:student_id/bookings
  def index
    @bookings = @student.bookings
                        .includes(:teacher_profile, :bundle_purchase)
                        .order(scheduled_at: :desc)

    render json: BookingSerializer.new(@bookings).serializable_hash
  end

  # GET /api/v1/students/:student_id/bookings/available_bundles?teacher_profile_id=:id
  def available_bundles
    teacher_profile = Profile.teachers.find(params[:teacher_profile_id])

    available_purchases = @parent_profile.bundle_purchases
                                        .completed
                                        .joins(:bundle)
                                        .where(bundles: { profile_id: teacher_profile.id })
                                        .joins(:bundle_credit_balance)
                                        .where(bundle_credit_balance: { credits_remaining: 1.. })
                                        .includes(:bundle, :bundle_credit_balance)
                                        .order(:purchased_at)

    render json: {
      teacher_name: "#{teacher_profile.first_name} #{teacher_profile.last_name}",
      available_bundles: available_purchases.map do |purchase|
        balance = purchase.bundle_credit_balance
        {
          bundle_purchase_id: purchase.id,
          bundle_name: purchase.bundle_name,
          credits_remaining: balance.credits_remaining,
          credits_purchased: balance.credits_purchased,
          purchased_at: purchase.formatted_purchase_date,
          can_book: balance.has_credits?
        }
      end,
      total_available_credits: available_purchases.sum { |p| p.bundle_credit_balance.credits_remaining }
    }
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Teacher not found" }, status: :not_found
  end

  # GET /api/v1/students/:student_id/bookings/available_times?teacher_profile_id=123
  def available_times
    teacher_profile = Profile.teachers.find(params[:teacher_profile_id])

    # Check if parent has any credits for this teacher
    has_credits = @parent_profile.has_sufficient_credits_for_teacher?(1, teacher_profile)

    unless has_credits
      render json: {
        error: "No credits available",
        message: "Please purchase a bundle from this teacher before viewing available times",
        available_times: []
      }, status: :unprocessable_entity
      return
    end

    # Get teacher's available time slots
    available_slots = teacher_profile.teacher_availabilities
                                   .available_for_booking
                                   .upcoming
                                   .includes(:bookings)
                                   .order(:start_time)

    # Filter by date range if provided
    if params[:start_date].present? && params[:end_date].present?
      start_date = Date.parse(params[:start_date]).beginning_of_day
      end_date = Date.parse(params[:end_date]).end_of_day
      available_slots = available_slots.where(start_time: start_date..end_date)
    else
      # Default to next 30 days
      available_slots = available_slots.where(start_time: Time.current..30.days.from_now)
    end

    render json: {
      teacher_name: "#{teacher_profile.first_name} #{teacher_profile.last_name}",
      has_credits: true,
      available_times: available_slots.map do |slot|
        {
          availability_id: slot.id,
          start_time: slot.start_time,
          end_time: slot.end_time,
          duration_minutes: slot.duration_minutes,
          remaining_slots: slot.remaining_slots,
          notes: slot.notes
        }
      end
    }
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Teacher not found" }, status: :not_found
  rescue Date::Error
    render json: { error: "Invalid date format" }, status: :bad_request
  end

  # GET /api/v1/students/:student_id/bookings/:id
  def show
    render json: BookingSerializer.new(@booking).serializable_hash
  end

  # POST /api/v1/students/:student_id/bookings
  def create
    # Find available bundle purchase for this teacher if not specified
    teacher_profile = Profile.find(booking_params[:teacher_profile_id])
    bundle_purchase = find_or_validate_bundle_purchase(teacher_profile)

    unless bundle_purchase
      render json: {
        error: "No available bundle found for this teacher",
        message: "Please purchase a bundle from this teacher before booking a lesson"
      }, status: :unprocessable_entity
      return
    end

    # Find and validate teacher availability if provided
    teacher_availability = nil
    if booking_params[:teacher_availability_id].present?
      teacher_availability = teacher_profile.teacher_availabilities
                                           .available_for_booking
                                           .find_by(id: booking_params[:teacher_availability_id])

      unless teacher_availability
        render json: {
          error: "Selected time slot is no longer available",
          message: "Please choose a different time slot"
        }, status: :unprocessable_entity
        return
      end
    end

    @booking = @student.bookings.build(
      booking_params.merge(
        bundle_purchase: bundle_purchase,
        teacher_availability: teacher_availability
      )
    )

    if @booking.save
      Rails.logger.info "Booking created by parent - ID: #{@booking.id}, Student: #{@student.first_name}, Bundle: #{bundle_purchase.bundle_name}"
      render json: BookingSerializer.new(@booking).serializable_hash, status: :created
    else
      render json: {
        error: "Failed to create booking",
        errors: @booking.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /api/v1/students/:student_id/bookings/:id
  def update
    unless @booking.can_be_updated?
      render json: {
        error: "Booking cannot be updated in its current status",
        current_status: @booking.status
      }, status: :unprocessable_entity
      return
    end

    if @booking.update(booking_params.except(:teacher_profile_id))
      Rails.logger.info "Booking updated by parent - ID: #{@booking.id}"
      render json: BookingSerializer.new(@booking).serializable_hash
    else
      render json: {
        error: "Failed to update booking",
        errors: @booking.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/students/:student_id/bookings/:id
  def destroy
    unless @booking.can_be_cancelled?
      render json: {
        error: "Booking cannot be cancelled in its current status",
        current_status: @booking.status
      }, status: :unprocessable_entity
      return
    end

    if @booking.cancel!
      Rails.logger.info "Booking cancelled by parent - ID: #{@booking.id}"
      render json: {
        message: "Booking cancelled successfully",
        booking: BookingSerializer.new(@booking).serializable_hash
      }
    else
      render json: {
        error: "Failed to cancel booking",
        errors: @booking.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  private

  def ensure_parent_profile
    @parent_profile = current_user.profiles.parents.first
    unless @parent_profile
      render json: { error: "Access denied. Parent profile required." }, status: :forbidden
    end
  end

  def ensure_student_belongs_to_parent
    @student = @parent_profile.students.find(params[:student_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Student not found or does not belong to this parent." }, status: :not_found
  end

  def set_booking
    @booking = @student.bookings.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Booking not found." }, status: :not_found
  end

  def ensure_booking_belongs_to_parent
    unless @booking.student.profile == @parent_profile
      render json: { error: "Access denied." }, status: :forbidden
    end
  end

  def booking_params
    params.require(:booking).permit(
      :teacher_profile_id,
      :scheduled_at,
      :duration_minutes,
      :notes,
      :price_cents,
      :time_zone,
      :bundle_purchase_id,
      :teacher_availability_id
    )
  end

  def find_or_validate_bundle_purchase(teacher_profile)
    # If bundle_purchase_id is provided, validate it
    if params[:booking][:bundle_purchase_id].present?
      bundle_purchase = @parent_profile.bundle_purchases
                                      .completed
                                      .joins(:bundle)
                                      .where(bundles: { profile_id: teacher_profile.id })
                                      .find_by(id: params[:booking][:bundle_purchase_id])

      return bundle_purchase if bundle_purchase&.bundle_credit_balance&.has_credits?
    end

    # Otherwise, find the best available bundle purchase (FIFO - oldest first)
    available_purchases = @parent_profile.bundle_purchases
                                        .completed
                                        .joins(:bundle)
                                        .where(bundles: { profile_id: teacher_profile.id })
                                        .joins(:bundle_credit_balance)
                                        .where(bundle_credit_balance: { credits_remaining: 1.. })
                                        .order(:purchased_at)

    available_purchases.first
  end
end

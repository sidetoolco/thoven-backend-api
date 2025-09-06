class Api::V1::Teachers::TeacherAvailabilitiesController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_teacher_profile
  before_action :set_teacher_availability, only: [ :show, :update, :destroy ]

  # GET /api/v1/teachers/teacher_availabilities
  def index
    @availabilities = @teacher_profile.teacher_availabilities
                                    .includes(:bookings)
                                    .order(:start_time)

    # Filter by status if provided
    @availabilities = @availabilities.where(status: params[:status]) if params[:status].present?

    # Filter by date range if provided
    if params[:start_date].present? && params[:end_date].present?
      start_date = Date.parse(params[:start_date]).beginning_of_day
      end_date = Date.parse(params[:end_date]).end_of_day
      @availabilities = @availabilities.where(start_time: start_date..end_date)
    end

    render json: {
      availabilities: @availabilities.map do |availability|
        {
          id: availability.id,
          start_time: availability.start_time,
          end_time: availability.end_time,
          duration_minutes: availability.duration_minutes,
          status: availability.status,
          max_bookings: availability.max_bookings,
          current_bookings: availability.current_bookings_count,
          remaining_slots: availability.remaining_slots,
          is_recurring: availability.is_recurring,
          recurrence_pattern: availability.recurrence_pattern,
          notes: availability.notes,
          google_calendar_event_id: availability.google_calendar_event_id,
          created_at: availability.created_at,
          updated_at: availability.updated_at
        }
      end
    }
  end

  # GET /api/v1/teachers/teacher_availabilities/:id
  def show
    render json: {
      availability: {
        id: @availability.id,
        start_time: @availability.start_time,
        end_time: @availability.end_time,
        duration_minutes: @availability.duration_minutes,
        status: @availability.status,
        max_bookings: @availability.max_bookings,
        current_bookings: @availability.current_bookings_count,
        remaining_slots: @availability.remaining_slots,
        is_recurring: @availability.is_recurring,
        recurrence_pattern: @availability.recurrence_pattern,
        notes: @availability.notes,
        google_calendar_event_id: @availability.google_calendar_event_id,
        bookings: @availability.bookings.active.map do |booking|
          {
            id: booking.id,
            student_name: "#{booking.student.first_name} #{booking.student.last_name}",
            scheduled_at: booking.scheduled_at,
            duration_minutes: booking.duration_minutes,
            status: booking.status,
            notes: booking.notes
          }
        end
      }
    }
  end

  # POST /api/v1/teachers/teacher_availabilities
  def create
    @availability = @teacher_profile.teacher_availabilities.build(availability_params)

    if @availability.save
      Rails.logger.info "Teacher availability created - ID: #{@availability.id}, Teacher: #{@teacher_profile.first_name}"
      render json: {
        message: "Availability created successfully",
        availability: format_availability(@availability)
      }, status: :created
    else
      render json: {
        error: "Failed to create availability",
        errors: @availability.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /api/v1/teachers/teacher_availabilities/:id
  def update
    if @availability.update(availability_params)
      Rails.logger.info "Teacher availability updated - ID: #{@availability.id}"
      render json: {
        message: "Availability updated successfully",
        availability: format_availability(@availability)
      }
    else
      render json: {
        error: "Failed to update availability",
        errors: @availability.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/teachers/teacher_availabilities/:id
  def destroy
    if @availability.bookings.active.exists?
      render json: {
        error: "Cannot delete availability with active bookings",
        message: "Please cancel or complete all bookings first"
      }, status: :unprocessable_entity
      return
    end

    @availability.destroy!
    Rails.logger.info "Teacher availability deleted - ID: #{@availability.id}"
    render json: { message: "Availability deleted successfully" }
  end

  # GET /api/v1/teachers/teacher_availabilities/available_slots
  def available_slots
    # Get teacher's upcoming available slots for booking display
    @available_slots = @teacher_profile.teacher_availabilities
                                     .available_for_booking
                                     .upcoming
                                     .includes(:bookings)
                                     .order(:start_time)

    # Filter by date range if provided
    if params[:start_date].present? && params[:end_date].present?
      start_date = Date.parse(params[:start_date]).beginning_of_day
      end_date = Date.parse(params[:end_date]).end_of_day
      @available_slots = @available_slots.where(start_time: start_date..end_date)
    else
      # Default to next 30 days
      @available_slots = @available_slots.where(start_time: Time.current..30.days.from_now)
    end

    render json: {
      teacher_name: "#{@teacher_profile.first_name} #{@teacher_profile.last_name}",
      available_slots: @available_slots.map do |slot|
        {
          id: slot.id,
          start_time: slot.start_time,
          end_time: slot.end_time,
          duration_minutes: slot.duration_minutes,
          remaining_slots: slot.remaining_slots,
          notes: slot.notes
        }
      end
    }
  end

  private

  def ensure_teacher_profile
    @teacher_profile = current_user.profiles.teachers.first

    unless @teacher_profile
      render json: { error: "Access denied. Teacher profile required." }, status: :forbidden
    end
  end

  def set_teacher_availability
    @availability = @teacher_profile.teacher_availabilities.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Availability not found." }, status: :not_found
  end

  def availability_params
    params.require(:teacher_availability).permit(
      :start_time,
      :end_time,
      :max_bookings,
      :notes,
      :is_recurring,
      recurrence_pattern: {}
    )
  end

  def format_availability(availability)
    {
      id: availability.id,
      start_time: availability.start_time,
      end_time: availability.end_time,
      duration_minutes: availability.duration_minutes,
      status: availability.status,
      max_bookings: availability.max_bookings,
      current_bookings: availability.current_bookings_count,
      remaining_slots: availability.remaining_slots,
      is_recurring: availability.is_recurring,
      recurrence_pattern: availability.recurrence_pattern,
      notes: availability.notes,
      created_at: availability.created_at,
      updated_at: availability.updated_at
    }
  end
end

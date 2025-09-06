class Api::V1::Students::BookingsController < ApplicationController
  before_action :authenticate_student!
  before_action :set_booking, only: [ :show ]

  # GET /api/v1/my_bookings
  def index
    @bookings = current_student.bookings
                               .includes(:teacher_profile)
                               .order(scheduled_at: :desc)

    # Optional filtering by status
    if params[:status].present?
      @bookings = @bookings.where(status: params[:status])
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

  # GET /api/v1/my_bookings/:id
  def show
    render json: BookingSerializer.new(@booking).serializable_hash
  end

  private

  def set_booking
    @booking = current_student.bookings.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Booking not found." }, status: :not_found
  end
end

class Api::V1::Teachers::DashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_teacher_profile

  # GET /api/v1/teachers/dashboard
  def index
    # Get recent bookings for this teacher
    recent_bookings = current_teacher_profile.bookings_as_teacher
                                            .includes(:student)
                                            .order(created_at: :desc)
                                            .limit(10)

    # Get bundles created by this teacher
    teacher_bundles = current_teacher_profile.bundles.includes(:bundle_purchases).order(created_at: :desc)

    # Get recent bundle sales
    recent_sales = current_teacher_profile.bundle_sales.includes(:bundle, :profile).recent.limit(10)

    render json: {
      teacher_profile: ProfileSerializer.new(current_teacher_profile).serializable_hash[:data][:attributes],
      recent_bookings: BookingSerializer.new(recent_bookings).serializable_hash,
      bundles: BundleSerializer.new(teacher_bundles).serializable_hash,
      recent_sales: BundlePurchaseSerializer.new(recent_sales, include: [ "bundle", "profile" ]).serializable_hash,
      summary: {
        total_bundles: teacher_bundles.count,
        total_bundles_sold: current_teacher_profile.bundle_sales.completed.count,
        total_revenue: current_teacher_profile.bundle_sales.completed.joins(:bundle).sum("bundles.price"),
        total_credits_sold: current_teacher_profile.bundle_sales.completed.sum(:credits_received),
        pending_bookings: current_teacher_profile.bookings_as_teacher.pending_approval.count,
        upcoming_bookings: current_teacher_profile.bookings_as_teacher.upcoming.approved.count,
        total_bookings: current_teacher_profile.bookings_as_teacher.count
      }
    }
  end

  private

  def current_teacher_profile
    @current_teacher_profile ||= current_user.profiles.teachers.first
  end

  def ensure_teacher_profile
    unless current_teacher_profile
      render json: {
        error: "Teacher profile required",
        message: "You must have a teacher profile to access the dashboard"
      }, status: :forbidden
    end
  end
end

class Api::V1::Parents::DashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_parent_profile

  # GET /api/v1/parents/dashboard
  def index
    # Get recent bookings for all students
    recent_bookings = Booking.joins(:student)
                            .where(students: { profile_id: current_parent_profile.id })
                            .includes(:teacher_profile, :student)
                            .order(created_at: :desc)
                            .limit(10)

    # Get recent activity for dashboard
    recent_purchases = current_parent_profile.bundle_purchases.includes(bundle: :profile).recent.limit(5)
    recent_transactions = current_parent_profile.credit_transactions.includes(:bundle_purchase, :booking).recent.limit(10)

    render json: {
      recent_bookings: BookingSerializer.new(recent_bookings).serializable_hash,
      recent_purchases: BundlePurchaseSerializer.new(recent_purchases, include: [ "bundle", "bundle.profile" ]).serializable_hash,
      recent_transactions: CreditTransactionSerializer.new(recent_transactions).serializable_hash,
      summary: {
        total_students: current_parent_profile.students.count,
        total_bookings: recent_bookings.count,
        pending_bookings: recent_bookings.select(&:pending?).count,
        upcoming_bookings: recent_bookings.select(&:upcoming?).select(&:approved?).count,
        total_credits_remaining: current_parent_profile.total_credits_remaining,
        total_credits_purchased: current_parent_profile.total_credits_purchased,
        total_credits_used: current_parent_profile.total_credits_used,
        total_bundles_purchased: current_parent_profile.bundle_purchases.completed.count,
        bundles_with_credits: current_parent_profile.bundle_credit_balances.with_remaining_credits.count
      }
    }
  end

  private

  def current_parent_profile
    @current_parent_profile ||= current_user.profiles.parents.first
  end

  def ensure_parent_profile
    unless current_parent_profile
      render json: {
        error: "Parent profile required",
        message: "You must have a parent profile to access the dashboard"
      }, status: :forbidden
    end
  end
end

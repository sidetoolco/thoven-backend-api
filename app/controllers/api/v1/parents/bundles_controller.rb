class Api::V1::Parents::BundlesController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_parent_profile

  # GET /api/v1/parents/bundles
  # Shows bundles available for purchase
  def index
    @bundles = Bundle.joins(:profile)
                     .where(profiles: { profile_type: Profile::TEACHER })
                     .order(created_at: :desc)

    # Optional filtering
    if params[:teacher_name].present?
      @bundles = @bundles.where(
        "LOWER(CONCAT(profiles.first_name, ' ', profiles.last_name)) LIKE LOWER(?)",
        "%#{params[:teacher_name]}%"
      )
    end

    if params[:search].present?
      search_term = "%#{params[:search]}%"
      @bundles = @bundles.where(
        "LOWER(bundles.name) LIKE LOWER(?) OR LOWER(bundles.description) LIKE LOWER(?)",
        search_term, search_term
      )
    end

    @bundles = @bundles.where("price >= ?", params[:min_price]) if params[:min_price].present?
    @bundles = @bundles.where("price <= ?", params[:max_price]) if params[:max_price].present?
    @bundles = @bundles.by_instruments(params[:instruments]) if params[:instruments].present?

    render json: BundleSerializer.new(@bundles, include: [ :profile ]).serializable_hash
  end

  # GET /api/v1/parents/bundles/purchased
  # Shows parent's purchased bundles with detailed credit information
  def purchased
    @bundle_purchases = current_parent_profile.bundle_purchases
                                             .includes(bundle: :profile)
                                             .order(purchased_at: :desc)

    # Get detailed bundle credit balances
    bundle_credit_balances = current_parent_profile.bundle_credit_balances
                                                  .includes(bundle_purchase: { bundle: :profile })
                                                  .recent

    render json: {
      bundle_purchases: BundlePurchaseSerializer.new(@bundle_purchases, include: [ "bundle", "bundle.profile" ]).serializable_hash,
      bundle_credit_balances: BundleCreditBalanceSerializer.new(bundle_credit_balances).serializable_hash,
      bundle_credit_summary: current_parent_profile.bundle_credit_summary,
      summary: {
        total_credits_remaining: current_parent_profile.total_credits_remaining,
        total_credits_purchased: current_parent_profile.total_credits_purchased,
        total_credits_used: current_parent_profile.total_credits_used,
        total_bundles_purchased: current_parent_profile.bundle_purchases.completed.count,
        bundles_with_credits: current_parent_profile.bundle_credit_balances.with_remaining_credits.count,
        bundles_exhausted: current_parent_profile.bundle_credit_balances.exhausted.count
      }
    }
  end

  # GET /api/v1/parents/bundles/:id
  # Shows details of a specific bundle available for purchase
  def show
    @bundle = Bundle.joins(:profile)
                    .where(profiles: { profile_type: Profile::TEACHER })
                    .find(params[:id])

    render json: BundleSerializer.new(@bundle, include: [ :profile ]).serializable_hash
  rescue ActiveRecord::RecordNotFound
    render json: {
      error: "Bundle not found"
    }, status: :not_found
  end

  # POST /api/v1/parents/bundles/:id/purchase
  # Purchases a bundle
  def purchase
    @bundle = Bundle.joins(:profile)
                    .where(profiles: { profile_type: Profile::TEACHER })
                    .find(params[:id])

    # Create the bundle purchase record
    @bundle_purchase = current_parent_profile.bundle_purchases.build(
      bundle: @bundle,
      purchased_at: Time.current,
      credits_received: @bundle.credits,
      amount_paid: @bundle.price,
      status: :pending
    )

    if @bundle_purchase.save
      # In a real app, this would integrate with payment processor
      # For now, we'll immediately mark as completed
      @bundle_purchase.update!(status: :completed)

      Rails.logger.info "Bundle purchased successfully - Purchase ID: #{@bundle_purchase.id}, Parent: #{current_parent_profile.first_name}, Bundle: #{@bundle.name}"

      render json: {
        message: "Bundle purchase successful",
        bundle_purchase: BundlePurchaseSerializer.new(@bundle_purchase, include: [ "bundle", "bundle.profile" ]).serializable_hash,
        credits_added: @bundle_purchase.credits_received,
        total_amount: @bundle_purchase.total_amount_display
      }, status: :created
    else
      render json: {
        error: "Failed to purchase bundle",
        errors: @bundle_purchase.errors.full_messages
      }, status: :unprocessable_entity
    end

  rescue ActiveRecord::RecordNotFound
    render json: {
      error: "Bundle not found"
    }, status: :not_found
  end

  private

  def current_parent_profile
    @current_parent_profile ||= current_user.profiles.parents.first
  end

  def ensure_parent_profile
    unless current_parent_profile
      render json: {
        error: "Parent profile required",
        message: "You must have a parent profile to browse bundles"
      }, status: :forbidden
    end
  end
end

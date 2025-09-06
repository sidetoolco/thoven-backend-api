class Api::V1::Teachers::BundlesController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_teacher_profile
  before_action :set_bundle, only: [ :show, :update, :destroy ]
  before_action :ensure_bundle_belongs_to_teacher, only: [ :show, :update, :destroy ]

  # GET /api/v1/teachers/bundles
  def index
    @bundles = current_teacher_profile.bundles
                                     .order(created_at: :desc)

    render json: BundleSerializer.new(@bundles, include: [ :profile ]).serializable_hash
  end

  # GET /api/v1/teachers/bundles/:id
  def show
    render json: BundleSerializer.new(@bundle, include: [ :profile ]).serializable_hash
  end

  # POST /api/v1/teachers/bundles
  def create
    @bundle = current_teacher_profile.bundles.build(bundle_params)

    if @bundle.save
      Rails.logger.info "Bundle created by teacher - ID: #{@bundle.id}, Teacher: #{current_teacher_profile.first_name}"
      render json: BundleSerializer.new(@bundle, include: [ :profile ]).serializable_hash, status: :created
    else
      render json: {
        error: "Failed to create bundle",
        errors: @bundle.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /api/v1/teachers/bundles/:id
  def update
    if @bundle.update(bundle_params)
      Rails.logger.info "Bundle updated by teacher - ID: #{@bundle.id}"
      render json: BundleSerializer.new(@bundle, include: [ :profile ]).serializable_hash
    else
      render json: {
        error: "Failed to update bundle",
        errors: @bundle.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/teachers/bundles/:id
  def destroy
    @bundle.destroy
    Rails.logger.info "Bundle deleted by teacher - ID: #{@bundle.id}"
    head :no_content
  end

  private

  def current_teacher_profile
    @current_teacher_profile ||= current_user.profiles.teachers.first
  end

  def ensure_teacher_profile
    unless current_teacher_profile
      render json: {
        error: "Teacher profile required",
        message: "You must have a teacher profile to manage bundles"
      }, status: :forbidden
    end
  end

  def set_bundle
    @bundle = Bundle.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: {
      error: "Bundle not found"
    }, status: :not_found
  end

  def ensure_bundle_belongs_to_teacher
    unless @bundle.profile == current_teacher_profile
      render json: {
        error: "Access denied",
        message: "You can only manage your own bundles"
      }, status: :forbidden
    end
  end

    def bundle_params
    permitted_params = params.require(:bundle).permit(
      :name,
      :description,
      :price,
      :credits,
      :duration_value,
      :duration_unit,
      instruments: []
    )

    # Convert display names to internal keys for instruments
    if permitted_params[:instruments].present?
      permitted_params[:instruments] = Bundle.display_names_to_keys(permitted_params[:instruments])
    end

    permitted_params
  end
end

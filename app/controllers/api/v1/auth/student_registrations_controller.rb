require "jwt"

class Api::V1::Auth::StudentRegistrationsController < Devise::RegistrationsController
  respond_to :json

  # Disable flash messages for API
  before_action :skip_flash_messages
  before_action :authenticate_parent_user!, only: [ :create ]
  before_action :ensure_parent_profile, only: [ :create ]

  def create
    # Extract student parameters
    student_params = extract_student_params

    # Build and save student with parent profile association
    build_resource(sign_up_params.merge(profile_id: @parent_profile.id))
    resource.save
    yield resource if block_given?

    if resource.persisted?
      if resource.active_for_authentication?
        set_flash_message! :notice, :signed_up
        respond_with resource, location: after_sign_up_path_for(resource)
      else
        set_flash_message! :notice, :"signed_up_but_#{resource.inactive_message}"
        expire_data_after_sign_in!
        respond_with resource, location: after_inactive_sign_up_path_for(resource)
      end
    else
      clean_up_passwords resource
      set_minimum_password_length
      respond_with resource
    end
  end

  private

  def skip_flash_messages
    request.env["devise.skip_flash_messages"] = true
  end

  def authenticate_parent_user!
    token = extract_token_from_header
    unless token
      render json: {
        message: "Authentication required.",
        errors: [ "No authorization token provided" ]
      }, status: :unauthorized
      return false
    end

    decoded_token = decode_jwt_token(token)
    unless decoded_token && decoded_token["sub"]
      render json: {
        message: "Invalid authentication token.",
        errors: [ "Token is invalid or expired" ]
      }, status: :unauthorized
      return false
    end

    @current_parent_user = User.find_by(id: decoded_token["sub"])
    unless @current_parent_user
      render json: {
        message: "Authentication failed.",
        errors: [ "User not found" ]
      }, status: :unauthorized
      return false
    end

    true
  end

  def ensure_parent_profile
    @parent_profile = @current_parent_user.profiles.find_by(profile_type: Profile::PARENT)

    unless @parent_profile
      render json: {
        message: "Only parent users can create student accounts.",
        errors: [ "User must have a parent profile" ]
      }, status: :forbidden
      return false
    end

    true
  end

  def extract_token_from_header
    auth_header = request.headers["Authorization"]
    return nil unless auth_header&.start_with?("Bearer ")

    auth_header.split(" ").last
  end

  def decode_jwt_token(token)
    begin
      JWT.decode(token, ENV["DEVISE_JWT_SECRET_KEY"], true, { algorithm: "HS256" }).first
    rescue JWT::DecodeError, JWT::ExpiredSignature => e
      Rails.logger.debug "JWT decode error: #{e.message}"
      nil
    end
  end

  def extract_student_params
    return {} unless params[:student]

    params[:student].permit(:first_name, :last_name, :date_of_birth, :playing_level,
                           :learning_goals, :time_zone, :profile_picture,
                           { instruments_of_interest: [] },
                           { preferred_class_times: [ :day, :start_time, :end_time ] })
  end

  def respond_with(current_student, _opts = {})
    if resource.persisted?
      render json: {
        message: "Student account created successfully.",
        student: StudentSerializer.new(current_student).serializable_hash[:data][:attributes],
        parent_profile: ProfileSerializer.new(@parent_profile).serializable_hash[:data][:attributes]
      }, status: :ok
    else
      render json: {
        message: "Student couldn't be created successfully.",
        errors: current_student.errors.full_messages
      }, status: :unprocessable_entity
    end
  end
end

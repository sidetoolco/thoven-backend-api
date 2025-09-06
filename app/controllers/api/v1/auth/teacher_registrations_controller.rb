require "jwt"

class Api::V1::Auth::TeacherRegistrationsController < ApplicationController
  respond_to :json

  before_action :authenticate_admin_user!
  before_action :ensure_admin_profile

  def create
    # Extract teacher and user parameters
    teacher_profile_params = extract_teacher_profile_params
    user_params = extract_user_params

    # Create user first
    user = User.new(user_params)

    if user.save
      # Create teacher profile
      teacher_profile = user.profiles.build(teacher_profile_params)
      teacher_profile.profile_type = Profile::TEACHER

      if teacher_profile.save
        render json: {
          message: "Teacher account created successfully.",
          user: UserSerializer.new(user).serializable_hash[:data][:attributes],
          teacher_profile: TeacherProfileSerializer.new(teacher_profile).serializable_hash[:data][:attributes]
        }, status: :created
      else
        # If profile creation fails, delete the user and show errors
        user.destroy
        render json: {
          message: "Teacher profile couldn't be created.",
          errors: teacher_profile.errors.full_messages
        }, status: :unprocessable_entity
      end
    else
      render json: {
        message: "Teacher account couldn't be created.",
        errors: user.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  private

  def authenticate_admin_user!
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

    @current_admin_user = User.find_by(id: decoded_token["sub"])
    unless @current_admin_user
      render json: {
        message: "Authentication failed.",
        errors: [ "User not found" ]
      }, status: :unauthorized
      return false
    end

    true
  end

  def ensure_admin_profile
    @admin_profile = @current_admin_user.profiles.find_by(profile_type: Profile::ADMIN)

    unless @admin_profile
      render json: {
        message: "Access denied. Only admin users can create teacher accounts.",
        errors: [ "User must have an admin profile" ]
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

  def extract_user_params
    return {} unless params[:teacher]

    params[:teacher].permit(:email, :password, :password_confirmation)
  end

  def extract_teacher_profile_params
    return {} unless params[:teacher] && params[:teacher][:profile_attributes]

    params[:teacher][:profile_attributes].permit(
      :first_name, :last_name, :email, :phone_number, :city, :state,
      :intro_paragraph, :online_lessons, :introduction, :teaching_method,
      { instruments_taught: [] },
      { age_groups_taught: [] },
      { teaching_availability: [ :day, :start_time, :end_time ] }
    )
  end
end

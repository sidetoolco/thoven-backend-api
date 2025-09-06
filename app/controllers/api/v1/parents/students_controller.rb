require "jwt"

class Api::V1::Parents::StudentsController < ApplicationController
  respond_to :json

  before_action :authenticate_parent_user!
  before_action :ensure_parent_profile

  def index
    students = @parent_profile.students.includes(:profile)
    render json: {
      message: "Students retrieved successfully.",
      students: students.map { |student| StudentSerializer.new(student).serializable_hash[:data][:attributes] }
    }, status: :ok
  end

  private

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
        message: "Only parent users can access student information.",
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
end

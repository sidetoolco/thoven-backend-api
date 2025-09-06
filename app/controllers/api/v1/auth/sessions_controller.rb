require "jwt"

class Api::V1::Auth::SessionsController < Devise::SessionsController
  respond_to :json

  # Disable flash messages for API
  before_action :skip_flash_messages

  def create
    email = params[:user]&.dig(:email) || params[:email]
    password = params[:user]&.dig(:password) || params[:password]

    if email.blank? || password.blank?
      render json: {
        message: "Email and password are required.",
        errors: [ "Email and password cannot be blank" ]
      }, status: :unprocessable_entity
      return
    end

    # First, check if email belongs to a User
    user = User.find_by(email: email)
    if user&.valid_password?(password)
      sign_in(:user, user)
      profiles = user.profiles
      render json: {
        message: "User logged in successfully.",
        user_type: "user",
        user: UserSerializer.new(user).serializable_hash[:data][:attributes],
        profiles: profiles.map { |profile| ProfileSerializer.new(profile).serializable_hash[:data][:attributes] }
      }, status: :ok
      return
    end

    # If not a User, check if email belongs to a Student
    student = Student.find_by(email: email)
    if student&.valid_password?(password)
      sign_in(:student, student)
      render json: {
        message: "Student logged in successfully.",
        user_type: "student",
        student: StudentSerializer.new(student).serializable_hash[:data][:attributes]
      }, status: :ok
      return
    end

    # If neither User nor Student found, or password invalid
    render json: {
      message: "Invalid email or password.",
      errors: [ "Invalid email or password" ]
    }, status: :unauthorized
  end

  def destroy
    # Check which type of user is signed in and sign them out
    # Handle JWT authentication for both users and students
    current_user_record = current_user
    current_student_record = warden.user(:student)

    if current_user_record
      sign_out(:user)
      render json: {
        message: "User logged out successfully.",
        user_type: "user"
      }, status: :ok
    elsif current_student_record
      sign_out(:student)
      render json: {
        message: "Student logged out successfully.",
        user_type: "student"
      }, status: :ok
    else
      # Try to manually decode the JWT token to determine the user type
      # since the unified login creates JWT tokens in the user scope
      token = extract_token_from_header
      if token
        decoded_token = decode_jwt_token(token)
        if decoded_token && decoded_token["sub"]
          # Try to find user first, then student
          user = User.find_by(id: decoded_token["sub"])
          if user
            render json: {
              message: "User logged out successfully.",
              user_type: "user"
            }, status: :ok
          else
            student = Student.find_by(id: decoded_token["sub"])
            if student
              # Revoke the JWT token manually for student
              student.update!(jti: SecureRandom.uuid)
              render json: {
                message: "Student logged out successfully.",
                user_type: "student"
              }, status: :ok
            else
              render json: {
                message: "No active session found."
              }, status: :ok
            end
          end
        else
          render json: {
            message: "No active session found."
          }, status: :ok
        end
      else
        render json: {
          message: "No active session found."
        }, status: :ok
      end
    end
  end

  # Override Devise's default logout response to prevent redirects
  def respond_to_on_destroy
    # Do nothing - we handle the response in our destroy method
  end

  private

  def skip_flash_messages
    request.env["devise.skip_flash_messages"] = true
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

  def respond_with(current_user, _opts = {})
    profiles = current_user.profiles
    render json: {
      message: "User logged in successfully.",
      user_type: "user",
      user: UserSerializer.new(current_user).serializable_hash[:data][:attributes],
      profiles: profiles.map { |profile| ProfileSerializer.new(profile).serializable_hash[:data][:attributes] }
    }, status: :ok
  end
end

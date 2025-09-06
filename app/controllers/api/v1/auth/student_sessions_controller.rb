class Api::V1::Auth::StudentSessionsController < Devise::SessionsController
  # This controller is not used for student login, it's just a fallback and backward compatibility in case we implement separate student login endpoint
  respond_to :json

  # Disable flash messages for API
  before_action :skip_flash_messages

  private

  def skip_flash_messages
    request.env["devise.skip_flash_messages"] = true
  end

  def respond_with(current_student, _opts = {})
    render json: {
      message: "Student logged in successfully.",
      student: StudentSerializer.new(current_student).serializable_hash[:data][:attributes]
    }, status: :ok
  end

  def respond_to_on_destroy
    render json: {
      message: "Student logged out successfully."
    }, status: :ok
  end
end

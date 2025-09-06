class ApplicationController < ActionController::API
  include ActionController::MimeResponds
  include ActionController::Flash
  include ActionController::Cookies

  before_action :configure_permitted_parameters, if: :devise_controller?

  private

  def configure_permitted_parameters
    # User parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :email, :password, :password_confirmation ])
    devise_parameter_sanitizer.permit(:sign_in, keys: [ :email, :password ])

    # Student parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [
      :email, :password, :password_confirmation, :first_name, :last_name, :profile_id,
      :date_of_birth, :playing_level, :learning_goals, :time_zone, :profile_picture,
      { instruments_of_interest: [] }, { preferred_class_times: [ :day, :start_time, :end_time ] }
    ])
    devise_parameter_sanitizer.permit(:sign_in, keys: [ :email, :password ])
  end
end

class Api::V1::Auth::RegistrationsController < Devise::RegistrationsController
  respond_to :json

  # Disable flash messages for API
  before_action :skip_flash_messages

  def create
    # Extract profile attributes before user creation
    profile_params = extract_profile_attributes

    # Build and save user with standard Devise params only
    build_resource(sign_up_params)
    resource.save
    yield resource if block_given?

    if resource.persisted?
      # Create profile after successful user creation
      profile = resource.profiles.build(profile_params)
      profile.profile_type = Profile::PARENT  # Always create parent profiles

      if profile.save
        if resource.active_for_authentication?
          set_flash_message! :notice, :signed_up
          sign_up(resource_name, resource)
          respond_with resource, location: after_sign_up_path_for(resource)
        else
          set_flash_message! :notice, :"signed_up_but_#{resource.inactive_message}"
          expire_data_after_sign_in!
          respond_with resource, location: after_inactive_sign_up_path_for(resource)
        end
      else
        # If profile creation fails, delete the user and show errors
        resource.destroy
        resource.errors.add(:base, "Profile couldn't be created")
        profile.errors.full_messages.each do |message|
          resource.errors.add(:base, message)
        end
        clean_up_passwords resource
        set_minimum_password_length
        respond_with resource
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

  def extract_profile_attributes
    return {} unless params[:user] && params[:user][:profile_attributes]

    params[:user][:profile_attributes].permit(:first_name, :last_name, :email, :phone_number, :street_address, :city, :state, :zip_code, :intro_paragraph)
  end

  def respond_with(current_user, _opts = {})
    if resource.persisted?
      profiles = current_user.profiles
      render json: {
        message: "Signed up successfully.",
        user: UserSerializer.new(current_user).serializable_hash[:data][:attributes],
        profiles: profiles.map { |profile| ProfileSerializer.new(profile).serializable_hash[:data][:attributes] }
      }, status: :ok
    else
      render json: {
        message: "User couldn't be created successfully.",
        errors: current_user.errors.full_messages
      }, status: :unprocessable_entity
    end
  end
end

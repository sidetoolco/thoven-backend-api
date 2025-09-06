require 'rails_helper'

RSpec.describe "Api::V1::Auth::TeacherRegistrations", type: :request do
  let(:admin_user) { create(:user, password: 'password123') }
  let(:admin_profile) { create(:profile, :admin, user: admin_user) }
  let(:parent_user) { create(:user, password: 'password123') }
  let(:parent_profile) { create(:profile, :parent, user: parent_user) }

  def jwt_token_for_user(user)
    payload = { sub: user.id, exp: 24.hours.from_now.to_i }
    JWT.encode(payload, ENV["DEVISE_JWT_SECRET_KEY"], "HS256")
  end

  def auth_headers(user)
    { "Authorization" => "Bearer #{jwt_token_for_user(user)}" }
  end

  describe "POST /api/v1/auth/teacher_registrations" do
    let(:valid_teacher_params) do
      {
        teacher: {
          email: "teacher@example.com",
          password: "password123",
          password_confirmation: "password123",
          profile_attributes: {
            first_name: "John",
            last_name: "Doe",
            email: "teacher@example.com",
            phone_number: "+1234567890",
            city: "New York",
            state: "NY",
            intro_paragraph: "Experienced music teacher",
            online_lessons: true,
            introduction: "I am passionate about teaching music",
            teaching_method: "Student-centered approach",
            instruments_taught: [ "Piano", "Guitar" ],
            age_groups_taught: [ "4-7", "8-11" ],
            teaching_availability: [
              { day: "Monday", start_time: "15:00", end_time: "18:00" },
              { day: "Wednesday", start_time: "10:00", end_time: "12:00" }
            ]
          }
        }
      }
    end

    context "when user is authenticated as admin" do
      before { admin_profile } # Ensure admin profile exists

      it "creates a teacher account successfully" do
        expect {
          post "/api/v1/auth/teacher_registrations",
               params: valid_teacher_params,
               headers: auth_headers(admin_user)
        }.to change(User, :count).by(1)
         .and change(Profile, :count).by(1)

        expect(response).to have_http_status(:created)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Teacher account created successfully.")
        expect(response_body["user"]).to be_present
        expect(response_body["teacher_profile"]).to be_present
        expect(response_body["teacher_profile"]["first_name"]).to eq("John")
        expect(response_body["teacher_profile"]["last_name"]).to eq("Doe")
        expect(response_body["teacher_profile"]["instruments_taught"]).to eq([ "Piano", "Guitar" ])

        # Verify the created user and profile
        created_user = User.find_by(email: "teacher@example.com")
        expect(created_user).to be_present

        teacher_profile = created_user.profiles.first
        expect(teacher_profile.profile_type).to eq(Profile::TEACHER)
        expect(teacher_profile.teacher?).to be_truthy
      end

      it "handles invalid teacher profile data" do
        invalid_params = valid_teacher_params.dup
        invalid_params[:teacher][:profile_attributes][:instruments_taught] = [] # Required field

        expect {
          post "/api/v1/auth/teacher_registrations",
               params: invalid_params,
               headers: auth_headers(admin_user)
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_entity)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Teacher profile couldn't be created.")
        expect(response_body["errors"]).to include(a_string_matching(/Instruments taught/))
      end

      it "handles invalid user data" do
        invalid_params = valid_teacher_params.dup
        invalid_params[:teacher][:email] = "invalid-email" # Invalid email format

        expect {
          post "/api/v1/auth/teacher_registrations",
               params: invalid_params,
               headers: auth_headers(admin_user)
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_entity)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Teacher account couldn't be created.")
        expect(response_body["errors"]).to include("Email is invalid")
      end

      it "handles missing required teacher profile fields" do
        invalid_params = valid_teacher_params.dup
        invalid_params[:teacher][:profile_attributes].delete(:first_name)

        expect {
          post "/api/v1/auth/teacher_registrations",
               params: invalid_params,
               headers: auth_headers(admin_user)
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_entity)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Teacher profile couldn't be created.")
        expect(response_body["errors"]).to include("First name can't be blank")
      end

      it "validates instruments_taught contains only valid instruments" do
        invalid_params = valid_teacher_params.dup
        invalid_params[:teacher][:profile_attributes][:instruments_taught] = [ "Piano", "InvalidInstrument" ]

        expect {
          post "/api/v1/auth/teacher_registrations",
               params: invalid_params,
               headers: auth_headers(admin_user)
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_entity)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Teacher profile couldn't be created.")
        expect(response_body["errors"]).to include(a_string_matching(/contains invalid instruments: InvalidInstrument/))
      end

      it "validates age_groups_taught contains only valid age groups" do
        invalid_params = valid_teacher_params.dup
        invalid_params[:teacher][:profile_attributes][:age_groups_taught] = [ "4-7", "invalid-age" ]

        expect {
          post "/api/v1/auth/teacher_registrations",
               params: invalid_params,
               headers: auth_headers(admin_user)
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_entity)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Teacher profile couldn't be created.")
        expect(response_body["errors"]).to include(a_string_matching(/contains invalid age groups: invalid-age/))
      end

      it "validates teaching_availability structure" do
        invalid_params = valid_teacher_params.dup
        invalid_params[:teacher][:profile_attributes][:teaching_availability] = [
          { day: "InvalidDay", start_time: "15:00", end_time: "18:00" }
        ]

        expect {
          post "/api/v1/auth/teacher_registrations",
               params: invalid_params,
               headers: auth_headers(admin_user)
        }.not_to change(User, :count)

        expect(response).to have_http_status(:unprocessable_entity)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Teacher profile couldn't be created.")
        expect(response_body["errors"]).to include(a_string_matching(/has invalid day/))
      end
    end

    context "when teaching_availability is optional" do
      it "creates teacher successfully with blank teaching_availability" do
        admin_profile # Ensure admin profile is created

        params_without_availability = valid_teacher_params.dup
        params_without_availability[:teacher][:profile_attributes].delete(:teaching_availability)

        expect {
          post "/api/v1/auth/teacher_registrations",
               params: params_without_availability,
               headers: auth_headers(admin_user)
        }.to change(User, :count).by(1)
         .and change(Profile, :count).by(1)

        expect(response).to have_http_status(:created)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Teacher account created successfully.")

        # Verify teaching_availability defaults to empty array
        created_user = User.find_by(email: params_without_availability[:teacher][:email])
        teacher_profile = created_user.profiles.first
        expect(teacher_profile.teaching_availability).to eq([])
      end

      it "creates teacher successfully with nil teaching_availability" do
        admin_profile # Ensure admin profile is created

        params_with_nil_availability = valid_teacher_params.dup
        params_with_nil_availability[:teacher][:profile_attributes][:teaching_availability] = nil

        expect {
          post "/api/v1/auth/teacher_registrations",
               params: params_with_nil_availability,
               headers: auth_headers(admin_user)
        }.to change(User, :count).by(1)
         .and change(Profile, :count).by(1)

        expect(response).to have_http_status(:created)

        # Verify teaching_availability defaults to empty array
        created_user = User.find_by(email: params_with_nil_availability[:teacher][:email])
        teacher_profile = created_user.profiles.first
        expect(teacher_profile.teaching_availability).to eq([])
      end
    end

    context "when user is not authenticated" do
      it "returns unauthorized error" do
        post "/api/v1/auth/teacher_registrations", params: valid_teacher_params

        expect(response).to have_http_status(:unauthorized)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Authentication required.")
        expect(response_body["errors"]).to include("No authorization token provided")
      end
    end

    context "when user is authenticated but not admin" do
      before { parent_profile } # Ensure parent profile exists

      it "returns forbidden error" do
        post "/api/v1/auth/teacher_registrations",
             params: valid_teacher_params,
             headers: auth_headers(parent_user)

        expect(response).to have_http_status(:forbidden)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Access denied. Only admin users can create teacher accounts.")
        expect(response_body["errors"]).to include("User must have an admin profile")
      end
    end

    context "when token is invalid" do
      it "returns unauthorized error for expired token" do
        expired_payload = { sub: admin_user.id, exp: 1.hour.ago.to_i }
        expired_token = JWT.encode(expired_payload, ENV["DEVISE_JWT_SECRET_KEY"], "HS256")

        post "/api/v1/auth/teacher_registrations",
             params: valid_teacher_params,
             headers: { "Authorization" => "Bearer #{expired_token}" }

        expect(response).to have_http_status(:unauthorized)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Invalid authentication token.")
        expect(response_body["errors"]).to include("Token is invalid or expired")
      end

      it "returns unauthorized error for malformed token" do
        post "/api/v1/auth/teacher_registrations",
             params: valid_teacher_params,
             headers: { "Authorization" => "Bearer invalid_token" }

        expect(response).to have_http_status(:unauthorized)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Invalid authentication token.")
        expect(response_body["errors"]).to include("Token is invalid or expired")
      end
    end

    context "when user doesn't exist" do
      it "returns unauthorized error" do
        non_existent_user_payload = { sub: "non-existent-id", exp: 24.hours.from_now.to_i }
        invalid_user_token = JWT.encode(non_existent_user_payload, ENV["DEVISE_JWT_SECRET_KEY"], "HS256")

        post "/api/v1/auth/teacher_registrations",
             params: valid_teacher_params,
             headers: { "Authorization" => "Bearer #{invalid_user_token}" }

        expect(response).to have_http_status(:unauthorized)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Authentication failed.")
        expect(response_body["errors"]).to include("User not found")
      end
    end

    context "when admin user exists but has no admin profile" do
      let(:user_without_admin_profile) { create(:user, password: 'password123') }

      it "returns forbidden error" do
        post "/api/v1/auth/teacher_registrations",
             params: valid_teacher_params,
             headers: auth_headers(user_without_admin_profile)

        expect(response).to have_http_status(:forbidden)

        response_body = JSON.parse(response.body)
        expect(response_body["message"]).to eq("Access denied. Only admin users can create teacher accounts.")
        expect(response_body["errors"]).to include("User must have an admin profile")
      end
    end
  end
end

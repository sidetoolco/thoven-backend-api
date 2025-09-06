require 'rails_helper'

RSpec.describe 'Api::V1::Auth::Sessions', type: :request do
  describe 'POST /api/v1/auth/login' do
    let(:user) { create(:user, email: 'user@example.com', password: 'password123') }
    let(:parent_profile) { create(:profile, :parent) }
    let(:student) { create(:student, email: 'student@example.com', password: 'password123', profile: parent_profile) }

    context 'when authenticating a User' do
      it 'successfully authenticates user with nested params' do
        user # create the user
        post '/api/v1/auth/login', params: {
          user: { email: 'user@example.com', password: 'password123' }
        }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('User logged in successfully.')
        expect(json_response['user_type']).to eq('user')
        expect(json_response['user']).to be_present
        expect(json_response['user']['email']).to eq('user@example.com')
      end

      it 'successfully authenticates user with flat params' do
        user # create the user
        post '/api/v1/auth/login', params: { email: 'user@example.com', password: 'password123' }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('User logged in successfully.')
        expect(json_response['user_type']).to eq('user')
        expect(json_response['user']).to be_present
        expect(json_response['user']['email']).to eq('user@example.com')
      end

      it 'returns JWT token in Authorization header' do
        user # create the user
        post '/api/v1/auth/login', params: {
          user: { email: 'user@example.com', password: 'password123' }
        }

        expect(response.headers['Authorization']).to be_present
        expect(response.headers['Authorization']).to match(/^Bearer /)
      end

      it 'includes profiles data in the response' do
        user_instance = user # create the user
        profile = create(:profile, user: user_instance) # create a profile for the user
        post '/api/v1/auth/login', params: {
          user: { email: 'user@example.com', password: 'password123' }
        }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['profiles']).to be_present
        expect(json_response['profiles']).to be_an(Array)
        expect(json_response['profiles'].first['email']).to be_present
        expect(json_response['profiles'].first['first_name']).to be_present
        expect(json_response['profiles'].first['profile_type']).to eq(2) # PARENT
      end

      it 'includes bundle counts for teacher profiles' do
        teacher_user = create(:user, email: 'teacher@example.com', password: 'password123')
        teacher_profile = create(:profile, :teacher, user: teacher_user)
        # Create some bundles for the teacher
        create_list(:bundle, 3, profile: teacher_profile)

        post '/api/v1/auth/login', params: {
          user: { email: 'teacher@example.com', password: 'password123' }
        }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        teacher_data = json_response['profiles'].first

        expect(teacher_data['profile_type']).to eq(3) # TEACHER
        expect(teacher_data['bundles_count']).to eq(3)
        expect(teacher_data['bundles_sold_count']).to eq(0)
        expect(teacher_data['total_revenue']).to eq("0.0")
      end

      it 'does not include bundle counts for parent profiles' do
        user_instance = user # create the user
        profile = create(:profile, user: user_instance) # create a profile for the user
        post '/api/v1/auth/login', params: {
          user: { email: 'user@example.com', password: 'password123' }
        }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        parent_data = json_response['profiles'].first

        expect(parent_data['profile_type']).to eq(2) # PARENT
        expect(parent_data).not_to have_key('bundles_count')
        expect(parent_data).not_to have_key('bundles_sold_count')
        expect(parent_data).not_to have_key('total_revenue')
      end
    end

    context 'when authenticating a Student' do
      it 'successfully authenticates student with nested params' do
        student # create the student
        post '/api/v1/auth/login', params: {
          user: { email: 'student@example.com', password: 'password123' }
        }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Student logged in successfully.')
        expect(json_response['user_type']).to eq('student')
        expect(json_response['student']).to be_present
        expect(json_response['student']['email']).to eq('student@example.com')
        expect(json_response['student']['first_name']).to be_present
        expect(json_response['student']['last_name']).to be_present
      end

      it 'successfully authenticates student with flat params' do
        student # create the student
        post '/api/v1/auth/login', params: { email: 'student@example.com', password: 'password123' }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Student logged in successfully.')
        expect(json_response['user_type']).to eq('student')
        expect(json_response['student']).to be_present
        expect(json_response['student']['email']).to eq('student@example.com')
      end

      it 'returns JWT token in Authorization header' do
        student # create the student
        post '/api/v1/auth/login', params: {
          user: { email: 'student@example.com', password: 'password123' }
        }

        expect(response.headers['Authorization']).to be_present
        expect(response.headers['Authorization']).to match(/^Bearer /)
      end
    end

    context 'authentication priority' do
      it 'prioritizes User authentication when email exists in both tables' do
        # This scenario shouldn't happen in production due to GlobalEmailUniqueness,
        # but let's test the priority behavior
        allow_any_instance_of(User).to receive(:email_unique_globally)
        allow_any_instance_of(Student).to receive(:email_unique_globally)

        shared_email = 'shared@example.com'
        user_with_shared_email = create(:user, email: shared_email, password: 'password123')
        student_with_shared_email = create(:student, email: shared_email, password: 'password123', profile: parent_profile)

        post '/api/v1/auth/login', params: { email: shared_email, password: 'password123' }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['user_type']).to eq('user')
        expect(json_response['user']).to be_present
        expect(json_response['student']).to be_nil
      end
    end

    context 'with invalid credentials' do
      it 'returns error for non-existent email' do
        post '/api/v1/auth/login', params: { email: 'nonexistent@example.com', password: 'password123' }

        expect(response).to have_http_status(:unauthorized)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Invalid email or password.')
        expect(json_response['errors']).to include('Invalid email or password')
      end

      it 'returns error for wrong user password' do
        user # create the user
        post '/api/v1/auth/login', params: { email: 'user@example.com', password: 'wrongpassword' }

        expect(response).to have_http_status(:unauthorized)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Invalid email or password.')
      end

      it 'returns error for wrong student password' do
        student # create the student
        post '/api/v1/auth/login', params: { email: 'student@example.com', password: 'wrongpassword' }

        expect(response).to have_http_status(:unauthorized)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Invalid email or password.')
      end

      it 'returns error for missing email' do
        post '/api/v1/auth/login', params: { password: 'password123' }

        expect(response).to have_http_status(:unprocessable_entity)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Email and password are required.')
        expect(json_response['errors']).to include('Email and password cannot be blank')
      end

      it 'returns error for missing password' do
        post '/api/v1/auth/login', params: { email: 'test@example.com' }

        expect(response).to have_http_status(:unprocessable_entity)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Email and password are required.')
      end

      it 'returns error for blank credentials' do
        post '/api/v1/auth/login', params: { email: '', password: '' }

        expect(response).to have_http_status(:unprocessable_entity)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Email and password are required.')
      end
    end
  end

  describe 'DELETE /api/v1/auth/logout' do
    context 'when user is logged in' do
      it 'successfully logs out user' do
        user = create(:user, email: 'logout_user@test.com', password: 'password123')

        # First login to establish session
        post '/api/v1/auth/login', params: {
          email: 'logout_user@test.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)

        # Get the JWT token
        token = response.headers['Authorization']

        # Then logout with the token
        delete '/api/v1/auth/logout', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('User logged out successfully.')
        expect(json_response['user_type']).to eq('user')
      end
    end

    context 'when student is logged in' do
      it 'successfully logs out student' do
        parent_profile = create(:profile, :parent)
        student = create(:student, email: 'logout_student@test.com', password: 'password123', profile: parent_profile)

        # First login to establish session
        post '/api/v1/auth/login', params: {
          email: 'logout_student@test.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)

        # Get the JWT token
        token = response.headers['Authorization']

        # Then logout with the token
        delete '/api/v1/auth/logout', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Student logged out successfully.')
        expect(json_response['user_type']).to eq('student')
      end
    end

    context 'when no user is logged in' do
      it 'returns success message even without active session' do
        delete '/api/v1/auth/logout'

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('No active session found.')
      end
    end
  end
end

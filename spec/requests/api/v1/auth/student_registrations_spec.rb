require 'rails_helper'

RSpec.describe 'Api::V1::Auth::StudentRegistrations', type: :request do
  let(:parent_user) { create(:user, email: 'parent@example.com', password: 'password123') }
  let(:parent_profile) { create(:profile, :parent, user: parent_user) }

  describe 'POST /api/v1/auth/students' do
    context 'with valid authentication and parameters' do
      it 'creates a student account successfully' do
        parent_user
        parent_profile

        # First, login as parent to get JWT token
        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Then create student account
        post '/api/v1/auth/students',
          params: {
            student: {
              first_name: 'John',
              last_name: 'Doe',
              email: 'john.doe@example.com',
              password: 'password123',
              date_of_birth: '2010-05-15',
              instruments_of_interest: [ 'Piano', 'Guitar' ],
              playing_level: 'beginner',
              preferred_class_times: [
                {
                  'day' => 'Monday',
                  'start_time' => '15:00',
                  'end_time' => '16:00'
                }
              ],
              time_zone: 'Eastern Time (US & Canada)',
              learning_goals: 'Learn basic music theory and simple songs'
            }
          },
          headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Student account created successfully.')
        expect(json_response['student']).to be_present
        expect(json_response['student']['first_name']).to eq('John')
        expect(json_response['student']['last_name']).to eq('Doe')
        expect(json_response['student']['email']).to eq('john.doe@example.com')
        expect(json_response['parent_profile']).to be_present
      end
    end

    context 'with missing required fields' do
      it 'returns validation errors' do
        parent_user
        parent_profile

        # First, login as parent to get JWT token
        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Try to create student account with missing required fields
        post '/api/v1/auth/students',
          params: {
            student: {
              first_name: 'John',
              last_name: 'Doe',
              email: 'john.doe@example.com',
              password: 'password123'
              # Missing: date_of_birth, instruments_of_interest, playing_level, preferred_class_times, time_zone
            }
          },
          headers: { 'Authorization' => token }

        expect(response).to have_http_status(:unprocessable_entity)
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq("Student couldn't be created successfully.")
        expect(json_response['errors']).to include("Date of birth can't be blank")
        expect(json_response['errors']).to include("Instruments of interest can't be blank")
        expect(json_response['errors']).to include("Playing level can't be blank")
        expect(json_response['errors']).to include("Preferred class times can't be blank")
        expect(json_response['errors']).to include("Time zone can't be blank")
      end
    end

    context 'without authentication' do
      it 'returns authentication error' do
        post '/api/v1/auth/students',
          params: {
            student: {
              first_name: 'John',
              last_name: 'Doe',
              email: 'john.doe@example.com',
              password: 'password123'
            }
          }

        expect(response).to have_http_status(:unauthorized)
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Authentication required.')
      end
    end

    context 'with non-parent user' do
      it 'returns forbidden error' do
        user_without_parent = create(:user, email: 'regular@example.com', password: 'password123')

        # Login as user without parent profile
        post '/api/v1/auth/login', params: {
          email: 'regular@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Try to create student account
        post '/api/v1/auth/students',
          params: {
            student: {
              first_name: 'John',
              last_name: 'Doe',
              email: 'john.doe@example.com',
              password: 'password123',
              date_of_birth: '2010-05-15',
              instruments_of_interest: [ 'Piano' ],
              playing_level: 'beginner',
              preferred_class_times: [
                {
                  'day' => 'Monday',
                  'start_time' => '15:00',
                  'end_time' => '16:00'
                }
              ],
              time_zone: 'Eastern Time (US & Canada)'
            }
          },
          headers: { 'Authorization' => token }

        expect(response).to have_http_status(:forbidden)
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Only parent users can create student accounts.')
      end
    end
  end
end

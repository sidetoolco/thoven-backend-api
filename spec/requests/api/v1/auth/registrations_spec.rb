require 'rails_helper'

RSpec.describe 'Api::V1::Auth::Registrations', type: :request do
  describe 'POST /api/v1/auth' do
    let(:valid_params) do
      {
        user: {
          email: 'test@example.com',
          password: 'password123',
          password_confirmation: 'password123',
          profile_attributes: {
            first_name: 'John',
            last_name: 'Doe',
            email: 'john.doe@example.com',
            phone_number: '+1234567890',
            street_address: '123 Main St',
            city: 'Springfield',
            state: 'IL',
            zip_code: '62704',
            intro_paragraph: 'We love music!'
          }
        }
      }
    end

    context 'with valid parameters' do
      it 'creates a new user' do
        expect {
          post '/api/v1/auth', params: valid_params
        }.to change(User, :count).by(1)
      end

      it 'creates a profile for the user' do
        expect {
          post '/api/v1/auth', params: valid_params
        }.to change(Profile, :count).by(1)
      end

      it 'creates a parent profile' do
        post '/api/v1/auth', params: valid_params

        user = User.last
        profile = user.profiles.first
        expect(profile.profile_type).to eq(Profile::PARENT)
        expect(profile.parent?).to be true
      end

      it 'creates profile with correct data' do
        post '/api/v1/auth', params: valid_params

        user = User.last
        profile = user.profiles.first
        expect(profile.first_name).to eq('John')
        expect(profile.last_name).to eq('Doe')
        expect(profile.email).to eq('john.doe@example.com')
        expect(profile.phone_number).to eq('+1234567890')
        expect(profile.street_address).to eq('123 Main St')
        expect(profile.city).to eq('Springfield')
        expect(profile.state).to eq('IL')
        expect(profile.zip_code).to eq('62704')
        expect(profile.intro_paragraph).to eq('We love music!')
      end

      it 'returns success response with profile data' do
        post '/api/v1/auth', params: valid_params

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Signed up successfully.')
        expect(json_response['user']['email']).to eq('test@example.com')
        expect(json_response['profiles']).to be_present
        expect(json_response['profiles']).to be_an(Array)
        expect(json_response['profiles'].size).to eq(1)

        profile = json_response['profiles'].first
        expect(profile['first_name']).to eq('John')
        expect(profile['last_name']).to eq('Doe')
        expect(profile['email']).to eq('john.doe@example.com')
        expect(profile['phone_number']).to eq('+1234567890')
        expect(profile['street_address']).to eq('123 Main St')
        expect(profile['city']).to eq('Springfield')
        expect(profile['state']).to eq('IL')
        expect(profile['zip_code']).to eq('62704')
        expect(profile['intro_paragraph']).to eq('We love music!')
        expect(profile['profile_type']).to eq(Profile::PARENT)
        expect(profile['profile_type_name']).to eq('Parent')
      end

      it 'returns JWT token in Authorization header' do
        post '/api/v1/auth', params: valid_params

        expect(response.headers['Authorization']).to be_present
        expect(response.headers['Authorization']).to match(/^Bearer /)
      end
    end

    context 'with profile data but missing required fields' do
      let(:invalid_profile_params) do
        {
          user: {
            email: 'test@example.com',
            password: 'password123',
            password_confirmation: 'password123',
            profile_attributes: {
              first_name: '',
              last_name: 'Doe',
              email: 'john.doe@example.com'
            }
          }
        }
      end

      it 'does not create a user' do
        expect {
          post '/api/v1/auth', params: invalid_profile_params
        }.not_to change(User, :count)
      end

      it 'does not create a profile' do
        expect {
          post '/api/v1/auth', params: invalid_profile_params
        }.not_to change(Profile, :count)
      end

      it 'returns error response' do
        post '/api/v1/auth', params: invalid_profile_params

        expect(response).to have_http_status(:unprocessable_entity)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq("User couldn't be created successfully.")
        expect(json_response['errors']).to include("First name can't be blank")
      end
    end

    context 'with minimal valid parameters (no profile data)' do
      let(:minimal_params) do
        {
          user: {
            email: 'test@example.com',
            password: 'password123',
            password_confirmation: 'password123'
          }
        }
      end

      it 'does not create a user without profile data' do
        expect {
          post '/api/v1/auth', params: minimal_params
        }.not_to change(User, :count)
      end

      it 'returns error response' do
        post '/api/v1/auth', params: minimal_params

        expect(response).to have_http_status(:unprocessable_entity)

        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq("User couldn't be created successfully.")
        expect(json_response['errors']).to include("Profile couldn't be created")
      end
    end

    context 'with invalid user parameters' do
      context 'missing email' do
        let(:invalid_params) do
          {
            user: {
              email: '',
              password: 'password123',
              password_confirmation: 'password123',
              profile_attributes: {
                first_name: 'John',
                last_name: 'Doe',
                email: 'john.doe@example.com'
              }
            }
          }
        end

        it 'does not create a user' do
          expect {
            post '/api/v1/auth', params: invalid_params
          }.not_to change(User, :count)
        end

        it 'does not create a profile' do
          expect {
            post '/api/v1/auth', params: invalid_params
          }.not_to change(Profile, :count)
        end

        it 'returns error response' do
          post '/api/v1/auth', params: invalid_params

          expect(response).to have_http_status(:unprocessable_entity)

          json_response = JSON.parse(response.body)
          expect(json_response['message']).to eq("User couldn't be created successfully.")
          expect(json_response['errors']).to include("Email can't be blank")
        end
      end

      context 'password too short' do
        let(:invalid_params) do
          {
            user: {
              email: 'test@example.com',
              password: '123',
              password_confirmation: '123',
              profile_attributes: {
                first_name: 'John',
                last_name: 'Doe',
                email: 'john.doe@example.com'
              }
            }
          }
        end

        it 'returns error response' do
          post '/api/v1/auth', params: invalid_params

          expect(response).to have_http_status(:unprocessable_entity)

          json_response = JSON.parse(response.body)
          expect(json_response['message']).to eq("User couldn't be created successfully.")
          expect(json_response['errors']).to include('Password is too short (minimum is 6 characters)')
        end
      end

      context 'password confirmation mismatch' do
        let(:invalid_params) do
          {
            user: {
              email: 'test@example.com',
              password: 'password123',
              password_confirmation: 'different_password',
              profile_attributes: {
                first_name: 'John',
                last_name: 'Doe',
                email: 'john.doe@example.com'
              }
            }
          }
        end

        it 'returns error response' do
          post '/api/v1/auth', params: invalid_params

          expect(response).to have_http_status(:unprocessable_entity)

          json_response = JSON.parse(response.body)
          expect(json_response['message']).to eq("User couldn't be created successfully.")
          expect(json_response['errors']).to include("Password confirmation doesn't match Password")
        end
      end
    end
  end
end

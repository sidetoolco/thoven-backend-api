require 'rails_helper'

RSpec.describe 'Api::V1::Teachers::Bundles', type: :request do
  let(:teacher_user) { create(:user, email: 'teacher@example.com', password: 'password123') }
  let(:teacher_profile) { create(:profile, :teacher, user: teacher_user) }
  let(:parent_user) { create(:user, email: 'parent@example.com', password: 'password123') }
  let(:parent_profile) { create(:profile, :parent, user: parent_user) }

  describe 'GET /api/v1/teachers/bundles' do
    context 'with valid teacher authentication' do
      let!(:bundle1) { create(:bundle, profile: teacher_profile, name: 'Piano Package', credits: 5, price: 100.0) }
      let!(:bundle2) { create(:bundle, profile: teacher_profile, name: 'Guitar Package', credits: 10, price: 200.0) }

      it 'returns all bundles belonging to the teacher' do
        teacher_user
        teacher_profile

        # Login as teacher to get JWT token
        post '/api/v1/auth/login', params: {
          email: 'teacher@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        get '/api/v1/teachers/bundles', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].length).to eq(2)

        # Check that credits are included
        bundle_data = json_response['data'].first
        expect(bundle_data['attributes']).to include('credits')
        expect(bundle_data['attributes']).to include('credits_display')
        expect(bundle_data['attributes']).to include('price_per_credit')
      end
    end

    context 'without teacher profile' do
      it 'returns forbidden error' do
        parent_user
        parent_profile

        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        get '/api/v1/teachers/bundles', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:forbidden)
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to eq('Teacher profile required')
      end
    end
  end

  describe 'POST /api/v1/teachers/bundles' do
    context 'with valid teacher authentication and valid bundle data' do
      it 'creates a new bundle with credits' do
        teacher_user
        teacher_profile

        post '/api/v1/auth/login', params: {
          email: 'teacher@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        bundle_params = {
          bundle: {
            name: 'Piano Fundamentals Package',
            description: 'Learn basic piano skills with individual lessons',
            price: 150.0,
            credits: 5,
            duration_value: 5,
            duration_unit: 'hours'
          }
        }

        post '/api/v1/teachers/bundles',
             params: bundle_params.to_json,
             headers: {
               'Authorization' => token,
               'Content-Type' => 'application/json'
             }

        expect(response).to have_http_status(:created)

        json_response = JSON.parse(response.body)
        bundle_data = json_response['data']['attributes']

        expect(bundle_data['name']).to eq('Piano Fundamentals Package')
        expect(bundle_data['credits']).to eq(5)
        expect(bundle_data['price']).to eq("150.0")
        expect(bundle_data['credits_display']).to eq('5 credits')
        expect(bundle_data['instruments']).to be_nil
        expect(bundle_data['price_per_credit']).to eq("30.0")
        expect(bundle_data['total_estimated_hours']).to eq(5.0)
        expect(bundle_data['estimated_hours_per_credit']).to eq(1.0)
      end

      it 'creates a new bundle with instruments' do
        teacher_user
        teacher_profile

        post '/api/v1/auth/login', params: {
          email: 'teacher@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        bundle_params = {
          bundle: {
            name: 'Multi-Instrument Package',
            description: 'Learn piano and guitar together',
            price: 250.0,
            credits: 8,
            duration_value: 8,
            duration_unit: 'hours',
            instruments: [ 'Piano', 'Guitar', 'Voice' ] # Using display names like frontend would send
          }
        }

        post '/api/v1/teachers/bundles',
             params: bundle_params.to_json,
             headers: {
               'Authorization' => token,
               'Content-Type' => 'application/json'
             }

        expect(response).to have_http_status(:created)

        json_response = JSON.parse(response.body)
        bundle_data = json_response['data']['attributes']

        expect(bundle_data['name']).to eq('Multi-Instrument Package')
        expect(bundle_data['instruments']).to eq([ 'piano', 'guitar', 'voice' ]) # Controller converts to internal keys
        expect(bundle_data['instruments_list']).to eq([ 'piano', 'guitar', 'voice' ])
        expect(bundle_data['instruments_display']).to eq('Piano, Guitar, Voice') # Display names for UI
        expect(bundle_data['instruments_display_names']).to eq([ 'Piano', 'Guitar', 'Voice' ]) # Array of display names
        expect(bundle_data['has_instruments']).to eq(true)
      end
    end

    context 'with invalid bundle data (missing credits)' do
      it 'returns validation errors' do
        teacher_user
        teacher_profile

        post '/api/v1/auth/login', params: {
          email: 'teacher@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        bundle_params = {
          bundle: {
            name: 'Piano Package',
            description: 'Piano lessons',
            price: 150.0,
            credits: 0, # Invalid credits (should be greater than 0)
            duration_value: 5,
            duration_unit: 'hours'
          }
        }

        post '/api/v1/teachers/bundles',
             params: bundle_params.to_json,
             headers: {
               'Authorization' => token,
               'Content-Type' => 'application/json'
             }

        expect(response).to have_http_status(:unprocessable_entity)

        json_response = JSON.parse(response.body)
        expect(json_response['error']).to eq('Failed to create bundle')
        expect(json_response['errors']).to include("Credits must be greater than 0")
      end
    end
  end

  describe 'PUT /api/v1/teachers/bundles/:id' do
    let!(:bundle) { create(:bundle, profile: teacher_profile, credits: 5, price: 100.0) }

    it 'updates the bundle credits and recalculates price per credit' do
      teacher_user
      teacher_profile

      post '/api/v1/auth/login', params: {
        email: 'teacher@example.com',
        password: 'password123'
      }
      expect(response).to have_http_status(:ok)
      token = response.headers['Authorization']

      update_params = {
        bundle: {
          credits: 10,
          price: 150.0
        }
      }

      put "/api/v1/teachers/bundles/#{bundle.id}",
          params: update_params.to_json,
          headers: {
            'Authorization' => token,
            'Content-Type' => 'application/json'
          }

      expect(response).to have_http_status(:ok)

      json_response = JSON.parse(response.body)
      bundle_data = json_response['data']['attributes']

      expect(bundle_data['credits']).to eq(10)
      expect(bundle_data['price']).to eq("150.0")
      expect(bundle_data['price_per_credit']).to eq("15.0")
    end
  end
end

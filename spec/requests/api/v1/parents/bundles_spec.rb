require 'rails_helper'

RSpec.describe 'Api::V1::Parents::Bundles', type: :request do
  let(:teacher_user) { create(:user, email: 'teacher@example.com', password: 'password123') }
  let(:teacher_profile) { create(:profile, :teacher, user: teacher_user) }
  let(:parent_user) { create(:user, email: 'parent@example.com', password: 'password123') }
  let(:parent_profile) { create(:profile, :parent, user: parent_user) }

  describe 'GET /api/v1/parents/bundles' do
    context 'with valid parent authentication' do
      let!(:bundle1) { create(:bundle, profile: teacher_profile, name: 'Piano Package', credits: 5, price: 100.0) }
      let!(:bundle2) { create(:bundle, profile: teacher_profile, name: 'Guitar Package', credits: 10, price: 200.0) }

      it 'returns all available bundles for purchase' do
        parent_user
        parent_profile

        # Login as parent to get JWT token
        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        get '/api/v1/parents/bundles', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].length).to eq(2)

        # Check that credits information is included
        bundle_data = json_response['data'].first
        expect(bundle_data['attributes']).to include('credits')
        expect(bundle_data['attributes']).to include('credits_display')
        expect(bundle_data['attributes']).to include('price_per_credit')
        expect(bundle_data['attributes']).to include('teacher_name')
      end
    end

    context 'with filtering by teacher name' do
      let(:other_teacher_user) { create(:user, email: 'other.teacher@example.com', password: 'password123') }
      let(:other_teacher_profile) { create(:profile, :teacher, user: other_teacher_user, first_name: 'Maria', last_name: 'Garcia') }
      let!(:bundle1) { create(:bundle, profile: teacher_profile, name: 'Piano Package', credits: 5) }
      let!(:bundle2) { create(:bundle, profile: other_teacher_profile, name: 'Guitar Package', credits: 10) }

      it 'returns only bundles from specified teacher by name' do
        parent_user
        parent_profile

        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Filter by teacher's first name
        get "/api/v1/parents/bundles?teacher_name=#{teacher_profile.first_name}", headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['data'].length).to eq(1)
        expect(json_response['data'].first['attributes']['name']).to eq('Piano Package')
      end

      it 'returns bundles matching partial teacher name' do
        parent_user
        parent_profile

        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        # Filter by partial last name
        get "/api/v1/parents/bundles?teacher_name=Garcia", headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response['data'].length).to eq(1)
        expect(json_response['data'].first['attributes']['name']).to eq('Guitar Package')
      end
    end

    context 'with search filtering' do
      let!(:piano_bundle) { create(:bundle, profile: teacher_profile, name: 'Piano Fundamentals', description: 'Learn basic piano skills and music theory') }
      let!(:guitar_bundle) { create(:bundle, profile: teacher_profile, name: 'Rock Guitar Mastery', description: 'Master rock guitar techniques and solos') }
      let!(:vocal_bundle) { create(:bundle, profile: teacher_profile, name: 'Voice Training', description: 'Improve your singing voice with professional techniques') }

      it 'returns bundles matching title search' do
        parent_user
        parent_profile

        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        get '/api/v1/parents/bundles?search=piano', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        bundle_names = json_response['data'].map { |b| b['attributes']['name'] }
        expect(bundle_names).to include('Piano Fundamentals')
        expect(bundle_names).not_to include('Rock Guitar Mastery', 'Voice Training')
      end

      it 'returns bundles matching description search' do
        parent_user
        parent_profile

        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        get '/api/v1/parents/bundles?search=techniques', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        bundle_names = json_response['data'].map { |b| b['attributes']['name'] }
        expect(bundle_names).to include('Rock Guitar Mastery', 'Voice Training')
        expect(bundle_names).not_to include('Piano Fundamentals')
      end

      it 'returns bundles with case-insensitive search' do
        parent_user
        parent_profile

        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        get '/api/v1/parents/bundles?search=GUITAR', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        bundle_names = json_response['data'].map { |b| b['attributes']['name'] }
        expect(bundle_names).to include('Rock Guitar Mastery')
      end
    end

    context 'with filtering by instruments' do
      let!(:piano_bundle) { create(:bundle, :piano_lessons, profile: teacher_profile, name: 'Piano Fundamentals') }
      let!(:guitar_bundle) { create(:bundle, :guitar_lessons, profile: teacher_profile, name: 'Guitar Basics') }
      let!(:vocal_bundle) { create(:bundle, :vocal_coaching, profile: teacher_profile, name: 'Vocal Training') }
      let!(:multi_bundle) { create(:bundle, :multi_instrument, profile: teacher_profile, name: 'Multi Lessons') }

      it 'returns bundles filtered by single instrument' do
        parent_user
        parent_profile

        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        get '/api/v1/parents/bundles?instruments[]=piano', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        # Should find piano_bundle and multi_bundle (if it includes piano)
        bundle_names = json_response['data'].map { |b| b['attributes']['name'] }
        expect(bundle_names).to include('Piano Fundamentals')
      end

      it 'returns bundles filtered by multiple instruments' do
        parent_user
        parent_profile

        post '/api/v1/auth/login', params: {
          email: 'parent@example.com',
          password: 'password123'
        }
        expect(response).to have_http_status(:ok)
        token = response.headers['Authorization']

        get '/api/v1/parents/bundles?instruments[]=piano&instruments[]=guitar', headers: { 'Authorization' => token }

        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        bundle_names = json_response['data'].map { |b| b['attributes']['name'] }
        expect(bundle_names).to include('Piano Fundamentals', 'Guitar Basics')
        expect(bundle_names).not_to include('Vocal Training')
      end
    end
  end

  describe 'GET /api/v1/parents/bundles/:id' do
    let!(:bundle) { create(:bundle, profile: teacher_profile, name: 'Piano Package', credits: 5, price: 100.0) }

    it 'returns specific bundle details' do
      parent_user
      parent_profile

      post '/api/v1/auth/login', params: {
        email: 'parent@example.com',
        password: 'password123'
      }
      expect(response).to have_http_status(:ok)
      token = response.headers['Authorization']

      get "/api/v1/parents/bundles/#{bundle.id}", headers: { 'Authorization' => token }

      expect(response).to have_http_status(:ok)

      json_response = JSON.parse(response.body)
      bundle_data = json_response['data']['attributes']

      expect(bundle_data['name']).to eq('Piano Package')
      expect(bundle_data['credits']).to eq(5)
      expect(bundle_data['price']).to eq("100.0")
      expect(bundle_data['price_per_credit']).to eq("20.0")
    end
  end

  describe 'POST /api/v1/parents/bundles/:id/purchase' do
    let!(:bundle) { create(:bundle, profile: teacher_profile, name: 'Piano Package', credits: 5, price: 100.0) }

    it 'successfully purchases a bundle' do
      parent_user
      parent_profile

      post '/api/v1/auth/login', params: {
        email: 'parent@example.com',
        password: 'password123'
      }
      expect(response).to have_http_status(:ok)
      token = response.headers['Authorization']

      post "/api/v1/parents/bundles/#{bundle.id}/purchase", headers: { 'Authorization' => token }

      expect(response).to have_http_status(:created)

      json_response = JSON.parse(response.body)
      expect(json_response['message']).to eq('Bundle purchase successful')
      expect(json_response['bundle_purchase']['data']['attributes']['bundle_name']).to eq('Piano Package')
      expect(json_response['bundle_purchase']['data']['attributes']['credits_received']).to eq(5)
      expect(json_response['bundle_purchase']['data']['attributes']['status']).to eq('completed')
      expect(json_response['credits_added']).to eq(5)
      expect(json_response['total_amount']).to include('100.0')
    end

    it 'returns error for non-existent bundle' do
      parent_user
      parent_profile

      post '/api/v1/auth/login', params: {
        email: 'parent@example.com',
        password: 'password123'
      }
      expect(response).to have_http_status(:ok)
      token = response.headers['Authorization']

      post "/api/v1/parents/bundles/#{SecureRandom.uuid}/purchase", headers: { 'Authorization' => token }

      expect(response).to have_http_status(:not_found)

      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq('Bundle not found')
    end
  end
end

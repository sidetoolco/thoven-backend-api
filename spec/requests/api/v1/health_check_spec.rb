require 'rails_helper'

RSpec.describe "Api::V1::HealthChecks", type: :request do
  describe "GET /api/v1/health_check" do
    it "returns healthy status" do
      get "/api/v1/health_check"

      expect(response).to have_http_status(:success)
      expect(response.content_type).to eq("application/json; charset=utf-8")

      json_response = JSON.parse(response.body)
      expect(json_response["status"]).to eq("healthy")
      expect(json_response["version"]).to eq("1.0.0")
      expect(json_response["environment"]).to eq("test")
      expect(json_response["timestamp"]).to be_present
    end
  end
end

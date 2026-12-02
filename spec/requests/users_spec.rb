require "rails_helper"

RSpec.describe "Users API", type: :request do
  let(:read_token) { "test-read-token" }
  let(:write_token) { "test-write-token" }

  let(:read_headers) do
    { "Authorization" => "Bearer #{read_token}" }
  end

  let(:write_headers) do
    { "Authorization" => "Bearer #{write_token}" }
  end

  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("API_READ_TOKEN").and_return(read_token)
    allow(ENV).to receive(:[]).with("API_WRITE_TOKEN").and_return(write_token)
  end

  describe "GET /users" do
    it "returns all users" do
      user = User.create!(
        first_name: "John",
        last_name: "Doe",
        date_of_birth: Date.new(2000, 1, 1)
      )

      get "/users", headers: read_headers

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq([
        {
          "id" => user.id,
          "first_name" => "John",
          "last_name" => "Doe",
          "date_of_birth" => "2000-01-01"
        }
      ])
    end

    it "allows access with a write token" do
      get "/users", headers: write_headers

      expect(response).to have_http_status(:ok)
    end

    it "prevents caching of user data" do
      get "/users", headers: read_headers

      expect(response).to have_http_status(:ok)
      expect(response.headers["Cache-Control"]).to include("no-store")
    end

    it "returns unauthorized without a valid bearer token" do
      get "/users", headers: { "Authorization" => "Bearer invalid-token" }

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq("errors" => [ "Unauthorized" ])
    end

    it "returns unauthorized when the token is missing" do
      get "/users"

      expect(response).to have_http_status(:unauthorized)
      expect(response.headers["WWW-Authenticate"]).to eq("Bearer")
      expect(response.parsed_body).to eq("errors" => [ "Unauthorized" ])
    end
  end

  describe "POST /users" do
    let(:valid_attributes) do
      {
        user: {
          first_name: "John",
          last_name: "Doe",
          date_of_birth: "2000-01-01"
        }
      }
    end

    it "creates a user with a write token" do
      expect {
        post "/users", params: valid_attributes, headers: write_headers, as: :json
      }.to change(User, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to include(
        "first_name" => "John",
        "last_name" => "Doe",
        "date_of_birth" => "2000-01-01"
      )
    end

    it "returns forbidden for a read-only token" do
      expect {
        post "/users", params: valid_attributes, headers: read_headers, as: :json
      }.not_to change(User, :count)

      expect(response).to have_http_status(:forbidden)
      expect(response.parsed_body).to eq("errors" => [ "Forbidden" ])
    end

    it "returns unauthorized without a bearer token" do
      expect {
        post "/users", params: valid_attributes, as: :json
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq("errors" => [ "Unauthorized" ])
    end

    it "rejects invalid attributes" do
      expect {
        post "/users",
          params: { user: { first_name: "", last_name: "", date_of_birth: "" } },
          headers: write_headers,
          as: :json
      }.not_to change(User, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body["errors"]).to include(
        "First name can't be blank",
        "Last name can't be blank",
        "Date of birth can't be blank"
      )
    end

    it "rejects malformed user parameters" do
      post "/users",
        params: { user: "hello" },
        headers: write_headers,
        as: :json

      expect(response).to have_http_status(:bad_request)
      expect(response.parsed_body).to eq(
        "errors" => [ "Invalid or missing user parameters" ]
      )
    end
  end

  describe "PATCH /users/:id" do
    let!(:user) do
      User.create!(
        first_name: "John",
        last_name: "Doe",
        date_of_birth: Date.new(2000, 1, 1)
      )
    end

    it "updates a user with a write token" do
      patch "/users/#{user.id}",
        params: { user: { first_name: "Jane" } },
        headers: write_headers,
        as: :json

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include(
        "id" => user.id,
        "first_name" => "Jane",
        "last_name" => "Doe",
        "date_of_birth" => "2000-01-01"
      )

      expect(user.reload).to have_attributes(
        first_name: "Jane",
        last_name: "Doe",
        date_of_birth: Date.new(2000, 1, 1)
      )
    end

    it "returns forbidden for a read-only token" do
      patch "/users/#{user.id}",
        params: { user: { first_name: "Jane" } },
        headers: read_headers,
        as: :json

      expect(response).to have_http_status(:forbidden)
      expect(response.parsed_body).to eq("errors" => [ "Forbidden" ])
      expect(user.reload.first_name).to eq("John")
    end

    it "returns unauthorized without a bearer token" do
      patch "/users/#{user.id}",
        params: { user: { first_name: "Jane" } },
        as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq("errors" => [ "Unauthorized" ])
      expect(user.reload.first_name).to eq("John")
    end

    it "rejects invalid attributes" do
      patch "/users/#{user.id}",
        params: { user: { first_name: "", last_name: "", date_of_birth: "" } },
        headers: write_headers,
        as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body["errors"]).to include(
        "First name can't be blank",
        "Last name can't be blank",
        "Date of birth can't be blank"
      )
      expect(user.reload).to have_attributes(
        first_name: "John",
        last_name: "Doe",
        date_of_birth: Date.new(2000, 1, 1)
      )
    end

    it "returns 404 when the user does not exist" do
      patch "/users/#{User.maximum(:id) + 1}",
        params: { user: { first_name: "Jane" } },
        headers: write_headers,
        as: :json

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body).to eq("errors" => [ "User not found" ])
    end
  end
end

class ApplicationController < ActionController::API
  before_action :no_store
  before_action :authenticate

  private

  def authenticate
    header = request.headers["Authorization"]
    scheme, token, extra = header.to_s.split(" ")

    unless scheme&.casecmp?("Bearer") && token.present? && extra.nil?
      unauthorized
      return
    end

    if valid_token?(token, ENV["API_WRITE_TOKEN"])
      @access_level = :write
    elsif valid_token?(token, ENV["API_READ_TOKEN"])
      @access_level = :read
    else
      unauthorized
    end
  end

  def valid_token?(token, expected_token)
    return false if token.blank? || expected_token.blank?

    ActiveSupport::SecurityUtils.secure_compare(token, expected_token)
  end

  def require_write_access
    unless @access_level == :write
      render json: { errors: [ "Forbidden" ] }, status: :forbidden
    end
  end

  def unauthorized
    response.headers["WWW-Authenticate"] = "Bearer"
    render json: { errors: [ "Unauthorized" ] }, status: :unauthorized
  end
end

class UsersController < ApplicationController
  before_action :require_write_access, only: [ :create, :update ]

  rescue_from ActiveRecord::RecordNotFound, with: :user_not_found
  rescue_from ActionController::ParameterMissing, with: :invalid_parameters

  def index
    users = User.all
    render json: serialize_users(users), status: :ok
  end

  def create
    user = User.new(user_params)
    if user.save
      render json: serialize_users(user), status: :created
    else
      render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    user = User.find(params[:id])

    if user.update(user_params)
      render json: serialize_users(user), status: :ok
    else
      render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.expect(user: [ :first_name, :last_name, :date_of_birth ])
  end

  def user_not_found
    render json: { errors: [ "User not found" ] }, status: :not_found
  end

  def serialize_users(resource)
    resource.as_json(only: [ :id, :first_name, :last_name, :date_of_birth ])
  end

  def invalid_parameters
    render json: { errors: [ "Invalid or missing user parameters" ] },
      status: :bad_request
  end
end

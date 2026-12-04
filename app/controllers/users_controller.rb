class UsersController < ApplicationController
  before_action :set_user, only: %i[show edit update destroy]

  def index
    authorize User
    @users = policy_scope(User).order(:email).page(params[:page]).per(20)
  end

  def show
    authorize @user
  end

  def new
    @user = current_user.organization.users.build
    authorize @user
  end

  def create
    @user = current_user.organization.users.build(user_params)
    authorize @user
    User.transaction do
      @user.save!
      audit!("user.create", @user, { "role" => @user.role })
    end
    redirect_to @user, notice: "User created."
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  def edit
    authorize @user
  end

  def update
    authorize @user
    if @user.update(user_params)
      redirect_to @user, notice: "User updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @user
    @user.destroy!
    redirect_to users_path, notice: "User deleted."
  end

  private

  def set_user
    @user = current_user.organization.users.find(params[:id])
  end

  def user_params
    permitted = [ :email, :password, :password_confirmation ]
    permitted << :role if current_user.admin?
    assigned = params.require(:user).permit(permitted)
    assigned.delete(:role) unless current_user.admin?
    if assigned[:password].blank?
      assigned.delete(:password)
      assigned.delete(:password_confirmation)
    end
    assigned
  end
end

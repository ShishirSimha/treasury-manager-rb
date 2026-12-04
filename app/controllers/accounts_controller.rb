class AccountsController < ApplicationController
  before_action :set_account, only: %i[show edit update destroy deactivate adjust_balance]

  def index
    authorize Account
    @accounts = policy_scope(Account).order(:name)
  end

  def show
    authorize @account
    @transactions = @account.transactions.ordered.page(params[:page]).per(10)
    @pending_task = @account.pending_task
  end

  def new
    @account = current_user.organization.accounts.build(created_by: current_user)
    authorize @account
  end

  def create
    @account = current_user.organization.accounts.build(account_params)
    @account.created_by = current_user
    authorize @account

    Account.transaction do
      @account.save!
      @account.tasks.create!(maker: current_user, action: "CREATE")
      audit!("account.create", @account, { "name" => @account.name })
    end
    redirect_to @account, notice: "Account submitted for review."
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  def edit
    authorize @account
  end

  def update
    authorize @account
    if @account.update(account_update_params)
      redirect_to @account, notice: "Account updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @account
    @account.destroy!
    redirect_to accounts_path, notice: "Account deleted."
  end

  def deactivate
    authorize @account
    Account.transaction do
      @account.request_deactivation!(by: current_user)
      audit!("account.deactivate_requested", @account)
    end
    redirect_to @account, notice: "Deactivation submitted for review."
  rescue ArgumentError => e
    redirect_to @account, alert: e.message
  end

  def adjust_balance
    authorize @account
    result = Transactions::Adjuster.new(
      account: @account,
      maker: current_user,
      target_balance: params[:target_balance],
      description: params[:description]
    ).call

    if result.persisted?
      redirect_to @account, notice: "Balance adjustment submitted for review."
    else
      redirect_to @account, alert: result.errors.full_messages.to_sentence
    end
  rescue ArgumentError => e
    redirect_to @account, alert: e.message
  end

  private

  def set_account
    @account = current_user.organization.accounts.find(params[:id])
  end

  def account_params
    params.require(:account).permit(:name, :account_type, :opening_balance, :currency)
  end

  def account_update_params
    params.require(:account).permit(:name, :account_type)
  end
end

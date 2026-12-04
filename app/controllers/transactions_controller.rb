class TransactionsController < ApplicationController
  before_action :set_account, only: %i[index show new create edit update]
  before_action :set_nested_transaction, only: %i[show edit update]
  before_action :set_void_transaction, only: :void

  def index
    @transaction = @account.transactions.build
    authorize @transaction
    @transactions = filtered_transactions.ordered.page(params[:page]).per(20)
  end

  def show
    authorize @transaction
  end

  def new
    @transaction = @account.transactions.build
    authorize @transaction
  end

  def create
    @transaction = @account.transactions.build
    authorize @transaction

    @transaction = Transactions::Creator.new(
      account: @account,
      maker: current_user,
      attributes: create_attributes
    ).call

    if @transaction.persisted?
      redirect_to account_transaction_path(@account, @transaction), notice: "Transaction submitted for review."
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    @transaction ||= @account.transactions.build(create_attributes)
    @transaction.errors.add(:reference_id, "has already been taken")
    render :new, status: :conflict
  end

  def edit
    authorize @transaction
  end

  def update
    authorize @transaction
    if @transaction.update(transaction_update_params)
      redirect_to account_transaction_path(@account, @transaction), notice: "Transaction updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def void
    authorize @transaction, :void?
    Transaction.transaction do
      Transactions::Voider.new(@transaction).call
      audit!("transaction.void", @transaction, { "reference_id" => @transaction.reference_id })
    end
    redirect_to account_transaction_path(@transaction.account, @transaction), notice: "Transaction voided."
  end

  private

  def set_account
    @account = current_user.organization.accounts.find(params[:account_id])
  end

  def set_nested_transaction
    @transaction = @account.transactions.find(params[:id])
  end

  def set_void_transaction
    @transaction = Transaction.joins(:account).where(accounts: { organization_id: current_user.organization_id }).find(params[:id])
  end

  def filtered_transactions
    txns = @account.transactions
    txns = txns.where("transaction_date >= ?", params[:date_from]) if params[:date_from].present?
    txns = txns.where("transaction_date <= ?", params[:date_to]) if params[:date_to].present?
    txns = txns.where(transaction_type: params[:transaction_type]) if params[:transaction_type].present?
    txns = txns.where(category: params[:category]) if params[:category].present?
    txns = txns.where(status: params[:status]) if params[:status].present?
    txns
  end

  def create_attributes
    amount = BigDecimal(params[:amount].presence || "0")
    debit_entry = params[:entry_type] != "credit"
    {
      transaction_date: transaction_create_params[:transaction_date],
      description: transaction_create_params[:description],
      category: transaction_create_params[:category],
      reference_id: transaction_create_params[:reference_id],
      currency: @account.currency,
      transaction_type: debit_entry ? "INFLOW" : "OUTFLOW",
      debit: debit_entry ? amount : 0,
      credit: debit_entry ? 0 : amount
    }
  end

  def transaction_create_params
    params.require(:transaction).permit(:transaction_date, :description, :category, :reference_id)
  end

  def transaction_update_params
    params.require(:transaction).permit(:description, :category)
  end
end

class PaymentsController < ApplicationController
  before_action :set_payment, only: %i[show edit update]
  before_action :load_form_collections, only: %i[new create]

  def index
    authorize Payment
    @payments = policy_scope(Payment).includes(:account, :counterparty).order(payment_date: :desc, id: :desc).page(params[:page]).per(20)
  end

  def show
    authorize @payment
    @pending_task = @payment.pending_task
  end

  def new
    @payment = current_user.organization.payments.build(created_by: current_user, payment_date: Date.current, currency: "INR")
    authorize @payment
    @payment.account_id = params[:account_id] if @accounts.exists?(id: params[:account_id])
  end

  def create
    @payment = current_user.organization.payments.build(created_by: current_user)
    assign_payment(@payment)
    authorize @payment

    Payment.transaction do
      @payment.save!
      @payment.tasks.create!(maker: current_user, action: "PAY")
      audit!("payment.create", @payment, { "amount" => @payment.amount.to_s("F"), "reference" => @payment.reference })
    end
    redirect_to @payment, notice: "Payment submitted for review."
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  def edit
    authorize @payment
  end

  def update
    authorize @payment
    if @payment.update(payment_update_params)
      redirect_to @payment, notice: "Payment updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_payment
    @payment = current_user.organization.payments.find(params[:id])
  end

  def load_form_collections
    @accounts = current_user.organization.accounts.where(status: "APPROVED").order(:name)
    @counterparties = current_user.organization.counterparties.where(status: "APPROVED").order(:name)
  end

  def assign_payment(payment)
    safe = payment_params
    payment.account = current_user.organization.accounts.find_by(id: safe[:account_id])
    payment.counterparty = current_user.organization.counterparties.find_by(id: safe[:counterparty_id])
    payment.amount = safe[:amount]
    payment.payment_date = safe[:payment_date]
    payment.description = safe[:description]
    payment.reference = safe[:reference]
    payment.currency = payment.account&.currency || "INR"
  end

  def payment_params
    params.require(:payment).permit(:account_id, :counterparty_id, :amount, :payment_date, :description, :reference)
  end

  def payment_update_params
    params.require(:payment).permit(:description)
  end
end

class CounterpartiesController < ApplicationController
  before_action :set_counterparty, only: %i[show edit update]

  def index
    authorize Counterparty
    @counterparties = policy_scope(Counterparty).order(:name).page(params[:page]).per(20)
  end

  def show
    authorize @counterparty
    @pending_task = @counterparty.pending_task
  end

  def new
    @counterparty = current_user.organization.counterparties.build(created_by: current_user)
    authorize @counterparty
  end

  def create
    @counterparty = current_user.organization.counterparties.build(counterparty_params)
    @counterparty.created_by = current_user
    authorize @counterparty

    Counterparty.transaction do
      @counterparty.save!
      @counterparty.tasks.create!(maker: current_user, action: "CREATE")
      audit!("counterparty.create", @counterparty, { "name" => @counterparty.name })
    end
    redirect_to @counterparty, notice: "Counterparty submitted for review."
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  def edit
    authorize @counterparty
  end

  def update
    authorize @counterparty
    bank = params.require(:counterparty).permit(:bank_name, :account_number, :ifsc, :currency)
    profile = params.require(:counterparty).permit(:name, :kind)
    changed_bank = @counterparty.bank_change?(bank)

    if @counterparty.apply_edit!(by: current_user, profile: profile, bank: bank)
      notice = if changed_bank && @counterparty.bank_details_locked?
        "Bank change submitted for review."
      else
        "Counterparty updated."
      end
      redirect_to @counterparty, notice: notice
    else
      render :edit, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordInvalid
    render :edit, status: :unprocessable_entity
  end

  private

  def set_counterparty
    @counterparty = current_user.organization.counterparties.find(params[:id])
  end

  def counterparty_params
    params.require(:counterparty).permit(:name, :kind, :bank_name, :account_number, :ifsc, :currency)
  end
end

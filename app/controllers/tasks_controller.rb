class TasksController < ApplicationController
  before_action :set_task, only: %i[show approve reject]

  def index
    authorize Task
    @tasks = policy_scope(Task).includes(:maker, :checker, :taskable).order(created_at: :desc).page(params[:page]).per(20)
  end

  def show
    authorize @task
  end

  def approve
    authorize @task, :review?
    @task.approve!(by: current_user)
    redirect_to @task, notice: "Task approved."
  end

  def reject
    authorize @task, :review?
    comment = params.dig(:task, :comment)
    if comment.blank?
      redirect_back_or_to @task, alert: "Comment is required to reject a task."
      return
    end

    @task.reject!(by: current_user, comment: comment)
    redirect_to @task, notice: "Task rejected."
  end

  private

  def set_task
    @task = policy_scope(Task).find(params[:id])
  end
end

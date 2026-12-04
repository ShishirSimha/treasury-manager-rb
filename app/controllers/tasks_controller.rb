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
    Task.transaction do
      @task.approve!(by: current_user)
      audit!("task.approve", @task, task_changeset)
    end
    redirect_to @task, notice: "Task approved."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to @task, alert: e.record.errors.full_messages.to_sentence.presence || "Approval failed."
  end

  def reject
    authorize @task, :review?
    comment = params.dig(:task, :comment)
    if comment.blank?
      redirect_back_or_to @task, alert: "Comment is required to reject a task."
      return
    end

    Task.transaction do
      @task.reject!(by: current_user, comment: comment)
      audit!("task.reject", @task, task_changeset.merge("comment" => comment))
    end
    redirect_to @task, notice: "Task rejected."
  end

  private

  def set_task
    @task = policy_scope(Task).find(params[:id])
  end

  def task_changeset
    {
      "task_action" => @task.action,
      "taskable_type" => @task.taskable_type,
      "taskable_id" => @task.taskable_id
    }
  end
end

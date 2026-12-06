# frozen_string_literal: true

class AssistantController < ApplicationController
  before_action :require_authentication

  HISTORY_LIMIT = 10

  def show
    @messages = current_user.assistant_messages.chronological
    @configured = assistant.configured?
    @active_model = assistant.active_model
  end

  def create
    prompt = params[:prompt].to_s.strip
    if prompt.blank?
      return respond_with_error("Please enter a question.", status: :unprocessable_entity)
    end

    history = current_user.assistant_messages.chronological.last(HISTORY_LIMIT).map do |msg|
      { role: msg.role, content: msg.content }
    end

    @user_message = current_user.assistant_messages.create!(role: "user", content: prompt)
    reply_text = assistant.ask(prompt, history:)
    @assistant_message = current_user.assistant_messages.create!(role: "assistant", content: reply_text)

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to assistant_path }
      format.json { render json: { reply: reply_text, model: assistant.active_model }, status: :ok }
    end
  rescue OnibusPulse::Assistant::ConfigurationError => e
    respond_with_error(e.message, status: :service_unavailable)
  rescue StandardError => e
    Rails.logger.error("AssistantController error: #{e.class}: #{e.message}")
    respond_with_error("The AI assistant could not answer right now: #{e.message}", status: :bad_gateway)
  end

  def destroy
    current_user.assistant_messages.delete_all
    redirect_to assistant_path, notice: "Started a fresh conversation."
  end

  private

  def assistant
    @assistant ||= OnibusPulse::Assistant.new(transit_service:, user: current_user)
  end

  def respond_with_error(message, status:)
    respond_to do |format|
      format.html { redirect_to assistant_path, alert: message }
      format.turbo_stream { redirect_to assistant_path, alert: message }
      format.json { render json: { error: message }, status: status }
    end
  end
end

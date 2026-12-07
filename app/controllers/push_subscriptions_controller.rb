# frozen_string_literal: true

class PushSubscriptionsController < ApplicationController
  before_action :require_authentication

  def create
    subscription = PushSubscription.find_or_initialize_by(endpoint: subscription_params[:endpoint])
    subscription.assign_attributes(
      user: current_user,
      p256dh_key: subscription_params[:p256dh_key],
      auth_key: subscription_params[:auth_key],
      user_agent: request.user_agent&.truncate(255)
    )

    if subscription.save
      render json: { status: "subscribed", id: subscription.id }, status: :created
    else
      render json: { errors: subscription.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    subscription = current_user.push_subscriptions.find_by(endpoint: params[:endpoint])
    subscription&.destroy
    head :no_content
  end

  def test_notification
    notifier = OnibusPulse::WebPushNotifier.new
    unless notifier.configured?
      return render json: { error: "As chaves VAPID não estão configuradas no servidor." }, status: :service_unavailable
    end

    delivered = notifier.broadcast(
      title: "Onibus Pulse",
      body: "As notificações push estão ativas para #{current_user.display_name}! Você será avisado quando seus ônibus fixados estiverem chegando.",
      path: root_path,
      subscriptions: current_user.push_subscriptions
    )

    render json: { delivered: delivered }, status: :ok
  end

  private

  def subscription_params
    params.require(:push_subscription).permit(:endpoint, :p256dh_key, :auth_key)
  end
end

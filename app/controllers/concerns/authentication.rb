# frozen_string_literal: true

module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :resume_session
    helper_method :authenticated?, :current_user
  end

  private

  def authenticated?
    Current.user.present?
  end

  def current_user
    Current.user
  end

  def require_authentication
    return if authenticated?

    respond_to do |format|
      format.html do
        session[:return_to_after_authenticating] = request.fullpath if request.get? || request.head?
        redirect_to new_session_path, alert: "Entre na sua conta para continuar."
      end
      format.turbo_stream do
        redirect_to new_session_path, alert: "Entre na sua conta para continuar."
      end
      format.json do
        render json: { error: "Authentication required" }, status: :unauthorized
      end
    end
  end

  def resume_session
    Current.session ||= find_session_by_cookie
  end

  def find_session_by_cookie
    return unless cookies.signed[:session_id]

    Session.find_by(id: cookies.signed[:session_id])
  end

  def after_authentication_url
    session.delete(:return_to_after_authenticating) || root_path
  end

  def start_new_session_for(user)
    user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |new_session|
      Current.session = new_session
      cookies.signed.permanent[:session_id] = {
        value: new_session.id,
        httponly: true,
        same_site: :lax
      }
    end
  end

  def terminate_session
    Current.session&.destroy
    Current.session = nil
    cookies.delete(:session_id)
  end
end

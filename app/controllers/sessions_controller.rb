# frozen_string_literal: true

class SessionsController < ApplicationController
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "Muitas tentativas de login. Tente novamente mais tarde." }

  def new
    redirect_to root_path if authenticated?
  end

  def create
    user = User.authenticate_by(email_address: params[:email_address], password: params[:password])

    if user
      start_new_session_for(user)
      redirect_to after_authentication_url, notice: "Bem-vindo de volta, #{user.display_name}!"
    else
      redirect_to new_session_path, alert: "E-mail ou senha inválidos."
    end
  end

  def destroy
    terminate_session
    redirect_to root_path, notice: "Você saiu da sua conta."
  end
end

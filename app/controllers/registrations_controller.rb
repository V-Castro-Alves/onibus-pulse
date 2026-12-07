# frozen_string_literal: true

class RegistrationsController < ApplicationController
  def new
    return redirect_to root_path if authenticated?

    @user = User.new
  end

  def create
    @user = User.new(registration_params)

    if @user.save
      start_new_session_for(@user)
      redirect_to after_authentication_url, notice: "Conta criada! Seus trajetos fixados agora sincronizam entre dispositivos."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def registration_params
    params.require(:user).permit(:name, :email_address, :password, :password_confirmation)
  end
end

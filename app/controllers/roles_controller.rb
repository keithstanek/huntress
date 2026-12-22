class RolesController < ApplicationController
  def update
    session[:role] = params[:role] if ROLES.include?(params[:role])
    redirect_back_or_to root_path, status: :see_other
  end
end

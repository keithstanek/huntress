class AuditLogsController < ApplicationController
  PER_PAGE = 60

  def index
    @page = [ params[:page].to_i, 1 ].max
    entries = AuditLog.includes(:tenant, investigation: :signal).order(created_at: :desc, id: :desc)
                      .offset((@page - 1) * PER_PAGE).limit(PER_PAGE + 1).to_a
    @entries = entries.first(PER_PAGE)
    @more = entries.size > PER_PAGE
  end
end

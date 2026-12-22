class QualityController < ApplicationController
  def show
    @runs = EvalRun.order(created_at: :desc).limit(10).to_a
    @run = @runs.find { |run| run.id == params[:run].to_i } || @runs.first
  end
end

class IncidentsController < ApplicationController
  before_action :set_sort_order, only: :index

  def index
    @incidents = Incident.ordered
    @incidents = @incidents.reverse_order if params[:dir] == "desc"
  end

  def alphabetical
    @incidents = Incident.ordered
    @incidents = @incidents.reverse_order if params[:dir] == "desc"
  end

  def show
    @incident = Incident.find(params[:id])
  end

  def new
    @incident = Incident.new
  end

  def create
    @incident = Incident.new(incident_params)

    if @incident.save
      redirect_to incidents_path, notice: "Incident declared."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def set_sort_order
    @sort_dir = params[:dir] == "desc" ? "desc" : "asc"
  end

  def incident_params
    params.require(:incident).permit(:title, :description, :severity, :creator, :status)
  end
end

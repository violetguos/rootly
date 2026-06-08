class IncidentsController < ApplicationController
  SORTABLE_COLUMNS = %w[title severity created_at].freeze

  def index
    @incidents = Incident.order(sort_column => sort_direction)
    @incidents = @incidents.test_env if params[:environment] == "test"
    @incidents = @incidents.production if params[:environment] == "production"
    @incidents = @incidents.public_send(params[:filter_status]) if params[:filter_status].in?(%w[declared acknowledged resolved])
    @daily_active_count = Incident.daily_active_count
    @active_count = Incident.active.production.count
    @avg_resolution_time = Incident.average_resolution_time
  end

  def alphabetical
    redirect_to incidents_path(sort: "title", dir: params[:dir])
  end

  def show
    @incident = Incident.find(params[:id])
    @incident_edits = @incident.incident_edits.order(:created_at)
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

  def sort_column
    SORTABLE_COLUMNS.include?(params[:sort]) ? params[:sort] : "title"
  end

  def sort_direction
    params[:dir] == "desc" ? "desc" : "asc"
  end

  def incident_params
    params.require(:incident).permit(:title, :description, :severity, :creator, :status)
  end
end

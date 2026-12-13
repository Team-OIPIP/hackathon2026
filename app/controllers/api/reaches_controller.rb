module Api
  class ReachesController < ApplicationController
    def show
      region = find_region
      return render json: { error: "Region not found" }, status: :not_found unless region

      if params[:lat].blank? || params[:lng].blank?
        return render json: { error: "lat and lng parameters are required" }, status: :bad_request
      end

      result = Reach::QueryService.new(
        region: region,
        lat: params[:lat],
        lng: params[:lng],
        departure_time: params[:departure_time],
        max_travel_minutes: params[:max_travel_minutes],
        stay_minutes: params[:stay_minutes],
        mode: params[:mode],
        service_type: params[:service_type]
      ).call

      render json: result
    rescue ArgumentError
      render json: { error: "Invalid numeric parameter" }, status: :bad_request
    end

    private

    def find_region
      code = params[:region].presence || "matsue"
      Region.find_by(code: code)
    end
  end
end

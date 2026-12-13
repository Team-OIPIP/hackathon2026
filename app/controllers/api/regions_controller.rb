module Api
  class RegionsController < ApplicationController
    def index
      regions = Region.order(:code).map do |region|
        {
          code: region.code,
          name: region.name,
          center_lat: region.center_lat,
          center_lng: region.center_lng,
          default_zoom: region.default_zoom
        }
      end

      render json: { regions: regions }
    end
  end
end

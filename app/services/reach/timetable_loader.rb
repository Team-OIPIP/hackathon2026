module Reach
  class TimetableLoader
    Connection = Data.define(:trip_id, :dep_stop_id, :arr_stop_id, :dep_sec, :arr_sec)
    NEIGHBOR_DEG_MARGIN = 0.008

    def initialize(region:, service_type: "weekday")
      @region = region
      @service_type = service_type
    end

    def load
      stops = @region.stops.to_a
      connections = build_connections
      neighbors = build_neighbors(stops)

      {
        stops: stops,
        connections: connections,
        neighbors: neighbors
      }
    end

    private

    def build_connections
      trip_ids = @region.trips.where(service_type: @service_type).pluck(:id)
      return [] if trip_ids.empty?

      rows = StopTime
        .where(trip_id: trip_ids)
        .order(:trip_id, :stop_sequence)
        .pluck(:trip_id, :stop_id, :arrival_sec, :departure_sec)

      connections = []
      prev_trip_id = nil
      prev_stop_id = nil
      prev_dep_sec = nil

      rows.each do |trip_id, stop_id, arrival_sec, departure_sec|
        if trip_id == prev_trip_id && arrival_sec >= prev_dep_sec
          connections << Connection.new(
            trip_id: trip_id,
            dep_stop_id: prev_stop_id,
            arr_stop_id: stop_id,
            dep_sec: prev_dep_sec,
            arr_sec: arrival_sec
          )
        end

        prev_trip_id = trip_id
        prev_stop_id = stop_id
        prev_dep_sec = departure_sec
      end

      connections.sort_by! { |c| [ c.dep_sec, c.arr_sec ] }
    end

    def build_neighbors(stops)
      neighbors = Hash.new { |h, k| h[k] = [] }
      max_sec = WalkCalculator::TRANSFER_WALK_MAX_SEC

      stops.each_with_index do |stop_a, i|
        ((i + 1)...stops.length).each do |j|
          stop_b = stops[j]
          next if (stop_a.lat - stop_b.lat).abs > NEIGHBOR_DEG_MARGIN
          next if (stop_a.lng - stop_b.lng).abs > NEIGHBOR_DEG_MARGIN

          walk_sec = WalkCalculator.walk_sec(stop_a.lat, stop_a.lng, stop_b.lat, stop_b.lng)
          next if walk_sec > max_sec

          neighbors[stop_a.id] << [ stop_b.id, walk_sec ]
          neighbors[stop_b.id] << [ stop_a.id, walk_sec ]
        end
      end

      neighbors
    end
  end
end

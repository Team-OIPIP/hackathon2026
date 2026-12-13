module Reach
  class CsaSolver
    MIN_TRANSFER_BUFFER_SEC = 60

    def self.earliest_arrivals(connections:, initial_arrivals:, neighbors:, max_arrival_sec:)
      earliest = Hash.new(Float::INFINITY)
      initial_arrivals.each do |stop_id, arr_sec|
        earliest[stop_id] = arr_sec if arr_sec <= max_arrival_sec
      end

      in_trip = {}

      connections.each do |conn|
        break if conn.dep_sec > max_arrival_sec
        next if conn.arr_sec > max_arrival_sec

        can_board = in_trip[conn.trip_id] ||
                    (earliest[conn.dep_stop_id] + MIN_TRANSFER_BUFFER_SEC <= conn.dep_sec)
        next unless can_board

        in_trip[conn.trip_id] = true
        next unless conn.arr_sec < earliest[conn.arr_stop_id]

        earliest[conn.arr_stop_id] = conn.arr_sec
        neighbors[conn.arr_stop_id].each do |neighbor_id, walk_sec|
          transferred_sec = conn.arr_sec + walk_sec
          if transferred_sec <= max_arrival_sec && transferred_sec < earliest[neighbor_id]
            earliest[neighbor_id] = transferred_sec
          end
        end
      end

      earliest
    end

    def self.latest_departures(connections:, home_stop_ids:, neighbors:)
      latest = Hash.new(-Float::INFINITY)
      home_set = home_stop_ids.to_h { |id| [ id, true ] }
      home_stop_ids.each { |stop_id| latest[stop_id] = Float::INFINITY }

      return_trip = {}

      connections.sort_by { |c| [ -c.arr_sec, -c.dep_sec ] }.each do |conn|
        can_return = return_trip[conn.trip_id] ||
                     home_set[conn.arr_stop_id] ||
                     (conn.arr_sec + MIN_TRANSFER_BUFFER_SEC <= latest[conn.arr_stop_id])
        next unless can_return

        return_trip[conn.trip_id] = true
        next unless conn.dep_sec > latest[conn.dep_stop_id]

        latest[conn.dep_stop_id] = conn.dep_sec
        neighbors[conn.dep_stop_id].each do |neighbor_id, walk_sec|
          depart_from_neighbor = conn.dep_sec - walk_sec
          if depart_from_neighbor > latest[neighbor_id]
            latest[neighbor_id] = depart_from_neighbor
          end
        end
      end

      latest
    end
  end
end

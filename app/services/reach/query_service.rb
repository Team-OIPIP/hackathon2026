module Reach
  class QueryService
    DEFAULT_DEPARTURE_TIME = "10:00"
    DEFAULT_MAX_TRAVEL_MINUTES = 30
    DEFAULT_STAY_MINUTES = 60
    DEFAULT_MODE = "transit"
    DEFAULT_SERVICE_TYPE = "weekday"
    POI_DEG_MARGIN = 0.008

    def initialize(
      region:,
      lat:,
      lng:,
      departure_time: DEFAULT_DEPARTURE_TIME,
      max_travel_minutes: DEFAULT_MAX_TRAVEL_MINUTES,
      stay_minutes: DEFAULT_STAY_MINUTES,
      mode: DEFAULT_MODE,
      service_type: DEFAULT_SERVICE_TYPE
    )
      @region = region
      @lat = Float(lat)
      @lng = Float(lng)
      @departure_time = departure_time.presence || DEFAULT_DEPARTURE_TIME
      @t0 = parse_time_sec(@departure_time)
      @max_travel_minutes = Integer(max_travel_minutes.presence || DEFAULT_MAX_TRAVEL_MINUTES)
      @stay_minutes = Integer(stay_minutes.presence || DEFAULT_STAY_MINUTES)
      @budget_sec = @max_travel_minutes * 60
      @stay_sec = @stay_minutes * 60
      @mode = %w[walk transit].include?(mode.to_s) ? mode.to_s : DEFAULT_MODE
      @service_type = service_type.presence || DEFAULT_SERVICE_TYPE
    end

    def call
      timetable = TimetableLoader.new(region: @region, service_type: @service_type).load
      stops = timetable[:stops]
      nearest_stop = find_nearest_stop(stops)

      earliest, latest = compute_stop_reachability(timetable)
      reachable_stops = build_reachable_stops(stops, earliest, latest)
      reachable_pois = find_reachable_pois(stops, earliest, latest)

      {
        region: @region.code,
        query: {
          lat: @lat,
          lng: @lng,
          departure_time: @departure_time,
          max_travel_minutes: @max_travel_minutes,
          stay_minutes: @stay_minutes,
          mode: @mode
        },
        origin: {
          lat: @lat,
          lng: @lng,
          nearest_stop_name: nearest_stop&.name
        },
        reachable_stops: reachable_stops,
        poi_summary: build_poi_summary(reachable_pois),
        pois: reachable_pois
      }
    end

    private

    def compute_stop_reachability(timetable)
      stops = timetable[:stops]
      initial_arrivals = {}
      home_stop_ids = []

      stops.each do |stop|
        walk_sec = WalkCalculator.walk_sec(@lat, @lng, stop.lat, stop.lng)
        initial_arrivals[stop.id] = @t0 + walk_sec if walk_sec <= @budget_sec
        home_stop_ids << stop.id if walk_sec <= WalkCalculator::HOME_WALK_MAX_SEC
      end

      if @mode == "walk"
        earliest = Hash.new(Float::INFINITY).merge(initial_arrivals)
        latest = Hash.new(-Float::INFINITY)
        home_stop_ids.each { |id| latest[id] = Float::INFINITY }
        return [ earliest, latest ]
      end

      earliest = CsaSolver.earliest_arrivals(
        connections: timetable[:connections],
        initial_arrivals: initial_arrivals,
        neighbors: timetable[:neighbors],
        max_arrival_sec: @t0 + @budget_sec
      )
      latest = CsaSolver.latest_departures(
        connections: timetable[:connections],
        home_stop_ids: home_stop_ids,
        neighbors: timetable[:neighbors]
      )
      [ earliest, latest ]
    end

    def build_reachable_stops(stops, earliest, latest)
      max_arrival = @t0 + @budget_sec

      stops.filter_map do |stop|
        arr_sec = earliest[stop.id]
        ret_sec = latest[stop.id]
        next if arr_sec > max_arrival
        next if arr_sec + @stay_sec > ret_sec

        remaining_sec = [ WalkCalculator::TRANSFER_WALK_MAX_SEC, max_arrival - arr_sec ].min
        {
          id: stop.id,
          name: stop.name,
          lat: stop.lat,
          lng: stop.lng,
          transport_type: stop.transport_type,
          outbound_minutes: ((arr_sec - @t0) / 60.0).round,
          latest_return_time: format_time_sec(ret_sec),
          walk_radius_m: WalkCalculator.radius_m(remaining_sec)
        }
      end.sort_by { |s| [ s[:outbound_minutes], s[:name] ] }
    end

    def find_reachable_pois(stops, earliest, latest)
      max_arrival = @t0 + @budget_sec
      active_stops = stops.select { |s| earliest[s.id] <= max_arrival || latest[s.id] > -Float::INFINITY }

      @region.pois.filter_map do |poi|
        direct_walk_sec = WalkCalculator.walk_sec(@lat, @lng, poi.lat, poi.lng)
        best_arr = @t0 + direct_walk_sec
        best_stop_name = nil
        best_ret = direct_walk_sec <= WalkCalculator::HOME_WALK_MAX_SEC ? Float::INFINITY : -Float::INFINITY

        if @mode == "transit"
          active_stops.each do |stop|
            next if (stop.lat - poi.lat).abs > POI_DEG_MARGIN
            next if (stop.lng - poi.lng).abs > POI_DEG_MARGIN

            walk_sec = WalkCalculator.walk_sec(stop.lat, stop.lng, poi.lat, poi.lng)
            next if walk_sec > WalkCalculator::TRANSFER_WALK_MAX_SEC

            cand_arr = earliest[stop.id] + walk_sec
            if cand_arr < best_arr
              best_arr = cand_arr
              best_stop_name = stop.name
            end

            cand_ret = latest[stop.id] - walk_sec
            best_ret = cand_ret if cand_ret > best_ret
          end
        end

        next if best_arr > max_arrival
        next if best_arr + @stay_sec > best_ret

        {
          id: poi.id,
          name: poi.name,
          category: poi.category,
          lat: poi.lat,
          lng: poi.lng,
          nearest_stop_name: best_stop_name
        }
      end
    end

    def build_poi_summary(pois)
      pois.each_with_object(Hash.new(0)) { |poi, counts| counts[poi[:category]] += 1 }
    end

    def find_nearest_stop(stops)
      stops.min_by { |stop| WalkCalculator.distance_m(@lat, @lng, stop.lat, stop.lng) }
    end

    def parse_time_sec(time_str)
      parts = time_str.to_s.strip.split(":").map(&:to_i)
      hours = parts[0] || 0
      minutes = parts[1] || 0
      seconds = parts[2] || 0
      (hours * 3600) + (minutes * 60) + seconds
    end

    def format_time_sec(sec)
      return "walk" if sec.infinite?

      total_minutes = (sec / 60.0).floor
      format("%02d:%02d", total_minutes / 60, total_minutes % 60)
    end
  end
end

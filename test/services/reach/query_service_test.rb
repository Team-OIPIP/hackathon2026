require "test_helper"

module Reach
  class QueryServiceTest < ActiveSupport::TestCase
    setup do
      @region = Region.create!(
        code: "matsue",
        name: "松江市",
        center_lat: 35.4681,
        center_lng: 133.0484,
        default_zoom: 13
      )

      @matsue_station = @region.stops.create!(
        gtfs_stop_id: "s_station",
        name: "松江駅",
        lat: 35.4641,
        lng: 133.0636,
        transport_type: "bus"
      )
      @kencho = @region.stops.create!(
        gtfs_stop_id: "s_kencho",
        name: "県庁前",
        lat: 35.4723,
        lng: 133.0505,
        transport_type: "bus"
      )
      @remote_stop = @region.stops.create!(
        gtfs_stop_id: "s_remote",
        name: "遠方停留所",
        lat: 35.5100,
        lng: 133.1200,
        transport_type: "bus"
      )

      # 往路便: 10:05 松江駅 -> 10:15 県庁前 -> 10:25 遠方停留所
      outbound_trip = @region.trips.create!(gtfs_trip_id: "t_out", route_name: "循環線", service_type: "weekday")
      outbound_trip.stop_times.create!(stop: @matsue_station, stop_sequence: 1, arrival_sec: 36_300, departure_sec: 36_300)
      outbound_trip.stop_times.create!(stop: @kencho, stop_sequence: 2, arrival_sec: 36_900, departure_sec: 36_900)
      outbound_trip.stop_times.create!(stop: @remote_stop, stop_sequence: 3, arrival_sec: 37_500, departure_sec: 37_500)

      # 復路便1: 15:00 県庁前 -> 15:10 松江駅（60分滞在後に十分帰れる）
      return_trip = @region.trips.create!(gtfs_trip_id: "t_ret", route_name: "循環線", service_type: "weekday")
      return_trip.stop_times.create!(stop: @kencho, stop_sequence: 1, arrival_sec: 54_000, departure_sec: 54_000)
      return_trip.stop_times.create!(stop: @matsue_station, stop_sequence: 2, arrival_sec: 54_600, departure_sec: 54_600)

      # 復路便2: 10:40 遠方停留所 -> 11:00 松江駅（10:25着 + 60分滞在=11:25 なので間に合わない）
      early_return = @region.trips.create!(gtfs_trip_id: "t_early", route_name: "遠方線", service_type: "weekday")
      early_return.stop_times.create!(stop: @remote_stop, stop_sequence: 1, arrival_sec: 38_400, departure_sec: 38_400)
      early_return.stop_times.create!(stop: @matsue_station, stop_sequence: 2, arrival_sec: 39_600, departure_sec: 39_600)

      @station_cafe = @region.pois.create!(
        osm_id: "node/1",
        name: "駅前カフェ",
        category: "food",
        lat: 35.4643,
        lng: 133.0638
      )
      @matsue_castle = @region.pois.create!(
        osm_id: "node/2",
        name: "松江城",
        category: "tourism",
        lat: 35.4751,
        lng: 133.0507
      )
      @remote_shop = @region.pois.create!(
        osm_id: "node/3",
        name: "遠方商店",
        category: "convenience",
        lat: 35.5102,
        lng: 133.1202
      )
    end

    test "returns round-trip reachable stops and excludes stops with no return after stay" do
      result = QueryService.new(
        region: @region,
        lat: 35.4641,
        lng: 133.0636,
        departure_time: "10:00",
        max_travel_minutes: 30,
        stay_minutes: 60,
        mode: "transit"
      ).call

      stop_names = result[:reachable_stops].map { |s| s[:name] }
      assert_includes stop_names, "松江駅"
      assert_includes stop_names, "県庁前"
      assert_not_includes stop_names, "遠方停留所"

      kencho_result = result[:reachable_stops].find { |s| s[:name] == "県庁前" }
      assert_equal 15, kencho_result[:outbound_minutes]
      assert_equal "15:00", kencho_result[:latest_return_time]

      poi_names = result[:pois].map { |p| p[:name] }
      assert_includes poi_names, "駅前カフェ"
      assert_includes poi_names, "松江城"
      assert_not_includes poi_names, "遠方商店"

      assert_equal({ "food" => 1, "tourism" => 1 }, result[:poi_summary])
    end

    test "walk mode only includes POIs within walking distance" do
      result = QueryService.new(
        region: @region,
        lat: 35.4641,
        lng: 133.0636,
        departure_time: "10:00",
        max_travel_minutes: 10,
        stay_minutes: 60,
        mode: "walk"
      ).call

      poi_names = result[:pois].map { |p| p[:name] }
      assert_includes poi_names, "駅前カフェ"
      assert_not_includes poi_names, "松江城"
    end
  end
end

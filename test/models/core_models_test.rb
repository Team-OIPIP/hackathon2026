require "test_helper"

class CoreModelsTest < ActiveSupport::TestCase
  test "creates region, stops, trips, stop_times, and pois with associations" do
    region = Region.create!(
      code: "matsue",
      name: "松江市",
      center_lat: 35.4681,
      center_lng: 133.0484,
      default_zoom: 13
    )

    stop_a = region.stops.create!(
      gtfs_stop_id: "matsue_001",
      name: "松江駅",
      lat: 35.4641,
      lng: 133.0636,
      transport_type: "bus"
    )
    stop_b = region.stops.create!(
      gtfs_stop_id: "matsue_002",
      name: "県庁前",
      lat: 35.4723,
      lng: 133.0505,
      transport_type: "bus"
    )

    trip = region.trips.create!(
      gtfs_trip_id: "trip_001",
      route_name: "南北循環線",
      service_type: "weekday"
    )

    trip.stop_times.create!(stop: stop_a, stop_sequence: 1, arrival_sec: 36000, departure_sec: 36000)
    trip.stop_times.create!(stop: stop_b, stop_sequence: 2, arrival_sec: 36660, departure_sec: 36660)

    poi = region.pois.create!(
      osm_id: "node/12345",
      name: "松江城",
      category: "tourism",
      lat: 35.4751,
      lng: 133.0507
    )

    assert_equal 2, region.stops.count
    assert_equal 1, region.trips.count
    assert_equal 2, trip.stop_times.count
    assert_equal 1, region.pois.count
    assert_equal region, poi.region
  end

  test "enforces uniqueness and valid values" do
    region = Region.create!(
      code: "matsue",
      name: "松江市",
      center_lat: 35.4681,
      center_lng: 133.0484
    )

    duplicate_region = Region.new(code: "matsue", name: "重複", center_lat: 35.0, center_lng: 133.0)
    assert_not duplicate_region.valid?

    invalid_stop = region.stops.build(gtfs_stop_id: "s1", name: "不正", lat: 35.4, lng: 133.0, transport_type: "plane")
    assert_not invalid_stop.valid?

    invalid_poi = region.pois.build(osm_id: "node/1", name: "不正", category: "unknown", lat: 35.4, lng: 133.0)
    assert_not invalid_poi.valid?
  end
end

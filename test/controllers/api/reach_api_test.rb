require "test_helper"

module Api
  class ReachApiTest < ActionDispatch::IntegrationTest
    setup do
      @region = Region.create!(
        code: "matsue",
        name: "松江市",
        center_lat: 35.4681,
        center_lng: 133.0484,
        default_zoom: 13
      )
      @region.stops.create!(
        gtfs_stop_id: "s1",
        name: "松江駅",
        lat: 35.4641,
        lng: 133.0636
      )
      @region.pois.create!(
        osm_id: "node/10",
        name: "駅前スーパー",
        category: "supermarket",
        lat: 35.4642,
        lng: 133.0637
      )
    end

    test "GET /api/regions returns registered regions" do
      get "/api/regions"
      assert_response :success

      body = JSON.parse(response.body)
      assert_equal 1, body["regions"].length
      assert_equal "matsue", body["regions"].first["code"]
      assert_equal "松江市", body["regions"].first["name"]
    end

    test "GET /api/reach returns reachability JSON" do
      get "/api/reach", params: {
        region: "matsue",
        lat: 35.4641,
        lng: 133.0636,
        departure_time: "10:00",
        max_travel_minutes: 30,
        stay_minutes: 60,
        mode: "transit"
      }
      assert_response :success

      body = JSON.parse(response.body)
      assert_equal "matsue", body["region"]
      assert_equal "松江駅", body["origin"]["nearest_stop_name"]
      assert_equal 1, body["poi_summary"]["supermarket"]
    end

    test "GET /api/reach returns 400 when lat or lng is missing" do
      get "/api/reach", params: { region: "matsue" }
      assert_response :bad_request
    end

    test "GET /api/reach returns 404 when region does not exist" do
      get "/api/reach", params: { region: "unknown", lat: 35.4, lng: 133.0 }
      assert_response :not_found
    end
  end
end

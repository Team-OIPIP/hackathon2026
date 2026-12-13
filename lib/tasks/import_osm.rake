require "net/http"
require "json"
require "uri"

namespace :osm do
  OVERPASS_URL = "https://overpass-api.de/api/interpreter".freeze
  MATSUE_BBOX = "35.38,132.92,35.53,133.16".freeze

  CATEGORY_RULES = [
    {
      category: "medical",
      match: ->(tags) { %w[hospital clinic doctors dentist pharmacy].include?(tags["amenity"]) }
    },
    {
      category: "supermarket",
      match: ->(tags) { tags["shop"] == "supermarket" }
    },
    {
      category: "commercial",
      match: ->(tags) { %w[mall department_store].include?(tags["shop"]) }
    },
    {
      category: "convenience",
      match: ->(tags) { tags["shop"] == "convenience" }
    },
    {
      category: "tourism",
      match: ->(tags) {
        %w[attraction museum viewpoint].include?(tags["tourism"]) || tags["leisure"] == "park"
      }
    },
    {
      category: "entertainment",
      match: ->(tags) {
        %w[cinema karaoke_box theatre nightclub].include?(tags["amenity"]) ||
          %w[amusement_arcade bowling_alley].include?(tags["leisure"])
      }
    },
    {
      category: "food",
      match: ->(tags) {
        %w[restaurant cafe fast_food food_court pub bar ice_cream].include?(tags["amenity"])
      }
    }
  ].freeze

  desc "Overpass API から松江市の主要施設（POI）を取得して main の Poi モデルへ取り込む"
  task :import, [ :bbox ] => :environment do |_t, args|
    bbox = args[:bbox].presence || ENV["OSM_BBOX"].presence || MATSUE_BBOX

    region = Region.find_or_create_by!(code: "matsue") do |r|
      r.name = "松江市"
      r.center_lat = 35.4681
      r.center_lng = 133.0484
      r.default_zoom = 13
    end

    query = <<~QL
      [out:json][timeout:60];
      (
        node["amenity"~"^(hospital|clinic|doctors|dentist|pharmacy|cinema|karaoke_box|theatre|nightclub|restaurant|cafe|fast_food|food_court|pub|bar|ice_cream)$"](#{bbox});
        way["amenity"~"^(hospital|clinic|doctors|dentist|pharmacy|cinema|karaoke_box|theatre|nightclub|restaurant|cafe|fast_food|food_court|pub|bar|ice_cream)$"](#{bbox});
        node["shop"~"^(supermarket|mall|department_store|convenience)$"](#{bbox});
        way["shop"~"^(supermarket|mall|department_store|convenience)$"](#{bbox});
        node["tourism"~"^(attraction|museum|viewpoint)$"](#{bbox});
        way["tourism"~"^(attraction|museum|viewpoint)$"](#{bbox});
        node["leisure"~"^(park|amusement_arcade|bowling_alley)$"](#{bbox});
        way["leisure"~"^(park|amusement_arcade|bowling_alley)$"](#{bbox});
      );
      out center tags;
    QL

    uri = URI.parse(OVERPASS_URL)
    request = Net::HTTP::Post.new(uri)
    request["User-Agent"] = "hackathon2026-matsue-poi-importer/1.0"
    request["Content-Type"] = "application/x-www-form-urlencoded; charset=UTF-8"
    request.body = "data=#{URI.encode_www_form_component(query)}"

    response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true, read_timeout: 90) do |http|
      http.request(request)
    end

    puts "HTTP status: #{response.code}"
    abort "Overpass API error: #{response.code} #{response.body[0, 300]}" unless response.is_a?(Net::HTTPSuccess)

    data = JSON.parse(response.body)
    puts "Overpass remark: #{data["remark"].inspect}" if data["remark"].present?
    elements = data.fetch("elements", [])
    now = Time.current

    allowed_categories = defined?(Poi::CATEGORIES) ? Array(Poi::CATEGORIES) : nil

    records = elements.filter_map do |el|
      tags = el["tags"] || {}
      matched_rule = CATEGORY_RULES.find { |rule| rule[:match].call(tags) }
      next unless matched_rule

      category = matched_rule[:category]
      next if allowed_categories && !allowed_categories.include?(category)

      name = (tags["name"] || tags["name:ja"]).to_s.strip
      next if name.blank?

      lat = el["lat"] || el.dig("center", "lat")
      lng = el["lon"] || el.dig("center", "lon")
      next if lat.nil? || lng.nil?

      next if el["type"].blank? || el["id"].blank?

      {
        region_id: region.id,
        osm_id: "#{el["type"]}/#{el["id"]}",
        category: category,
        name: name,
        lat: lat.to_f,
        lng: lng.to_f,
        created_at: now,
        updated_at: now
      }
    end

    Poi.upsert_all(records, unique_by: %i[region_id osm_id]) if records.any?
    puts "Done! region=#{region.code}, Fetched elements=#{elements.size}, Upserted POIs=#{records.size}"
  end
end

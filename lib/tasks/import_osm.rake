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

  desc "Overpass API から松江市の主要施設（POI）を取得して DB に取り込む"
  task :import, [:bbox] => :environment do |_t, args|
    bbox = args[:bbox].presence || ENV["OSM_BBOX"].presence || MATSUE_BBOX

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

    records = elements.filter_map do |el|
      tags = el["tags"] || {}
      matched_rule = CATEGORY_RULES.find { |rule| rule[:match].call(tags) }
      next unless matched_rule

      lat = el["lat"] || el.dig("center", "lat")
      lon = el["lon"] || el.dig("center", "lon")
      next if lat.nil? || lon.nil?

      {
        osm_type: el["type"],
        osm_id: el["id"],
        category: matched_rule[:category],
        name: tags["name"] || tags["name:ja"],
        lat: lat.to_f,
        lon: lon.to_f,
        tags: tags,
        created_at: now,
        updated_at: now
      }
    end

    Poi.upsert_all(records, unique_by: [:osm_type, :osm_id]) if records.any?
    puts "Done! Fetched elements=#{elements.size}, Upserted POIs=#{records.size}"
  end
end
require "net/http"
require "json"
require "uri"

namespace :osm do
  OSM_OVERPASS_URLS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
    "https://lz4.overpass-api.de/api/interpreter"
  ]
  MATSUE_BBOX = "35.38,132.92,35.53,133.16"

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
  ]

  desc "Overpass API から指定地域の主要施設（POI）を取得して DB に取り込む"
  task :import, [ :bbox, :region_code ] => :environment do |_t, args|
    bbox = args[:bbox].presence || ENV["OSM_BBOX"].presence || MATSUE_BBOX
    region_code = args[:region_code].presence || ENV["REGION_CODE"].presence || "matsue"

    region = Region.find_or_create_by!(code: region_code) do |r|
      r.name = region_code == "matsue" ? "松江市" : region_code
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

    endpoints = ENV["OVERPASS_URL"].present? ? [ ENV["OVERPASS_URL"] ] : OSM_OVERPASS_URLS
    response = nil

    endpoints.each do |endpoint|
      puts "Fetching OSM POIs from #{endpoint} ..."
      uri = URI.parse(endpoint)
      request = Net::HTTP::Post.new(uri)
      request["User-Agent"] = "hackathon2026-matsue-poi-importer/1.0"
      request["Content-Type"] = "application/x-www-form-urlencoded; charset=UTF-8"
      request.body = "data=#{URI.encode_www_form_component(query)}"

      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true, open_timeout: 15, read_timeout: 90) do |http|
        http.request(request)
      end
      puts "HTTP status: #{response.code}"
      break if response.is_a?(Net::HTTPSuccess)

      warn "Overpass endpoint #{endpoint} returned #{response.code}, trying next mirror..."
      sleep 2
    rescue StandardError => e
      warn "Overpass endpoint #{endpoint} failed (#{e.class}: #{e.message}), trying next mirror..."
      sleep 2
    end

    abort "Overpass API error: #{response&.code} #{response&.body.to_s[0, 300]}" unless response&.is_a?(Net::HTTPSuccess)

    data = JSON.parse(response.body)
    puts "Overpass remark: #{data["remark"].inspect}" if data["remark"].present?
    elements = data.fetch("elements", [])
    now = Time.current

    records = elements.filter_map do |el|
      tags = el["tags"] || {}
      matched_rule = CATEGORY_RULES.find { |rule| rule[:match].call(tags) }
      next unless matched_rule

      lat = el["lat"] || el.dig("center", "lat")
      lng = el["lon"] || el.dig("center", "lon")
      next if lat.nil? || lng.nil?

      name = (tags["name"] || tags["name:ja"]).to_s.strip
      name = matched_rule[:category] if name.blank?

      {
        region_id: region.id,
        osm_id: "#{el["type"]}/#{el["id"]}",
        category: matched_rule[:category],
        name: name,
        lat: lat.to_f,
        lng: lng.to_f,
        created_at: now,
        updated_at: now
      }
    end

    Poi.upsert_all(records, unique_by: [ :region_id, :osm_id ]) if records.any?
    puts "Done! region=#{region.code}, Fetched elements=#{elements.size}, Upserted POIs=#{records.size}"
  end
end

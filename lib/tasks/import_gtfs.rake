require "open-uri"
require "zip"
require "csv"
require "tmpdir"

def parse_gtfs_time_to_sec(time_str)
  return nil if time_str.blank?

  parts = time_str.strip.split(":")
  return nil if parts.length < 2

  hours = parts[0].to_i
  minutes = parts[1].to_i
  seconds = parts[2].to_i
  (hours * 3600) + (minutes * 60) + seconds
end

def infer_service_type(calendar_row)
  return "weekday" if calendar_row.nil?

  weekday_active = %w[monday tuesday wednesday thursday friday].any? { |col| calendar_row[col].to_s.strip == "1" }
  weekend_active = %w[saturday sunday].any? { |col| calendar_row[col].to_s.strip == "1" }

  if !weekday_active && weekend_active
    "holiday"
  else
    "weekday"
  end
end

namespace :gtfs do
  DEFAULT_URL = "https://matsuekk.rgr.jp/wp-content/uploads/2026/10/GTFS1101-2.zip".freeze

  desc "松江市 GTFS-JP Zip をダウンロード（またはローカルパス指定）して main モデルへ取り込む"
  task :import, [ :source ] => :environment do |_t, args|
    source = args[:source].presence || ENV["GTFS_SOURCE"].presence || DEFAULT_URL
    now = Time.current

    region = Region.find_or_create_by!(code: "matsue") do |r|
      r.name = "松江市"
      r.center_lat = 35.4681
      r.center_lng = 133.0484
      r.default_zoom = 13
    end

    Dir.mktmpdir("gtfs_import_") do |tmpdir|
      zip_path = File.join(tmpdir, "gtfs.zip")

      if source.match?(/\Ahttps?:\/\//i)
        puts "Downloading GTFS from #{source} ..."
        URI.open(source, "rb") do |remote|
          File.binwrite(zip_path, remote.read)
        end
      else
        abort "File not found: #{source}" unless File.exist?(source)
        FileUtils.cp(source, zip_path)
      end

      extract_dir = File.join(tmpdir, "extracted")
      FileUtils.mkdir_p(extract_dir)

      Zip::File.open(zip_path) do |zip_file|
        zip_file.each do |entry|
          next if entry.directory?

          rel_path = entry.name.delete_prefix("./")
          next if rel_path.start_with?("/") || rel_path.split("/").include?("..")

          dest = File.join(extract_dir, rel_path)
          FileUtils.mkdir_p(File.dirname(dest))
          File.binwrite(dest, entry.get_input_stream.read)
        end
      end

      puts "Extracted files: #{Dir.glob(File.join(extract_dir, "**", "*")).reject { |p| File.directory?(p) }.inspect}"

      read_csv = ->(filename) do
        match = Dir.glob(File.join(extract_dir, "**", filename)).first
        return [] unless match && File.exist?(match)

        CSV.read(match, headers: true, encoding: "bom|utf-8")
      end

      # 1. stops -> Stop
      stops_rows = read_csv.call("stops.txt").filter_map do |row|
        next if row["stop_id"].blank? || row["stop_lat"].blank? || row["stop_lon"].blank?

        stop_name = row["stop_name"].to_s.strip
        next if stop_name.blank?

        {
          region_id: region.id,
          gtfs_stop_id: row["stop_id"].strip,
          name: stop_name,
          lat: row["stop_lat"].to_f,
          lng: row["stop_lon"].to_f,
          transport_type: "bus",
          created_at: now,
          updated_at: now
        }
      end
      Stop.upsert_all(stops_rows, unique_by: %i[region_id gtfs_stop_id]) if stops_rows.any?
      stop_id_map = Stop.where(region_id: region.id).pluck(:gtfs_stop_id, :id).to_h

      # 2. routes & calendar の補助マップを作成して trips -> Trip
      route_name_map = {}
      read_csv.call("routes.txt").each do |row|
        route_id = row["route_id"].to_s.strip
        next if route_id.blank?

        short_name = row["route_short_name"].to_s.strip
        long_name = row["route_long_name"].to_s.strip
        route_name_map[route_id] = [ short_name, long_name ].reject(&:empty?).join(" ").presence || route_id
      end

      service_type_map = {}
      read_csv.call("calendar.txt").each do |row|
        service_id = row["service_id"].to_s.strip
        next if service_id.blank?

        service_type_map[service_id] = infer_service_type(row)
      end

      trips_rows = read_csv.call("trips.txt").filter_map do |row|
        gtfs_trip_id = row["trip_id"].to_s.strip
        next if gtfs_trip_id.blank?

        route_id = row["route_id"].to_s.strip
        service_id = row["service_id"].to_s.strip

        {
          region_id: region.id,
          gtfs_trip_id: gtfs_trip_id,
          route_name: route_name_map[route_id].presence || route_id.presence || "不明路線",
          service_type: service_type_map[service_id] || "weekday",
          created_at: now,
          updated_at: now
        }
      end
      Trip.upsert_all(trips_rows, unique_by: %i[region_id gtfs_trip_id]) if trips_rows.any?
      trip_id_map = Trip.where(region_id: region.id).pluck(:gtfs_trip_id, :id).to_h

      # 3. stop_times -> StopTime（整数秒に変換してチャンク投入）
      stop_times_rows = []
      read_csv.call("stop_times.txt").each do |row|
        db_trip_id = trip_id_map[row["trip_id"].to_s.strip]
        db_stop_id = stop_id_map[row["stop_id"].to_s.strip]
        next if db_trip_id.nil? || db_stop_id.nil?

        arrival_sec = parse_gtfs_time_to_sec(row["arrival_time"])
        departure_sec = parse_gtfs_time_to_sec(row["departure_time"]) || arrival_sec
        arrival_sec ||= departure_sec
        next if arrival_sec.nil? || departure_sec.nil?

        stop_times_rows << {
          trip_id: db_trip_id,
          stop_id: db_stop_id,
          stop_sequence: row["stop_sequence"].to_i,
          arrival_sec: arrival_sec,
          departure_sec: departure_sec
        }
      end

      if stop_times_rows.any?
        StopTime.where(trip_id: trip_id_map.values).delete_all
        stop_times_rows.each_slice(2000) do |batch|
          StopTime.insert_all(batch)
        end
      end

      puts "Done! region=#{region.code}, stops=#{stops_rows.size}, trips=#{trips_rows.size}, stop_times=#{stop_times_rows.size}"
    end
  end
end

require "open-uri"
require "zip"
require "csv"
require "tmpdir"

namespace :gtfs do
  GTFS_DEFAULT_URL = "https://matsuekk.rgr.jp/wp-content/uploads/2026/10/GTFS1101-2.zip"

  desc "GTFS-JP Zip をダウンロード（またはローカルパス指定）して指定 Region の DB に取り込む"
  task :import, [ :source, :region_code ] => :environment do |_t, args|
    source = args[:source].presence || ENV["GTFS_SOURCE"].presence || GTFS_DEFAULT_URL
    region_code = args[:region_code].presence || ENV["REGION_CODE"].presence || "matsue"
    now = Time.current

    region = Region.find_or_create_by!(code: region_code) do |r|
      r.name = region_code == "matsue" ? "松江市" : region_code
      r.center_lat = 35.4681
      r.center_lng = 133.0484
      r.default_zoom = 13
    end

    parse_sec = ->(hms) do
      return nil if hms.blank?

      parts = hms.strip.split(":").map(&:to_i)
      return nil if parts.size < 2

      (parts[0] * 3600) + (parts[1] * 60) + (parts[2] || 0)
    end

    Dir.mktmpdir("gtfs_import_") do |tmpdir|
      zip_path = File.join(tmpdir, "gtfs.zip")

      if source.match?(/\Ahttps?:\/\//i)
        puts "Downloading GTFS from #{source} ..."
        URI.open(source, "rb") { |remote| File.binwrite(zip_path, remote.read) }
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

      read_csv = ->(filename) do
        match = Dir.glob(File.join(extract_dir, "**", filename)).first
        return [] unless match && File.exist?(match)

        CSV.read(match, headers: true, encoding: "bom|utf-8")
      end

      routes_by_id = {}
      read_csv.call("routes.txt").each do |row|
        rid = row["route_id"]&.strip
        next if rid.blank?

        routes_by_id[rid] = row["route_long_name"].presence || row["route_short_name"].presence || rid
      end

      service_types = {}
      read_csv.call("calendar.txt").each do |row|
        sid = row["service_id"]&.strip
        next if sid.blank?

        service_types[sid] = row["monday"].to_s.strip == "1" ? "weekday" : "holiday"
      end

      stop_rows = read_csv.call("stops.txt").filter_map do |row|
        sid = row["stop_id"]&.strip
        next if sid.blank? || row["stop_lat"].blank? || row["stop_lon"].blank?

        {
          region_id: region.id,
          gtfs_stop_id: sid,
          name: row["stop_name"].to_s.strip.presence || sid,
          lat: row["stop_lat"].to_f,
          lng: row["stop_lon"].to_f,
          transport_type: "bus",
          created_at: now,
          updated_at: now
        }
      end
      Stop.upsert_all(stop_rows, unique_by: [ :region_id, :gtfs_stop_id ]) if stop_rows.any?

      trip_rows = read_csv.call("trips.txt").filter_map do |row|
        tid = row["trip_id"]&.strip
        next if tid.blank?

        rid = row["route_id"]&.strip
        sid = row["service_id"]&.strip
        {
          region_id: region.id,
          gtfs_trip_id: tid,
          route_name: routes_by_id[rid] || row["trip_headsign"]&.strip,
          service_type: service_types[sid] || "weekday",
          created_at: now,
          updated_at: now
        }
      end
      Trip.upsert_all(trip_rows, unique_by: [ :region_id, :gtfs_trip_id ]) if trip_rows.any?

      stop_id_map = region.stops.pluck(:gtfs_stop_id, :id).to_h
      trip_id_map = region.trips.pluck(:gtfs_trip_id, :id).to_h

      stop_time_rows = read_csv.call("stop_times.txt").filter_map do |row|
        trip_db_id = trip_id_map[row["trip_id"]&.strip]
        stop_db_id = stop_id_map[row["stop_id"]&.strip]
        next if trip_db_id.nil? || stop_db_id.nil?

        arr = parse_sec.call(row["arrival_time"]) || parse_sec.call(row["departure_time"])
        dep = parse_sec.call(row["departure_time"]) || arr
        next if arr.nil? || dep.nil?

        {
          trip_id: trip_db_id,
          stop_id: stop_db_id,
          stop_sequence: row["stop_sequence"].to_i,
          arrival_sec: arr,
          departure_sec: dep
        }
      end

      if stop_time_rows.any?
        ActiveRecord::Base.transaction do
          StopTime.where(trip_id: region.trips.select(:id)).delete_all
          stop_time_rows.each_slice(2000) do |batch|
            StopTime.insert_all(batch)
          end
        end
      end

      puts "Done! region=#{region.code}, stops=#{stop_rows.size}, trips=#{trip_rows.size}, stop_times=#{stop_time_rows.size}"
    end
  end
end

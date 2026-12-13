require "open-uri"
require "zip"
require "csv"
require "tmpdir"

namespace :gtfs do
  DEFAULT_URL = "https://matsuekk.rgr.jp/wp-content/uploads/2026/10/GTFS1101-2.zip".freeze

  desc "松江市 GTFS-JP Zip をダウンロード（またはローカルパス指定）して DB に取り込む"
  task :import, [:source] => :environment do |_t, args|
    source = args[:source].presence || ENV["GTFS_SOURCE"].presence || DEFAULT_URL
    now = Time.current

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

      agencies = read_csv.call("agency.txt").filter_map do |row|
        next if row["agency_id"].blank?
        {
          agency_id: row["agency_id"].strip,
          name: row["agency_name"].to_s.strip,
          url: row["agency_url"]&.strip,
          timezone: row["agency_timezone"]&.strip,
          created_at: now,
          updated_at: now
        }
      end
      GtfsAgency.upsert_all(agencies, unique_by: :agency_id) if agencies.any?

      stops = read_csv.call("stops.txt").filter_map do |row|
        next if row["stop_id"].blank? || row["stop_lat"].blank? || row["stop_lon"].blank?
        {
          stop_id: row["stop_id"].strip,
          code: row["stop_code"]&.strip,
          name: row["stop_name"].to_s.strip,
          lat: row["stop_lat"].to_f,
          lon: row["stop_lon"].to_f,
          platform_code: row["platform_code"]&.strip,
          created_at: now,
          updated_at: now
        }
      end
      GtfsStop.upsert_all(stops, unique_by: :stop_id) if stops.any?

      routes = read_csv.call("routes.txt").filter_map do |row|
        next if row["route_id"].blank?
        {
          route_id: row["route_id"].strip,
          agency_id: row["agency_id"].to_s.strip,
          short_name: row["route_short_name"]&.strip,
          long_name: row["route_long_name"]&.strip,
          route_type: row["route_type"]&.to_i,
          created_at: now,
          updated_at: now
        }
      end
      GtfsRoute.upsert_all(routes, unique_by: :route_id) if routes.any?

      trips = read_csv.call("trips.txt").filter_map do |row|
        next if row["trip_id"].blank?
        {
          trip_id: row["trip_id"].strip,
          route_id: row["route_id"].to_s.strip,
          service_id: row["service_id"].to_s.strip,
          headsign: row["trip_headsign"]&.strip,
          direction_id: row["direction_id"].present? ? row["direction_id"].to_i : nil,
          created_at: now,
          updated_at: now
        }
      end
      GtfsTrip.upsert_all(trips, unique_by: :trip_id) if trips.any?

      # stop_times は件数が多くなりやすいためチャンク分割して投入
      stop_times_rows = []
      read_csv.call("stop_times.txt").each do |row|
        next if row["trip_id"].blank? || row["stop_id"].blank?
        stop_times_rows << {
          trip_id: row["trip_id"].strip,
          arrival_time: row["arrival_time"]&.strip,
          departure_time: row["departure_time"]&.strip,
          stop_id: row["stop_id"].strip,
          stop_sequence: row["stop_sequence"].to_i,
          created_at: now,
          updated_at: now
        }
      end

      if stop_times_rows.any?
        GtfsStopTime.delete_all
        stop_times_rows.each_slice(2000) do |batch|
          GtfsStopTime.insert_all(batch)
        end
      end

      puts "Done! agencies=#{agencies.size}, stops=#{stops.size}, routes=#{routes.size}, trips=#{trips.size}, stop_times=#{stop_times_rows.size}"
    end
  end
end
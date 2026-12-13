# Initial region master data (idempotent)
Region.find_or_create_by!(code: "matsue") do |region|
  region.name = "松江市"
  region.center_lat = 35.4681
  region.center_lng = 133.0484
  region.default_zoom = 13
end

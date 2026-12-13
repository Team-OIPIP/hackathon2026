module Reach
  class WalkCalculator
    EARTH_RADIUS_M = 6_371_000.0
    WALK_SPEED_M_PER_MIN = 80.0
    WALK_SPEED_M_PER_SEC = WALK_SPEED_M_PER_MIN / 60.0
    DETOUR_FACTOR = 1.3
    TRANSFER_WALK_MAX_SEC = 600
    HOME_WALK_MAX_SEC = 900

    def self.distance_m(lat1, lng1, lat2, lng2)
      rad = Math::PI / 180.0
      dlat = (lat2 - lat1) * rad
      dlng = (lng2 - lng1) * rad
      a = Math.sin(dlat / 2.0)**2 +
          Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dlng / 2.0)**2
      2.0 * EARTH_RADIUS_M * Math.atan2(Math.sqrt(a), Math.sqrt(1.0 - a))
    end

    def self.walk_sec(lat1, lng1, lat2, lng2)
      (distance_m(lat1, lng1, lat2, lng2) * DETOUR_FACTOR) / WALK_SPEED_M_PER_SEC
    end

    def self.radius_m(remaining_sec)
      return 0 if remaining_sec <= 0

      (remaining_sec * WALK_SPEED_M_PER_SEC / DETOUR_FACTOR).round
    end
  end
end

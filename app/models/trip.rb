class Trip < ApplicationRecord
  belongs_to :region
  has_many :stop_times, dependent: :destroy

  validates :gtfs_trip_id, presence: true, uniqueness: { scope: :region_id }
  validates :service_type, presence: true
end

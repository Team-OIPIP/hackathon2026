class Stop < ApplicationRecord
  TRANSPORT_TYPES = %w[bus rail].freeze

  belongs_to :region
  has_many :stop_times, dependent: :destroy

  validates :gtfs_stop_id, presence: true, uniqueness: { scope: :region_id }
  validates :name, presence: true
  validates :lat, presence: true, numericality: { in: -90.0..90.0 }
  validates :lng, presence: true, numericality: { in: -180.0..180.0 }
  validates :transport_type, presence: true, inclusion: { in: TRANSPORT_TYPES }
end

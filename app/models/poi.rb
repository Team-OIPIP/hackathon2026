class Poi < ApplicationRecord
  CATEGORIES = %w[medical supermarket commercial convenience tourism entertainment food].freeze

  belongs_to :region

  validates :osm_id, presence: true, uniqueness: { scope: :region_id }
  validates :name, presence: true
  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :lat, presence: true, numericality: { in: -90.0..90.0 }
  validates :lng, presence: true, numericality: { in: -180.0..180.0 }
end

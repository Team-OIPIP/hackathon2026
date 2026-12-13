class Region < ApplicationRecord
  has_many :stops, dependent: :destroy
  has_many :trips, dependent: :destroy
  has_many :pois, dependent: :destroy

  validates :code, presence: true, uniqueness: true
  validates :name, presence: true
  validates :center_lat, presence: true, numericality: { in: -90.0..90.0 }
  validates :center_lng, presence: true, numericality: { in: -180.0..180.0 }
  validates :default_zoom, presence: true, numericality: { only_integer: true, greater_than: 0 }
end

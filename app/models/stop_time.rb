class StopTime < ApplicationRecord
  belongs_to :trip
  belongs_to :stop

  validates :stop_sequence, presence: true,
    numericality: { only_integer: true, greater_than_or_equal_to: 0 },
    uniqueness: { scope: :trip_id }
  validates :arrival_sec, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :departure_sec, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end

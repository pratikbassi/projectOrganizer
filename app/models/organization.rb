class Organization < ApplicationRecord
  has_many :teams

  validates :name, presence: true, length: { maximum: 100 }
end

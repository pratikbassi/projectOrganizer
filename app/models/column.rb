class Column < ApplicationRecord
  belongs_to :project
  has_many :tickets

  validates :name, presence: true, length: { maximum: 50 }
end

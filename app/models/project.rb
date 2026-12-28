class Project < ApplicationRecord
  include BroadcastsTeamChanges

  DEFAULT_COLUMNS = [ "To Do", "In Progress", "Done" ].freeze

  belongs_to :team
  has_many :columns, -> { order(:position, :id) }
  has_many :tickets

  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  validates :name, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 2_000 }

  after_create :add_default_columns

  def archive
    update!(archived_at: Time.current) unless archived?
  end

  def restore
    update!(archived_at: nil)
  end

  def archived?
    archived_at.present?
  end

  private
    def add_default_columns
      columns.insert_all!(DEFAULT_COLUMNS.each_with_index.map { |name, index|
        { name:, position: (index + 1) * Column::POSITION_GAP }
      })
    end
end

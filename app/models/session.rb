class Session < ApplicationRecord
  MAX_AGE = 30.days

  belongs_to :user

  scope :active, -> { where(created_at: MAX_AGE.ago..) }
  scope :expired, -> { where(created_at: ...MAX_AGE.ago) }

  after_destroy_commit :disconnect

  # Closes open live connections. Browsers reconnect only if they still have access.
  def disconnect
    ActionCable.server.remote_connections.where(current_session: self).disconnect
  end
end

module EmailAddressable
  extend ActiveSupport::Concern

  included do
    normalizes :email_address, with: -> { it.strip.downcase }
    validates :email_address, presence: true, length: { maximum: 254 }
    validates :email_address, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  end
end

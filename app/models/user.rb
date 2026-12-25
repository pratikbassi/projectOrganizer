class User < ApplicationRecord
  include EmailAddressable

  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :memberships, dependent: :destroy
  has_many :teams, through: :memberships

  validates :name, presence: true, length: { maximum: 100 }
  validates :email_address, uniqueness: { message: "already has an account" }
  validates :password, length: { minimum: 10 }, allow_blank: true
  validates :password, presence: true, on: :password_reset
end

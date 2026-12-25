require "test_helper"

Capybara.enable_aria_label = true

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  include ActiveJob::TestHelper

  # Capybara 3.40 can't reset sessions in Chrome 159, which rejects its "*" storage origin.
  driven_by :selenium, using: :headless_firefox, screen_size: [ 1400, 1400 ]

  # Off by default in tests, but the browser has to send a valid token in real use.
  setup { ActionController::Base.allow_forgery_protection = true }
  teardown { ActionController::Base.allow_forgery_protection = false }

  private
    def sign_in(user, password: "correct-horse")
      visit sign_in_path
      fill_in "Email address", with: user.email_address
      fill_in "Password", with: password
      click_on "Sign in"
      assert_text user.name
    end

    # Runs the block, delivers its emails, and opens the link in the last one.
    def open_emailed_link(&block)
      perform_enqueued_jobs(&block)
      url = URI(ActionMailer::Base.deliveries.last.text_part.body.to_s[%r{http://\S+}])
      visit url.request_uri
    end
end

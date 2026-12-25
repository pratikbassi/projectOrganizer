require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # Capybara 3.40 can't reset sessions in Chrome 159, which rejects its "*" storage origin.
  driven_by :selenium, using: :headless_firefox, screen_size: [ 1400, 1400 ]
end

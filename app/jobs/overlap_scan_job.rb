class OverlapScanJob < ApplicationJob
  # The ticket was deleted before the job ran.
  discard_on ActiveJob::DeserializationError
  # A matching ticket was deleted during the scan.
  retry_on ActiveRecord::InvalidForeignKey, attempts: 3

  def perform(ticket)
    OverlapDetector.scan(ticket)
  end
end

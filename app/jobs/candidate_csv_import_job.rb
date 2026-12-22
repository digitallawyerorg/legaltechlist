# Runs "Process Candidates" off the web request: a 600-row Crunchbase file takes hours
# (every row is duplicate-checked and its website fetched), far past the 30 seconds a
# browser request may take on Heroku. The upload is kept as a blob until the job is done.
class CandidateCsvImportJob < ApplicationJob
  queue_as :default

  NOTES = "Triggered from custom CSV candidate import automation".freeze

  def perform(run_id, blob_id, admin_user_id)
    run = PipelineRun.find(run_id)
    blob = ActiveStorage::Blob.find_by(id: blob_id)
    admin_user = AdminUser.find_by(id: admin_user_id)
    return run.mark_failed!("The uploaded CSV is no longer available; upload it again.") unless blob
    return run.mark_failed!("The admin who queued this import no longer exists.") unless admin_user

    blob.open do |file|
      CompanyCandidateImportService.call(file: file, admin_user: admin_user, notes: NOTES, run: run)
    end
  ensure
    blob&.purge
  end
end

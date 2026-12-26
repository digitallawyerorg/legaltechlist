# Replaces the seeded account's password with a random one nobody holds. The row stays:
# proposals reference it, and its sign-in history is needed for review.
class DisableDefaultAdminUser < ActiveRecord::Migration[8.0]
  class MigrationAdminUser < ActiveRecord::Base
    self.table_name = "admin_users"
  end

  def up
    MigrationAdminUser.where("lower(email) = ?", "admin@example.com").find_each do |admin|
      admin.update_columns(
        encrypted_password: Devise::Encryptor.digest(AdminUser, SecureRandom.hex(32)),
        reset_password_token: nil, reset_password_sent_at: nil, remember_created_at: nil,
        updated_at: Time.current
      )
    end
  end

  def down; end
end

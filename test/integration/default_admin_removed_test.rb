require "test_helper"
require Rails.root.join("db/migrate/20261226230000_disable_default_admin_user")

class DefaultAdminRemovedTest < ActionDispatch::IntegrationTest
  DEFAULT = { email: "admin@example.com", password: "password" }.freeze

  def create_default_admin
    AdminUser.create!(**DEFAULT, password_confirmation: DEFAULT[:password], sign_in_count: 3)
  end

  def sign_in_with(credentials)
    post admin_user_session_path, params: { admin_user: credentials }
  end

  def disable_default_admin
    ActiveRecord::Migration.suppress_messages { DisableDefaultAdminUser.new.up }
  end

  def issue_access(admin)
    Mcp::OauthTokens.issue_access(subject: admin, resource: "r", issuer: "i")
  end

  def verify(token)
    Mcp::OauthTokens.verify(token, type: "access", resource: "r", issuer: "i")
  end

  test "default login and its open session stop working, other admins are untouched" do
    admin = create_default_admin
    other_password = admin_users(:one).encrypted_password
    sign_in_with(DEFAULT)
    get custom_admin_companies_path
    assert_response :success

    disable_default_admin

    get custom_admin_companies_path
    assert_redirected_to new_admin_user_session_path
    sign_in_with(DEFAULT)
    get custom_admin_companies_path
    assert_redirected_to new_admin_user_session_path
    assert_equal 4, admin.reload.sign_in_count
    assert_equal other_password, admin_users(:one).reload.encrypted_password
  end

  test "seeds create no admin" do
    assert_no_difference("AdminUser.count") { load Rails.root.join("db/seeds.rb") }
  end

  test "connector tokens end when the password changes or the account is deleted" do
    admin = create_default_admin
    token = issue_access(admin)
    assert verify(token)
    disable_default_admin
    assert_nil verify(token)

    token = issue_access(admin.reload)
    assert verify(token)
    admin.destroy!
    assert_nil verify(token)
  end

  test "tokens issued before tokens were tied to credentials are refused" do
    legacy = Mcp::OauthTokens.encode("typ" => "access", "sub" => admin_users(:one).id.to_s,
                                     "aud" => "r", "iss" => "i", "exp" => 1.hour.from_now.to_i)
    assert_nil verify(legacy)
  end

  test "sessions from before the epoch are signed out" do
    admin = admin_users(:one)
    old_salt = admin.encrypted_password[0, 29]
    assert_nil AdminUser.serialize_from_session(admin.to_key, old_salt)
    assert_equal admin, AdminUser.serialize_from_session(admin.to_key, admin.authenticatable_salt)
  end
end

class AdminUser < ActiveRecord::Base
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable and :omniauthable
  devise :database_authenticatable, 
         :recoverable, :rememberable, :trackable, :validatable

  # Part of every admin session and connector token. Bump it to sign everyone out.
  SESSION_EPOCH = "2026-12-27".freeze

  # Devise compares this on every request, so a new password or epoch ends the session.
  def authenticatable_salt
    salt = super
    "#{salt}:#{SESSION_EPOCH}" if salt
  end

  # Ties a stateless connector token to the credentials it was issued under.
  def token_fingerprint
    OpenSSL::HMAC.hexdigest("SHA256", Mcp::OauthTokens.secret, "admin-token:#{id}:#{authenticatable_salt}")
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[id email created_at updated_at last_sign_in_at sign_in_count 
       current_sign_in_at last_sign_in_ip current_sign_in_ip]
  end
end

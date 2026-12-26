namespace :admin do
  desc "Create an admin account from ADMIN_EMAIL and ADMIN_PASSWORD"
  task create: :environment do
    password = ENV.fetch("ADMIN_PASSWORD")
    admin = AdminUser.create!(email: ENV.fetch("ADMIN_EMAIL"), password: password, password_confirmation: password)
    puts "Created admin #{admin.email}"
  end
end

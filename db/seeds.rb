admin = User.find_or_initialize_by(email: "admin@treasury.local")
admin.password = "password123" if admin.new_record?
admin.admin = true
admin.save!

user = User.find_or_initialize_by(email: "user@treasury.local")
user.password = "password123" if user.new_record?
user.admin = false
user.save!

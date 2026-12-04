org = Organization.find_or_create_by!(name: "Default Company")

{
  "admin@treasury.local" => "admin",
  "checker@treasury.local" => "checker",
  "maker@treasury.local" => "maker",
  "auditor@treasury.local" => "auditor"
}.each do |email, role|
  user = org.users.find_or_initialize_by(email: email)
  user.password = "password123" if user.new_record?
  user.role = role
  user.save!
end

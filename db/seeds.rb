# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "🌱 Starting seed process..."

# Clear existing data in development environment
if Rails.env.development?
  puts "🧹 Cleaning existing data..."
  # Clear in proper order to handle foreign key constraints
  CreditTransaction.destroy_all
  BundleCreditBalance.destroy_all
  BundlePurchase.destroy_all
  Bundle.destroy_all
  Booking.destroy_all
  Student.destroy_all
  Profile.destroy_all
  User.destroy_all
end

# Helper method to create users with profiles
def create_user_with_profile(email, password, profile_attributes)
  user = User.find_or_create_by!(email: email) do |u|
    u.password = password
    u.password_confirmation = password
  end

  profile = user.profiles.find_or_create_by!(email: email) do |p|
    profile_attributes.each { |key, value| p.send("#{key}=", value) }
  end

  [ user, profile ]
end

# 1. Create Admin User and Profile
puts "👑 Creating admin user..."
admin_user, admin_profile = create_user_with_profile(
  "admin@example.com",
  "password123",
  {
    profile_type: Profile::ADMIN,
    first_name: "Admin",
    last_name: "User",
    phone_number: "+1-555-0001"
  }
)

# 2. Create Parent User and Profile
puts "👨‍👩‍👧‍👦 Creating parent user..."
parent_user, parent_profile = create_user_with_profile(
  "parent@example.com",
  "password123",
  {
    profile_type: Profile::PARENT,
    first_name: "John",
    last_name: "Smith",
    phone_number: "+1-555-0002",
    street_address: "123 Main Street",
    city: "Springfield",
    state: "IL",
    zip_code: "62701",
    intro_paragraph: "I'm a parent looking for quality music education for my children. I believe music is an important part of a well-rounded education."
  }
)

# 3. Create Teacher Users and Profiles
puts "🎵 Creating teacher users..."

teacher_data = [
  {
    email: "teacher1@example.com",
    first_name: "Sarah",
    last_name: "Johnson",
    phone_number: "+1-555-0003",
    instruments_taught: [ "Piano", "Voice" ],
    age_groups_taught: [ "4-7", "8-11", "12-15" ],
    introduction: "I'm a passionate piano and voice instructor with over 10 years of experience teaching students of all ages. I believe in making music fun and accessible while building strong foundational skills.",
    teaching_method: "I use a combination of classical and contemporary methods, focusing on proper technique while incorporating students' favorite songs to keep them engaged and motivated."
  },
  {
    email: "teacher2@example.com",
    first_name: "Michael",
    last_name: "Rodriguez",
    phone_number: "+1-555-0004",
    instruments_taught: [ "Guitar", "Drums" ],
    age_groups_taught: [ "8-11", "12-15", "16+" ],
    introduction: "Rock and jazz enthusiast with 15 years of teaching experience. I specialize in guitar and drums, helping students develop their own musical style while mastering the fundamentals.",
    teaching_method: "My approach focuses on learning through playing. Students learn theory and technique by playing songs they love, building confidence and skills simultaneously."
  },
  {
    email: "teacher3@example.com",
    first_name: "Emily",
    last_name: "Chen",
    phone_number: "+1-555-0005",
    instruments_taught: [ "Violin/Viola", "Cello" ],
    age_groups_taught: [ "4-7", "8-11", "12-15", "16+" ],
    introduction: "Classically trained violinist and cellist with a Master's degree in Music Performance. I have 12 years of experience teaching strings to students from beginner to advanced levels.",
    teaching_method: "I emphasize proper posture, bow technique, and musical expression. My lessons are structured but flexible, adapting to each student's learning pace and musical interests."
  },
  {
    email: "teacher4@example.com",
    first_name: "David",
    last_name: "Thompson",
    phone_number: "+1-555-0006",
    instruments_taught: [ "Trumpet", "Trombone", "Flute" ],
    age_groups_taught: [ "8-11", "12-15", "16+" ],
    introduction: "Professional wind instrument performer and educator with 20 years of experience in both jazz and classical music. I've performed with various orchestras and jazz ensembles.",
    teaching_method: "I focus on breath control, embouchure development, and musical phrasing. Students learn through a mix of scales, etudes, and repertoire pieces that challenge and inspire them."
  }
]

teacher_data.each_with_index do |data, index|
  teacher_user, teacher_profile = create_user_with_profile(
    data[:email],
    "password123",
    {
      profile_type: Profile::TEACHER,
      first_name: data[:first_name],
      last_name: data[:last_name],
      phone_number: data[:phone_number],
      instruments_taught: data[:instruments_taught],
      age_groups_taught: data[:age_groups_taught],
      online_lessons: true,
      teaching_availability: [
        {
          "day" => "Monday",
          "start_time" => "09:00",
          "end_time" => "17:00"
        },
        {
          "day" => "Wednesday",
          "start_time" => "10:00",
          "end_time" => "18:00"
        },
        {
          "day" => "Friday",
          "start_time" => "14:00",
          "end_time" => "20:00"
        },
        {
          "day" => "Saturday",
          "start_time" => "09:00",
          "end_time" => "15:00"
        }
      ],
      introduction: data[:introduction],
      teaching_method: data[:teaching_method]
    }
  )
  puts "  ✅ Created teacher: #{data[:first_name]} #{data[:last_name]}"
end

# 4. Create Sample Students for the Parent Profile
puts "🎓 Creating sample students..."

students_data = [
  {
    email: "student1@example.com",
    first_name: "Emma",
    last_name: "Smith",
    date_of_birth: Date.new(2015, 3, 15), # 9 years old
    instruments_of_interest: [ "Piano" ],
    playing_level: "beginner",
    time_zone: "America/Chicago",
    learning_goals: "I want to learn to play my favorite Disney songs on the piano!"
  },
  {
    email: "student2@example.com",
    first_name: "Lucas",
    last_name: "Smith",
    date_of_birth: Date.new(2012, 8, 22), # 12 years old
    instruments_of_interest: [ "Guitar", "Drums" ],
    playing_level: "intermediate",
    time_zone: "America/Chicago",
    learning_goals: "I want to start a band with my friends and learn rock music!"
  }
]

students_data.each do |student_data|
  student = Student.find_or_create_by!(email: student_data[:email]) do |s|
    s.password = "password123"
    s.password_confirmation = "password123"
    s.first_name = student_data[:first_name]
    s.last_name = student_data[:last_name]
    s.profile = parent_profile
    s.date_of_birth = student_data[:date_of_birth]
    s.instruments_of_interest = student_data[:instruments_of_interest]
    s.playing_level = student_data[:playing_level]
    s.time_zone = student_data[:time_zone]
    s.learning_goals = student_data[:learning_goals]
    s.preferred_class_times = [
      {
        "day" => "Tuesday",
        "start_time" => "16:00",
        "end_time" => "17:00"
      },
      {
        "day" => "Thursday",
        "start_time" => "16:30",
        "end_time" => "17:30"
      },
      {
        "day" => "Saturday",
        "start_time" => "10:00",
        "end_time" => "11:00"
      }
    ]
  end
  puts "  ✅ Created student: #{student_data[:first_name]} #{student_data[:last_name]}"
end

# 5. Create Bundles for Each Teacher
puts "📦 Creating bundles for teachers..."

# Helper method to create bundles for a teacher
def create_bundles_for_teacher(teacher_profile, bundles_data)
  bundles_data.each do |bundle_data|
    bundle = Bundle.find_or_create_by!(
      profile: teacher_profile,
      name: bundle_data[:name]
    ) do |b|
      b.duration_value = bundle_data[:duration_value]
      b.duration_unit = bundle_data[:duration_unit]
      b.price = bundle_data[:price]
      b.credits = bundle_data[:credits]
      b.description = bundle_data[:description]
      b.instruments = bundle_data[:instruments] if bundle_data[:instruments]
    end
    instruments_text = bundle_data[:instruments] ? " - Instruments: #{bundle_data[:instruments].join(', ')}" : ""
    puts "    ✅ Created bundle: #{bundle_data[:name]} (#{bundle_data[:credits]} credits, $#{bundle_data[:price]})#{instruments_text}"
  end
end

# Find teacher profiles
sarah_profile = Profile.find_by(email: "teacher1@example.com")
michael_profile = Profile.find_by(email: "teacher2@example.com")
emily_profile = Profile.find_by(email: "teacher3@example.com")
david_profile = Profile.find_by(email: "teacher4@example.com")

# Sarah Johnson - Piano & Voice Teacher
puts "  🎹 Creating bundles for Sarah Johnson (Piano & Voice)..."
sarah_bundles = [
  {
    name: "Beginner Piano Foundations",
    duration_value: 4,
    duration_unit: "weeks",
    price: 120.00,
    credits: 4,
    description: "Perfect for new piano students! Learn basic finger positioning, simple melodies, and fundamental music reading skills. Includes practice exercises and beginner-friendly songs.",
    instruments: [ "piano" ]
  },
  {
    name: "Voice & Piano Combo Package",
    duration_value: 6,
    duration_unit: "weeks",
    price: 200.00,
    credits: 6,
    description: "Combine voice training with piano accompaniment skills. Learn proper breathing techniques, vocal exercises, and how to accompany yourself on piano.",
    instruments: [ "piano", "voice" ]
  },
  {
    name: "Piano Intensive Month",
    duration_value: 1,
    duration_unit: "months",
    price: 350.00,
    credits: 8,
    description: "Accelerated piano learning with twice-weekly lessons. Covers technique, theory, and repertoire. Perfect for motivated students wanting rapid progress."
    # This one has no instruments specified intentionally
  }
]
create_bundles_for_teacher(sarah_profile, sarah_bundles)

# Michael Rodriguez - Guitar & Drums Teacher
puts "  🎸 Creating bundles for Michael Rodriguez (Guitar & Drums)..."
michael_bundles = [
  {
    name: "Rock Guitar Basics",
    duration_value: 6,
    duration_unit: "weeks",
    price: 180.00,
    credits: 6,
    description: "Learn essential rock guitar techniques including power chords, basic riffs, and rhythm patterns. Play songs by your favorite rock bands while building solid fundamentals.",
    instruments: [ "guitar" ]
  },
  {
    name: "Drum Beat Fundamentals",
    duration_value: 4,
    duration_unit: "weeks",
    price: 140.00,
    credits: 4,
    description: "Master basic drum beats, fills, and coordination exercises. Learn rock, pop, and jazz rhythms while developing proper stick technique and timing.",
    instruments: [ "drums" ]
  },
  {
    name: "Guitar & Drums Combo",
    duration_value: 8,
    duration_unit: "weeks",
    price: 280.00,
    credits: 8,
    description: "Learn both guitar and drums to become a well-rounded musician. Understand how rhythm and melody work together in a band setting.",
    instruments: [ "guitar", "drums" ]
  },
  {
    name: "Advanced Rock Performance",
    duration_value: 3,
    duration_unit: "months",
    price: 450.00,
    credits: 12,
    description: "Advanced techniques for experienced players. Learn complex solos, advanced drumming patterns, and performance skills. Prepare for band auditions or performances."
    # This one has no instruments specified - could be either guitar or drums
  }
]
create_bundles_for_teacher(michael_profile, michael_bundles)

# Emily Chen - Violin/Viola & Cello Teacher
puts "  🎻 Creating bundles for Emily Chen (Violin/Viola & Cello)..."
emily_bundles = [
  {
    name: "String Instrument Starter",
    duration_value: 5,
    duration_unit: "weeks",
    price: 175.00,
    credits: 5,
    description: "Introduction to violin, viola, or cello. Learn proper posture, bow hold, and basic fingering. Perfect for choosing which string instrument suits you best.",
    instruments: [ "violin_viola", "cello" ]
  },
  {
    name: "Classical Technique Building",
    duration_value: 8,
    duration_unit: "weeks",
    price: 240.00,
    credits: 8,
    description: "Develop classical string technique with scales, etudes, and beginner repertoire. Focus on intonation, bow technique, and musical expression."
    # This one has no instruments specified - general technique
  },
  {
    name: "Chamber Music Preparation",
    duration_value: 2,
    duration_unit: "months",
    price: 400.00,
    credits: 10,
    description: "Advanced students prepare chamber music pieces. Learn ensemble skills, advanced techniques, and performance interpretation for recitals or competitions.",
    instruments: [ "violin_viola", "cello" ]
  }
]
create_bundles_for_teacher(emily_profile, emily_bundles)

# David Thompson - Wind Instruments Teacher
puts "  🎺 Creating bundles for David Thompson (Trumpet, Trombone, Flute)..."
david_bundles = [
  {
    name: "Brass Fundamentals",
    duration_value: 6,
    duration_unit: "weeks",
    price: 165.00,
    credits: 6,
    description: "Master the basics of trumpet or trombone playing. Learn proper breathing, embouchure, and basic scales. Great preparation for school band programs.",
    instruments: [ "trumpet", "trombone" ]
  },
  {
    name: "Flute Technique & Tone",
    duration_value: 4,
    duration_unit: "weeks",
    price: 120.00,
    credits: 4,
    description: "Develop beautiful flute tone and technique. Focus on breath control, finger dexterity, and musical phrasing with classical and contemporary pieces.",
    instruments: [ "flute" ]
  },
  {
    name: "Jazz Wind Ensemble",
    duration_value: 10,
    duration_unit: "weeks",
    price: 320.00,
    credits: 10,
    description: "Learn jazz techniques for wind instruments. Study improvisation, jazz scales, and classic jazz repertoire. Perfect for students interested in jazz band or performance.",
    instruments: [ "trumpet", "trombone", "flute" ]
  },
  {
    name: "Wind Instrument Intensive",
    duration_value: 3,
    duration_unit: "months",
    price: 480.00,
    credits: 12,
    description: "Comprehensive wind instrument training covering classical and jazz styles. Advanced technique, performance preparation, and audition skills for serious students."
    # This one has no instruments specified - general wind technique
  }
]
create_bundles_for_teacher(david_profile, david_bundles)

puts ""
puts "🎉 Seed process completed successfully!"
puts ""
puts "📊 Summary:"
puts "  • 1 Admin user created (admin@example.com)"
puts "  • 1 Parent user created (parent@example.com)"
puts "  • 4 Teacher users created (teacher1-4@example.com)"
puts "  • 2 Students created under the parent profile"
puts "  • 13 Bundles created across all teachers:"
puts "    - Sarah Johnson (Piano & Voice): 3 bundles (2 with instruments)"
puts "    - Michael Rodriguez (Guitar & Drums): 4 bundles (3 with instruments)"
puts "    - Emily Chen (Violin/Viola & Cello): 3 bundles (2 with instruments)"
puts "    - David Thompson (Wind Instruments): 4 bundles (3 with instruments)"
puts "  • 🎵 Total: 10 bundles with instruments, 3 without (for testing filtering)"
puts ""
puts "🔑 All users have password: 'password123'"
puts ""
puts "🧪 You can now test the application with these accounts!"

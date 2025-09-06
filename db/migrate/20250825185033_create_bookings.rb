class CreateBookings < ActiveRecord::Migration[7.2]
  def change
    create_table :bookings, id: :uuid do |t|
      t.references :student, null: false, foreign_key: true, type: :uuid
      t.references :teacher_profile, null: false, type: :uuid
      t.datetime :scheduled_at, null: false
      t.integer :duration_minutes, null: false
      t.integer :status, default: 0, null: false
      t.text :notes
      t.text :teacher_notes
      t.text :decline_reason
      t.integer :price_cents
      t.string :time_zone, null: false
      t.string :google_calendar_event_id

      t.timestamps
    end

    # Add foreign key for teacher_profile manually since it references profiles table
    add_foreign_key :bookings, :profiles, column: :teacher_profile_id

    # Add indexes for performance
    add_index :bookings, :status
    add_index :bookings, :scheduled_at
    add_index :bookings, [ :student_id, :status ]
    add_index :bookings, [ :teacher_profile_id, :status ]
    add_index :bookings, :google_calendar_event_id
  end
end

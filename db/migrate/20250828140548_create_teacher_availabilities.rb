class CreateTeacherAvailabilities < ActiveRecord::Migration[7.2]
  def change
    create_table :teacher_availabilities, id: :uuid do |t|
      t.references :teacher_profile, null: false, foreign_key: { to_table: :profiles }, type: :uuid
      t.datetime :start_time, null: false
      t.datetime :end_time, null: false
      t.boolean :is_recurring, default: false, null: false
      t.jsonb :recurrence_pattern, default: {}, null: false
      t.integer :max_bookings, default: 1, null: false
      t.integer :status, default: 0, null: false
      t.string :google_calendar_event_id
      t.text :notes

      t.timestamps
    end

    # Add indexes for performance (teacher_profile_id index already created by add_reference)
    add_index :teacher_availabilities, :status
    add_index :teacher_availabilities, [ :start_time, :end_time ]
    add_index :teacher_availabilities, [ :teacher_profile_id, :status ]
    add_index :teacher_availabilities, :google_calendar_event_id
  end
end

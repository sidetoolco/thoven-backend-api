class AddTeacherAvailabilityToBookings < ActiveRecord::Migration[7.2]
  def change
    add_reference :bookings, :teacher_availability, null: true, foreign_key: true, type: :uuid
    add_index :bookings, [ :teacher_availability_id, :status ]
  end
end

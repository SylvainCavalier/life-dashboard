require "test_helper"

class CrmProfileTest < ActiveSupport::TestCase
  def profile(**attrs)
    CrmProfile.create!(contact: Contact.create!(first_name: "Paul"), **attrs)
  end

  test "a past appointment becomes the last contact" do
    today = Date.new(2026, 11, 27)
    past = profile(next_appointment_on: today - 2, last_contact_on: today - 30, last_contact_method: "email")
    current = profile(next_appointment_on: today)
    future = profile(next_appointment_on: today + 3)

    assert_equal 1, CrmProfile.roll_past_appointments!(today)

    past.reload
    assert_equal today - 2, past.last_contact_on
    assert_nil past.next_appointment_on
    assert_equal "email", past.last_contact_method
    assert_equal today, current.reload.next_appointment_on
    assert_equal today + 3, future.reload.next_appointment_on
  end

  test "the last contact never goes back in time" do
    today = Date.new(2026, 11, 27)
    record = profile(next_appointment_on: today - 10, last_contact_on: today - 1)

    CrmProfile.roll_past_appointments!(today)

    assert_equal today - 1, record.reload.last_contact_on
    assert_nil record.next_appointment_on
  end
end

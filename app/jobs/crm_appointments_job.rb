# Chaque nuit, les prochains rendez-vous passes du CRM deviennent le dernier contact
# (aussi fait a l'ouverture de la page CRM, pour un serveur qui n'aurait pas tourne).
class CrmAppointmentsJob < ApplicationJob
  queue_as :default

  def perform
    CrmProfile.roll_past_appointments!
  end
end

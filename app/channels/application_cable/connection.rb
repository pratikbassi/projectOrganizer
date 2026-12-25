module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_session

    def connect
      self.current_session = Session.active.find_by(id: cookies.signed[:session_id]) || reject_unauthorized_connection
    end
  end
end

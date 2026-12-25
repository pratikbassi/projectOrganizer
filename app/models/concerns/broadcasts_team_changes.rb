# Tells a team's open browsers which list changed. They refetch it through the API, so
# broadcasts stay small and never carry data that a recipient isn't allowed to see.
module BroadcastsTeamChanges
  extend ActiveSupport::Concern

  included do
    after_commit { TeamChannel.broadcast_to(team, { changed: model_name.plural }) }
  end
end

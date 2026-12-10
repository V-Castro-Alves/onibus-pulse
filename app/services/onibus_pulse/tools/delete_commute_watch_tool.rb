# frozen_string_literal: true

module OnibusPulse
  module Tools
    class DeleteCommuteWatchTool < RubyLLM::Tool
      description "Delete one of the user's pinned commutes (CommuteWatch) by its ID."
      parameters do
        integer :id, description: "ID of the CommuteWatch to remove (from ListCommuteWatchesTool)"
      end

      def initialize(user: nil)
        super()
        @user = user
      end

      def execute(id:)
        return { status: "error", errors: [ "Sign in required to delete commutes" ] } unless @user

        watch = @user.commute_watches.find_by(id: id)
        return { status: "error", errors: [ "Commute watch ##{id} not found" ] } unless watch

        watch.destroy!
        {
          status: "deleted",
          id: watch.id,
          label: watch.label,
          route_id: watch.route_id
        }
      end
    end
  end
end

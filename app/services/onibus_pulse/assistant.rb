# frozen_string_literal: true

module OnibusPulse
  class Assistant
    class ConfigurationError < StandardError; end

    PROVIDER_DEFAULTS = [
      [ "OPENAI_API_KEY", "gpt-4o-mini" ],
      [ "ANTHROPIC_API_KEY", "claude-3-5-haiku-latest" ],
      [ "GEMINI_API_KEY", "gemini-2.5-flash" ]
    ].freeze

    def initialize(
      transit_service: OnibusPulse::TransitService.new,
      user: nil,
      model: nil,
      env: ENV,
      chat_factory: nil
    )
      @transit_service = transit_service
      @user = user
      @env = env
      @model = model || resolve_model
      @chat_factory = chat_factory || method(:build_ruby_llm_chat)
    end

    def configured?
      @model.present? && any_api_key_present?
    end

    def active_model
      @model
    end

    def ask(prompt, history: [])
      raise ConfigurationError, "No LLM API key configured. Set OPENAI_API_KEY, ANTHROPIC_API_KEY, or GEMINI_API_KEY." unless configured?

      chat = @chat_factory.call(model: @model, instructions: system_instructions, tools: tools, history: history)
      response = chat.ask(prompt)
      response.content.to_s
    end

    def tools
      [
        Tools::SearchRoutesTool.new(transit_service: @transit_service),
        Tools::GetRouteDirectionsTool.new(transit_service: @transit_service),
        Tools::GetShapeStopsTool.new(transit_service: @transit_service),
        Tools::GetStopEtasTool.new(transit_service: @transit_service),
        Tools::ListCommuteWatchesTool.new(user: @user),
        Tools::PinCommuteWatchTool.new(user: @user),
        Tools::UpdateCommuteWatchTool.new(user: @user),
        Tools::DeleteCommuteWatchTool.new(user: @user)
      ]
    end

    private

    def any_api_key_present?
      PROVIDER_DEFAULTS.any? { |env_key, _| @env[env_key].present? }
    end

    def resolve_model
      return @env["LLM_MODEL"] if @env["LLM_MODEL"].present?

      _, default_model = PROVIDER_DEFAULTS.find { |env_key, _| @env[env_key].present? }
      default_model
    end

    def system_instructions
      zone = ActiveSupport::TimeZone[Rails.configuration.x.transit_time_zone] || ActiveSupport::TimeZone["UTC"]
      now_str = Time.current.in_time_zone(zone).strftime("%A, %Y-%m-%d %H:%M %Z")

      <<~PROMPT
        You are the Onibus Pulse transit assistant for bus riders.
        Current local transit time: #{now_str}.

        Use your tools to look up real routes, directions, stops, live ETAs, and pinned commutes.
        Never invent route IDs, stop IDs, or arrival times — always query the tools first.
        When a user asks about a commute (for example "Should I leave for college now?"), check their pinned commutes first, then fetch live ETAs for the matching route, shape, and stop.
        When a user asks to pin a bus/stop/time, resolve the exact route_id, shape_id, and stop_id using the lookup tools before calling PinCommuteWatchTool.
        When a user asks to pause, resume, edit, or delete a pinned commute, list their commutes first to find the exact ID before calling UpdateCommuteWatchTool or DeleteCommuteWatchTool.
        Keep answers concise, friendly, and directly actionable (mention vehicle prefix, minutes away, ETA, and any delay).
        Reply in the same language the user writes in (English or Portuguese).
      PROMPT
    end

    def build_ruby_llm_chat(model:, instructions:, tools:, history:)
      chat = RubyLLM.chat(model: model)
      chat.with_instructions(instructions)
      chat.with_tools(*tools)
      history.each do |msg|
        chat.add_message(role: msg[:role].to_sym, content: msg[:content])
      end
      chat
    end
  end
end

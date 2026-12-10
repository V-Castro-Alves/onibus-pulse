# frozen_string_literal: true

require "test_helper"

module OnibusPulse
  class AssistantTest < ActiveSupport::TestCase
    test "detects configured provider and default model from environment" do
      unconfigured = Assistant.new(env: {})
      assert_not unconfigured.configured?
      assert_raises(Assistant::ConfigurationError) { unconfigured.ask("Next bus?") }

      gemini = Assistant.new(env: { "GEMINI_API_KEY" => "test-key" })
      assert gemini.configured?
      assert_equal "gemini-2.5-flash", gemini.active_model

      custom = Assistant.new(env: { "OPENAI_API_KEY" => "sk-test", "LLM_MODEL" => "gpt-4.1-mini" })
      assert custom.configured?
      assert_equal "gpt-4.1-mini", custom.active_model
    end

    test "attaches all 8 transit tools and forwards prompt and history to chat" do
      captured = {}
      fake_response = Struct.new(:content).new("Line 0041 (#2601) arrives in 5 min.")
      fake_chat = Object.new
      fake_chat.define_singleton_method(:ask) do |prompt|
        captured[:prompt] = prompt
        fake_response
      end

      assistant = Assistant.new(
        env: { "OPENAI_API_KEY" => "sk-test" },
        chat_factory: ->(model:, instructions:, tools:, history:) {
          captured[:model] = model
          captured[:instructions] = instructions
          captured[:tools] = tools
          captured[:history] = history
          fake_chat
        }
      )

      reply = assistant.ask("When is the next 0041?", history: [ { role: "user", content: "Hi" } ])

      assert_equal "Line 0041 (#2601) arrives in 5 min.", reply
      assert_equal "gpt-4o-mini", captured[:model]
      assert_equal 8, captured[:tools].size
      assert_equal 1, captured[:history].size
      assert_includes captured[:instructions], "Onibus Pulse transit assistant"
    end
  end
end

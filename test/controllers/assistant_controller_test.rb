# frozen_string_literal: true

require "test_helper"

class AssistantControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user
    sign_in_as(@user)
  end

  test "GET /assistant renders chat interface with markdown formatting and clean copy" do
    @user.assistant_messages.create!(
      role: "assistant",
      content: "**Linha 0041** (`#4108`)\n\n- Chega em 4 min\n- No horário"
    )

    get assistant_path
    assert_response :success
    assert_select ".assistant-screen[data-controller='assistant-chat']"
    assert_select "h1.screen-title", "Assistente IA de Transporte"
    assert_select "#assistant_form"
    assert_select ".chat-bubble.assistant strong", "Linha 0041"
    assert_select ".chat-bubble.assistant code.chat-inline-code", "#4108"
    assert_select ".chat-bubble.assistant ul.chat-list li", 2
    assert_not_includes response.body, "OPENAI_API_KEY"
  end

  test "POST /assistant returns 422 on blank prompt" do
    post assistant_path, params: { prompt: "   " }, as: :json
    assert_response :unprocessable_entity
  end

  test "POST /assistant returns 503 when no LLM API key is configured" do
    original_keys = %w[OPENAI_API_KEY ANTHROPIC_API_KEY GEMINI_API_KEY].index_with { |k| ENV[k] }
    %w[OPENAI_API_KEY ANTHROPIC_API_KEY GEMINI_API_KEY].each { |k| ENV.delete(k) }

    post assistant_path, params: { prompt: "Next bus?" }, as: :json
    assert_response :service_unavailable
  ensure
    original_keys.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
  end

  test "DELETE /assistant clears conversation history" do
    @user.assistant_messages.create!(role: "user", content: "Hi")
    @user.assistant_messages.create!(role: "assistant", content: "Hello!")

    assert_difference("AssistantMessage.count", -2) do
      delete assistant_path
    end
    assert_redirected_to assistant_path
  end

  test "POST /assistant persists user and assistant messages and returns Turbo Stream and JSON" do
    fake_assistant = Object.new
    fake_assistant.define_singleton_method(:configured?) { true }
    fake_assistant.define_singleton_method(:active_model) { "gpt-4o-mini" }
    fake_assistant.define_singleton_method(:ask) { |_prompt, history:| "Line 0041 arrives in 4 min." }

    original_new = OnibusPulse::Assistant.method(:new)
    OnibusPulse::Assistant.define_singleton_method(:new) { |**| fake_assistant }

    begin
      assert_difference("AssistantMessage.count", 2) do
        post assistant_path, params: { prompt: "Next 0041?" }, as: :turbo_stream
      end
      assert_response :success
      assert_includes response.body, "Line 0041 arrives in 4 min."

      post assistant_path, params: { prompt: "And after that?" }, as: :json
      assert_response :ok
      body = JSON.parse(response.body)
      assert_equal "Line 0041 arrives in 4 min.", body["reply"]
      assert_equal "gpt-4o-mini", body["model"]
    ensure
      OnibusPulse::Assistant.define_singleton_method(:new, original_new)
    end
  end

  test "POST /assistant returns 502 on unexpected LLM failure" do
    broken_assistant = Object.new
    broken_assistant.define_singleton_method(:ask) { |*| raise StandardError, "Provider timeout" }

    original_new = OnibusPulse::Assistant.method(:new)
    OnibusPulse::Assistant.define_singleton_method(:new) { |**| broken_assistant }

    begin
      post assistant_path, params: { prompt: "Next bus?" }, as: :json
      assert_response :bad_gateway
      assert_includes JSON.parse(response.body)["error"], "Provider timeout"
    ensure
      OnibusPulse::Assistant.define_singleton_method(:new, original_new)
    end
  end
end

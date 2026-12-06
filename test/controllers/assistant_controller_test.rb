# frozen_string_literal: true

require "test_helper"

class AssistantControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user
    sign_in_as(@user)
  end

  test "GET /assistant renders chat interface" do
    get assistant_path
    assert_response :success
    assert_select ".screen-title", "Transit AI Assistant"
    assert_select "#assistant_form"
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
end

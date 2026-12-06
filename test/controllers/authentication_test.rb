# frozen_string_literal: true

require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  test "user can sign up, sign out, and sign back in" do
    assert_difference("User.count", 1) do
      post registration_path, params: {
        user: {
          name: "Vitor",
          email_address: "Vitor@Example.com",
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end
    assert_redirected_to root_path
    assert_equal "vitor@example.com", User.last.email_address

    delete session_path
    assert_redirected_to root_path

    # Unauthenticated user is redirected from protected commute watch creation
    get new_commute_watch_path(route_id: "0041", shape_id: "0041-0", stop_id: "2553")
    assert_redirected_to new_session_path

    # Sign back in
    post session_path, params: { email_address: "vitor@example.com", password: "password123" }
    assert_response :redirect

    # Invalid password rejected
    delete session_path
    post session_path, params: { email_address: "vitor@example.com", password: "wrongpassword" }
    assert_redirected_to new_session_path
  end

  test "users cannot edit or delete another user's commute watches" do
    alice = create_user(email: "alice@example.com")
    bob = create_user(email: "bob@example.com")
    alice_watch = alice.commute_watches.create!(
      label: "Alice College",
      route_id: "0041",
      shape_id: "0041-0",
      stop_id: "2553",
      target_time: "07:30",
      days_of_week: "1,2,3,4,5"
    )

    sign_in_as(bob)
    get edit_commute_watch_path(alice_watch)
    assert_response :not_found

    delete commute_watch_path(alice_watch)
    assert_response :not_found
    assert CommuteWatch.exists?(alice_watch.id)
  end
end

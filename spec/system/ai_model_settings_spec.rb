# frozen_string_literal: true

require_relative "../plugin_helper"

RSpec.describe "Process Manager AI model settings" do
  fab!(:admin)

  let(:settings_page) { PageObjects::Pages::AdminSiteSettings.new }

  it "lets admins choose a model from the selected type and provider" do
    sign_in(admin)
    settings_page.visit_filtered_plugin_setting("process_manager_ai")

    expect(settings_page).to have_enum_value(
      "process_manager_ai_model_type",
      "language_model",
      text: "Language model",
    )
    expect(settings_page).to have_enum_value("process_manager_ai_language_model_provider", "OpenAI")
    expect(settings_page).to have_enum_value(
      "process_manager_ai_openai_language_model",
      "gpt-4o-mini",
    )
    expect(page).to have_no_css(
      settings_page.setting_row_selector("process_manager_ai_decision_model_provider"),
    )

    settings_page.select_enum_value("process_manager_ai_openai_language_model", "gpt-6.2-sol")
    settings_page.save_setting("process_manager_ai_language_model_provider")
    page.refresh
    expect(settings_page).to have_enum_value(
      "process_manager_ai_openai_language_model",
      "gpt-6.2-sol",
    )

    settings_page.select_enum_value("process_manager_ai_model_type", "decision_model")
    settings_page.save_setting("process_manager_ai_model_type")
    expect(settings_page).to have_enum_value(
      "process_manager_ai_openai_decision_model",
      "gpt-6-luna",
    )
    expect(page).to have_no_css(
      settings_page.setting_row_selector("process_manager_ai_language_model_provider"),
    )

    settings_page.select_enum_value("process_manager_ai_decision_model_provider", "TypeSafe")
    settings_page.save_setting("process_manager_ai_decision_model_provider")
    page.refresh

    expect(settings_page).to have_enum_value(
      "process_manager_ai_model_type",
      "decision_model",
      text: "Decision model",
    )
    expect(settings_page).to have_enum_value(
      "process_manager_ai_decision_model_provider",
      "TypeSafe",
    )
    expect(settings_page).to have_enum_value(
      "process_manager_ai_typesafe_decision_model",
      "jev-latest",
    )
    expect(page).to have_no_css(
      settings_page.setting_row_selector("process_manager_ai_openai_decision_model"),
    )
  end
end

# frozen_string_literal: true

require_relative "../plugin_helper"

RSpec.describe "Process admin list" do
  fab!(:admin)
  fab!(:process)
  fab!(:step) { Fabricate(:process_step, process_id: process.id, name: "Review", position: 1) }
  fab!(:target_step) { Fabricate(:process_step, process_id: process.id, position: 2) }
  fab!(:step_option) do
    Fabricate(
      :process_step_option,
      process_step_id: step.id,
      target_process_step_id: target_step.id,
      position: 1,
    )
  end

  let(:list_page) { PageObjects::Pages::ProcessAdminList.new }

  before { sign_in(admin) }

  it "returns to the process list after saving a new name" do
    list_page.visit_process(process).rename_process("Renamed process")

    expect(page).to have_current_path(PageObjects::Pages::ProcessAdminList::PATH)
    expect(list_page).to have_process("Renamed process")
  end

  it "opens the existing step and option editors on direct page loads" do
    list_page.visit_step(step)
    expect(list_page).to have_step_editor(step)

    list_page.edit_option(step_option)
    expect(list_page).to have_option_editor(step_option)
    page.refresh

    expect(list_page).to have_option_editor(step_option)
  end

  it "shows the selected category and keeps it after saving and reopening the step" do
    category = Fabricate(:category)
    list_page.visit_step(step).choose_step_category(category)

    expect(list_page).to have_step_category(category)

    list_page.save_step
    expect(PageObjects::Components::Toasts.new).to have_success("Step saved!")

    list_page.visit_step(step)
    expect(list_page).to have_step_category(category)
  end

  it "opens the new step form from the list and after a reload" do
    list_page.visit_process(process).add_step
    expect(list_page).to have_new_step_editor

    page.refresh

    expect(list_page).to have_new_step_editor
  end

  it "opens the new option form for an existing step and after a reload" do
    list_page.visit_step(step).add_option
    expect(list_page).to have_new_option_editor

    page.refresh

    expect(list_page).to have_new_option_editor
  end
end

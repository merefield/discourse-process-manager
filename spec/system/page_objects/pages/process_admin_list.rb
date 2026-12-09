# frozen_string_literal: true

module PageObjects
  module Pages
    class ProcessAdminList < PageObjects::Pages::Base
      PATH = "/admin/plugins/discourse-process-manager/processes"
      STEP_CATEGORY_CHOOSER = ".process-step-editor .category-chooser"

      def visit_process(process)
        page.visit "#{PATH}/#{process.id}/edit"
        self
      end

      def visit_step(step)
        page.visit "#{PATH}/#{step.process_id}/process-steps/#{step.id}/edit"
        self
      end

      def rename_process(name)
        find(".process-editor__name").fill_in(with: name)
        find(".process-editor__save").click
        self
      end

      def has_process?(name)
        has_css?(".process-list__name", text: name)
      end

      def has_step_editor?(step)
        has_css?("h2", text: "Editing step: #{step.name}")
      end

      def choose_step_category(category)
        PageObjects::Components::SelectKit.new(STEP_CATEGORY_CHOOSER).select_row_by_value(
          category.id,
        )
        self
      end

      def has_step_category?(category)
        has_css?(
          "#{STEP_CATEGORY_CHOOSER} .select-kit-header[data-value='#{category.id}']",
          text: category.name,
        )
      end

      def save_step
        find(".process-step-editor .process-editor__save").click
        self
      end

      def add_step
        click_link "Add a new step"
        self
      end

      def has_new_step_editor?
        has_css?("h2", text: "Add a new step")
      end

      def edit_option(option)
        within(".process-step-option-list__row[data-process-step-option-id='#{option.id}']") do
          click_link "Edit"
        end
        self
      end

      def has_option_editor?(option)
        has_css?("h2", text: "Editing option at position: #{option.position}")
      end

      def add_option
        click_link "Add a new option"
        self
      end

      def has_new_option_editor?
        has_css?("h2", text: "Add a new option")
      end
    end
  end
end
